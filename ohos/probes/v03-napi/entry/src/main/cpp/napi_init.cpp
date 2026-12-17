// V-03 probe: thin N-API shell over the Rust staticlib (ng_core.h). No business logic here.
//
// 依据（官方知识 MCP，API 26.0.0；整篇存 docs/audit/mcp-docs/）：
//  - 模块注册 / nm_modname 与 libentry.so 命名、多线程限制：「使用Node-API实现跨语言交互开发流程」
//    https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/use-napi-process
//  - 线程安全函数（子线程 -> ArkTS 线程）：「使用Node-API接口进行线程安全开发」
//    https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/use-napi-thread-safety
//  - 不推荐 uv_queue_work 往 JS 线程抛任务：「Node-API开发规范」
//    https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/napi-guidelines
//  - ArrayBuffer：「使用Node-API接口进行ArrayBuffer相关开发」
//    https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/use-napi-about-arraybuffer
// 接口签名另见本机 SDK sysroot/usr/include/napi/native_api.h。
// UNVERIFIED: Rust 目标代码经 NDK CMake 链进本 so 后在真机上的加载与运行（V-03 要验证的就是这个）。

#include "napi/native_api.h"
#include "ng_core.h"

#include <cstring>
#include <string>
#include <thread>

static std::thread::id g_js_thread; // thread that ran Init (an ArkTS thread)

static napi_value MakeString(napi_env env, const char *s)
{
    napi_value v = nullptr;
    napi_create_string_utf8(env, s, NAPI_AUTO_LENGTH, &v);
    return v;
}

static napi_value Ping(napi_env env, napi_callback_info info)
{
    napi_value v = nullptr;
    napi_create_int32(env, ng_ping(), &v);
    return v;
}

static napi_value SelfTest(napi_env env, napi_callback_info info)
{
    char *s = ng_selftest();
    napi_value v = MakeString(env, s ? s : "{\"error\":\"null\"}");
    ng_string_free(s);
    return v;
}

// sqliteProbe(dir: string): string — V-09 S1 on the device; dir = an app sandbox path from ArkTS.
static napi_value SqliteProbe(napi_env env, napi_callback_info info)
{
    size_t argc = 1;
    napi_value args[1] = {nullptr};
    napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
    size_t len = 0;
    if (argc < 1 || napi_get_value_string_utf8(env, args[0], nullptr, 0, &len) != napi_ok) {
        napi_throw_type_error(env, nullptr, "sqliteProbe(dir: string)");
        return nullptr;
    }
    std::string dir(len + 1, '\0');
    napi_get_value_string_utf8(env, args[0], &dir[0], len + 1, &len);
    dir.resize(len);
    char *s = ng_sqlite_probe(dir.c_str());
    napi_value v = MakeString(env, s ? s : "{\"error\":\"null\"}");
    ng_string_free(s);
    return v;
}

static napi_value PanicTest(napi_env env, napi_callback_info info)
{
    napi_value v = nullptr;
    napi_create_int32(env, ng_panic_test(), &v);
    return v;
}

// echoBytes(buf: ArrayBuffer): { buffer: ArrayBuffer, sha256: string }
static napi_value EchoBytes(napi_env env, napi_callback_info info)
{
    size_t argc = 1;
    napi_value args[1] = {nullptr};
    napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
    bool isAb = false;
    if (argc < 1 || napi_is_arraybuffer(env, args[0], &isAb) != napi_ok || !isAb) {
        napi_throw_type_error(env, nullptr, "echoBytes expects an ArrayBuffer");
        return nullptr;
    }
    void *in = nullptr;
    size_t len = 0;
    if (napi_get_arraybuffer_info(env, args[0], &in, &len) != napi_ok) {
        napi_throw_error(env, nullptr, "napi_get_arraybuffer_info failed");
        return nullptr;
    }
    void *out = nullptr;
    napi_value outAb = nullptr;
    if (napi_create_arraybuffer(env, len, &out, &outAb) != napi_ok) {
        napi_throw_error(env, nullptr, "napi_create_arraybuffer failed");
        return nullptr;
    }
    uint8_t sha[32];
    if (ng_echo(static_cast<const uint8_t *>(in), len, static_cast<uint8_t *>(out), sha) != 0) {
        napi_throw_error(env, nullptr, "ng_echo failed");
        return nullptr;
    }
    char hex[65];
    for (int i = 0; i < 32; i++) {
        static const char *d = "0123456789abcdef";
        hex[i * 2] = d[sha[i] >> 4];
        hex[i * 2 + 1] = d[sha[i] & 15];
    }
    hex[64] = 0;
    napi_value result = nullptr;
    napi_create_object(env, &result);
    napi_set_named_property(env, result, "buffer", outAb);
    napi_set_named_property(env, result, "sha256", MakeString(env, hex));
    return result;
}

// ---- slowTask(ms, cb(code, msg, onJsThread)) : Rust thread -> tsfn -> ArkTS thread ----
struct SlowCtx {
    napi_threadsafe_function tsfn = nullptr;
};
struct SlowMsg {
    int32_t code;
    std::string text;
    bool callerWasJsThread;
};

static void SlowCallJs(napi_env env, napi_value jsCb, void *context, void *data)
{
    SlowMsg *m = static_cast<SlowMsg *>(data);
    if (env != nullptr && jsCb != nullptr && m != nullptr) {
        napi_value argv[3];
        napi_create_int32(env, m->code, &argv[0]);
        std::string text = m->text + (m->callerWasJsThread ? " | rust cb ran on JS thread (unexpected)"
                                                           : " | rust cb ran off JS thread (expected)");
        argv[1] = MakeString(env, text.c_str());
        napi_get_boolean(env, std::this_thread::get_id() == g_js_thread, &argv[2]);
        napi_value undefined = nullptr;
        napi_get_undefined(env, &undefined);
        napi_call_function(env, undefined, jsCb, 3, argv, nullptr);
    }
    delete m;
}

// Called by Rust from its own thread. Must not touch napi_env here (use-napi-process「多线程限制」).
static void SlowDone(void *ud, int32_t code, const char *msg)
{
    SlowCtx *ctx = static_cast<SlowCtx *>(ud);
    SlowMsg *m = new SlowMsg{code, msg ? msg : "", std::this_thread::get_id() == g_js_thread};
    napi_call_threadsafe_function(ctx->tsfn, m, napi_tsfn_nonblocking);
    napi_release_threadsafe_function(ctx->tsfn, napi_tsfn_release);
    delete ctx;
}

static napi_value SlowTask(napi_env env, napi_callback_info info)
{
    size_t argc = 2;
    napi_value args[2] = {nullptr, nullptr};
    napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
    uint32_t ms = 0;
    napi_valuetype t = napi_undefined;
    if (argc < 2 || napi_get_value_uint32(env, args[0], &ms) != napi_ok ||
        napi_typeof(env, args[1], &t) != napi_ok || t != napi_function) {
        napi_throw_type_error(env, nullptr, "slowTask(ms: number, cb: function)");
        return nullptr;
    }
    SlowCtx *ctx = new SlowCtx();
    napi_value name = MakeString(env, "ng_slow_task");
    if (napi_create_threadsafe_function(env, args[1], nullptr, name, 0, 1, nullptr, nullptr, nullptr, SlowCallJs,
                                        &ctx->tsfn) != napi_ok) {
        delete ctx;
        napi_throw_error(env, nullptr, "napi_create_threadsafe_function failed");
        return nullptr;
    }
    ng_slow_task(ms, SlowDone, ctx);
    return nullptr;
}

EXTERN_C_START
static napi_value Init(napi_env env, napi_value exports)
{
    g_js_thread = std::this_thread::get_id();
    napi_property_descriptor desc[] = {
        {"ping", nullptr, Ping, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"selfTest", nullptr, SelfTest, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"panicTest", nullptr, PanicTest, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"sqliteProbe", nullptr, SqliteProbe, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"echoBytes", nullptr, EchoBytes, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"slowTask", nullptr, SlowTask, nullptr, nullptr, nullptr, napi_default, nullptr},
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

extern "C" __attribute__((constructor)) void RegisterNgV03Module(void) { napi_module_register(&ngModule); }
