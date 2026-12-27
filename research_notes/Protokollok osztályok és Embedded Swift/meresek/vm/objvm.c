// Kis tipusos VM objektumokkal: osztalyhivas (vtabla), protokollhivas (tanutabla), enum-elagazas, foglalas.
#include "objvm.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
static __attribute__((noreturn, noinline, cold)) void trap(const char *m) { fprintf(stderr, "VM trap: %s\n", m); abort(); }
static inline double D(int64_t x) { double d; memcpy(&d, &x, 8); return d; }
static inline int64_t B(double d) { int64_t x; memcpy(&x, &d, 8); return x; }
double double_of(int64_t b) { return D(b); }
double now_seconds(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (double)t.tv_sec + (double)t.tv_nsec * 1e-9; }

enum { HALT, MOV, LDI, LDK, ADD, ADDI, SUBI, FADD, FMUL, COUNT, LD1, LD2, LD3, OFLD, OFST, JNEI, JZ, INCJLT,
       CALL, CALLV, CALLW, SWITCH, RET, NEW, RETAIN, RELEASE, RETAINW, RELEASEW, N_OPS };

// ---- objektumok: nem atomi referenciaszamlalo, meretosztalyos szabadlista vagy malloc
int use_freelist = 1, sorted_order = 0;
static Obj *freelist[8];
static const Type types[];
static inline Obj *obj_new(const Type *t) {
    int n = t->nfields; Obj *o = freelist[n];
    if (use_freelist && o) freelist[n] = (Obj *)o->rc;
    else if (use_freelist) {                                  // 64 KB-os lap feldarabolasa
        size_t sz = sizeof(Obj) + 8 * (size_t)n, cnt = 65536 / sz; char *p = malloc(sz * cnt);
        for (size_t k = 1; k < cnt; k++) { Obj *q = (Obj *)(p + k * sz); q->rc = (int64_t)freelist[n]; freelist[n] = q; }
        o = (Obj *)p;
    } else o = malloc(sizeof(Obj) + 8 * (size_t)n);
    o->rc = 1; o->type = t; for (int k = 0; k < n; k++) o->f[k] = 0;
    return o;
}
static __attribute__((noinline)) void obj_free(Obj *o) {      // sajat verem, hogy a hosszu lanc se merithesse ki a C-vermet
    static Obj **st; static size_t cap; size_t n = 0;
    if (!st) { cap = 1024; st = malloc(cap * sizeof *st); }
    st[n++] = o;
    while (n) {
        o = st[--n]; const Type *t = o->type;
        for (int k = 0; k < t->nfields; k++) if ((t->refmask >> k & 1) && o->f[k]) {
            Obj *c = (Obj *)o->f[k];
            if (--c->rc == 0) { if (n == cap) { cap *= 2; st = realloc(st, cap * sizeof *st); } st[n++] = c; }
        }
        if (use_freelist) { o->rc = (int64_t)freelist[t->nfields]; freelist[t->nfields] = o; } else free(o);
    }
}

typedef struct { const Ins *pc; int64_t *r; } Frame;
#define MAXDEPTH 4096
static Frame frames[MAXDEPTH];
#define IMM32(i) ((int32_t)((uint32_t)(i).b | ((uint32_t)(i).c << 16)))
#define S16(x) ((int16_t)(x))
#define ENTER(f) do { if (__builtin_expect(fp == frames + MAXDEPTH, 0)) trap("stack"); fp->pc = pc; fp->r = r; fp++; r += i.a; pc = code + (f); } while (0)
#define ELEM(k) Arr *o = (Arr *)r[i.b]; uint64_t ix = (uint64_t)r[i.c]; if (__builtin_expect(ix >= (uint64_t)o->count, 0)) trap("index"); const int64_t *e = o->data + ix * (k)

int64_t objvm_run(const Ins *code, const int64_t *consts, const int32_t *funcs, int64_t *stack) {
#pragma clang fp contract(off)
    static const void *const L[N_OPS] = { &&L_HALT, &&L_MOV, &&L_LDI, &&L_LDK, &&L_ADD, &&L_ADDI, &&L_SUBI, &&L_FADD, &&L_FMUL,
        &&L_COUNT, &&L_LD1, &&L_LD2, &&L_LD3, &&L_OFLD, &&L_OFST, &&L_JNEI, &&L_JZ, &&L_INCJLT, &&L_CALL, &&L_CALLV, &&L_CALLW,
        &&L_SWITCH, &&L_RET, &&L_NEW, &&L_RETAIN, &&L_RELEASE, &&L_RETAINW, &&L_RELEASEW };
    const Ins *pc = code + funcs[0]; int64_t *r = stack; Frame *fp = frames, *const base = frames; Ins i;
#define NEXT do { i = *pc++; goto *L[i.op]; } while (0)
    NEXT;
    L_HALT:   return r[0];
    L_MOV:    r[i.a] = r[i.b]; NEXT;
    L_LDI:    r[i.a] = IMM32(i); NEXT;
    L_LDK:    r[i.a] = consts[i.b]; NEXT;
    L_ADD:    if (__builtin_expect(__builtin_add_overflow(r[i.b], r[i.c], &r[i.a]), 0)) trap("overflow"); NEXT;
    L_ADDI:   if (__builtin_expect(__builtin_add_overflow(r[i.b], (int64_t)S16(i.c), &r[i.a]), 0)) trap("overflow"); NEXT;
    L_SUBI:   if (__builtin_expect(__builtin_sub_overflow(r[i.b], (int64_t)S16(i.c), &r[i.a]), 0)) trap("overflow"); NEXT;
    L_FADD:   r[i.a] = B(D(r[i.b]) + D(r[i.c])); NEXT;
    L_FMUL:   r[i.a] = B(D(r[i.b]) * D(r[i.c])); NEXT;
    L_COUNT:  r[i.a] = ((Arr *)r[i.b])->count; NEXT;
    L_LD1:    { ELEM(1); r[i.a] = e[0]; } NEXT;
    L_LD2:    { ELEM(2); r[i.a] = e[0]; r[i.a + 1] = e[1]; } NEXT;
    L_LD3:    { ELEM(3); r[i.a] = e[0]; r[i.a + 1] = e[1]; r[i.a + 2] = e[2]; } NEXT;
    L_OFLD:   r[i.a] = ((Obj *)r[i.b])->f[i.c]; NEXT;
    L_OFST:   ((Obj *)r[i.a])->f[i.b] = r[i.c]; NEXT;
    L_JNEI:   if (r[i.a] != S16(i.b)) pc += S16(i.c); NEXT;
    L_JZ:     if (!r[i.a]) pc += S16(i.c); NEXT;
    L_INCJLT: { int64_t v = r[i.a] + 1; r[i.a] = v; if (v < r[i.b]) pc += S16(i.c); } NEXT;
    L_CALL:   ENTER(funcs[i.b]); NEXT;
    L_CALLV:  { const int32_t *vt = ((Obj *)r[i.a])->type->vtable; ENTER(vt[i.b]); } NEXT;            // osztaly: a tipus az objektumban
    L_CALLW:  { const int32_t *wt = (const int32_t *)r[i.a + 1]; ENTER(wt[i.b]); } NEXT;              // any P: a tabla az ertek mellett
    L_SWITCH: pc += ((const int32_t *)pc)[r[i.a]]; NEXT;
    L_RET:    { int64_t v = r[i.a]; r[0] = v; if (fp == base) return v; fp--; pc = fp->pc; r = fp->r; } NEXT;
    L_NEW:    r[i.a] = (int64_t)obj_new(&types[i.b]); NEXT;
    L_RETAIN: { Obj *o = (Obj *)r[i.a]; if (o) o->rc++; } NEXT;
    L_RELEASE:{ Obj *o = (Obj *)r[i.a]; if (o && --o->rc == 0) obj_free(o); } NEXT;
    L_RETAINW: if (((const int32_t *)r[i.a + 1])[1]) ((Obj *)r[i.a])->rc++; NEXT;                      // any P: csak dobozolt erteknel
    L_RELEASEW: if (((const int32_t *)r[i.a + 1])[1] && --((Obj *)r[i.a])->rc == 0) obj_free((Obj *)r[i.a]); NEXT;
}

// ---- bajtkod
typedef struct { Ins code[128]; int n; int lab[8]; struct { int at, lab; } fix[32]; int nfix; int32_t fn[8]; } Asm;
static Asm S[16];
static void e(Asm *s, int op, int a, int b, int c) { s->code[s->n++] = (Ins){ (uint16_t)op, (uint16_t)a, (uint16_t)b, (uint16_t)c }; }
static void li(Asm *s, int a, int32_t v) { e(s, LDI, a, (int)((uint32_t)v & 0xffff), (int)((uint32_t)v >> 16)); }
static void j(Asm *s, int op, int a, int b, int lab) { s->fix[s->nfix].at = s->n; s->fix[s->nfix++].lab = lab; e(s, op, a, b, 0); }
static void lab(Asm *s, int l) { s->lab[l] = s->n; }
static Prog fin(Asm *s, const int64_t *k) {
    for (int q = 0; q < s->nfix; q++) s->code[s->fix[q].at].c = (uint16_t)(int16_t)(s->lab[s->fix[q].lab] - s->fix[q].at - 1);
    return (Prog){ s->code, k, s->fn };
}
static int64_t K[1];
static int32_t vtab[3][1], wtab[3][2] = { {0, 0}, {0, 1}, {0, 0} };   // [tipus][metodus] -> kodkezdet; wtab[t][1]: dobozolt-e
static const Type types[] = { {1, 0, vtab[0]}, {2, 0, vtab[1]}, {1, 0, vtab[2]}, {2, 3, NULL} };

Prog prog_sum(int kind) {
    Asm *s = &S[kind]; memset(s, 0, sizeof *s); K[0] = B(3.0);
    enum { OUT, IN };
    li(s, 2, 0); li(s, 3, 0); e(s, COUNT, 5, 1, 0);
    lab(s, OUT); li(s, 4, 0); lab(s, IN);
    switch (kind) {
    case K_INLINE:   e(s, LD1, 8, 1, 4); e(s, FMUL, 8, 8, 8); break;
    case K_DIRECT:   e(s, LD1, 8, 1, 4); e(s, CALL, 8, 1, 0); break;
    case K_CLASS:    e(s, LD1, 8, 1, 4); e(s, CALLV, 8, 0, 0); break;
    case K_CLASS_RC: e(s, LD1, 8, 1, 4); e(s, MOV, 6, 8, 0); e(s, RETAIN, 6, 0, 0); e(s, CALLV, 8, 0, 0); e(s, RELEASE, 6, 0, 0); break;
    case K_ANY:      e(s, LD2, 8, 1, 4); e(s, CALLW, 8, 0, 0); break;
    case K_ANY_RC:   e(s, LD2, 8, 1, 4); e(s, MOV, 6, 8, 0); e(s, MOV, 7, 9, 0); e(s, RETAINW, 6, 0, 0); e(s, CALLW, 8, 0, 0); e(s, RELEASEW, 6, 0, 0); break;
    case K_ENUM:     e(s, LD3, 8, 1, 4); e(s, CALL, 8, 1, 0); break;
    }
    e(s, FADD, 2, 2, 8); j(s, INCJLT, 4, 5, IN); j(s, INCJLT, 3, 0, OUT); e(s, RET, 2, 0, 0);
    s->fn[0] = 0;
    if (kind == K_DIRECT) { s->fn[1] = s->n; e(s, FMUL, 0, 0, 0); e(s, RET, 0, 0, 0); }
    if (kind == K_CLASS || kind == K_CLASS_RC) {
        vtab[0][0] = s->n; e(s, OFLD, 1, 0, 0); e(s, FMUL, 0, 1, 1); e(s, RET, 0, 0, 0);
        vtab[1][0] = s->n; e(s, OFLD, 1, 0, 0); e(s, OFLD, 2, 0, 1); e(s, FMUL, 0, 1, 2); e(s, RET, 0, 0, 0);
        vtab[2][0] = s->n; e(s, OFLD, 1, 0, 0); e(s, LDK, 2, 0, 0); e(s, FMUL, 2, 2, 1); e(s, FMUL, 0, 2, 1); e(s, RET, 0, 0, 0);
    }
    if (kind == K_ANY || kind == K_ANY_RC) {   // egyrekeszes struct helyben, a ketrekeszes Rect dobozban
        wtab[0][0] = s->n; e(s, FMUL, 0, 0, 0); e(s, RET, 0, 0, 0);
        wtab[1][0] = s->n; e(s, OFLD, 1, 0, 0); e(s, OFLD, 2, 0, 1); e(s, FMUL, 0, 1, 2); e(s, RET, 0, 0, 0);
        wtab[2][0] = s->n; e(s, LDK, 2, 0, 0); e(s, FMUL, 2, 2, 0); e(s, FMUL, 0, 2, 0); e(s, RET, 0, 0, 0);
    }
    if (kind == K_ENUM) {
        s->fn[1] = s->n; e(s, SWITCH, 0, 3, 0); int t = s->n; s->n += 2; int32_t off[4] = {0};
        off[0] = s->n - t; e(s, FMUL, 0, 1, 1); e(s, RET, 0, 0, 0);
        off[1] = s->n - t; e(s, FMUL, 0, 1, 2); e(s, RET, 0, 0, 0);
        off[2] = s->n - t; e(s, LDK, 2, 0, 0); e(s, FMUL, 2, 2, 1); e(s, FMUL, 0, 2, 1); e(s, RET, 0, 0, 0);
        memcpy(&s->code[t], off, 16);
    }
    return fin(s, K);
}

// r0 = ismetles, r1 = melyseg; fa epitese, bejarasa, elengedese
Prog prog_trees(int rc) {
    Asm *s = &S[10 + rc]; memset(s, 0, sizeof *s);
    enum { LOOP, REC, LEAF };
    li(s, 2, 0); li(s, 3, 0);
    lab(s, LOOP); e(s, MOV, 4, 1, 0); e(s, CALL, 4, 1, 0); e(s, MOV, 5, 4, 0); e(s, CALL, 5, 2, 0); e(s, ADD, 2, 2, 5); e(s, RELEASE, 4, 0, 0);
    j(s, INCJLT, 3, 0, LOOP); e(s, RET, 2, 0, 0);
    s->fn[1] = s->n;                                              // make(d)
    j(s, JNEI, 0, 0, REC); e(s, NEW, 0, 3, 0); e(s, RET, 0, 0, 0);
    lab(s, REC); e(s, SUBI, 1, 0, 1); e(s, CALL, 1, 1, 0); e(s, SUBI, 2, 0, 1); e(s, CALL, 2, 1, 0);
    e(s, NEW, 3, 3, 0); e(s, OFST, 3, 0, 1); e(s, OFST, 3, 1, 2); e(s, RET, 3, 0, 0);
    s->fn[2] = s->n;                                              // check(n)
    e(s, OFLD, 1, 0, 1); j(s, JZ, 1, 0, LEAF); e(s, OFLD, 2, 0, 0); j(s, JZ, 2, 0, LEAF);   // r1 = jobb, r2 = bal
    if (rc) {
        e(s, RETAIN, 1, 0, 0); e(s, RETAIN, 2, 0, 0); e(s, MOV, 3, 2, 0); e(s, CALL, 3, 2, 0); e(s, MOV, 4, 1, 0); e(s, CALL, 4, 2, 0);
        e(s, RELEASE, 2, 0, 0); e(s, RELEASE, 1, 0, 0); e(s, ADD, 0, 3, 4);
    } else { e(s, CALL, 2, 2, 0); e(s, MOV, 3, 1, 0); e(s, CALL, 3, 2, 0); e(s, ADD, 0, 2, 3); }
    e(s, ADDI, 0, 0, 1); e(s, RET, 0, 0, 0);
    lab(s, LEAF); li(s, 0, 1); e(s, RET, 0, 0, 0);
    return fin(s, K);
}

// ---- bemenet: ugyanaz az alvéletlen sorrend, mint a Swift- es a Lua-oldalon
static int width(int kind) { return kind <= K_CLASS_RC ? 1 : kind == K_ENUM ? 3 : 2; }
Arr *arr_shapes(int kind, int64_t count) {
    int w = width(kind); Arr *a = malloc(sizeof *a); a->rc = 1; a->count = count; a->data = calloc((size_t)(count * w), 8);
    uint32_t seed = 42;
    for (int64_t k = 0; k < count; k++) {
        seed = seed * 1103515245u + 12345u; int t = sorted_order ? (int)(k * 3 / count) : (int)((seed >> 16) % 3); double x = (double)(k % 10 + 1), y = (double)(k % 7 + 1);
        int64_t *p = a->data + k * w;
        if (kind <= K_DIRECT) p[0] = B(x);
        else if (kind == K_ENUM) { p[0] = t; p[1] = B(x); p[2] = B(y); }
        else {
            Obj *o = NULL;
            if (kind <= K_CLASS_RC || t == 1) { o = obj_new(&types[t]); o->f[0] = B(x); if (t == 1) o->f[1] = B(y); }
            p[0] = o ? (int64_t)o : B(x);
            if (w == 2) p[1] = (int64_t)wtab[t];
        }
    }
    return a;
}
void arr_drop(Arr *a, int kind) {
    for (int64_t k = 0; k < a->count; k++) {
        if (kind == K_CLASS || kind == K_CLASS_RC) obj_free((Obj *)a->data[k]);
        if ((kind == K_ANY || kind == K_ANY_RC) && a->data[2 * k + 1] == (int64_t)wtab[1]) obj_free((Obj *)a->data[2 * k]);
    }
    free(a->data); free(a);
}
