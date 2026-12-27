#include "vm.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

static __attribute__((noreturn, noinline, cold)) void trap(const char *m) {
    fprintf(stderr, "VM trap: %s\n", m);
    abort();
}

static inline double D(int64_t x) { double d; memcpy(&d, &x, 8); return d; }
static inline int64_t B(double d) { int64_t x; memcpy(&x, &d, 8); return x; }
int64_t bits_of(double d) { return B(d); }
double double_of(int64_t b) { return D(b); }

double now_seconds(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return (double)t.tv_sec + (double)t.tv_nsec * 1e-9;
}

ArrObj *arr_bytes(int64_t count, uint8_t fill) {
    ArrObj *a = malloc(sizeof *a);
    a->rc = 1; a->count = count; a->data = malloc((size_t)count);
    memset(a->data, fill, (size_t)count);
    return a;
}

ArrObj *arr_particles(int64_t count) {
    ArrObj *a = malloc(sizeof *a);
    a->rc = 1; a->count = count; a->data = malloc((size_t)count * 32);
    double *d = (double *)a->data;
    for (int64_t i = 0; i < count; i++) {
        d[i * 4 + 0] = (double)(i % 100);
        d[i * 4 + 1] = (double)(i % 50);
        d[i * 4 + 2] = (double)(i % 7) - 3.0;
        d[i * 4 + 3] = (double)(i % 5) - 2.0;
    }
    return a;
}

void arr_free(ArrObj *a) { free(a->data); free(a); }

typedef struct { const Ins *pc; int64_t *r; } Frame;
#define MAXDEPTH 4096
static Frame frames[MAXDEPTH];

#define IMM32(i) ((int32_t)((uint32_t)(i).b | ((uint32_t)(i).c << 16)))
#define S16(x) ((int16_t)(x))

// A ket valtozat torzse ugyanaz, csak az elagaztatas modja mas.
#define BODY \
    CASE(HALT)  return r[0]; \
    CASE(MOV)   r[i.a] = r[i.b]; NEXT; \
    CASE(LDI)   r[i.a] = IMM32(i); NEXT; \
    CASE(LDK)   r[i.a] = consts[i.b]; NEXT; \
    CASE(ADD)   if (__builtin_expect(__builtin_add_overflow(r[i.b], r[i.c], &r[i.a]), 0)) trap("overflow"); NEXT; \
    CASE(SUB)   if (__builtin_expect(__builtin_sub_overflow(r[i.b], r[i.c], &r[i.a]), 0)) trap("overflow"); NEXT; \
    CASE(MUL)   if (__builtin_expect(__builtin_mul_overflow(r[i.b], r[i.c], &r[i.a]), 0)) trap("overflow"); NEXT; \
    CASE(REM)   { int64_t y = r[i.c]; if (__builtin_expect(y == 0 || y == -1, 0)) { if (y == 0) trap("div0"); r[i.a] = 0; } else r[i.a] = r[i.b] % y; } NEXT; \
    CASE(LT)    r[i.a] = r[i.b] < r[i.c]; NEXT; \
    CASE(LE)    r[i.a] = r[i.b] <= r[i.c]; NEXT; \
    CASE(EQ)    r[i.a] = r[i.b] == r[i.c]; NEXT; \
    CASE(JMP)   pc += IMM32(i); NEXT; \
    CASE(JF)    if (!r[i.a]) pc += IMM32(i); NEXT; \
    CASE(CALL)  { if (__builtin_expect(fp == frames + MAXDEPTH, 0)) trap("stack"); fp->pc = pc; fp->r = r; fp++; r += i.a; pc = code + funcs[i.b]; } NEXT; \
    CASE(RET)   { int64_t v = r[i.a]; r[0] = v; if (fp == base) return v; fp--; pc = fp->pc; r = fp->r; } NEXT; \
    CASE(AGET8) { ArrObj *o = (ArrObj *)r[i.b]; uint64_t ix = (uint64_t)r[i.c]; if (__builtin_expect(ix >= (uint64_t)o->count, 0)) trap("index"); r[i.a] = o->data[ix]; } NEXT; \
    CASE(ASET8) { ArrObj *o = (ArrObj *)r[i.a]; uint64_t ix = (uint64_t)r[i.b]; if (__builtin_expect(o->rc != 1, 0)) trap("cow"); if (__builtin_expect(ix >= (uint64_t)o->count, 0)) trap("index"); o->data[ix] = (uint8_t)r[i.c]; } NEXT; \
    CASE(ELEM)  { ArrObj *o = (ArrObj *)r[i.b]; uint64_t ix = (uint64_t)r[i.c]; if (__builtin_expect(ix >= (uint64_t)o->count, 0)) trap("index"); r[i.a] = (int64_t)(o->data + ix * 32); } NEXT; \
    CASE(ELEMM) { ArrObj *o = (ArrObj *)r[i.b]; uint64_t ix = (uint64_t)r[i.c]; if (__builtin_expect(o->rc != 1, 0)) trap("cow"); if (__builtin_expect(ix >= (uint64_t)o->count, 0)) trap("index"); r[i.a] = (int64_t)(o->data + ix * 32); } NEXT; \
    CASE(FLD)   r[i.a] = ((int64_t *)r[i.b])[i.c]; NEXT; \
    CASE(FST)   ((int64_t *)r[i.a])[i.b] = r[i.c]; NEXT; \
    CASE(FADD)  r[i.a] = B(D(r[i.b]) + D(r[i.c])); NEXT; \
    CASE(FSUB)  r[i.a] = B(D(r[i.b]) - D(r[i.c])); NEXT; \
    CASE(FMUL)  r[i.a] = B(D(r[i.b]) * D(r[i.c])); NEXT; \
    CASE(FNEG)  r[i.a] = B(-D(r[i.b])); NEXT; \
    CASE(FLT)   r[i.a] = D(r[i.b]) < D(r[i.c]); NEXT; \
    CASE(OR)    r[i.a] = r[i.b] | r[i.c]; NEXT; \
    CASE(COUNT) r[i.a] = ((ArrObj *)r[i.b])->count; NEXT; \
    CASE(ADDI)  if (__builtin_expect(__builtin_add_overflow(r[i.b], (int64_t)S16(i.c), &r[i.a]), 0)) trap("overflow"); NEXT; \
    CASE(SUBI)  if (__builtin_expect(__builtin_sub_overflow(r[i.b], (int64_t)S16(i.c), &r[i.a]), 0)) trap("overflow"); NEXT; \
    CASE(REMI)  r[i.a] = r[i.b] % (int64_t)S16(i.c); NEXT; \
    CASE(JGE)   if (r[i.a] >= r[i.b]) pc += S16(i.c); NEXT; \
    CASE(JLE)   if (r[i.a] <= r[i.b]) pc += S16(i.c); NEXT; \
    CASE(JGT)   if (r[i.a] > r[i.b]) pc += S16(i.c); NEXT; \
    CASE(JGEI)  if (r[i.a] >= S16(i.b)) pc += S16(i.c); NEXT; \
    CASE(JNEI)  if (r[i.a] != S16(i.b)) pc += S16(i.c); NEXT; \
    CASE(INCJLT) { int64_t v = r[i.a] + 1; r[i.a] = v; if (v < r[i.b]) pc += S16(i.c); } NEXT; \
    CASE(JZ8)   { ArrObj *o = (ArrObj *)r[i.a]; uint64_t ix = (uint64_t)r[i.b]; if (__builtin_expect(ix >= (uint64_t)o->count, 0)) trap("index"); if (!o->data[ix]) pc += S16(i.c); } NEXT; \
    CASE(FMADD) { double t = D(r[i.b]) * D(r[i.c]); r[i.a] = B(D(r[i.a]) + t); } NEXT; \
    CASE(JFLT)  if (D(r[i.a]) < D(r[i.b])) pc += S16(i.c); NEXT; \
    CASE(JFLE)  if (D(r[i.a]) <= D(r[i.b])) pc += S16(i.c); NEXT;

int64_t vm_run_goto(const Ins *code, const int64_t *consts, const int32_t *funcs, int64_t *stack) {
#pragma clang fp contract(off)
    static const void *const L[OP__N] = {
        &&L_HALT, &&L_MOV, &&L_LDI, &&L_LDK, &&L_ADD, &&L_SUB, &&L_MUL, &&L_REM, &&L_LT, &&L_LE, &&L_EQ,
        &&L_JMP, &&L_JF, &&L_CALL, &&L_RET, &&L_AGET8, &&L_ASET8, &&L_ELEM, &&L_ELEMM, &&L_FLD, &&L_FST,
        &&L_FADD, &&L_FSUB, &&L_FMUL, &&L_FNEG, &&L_FLT, &&L_OR, &&L_COUNT,
        &&L_ADDI, &&L_SUBI, &&L_REMI, &&L_JGE, &&L_JLE, &&L_JGT, &&L_JGEI, &&L_JNEI, &&L_INCJLT, &&L_JZ8,
        &&L_FMADD, &&L_JFLT, &&L_JFLE };
    const Ins *pc = code + funcs[0];
    int64_t *r = stack;
    Frame *fp = frames, *const base = frames;
    Ins i;
#define NEXT do { i = *pc++; goto *L[i.op]; } while (0)
#define CASE(n) L_##n:
    NEXT;
    BODY
#undef NEXT
#undef CASE
}

int64_t vm_run_switch(const Ins *code, const int64_t *consts, const int32_t *funcs, int64_t *stack) {
#pragma clang fp contract(off)
    const Ins *pc = code + funcs[0];
    int64_t *r = stack;
    Frame *fp = frames, *const base = frames;
    for (;;) {
        Ins i = *pc++;
        switch (i.op) {
#define NEXT break
#define CASE(n) case OP_##n:
            BODY
#undef NEXT
#undef CASE
            default: __builtin_unreachable();
        }
    }
}

// ---------------------------------------------------------------- bajtkod
// Kis cimkes assembler, hogy az ugrasokat ne kezzel kelljen szamolni.

typedef struct { Ins code[256]; int n; int lab[32]; struct { int at, lab, wide; } fix[96]; int nfix; } Asm;

static void e3(Asm *s, int op, int a, int b, int c) {
    s->code[s->n++] = (Ins){ (uint16_t)op, (uint16_t)a, (uint16_t)b, (uint16_t)c };
}
static void ew(Asm *s, int op, int a, int32_t w) {
    e3(s, op, a, (int)((uint32_t)w & 0xffff), (int)((uint32_t)w >> 16));
}
static void jw(Asm *s, int op, int a, int lab) {           // 32 bites eltolas b,c-ben
    s->fix[s->nfix].at = s->n; s->fix[s->nfix].lab = lab; s->fix[s->nfix++].wide = 1; ew(s, op, a, 0);
}
static void js(Asm *s, int op, int a, int b, int lab) {    // 16 bites eltolas c-ben
    s->fix[s->nfix].at = s->n; s->fix[s->nfix].lab = lab; s->fix[s->nfix++].wide = 0; e3(s, op, a, b, 0);
}
static void L(Asm *s, int lab) { s->lab[lab] = s->n; }
static const Ins *done(Asm *s) {
    for (int k = 0; k < s->nfix; k++) {
        int32_t off = s->lab[s->fix[k].lab] - (s->fix[k].at + 1);
        Ins *i = &s->code[s->fix[k].at];
        if (s->fix[k].wide) { i->b = (uint16_t)((uint32_t)off & 0xffff); i->c = (uint16_t)((uint32_t)off >> 16); }
        else i->c = (uint16_t)(int16_t)off;
    }
    return s->code;
}
static const int32_t f0[] = { 0 };
static Asm A[8];

// func fib(_ n: Int) -> Int { if n < 2 { return n }; return fib(n - 1) + fib(n - 2) }
Program prog_fib(int o) {
    Asm *s = &A[o]; memset(s, 0, sizeof *s);
    if (!o) {
        ew(s, OP_LDI, 1, 2); e3(s, OP_LT, 2, 0, 1); jw(s, OP_JF, 2, 0); e3(s, OP_RET, 0, 0, 0);
        L(s, 0);
        ew(s, OP_LDI, 3, 1); e3(s, OP_SUB, 4, 0, 3); e3(s, OP_CALL, 4, 0, 0); e3(s, OP_MOV, 5, 4, 0);
        ew(s, OP_LDI, 3, 2); e3(s, OP_SUB, 6, 0, 3); e3(s, OP_CALL, 6, 0, 0);
        e3(s, OP_ADD, 7, 5, 6); e3(s, OP_RET, 7, 0, 0);
    } else {
        js(s, OP_JGEI, 0, 2, 0); e3(s, OP_RET, 0, 0, 0);
        L(s, 0);
        e3(s, OP_SUBI, 1, 0, 1); e3(s, OP_CALL, 1, 0, 0);
        e3(s, OP_SUBI, 2, 0, 2); e3(s, OP_CALL, 2, 0, 0);
        e3(s, OP_ADD, 1, 1, 2); e3(s, OP_RET, 1, 0, 0);
    }
    Program p = { done(s), NULL, f0, s->n };
    return p;
}

// for i in 0..<n { if i % 3 == 0 { s += i } else { s -= 1 } }
Program prog_loop(int o) {
    Asm *s = &A[2 + o]; memset(s, 0, sizeof *s);
    enum { COND, ELSE, NEXT_, END, BODYL };
    ew(s, OP_LDI, 1, 0); ew(s, OP_LDI, 2, 0);
    if (!o) {
        e3(s, OP_MOV, 3, 0, 0);
        L(s, COND);
        e3(s, OP_LT, 4, 2, 3); jw(s, OP_JF, 4, END);
        ew(s, OP_LDI, 5, 3); e3(s, OP_REM, 6, 2, 5); ew(s, OP_LDI, 7, 0); e3(s, OP_EQ, 8, 6, 7); jw(s, OP_JF, 8, ELSE);
        e3(s, OP_ADD, 9, 1, 2); e3(s, OP_MOV, 1, 9, 0); jw(s, OP_JMP, 0, NEXT_);
        L(s, ELSE);
        ew(s, OP_LDI, 10, 1); e3(s, OP_SUB, 11, 1, 10); e3(s, OP_MOV, 1, 11, 0);
        L(s, NEXT_);
        ew(s, OP_LDI, 12, 1); e3(s, OP_ADD, 13, 2, 12); e3(s, OP_MOV, 2, 13, 0); jw(s, OP_JMP, 0, COND);
    } else {
        js(s, OP_JGE, 2, 0, END);
        L(s, BODYL);
        e3(s, OP_REMI, 3, 2, 3); js(s, OP_JNEI, 3, 0, ELSE);
        e3(s, OP_ADD, 1, 1, 2); js(s, OP_INCJLT, 2, 0, BODYL); e3(s, OP_RET, 1, 0, 0);
        L(s, ELSE);
        e3(s, OP_SUBI, 1, 1, 1); js(s, OP_INCJLT, 2, 0, BODYL);
    }
    L(s, END);
    e3(s, OP_RET, 1, 0, 0);
    Program p = { done(s), NULL, f0, s->n };
    return p;
}

// r0 = n, r1 = flags; eredmeny: a primek szama
Program prog_sieve(int o) {
    Asm *s = &A[4 + o]; memset(s, 0, sizeof *s);
    enum { OUTER, INNER, NEXT_, END };
    ew(s, OP_LDI, 2, 0); ew(s, OP_LDI, 3, 2);
    if (!o) {
        L(s, OUTER);
        e3(s, OP_LE, 4, 3, 0); jw(s, OP_JF, 4, END);
        e3(s, OP_AGET8, 5, 1, 3); jw(s, OP_JF, 5, NEXT_);
        ew(s, OP_LDI, 6, 1); e3(s, OP_ADD, 7, 2, 6); e3(s, OP_MOV, 2, 7, 0);
        e3(s, OP_MUL, 8, 3, 3);
        L(s, INNER);
        e3(s, OP_LE, 9, 8, 0); jw(s, OP_JF, 9, NEXT_);
        ew(s, OP_LDI, 10, 0); e3(s, OP_ASET8, 1, 8, 10);
        e3(s, OP_ADD, 11, 8, 3); e3(s, OP_MOV, 8, 11, 0); jw(s, OP_JMP, 0, INNER);
        L(s, NEXT_);
        ew(s, OP_LDI, 12, 1); e3(s, OP_ADD, 13, 3, 12); e3(s, OP_MOV, 3, 13, 0); jw(s, OP_JMP, 0, OUTER);
    } else {
        ew(s, OP_LDI, 5, 0);
        js(s, OP_JGT, 3, 0, END);
        L(s, OUTER);
        js(s, OP_JZ8, 1, 3, NEXT_);
        e3(s, OP_ADDI, 2, 2, 1); e3(s, OP_MUL, 4, 3, 3); js(s, OP_JGT, 4, 0, NEXT_);
        L(s, INNER);
        e3(s, OP_ASET8, 1, 4, 5); e3(s, OP_ADD, 4, 4, 3); js(s, OP_JLE, 4, 0, INNER);
        L(s, NEXT_);
        e3(s, OP_ADDI, 3, 3, 1); js(s, OP_JLE, 3, 0, OUTER);
    }
    L(s, END);
    e3(s, OP_RET, 2, 0, 0);
    Program p = { done(s), NULL, f0, s->n };
    return p;
}

// r0 = steps, r1 = ps; konstansok: dt, 0.0, 100.0
static int64_t pk[3];

// if ps[i].F < 0.0 || ps[i].F > 100.0 { ps[i].V = -ps[i].V }   (rovidzaras kiertekeles)
static void plain_bounce(Asm *s, int F, int V, int lab) {
    int RHS = lab, TEST = lab + 1, SKIP = lab + 2;
    e3(s, OP_ELEM, 8, 1, 5); e3(s, OP_FLD, 9, 8, F); e3(s, OP_LDK, 10, 1, 0); e3(s, OP_FLT, 14, 9, 10);
    jw(s, OP_JF, 14, RHS); jw(s, OP_JMP, 0, TEST);
    L(s, RHS);
    e3(s, OP_ELEM, 8, 1, 5); e3(s, OP_FLD, 9, 8, F); e3(s, OP_LDK, 10, 2, 0); e3(s, OP_FLT, 14, 10, 9);
    L(s, TEST);
    jw(s, OP_JF, 14, SKIP);
    e3(s, OP_ELEM, 8, 1, 5); e3(s, OP_FLD, 9, 8, V); e3(s, OP_FNEG, 10, 9, 0);
    e3(s, OP_ELEMM, 11, 1, 5); e3(s, OP_FST, 11, V, 10);
    L(s, SKIP);
}
// ps[i].F += ps[i].V * dt
static void plain_step(Asm *s, int F, int V) {
    e3(s, OP_ELEM, 8, 1, 5); e3(s, OP_FLD, 9, 8, V); e3(s, OP_FMUL, 10, 9, 2);
    e3(s, OP_ELEMM, 11, 1, 5); e3(s, OP_FLD, 12, 11, F); e3(s, OP_FADD, 13, 12, 10); e3(s, OP_FST, 11, F, 13);
}

Program prog_particles(int o) {
    pk[0] = B(0.01); pk[1] = B(0.0); pk[2] = B(100.0);
    Asm *s = &A[6 + o]; memset(s, 0, sizeof *s);
    enum { OUTER, INNER, NEXTSTEP, END, T1, T2, T3, U1, U2, U3 };
    e3(s, OP_LDK, 2, 0, 0);
    if (!o) {
        ew(s, OP_LDI, 3, 0);
        L(s, OUTER);
        e3(s, OP_LT, 4, 3, 0); jw(s, OP_JF, 4, END);
        ew(s, OP_LDI, 5, 0); e3(s, OP_COUNT, 6, 1, 0);
        L(s, INNER);
        e3(s, OP_LT, 7, 5, 6); jw(s, OP_JF, 7, NEXTSTEP);
        plain_step(s, 0, 2); plain_step(s, 1, 3);
        plain_bounce(s, 0, 2, T1); plain_bounce(s, 1, 3, U1);
        ew(s, OP_LDI, 15, 1); e3(s, OP_ADD, 5, 5, 15); jw(s, OP_JMP, 0, INNER);
        L(s, NEXTSTEP);
        ew(s, OP_LDI, 15, 1); e3(s, OP_ADD, 3, 3, 15); jw(s, OP_JMP, 0, OUTER);
        L(s, END);
        e3(s, OP_RET, 3, 0, 0);
    } else {
        e3(s, OP_LDK, 3, 1, 0); e3(s, OP_LDK, 4, 2, 0); e3(s, OP_COUNT, 6, 1, 0); ew(s, OP_LDI, 5, 0);
        js(s, OP_JGE, 5, 0, END);
        L(s, OUTER);
        ew(s, OP_LDI, 7, 0); js(s, OP_JGE, 7, 6, NEXTSTEP);
        L(s, INNER);
        e3(s, OP_ELEMM, 8, 1, 7);                       // egyetlen hatar- es egyediseg-ellenorzes elemenkent
        e3(s, OP_FLD, 9, 8, 0); e3(s, OP_FLD, 10, 8, 1); e3(s, OP_FLD, 11, 8, 2); e3(s, OP_FLD, 12, 8, 3);
        e3(s, OP_FMADD, 9, 11, 2); e3(s, OP_FMADD, 10, 12, 2);
        e3(s, OP_FST, 8, 0, 9); e3(s, OP_FST, 8, 1, 10);
        js(s, OP_JFLT, 9, 3, T1); js(s, OP_JFLE, 9, 4, T2);
        L(s, T1); e3(s, OP_FNEG, 11, 11, 0); e3(s, OP_FST, 8, 2, 11);
        L(s, T2);
        js(s, OP_JFLT, 10, 3, U1); js(s, OP_JFLE, 10, 4, U2);
        L(s, U1); e3(s, OP_FNEG, 12, 12, 0); e3(s, OP_FST, 8, 3, 12);
        L(s, U2);
        js(s, OP_INCJLT, 7, 6, INNER);
        L(s, NEXTSTEP);
        js(s, OP_INCJLT, 5, 0, OUTER);
        L(s, END);
        e3(s, OP_RET, 5, 0, 0);
    }
    Program p = { done(s), pk, f0, s->n };
    return p;
}
