#pragma once
#include <stdint.h>
#include <stddef.h>
typedef struct { uint16_t op, a, b, c; } Ins;
typedef struct { int64_t rc; int64_t count; int64_t *data; } Arr;            // tomb 64 bites rekeszekbol
typedef struct Type { int32_t nfields; int32_t refmask; const int32_t *vtable; } Type;
typedef struct Obj { int64_t rc; const Type *type; int64_t f[]; } Obj;       // osztalypeldany vagy dobozolt struct
int64_t objvm_run(const Ins *code, const int64_t *consts, const int32_t *funcs, int64_t *stack);
typedef struct { const Ins *code; const int64_t *consts; const int32_t *funcs; } Prog;
enum { K_INLINE, K_DIRECT, K_CLASS, K_CLASS_RC, K_ANY, K_ANY_RC, K_ENUM };
Prog prog_sum(int kind);
Prog prog_trees(int with_rc);
Arr *arr_shapes(int kind, int64_t count);   // kind szerint: Square-ertekek / objektumok / any Shape parok / enum harmasok
void arr_drop(Arr *a, int kind);
extern int use_freelist, sorted_order;
double now_seconds(void);
double double_of(int64_t);
