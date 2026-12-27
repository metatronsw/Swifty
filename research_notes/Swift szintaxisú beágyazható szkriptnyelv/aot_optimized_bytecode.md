# Ahead-of-time compilation of a script into a VM-optimized intermediate form: measured gains and the optimizations worth doing first

How to read the labels: **[vendor]** = published by the maker of the product, not independently confirmed. **[peer-reviewed]** = conference or journal paper. **[own calculation]** = computed for this note from the linked raw data. **[search summary only]** = the page itself was not opened, only a search engine's digest of it. All pages were read on 27 December 2026. "Geomean" = geometric mean.

Short answer for the study:

- Saving bytecode to a file does not make it run faster. It buys start-up time and memory. Speed comes from the optimizer, and the same optimizer can run at load time.
- Realistic extra speed of optimized over plain bytecode in the same register VM: about 1.2-2x, up to about 3x on code full of small functions and structs (inference, evidence below).
- Compiling the same statically typed source to native code is worth about 5-10x over an interpreter in the typed precedents found (daslang, Pallene, Static Hermes). A strict Swift subset gets much of this path for free, because `swiftc` accepts the source. What remains is a library that behaves identically on both sides.

## Hermes (Meta): what does ahead-of-time bytecode gain, which passes run, how are files mapped and versioned, and what do typed-code numbers show?

### Takeaway
Build-time bytecode gave Hermes faster start-up and lower memory (time to interactive about halved on Android in 2019, about 40% faster start on iOS in 2021), not faster execution. Execution speed came from static types, inlining and object elision (10.8x together in Meta's own typed demo) and from a later compiler and interpreter overhaul (about 1.39x geomean).

### Cited Findings

**What happens at build time**
- Hermes uses a register bytecode with one-byte register operands, because no function in Facebook's mobile JavaScript or in most external benchmarks needed more than 256 registers. Registers are assigned by linear scan. Captured variables are resolved statically to a scope depth and a slot. — [Hermes design document](https://raw.githubusercontent.com/facebook/hermes/main/doc/Design.md)
- Passes of the older `main` branch at -O: instruction simplification, static `require` resolution, dead-code elimination, type inference, control-flow simplification, stack promotion, memory-to-register promotion, inlining, common-subexpression elimination, function-signature optimization. -Og runs only two of them, -O0 none. — [Pipeline.cpp, main](https://raw.githubusercontent.com/facebook/hermes/main/lib/Optimizer/PassManager/Pipeline.cpp)
- Passes added in the `static_h` branch (shipped as Hermes V1): lowering of builtin calls, frame load/store optimization, scope elimination and hoisting, function analysis, a second inlining round, merging of object stores, object stack promotion (scalar replacement, run twice), deduplication. An -O4 mode repeats until nothing changes. — [Pipeline.cpp, static_h](https://raw.githubusercontent.com/facebook/hermes/static_h/lib/Optimizer/PassManager/Pipeline.cpp)
- Neither pipeline contains loop-invariant code motion, loop unrolling or bounds-check elimination. — [main](https://raw.githubusercontent.com/facebook/hermes/main/lib/Optimizer/PassManager/Pipeline.cpp), [static_h](https://raw.githubusercontent.com/facebook/hermes/static_h/lib/Optimizer/PassManager/Pipeline.cpp)
- Debug builds do not use ahead-of-time bytecode. They compile lazily on the device without all optimizations. There is no JIT in this version. — [Meta engineering, 12 Jul 2019](https://engineering.fb.com/android/hermes/) **[vendor]**

**Start-up, memory and size**
- Mattermost app, 2019: time to interactive halved, app size halved, memory down 25%. Microsoft Office: 20-25% better on the same three metrics. — [InfoQ, Aug 2019](https://www.infoq.com/news/2019/08/facebook-hermes-js-engine) (press report of **[vendor]** data; the original chart was measured on a Google Pixel, see [Meta](https://engineering.fb.com/android/hermes/))
- Mattermost's own report: Android launch within 3 s, against about 7 s without Hermes. — [Mattermost, 20 Dec 2019](https://developers.mattermost.com/blog/on-hermes-and-mattermost/)
- React Native team: enabling Hermes often cut time to interactive by nearly half. — [React Native blog, 26 Oct 2021](https://reactnative.dev/blog/2021/10/26/toward-hermes-being-the-default) **[vendor]**
- iOS, React Native 0.64, Mattermost app: start about 40% faster than JavaScriptCore; memory on iPhone 12 about 178 MB against 216 MB; app 2 MB larger. — [Callstack, 21 Apr 2021](https://www.callstack.com/blog/hermes-performance-on-ios) (Callstack did the port, so treat as **[vendor]**)
- Storing the bytecode bundle uncompressed in the Android package cut Discord's time to interactive by 400 ms (12%) on a Samsung A14. The cost is more space on the device. — [React Native 0.79, 8 Apr 2025](https://reactnative.dev/blog/2025/04/08/react-native-0.79.md) **[vendor]**, measured by Margelo
- Hermes V1 against the older Hermes in the Expensify app: bundle load 3.2% (low-end Android) and 9% (iOS) faster; total time to interactive 7.6% and 2.5% faster. — [React Native 0.82, 8 Oct 2025](https://reactnative.dev/blog/2025/10/08/react-native-0.82) **[vendor]**. V1 became the default in [0.84, 11 Feb 2026](https://reactnative.dev/blog/2026/02/11/react-native-0.84), without new figures.

**Execution speed**
- `static_h` against `main`, plain interpreter without JIT, 19 benchmarks (Octane plus custom): 1.09x to 1.72x faster per test. Examples: Richards 1.24, DeltaBlue 1.29, RayTrace 1.72, NavierStokes 1.50, zlib 1.65, TypeScript 1.28. — [Hermes blog, 19 Dec 2024](https://raw.githubusercontent.com/facebook/hermes/static_h/doc/blog/2024-12-19-static-hermes-update-dec-2024.md) **[vendor]**, hardware not stated. Geomean 1.39x **[own calculation]**. This mixes compiler and interpreter work.
- Typed ray tracer, step by step: 1300 ms untyped, 350 ms with types (3.7x), 210 ms with inlining (another 1.67x), 120 ms with object elision (another 1.75x). Total 10.8x. — [Chain React talk, 26 Jul 2024](https://speakerdeck.com/tmikov2023/optimizing-with-static-hermes-chain-react-2024) **[vendor]**; the slides do not say which hardware, nor whether this was bytecode or native code
- nbody, Hermes interpreter against typed code compiled to native: 5511 ms to 565 ms (9.8x). — [React Native EU talk, Sep 2023](https://speakerdeck.com/tmikov2023/static-hermes-react-native-eu-2023-announcement) **[vendor]**, hardware not stated
- Native compilation without types gained nothing: a factorial loop took 2086 ms in the interpreter and 2388 ms as untyped native code. Once the compiler knew the operands were numbers it took 278 ms (7.5x faster than the interpreter). — [Tzvetan Mikov, Hermes lead, 10 Sep 2023](https://tmikov.blogspot.com/2023/09/how-to-speed-up-micro-benchmark-300x.html) (ARM64 machine, model not stated)
- The bytecode shown in the same post still has one unneeded register move in a four-instruction inner loop. — [same post](https://tmikov.blogspot.com/2023/09/how-to-speed-up-micro-benchmark-300x.html)
- Typed bytecode uses direct opcodes: field access by slot index and number-only multiply/subtract, instead of lookup by name and generic arithmetic. — [React Universe talk, 12 Sep 2024](https://speakerdeck.com/tmikov2023/hermes-better-performance-with-bytecode-translation-react-universe-2024) **[vendor]**

**Mapping and versioning**
- The file is memory-mapped and read lazily. Its read-only, file-backed pages can be dropped by the system under memory pressure. — [Meta, 12 Jul 2019](https://engineering.fb.com/android/hermes/)
- The version number sits in its own header file so that tools can detect changes. In the development branch it was 100 on 12 Feb 2026. — [BytecodeVersion.h](https://raw.githubusercontent.com/facebook/hermes/static_h/include/hermes/BCGen/HBC/BytecodeVersion.h)
- A stable release (a separate branch) moved the version from 98 to 99, and all prebuilt bytecode had to be rebuilt. — [Hermes blog, 5 Jun 2026](https://raw.githubusercontent.com/facebook/hermes/static_h/doc/blog/2026-06-05-new-hermes-stable-release.md)
- The loader accepts only an exactly equal version number. — [BCProvider.cpp](https://raw.githubusercontent.com/facebook/hermes/static_h/lib/BCGen/HBC/BCProvider.cpp)

### Inferences
- Hermes' start-up gain is large because app bundles are large. For small scripts the same step saves milliseconds, not seconds.
- The ray-tracer ladder is the best single argument for the planned language: a strictly typed language gets the 3.7x step by design, and inlining plus object elision add 2.9x more on struct-heavy code.
- The factorial example gives the order of work: types first, native code second.
- A Hermes-style pipeline without loop optimizations is a reasonable first target. Meta shipped one for years.

### Gaps
- The exact 2019 values (seconds, MB) exist only in a chart image. Only the relative figures were confirmed in text.
- No text source gives the speed of typed code that is still interpreted; the bars exist only as an image in the September 2024 slides.

## Luau (Roblox): what do levels O0 / O1 / O2 do, what was gained, and how fast is the compiler?

### Takeaway
Level 1 is the default because it keeps code debuggable; level 2 adds inlining and loop unrolling. Published gains are per feature, mostly 2-25%. The compiler is so fast that compiling at load time costs about 1 ms per 1000 lines on a desktop.

### Cited Findings
- Level 0: no optimization. Level 1 (default): baseline that does not harm debugging. Level 2: also optimizations that harm debugging, such as inlining. A separate debug level controls line information (1, default) and full names (2). — [Compiler.h](https://raw.githubusercontent.com/luau-lang/luau/master/Compiler/include/Luau/Compiler.h)
- Compile speed: 950,000 lines per second on one core of a desktop Ryzen 5900X, with all optimizations implemented at that time, including debug information. — [Luau performance page](https://luau.org/performance) **[vendor]**, page undated
- Level 2 inlines local non-recursive functions and unrolls loops with constant bounds. Optimization across functions is limited to one module. — [Luau performance page](https://luau.org/performance)
- Limits in the source: inlining threshold 25 with a maximum profit boost of 300% and depth 5; unrolling threshold 25 with the same boost. — [Compiler.cpp](https://raw.githubusercontent.com/luau-lang/luau/master/Compiler/src/Compiler.cpp)
- Measured gains by feature, all **[vendor]**, hardware mostly not stated:
  - comparisons with constants 10-50% on internal benchmarks (clang); bit extraction with constant operands about 10% on base64 — [Aug 2022](https://luau.org/news/2022-08-29-luau-recap-august-2022/)
  - fast path for builtin calls: SHA-256 about 1.7x — [Nov 2019](https://luau.org/news/2019-11-11-luau-recap-november-2019/)
  - non-variadic calls up to 10%, equality with constants 2-3%, builtin calls 25% on SHA-256 — [Mar 2021](https://luau.org/news/2021-03-29-luau-recap-march-2021/)
  - closure caching 15% and 5% on two benchmarks — [Nov 2021](https://luau.org/news/2021-11-29-luau-recap-november-2021/)
  - removing constant locals 1-2% on some scripts — [Aug 2020](https://luau.org/news/2020-08-11-luau-recap-august-2020/)
  - line tables 3.2x smaller, which made bytecode up to 1.5x smaller — [May 2020](https://luau.org/news/2020-05-18-luau-recap-may-2020/)
- Inlining and unrolling shipped without a published figure. — [Jun 2022](https://luau.org/news/2022-06-01-luau-recap-may-2022/)
- An unrolling bug could bloat bytecode massively until it was fixed. — [Oct 2023 recap](https://luau.org/news/2023-11-01-luau-recap-october-2023/)
- In 2026 Luau was still adding inliner work: inlining of callbacks passed to inlined functions and removal of moves around inlined code, without figures. — [18 Dec 2026 recap](https://luau.org/news/2026-12-18-luau-recap-runtime-2026/)

### Inferences
- 950,000 lines per second equals about 1.05 ms per 1000 lines **[own calculation]**. Luau's type checker is a separate tool, so static type checking is not part of that figure (background knowledge, not confirmed on a page for this note). A strictly typed language must type-check before it can emit code, so its load-time compile will cost more. That is the strongest speed argument for a precompiled file in this project.
- One supporting data point: daslang, which is statically typed, starts "hello world" from source in 18.7 ms on an Apple M1 Max, against 9.6 ms as a prebuilt executable. Luau needs 5.3 ms from source (details in the last section).
- One compiler with switchable passes, as in Luau and Hermes, is enough. Two compilers are not needed.

### Gaps
- No published overall number for level 1 against level 2.
- No compile-speed figure on a phone.

## Wasm interpreters that translate to an internal register form: what does it gain and cost, and does optimizing the module first help?

### Takeaway
Turning stack code into register code gives about 1.7-2.2x (wasmi, WAMR) for about 30% more translation time. The gain comes from removing moves, constants and dispatches. A heavy optimizer in front of an interpreter still leaves it about 10x slower than native code.

### Cited Findings
- wasmi 0.32 (28 May 2024) moved from stack to register code. The vendor claims up to 5x. CoreMark, 0.31 to 0.32: AMD EPYC 7763 657 to 1457 (2.2x); Threadripper 3990X 944 to 1779 (1.9x); Apple M2 Pro 884 to 1577 (1.8x); Intel i7-14700K 1759 to 2979 (1.7x). A recursive Fibonacci test barely improved, since register code favours computation over calls. — [wasmi 0.32 post](https://wasmi-labs.github.io/blog/posts/wasmi-v0.32/) **[vendor]**
- Same change in the changelog: roughly 80-100% faster execution, roughly 30% slower compilation. — [wasmi changelog](https://raw.githubusercontent.com/wasmi-labs/wasmi/main/CHANGELOG.md) **[vendor]**
- Same table, for comparison (EPYC / Threadripper / M2 Pro / i7): Wasm3 1309 / 1999 / 2931 / 3831; Stitch 1390 / 2187 / 3056 / 4892. — [wasmi 0.32 post](https://wasmi-labs.github.io/blog/posts/wasmi-v0.32/)
- wasmi 2.0 (1 Sep 2026): about 2.2x faster than 1.0 (geomean, Apple M2 Pro), start-up about equal. Sources of the gain include accumulator registers, function pointers placed directly in call instructions, and direct-threaded dispatch, which is 10-15% faster than indexed dispatch but needs more memory. Widening value slots from 64 to 128 bits cost 1.0 about 8% on CoreMark. — [wasmi 2.0 post](https://wasmi-labs.github.io/blog/posts/wasmi-v2.0/) **[vendor]**
- WAMR: the fast interpreter, which precompiles to register form, runs about 2x faster than the classic one and needs about 2x the memory for the code. — [WAMR build guide](https://raw.githubusercontent.com/bytecodealliance/wasm-micro-runtime/main/doc/build_wamr.md) **[vendor]**
- Intel on the same design: resolving handler addresses in advance alone gave about 7% on CoreMark; all steps together up to about 150%, with about 30% higher peak memory. — [Intel, updated 7 Oct 2021](https://www.intel.com/content/www/us/en/developer/articles/technical/webassembly-interpreter-design-wasm-micro-runtime.html) **[vendor]**, read through an automatic page summary, hardware not stated
- WasmKit, an interpreter written in Swift: register form plus direct threading scored 7.4x higher on CoreMark than its own earlier stack version (2020 Mac mini, M1, 16 GB, Swift snapshot 17 Sep 2024). Before that, over 60% of the time went to fetching locals and constants. — [WasmKit design note](https://raw.githubusercontent.com/swiftwasm/WasmKit/main/Documentation/RegisterMachine.md) **[vendor]**
- wasm3: up to three variants per opcode depending on where the operands live; fused operations help only sometimes. — [wasm3 interpreter notes](https://raw.githubusercontent.com/wasm3/wasm3/main/docs/Interpreter.md). CoreMark on an i5-8250U: 1628 against 19145 native (11.8x slower). — [wasm3 performance page](https://raw.githubusercontent.com/wasm3/wasm3/main/docs/Performance.md) **[vendor]**, 2019-2020
- Independent comparison on an i7-8700K: rewriting interpreters use 2-4x the space of the original bytecode; building a side table for in-place interpretation is ten times cheaper than the cheapest rewriting; translation cost across all engine tiers spans nearly three orders of magnitude. — [Titzer, OOPSLA 2022](https://arxiv.org/pdf/2205.01183) **[peer-reviewed]**
- **Closest precedent for "optimize hard, then interpret":** Wasmtime's Pulley runs bytecode produced by the optimizing Cranelift compiler. Its documentation still tells users to expect about a 10x slowdown against native code, and compiling to it takes about as long as compiling to native code. — [Wasmtime documentation](https://docs.wasmtime.dev/examples-pulley.html) **[vendor]**. In wasmi's comparison Pulley's start-up was such an outlier that the chart needed a logarithmic scale. — [wasmi 2.0 post](https://wasmi-labs.github.io/blog/posts/wasmi-v2.0/)
- WAMR recommends running `wasm-opt -O4` on modules but gives no figure. — [WAMR tuning guide](https://raw.githubusercontent.com/bytecodealliance/wasm-micro-runtime/main/doc/perf_tune.md)

### Inferences
- A compiler that starts from typed source can emit register code directly and skip the stack stage. The Wasm numbers then show what a stack VM would lose, not an extra gain on top.
- Pulley shows that a very strong optimizer does not remove the interpreter's basic cost. Most of the profit comes from the first simple passes.
- Keep value slots at 64 bits and let larger structs use several neighbouring slots. That is what wasmi 2.0 changed to.

### Gaps
- No measurement was found of `wasm-opt` or LLVM -O3 applied before an interpreter. A study that may cover it exists ("How Far We've Come: A Characterization Study of Standalone WebAssembly Runtimes", IISWC 2022, listed in [this survey](https://arxiv.org/html/2404.12621v1)) but was not found in open access.

## Android: what did R8 / D8 and install-time optimization gain for a register-based bytecode?

### Takeaway
Google reports 14-40% faster app starts from build-time whole-program optimization. Android mixes native compilation, JIT and interpretation, so these numbers do not measure an interpreter. The older Dalvik `dexopt` step is the closer design precedent, and it was published without speed figures.

### Cited Findings
- Reddit with R8 full mode: cold start 40% faster, 30% fewer "app not responding" errors, 25% better frame rendering, 14% smaller app. Disney+: app start 30% faster. The work done is tree shaking, inlining and class merging. — [Android Developers Blog, Nov 2025](https://android-developers.googleblog.com/2025/11/use-r8-to-shrink-optimize-and-fast.html) **[vendor]**
- Monzo: cold start 30%, warm 24%, hot 14% faster; size down 9%. — [Android Developers Blog, Mar 2026](https://android-developers.googleblog.com/2026/03/monzo-boosts-performance-metrics-by-up-to-35-percent.html) **[vendor]**
- Dalvik's `dexopt` rewrote bytecode once at install time for the interpreter: method index to method-table index, field index to byte offset, inline replacements for frequent calls such as string length, removal of empty methods, and a precomputed class lookup table. — [Dalvik dexopt document, KitKat branch](https://android.googlesource.com/platform/dalvik/+/refs/heads/kitkat-release/docs/dexopt.html)
- The reason given: files are mapped read-only and shared between processes, so any optimization that rewrites bytecode has to be done in advance. — [same document](https://android.googlesource.com/platform/dalvik/+/refs/heads/kitkat-release/docs/dexopt.html)
- The price: optimized files depend on exact versions of other files. Any change in a system library file made all optimized files invalid. — [same document](https://android.googlesource.com/platform/dalvik/+/refs/heads/kitkat-release/docs/dexopt.html)
- Since Android 7 the runtime combines ahead-of-time compilation, JIT and interpretation. A `quicken` filter that optimized some instructions for the interpreter is documented only for Android 11 and lower. — [Android runtime configuration](https://source.android.com/docs/core/runtime/configure)
- Dalvik bytecode is register-based with fixed-size frames; common instructions address 16 registers, many reach 256, and moves reach the full range. — [Dalvik bytecode reference](https://source.android.com/docs/core/runtime/dalvik-bytecode)

### Inferences
- `dexopt` is almost exactly the requested variant: compile once, bake in offsets and call targets, rebuild when anything changes. Its weak point was invalidation across files, which argues for keeping optimization inside one module or recording every dependency.

### Gaps
- No figure separates the interpreter's gain from native compilation, for R8, D8, `dexopt` or `quicken`.
- An often-quoted Dalvik figure (about 30% fewer instructions than Java bytecode at about 35% larger size) appeared only in a search summary of lecture slides that could not be opened. Use the measured Java VM figures in the next section instead.

## Interpreter-specific optimizations: which ones have a measured effect, and which should come first?

### Takeaway
The largest proven gains are register code with move elimination, typed operations with everything resolved at compile time, cheap reference counting, and inlining combined with splitting structs into registers. Large sets of superinstructions, loop unrolling and bounds-check elimination have weak or no evidence for interpreters and can wait.

### Cited Findings

**Register code and move elimination**
- Java VM converted from stack to register code: 47% fewer executed instructions, 25% larger code, run time on a Pentium 4 down 32.3% (switch dispatch) or 26.5% (threaded). — [Shi, Gregg, Beatty, Ertl, VEE 2005](https://usenix.org/legacy/events/vee05/full_papers/p153-yunhe.pdf) **[peer-reviewed]**
- Follow-up on an AMD64 machine: 46% fewer instructions, 26% larger code, speedup 1.48x (switch) or 1.15x (inline-threaded). Moves were 42% of all executed instructions, and copy propagation reduced them to 0.28%. Translation and optimization together took 0.8% of run time. — [Shi, Casey, Ertl, Gregg, ACM TACO, Jan 2008](https://mural.maynoothuniversity.ie/10185/1/KC-Virtual-2008.pdf) **[peer-reviewed]**

**Typed operations without tag checks; static resolution**
- Removing value tags from a Wasm interpreter: 8% faster on average, 15% at most. — [Titzer, OOPSLA 2022](https://arxiv.org/pdf/2205.01183) **[peer-reviewed]**
- Types in the Hermes ray tracer: 3.7x. This includes replacing name lookup by fixed slots, so it is far more than tag removal. — [Chain React talk, 26 Jul 2024](https://speakerdeck.com/tmikov2023/optimizing-with-static-hermes-chain-react-2024) **[vendor]**
- daslang's typed tree-walking interpreter against Luau's bytecode interpreter: 3.0x faster (geomean of 16 tests on Apple M1 Max and on a Ryzen 7 PRO 8700GE). Without the six tests dominated by vector types, strings or dictionaries: 2.3x. — [raw data, macOS](https://daslang.io/files/profile_results_darwin.json), [raw data, Linux](https://daslang.io/files/profile_results_linux.json), 13 Sep 2026 **[vendor]** data, **[own calculation]** of means

**Immediate and constant operands; compare-and-branch fusion**
- Luau: comparisons with constants 10-50% on internal benchmarks. — [Aug 2022](https://luau.org/news/2022-08-29-luau-recap-august-2022/) **[vendor]**
- Constant loads were 3.5% of executed Java instructions and mostly removable. — [Shi et al. 2008](https://mural.maynoothuniversity.ie/10185/1/KC-Virtual-2008.pdf) **[peer-reviewed]**
- Code quality of fused branches matters a lot: when the compiler merged the "taken" and "not taken" paths of wasmi's compare-and-branch handlers into one jump, the branch predictor suffered. Splitting them again raised CoreMark from about 2800 to over 4200 (about 50%, Apple M2 Pro). — [wasmi 2.0 post, 1 Sep 2026](https://wasmi-labs.github.io/blog/posts/wasmi-v2.0/) **[vendor]**

**Inlining and scalar replacement of structs**
- Hermes ray tracer: inlining 1.67x, then object elision another 1.75x. — [Chain React talk](https://speakerdeck.com/tmikov2023/optimizing-with-static-hermes-chain-react-2024) **[vendor]**
- Lobster stores by-value structs inline, so the struct disappears at run time. — [Lobster memory management](https://raw.githubusercontent.com/aardappel/lobster/master/docs/source/memory_management.md)

**Dispatch technique (part of the engine, not of the file)**
- Threaded dispatch: 14% faster on average, 29% at most. — [Titzer, OOPSLA 2022](https://arxiv.org/pdf/2205.01183) **[peer-reviewed]**
- CPython 3.14's interpreter built from tail calls: 3-5% faster (geomean, preliminary), and it needs Clang 19 or newer on x86-64 or ARM64. — [Python 3.14 release notes](https://docs.python.org/3/whatsnew/3.14.html) **[vendor]**
- Upper bound from removing decoding and dispatch completely (Lua compiled to C with the same operations): 20-60% less time on small benchmarks but only 5-10% on larger programs. — [LuaAOT extended paper, 2022](https://hugomg.github.io/publications/2022-LuaAOT-ext.pdf) **[peer-reviewed]**, i7-10510U

**Superinstructions**
- Superinstructions generated at run time by copying machine code, plus replicated handlers: up to 4.55x over threaded code in Forth and 2.76x in a JVM. Superinstructions fixed at build time: 1.83x at best. The gains came from fewer mispredicted indirect jumps on processors with simple predictors (Pentium 4 generation). — [Casey, Ertl, Gregg, ACM TOPLAS 2007](https://mural.maynoothuniversity.ie/id/eprint/10188/1/KC-Optimizing-2007.pdf) **[peer-reviewed]**
- Cutting dispatches by 40% in a stack VM took about 1000 superinstructions; the register VM reached a similar cut without any. — [Shi et al. 2008](https://mural.maynoothuniversity.ie/10185/1/KC-Virtual-2008.pdf), citing Eller 2005 **[peer-reviewed]**
- Contradicting trend: mispredicted dispatch jumps in Python fell from 12.8 per 1000 instructions on Intel Nehalem to 1.4 on Haswell, so older gains shrink on newer processors. — [Python-Dev summary, 10 Aug 2015](https://mail.python.org/pipermail/python-dev/2015-August/141172.html) of Rohou, Swamy, Seznec, CGO 2015 (paper itself not opened). The wasmi 2.0 result above shows that prediction still matters on an Apple M2 Pro.

**Redundant loads and loop-invariant code**
- Removing repeated heap loads would raise the register VM's speedup from 1.48x to 1.74x (switch) and from 1.15x to 1.29x (inline-threaded). The authors call this indicative only, because it assumed no aliasing. — [Shi et al. 2008](https://mural.maynoothuniversity.ie/10185/1/KC-Virtual-2008.pdf) **[peer-reviewed]**

**Bounds checks (native code only)**
- Software bounds checks for 64-bit Wasm cost more than 100% in compiled SPEC CPU2017 code. — [Doellerer and Engelke, VMIL 2024](https://home.cit.tum.de/~engelke/pubs/2410-vmil.pdf) **[peer-reviewed]**
- A Swift proposal measured 65% at worst in a benchmark that does nothing but load through a buffer pointer. — [Swift forums pitch](https://forums.swift.org/t/pitch-enable-bounds-checking-for-bufferpointers/69733)

### Inferences

**Ranked list for the first version** (order and effort are this note's judgement)

| Rank | Optimization | Best evidence | Effort |
|---|---|---|---|
| 1 | Emit register code directly; remove moves by copy propagation | 1.15-1.48x (Shi 2008), 1.7-2.2x (wasmi) | medium |
| 2 | Typed opcodes on untagged 64-bit slots; call targets, field offsets and enum tags fixed at compile time | 3.7x for types in Hermes; 8% for tags alone (Titzer) | low, follows from the type system |
| 3 | Cheap reference counting: plain non-atomic counts, last use as a move, in-place mutation when unique, borrowed parameters | 25% less time in Swift; 1.4x (Lean); see next section | medium |
| 4 | Inline small functions and closure literals, then split structs, tuples and optionals into registers | 1.67x, then 1.75x (Hermes) | high, needs a proper intermediate representation |
| 5 | Constant folding, constant and small-integer operands, compare-and-branch in one instruction | 10-50% on comparisons (Luau) | low |
| 6 | Tail-call threaded dispatch, with separate jumps for both outcomes of a branch | 3-15% (CPython, wasmi, Titzer); 50% from the branch fix (wasmi) | low to medium |
| Later | Repeated-load elimination, moving uniqueness and bounds checks out of loops, unrolling, further superinstructions | indicative or none | high |

- Items 1, 2, 5 and 6 are useful in both variants of the design and do not need a stored file. Item 4 and the full form of item 3 are what the "optimized intermediate form" adds.
- Item 4 changes the compiler's structure. A one-pass compiler in the style of Lua or TCC cannot do it well. If the optimized variant is a goal, a small typed intermediate representation should exist from the start, even if the first passes are trivial.
- Repeated-load elimination is safer in a language with value types than in Java, because two struct variables cannot alias. Closures that capture variables and shared collection buffers remain exceptions.
- Bounds checks cost less in an interpreter than in native code, since they sit inside a handler that already pays for dispatch. Swift semantics require them to stay unless proven redundant.
- Choose superinstructions from a measured count of instruction pairs in real scripts, not in advance. The run-time variant with the highest published gains copies machine code, so it needs executable memory and is out of reach wherever a JIT is.
- The dispatch figures disagree (3-5% in CPython, 14% in Titzer's Wasm interpreter, 10-15% between two threaded variants in wasmi) because language, baseline and processor differ. A small typed VM is closer to the Wasm interpreters than to CPython, whose instructions do more work each.
- Expected total for optimized over plain bytecode in the same register VM: 1.2-2x, up to about 3x where item 4 applies. Basis: Hermes `static_h` at 1.39x, and 2.9x for inlining plus elision.

### Gaps
- No isolated interpreter measurements were found for loop-invariant code motion, bounds-check elimination, loop unrolling or static call resolution.
- The hardware behind the Hermes ladder is unknown, so its factors are orientation, not targets.

## Reference-count elimination at compile time: what is achievable, and what does it mean for value types with copy-on-write collections?

### Takeaway
Compilers remove about 95% of counting operations in favourable cases, and simply using non-atomic counts already cut Swift programs' run time by 25% on average. With copy-on-write collections this matters even more, because one extra count turns an in-place update into a full copy.

### Cited Findings
- Swift programs spend 32% of their time on reference counting on average (42% in client programs, 15% in servers). Without atomic operations, run time fell 25%. Swift's optimizer already removed up to 97% of counting operations in these programs. — [Choi, Shull, Torrellas, PACT 2018](https://iacoma.cs.uiuc.edu/iacoma-papers/pact18.pdf) **[peer-reviewed]**
- Lobster's ownership analysis removes around 95% of run-time counting operations. — [Lobster documentation](https://raw.githubusercontent.com/aardappel/lobster/master/docs/source/memory_management.md), self-reported **[vendor]**
- Lean 4, geomeans from the paper turned into ratios **[own calculation]**: without memory reuse 1.40x slower; without borrow inference 1.02x slower (up to 16% on one test, while another ran 10% faster without it); with atomic counts everywhere 1.52x slower. — [Ullrich and de Moura, IFL 2019](https://arxiv.org/pdf/1908.05647) **[peer-reviewed]**, i7-3770
- Perceus (Koka): without its reuse optimizations a red-black tree test ran 2.45x slower, others 1.05x to 1.86x. Atomic counts cost 5-59%. — [Reinking et al., PLDI 2021](https://xnning.github.io/papers/perceus.pdf) **[peer-reviewed]**, AMD 3600XT; per-test values read from a chart's text
- Automatic borrow inference with lifetimes: 75-100% fewer increments than a Perceus-style baseline on all benchmarks that had any. — [OOPSLA 2026 programme](https://2026.splashcon.org/details/oopsla-2026/22/Fully-Automatic-Type-Inference-for-Borrows-with-Lifetimes) **[search summary only]**
- Swift copies a collection's storage only if it is changed while its reference count is above 1. Apple's own advice is to mutate in place instead of reassigning. — [Swift optimization tips](https://raw.githubusercontent.com/swiftlang/swift/main/docs/OptimizationTips.rst)
- An older Swift design note says that write-back of `inout` values can force copies even when the storage is not shared. — [InoutCOWOptimization](https://sources.debian.org/src/swiftlang/6.0.3-2/swift/docs/proposals/InoutCOWOptimization.rst) **[search summary only]**

### Inferences
- Structs, enums and tuples of plain values need no counts at all. Only heap storage does: arrays, dictionaries, strings and captured variables of closures. Splitting structs into registers therefore also removes counting work.
- An unneeded count is more than a constant cost. In `a = append(a, x)` inside a loop, a second live reference forces a copy each time, which makes the loop quadratic. Two rules prevent this: hand over the value on its last use, and pass parameters as borrowed.
- A script VM bound to one thread can use plain counts. Values passed to native Swift code need normal Swift reference counting at the border.
- Without classes there are no `deinit` side effects in scripts. The compiler may then remove or move releases freely, which Swift itself may not. Exception: handles to native objects.
- Reference cycles are possible only through closures stored in variables they capture. Swift leaks the same way, so behaviour stays compatible.
- Suggested order: non-atomic counts, last-use moves, uniqueness check with in-place mutation, borrowed parameters. Full borrow inference can wait, since Lean gained only 2% from it on average.

### Gaps
- No published percentages were found for Swift's Ownership SSA passes.
- The OOPSLA 2026 paper could not be opened (404), so its run-time effect is unknown.
- No measurement was found for a scripting VM that combines value types with copy-on-write collections.

## File format practice: which formats are good models?

### Takeaway
Hermes' format is the best overall model (mapped sections, version, source hash, separate debug data). Wasm is the model for native imports by name and type, and Dalvik's dependency list and Python's source hash are the models for invalidation. None of the script formats promises long-term compatibility, so the source must always be kept.

### Cited Findings

**Layout, alignment, checksums**
- Hermes header: 8-byte magic, version, SHA-1 of the source, file length, counts and sizes of every section, offset of the debug information, and padding that keeps function headers from crossing cache lines. Alignment is 4 bytes. Small function headers are compact and point to a larger form when they overflow. A whole-file hash sits in the footer and is deliberately not read in normal execution, to protect locality. — [BytecodeFileFormat.h](https://raw.githubusercontent.com/facebook/hermes/static_h/include/hermes/BCGen/HBC/BytecodeFileFormat.h)
- Loading points directly into the file buffer without copying. — [Hermes design document](https://raw.githubusercontent.com/facebook/hermes/main/doc/Design.md)
- DEX header: magic that contains the version, an endianness tag, an Adler-32 checksum to detect corruption and a SHA-1 hash to identify the file. Items have defined alignment. — [DEX format](https://source.android.com/docs/core/runtime/dex-format)
- A compressed package entry cannot be mapped and run directly, since it is compressed and not guaranteed to be aligned. — [Dalvik dexopt document](https://android.googlesource.com/platform/dalvik/+/refs/heads/kitkat-release/docs/dexopt.html)
- Wasm: magic and version, then sections with a size so that a reader can skip them. Custom sections hold debug data or extensions, and errors inside them must not invalidate the module. — [Wasm binary format](https://webassembly.github.io/spec/core/binary/modules.html)
- Lua checks signature, version, format number, a corruption marker, the sizes of instructions, integers and numbers, and one test value of each number type. — [lundump.c, Lua 5.4](https://www.lua.org/source/5.4/lundump.c.html)

**Native imports**
- Wasm imports carry a module name, an item name and a type. — [Wasm binary format](https://webassembly.github.io/spec/core/binary/modules.html)
- Preparing a linker with 50 host functions once and reusing it was 120x faster than defining them each time. — [wasmi 0.32 post](https://wasmi-labs.github.io/blog/posts/wasmi-v0.32/) **[vendor]**

**Versioning**
- Luau accepts a range of versions, drops old ones over time, and states that bytecode is not a durable storage format. Type information has its own version. — [Bytecode.h](https://raw.githubusercontent.com/luau-lang/luau/master/Common/include/Luau/Bytecode.h)
- Lua: precompiled files are not portable between architectures, the format changes with new versions, and the source should be kept. The manual also says that precompiling makes loading faster, not execution. — [luac manual, Lua 5.4](https://www.lua.org/manual/5.4/luac.html)

**Line tables and stripping**
- DEX encodes line numbers as a small state machine per function. — [DEX format](https://source.android.com/docs/core/runtime/dex-format)
- Luau made its line tables 3.2x smaller, which shrank bytecode by up to 1.5x. — [Luau, May 2020](https://luau.org/news/2020-05-18-luau-recap-may-2020/) **[vendor]**
- Stripped Lua files lose line numbers and local names in error messages. — [luac manual](https://www.lua.org/manual/5.4/luac.html)

**Invalidation and incremental rebuild**
- Python can store a 64-bit hash of the source in the compiled file instead of a time stamp. This makes builds reproducible; the cost is reading and hashing the source for each check, so checking can be switched off per file. — [PEP 552](https://peps.python.org/pep-0552/)
- V8's code cache header holds separate hashes for engine version, source and flags, plus checksums, and reports a specific reason when it rejects a file. — [code-serializer.h](https://raw.githubusercontent.com/v8/v8/main/src/snapshot/code-serializer.h)
- Dalvik's optimized files list every dependency with its SHA-1, plus the VM version. Time stamps on the device were considered unreliable and not used. — [Dalvik dexopt document](https://android.googlesource.com/platform/dalvik/+/refs/heads/kitkat-release/docs/dexopt.html)
- daslang gives each function a semantic hash. Changed functions fall back to the interpreter, unchanged ones keep their compiled version. — [daslang design philosophy](https://raw.githubusercontent.com/GaijinEntertainment/daScript/master/skills/design_philosophy.md) **[vendor]**

### Inferences

**Suggested layout**
1. Fixed header: magic, format version, compiler build, source hash, hash of the native API table, file length, section table.
2. Read-only sections, 8-byte aligned because of 64-bit constants: strings (deduplicated), type layouts, constants, function table, code.
3. Import section: module, name, signature. Each import is resolved once at load into a numbered slot. A wrong signature is a load error, not a crash later.
4. Separate, strippable sections: line table, local names. Keep function names and lines in release builds so errors stay readable. Inlining needs a record of the original call site.
5. Per-function hash table, for incremental rebuilds and for matching native versions.

- Rebuild key: source hash, compiler build, options and native API hash. If inlining crosses files, the hashes of the inlined files must be part of the key. Simplest rule for the first version: optimize only within one module, as Luau does. Shorebird's experience (last section) shows the cost of ignoring this.
- **Mapping and direct threading exclude each other.** Handler addresses change at every start, so they cannot be stored in a read-only mapped file. The choice is opcode numbers in the file (costing roughly 7-15% of total speed by the WAMR and wasmi figures) or a rewritten copy in memory. Handler offsets relative to a base address would be a third way; no measured cost was found. For the first version: numbers in the file.
- Mapping matters for large script collections. For a few hundred kilobytes, reading the file into memory is simpler and probably just as good.

### Gaps
- No published measurement compares mapped with copied bytecode in isolation.
- Hermes' and Luau's file sizes against source size were not collected with comparable numbers.

## Verification: what does it cost, and what is the policy when precompiled code could be corrupt or hostile?

### Takeaway
Script engines mostly do not verify bytecode: Lua, Luau and (in release builds) Hermes trust the file. wasmi, which does verify, spends roughly 20-40% of its start-up time on it. Since a typed VM without tags turns a wrong type into a memory error, the planned VM should either load only its own trusted files or run a simple one-pass check.

### Cited Findings
- Lua 5.4: loading a malformed file is safe and reports an error, but the code inside is not checked, and malicious bytecode can crash the interpreter. — [Lua manual, `load`](https://www.lua.org/manual/5.4/manual.html#pdf-load)
- Luau: bytecode not produced by its compiler has no security guarantee. Embedders should sign or encrypt it when it crosses a network or file system boundary. — [Luau SECURITY.md](https://raw.githubusercontent.com/luau-lang/luau/master/SECURITY.md)
- Hermes checks size, alignment, magic, exact version, function count and file length. The whole-file hash is compared only in a special slow debug build. — [BCProvider.cpp](https://raw.githubusercontent.com/facebook/hermes/static_h/lib/BCGen/HBC/BCProvider.cpp)
- Wasmtime marks loading of precompiled modules as unsafe: it rejects other versions but does not validate contents, so a manipulated file could run arbitrary code. A mapped file must also stay unchanged while in use. — [Wasmtime module.rs](https://raw.githubusercontent.com/bytecodealliance/wasmtime/main/crates/wasmtime/src/runtime/module.rs)
- wasmi: validation takes roughly 20-40% of start-up time and can be skipped for modules already validated. — [wasmi 0.32 post](https://wasmi-labs.github.io/blog/posts/wasmi-v0.32/) **[vendor]**
- Dalvik verified everything, but once, outside the running app. The optimizer relied on verification having succeeded, and verified classes carried a flag so they were not checked again. The 32-bit checksum was meant for corruption only; file permissions were the protection against tampering. — [Dalvik dexopt document](https://android.googlesource.com/platform/dalvik/+/refs/heads/kitkat-release/docs/dexopt.html)
- Wasm stores the number of data segments early in the file so that validation needs only one pass. — [Wasm binary format](https://webassembly.github.io/spec/core/binary/modules.html)

### Inferences
- Recommended policy:
  1. Always: header, version, length and section bounds. This is cheap and catches truncated or outdated files. On failure, recompile from source if it is available.
  2. When a file is installed or first seen: check the full hash once, not at every start.
  3. Files shipped inside a signed app package: trust them.
  4. Files from users or a network: accept source only, or require a signature, or run a full verifier.
- A verifier is easy to design in from the start. If every register has one fixed type per function, declared in the function header, one linear pass can check operand types, register numbers, jump targets and constant indices.
- A checksum protects against accidents, not against attackers. Only a signature or a verifier does that.

### Gaps
- No measured verification cost was found for a typed register bytecode with declared register types.
- Hermes has no published statement on hostile bytecode that was found here; the finding above comes from its source code.

## Hybrid: quick bytecode while editing, optimized form for release, native compilation for the final build. Which precedents exist and what do they gain?

### Takeaway
This is an established pattern (Hermes, Dart, daslang, Shorebird). Native compilation of the same typed source gives about 5-10x over the project's own interpreter or a comparable one. That is several times more than bytecode optimization can give.

### Cited Findings
- **daslang** (Gaijin, games): three tiers from one source: interpreter for hot reload, compilation to C++, and JIT where allowed. The vendor names C++ as the path for platforms that prohibit JIT, such as consoles and iOS. A full production game recompiles in about 5 seconds. — [design philosophy](https://raw.githubusercontent.com/GaijinEntertainment/daScript/master/skills/design_philosophy.md) **[vendor]**
- daslang compiled to C++ against its own interpreter: 4.7x (Apple M1 Max) and 5.7x (Ryzen 7 PRO 8700GE), geomean of 16 tests; 7.3x and 8.9x without the six vector, string and dictionary tests. Compiled code took 0.95x and 0.75x the time of the C++ versions. — [macOS data](https://daslang.io/files/profile_results_darwin.json), [Linux data](https://daslang.io/files/profile_results_linux.json), version 0.6.4, 13 Sep 2026 **[vendor]** data, **[own calculation]** of means
- daslang start-up for "hello world", interpreted from source against prebuilt executable: 18.7 and 9.6 ms on the M1 Max, 26.1 and 10.6 ms on the Ryzen. For comparison, Luau 5.3 and 2.5 ms, Lua 3.9 and 2.4 ms. — [macOS data](https://daslang.io/files/profile_results_darwin.json), [Linux data](https://daslang.io/files/profile_results_linux.json), charts on the [benchmark page](https://daslang.io/benchmarks.html) **[vendor]**
- In 2022 Gaijin wrote that its final code goes through C++ compilation even in development builds and that only a small share is interpreted. — [daslang blog, 20 Nov 2022](https://daslang.io/blog/something-about-jit.html) **[vendor]**
- **Pallene** (typed Lua dialect compiled to C): 1.5-15x over the reference Lua interpreter, geomean 7.2x; LuaJIT reached 8.5x. Tag checks usually cost less than 10%. — [Gualandi, PhD thesis, 2020](https://eklausmeier.lima-city.de/pdf/2020-HugoGualandi-phd-thesis.pdf), i5-4440
- **Static Hermes**: 9.8x for nbody, typed native against interpreter. — [React Native EU, Sep 2023](https://speakerdeck.com/tmikov2023/static-hermes-react-native-eu-2023-announcement) **[vendor]**. Precompiled bytecode, precompiled native code, lazy compilation from source and a baseline JIT can be mixed in one runtime. — [Hermes blog, 2 Nov 2025](https://raw.githubusercontent.com/facebook/hermes/static_h/doc/blog/2025-11-02-hermes-compilation-runtime-modes.md)
- Shipping native code makes over-the-air updates harder. — [React Universe talk, 12 Sep 2024](https://speakerdeck.com/tmikov2023/hermes-better-performance-with-bytecode-translation-react-universe-2024) **[vendor]**
- **Dart**: a JIT with incremental recompilation and hot reload during development, ahead-of-time native code for release, with short and consistent start-up. — [Dart overview](https://dart.dev/overview) **[vendor]**, no figures
- **Shorebird** (updates for Flutter apps on iOS): unchanged code stays native and only changed code runs in an interpreter. Typically 95-96% of a patched app stays native; in the worst tenth of patches it is 58-77%. The cause of bad cases is whole-program inlining: it blurs function boundaries, so a small edit can push a larger region into the interpreter. — [Shorebird blog](https://shorebird.dev/blog/shorebirds-ongoing-performance-work) **[vendor]**, Flutter 3.38 to 3.44
- Lua compiled to C without type information gained only 5-10% on larger programs. — [LuaAOT, 2022](https://hugomg.github.io/publications/2022-LuaAOT-ext.pdf) **[peer-reviewed]**

### Inferences

**The two variants side by side**

| Aspect | Compile from source at load | Precompiled optimized file |
|---|---|---|
| Speed of running code | Same, if the same passes run | Same; room for slower passes over the whole module |
| Start-up | Parse, type-check and emit at every start; about 1 ms per 1000 lines in Luau without type checking | Header check and linking of imports |
| Memory | Bytecode on the heap | Read-only mapped pages possible |
| Editing | Immediate | Rebuild needed; can be automatic through the source hash |
| Errors | Type errors surface when the script is loaded | Type errors surface at build time |
| Debugging | Simple | Inlining blurs call stacks and variables |
| Risk | Source is parsed, so bad input is an error | Outdated or manipulated files must be rejected |
| Shipped parts | Compiler and VM | VM only, if no source needs to run |

- **Recommended shape:** one compiler with levels and one VM. While editing: compile at load with cheap passes. For release: the same compiler with all passes, saved to a file. The file is a cache of the source, never the master copy.
- Build the load-time path first. The stored file then adds only a writer, a loader and the checks above. The optimizer is the large part of the work, and both paths use it.
- **Native path:** since the syntax is a strict Swift subset, the same script can be compiled by `swiftc` into the app. This needs a library with identical behaviour on both sides (overflow traps, copy-on-write, string handling). Running each test in the VM and in native Swift then checks the VM against the real language at no extra design cost.
- If maximum speed is the only goal, the native path beats every bytecode optimization. The optimized file is the right tool where scripts must stay replaceable after release and still start fast.

### Gaps
- No precedent was found that reports plain bytecode, optimized bytecode and native code for the same typed language on the same machine. The 1.2-3x and 5-10x ranges come from different systems.
- daslang's interpreter walks a tree instead of running bytecode, so its 4.7-5.7x may overstate the gap for a good register VM.
- Dart publishes no comparable figures. Its bytecode interpreter for dynamically loaded modules is experimental ([SDK source](https://dart.googlesource.com/sdk/+/refs/heads/dev/pkg/dynamic_modules/), **[search summary only]**).
