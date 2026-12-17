// C ABI of the Rust staticlib (probes/v03-napi/rust/src/lib.rs). Plain C; no HarmonyOS API.
#pragma once
#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef void (*ng_done_cb)(void *ud, int32_t code, const char *msg);

int32_t ng_ping(void);
char *ng_selftest(void);            // free with ng_string_free
void ng_string_free(char *p);
int32_t ng_echo(const uint8_t *in, size_t len, uint8_t *out, uint8_t *sha256_out32);
void ng_slow_task(uint32_t ms, ng_done_cb cb, void *ud); // cb runs on a Rust thread
int32_t ng_panic_test(void);
char *ng_sqlite_probe(const char *dir); // free with ng_string_free

#ifdef __cplusplus
}
#endif
