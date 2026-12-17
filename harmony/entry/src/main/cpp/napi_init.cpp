// Thin N-API shell over the Rust core (ng_core.h). No business logic here: strings and bytes in, a Promise out.
//
// invoke(cmd: string, argsJson: string, data?: ArrayBuffer): Promise<string>
//   The core queues the call on its own worker thread and replies on that thread. The reply hops back to the
//   ArkTS thread through one thread-safe function created at module init, where the Promise is settled.
//
// 依据（huawei-dev-knowledge MCP，API 26.0.0；整篇缓存在 docs/audit/mcp-docs/）：
//  - 模块注册、index.d.ts、线程约束（napi_env 与线程绑定，不能跨线程用）：「使用Node-API实现跨语言交互开发流程」
//    https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/use-napi-process
//  - napi_create_threadsafe_function 的 func 传 nullptr、由 call_js_cb 在 ArkTS 线程执行：
//    「Native子线程与UI主线程通信开发」 https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/native_subthread-to-uimain
//    「使用Node-API接口进行线程安全开发」 https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/use-napi-thread-safety
//  - napi_create_promise / napi_resolve_deferred / napi_reject_deferred：「使用Node-API接口进行promise相关开发」
//    https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/use-napi-about-promise
//  - ArrayBuffer：「使用Node-API接口进行ArrayBuffer相关开发」
//    https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/use-napi-about-arraybuffer
//  - 不推荐 uv_queue_work 向 JS 线程抛任务：「Node-API开发规范」 https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/napi-guidelines
// The tsfn-per-module + promise pattern is the V-03 slowTask pattern (Rust thread -> tsfn -> ArkTS), which ran
// on a real device (docs/audit/device/run-01).

#include "napi/native_api.h"
#include "ng_core.h"

#include <string>

namespace {

napi_env g_env = nullptr;                 // the ArkTS env that loaded the module (main thread)
napi_threadsafe_function g_tsfn = nullptr;

struct Reply {
    napi_deferred deferred;
    bool ok;
    std::string text;
};

// Runs on the ArkTS thread.
void SettleOnJsThread(napi_env env, napi_value /*jsCb*/, void * /*context*/, void *data)
{
    Reply *r = static_cast<Reply *>(data);
    if (env != nullptr && r != nullptr) {
        napi_handle_scope scope = nullptr;
        napi_open_handle_scope(env, &scope);
        napi_value s = nullptr;
        napi_create_string_utf8(env, r->text.data(), r->text.size(), &s);
        if (r->ok) {
            napi_resolve_deferred(env, r->deferred, s);
        } else {
            napi_value err = nullptr;
            napi_create_error(env, nullptr, s, &err);
            napi_reject_deferred(env, r->deferred, err);
        }
        napi_close_handle_scope(env, scope);
    }
    delete r;
}

// Runs on the core worker thread: must not touch napi_env here.
void OnReply(void *ud, int32_t ok, const char *json, size_t len)
{
    Reply *r = new Reply{static_cast<napi_deferred>(ud), ok != 0, std::string(json ? json : "", json ? len : 0)};
    if (napi_call_threadsafe_function(g_tsfn, r, napi_tsfn_nonblocking) != napi_ok) {
        delete r; // shortcut: the Promise stays pending if the queue refuses the call (only while the env dies).
    }
}

bool GetString(napi_env env, napi_value v, std::string &out)
{
    size_t len = 0;
    if (napi_get_value_string_utf8(env, v, nullptr, 0, &len) != napi_ok) {
        return false;
    }
    out.assign(len, '\0');
    size_t got = 0;
    napi_get_value_string_utf8(env, v, &out[0], len + 1, &got);
    out.resize(got);
    return true;
}

napi_value Invoke(napi_env env, napi_callback_info info)
{
    if (env != g_env || g_tsfn == nullptr) {
        napi_throw_error(env, nullptr, "notegen core: invoke is only available on the thread that loaded it");
        return nullptr;
    }
    size_t argc = 3;
    napi_value args[3] = {nullptr, nullptr, nullptr};
    napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
    std::string cmd;
    std::string json;
    if (argc < 2 || !GetString(env, args[0], cmd) || !GetString(env, args[1], json)) {
        napi_throw_type_error(env, nullptr, "invoke(cmd: string, argsJson: string, data?: ArrayBuffer)");
        return nullptr;
    }
    void *data = nullptr;
    size_t len = 0;
    if (argc >= 3) {
        napi_valuetype t = napi_undefined;
        napi_typeof(env, args[2], &t);
        bool isAb = false;
        if (t != napi_undefined && t != napi_null) {
            if (napi_is_arraybuffer(env, args[2], &isAb) != napi_ok || !isAb ||
                napi_get_arraybuffer_info(env, args[2], &data, &len) != napi_ok) {
                napi_throw_type_error(env, nullptr, "invoke: data must be an ArrayBuffer");
                return nullptr;
            }
        }
    }
    napi_deferred deferred = nullptr;
    napi_value promise = nullptr;
    if (napi_create_promise(env, &deferred, &promise) != napi_ok) {
        napi_throw_error(env, nullptr, "napi_create_promise failed");
        return nullptr;
    }
    // The core copies cmd, json and data before returning.
    ng_invoke(cmd.c_str(), json.c_str(), static_cast<const uint8_t *>(data), len, OnReply, deferred);
    return promise;
}

napi_value Version(napi_env env, napi_callback_info /*info*/)
{
    napi_value v = nullptr;
    napi_create_string_utf8(env, ng_core_version(), NAPI_AUTO_LENGTH, &v);
    return v;
}

} // namespace

EXTERN_C_START
static napi_value Init(napi_env env, napi_value exports)
{
    if (g_env == nullptr) {
        napi_value name = nullptr;
        napi_create_string_utf8(env, "ng_core_reply", NAPI_AUTO_LENGTH, &name);
        if (napi_create_threadsafe_function(env, nullptr, nullptr, name, 0, 1, nullptr, nullptr, nullptr,
                                            SettleOnJsThread, &g_tsfn) == napi_ok) {
            g_env = env;
        }
    }
    napi_property_descriptor desc[] = {
        {"invoke", nullptr, Invoke, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"version", nullptr, Version, nullptr, nullptr, nullptr, napi_default, nullptr},
    };
    napi_define_properties(env, exports, sizeof(desc) / sizeof(desc[0]), desc);
    return exports;
}
EXTERN_C_END

static napi_module ngModule = {
    .nm_version = 1,
    .nm_flags = 0,
    .nm_filename = nullptr,
    .nm_register_func = Init,
    .nm_modname = "entry",
    .nm_priv = ((void *)0),
    .reserved = {0},
};

extern "C" __attribute__((constructor)) void RegisterNgCoreModule(void) { napi_module_register(&ngModule); }
