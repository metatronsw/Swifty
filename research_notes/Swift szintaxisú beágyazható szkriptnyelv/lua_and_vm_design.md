# Lua as the functional yardstick, and the engineering of fast embeddable bytecode VMs

Checked on 2026-12-27. Labels used below: **[vendor]** = published by the maker of the measured software; **[independent]** = published by someone else; **[paper]** = academic publication; **[my calculation]** = computed for these notes from the cited numbers. Benchmark dates and hardware are given where the source states them; where it does not, that is said.

## 1. Lua 5.4 and 5.5: release status, full feature and library list, C API, sandboxing, size, license

### Takeaway
Lua 5.5 (current: 5.5.1) is the yardstick: eight value types, one data structure (the table), closures, coroutines, metatables, protected calls, modules and a standard library of about 150 names, in about 32,000 lines of MIT-licensed C. For a strict Swift subset most of this maps to arrays, dictionaries, structs, enums and `throws`; coroutines, metatables and run-time `load` are the parts that need an explicit decision.

### Cited Findings

**Release status**
- Lua 5.4 was released on 29 Jun 2020; its last release is 5.4.9 (25 Aug 2026) and no further 5.4 releases are planned. Lua 5.5 was released on 22 Dec 2025; the current release is 5.5.1 (3 Aug 2026). [Lua version history](https://www.lua.org/versions.html)
- Timeline: 5.4.7 on 25 Jun 2024, 5.4.8 on 4 Jun 2025, 5.5 beta on 30 Jun 2025, 5.5 release candidate on 14 Nov 2025. [Lua news](https://www.lua.org/news.html)

**What changed**
- 5.4 added: a generational GC mode, to-be-closed variables, `const` variables, several user values per userdata, a new `math.random`, a warning system, new semantics for the integer `for` loop, `coroutine.close`; string-to-number coercion moved out of the core into the string library. [Lua 5.4 readme](https://www.lua.org/manual/5.4/readme.html)
- 5.5 added: declarations for global variables, named vararg tables, read-only `for` loop variables, float printing that round-trips, `table.create`, external strings (string memory not managed by Lua), `luaL_openselectedlibs` (open only chosen libraries), incremental major collections, more compact arrays (about 60% less memory for large arrays), and static binaries (a loaded binary chunk can reuse its own memory). [Lua 5.5 readme](https://www.lua.org/manual/5.5/readme.html)
- Trend worth noting: even Lua moved towards more static checking (declared globals in 5.5, `const` in 5.4). Sources as above.

**Language scope** (all from the [Lua 5.5 manual](https://www.lua.org/manual/5.5/manual.html))
- Eight basic types: nil, boolean, number, string, function, userdata, thread, table.
- Numbers have two subtypes: 64-bit integers that wrap on overflow, and 64-bit floats. A build option (`LUA_32BITS`) switches to 32-bit numbers.
- Strings are immutable, 8-bit clean and encoding-agnostic.
- Tables are the only data structure: heterogeneous associative arrays that also act as arrays, records, sets, modules and objects.
- Functions are first-class values with lexical scoping (upvalues), several results and variable arguments.
- Control flow: `if`, `while`, `repeat`, numeric and generic `for`, `goto`, `break`; also multiple assignment, bitwise operators, integer division.
- Metatables let a program define operators, indexing, calling, length, comparison, concatenation, closing, finalising and more for a value.
- Coroutines are independent threads of execution scheduled cooperatively; they are not OS threads.
- Error handling uses `error`, `pcall` and `xpcall`; to-be-closed variables give scoped cleanup.
- Garbage collection is automatic, with an incremental and a generational mode, finalisers (`__gc`) and weak tables (`__mode`).
- Full userdata (a block managed by Lua, with a metatable) and light userdata (a plain C pointer) carry host objects.

**Standard library, by name** (names from the [Lua 5.5 manual index](https://www.lua.org/manual/5.5/); counts are [my calculation], 150 entries in total)
- Basic (26): `_G _VERSION assert collectgarbage dofile error getmetatable ipairs load loadfile next pairs pcall print rawequal rawget rawlen rawset require select setmetatable tonumber tostring type warn xpcall`
- `string` (17): `byte char dump find format gmatch gsub len lower match pack packsize rep reverse sub unpack upper`
- `table` (8): `concat create insert move pack remove sort unpack`
- `math` (29): `abs acos asin atan ceil cos deg exp floor fmod frexp huge ldexp log max maxinteger min mininteger modf pi rad random randomseed sin sqrt tan tointeger type ult`
- `utf8` (6): `char charpattern codepoint codes len offset`
- `coroutine` (8): `close create isyieldable resume running status wrap yield`
- `io` (14, plus 7 file methods): `close flush input lines open output popen read stderr stdin stdout tmpfile type write`; file methods `close flush lines read seek setvbuf write`
- `os` (11): `clock date difftime execute exit getenv remove rename setlocale time tmpname`
- `package` (8): `config cpath loaded loadlib path preload searchers searchpath`
- `debug` (16): `debug gethook getinfo getlocal getmetatable getregistry getupvalue getuservalue sethook setlocal setmetatable setupvalue setuservalue traceback upvalueid upvaluejoin`
- Metamethods and metafields (29, counted separately): `__add __sub __mul __div __mod __pow __unm __idiv __band __bor __bxor __bnot __shl __shr __concat __len __eq __lt __le __index __newindex __call __close __gc __mode __name __tostring __metatable __pairs`

**C API**
- The host exchanges values with Lua through a virtual stack; the API also offers C closures, a registry, continuations (so that a yield can cross a C call) and a debug interface with hooks. [Lua 5.5 manual](https://www.lua.org/manual/5.5/manual.html)
- Size: 124 functions and macros in the core API and 69 in the auxiliary library. [Lua 5.5 manual index](https://www.lua.org/manual/5.5/), [my calculation]

**Sandboxing by environment**
- Every global name `x` is translated to `_ENV.x`, `_ENV` can be any table, and `load` accepts an environment table. A host therefore restricts a script by giving it a table that contains only the permitted functions. [Lua 5.5 manual](https://www.lua.org/manual/5.5/manual.html)

**Size, implementation, license**
- Lua 5.5.1 source is 390 KB compressed and 1.5 MB unpacked, about 32,000 lines of C. On 64-bit Linux the interpreter with all standard libraries is 293 KB and the library is 484 KB. License: MIT. [About Lua](https://www.lua.org/about.html) [vendor]
- Lua 5.5 has 85 opcodes in fixed 32-bit instructions. [lopcodes.h, 5.5](https://www.lua.org/source/5.5/lopcodes.h.html) ([my calculation] of the opcode count)
- It dispatches with computed goto when built with a GCC-compatible compiler and with a `switch` otherwise. [lvm.c, 5.5](https://www.lua.org/source/5.5/lvm.c.html)

### Inferences
Mapping of the yardstick to a strict Swift subset (my judgement, based on ordinary Swift semantics, not on a source above):

| Lua feature | Natural Swift-subset counterpart | Decision needed |
|---|---|---|
| Table as array, map, record | `Array`, `Dictionary`, `struct` | No; typed containers replace it |
| Tagged variants by convention | `enum` with payloads, `switch` | No; stronger than Lua |
| nil | `Optional` | No |
| Closures with shared upvalues | Swift closures (capture by reference) | Affects memory management, see section 7 |
| Several results, varargs | Tuples; variadic parameters | Tuples suffice for a first version |
| `pcall` / `error` | `throws`, `try`, `do`/`catch` | Traps (overflow, index out of range) must still be catchable by the host |
| Metatables | Methods and operator functions on structs | Leave out dynamic metatables; they contradict strict static typing |
| Coroutines | None in synchronous Swift source | Yes. Either host-driven suspension of the whole script, or none. A script-level `yield` would not compile as Swift |
| `load`, `dofile` at run time | None | Offer in the host API, not in the language |
| `goto` | Labelled `break` / `continue` | No |
| Integer overflow wraps | Swift `+` traps; `&+` wraps | Must follow Swift, or a script would behave differently in the two worlds |
| Weak tables, finalisers | Not needed without reference types | No |
| `io`, `os`, `package`, `debug` | Host-provided functions | Leave out by default; every sandboxed embedding removes most of them (section 3) |

- The core worth matching is roughly basic + string + table + math + utf8, about 86 names, of which many disappear in a typed language (`rawget`, `type`, `next`, `select` and so on).

### Gaps
- Lua's own statement that it is the fastest interpreted scripting language is a self-claim on its About page without numbers; Luau and LuaJIT data below contradict it.
- Library and API counts are my own counts from the index page; the manual itself gives no totals.

## 2. Precompiled Lua chunks: speed, portability, danger of malicious bytecode

### Takeaway
Precompiling makes Lua load faster, not run faster, because Lua always compiles to bytecode before running. Bytecode files are not portable, not stable across versions and unsafe if they come from an untrusted source.

### Cited Findings
- Speed: the `luac` manual page says "Precompiling does not imply faster execution". The benefits it lists are faster loading, protection of source from accidental changes, and syntax checking ahead of time. [luac manual page](https://www.lua.org/manual/5.4/luac.html)
- Size: precompiled files are not necessarily smaller than the source. Debug information can be stripped with `-s`. [luac manual page](https://www.lua.org/manual/5.4/luac.html)
- Portability: precompiled files do not work across different architectures, and the internal format is likely to change with each version. [luac manual page](https://www.lua.org/manual/5.4/luac.html) The 5.5 manual repeats that precompiled chunks are not compatible between Lua versions. [Lua 5.5 manual, section 8](https://www.lua.org/manual/5.5/manual.html)
- `string.dump` returns a function as a binary chunk, optionally without debug information; the reloaded function gets fresh upvalues. [Lua 5.5 manual](https://www.lua.org/manual/5.5/manual.html)
- Danger: `load` does not check that a binary chunk is consistent, and a crafted chunk can crash the interpreter. The `mode` argument ("b", "t" or "bt", default "bt") lets the host refuse binary chunks. [Lua 5.5 manual](https://www.lua.org/manual/5.5/manual.html)
- History: Lua 5.1 had a bytecode verifier; 5.2 dropped it. [Lua 5.2 readme](https://www.lua.org/manual/5.2/readme.html) A Lua author wrote in March 2009 that after several published exploits a dependable verifier would have to be much more complicated and might need costly run-time checks, so they preferred to let applications reject binary input. [lua-l, 4 Mar 2009](https://lua-users.org/lists/lua-l/2009-03/msg00039.html) He confirmed the removal and its reason in October 2011. [lua-l, 30 Oct 2011](https://lua-users.org/lists/lua-l/2011-10/msg01216.html)
- Embedding without a compiler: the Lua 5.0 paper reports that the compiler was about 30% of the core, and that an application can ship without it and run only precompiled chunks. [The Implementation of Lua 5.0 (2005)](https://www.lua.org/doc/jucs05.pdf) [paper]
- Luau goes further and removes bytecode loading from the script API altogether, because its bytecode is hard to validate. [Luau sandbox page](https://luau.org/sandbox) AngelScript also leaves authentication of saved bytecode to the application (section 4).

### Inferences
- The wish for "optional bytecode for maximum performance" rests on a common misunderstanding. Run-time speed comes from the VM and the instruction set, and is the same whether the bytecode was produced a millisecond ago or at build time. What a bytecode file buys is shorter start-up, no compiler in the shipped app if wanted, and source that is not shipped in clear text.
- A real speed step beyond the interpreter would be ahead-of-time translation to native code at the developer's build. For a strict Swift subset that is unusually simple: the script is already valid Swift and can be compiled into the app. daslang uses the same idea by generating C++ (section 4).
- Recommended format rules: version number and content hash in the header, exact version match on load, recompile from source on mismatch, and either a signature or a verifier for any file that did not ship inside the app bundle.
- A statically typed bytecode with structured frames is much easier to verify than Lua's; WebAssembly shows it can be done in one pass (section 8).

### Gaps
- No official Lua number was found for how much faster loading a precompiled chunk is.

## 3. Luau: types, bytecode and interpreter techniques, performance, sandboxing, license, embedding

### Takeaway
Luau is the best public example of a fast, portable, sandboxed interpreter in C++ with no assembly. Its types are gradual and hardly used by the interpreter, so its speed comes from bytecode design and data layout. It refuses untrusted bytecode and offers an interrupt hook, but no default time or memory limit.

### Cited Findings

**Type system**
- Luau started from Lua 5.1 at Roblox (which used Lua from about 2006) and adds a gradual type system plus a rewritten interpreter; the stated result is performance close to LuaJIT's interpreter while staying in C-family code. [Why Luau](https://luau.org/why) [vendor]
- There are three checking modes per file, with `--!nonstrict` as the default and `--!strict` as the stricter one. Types produce warnings and errors for the developer before the code runs. [Luau types](https://luau.org/types)
- Type information is used only for small local optimisations in the compiled bytecode today. [Luau performance](https://luau.org/performance) [vendor]

**Bytecode and interpreter techniques** (all from [Luau performance](https://luau.org/performance) [vendor] unless noted)
- 32-bit instruction words, some followed by one extra word; up to 255 registers per function and 200 upvalues. The authors do not treat bytecode as a lasting storage format: support for old versions is dropped over time. [Bytecode.h](https://github.com/luau-lang/luau/blob/master/Common/include/Luau/Bytecode.h)
- Computed goto where available, otherwise a `switch`. [lvmexecute.cpp](https://github.com/luau-lang/luau/blob/master/VM/src/lvmexecute.cpp)
- The core loop plus built-ins compile to about 16 KB on x64, so half of a typical 32 KB instruction cache stays free.
- A compiler with several passes over a syntax tree, measured at 950,000 lines per second on one Ryzen 5900X core.
- Field access uses inline caching with a hash slot predicted by the compiler; global chains such as `math.max` are resolved at load time; method calls and common built-ins have dedicated instructions.
- Values take 16 bytes with an explicit type tag (no NaN tagging). A vector of three 32-bit floats is a native value type.
- At least 90% of captured variables are never changed after capture, so they are copied into the closure and need no separate allocation. Closures without changing captures are cached and reused.
- No debugger hooks in the main loop: breakpoints patch the bytecode, and single-stepping uses a second copy of the loop.
- Custom allocator with size classes; incremental GC with a feedback-controlled pace; sweeping page by page is stated to be 2–3 times faster than a linked-list sweep and to save 16 bytes per object. The atomic phase can still pause for up to tens of milliseconds on large heaps.
- An optional native code generator exists for x64 and arm64.

**Published performance**
- The Luau page claims to match LuaJIT's interpreter on some workloads and to be noticeably faster than Lua 5.x including 5.4, but gives no table or multiplier. [Luau performance](https://luau.org/performance) [vendor]
- Third-party numbers come from daslang's author, who is a competitor of both. On an M1 Max (13 Sep 2026, Luau 0.736, Lua 5.5.1, LuaJIT 2.1 with JIT off, 16 tests), Luau was 1.56 times faster than Lua 5.5.1 in geometric mean and faster than the LuaJIT interpreter. On a Ryzen 7 PRO 8700GE (Linux) Luau was 1.51 times and the LuaJIT interpreter 1.37 times faster than Lua. [dasProfile](https://github.com/borisbat/dasProfile), geometric means are [my calculation]
- With its native code generator Luau takes 39.6 ms on the recursive Fibonacci test against 76.2 ms interpreted (same source, M1 Max).

**Sandboxing** ([Luau sandbox page](https://luau.org/sandbox))
- Removed: `io`, `package`, `dofile`, `loadfile`, `string.dump` and loading of bytecode. `os` keeps only `clock`, `date`, `difftime`, `time`; `debug` keeps only `traceback` and `info`.
- Untrusted bytecode is refused because it is hard to validate and could be used for exploits; bytecode sent over a network should be signed or encrypted.
- Built-in libraries are read-only, and each script gets its own global table that falls back to the shared one. Scripts cannot define `__gc` finalisers; only the host can attach destructors.
- The host can install an interrupt function. The VM guarantees to call it at every function call and loop iteration, so an endless loop can be stopped. Roblox Studio uses a 10-second limit.
- There is no memory limit by default. The host can set one for Luau's own allocations, but not for memory that host functions allocate on a script's behalf.
- The security policy covers scripts given as source; it does not promise termination, and bytecode must come from the Luau compiler. [SECURITY.md](https://github.com/luau-lang/luau/blob/master/SECURITY.md)

**License and embedding**
- MIT license. The runtime needs C++11, the compiler and type analysis C++17. Compiler and VM are separate libraries; the host calls `luau_compile`, `luau_load`, then `luaL_sandbox` and `luaL_sandboxthread`. [Luau repository](https://github.com/luau-lang/luau)
- Release 0.751 is dated 18 Dec 2026; experimental classes were added during 2026. [Luau releases](https://github.com/luau-lang/luau/releases)

### Inferences
- Techniques that transfer directly: capture by value when the variable never changes (a Swift compiler front end knows this for every `let`), an interrupt check at calls and loop back-edges, read-only shared libraries, debugging by patching instead of testing a flag in the main loop.
- Techniques that a strictly typed language does not need: type tags in values, inline caching and predicted hash slots. Field offsets of structs are known at compile time.
- Expect roughly 1.5 times Lua 5.5 from a carefully built, dynamically typed interpreter in portable code. LuaJIT Remake reports more (2.79 times, section 5), but against the older Lua 5.1 and with generated handlers. Static types in the instruction set (section 4) are the other way to go further.

### Gaps
- No independent head-to-head of Luau against Lua 5.5 and LuaJIT was found; the only complete table is from a competitor.
- A forum post about "ulua" (a Rust reimplementation) and arXiv paper 2601.16670 were seen only as search excerpts, not opened; they are not used here.

## 4. Statically typed embeddable languages: Umka, AngelScript, daslang

### Takeaway
Static types help only if the compiler turns them into typed instructions and unboxed data. daslang does this and its author measures it about 4.6 times faster than Lua 5.5.1; Umka is just as statically typed, but decides on the type at run time and is about 2 times slower than Lua 5.4 in its own author's table.

### Cited Findings

**daslang (formerly daScript)**
- Design: the interpreter runs a tree of typed nodes, not bytecode. Data has the same layout as in C++, so calls to the host need no conversion or boxing, and static types allow unboxed code without run-time type checks. The collector is meant to run rarely, with manual deletion available. For platforms that forbid JIT, including consoles and iOS, scripts are translated ahead of time to C++; functions that changed since then fall back to the interpreter, detected by a hash. [Design philosophy](https://github.com/GaijinEntertainment/daScript/blob/master/skills/design_philosophy.md) [vendor]
- Benchmarks by daslang's author, median of 5 runs, MacBook with M1 Max, 13 Sep 2026, AppleClang 21, daslang 0.6.4, Luau 0.736, Lua 5.5.1, LuaJIT 2.1 with JIT off. Times in milliseconds, lower is better. [dasProfile](https://github.com/borisbat/dasProfile) [vendor]

| Test | daslang interpreter | Luau | Lua 5.5.1 | LuaJIT, JIT off |
|---|---|---|---|---|
| Fibonacci, recursive | 43.3 | 76.2 | 67.2 | 53.5 |
| Fibonacci, loop | 32.4 | 86.4 | 46.5 | 77.3 |
| n-bodies | 9.18 | 34.3 | 41.7 | 33.0 |
| Mandelbrot | 2.05 | 35.6 | 68.1 | 44.2 |
| Particles | 0.855 | 27.5 | 44.3 | 27.2 |
| Spectral norm | 27.0 | 35.8 | 60.5 | 67.6 |
| Sort | 15.1 | 47.5 | 58.1 | 58.2 |
| Queen | 0.933 | 2.52 | 1.41 | 2.20 |
| Dictionary | 14.3 | 22.6 | 41.4 | 21.0 |
| Calls into the host | 2.49 | 13.2 | 12.4 | 35.6 |
| Primes | 22.0 | 65.3 | 74.5 | 194.6 |
| Tree | 28.9 | 30.1 | 34.7 | 32.1 |
| SHA-256 | 2.79 | 12.0 | 68.8 | 244 |

- Over all 16 tests, Lua 5.5.1 needs 4.66 times the time of daslang's interpreter on the M1 Max (range 1.20 to 51.85) and 4.57 times on a Ryzen 7 PRO 8700GE. Call-heavy recursion gains least: 1.55 times on the M1 Max and 1.01 times on the Ryzen. Source as above, geometric means are [my calculation]
- Ahead-of-time output is close to native: recursive Fibonacci takes 4.17 ms against 3.92 ms for C++ (M1 Max). Start-up is slower than Lua's: 18.7 ms against 3.9 ms. Source as above [vendor]
- License BSD-3-Clause. The site claims one-line native binding and much cheaper host calls than its peers. [daslang.io](https://daslang.io/) [vendor]

**Umka**
- Statically typed, Go-like syntax, C99, BSD-2-Clause, with fibers, closures and structs and arrays laid out as in C. [Umka repository](https://github.com/vtereshkov/umka-lang)
- VM (v2.0): stack machine with about 41 generic opcodes and untagged 8-byte slots. Each instruction also carries an operator, a type kind and a pointer to the type. [umka_vm.h](https://github.com/vtereshkov/umka-lang/blob/v2.0/src/umka_vm.h) One opcode covers all binary operators: the handler first branches on the type and then on the operator, at run time. The main loop is a plain `switch` that also checks stack space and the GC request before every instruction. [umka_vm.c](https://github.com/vtereshkov/umka-lang/blob/v2.0/src/umka_vm.c)
- Results published by Umka's maintainer on 21 Jun 2025, hardware not stated, in seconds (Lua 5.4 / Umka): loop with a global 26 / 70; loop with a local 9 / 70; Fibonacci(40) 10 / 17; string building 18 / 36; trees 0.6 / 0.7 and 8 / 8. In geometric mean Umka is 2.08 times slower. He had earlier called the VM not optimised enough, and had cautioned that a stack machine and a register machine are hard to compare one to one (Jan 2024). The figures predate v2.0. [Umka issue 163](https://github.com/vtereshkov/umka-lang/issues/163) [vendor], mean is [my calculation]
- Binding: a host function has the form `void f(UmkaStackSlot *params, UmkaStackSlot *result)`, registered by name; structs arrive in C layout. Switches turn off file access and native modules, and a call reports memory use. [Umka API](https://github.com/vtereshkov/umka-lang/blob/master/doc/api.md)

**AngelScript**
- Version 2.39.0 is dated 9 Nov 2026. [Change log](https://www.angelcode.com/angelscript/changes.php) The manual argues that strong typing allows faster execution because fewer types have to be examined at run time. [Overview](https://www.angelcode.com/angelscript/sdk/docs/manual/doc_overview.html) [vendor]
- The instruction set shows how static types change bytecode: separate instructions per operand type, for example `ADDi`, `ADDf`, `ADDd`, `ADDi64`, comparisons `CMPi`, `CMPu`, `CMPf`, `CMPd`, forms with a constant operand such as `ADDIi`, 27 conversion instructions, and fused loads such as `LoadThisR`. Arithmetic takes two variables and writes to a third, so it is register-like. Copying an object handle has its own instruction that updates the reference count. [Byte code instructions](https://www.angelcode.com/angelscript/sdk/docs/manual/doc_adv_jit_1.html)
- Native binding: the host registers a C++ function with a declaration string and its real calling convention, or uses a generic convention that is portable. [Registering functions](https://www.angelcode.com/angelscript/sdk/docs/manual/doc_register_func.html)
- Saved bytecode loads faster and is smaller to transfer. It is platform independent but not compatible between library versions, and the engine does not validate it, so the application must authenticate it. A build without the compiler is possible. [Precompiled byte code](https://www.angelcode.com/angelscript/sdk/docs/manual/doc_adv_precompile.html)

### Inferences
- Lesson for the instruction set: one instruction per operation and type (`addInt`, `addDouble`, `ltIntJump`), chosen by the compiler. Umka is the counter-example: static types alone do not make a VM fast.
- Static types also remove the need for value tags: a slot is 8 raw bytes, half of Luau's 16. Structs can live directly in consecutive slots.
- Recursive calls gain least from static types. The call sequence deserves as much design work as arithmetic: overlapping register windows, no heap allocation per frame, no C or Swift recursion per script call.
- A tree of typed nodes is a serious alternative for a prototype, because daslang beats the bytecode interpreters in its own suite. It cannot be stored as compactly as bytecode, though, and it uses the native stack, which makes suspension and stack limits harder. Bytecode fits the stated requirement better.
- Treat the 4.6 as an upper estimate. It is a vendor benchmark, and three tests lie far outside the rest (particles 52 times, Mandelbrot 33 times, SHA-256 25 times; the reason was not investigated). Without these three, the other ten tests in the table give about 2.4 times [my calculation], which is a more prudent target for a typed interpreter.

### Gaps
- Umka's README shows its benchmark only as an image (400 x 400 matrix multiplication, AMD A4-3300M, Windows 7); the values were not readable as text. No Umka 2.0 numbers were found.
- No official or recent benchmark of AngelScript against Lua was found. One search excerpt of an undated community table put AngelScript about 1.5 times slower than Lua on Fibonacci; the page was not opened, so treat it as unverified ([scriptorium copy](https://github.com/diego3/scriptorium)).

## 5. Dispatch without JIT, and register versus stack bytecode

### Takeaway
For small typed instructions, tail-call threading is more than twice as fast as a `switch` loop on Apple Silicon (4,286 against 1,765 CoreMark in one interpreter on one machine). For heavy, dynamically typed instructions as in CPython the gain is only a few percent. Register bytecode is better supported by evidence than stack bytecode, at the price of about a quarter more code size.

### Cited Findings

**Why no JIT**
- LuaJIT disables its JIT compiler on iOS because ordinary iOS apps may not generate code at run time; only its interpreter remains, which its documentation calls faster than plain Lua but much slower than the JIT. [LuaJIT installation](https://luajit.org/install.html) [vendor]

**Controlled comparison of dispatch methods**
- Wasmi 2.0 (a WebAssembly interpreter in Rust) can be built with four dispatch methods that share all other code. CoreMark on an Apple M2 Pro, Aug 2026, higher is better: call loop 1,135; `switch` loop 1,765; indirect threading (opcode plus jump table, tail calls) 3,960; direct threading (handler address in the code, tail calls) 4,286. [Chart data](https://wasmi-labs.github.io/blog/posts/wasmi-v2.0/resources/coremark/configs/apple-m2-pro.svg), [Wasmi 2.0 post, 1 Sep 2026](https://wasmi-labs.github.io/blog/posts/wasmi-v2.0/) [vendor]
- That is 2.24 times (indirect) and 2.43 times (direct) the `switch` loop. The text says indirect threading is about 10–15% slower than direct but needs much less memory for code; the chart shows a gap of 8%. Same sources, ratios are [my calculation]
- The same post warns that compilers can undo the benefit. A new Rust optimisation merged the two exits of conditional branches into one jump. Fixing it raised Wasmi from about 2,800 to over 4,200 points, and Stitch had lost about 30% for the same reason. [Wasmi 2.0 post](https://wasmi-labs.github.io/blog/posts/wasmi-v2.0/) [vendor]

**CPython and the LLVM 19 correction**
- Python 3.14 has an optional interpreter with tail calls between small C functions. The documentation reports 3–5% in geometric mean on pyperformance over a Clang 19 build without it; it needs Clang 19 or newer on x86-64 or AArch64. [What's New in Python 3.14](https://docs.python.org/3.14/whatsnew/3.14.html) [vendor]
- The first announcement had said 10–15%. Nelson Elhage showed on 9 Mar 2025 that most of this was a regression in LLVM 19, which had merged the dispatch jumps (332 indirect jumps became 3). Against Clang 18 the tail-call version was 1.03 times faster on an i5-13500 and equal on an M1 MacBook Air. He also measured only about 1–2% between `switch` and computed goto. [Elhage's analysis](https://blog.nelhage.com/post/cpython-tail-call/) [independent]
- Later results are better again: about 5% over computed goto on AArch64 macOS with Xcode's Clang, and about 15% over `switch` on Windows. The explanation offered is that many small functions suit compiler heuristics better than one function of 12,000 lines. [Ken Jin, 24 Dec 2025](https://fidget-spinner.github.io/posts/no-longer-sorry.html) [vendor: CPython developer]
- For Python 3.15 the documentation reports 15–20% over `switch` on a Ryzen 7 5800X with Visual Studio. [What's New in Python 3.15](https://docs.python.org/3.15/whatsnew/3.15.html) [vendor]

**Compiler support in C**
- Clang's `musttail` guarantees a tail call on all targets even without optimisation; caller and callee must have matching signatures and calling conventions. `preserve_none` leaves almost all registers to the callee and passes more arguments in registers, on x86-64 and AArch64 only, and its ABI is declared unstable. [Clang attribute reference](https://clang.llvm.org/docs/AttributeReference.html)

**Best known interpreters without JIT**
- wasm3 (C): each operation is a C function with a fixed signature, the VM's registers are kept in CPU registers as arguments, and each function ends in a tail call. [wasm3 design](https://github.com/wasm3/wasm3/blob/main/docs/Interpreter.md) Results that the project itself marks as measured in 2019–2020: fib(40) takes 3.83 s in wasm3, 1.15 s in LuaJIT with its JIT and 16.65 s in Lua 5.1. That table names no hardware, but the wasm3 value equals the one listed for an i5-8250U under Linux, where native C takes 0.23 s. [wasm3 performance](https://github.com/wasm3/wasm3/blob/main/docs/Performance.md) [vendor]
- LuaJIT Remake generates its interpreter from C++ descriptions using tail calls and a register-rich calling convention. The 2022 post reports 28% faster than LuaJIT's hand-written interpreter and 171% faster than standard Lua 5.1 over 34 benchmarks. [Blog, 22 Nov 2022](https://sillycross.github.io/2022/11/22/2022-11-22/) The later paper gives 1.31 times LuaJIT's interpreter and 2.79 times Lua 5.1 over 44 benchmarks. [Deegen paper](https://arxiv.org/abs/2411.11469) [vendor: same author]

**Register versus stack**
- Lua 5.0 moved from stack to register code. Isolating that step on a Pentium IV (Linux 2.6, gcc 3.3), run time fell to 44% on a simple loop (1.23 s to 0.54 s), 72% on Fibonacci (0.95 s to 0.68 s) and 88% on a sieve, but only to 97–98% on heap sort and matrix tests. [The Implementation of Lua 5.0 (2005)](https://www.lua.org/doc/jucs05.pdf) [paper], percentages are [my calculation]
- Shi and co-authors translated Java bytecode to register code: more than 46% fewer executed instructions, 26% larger code. On AMD64 the speed-up was 1.48 with `switch` dispatch and 1.15 with the most efficient dispatch. They note that generating stack code is simpler. [ACM TACO, Jan 2008](https://mural.maynoothuniversity.ie/10185/1/KC-Virtual-2008.pdf) [paper]
- Wasmi's change to register code (v0.32, 28 May 2024) raised CoreMark from 884 to 1,577 on an M2 Pro, from 657 to 1,457 on an EPYC 7763, from 944 to 1,779 on a Threadripper 3990X and from 1,759 to 2,979 on an i7-14700K. Recursive Fibonacci did not improve noticeably. [Wasmi 0.32 post](https://wasmi-labs.github.io/blog/posts/wasmi-v0.32) [vendor]

### Inferences
- The contradiction between "2.4 times" (Wasmi) and "1–5%" (CPython) is explained by the work per instruction. In CPython an instruction does type checks, calls and reference counting, so dispatch is a small share. In a strictly typed VM an `addInt` is one machine instruction and dispatch dominates. The planned language belongs to the second group, so dispatch matters.
- Recommended bytecode: register-based, three operands, untagged 64-bit slots, typed operations, combined compare-and-branch, and forms with a constant operand.
- Order of work: first a portable `switch` loop (also needed as the fallback), then tail-call threading behind the same instruction definitions. Wasmi and WasmKit both keep several modes from a single source.
- Compiler updates can silently cost 30–50%. A performance test per release, and a look at the machine code of a few hot handlers, belong in the build process.

### Gaps
- Hardware for the Deegen paper's figures was not captured; the paper's numbers were read from its abstract, not from its tables.
- Which Apple Clang versions support `preserve_none` when building for iOS was not confirmed. That CPython's tail-call build works with Xcode's Clang on macOS suggests it is present there.

## 6. Writing an interpreter core in Swift: WasmKit and the costs of ARC, exclusivity and enums

### Takeaway
A core written in Swift can match or beat C interpreters: WasmKit 0.4.0 scores 5,360 in CoreMark on an M4 Max against 4,137 for the C interpreter wasm3. This needs a thin C layer for the tail calls, raw pointers and no ARC in the hot path; its pure-Swift `switch` mode reaches less than half of that speed.

### Cited Findings

**What WasmKit is**
- A WebAssembly runtime in Swift under the MIT license; version 0.5.1 is dated 3 Dec 2026. It needs Swift 6.3, supports iOS 18 and macOS 15 or later, and can be built with Embedded Swift. [WasmKit repository](https://github.com/swiftwasm/WasmKit) Its command-line tool ships with the Swift toolchains from swift.org since Swift 6.2. [WasmKit 0.4.0 post](https://katei.dev/blog/2026/09/18/wasmkit-0-4-0/)

**Speed against interpreters written in C and Rust**
- CoreMark, 18 Sep 2026, published by WasmKit's maintainer, higher is better. [WasmKit 0.4.0 post](https://katei.dev/blog/2026/09/18/wasmkit-0-4-0/); chart data for [M4 Max](https://katei.dev/assets/images/wasmkit-040-coremark-m4max.svg), [M2 Air](https://katei.dev/assets/images/wasmkit-040-coremark-m2air.svg), [Ryzen 9 5900HX](https://katei.dev/assets/images/wasmkit-040-coremark-ryzen.svg) [vendor]

| Interpreter | Language | M4 Max | M2 Air | Ryzen 9 5900HX |
|---|---|---|---|---|
| WasmKit 0.4.0 | Swift + C layer | 5,360 | 4,249 | 2,854 |
| Wasmi v2 | Rust | 5,357 | 4,193 | 2,538 |
| Stitch | Rust | 4,813 | 2,980 | 1,855 |
| wasm3 (eager) | C | 4,137 | 2,799 | not listed |
| WAMR, fast interpreter | C | 3,196 | 2,233 | 1,992 |
| WasmKit 0.3.1 | Swift + C layer | 3,308 | 2,643 | 1,857 |
| Wasmtime Pulley | Rust | 2,554 | 1,378 | 1,631 |
| JavaScriptCore (IPInt) | not checked | 1,883 | 1,314 | not listed |

- WasmKit 0.4.0 is thus 1.30 times (M4 Max) and 1.52 times (M2 Air) as fast as wasm3. [my calculation] A separate run by Wasmi's author on an M2 Pro has no WasmKit, but gives a similar order for the others: Wasmi v2 4,273, Stitch 3,039, wasm3 2,866, WAMR 2,378. [Chart data](https://wasmi-labs.github.io/blog/posts/wasmi-v2.0/resources/coremark/runtimes/apple-m2-pro.svg) [vendor]
- Version 0.4.0 needs about half the time of 0.3.1 (geometric mean 0.506 on the M4 Max, 0.503 on the M2 Air, 0.523 on the Ryzen). [WasmKit 0.4.0 post](https://katei.dev/blog/2026/09/18/wasmkit-0-4-0/) [vendor]

**What is in C, and why**
- Swift has neither computed goto nor guaranteed tail calls. Each handler is therefore a small `static inline` C function in a header, which calls the operation's body written in Swift (inlined into it) and then tail-calls the next handler, using Swift's own calling conventions for async functions. One big C function with computed goto was tried and dropped, because the compiler kept spilling the key registers. [WasmKit design document](https://github.com/swiftwasm/WasmKit/blob/main/Documentation/RegisterMachine.md)
- The C signature carries stack pointer, program counter, memory base and size, plus one integer and one floating-point accumulator, so these values stay in CPU registers. [WasmKit 0.4.0 post](https://katei.dev/blog/2026/09/18/wasmkit-0-4-0/)
- Embedded Swift builds cannot use this method and must use the Swift `switch` loop. [PR 395](https://github.com/swiftwasm/WasmKit/pull/395)
- Guaranteed tail calls have been pitched for Swift (Feb 2024), but the thread shows no accepted feature. [Swift Forums](https://forums.swift.org/t/pitch-syntactic-tail-calls-stc/69921)

**Pure Swift against Swift with the C layer (same machine, M4 Max)**
- During September 2026 the C-threaded mode rose from 3,327 to 5,366 CoreMark, the pure Swift `switch` mode from 1,812 to 2,187. [PR 435](https://github.com/swiftwasm/WasmKit/pull/435), [PR 465](https://github.com/swiftwasm/WasmKit/pull/465) [vendor]
- After a further fix in October the `switch` mode reached 2,321–2,363, later about 2,460, against 5,155–5,366 for the C-threaded mode. The threaded mode is thus about 2.1–2.4 times faster. Part of the gap is that the `switch` mode has no accumulator registers. [PR 493](https://github.com/swiftwasm/WasmKit/pull/493), [PR 504](https://github.com/swiftwasm/WasmKit/pull/504), ratio is [my calculation]

**What was slow in Swift, and the fixes**

| Problem | Measured effect | Fix | Source |
|---|---|---|---|
| ARC, copy-on-write arrays, instructions as non-trivial enums, stack that grows | Whole test 1,644.8 s to 295.5 s (5.5 times); cache-miss rate 36% to 3.7% | Fixed stack buffer, linear instruction buffer, trivial enum | [PR 70, Feb 2024](https://github.com/swiftwasm/WasmKit/pull/70) |
| Instruction enum with reference-counted payload | Making it trivial gave about 50% | Payloads contain only plain bits | same |
| Dispatch `switch` not inlined into the loop | 17% | Force inlining | same |
| Register code alone | 287 to 304 CoreMark only | Gains appeared after removing ARC in instance access, bypassing exclusivity checks for memory, untyped slots: 1,158 | [PR 115, Aug 2024](https://github.com/swiftwasm/WasmKit/pull/115) |
| `throw` inside a handler | Forces a stack frame on the fast path; 35 to 17 machine instructions for a load, time 0.954 | Traps become a special instruction, or an optional error value is returned | [PR 437](https://github.com/swiftwasm/WasmKit/pull/437) |
| Reading operands one by one | 10 to 9 instructions for an integer add, time 0.933 | Read all operands as one 64-bit word and split it by shifts | [PR 446](https://github.com/swiftwasm/WasmKit/pull/446) |
| Slot index must be scaled | Time 0.986 | Store byte offsets in the instruction | [PR 444](https://github.com/swiftwasm/WasmKit/pull/444) |
| Results always written to the frame | Time 0.974, CoreMark +5.2% | Accumulator register between neighbouring instructions | [PR 451](https://github.com/swiftwasm/WasmKit/pull/451) |
| Enum cases without payload make the tag layout irregular | Opcode function 6,016 to 104 bytes | Give every case a payload | [PR 466](https://github.com/swiftwasm/WasmKit/pull/466) |
| `&sp`, `&pc` passed to a rarely used error path | Both variables forced to memory: 352 stores of the program counter in the loop | Pass copies in the cold path; 6–8% gain in the `switch` mode | [PR 493](https://github.com/swiftwasm/WasmKit/pull/493) |

- The author's summary of the design: more than 60% of the time in the old stack version went into moving locals and constants; slots are untagged 64-bit words; direct threading stores the handler's address in the instruction. [WasmKit design document](https://github.com/swiftwasm/WasmKit/blob/main/Documentation/RegisterMachine.md) When direct threading was introduced in September 2024, one complete program run, start-up included, became only 1.09 times faster (892.5 to 822.2 ms). [PR 123](https://github.com/swiftwasm/WasmKit/pull/123) This does not contradict the 2.1–2.4 times above: the workload is different, and the handlers were not yet slimmed down.

**Counter-examples: Swift VMs and parsers without this care**
- Swift's regular-expression engine is a bytecode VM in plain Swift. An Apple engineer working on it wrote on 2 Nov 2024 that it spends more time on retain and release than on matching, and more still on copying arrays. A user's test took 17.1 s in Swift 6.0 against 0.51 s in Java, and reports up to Feb 2026 say this has not changed fundamentally. [Swift Forums](https://forums.swift.org/t/slow-regex-performance/75768) [Apple engineer and users]
- Exclusivity checks: a parser took 0.352 s with and 0.188 s without them (17 Apr 2025, 35 MB file). The cause was a local closure that captured a variable; passing it as `inout` fixed it. [Swift Forums](https://forums.swift.org/t/parsing-performance-and-exclusivity-checks/79333) [user] An image decoder was 10 times slower than C, and 2 times after switching the checks off (M1 MacBook Pro, 31 Dec 2021). [Swift Forums](https://forums.swift.org/t/huge-performance-hit-from-exclusive-memory-access-checks/54374) [user]

### Inferences
- "Swift or C" is not decided by raw speed. Three realistic options:

| Option | Expected speed (evidence) | Cost |
|---|---|---|
| Option 1: core in the C language (or C++), Swift wrapper | Proven many times (Lua, Luau, wasm3) | Two languages; own handling of strings, arrays and memory; memory-unsafe code facing scripts |
| Option 2: core in Swift, with a thin C-language layer for tail calls | Equal to or better than C interpreters in WasmKit | Handlers must be written in a C-like style of Swift; machine code must be watched; relies on unofficial Swift attributes |
| Option 3: pure Swift, `switch` loop, no C at all | About 41–47% of option 2; near Wasmtime Pulley, about 60% of wasm3 on the M4 Max | Simplest; works in Embedded Swift |

- Recommendation: build the prototype as option 3 (pure Swift), but with the data structures of option 2 from the first day (trivial instruction words, untagged slots, raw pointers for stack and code). Option 2 can then be added later behind the same instruction set without a redesign. Option 1 is the fallback if the managed values cannot be kept out of ARC.
- Important limit of the comparison: WebAssembly values are plain numbers. A script VM also has strings, arrays, dictionaries and closures. WasmKit proves the dispatch and arithmetic part; the regex engine shows what happens when managed values are handled carelessly in the hot loop. If script arrays are ordinary Swift `Array` values, every register copy costs an atomic retain.
- Rules for the hot path that follow from the table: no class instances or existentials, no `throw`, no closures that capture local variables, no `Array` for stack or code, no optional chaining into objects, instruction layout as fixed-size plain bits.

### Gaps
- No published measurement was found that isolates bounds checks, `Span`, or `-Ounchecked` in a Swift interpreter. WasmKit's package file showed no `-Ounchecked`.
- Hardware for PR 70, 115 and 123 is not stated in the text that was read.
- All WasmKit figures come from its maintainers; the charts name a public benchmark suite, but no independent rerun was found.
- The `switch`-mode figures are from pull requests of October 2026, the wasm3 figure from the September post. Same processor model, different runs.

## 7. Memory management for value types without classes

### Takeaway
With only value types, data cannot form cycles, so reference counting with copy-on-write is sufficient for it and matches Swift's visible behaviour. The one source of cycles inside the language is a closure that captures a changeable variable which in turn holds the closure; that case needs a small cycle collector or release of the whole VM's memory at the end.

### Cited Findings

**Do cycles arise?**
- In a language with mutable value semantics all values form separate trees rooted in variables. The paper's model language copies captured values into closures, which keeps this property. Arrays use a reference count and copy-on-write. [Native Implementation of Mutable Value Semantics (2021)](https://ar5iv.labs.arxiv.org/html/2106.12678) [paper]
- Swift differs in one point: closures are reference types and capture variables by reference, so that changes are visible on both sides; the compiler may copy a value that never changes. [The Swift Programming Language, Closures](https://github.com/swiftlang/swift-book/blob/main/TSPL.docc/LanguageGuide/Closures.md) The book describes cycles between a class instance and a closure stored in one of its properties. [Automatic Reference Counting](https://github.com/swiftlang/swift-book/blob/main/TSPL.docc/LanguageGuide/AutomaticReferenceCounting.md)

**What reference counting costs**
- In Swift programs of 2018, reference counting took 32% of execution time on average (42% in client programs, 15% in server programs), measured on a 3.5 GHz Core i7 under Ubuntu 16.04. Most of it is due to atomic operations: leaving them non-atomic cut run time by 25%, although more than 99% of objects in client programs were used by one thread only. [Biased Reference Counting, PACT 2018](https://iacoma.cs.uiuc.edu/iacoma-papers/pact18.pdf) [paper]
- The same paper finds that the compiler removes up to 97% of the counting operations in some programs.

**What comparable systems chose**

| System | Method | Source |
|---|---|---|
| Lua 5.5 | Tracing: incremental or generational | [Manual](https://www.lua.org/manual/5.5/manual.html) |
| Luau | Incremental tracing with adaptive pace; unchanging captures copied | [Performance page](https://luau.org/performance) |
| AngelScript | Reference counting, plus an incremental collector only for types that can form cycles | [Memory](https://www.angelcode.com/angelscript/sdk/docs/manual/doc_memory.html), [GC](https://www.angelcode.com/angelscript/sdk/docs/manual/doc_gc.html) |
| Nim 2 | Reference counting plus trial-deletion cycle collector; types can be declared free of cycles to skip that cost; the version without collector leaks in async code because that produces cycles | [Memory management](https://nim-lang.org/docs/mm.html) |
| daslang | Collector that should rarely run, plus manual deletion | [Design philosophy](https://github.com/GaijinEntertainment/daScript/blob/master/skills/design_philosophy.md) |
| Umka 1 | Reference counting with weak pointers | [Issue 306](https://github.com/vtereshkov/umka-lang/issues/306) |
| Umka 2 (18 Dec 2026) | Mark and sweep; weak pointers removed | [Releases](https://github.com/vtereshkov/umka-lang/releases) |

- Why Umka changed: its maintainer judged that weak pointers force script authors to think about ownership, which is too much for the audience. He also described two obstacles that apply to any typed VM with untagged slots: the stack holds no type information, so finding references on it is hard; and a cycle detector that reacts to every decrement would have far too many candidates. [Umka issue 306](https://github.com/vtereshkov/umka-lang/issues/306)
- Umka differs from the planned language: it has pointers, so scripts can build cyclic data directly.

### Inferences
- "Cycles only through closures" is my conclusion from the two sources above, for a language with structs, enums, arrays, dictionaries, strings and closures but no classes. Example: `var f: (() -> Void)? = nil; f = { f?() }`. Host objects passed into scripts can add further cycles outside the VM's view.
- Suggested design:
  1. The VM's own strings, arrays, dictionaries, boxed enums and closures carry a **non-atomic** reference count, because one VM runs on one thread at a time. This avoids the main cost found in the 2018 paper.
  2. The compiler knows which slots hold references and emits retain and release only there; numbers and booleans never pay. AngelScript does the same with separate handle instructions.
  3. `let` captures, and `var` captures that never change after capture, are copied into the closure. Only captured variables that really change get a box.
  4. Only boxes and closures are possible cycle members. Keep them in a list per VM and either run a small trial-deletion pass over that list, or free everything when the VM is discarded.
- Reference counting has a second benefit here: copy-on-write needs to know whether an array has a single owner, which a tracing collector cannot answer cheaply.
- Swift itself would leak the closure cycle above, so a first version that frees such cycles only with the VM is no worse than Swift.
- Tracing would need exact maps of which slots hold references at each call. This is possible for a typed compiler, but it is additional work that reference counting avoids.

### Gaps
- How Umka 2 finds references on its untagged stack was not examined.
- No measurement was found that compares reference counting with tracing within one small typed VM. The 32% figure is from 2018 and concerns compiled Swift, not an interpreter.

## 8. Resource limits for untrusted scripts, and bytecode verification

### Takeaway
All surveyed runtimes check at function calls and loop back-edges, either by counting (exact; 6–20% slower in WasmKit's measurements) or by testing a value changed from outside (4–18%). Memory limits go through the allocator, recursion is limited by an explicit frame or slot limit, and bytecode is either verified on load (WebAssembly) or accepted only from trusted sources (Lua, Luau, AngelScript).

### Cited Findings

**Instruction budgets and interruption**
- Lua: a count hook runs after every N instructions, and count and line hooks may yield. [Lua 5.5 manual, section 4.7](https://www.lua.org/manual/5.5/manual.html)
- Luau: interrupt function called at every call and loop iteration (section 3). [Luau sandbox page](https://luau.org/sandbox)
- AngelScript: a callback per statement or, when built without these marks, at least once per loop and call; a running script can be suspended and resumed. [Timeouts](https://www.angelcode.com/angelscript/sdk/docs/manual/doc_adv_timeout.html), [Fine tuning](https://www.angelcode.com/angelscript/sdk/docs/manual/doc_finetuning.html)
- Wasmtime: fuel is deterministic; epoch interruption (comparing a counter that another thread advances) is not, but is faster, by up to 2–3 times in some measurements. Neither helps while the script waits inside a host function. [Wasmtime Config](https://docs.wasmtime.dev/api/wasmtime/struct.Config.html) [vendor]
- WasmKit, M4 Max, autumn 2026 [vendor]:

| Method | Mean run time | CoreMark, C-threaded | CoreMark, `switch` mode | Source |
|---|---|---|---|---|
| Fuel, charged once per straight-line region | +5.8% | 5,361.7 to 5,005.7 (-7%); -8% in the original pull request | 2,455.6 to 1,966.2 (-20%) | [PR 474](https://github.com/swiftwasm/WasmKit/pull/474), [PR 504](https://github.com/swiftwasm/WasmKit/pull/504) |
| Epoch check at function entry and loop heads | +3.9%, worst case +16% | -4.5% | -18% | [PR 506](https://github.com/swiftwasm/WasmKit/pull/506) |

- Suspending is cheap when script frames live on the VM's own stack: WasmKit's resumable calls only store the stack pointer and program counter. [PR 504](https://github.com/swiftwasm/WasmKit/pull/504)

**Memory**
- Lua takes an allocator function when a state is created; if it returns null, Lua raises a memory error that the host can catch. [Lua 5.5 manual](https://www.lua.org/manual/5.5/manual.html)
- Luau has no limit by default, but the host can configure one. [Luau sandbox page](https://luau.org/sandbox) Umka reports its memory use to the host. [Umka API](https://github.com/vtereshkov/umka-lang/blob/master/doc/api.md) Wasmtime has a limiter object that is asked before memory grows. [Wasmtime documentation](https://docs.wasmtime.dev/api/wasmtime/struct.Config.html)

**Recursion**
- Lua: at most 1,000,000 stack slots [ldo.c](https://www.lua.org/source/5.5/ldo.c.html) and at most 200 nested C calls [ldo.h](https://www.lua.org/source/5.5/ldo.h.html). Calls between Lua functions do not use the C stack. [The Implementation of Lua 5.0 (2005)](https://www.lua.org/doc/jucs05.pdf)
- Umka: at most 64 nested entries into the interpreter, plus a stack check before every instruction. [umka_vm.h](https://github.com/vtereshkov/umka-lang/blob/v2.0/src/umka_vm.h), [umka_vm.c](https://github.com/vtereshkov/umka-lang/blob/v2.0/src/umka_vm.c)

**Bytecode verification**
- Lua gave up verification in 5.2 after exploits (section 2). Luau and AngelScript require trusted bytecode (sections 3 and 4).
- WebAssembly modules are validated during the same single pass that translates them to internal code. [WasmKit design document](https://github.com/swiftwasm/WasmKit/blob/main/Documentation/RegisterMachine.md)

### Inferences
- Suggested limits for the new language:
  1. **Time**: one counter, decremented at function entry and loop back-edges. At zero, the VM calls the host, which may refill, suspend or stop. Make it an instruction inserted by the compiler, so scripts that ship with the app can be compiled without it.
  2. **Memory**: count bytes in the VM's own allocator and stop at the limit. If script values were ordinary Swift arrays and strings, the VM could not count or refuse their allocations; this is another reason for the VM's own containers.
  3. **Recursion**: fixed number of slots, checked once per call against the callee's known frame size. This also protects small thread stacks, provided the VM never recurses natively for a script-to-script call.
  4. **Host calls**: a budget does not cover them. Functions such as `sort`, string repetition or `replace` need their own limits or must charge the budget in proportion to their size.
- Traps (overflow, index out of range, forced unwrap of nil) must end the script with an error for the host. In compiled Swift they end the process; this is a difference in failure behaviour, not in valid programs.
- For bytecode loaded from outside the app, a verifier is realistic in this design: every instruction has fixed operand types, every function declares its slot types, and jumps only go to known block starts. One linear pass can check register ranges, types at block starts and constant indices. Until it exists, accept only signed files or ship source.

### Gaps
- No published overhead was found for Lua's count hook or Luau's interrupt.
- The claim that bytecode verification would be simple here is a design judgement; no comparable small typed scripting language with a verifier was found.
