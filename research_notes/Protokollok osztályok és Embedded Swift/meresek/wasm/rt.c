// Minimalis futtatokornyezet az Embedded Swift szamara: kiiras, ora, foglalo.
#include <stdint.h>
#include <stddef.h>
__attribute__((import_module("wasi_snapshot_preview1"), import_name("fd_write"))) int fd_write(int, const void *, int, void *);
__attribute__((import_module("wasi_snapshot_preview1"), import_name("clock_time_get"))) int clock_time_get(int, long long, long long *);
int putchar(int c) { char b = (char)c; int w; struct { const char *p; int n; } v = { &b, 1 }; fd_write(1, &v, 1, &w); return c; }
double now_seconds(void) { long long t; clock_time_get(1, 1, &t); return (double)t * 1e-9; }
extern unsigned char __heap_base; static uintptr_t cur; typedef struct F { struct F *next; } F; static F *fl[24];
static int cls(size_t n) { int k = 4; while (((size_t)1 << k) < n) k++; return k; }
int posix_memalign(void **out, size_t al, size_t n) { (void)al; int k = cls(n + 16); if (k < 24 && fl[k]) { F *f = fl[k]; fl[k] = f->next; *out = f; return 0; }
  size_t sz = (size_t)1 << k; if (!cur) cur = ((uintptr_t)&__heap_base + 15) & ~(uintptr_t)15;
  uintptr_t p = cur + 16; cur += sz; while (cur > (uintptr_t)__builtin_wasm_memory_size(0) * 65536) if (__builtin_wasm_memory_grow(0, 64) == (size_t)-1) return 12;
  *(int *)(p - 16) = k; *out = (void *)p; return 0; }
void free(void *p) { if (!p) return; int k = *(int *)((uintptr_t)p - 16); if (k < 24) { ((F *)p)->next = fl[k]; fl[k] = p; } }
void *memset(void *d, int c, size_t n) { unsigned char *p = d; while (n--) *p++ = (unsigned char)c; return d; }
void *memcpy(void *d, const void *s, size_t n) { __builtin_memcpy(d, s, n); return d; }
void *memmove(void *d, const void *s, size_t n) { __builtin_memmove(d, s, n); return d; }
int swift_main(void); void _start(void) { swift_main(); }
void arc4random_buf(void *b, size_t n) { memset(b, 7, n); }
long opaque(long x) { return x; }
typedef struct { unsigned long long lo; long long hi; } I128;
I128 __multi3(unsigned long long al, long long ah, unsigned long long bl, long long bh) {
  unsigned long long a0 = al & 0xffffffff, a1 = al >> 32, b0 = bl & 0xffffffff, b1 = bl >> 32;
  unsigned long long p00 = a0 * b0, p01 = a0 * b1, p10 = a1 * b0, p11 = a1 * b1;
  unsigned long long mid = (p00 >> 32) + (p01 & 0xffffffff) + (p10 & 0xffffffff);
  I128 r = { (p00 & 0xffffffff) | (mid << 32), (long long)(p11 + (p01 >> 32) + (p10 >> 32) + (mid >> 32)) + ah * (long long)bl + (long long)al * bh };
  return r; }
