// C ABI of the Rust core (core/src/lib.rs, crate notegen-core). Plain C; no HarmonyOS API.
#pragma once
#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

// ok = 1: json is the result (JSON text); ok = 0: json is the error message (plain UTF-8).
// json points to len bytes, is NOT NUL-terminated, and is valid only during the call.
// Called exactly once per ng_invoke, on the core's worker thread (never on the ArkTS thread).
typedef void (*ng_reply_cb)(void *ud, int32_t ok, const char *json, size_t len);

const char *ng_core_version(void); // static, do not free
// cmd/args are NUL-terminated UTF-8, data may be null when len is 0; all are copied before return.
void ng_invoke(const char *cmd, const char *args_json, const uint8_t *data, size_t len, ng_reply_cb cb, void *ud);

#ifdef __cplusplus
}
#endif
