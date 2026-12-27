#pragma once
#include <stdint.h>
#include <stddef.h>

// 64 bites utasitas: 16 bit muveleti kod + harom 16 bites operandus.
typedef struct { uint16_t op, a, b, c; } Ins;

// Tomb-objektum: referenciaszamlalo + elemszam + egybefuggo adat.
typedef struct { int64_t rc; int64_t count; uint8_t *data; } ArrObj;

// A sorrendnek egyeznie kell a Swift-oldali `Op` enummal.
enum {
    OP_HALT = 0,
    OP_MOV,      // a = b
    OP_LDI,      // a = imm32(b,c)
    OP_LDK,      // a = consts[b]
    OP_ADD, OP_SUB, OP_MUL, OP_REM,          // a = b op c   (tulcsordulas-ellenorzes)
    OP_LT, OP_LE, OP_EQ,                     // a = b ? c
    OP_JMP,      // pc += imm32(b,c)
    OP_JF,       // ha !a: pc += imm32(b,c)
    OP_CALL,     // a = uj ablak, b = fuggveny
    OP_RET,      // eredmeny: a
    OP_AGET8, OP_ASET8,                      // 1 bajtos elemu tomb, hatarellenorzessel
    OP_ELEM,     // a = &b[c]   (32 bajtos elem, olvasas)
    OP_ELEMM,    // a = &b[c]   (irasra: egyediseg-ellenorzes is)
    OP_FLD, OP_FST,                          // mezo olvasas / iras (c / b = mezoindex)
    OP_FADD, OP_FSUB, OP_FMUL, OP_FNEG,
    OP_FLT,      // a = b < c (Double)
    OP_OR,       // a = b || c (mar kiertekelt logikai ertekek)
    OP_COUNT,    // a = b.count
    // --- csak az optimalizalt kod hasznalja ---
    OP_ADDI, OP_SUBI, OP_REMI,               // kozvetlen operandus: c
    OP_JGE,      // ha a >= b: pc += (int16)c
    OP_JLE,      // ha a <= b: pc += (int16)c
    OP_JGT,      // ha a >  b: pc += (int16)c
    OP_JGEI,     // ha a >= (int16)b: pc += (int16)c
    OP_JNEI,     // ha a != (int16)b: pc += (int16)c
    OP_INCJLT,   // a += 1; ha a < b: pc += (int16)c
    OP_JZ8,      // a tomb b elemere: ha hamis, pc += (int16)c
    OP_FMADD,    // a = a + b * c  (ket kulon kerekites)
    OP_JFLT,     // ha a < b (Double): pc += (int16)c
    OP_JFLE,     // ha a <= b (Double): pc += (int16)c
    OP__N
};

int64_t vm_run_goto(const Ins *code, const int64_t *consts, const int32_t *funcs, int64_t *stack);
int64_t vm_run_switch(const Ins *code, const int64_t *consts, const int32_t *funcs, int64_t *stack);

typedef struct { const Ins *code; const int64_t *consts; const int32_t *funcs; int n; } Program;

Program prog_fib(int optimized);
Program prog_loop(int optimized);
Program prog_sieve(int optimized);
Program prog_particles(int optimized);

ArrObj *arr_bytes(int64_t count, uint8_t fill);
ArrObj *arr_particles(int64_t count);
void arr_free(ArrObj *a);
double now_seconds(void);
int64_t bits_of(double d);
double double_of(int64_t b);
