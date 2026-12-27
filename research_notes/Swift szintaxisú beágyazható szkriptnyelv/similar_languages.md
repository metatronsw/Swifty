# Embeddable scripting languages comparable to a small, statically typed language that is a strict subset of Swift

State of all facts: 2026-12-27. Release and commit dates come from each project's public release and commit feeds, crates.io or pub.dev, read on that day. "Vendor claim" or "project-reported" means that nobody independent confirmed the number. Statements by maintainers are paraphrased for copyright reasons, with one short quote in the whole file; follow the link for the original wording. Lua, Luau, the Swift interpreters, Bitrig, WasmKit and JavaScriptCore have no row here, because other researchers cover them and no facts about them were collected. Umka, AngelScript, daslang and Gravity are kept short for the same reason.

## Overall comparison: which five are closest, and what should be taken from each?

### Takeaway
No project was found that combines Swift syntax, static typing and embedding, so the gap is real. The nearest relatives are subset implementations of other compiled languages; four of the most useful ones are products of 2026 (Subrust in July; Yaegi v2, dart_eval 1.0 and EVM in November) and they share large parts of one design: accept only what the parent compiler accepts, run typed register bytecode, generate the bindings, and use the parent compiler as the test oracle.

### Cited Findings

#### Comparison table

The "Types" column gives four marks in this order: value-type structs / enums with payload / exhaustive matching / optionals without null. Y = documented, N = absent, P = as in the parent language (not checked separately), ? = not confirmed.

**A. Subsets or outputs of a bigger compiled language**

| Project | Typing and parent | How it runs | Saved bytecode or native output | Types | License | Last release / last commit | Source |
|---|---|---|---|---|---|---|---|
| Yaegi v0 | static, Go | AST tree walker | none seen | P | Apache-2.0 | date not noted / 2026-11-05 | [README](https://raw.githubusercontent.com/traefik/yaegi/master/README.md), [AST note](https://raw.githubusercontent.com/mvm-sh/mvm/HEAD/README.md) |
| Yaegi v2 | static, Go; default is exactly what `go build` accepts | SSA to register bytecode | none seen | P | Apache-2.0 | 2.0.2, 2026-12-09 (experimental) | [README](https://raw.githubusercontent.com/traefik/yaegi/v2.0.2/README.md) |
| EVM | static, sequential Go 1.23 subset | typed register bytecode | no persisted format | P | 0BSD | 0.2.4, 2026-12-08/09 / 2026-12-08 | [README](https://raw.githubusercontent.com/andreyvit/evm/HEAD/README.md) |
| mvm | static, Go | stack bytecode VM | ? | P | BSD-3-Clause | 0.5.0, 2026-06-23 / 2026-08-07 (alpha) | [README](https://raw.githubusercontent.com/mvm-sh/mvm/HEAD/README.md) |
| Scriggo | static, Go plus templates | register VM bytecode | ? | P | BSD-style | 0.62.1, 2026-12-09 / 2026-12-07 | [Repo](https://github.com/open2b/scriggo), [License](https://raw.githubusercontent.com/open2b/scriggo/main/LICENSE) |
| Subrust | static, strict Rust subset | interpreter | serialised checked program; native through `rustc` | Y / N (roadmap) / Y / N (roadmap) | MIT or Apache-2.0 | 0.1.1, 2026-07-18 / same day | [Repo](https://github.com/orbitalhigh/subrust) |
| dart_eval | static, Dart 3; not a strict subset | typed register bytecode | `.evc` bytecode file | P | BSD-3-Clause | 1.0.2, 2026-12-10 / 2026-12-10 | [README](https://raw.githubusercontent.com/ethanblake4/dart_eval/HEAD/README.md) |
| HybridCLR | static, C# | register interpreter inside Unity's AOT runtime | loads .NET assemblies; mixes with native code | P | MIT; some features only in a commercial edition | 10.0.0, 2026-12-14 | [README](https://raw.githubusercontent.com/focus-creative-games/hybridclr/HEAD/README_EN.md) |
| ILRuntime | static, C# | IL interpreter with a register mode | loads .NET assemblies | P | MIT | 2.1.0, 2022-10-07 / 2026-12-14 | [README](https://raw.githubusercontent.com/Ourpalm/ILRuntime/master/ReadMe-EN.md) |
| hscript | dynamic in practice, Haxe-like | AST interpreter | ? | types parsed but ignored; no pattern matching | MIT | 2.7.0, 2025-11-19 / 2026-11-25 | [README](https://raw.githubusercontent.com/HaxeFoundation/hscript/HEAD/README.md) |
| Haxe Cppia | static, full Haxe through the official compiler | script run by a C++ host program | `.cppia` file; the same source also compiles to C++ | P | not verified | hxcpp 4.3.184, 2026-10-31 / 2026-12-22 | [Manual](https://haxe.org/manual/target-cppia-getting-started.html) |
| HashLink | static, full Haxe through the official compiler | typed register bytecode with JIT | bytecode for development, C for release | P | MIT | 1.16, 2026-12-21 / 2026-12-25 | [Site](https://hashlink.haxe.org/) |
| Pallene | static, typed sister of Lua | no interpreter; compiled to C | C module | ? | MIT | no releases / 2026-11-03 | [Manual](https://raw.githubusercontent.com/pallene-lang/pallene/master/doc/manual.md) |
| Nelua | static, Lua-like, not a subset | compiled to C | native | ? | MIT | build of 2024-01-13 / 2025-06-24 (alpha) | [README](https://raw.githubusercontent.com/edubart/nelua-lang/master/README.md) |
| AssemblyScript | static, TypeScript variant | compiled to WebAssembly | `.wasm` | ? / N (no union types) / ? / ? | Apache-2.0 | 0.28.21, 2026-11-29 | [Concepts](https://www.assemblyscript.org/concepts.html) |
| Static TypeScript (MakeCode) | static, subset of TypeScript 2.6.1 | compiled to ARM Thumb, or to JavaScript for the simulator | native | ? | not checked | not checked | [Language page](https://makecode.com/language) |
| Ch | static, C with C++ parts | interpreter without bytecode | none | P | proprietary | 8.5.0, date not found | [Download page](https://www.softintegration.com/download/) |
| Cling | static, C++ | JIT on Clang/LLVM | ? | P | UI/NCSA or LGPL 2.1 | 1.3, 2026-02-11 / 2026-12-23 | [README](https://raw.githubusercontent.com/root-project/cling/master/README.md) |
| HAC | static, Ada subset | p-code VM | ? | P | MIT | 0.46, 2026-11-29 / 2026-12-23 | [Manual](https://raw.githubusercontent.com/zertovitch/hac/master/doc/hac.txt) |
| NimScript | static, Nim subset | VM inside the Nim compiler | ? | P | not checked | ships with Nim | [Docs](https://nim-lang.org/docs/nims.html) |
| Hermes, `static_h` branch | JavaScript; typed mode still in development | bytecode, JIT and native code in one engine | bytecode and native | ? | MIT | not captured | [README](https://raw.githubusercontent.com/facebook/hermes/static_h/README.md) |

**B. Languages of their own that were listed as statically typed**

| Project | Typing and style | How it runs | Saved bytecode or native output | Types | License | Last release / last commit | Source |
|---|---|---|---|---|---|---|---|
| Umka | static, Go-like | bytecode VM | no persisted form found | Y / N / partly (2.0 reports missing cases) / N | BSD-2-Clause | 2.0, 2026-12-18 | [Release](https://github.com/vtereshkov/umka-lang/releases/tag/v2.0) |
| AngelScript | static, C++-like | bytecode VM | save/load of bytecode | ? | zlib-style | 2.39.0, 2026-11-10 / 2026-12-23 | [Precompiled scripts](https://www.angelcode.com/angelscript/sdk/docs/manual/doc_adv_precompile.html) |
| daslang | static | tree interpreter, LLVM JIT | AOT to C++ | Y / Y / ? / ? | BSD-3-Clause | 0.6.6-RC1, 2026-11-15 / 2026-12-27 | [README](https://raw.githubusercontent.com/GaijinEntertainment/daScript/master/README.md) |
| Lobster | static with inference, Python-like | JIT by default on desktop | AOT to C++ | Y / Y / Y / Y | Apache-2.0 | 2026.9, 2026-11-15 / 2026-12-21 | [Reference](https://raw.githubusercontent.com/aardappel/lobster/master/docs/source/language_reference.md) |
| Mun | static, Rust-like | native code with hot reload | AOT through LLVM | Y / none documented / ? / ? | MIT or Apache-2.0 | 0.5.0, 2023-12-28 / 2026-10-02 | [README](https://raw.githubusercontent.com/mun-lang/mun/main/README.md) |
| Buzz | static, closest to Swift in features | bytecode VM plus MIR JIT | not confirmed | N / N / Y / Y | MIT | 0.6.0, 2026-11-02 / 2026-12-14 (alpha) | [Release](https://github.com/buzz-language/buzz/releases/tag/0.6.0) |
| Cyber | static | VM, JIT | C backend, partly unfinished | Y / Y / Y / Y | MIT | 0.3, 2024-01-06 / 2025-12-21 | [Docs](https://raw.githubusercontent.com/fubark/cyber/master/docs/docs.md) |
| Pawn | **typeless** per its README, C-like | P-code abstract machine | `.amx` P-code file | none (typeless) | Apache-2.0 plus an exception for static linking | 4.1.7152, 2024-03-25 / 2026-10-19 | [License](https://raw.githubusercontent.com/compuphase/pawn/main/LICENSE), [Codeberg](https://codeberg.org/compuphase/pawn) |
| Roto | static, Rust-like | Cranelift JIT only | none seen | Y / Y / ? / Y | BSD-3-Clause | 0.14.0, 2026-11-23 / 2026-12-22 | [README](https://raw.githubusercontent.com/NLnetLabs/roto/main/README.md) |
| Gluon | static, ML-style | VM | changelog records saving and loading bytecode | ? / Y / ? / ? | MIT | 0.18.4, 2026-08-06 | [README](https://raw.githubusercontent.com/gluon-lang/gluon/master/README.md), [Changelog](https://raw.githubusercontent.com/gluon-lang/gluon/master/CHANGELOG.md) |
| Rune | **dynamic** per its README, Rust-like | stack bytecode VM | ? | ? / Y / ? / ? | MIT or Apache-2.0 | 0.14.2, 2026-05-22 / 2026-12-26 | [README](https://raw.githubusercontent.com/rune-rs/rune/main/README.md) |
| Bolt (Beariish) | static, inferred | bytecode VM | none, says its author | ? / Y (typed unions) / ? / ? | MIT | 0.1.3, 2025-11-05 / 2026-01-05 | [README](https://raw.githubusercontent.com/Beariish/bolt/main/README.md) |
| Jarrah | static, Rust-like | register VM | ? | N (structs are shared references) / Y / Y / Y | MIT | 0.3.0, 2026-11-07 / 2026-12-27 | [README](https://raw.githubusercontent.com/Configweave/jarrah/HEAD/README.md) |
| Autolang | static, Kotlin-like | ? | ? | ? / ? / ? / Y | MIT | beta 0.8.x / 2026-12-26 | [README](https://raw.githubusercontent.com/hoansdz/Autolang/HEAD/README.md) |

**C. Dynamically typed languages, listed for size and embedding**

| Project | Size | License | Last release / last commit | State (own judgement) | Source |
|---|---|---|---|---|---|
| Wren | VM under 4,000 semicolons | MIT | 0.4.0, 2021-04-09 / 2025-11-19 | stalled | [Site](https://wren.io/) |
| Squirrel | about 7,000 lines; adds 100-150 KB | permissive, MIT-style text | 3.2, 2022-02-10 / 2026-02-28 | slow | [Site](http://www.squirrel-lang.org/) |
| Berry | core under 40 KiB, heap under 4 KiB | MIT | 1.1.0, 2022-08-01 / 2026-11-11 | commits, no releases | [README](https://raw.githubusercontent.com/berry-lang/berry/master/README.md) |
| Janet | ships as `janet.c` and `janet.h`; size not found | permissive, MIT-style text | 1.43.1, 2026-11-23 / 2026-12-23 | active | [README](https://raw.githubusercontent.com/janet-lang/janet/master/README.md) |
| QuickJS | 367 KiB on x86 for a hello-world program | MIT | 2026-06-04 / 2026-12-26 | active; the fork quickjs-ng released 0.19.0 on 2026-12-23 | [Site](https://bellard.org/quickjs/) |
| Rhai | size not found; AST walker, optional bytecode VM claimed to be 1.8-2x faster | MIT or Apache-2.0 | 1.27.0, 2026-10-21 / 2026-12-27 | active | [README](https://raw.githubusercontent.com/rhaiscript/rhai/main/README.md) |
| Gravity | covered by another researcher; Swift-like syntax, dynamic | MIT per a search result | 0.9.9, 2026-10-11 / 2026-11-16 | slow | [Repo](https://github.com/marcobambini/gravity) |

### Inferences

#### Ranked closest five (the ranking is this researcher's judgement)

1. **Yaegi v2 (Go): closest contract.** Take four things: accept by default only what the parent compiler accepts; check every reachable function when a script is loaded, so that unsupported code fails at load and not in the middle of a run; allow leniency only through named options; compare with the parent compiler, including randomly generated programs. Avoid what sank v0: a home-made type checker with its own semantics. The price is load time, 15 ms (v0) against about 115 ms (v2) at the median, which speaks for shipping precompiled bytecode. Go can embed its official type checker; for Swift this looks impractical on a device, so the subset must stay small enough to own a checker, with `swiftc` as the judge in automated tests. Sources: [README](https://raw.githubusercontent.com/traefik/yaegi/v2.0.2/README.md), [results](https://raw.githubusercontent.com/traefik/yaegi/v2.0.2/docs/RESULTS.md).
2. **dart_eval 1.0 (Dart): closest deployment.** It is the only one of the five that already covers the whole mobile path: an AOT-compiled host app including iOS, a precompiled bytecode file, typed registers, and binding generation from annotations or a side file. Also take its use of the parent language's own test suite at a pinned commit, with an expected-failure list that complains when an entry starts to pass. Avoid its weak side: it accepts code that the real compiler rejects, and a binding that disagrees with its declaration fails only at run time. Sources: [README](https://raw.githubusercontent.com/ethanblake4/dart_eval/HEAD/README.md), [test harness](https://raw.githubusercontent.com/ethanblake4/dart_eval/main/test/sdk_language/README.md).
3. **EVM (Go): closest virtual machine.** Take the value design (raw 64-bit words kept apart from pointers that the memory manager must see), the script API derived from the host's own source files, direct generated wrappers, execution budgets, and the single chapter that lists every difference from the parent language. In a Swift VM the same split would mean that only the pointer half needs retain and release. It is five weeks old in public and has one author, so treat it as a design reference and not as proof of durability. Sources: [README](https://raw.githubusercontent.com/andreyvit/evm/HEAD/README.md), [design book](https://github.com/andreyvit/evm/blob/main/_docs/EVMBook.md).
4. **Subrust (Rust): clearest promise.** Take its two laws as the definition of done: accepted source compiles with the parent compiler, and gives the same result. Take also the workflow (interpret while editing, compile the identical source natively for release) and the staged language levels. It leaves out closures, heap and payload enums, so it does not show that the promise holds for the harder half of the planned feature list. Source: [repository](https://github.com/orbitalhigh/subrust).
5. **HybridCLR (C#): strongest evidence of scale.** It suggests that interpreted code inside an AOT app can work in the App Store in large numbers (vendor claim). Take the direct calls between script and native code, and the hybrid mode in which unchanged functions run natively and only changed ones are interpreted (sold only in HybridCLR's commercial Ultimate edition; daslang has an open-source version of the idea). Two warnings come with it: generic instantiations that were not compiled into the app do not exist natively, and interpreted code has no debugger. Sources: [README](https://raw.githubusercontent.com/focus-creative-games/hybridclr/HEAD/README_EN.md), [AOT generics](https://www.hybridclr.cn/en/docs/basic/aotgeneric), [unsupported features](https://www.hybridclr.cn/en/docs/basic/notsupportedfeatures).

Runners-up, each for one idea: HAC (a compatibility package makes the same source compile elsewhere), HashLink and Cppia (one front end, script and native output), daslang (function hashes decide between native and interpreted), Pallene (rule: erase the types and the result must not change), Cyber (reference for the type features), Buzz (reference for Swift-like ergonomics).

### Gaps
- No independent benchmark covers any two of the five; all performance figures are project-reported and use different machines and programs.
- Whether the Swift compiler front end can be shipped inside an iOS app is another researcher's topic; the remark in item 1 is an inference.

## Which scripting implementations use a subset of a bigger compiled language, so that the same source runs as a script and compiles natively?

### Takeaway
The pattern is proven for Go, Rust, Dart, C#, Haxe and Ada, but only Yaegi v2 and Subrust were found to make strict acceptance the rule, and Subrust states it as a tested law. Projects that wrote their own type checker or tolerated extra code (Yaegi v0, dart_eval, hscript) document visible drift from the parent language.

### Cited Findings

#### Yaegi (Go)
- **Subset, v0:** no assembly, no cgo, no compiler, linker or embed directives; interfaces that precompiled code uses need prepared wrappers; `reflect` and `%T` output can differ; compute-heavy code stays much slower than compiled code. — [v0 README](https://raw.githubusercontent.com/traefik/yaegi/master/README.md)
- **Tests, v0:** every file of the `_test` folder runs in the interpreter and as a `go build` binary, and the output is compared byte for byte. Error messages have a separate test, and there is a long skip list; two type-display cases are skipped as limits without a workaround, because reflection cannot create named types. — [v0 consistency test](https://raw.githubusercontent.com/traefik/yaegi/master/interp/interp_consistent_test.go)
- **Host binding, v0:** `yaegi extract` writes one Go wrapper file per package, with options to name, include or exclude symbols and to set build tags and a licence header. — [extract.go](https://raw.githubusercontent.com/traefik/yaegi/master/cmd/yaegi/extract.go)
- Version 2 dropped the `extract` and `test` commands; its open-work list still has to decide which commands to add. — [v2.0.0 release](https://github.com/traefik/yaegi/releases/tag/v2.0.0), [v2 TODO](https://raw.githubusercontent.com/traefik/yaegi/v2.0.2/TODO.md)
- **Why it was rewritten:** the maintainers name three costs of v0's own type checker and own semantics. Every new Go feature had to be written again by hand; native libraries that use reflection did not see the methods of interpreted types, often giving a wrong result without an error; and libraries with unusual reflection broke unpredictably. — [v2 README](https://raw.githubusercontent.com/traefik/yaegi/v2.0.2/README.md)
- **Subset, v2:** parsing, type checking and generics come from Go's own packages; the SSA form is compiled to register bytecode. By default a program is accepted only if `go build` would build it from the same files. The maintainers add that a plugin that only ever ran on v0 may not be valid Go. Eight named options restore the old leniency. — [v2 README](https://raw.githubusercontent.com/traefik/yaegi/v2.0.2/README.md)
- **Load check, v2:** a load-time step called preflight compiles every reachable function and reports file and line for unsupported code. — [v2 README](https://raw.githubusercontent.com/traefik/yaegi/v2.0.2/README.md)
- **Tests, v2:** most tests compare output with `go`. A random program generator runs 40 fixed seeds per pull request and 2,000 new seeds nightly; the Go project's own tests run against a frozen pass list; a nightly job tests the next Go release. — [v2 development notes](https://raw.githubusercontent.com/traefik/yaegi/v2.0.2/docs/DEVELOPMENT.md). The TODO of the same version says that the nightly run does not start automatically yet, because v2 is not the default branch. — [v2 TODO](https://raw.githubusercontent.com/traefik/yaegi/v2.0.2/TODO.md)
- **Results, v2 (project-reported, October-November 2026):** 88 of 93 real plugins behave as native, the same number as v0. Of 82 plugin-like programs, 36 match `go run` on v0, 37 on the v2 VM and 55 on v2 with recompiled libraries. Of 25 reflection-based libraries, 1 matches on v0 and 24 on v2 with recompiled libraries. — [Results](https://raw.githubusercontent.com/traefik/yaegi/v2.0.2/docs/RESULTS.md)
- **Speed (project-reported, native / v0 / v2):** header middleware 2.1 / 12.2 / 4.7 µs; JSON 12.9 / 23.1 (wrong output) / 31.1 µs (correct); regular expressions 1.23 / 6.1 / 3.1 µs. Median load time is 15 ms on v0 and 116 or 111 ms on v2, depending on the mode. — [Results](https://raw.githubusercontent.com/traefik/yaegi/v2.0.2/docs/RESULTS.md)
- **Size and state:** the recompiled library copies add about 9 MB; the project says it is not a sandbox. — [v2 README](https://raw.githubusercontent.com/traefik/yaegi/v2.0.2/README.md). Human review of the VM code, about 40,000 lines, is still on the open list. — [v2 TODO](https://raw.githubusercontent.com/traefik/yaegi/v2.0.2/TODO.md)

#### Other Go interpreters: EVM, mvm, Scriggo
- **EVM, subset:** goroutines, channels, `select`, `unsafe` and cgo are rejected at compile time. The author estimates that 95% of code works as in ordinary Go, sorts the deliberate differences into five areas and collects all of them in one chapter. It is not fully strict: single-file scripts may leave out the `package` clause, and some host records offer property names that plain Go does not have. — [README](https://raw.githubusercontent.com/andreyvit/evm/HEAD/README.md), [design book, §6.10](https://github.com/andreyvit/evm/blob/main/_docs/EVMBook.md)
- **EVM, front end:** it uses Go's own parser, type checker and SSA package. A custom importer admits only packages that the host handed over, so `import "os"` fails at once. — [design book, §5.2](https://github.com/andreyvit/evm/blob/main/_docs/EVMBook.md)
- **EVM, values:** each value is a raw 64-bit word plus a pointer that Go's garbage collector can see. Integers and floats use only the raw word and are never boxed. — [design book, §2.1](https://github.com/andreyvit/evm/blob/main/_docs/EVMBook.md)
- **EVM, binding:** `evmbind.New` reads the host package's own source files to derive the script API, so there is no interface description to maintain; functions still have to be supplied in a map. Calls go through generated direct wrappers, with reflection as fallback, and host generics work only for concrete types registered beforehand. Budgets limit steps, allocations, time, call depth and output. — [README](https://raw.githubusercontent.com/andreyvit/evm/HEAD/README.md)
- **EVM, speed (project-reported, M5 Max, 2026-11-04; EVM / Lua 5.5.1 / LuaJIT in µs):** Mandelbrot 176 / 197 / 22; Fibonacci 45 / 21 / 3.1; Sieve 102 / 93 / 12. — [Benchmarks](https://raw.githubusercontent.com/andreyvit/evm/HEAD/_docs/benchmarks.md). The README gives a range from 1.4x faster to 1.9x slower than Lua 5.5, while the Fibonacci figures in the older table mean about 2.2x slower, so the two pages do not agree fully. — [README](https://raw.githubusercontent.com/andreyvit/evm/HEAD/README.md)
- **EVM, lesson on the interpreter loop:** adding instructions to the main switch slowed everything down, so float loops moved into a separate helper. — [Benchmarks](https://raw.githubusercontent.com/andreyvit/evm/HEAD/_docs/benchmarks.md)
- **mvm** is a new start by Yaegi's original author: 94 of 169 standard-library packages pass completely (2026-07-02), and a sieve test takes 336 ms against 379 ms for Lua 5.4 (his own number, 2026-05-26). — [README](https://raw.githubusercontent.com/mvm-sh/mvm/HEAD/README.md), [announcement of 2026-05-04](https://groups.google.com/g/Golang-Nuts/c/krVMxVHjLw0)

#### Subrust (Rust)
- **Subset and tests:** two laws are checked by comparison with the real compiler: accepted source compiles with `rustc`, and it gives the same result as a debug build, including traps for overflow, bounds and division. — [Repository](https://github.com/orbitalhigh/subrust)
- **Included:** structs that can be copied, fixed arrays, string and byte slices, all integer widths, `f64`, tuples, methods, and `match` over enums without payload, checked for completeness. **Left out on purpose:** closures, generics, traits, heap, `async`, `unsafe`. Payload enums and `Option`/`Result` are on the short-term roadmap. — [Repository](https://github.com/orbitalhigh/subrust)
- **Host side:** no dependencies; host functions are registered; fuel, call depth and memory are capped. The intended workflow is to interpret while editing and to compile the identical file with `rustc` for release. — [Repository](https://github.com/orbitalhigh/subrust)
- The author says that it was written with an AI coding tool within a few days. — [Hacker News, 2026-07-19](https://news.ycombinator.com/item?id=48967743)

#### dart_eval and flutter_eval (Dart)
- **Version 1.0** (2026-11-30) replaced the core with an SSA-based compiler and typed register bytecode. The project claims up to 20x the earlier speed, roughly the level of Python 3.13, and a full pass of the Dart SDK's runtime language tests from Dart 3 on, except tests that need special VM flags. — [Changelog](https://raw.githubusercontent.com/ethanblake4/dart_eval/HEAD/CHANGELOG.md)
- **Tests:** the harness runs the Dart SDK's `tests/language` folder at a pinned commit. The expected-failure list fails loudly when an entry starts to pass. — [Harness README](https://raw.githubusercontent.com/ethanblake4/dart_eval/main/test/sdk_language/README.md). On 2026-12-27 that list was empty and one test was excluded; tests that need libraries which are not implemented are skipped automatically, so the claimed full pass covers the language core only. — [suite.yaml](https://raw.githubusercontent.com/ethanblake4/dart_eval/main/test/sdk_language/suite.yaml)
- **Not strict:** tests that expect a compile error are skipped. The configuration explains it in the maintainers' own words: "dart_eval is not a Dart frontend". — [suite.yaml](https://raw.githubusercontent.com/ethanblake4/dart_eval/main/test/sdk_language/suite.yaml)
- **Known weakness:** the official analyzer is used only for parsing. Name resolution, type inference and subtyping are the project's own, so valid Dart can still expose gaps, and a method can compile and then fail at run time if its binding is missing or disagrees with the declaration. — [CONTRIBUTING](https://raw.githubusercontent.com/ethanblake4/dart_eval/main/CONTRIBUTING.md)
- **Host binding:** `dart_eval bind` generates wrappers from a `@Bind()` annotation, or from a YAML side file for libraries that cannot be annotated; a bridge mode allows subclassing. `dart_eval compile` writes an `.evc` bytecode file. Permissions guard files, network and processes. — [README](https://raw.githubusercontent.com/ethanblake4/dart_eval/HEAD/README.md)
- **Compatibility:** 1.0 raised the bytecode version number to 107, so programs had to be recompiled and bindings regenerated. — [Changelog](https://raw.githubusercontent.com/ethanblake4/dart_eval/HEAD/CHANGELOG.md). The Flutter binding file must match the package version and the Flutter SDK. — [flutter_eval README](https://raw.githubusercontent.com/ethanblake4/flutter_eval/HEAD/README.md)
- **App size (project-reported, Flutter 3.47):** a demo app grows from 18.3 to 28.3 MB with the runtime and all Flutter bindings, and to 32.7 MB when the compiler is included as well. A bytecode file is typically 20-100 KB. — [flutter_eval README](https://raw.githubusercontent.com/ethanblake4/flutter_eval/HEAD/README.md)
- **App Store:** the project lists iOS as supported. — [flutter_eval README](https://raw.githubusercontent.com/ethanblake4/flutter_eval/HEAD/README.md). Its FAQ calls Apple's guidelines unclear on this and points to the practice of React Native with Hermes. — [dart_eval README](https://raw.githubusercontent.com/ethanblake4/dart_eval/HEAD/README.md)

#### HybridCLR and ILRuntime (C#)
- **HybridCLR, subset:** it aims at nearly the full .NET specification (ECMA-335). Script and native code call each other without glue code. — [README](https://raw.githubusercontent.com/focus-creative-games/hybridclr/HEAD/README_EN.md)
- **HybridCLR, App Store:** the README claims thousands of integrated games, more than a thousand of them released on the App Store and Google Play, and nearly 100 of the top 500 free iOS games (vendor claim). — [README](https://raw.githubusercontent.com/focus-creative-games/hybridclr/HEAD/README_EN.md)
- **HybridCLR, hybrid mode:** the README lists Differential Hybrid Execution, where unchanged functions run natively and changed ones are interpreted, as a feature. — [README](https://raw.githubusercontent.com/focus-creative-games/hybridclr/HEAD/README_EN.md). The vendor's edition overview reserves it for the commercial Ultimate family. — [Editions](https://www.hybridclr.cn/en/docs/business/intro)
- **HybridCLR, gaps:** external native functions declared in updated code (supported only from 8.0 to 8.15), some structure conversion functions, one Unity start-up attribute, and debugging of interpreted code. — [Unsupported features](https://www.hybridclr.cn/en/docs/basic/notsupportedfeatures)
- **HybridCLR, generics:** only instantiations seen at build time exist as native code, and others throw. The remedies are sharing between types, extra metadata that costs 3-6x the size of the DLL in memory, or full sharing in the commercial edition. — [AOT generics](https://www.hybridclr.cn/en/docs/basic/aotgeneric)
- **HybridCLR, speed (vendor claim, OnePlus 9R):** native code is 4.1-90x faster than the community edition and 1.30-12.9x faster than the commercial edition. — [Performance](https://www.hybridclr.cn/en/docs/basic/performance)
- **ILRuntime** is written purely in C# for platforms without JIT such as iOS. Delegates need registration or converters, and inheriting from host types needs adaptor classes. Generated bindings give speed; debugging on a device works through Visual Studio plugins. It claims to beat a Lua 5.3 binding in more than ten tests in register mode. — [README](https://raw.githubusercontent.com/Ourpalm/ILRuntime/master/ReadMe-EN.md), [guide](https://ourpalm.github.io/ILRuntime/public/v1/guide/index.html)

#### Haxe: hscript, Cppia, HashLink
- **hscript** calls itself a subset of Haxe but is dynamically typed: annotations are parsed and ignored, `switch` compares only for equality, and each `var` declares one variable. An optional checker uses type information exported by the compiler. The project says that speed is not its goal. — [README](https://raw.githubusercontent.com/HaxeFoundation/hscript/HEAD/README.md)
- **hscript, size (own count on 2026-12-27):** about 7,000 lines in nine files: parser 1,879, interpreter 776, optional checker 2,321. — [Source folder](https://github.com/HaxeFoundation/hscript/tree/master/hscript)
- **Cppia:** the official Haxe compiler turns ordinary Haxe into a script file. The host is a normal C++ build with a `scriptable` switch, and the host's classes are left out of the script. — [Manual](https://haxe.org/manual/target-cppia-getting-started.html), [host example](https://code.haxe.org/category/other/working-with-cppia/03.creating-cppia-host.html)
- **HashLink:** the official compiler writes strictly typed bytecode, with a JIT for development and C output for release; the project promises the same runtime behaviour for both. The site lists only x86 and x86-64 for the virtual machine. — [Site](https://hashlink.haxe.org/). Its author explains that typed registers avoid the boxing of floats that slowed the older Neko VM, and tell the JIT the operand types in advance. — [Design article](https://haxe.org/blog/hashlink-indepth/)
- **HashLink on iPhone:** an unofficial modding guide says that the mobile version of Dead Cells uses the C output, because the VM does not support ARM. — [Community guide](https://n3rdl0rd.github.io/ModDocCE/mobile/overview)

#### Lua family, TypeScript family
- **Pallene, rule:** if a program runs without errors, erasing its types and running it as Lua should give the same result, apart from additional type errors. It does not convert integers to floats silently, and it needs its own bundled Lua build. — [Manual](https://raw.githubusercontent.com/pallene-lang/pallene/master/doc/manual.md)
- **Nelua** follows Lua's syntax but lacks exceptions, tables, runtime dynamic typing and closures, so it is not a Lua subset in either direction. — [FAQ](https://nelua.io/faq/)
- **AssemblyScript** calls itself a variant of TypeScript, in part a subset and in part a superset. It has no `any`, no `undefined` and no union types, and the documentation warns that existing TypeScript is unlikely to compile. — [Concepts](https://www.assemblyscript.org/concepts.html)
- **AssemblyScript, same source on both compilers:** possible only with a special portable library, explicit conversions and explicit overflow wrapping. 64-bit integers are not portable, and a missing map key gives `undefined` in one and an abort in the other. — [Portability notes](https://www.assemblyscript.org/compiler.html#portability)
- **Static TypeScript (MakeCode):** classes are typed by name instead of by shape, so accessing a member on the wrong class throws; number types can be narrowed and then truncate; `eval`, prototype inheritance and file modules are not planned. — [Language page](https://makecode.com/language)
- **Hermes, `static_h` branch:** interpreter bytecode, JIT and native code come from one engine and can be mixed in one app; static typing is marked as in development. — [README](https://raw.githubusercontent.com/facebook/hermes/static_h/README.md)

#### C, C++, Ada and Nim
- **Ch:** the vendor claims access to compiled C++ classes without proxy functions, step-by-step debugging, and free ARM editions for non-commercial use. — [Embedded Ch](https://www.softintegration.com/products/sdk/embedded_ch/), [download page](https://www.softintegration.com/download/)
- **Cling** is a REPL on top of Clang and LLVM with JIT; nightly binaries are currently not offered. — [README](https://raw.githubusercontent.com/root-project/cling/master/README.md)
- **HAC:** programs also compile with full Ada compilers, because a compatibility package supplies HAC's built-in functions there. The manual suggests building the examples with GNAT as well and comparing the output. It has more than 130 regression tests, and no pointers, generics or user-defined overloading. It can be embedded with data exchange. — [Manual](https://raw.githubusercontent.com/zertovitch/hac/master/doc/hac.txt), [site](https://hacadacompiler.sourceforge.io/)
- **NimScript** is defined as the part of Nim that the compiler's own VM can evaluate. It has no foreign function interface, and parameters that can be changed by the called function can be problematic. — [Docs](https://nim-lang.org/docs/nims.html)

### Inferences
- Strictness and compatibility are different goals. dart_eval passes nearly all tests for valid programs and still is not a strict subset, because it accepts invalid ones. A strict Swift subset needs both test directions: scripts that must behave the same, and scripts that must be rejected.
- Built-in functions are the quiet risk. HAC solves it with a package for the parent compiler. For Swift the counterpart would be a small Swift module that offers every host function and helper to the real compiler, so that a script file compiles unchanged.
- Three designs run natively and as script from one source: compile the identical file with the parent compiler (Subrust, HAC), one front end with two outputs (HashLink, Cppia), or a native app plus an interpreter for changed functions (HybridCLR, daslang). The first is free for a strict Swift subset.
- Size data for a work estimate: about 7,000 lines for a dynamic AST interpreter with an optional checker (hscript), and about 40,000 lines for a VM that aims at nearly all of Go including its libraries (Yaegi v2). A Lua-sized Swift subset should lie between these, closer to the lower end.
- Cling cannot run in App Store apps, because it depends on a JIT.

### Gaps
- No evidence was found of App Store apps that use Yaegi, EVM, mvm, Scriggo, Subrust, hscript, Cppia, Pallene, Nelua, HAC or Ch as their script engine. For HybridCLR, ILRuntime and flutter_eval there are only statements by the projects themselves.
- Not found or not verified: Ch's release date and iOS support; the hxcpp licence and Cppia on iOS; an official confirmation of the Dead Cells iOS build; the research paper on Static TypeScript (not read); the exact per-test HybridCLR numbers (published as charts).
- Whether Subrust walks a tree or runs bytecode was not established.
- The number of source lines of EVM, dart_eval, mvm, Scriggo and Subrust was not determined.

## Which statically typed embeddable languages have value structs, payload enums, exhaustive matching and null-free optionals, and which support saved bytecode or native output?

### Takeaway
Among the documentation read, only Cyber and Lobster cover all four type features; Cyber has gone quiet, and Lobster has a Python-like syntax and must be translated to C++ for iOS. Saved bytecode is documented for AngelScript, Pawn and, by its changelog, Gluon; native output exists for daslang, Lobster and Mun.

### Cited Findings
- **Correction to the question:** Rune describes itself as dynamically typed, and Pawn describes itself as typeless, so neither belongs to this group. — [Rune README](https://raw.githubusercontent.com/rune-rs/rune/main/README.md), [Pawn repository](https://github.com/compuphase/pawn)
- **Cyber:** copyable structs, choice types with payload, exhaustive `switch`, and `?T` options with `none`. It has a VM and a JIT; the C backend is partly unfinished. — [Docs](https://raw.githubusercontent.com/fubark/cyber/master/docs/docs.md)
- **Lobster:** inline value `struct` next to reference `class`; `nil` only in types that allow it; `union struct` and `union class` with a compile error for cases that are not covered. — [Language reference](https://raw.githubusercontent.com/aardappel/lobster/master/docs/source/language_reference.md). The default on desktop is a JIT; iOS has to use the C++ route, and the build notes for iOS are unfinished. — [Implementation notes](https://raw.githubusercontent.com/aardappel/lobster/master/docs/source/implementation.md)
- **Buzz:** `T?` optionals and exhaustive `match`; enums carry one raw value per case and no payload. — [Null safety](https://buzz-lang.dev/guide/null-safety.html), [control flow](https://buzz-lang.dev/guide/control-flow.html), [enums](https://buzz-lang.dev/guide/enums.html). Objects are garbage-collected references. — [Objects](https://buzz-lang.dev/guide/objects.html)
- **Roto:** records, enums with payload, `match` and `Option`; values are cloned and there are no references. — [Data types](https://roto.docs.nlnetlabs.nl/en/latest/writing/data_types.html). Only a JIT is offered, only concrete host types can be bound, and functions are not yet values. — [README](https://raw.githubusercontent.com/NLnetLabs/roto/main/README.md)
- **Mun:** the programmer chooses between `struct(value)` and `struct(gc)`; the book has no chapter on enums. Code is compiled ahead of time through LLVM and can be reloaded while running. — [Book](https://docs.mun-lang.org/), [README](https://raw.githubusercontent.com/mun-lang/mun/main/README.md)
- **Gluon:** functional, with algebraic data types and patterns. — [README](https://raw.githubusercontent.com/gluon-lang/gluon/master/README.md). The changelog records saving and loading of bytecode. — [Changelog](https://raw.githubusercontent.com/gluon-lang/gluon/master/CHANGELOG.md)
- **Umka:** value structs, integer enums without payload, pointers that can be null, no optionals. Closures copy the variables that they capture. — [Language reference](https://github.com/vtereshkov/umka-lang/blob/master/doc/lang.md). Version 2.0 reports missing returns and missing cases. — [2.0 release](https://github.com/vtereshkov/umka-lang/releases/tag/v2.0)
- **AngelScript:** compiled scripts can be saved and loaded, but the engine does not validate the bytecode, and the host must register the same API before loading. — [Precompiled scripts](https://www.angelcode.com/angelscript/sdk/docs/manual/doc_adv_precompile.html)
- **daslang:** structures use the C++ memory layout, and variants carry a payload. A hybrid mode compares a hash of each function: unchanged ones run as compiled C++, changed ones are interpreted. — [README](https://raw.githubusercontent.com/GaijinEntertainment/daScript/master/README.md)
- **Newer finds:**
  - Bolt has typed unions with `match`; the project calls itself unstable. — [README](https://raw.githubusercontent.com/Beariish/bolt/main/README.md). Its author confirms that it is interpreted bytecode without ahead-of-time compilation. — [Hacker News, 2025-08-10](https://news.ycombinator.com/item?id=44857873)
  - Jarrah has exhaustive `match`, `Option` and `Result`, but a struct assigned to a second variable stays the same object, unlike in Rust. — [README](https://raw.githubusercontent.com/Configweave/jarrah/HEAD/README.md)
  - Autolang has nullable types and execution quotas. — [README](https://raw.githubusercontent.com/hoansdz/Autolang/HEAD/README.md)

### Inferences
- The planned type set (value structs, payload enums, exhaustive `switch`, optionals) is rare among embeddable languages. That makes it a real selling point, and it also means that no finished VM can be copied for it.
- Umka's closures copy captured variables; Swift closures share captured `var` variables. A Swift subset must follow Swift here, which needs captured variables in shared boxes.
- Languages that only offer a JIT (Roto, Lobster in its default mode) cannot run that way in App Store apps.
- Saved bytecode always came with a condition: the same VM version and the same host API. A header with a format version and a hash of the bound API would catch a mismatch at load time.

### Gaps
- Not confirmed: exhaustiveness checks in Roto (three documentation pages do not mention them) and Gluon; saved bytecode in Buzz, Bolt, Jarrah and Autolang; whether AngelScript script classes behave as values or references; optionals in daslang.
- Binary size was not found for any language of this group.
- Vela, a language named in search results, could not be checked because its repository returned 404.

## Which dynamically typed languages matter for size and embedding?

### Takeaway
They show that a complete embeddable VM can be very small, from under 40 KiB (Berry) to 367 KiB (QuickJS). In December 2026 QuickJS, Janet and Rhai are clearly active; Wren has had no release since 2021, and Squirrel and Berry none since 2022.

### Cited Findings
- Size, license and dates of all six languages are in table C above; each row carries its source.
- **Wren:** its creator handed the project over in November 2018 and named lack of time, social stress and a growing pile of issues and pull requests. — [Announcement](https://groups.google.com/g/wren-lang/c/cMUwij-NIn0)
- **Rhai** walks the syntax tree and now has an optional bytecode VM for which it claims a speed-up of 1.8-2x. — [README](https://raw.githubusercontent.com/rhaiscript/rhai/main/README.md)

### Inferences
- The small sizes belong to dynamic languages whose checks happen at run time. A static type checker adds code, but it can stay out of the app when only precompiled bytecode is shipped. flutter_eval works this way: release builds that do not compile on the device drop the compiler, which saves 4.4 MB in its demo app. — [flutter_eval README](https://raw.githubusercontent.com/ethanblake4/flutter_eval/HEAD/README.md)

### Gaps
- Janet's and Rhai's library size was not found. The published sizes use different platforms and build settings and cannot be compared exactly.

## Which of these languages have Swift-like syntax at all?

### Takeaway
Very few do, and none is a subset of Swift. Gravity, Cub and Lioness look like Swift but are dynamic; Galah is typed but mostly unimplemented; Buzz comes closest in features but spells them differently.

### Cited Findings
- **Buzz, similar to Swift:** `T?`, `??` and `?.`, enum cases written as `.fr` when the type is known, and mandatory labels for every argument after the first. — [Null safety](https://buzz-lang.dev/guide/null-safety.html), [enums](https://buzz-lang.dev/guide/enums.html), [functions](https://buzz-lang.dev/guide/functions.html)
- **Buzz, different from Swift:** `fun` instead of `func`, a return type after `>`, semicolons, and `if (opt -> x)` instead of `if let`. — [Functions](https://buzz-lang.dev/guide/functions.html), [null safety](https://buzz-lang.dev/guide/null-safety.html). Its integers have 48 bits. — [0.6.0 release](https://github.com/buzz-language/buzz/releases/tag/0.6.0)
- **Cub:** Swift-inspired, dynamic, MIT; release 1.0.1 on 2018-05-22, last commit 2018-09-25. — [README](https://raw.githubusercontent.com/louisdh/cub/master/README.md), [license](https://raw.githubusercontent.com/louisdh/cub/master/LICENSE)
- **Cub in an iOS app:** OpenTerm, a terminal app whose README links to the App Store, lists `cub` among its commands. Its last release was in May 2018. — [OpenTerm README](https://raw.githubusercontent.com/louisdh/openterm/master/README.md)
- **Lioness:** the same author's earlier dynamic language, MIT; 0.5.2 on 2017-07-14, last commit 2018-02-07. — [Repository](https://github.com/louisdh/lioness)
- **Galah:** typed, meant for embedding in Swift apps, MIT; its README says that most of it is not implemented. Last commit 2024-11-25. — [README](https://raw.githubusercontent.com/stackotter/galah/main/README.md)
- **Gravity:** dynamically typed with Swift-like syntax; see the separate notes on it. — [Repository](https://github.com/marcobambini/gravity)
- **Partial overlap:** Cyber writes optionals as `?T`, the Rust-like languages (Roto, Jarrah, Rune) have `match` with patterns, and Lobster checks unions. All of them use their own or Rust's notation, not Swift's, and the pages read show no Swift-style argument labels. — [Cyber docs](https://raw.githubusercontent.com/fubark/cyber/master/docs/docs.md), [Roto data types](https://roto.docs.nlnetlabs.nl/en/latest/writing/data_types.html), [Jarrah README](https://raw.githubusercontent.com/Configweave/jarrah/HEAD/README.md), [Lobster reference](https://raw.githubusercontent.com/aardappel/lobster/master/docs/source/language_reference.md)

### Inferences
- A strictly Swift-compatible, typed, embeddable language would have no direct competitor among the languages found here. The Swift interpreters covered by another researcher are the real comparison.
- Swift-like is not enough for the stated goal. Every Swift-inspired language found chose its own rules, and none can use Swift's compiler, editor support or documentation.

### Gaps
- Small private or unpublished projects cannot be excluded; the search covered GitHub, crates.io, pub.dev, Hacker News and general web search.

## What repeatedly goes wrong in such projects?

### Takeaway
Four causes return again and again: a home-made copy of the parent's type rules that drifts, bindings that need glue or fail silently, projects that depend on one person, and debugging support that comes late or never. The first two are design decisions that can be avoided at the start.

### Cited Findings
1. **Semantic drift through a second type checker.** Yaegi's maintainers give v0's own type checker and semantics as the reason for the rewrite. — [Yaegi v2 README](https://raw.githubusercontent.com/traefik/yaegi/v2.0.2/README.md). dart_eval's contributor guide names the same weak point in its own resolution and inference. — [CONTRIBUTING](https://raw.githubusercontent.com/ethanblake4/dart_eval/main/CONTRIBUTING.md)
2. **Silent leniency.** Scripts that only ran on Yaegi v0 may not be valid Go. — [Yaegi v2 README](https://raw.githubusercontent.com/traefik/yaegi/v2.0.2/README.md). hscript ignores type annotations. — [README](https://raw.githubusercontent.com/HaxeFoundation/hscript/HEAD/README.md). dart_eval skips the tests for code that must be rejected. — [suite.yaml](https://raw.githubusercontent.com/ethanblake4/dart_eval/main/test/sdk_language/suite.yaml)
3. **The binding layer.**
   - Reflection-based host libraries gave wrong results without an error in Yaegi v0. — [Yaegi v2 README](https://raw.githubusercontent.com/traefik/yaegi/v2.0.2/README.md)
   - A wrong binding in dart_eval shows up only at run time. — [CONTRIBUTING](https://raw.githubusercontent.com/ethanblake4/dart_eval/main/CONTRIBUTING.md)
   - ILRuntime needs adaptors and converters. — [README](https://raw.githubusercontent.com/Ourpalm/ILRuntime/master/ReadMe-EN.md)
   - Host generics work only for prepared concrete types in [EVM](https://raw.githubusercontent.com/andreyvit/evm/HEAD/README.md), [Roto](https://raw.githubusercontent.com/NLnetLabs/roto/main/README.md) and [HybridCLR](https://www.hybridclr.cn/en/docs/basic/aotgeneric).
4. **Dependence on one person.**
   - Wren's creator stepped back in 2018, and the last release is from 2021. — [Announcement](https://groups.google.com/g/wren-lang/c/cMUwij-NIn0)
   - Gluon had a gap of 34 months between 0.18.2 (2023-09-19) and 0.18.3 (2026-07-08). — [crates.io version list](https://crates.io/api/v1/crates/gluon/versions)
   - Nelua has had no commit for 18 months; its author does not encourage pull requests. — [README](https://raw.githubusercontent.com/edubart/nelua-lang/master/README.md)
   - Readers on Hacker News described Cyber as close to abandoned in August 2026 (readers' opinion, not the author's). — [Thread](https://news.ycombinator.com/item?id=49142130)
   - Mun is built in spare time and has had no release since December 2023. — [README](https://raw.githubusercontent.com/mun-lang/mun/main/README.md)
   - Cub's last commit came four months after its 1.0.1 release. — [Repository](https://github.com/louisdh/cub)
5. **Late or missing tools.**
   - HybridCLR cannot debug interpreted code. — [Unsupported features](https://www.hybridclr.cn/en/docs/basic/notsupportedfeatures)
   - Buzz got its first working language server and debugger in 0.6.0, almost four years after its [public introduction in November 2022](https://news.ycombinator.com/item?id=33690989). — [0.6.0 release](https://github.com/buzz-language/buzz/releases/tag/0.6.0)
   - An Umka contributor conceded missing tools in 2022. — [Hacker News](https://news.ycombinator.com/item?id=31721173)
   - Roto's one-year review still lists a formatter and a language server as future work. — [NLnet Labs, 2026-05-28](https://blog.nlnetlabs.nl/one-year-of-roto-the-compiled-scripting-language-for-rust/)
6. **Nearly the same language as the parent.** Roto moved its syntax closer to Rust, but its author states that it will never be a complete subset, because features outside Rust are planned. — [NLnet Labs, 2026-05-28](https://blog.nlnetlabs.nl/one-year-of-roto-the-compiled-scripting-language-for-rust/). Jarrah looks like Rust but shares structs by reference. — [README](https://raw.githubusercontent.com/Configweave/jarrah/HEAD/README.md). A Hacker News commenter preferred real Go through Yaegi to the Go-like Umka because of the ecosystem and tools (single opinion, 2022). — [Comment](https://news.ycombinator.com/item?id=31719904)
7. **Memory model chosen too early.** Umka 2.0 replaced reference counting with a garbage collector because cycles leaked; its `weak` keyword now has no effect. — [2.0 release](https://github.com/vtereshkov/umka-lang/releases/tag/v2.0)
8. **Bytecode treated as a stable or safe format.** AngelScript does not validate loaded bytecode. — [Precompiled scripts](https://www.angelcode.com/angelscript/sdk/docs/manual/doc_adv_precompile.html). EVM treats it as trusted input without a persisted format. — [README](https://raw.githubusercontent.com/andreyvit/evm/HEAD/README.md). dart_eval's format changed with 1.0. — [Changelog](https://raw.githubusercontent.com/ethanblake4/dart_eval/HEAD/CHANGELOG.md)

### Inferences
- A strict Swift subset avoids causes 2 and 6 by definition and softens cause 5: editing, completion, formatting and even debugging can happen in Xcode, with the script compiled as ordinary Swift against a module that declares the host API. This advantage exists only as long as the subset stays strict.
- Cause 1 stays, because the script engine needs its own checker on the device. It becomes controllable only with permanent comparison against `swiftc`, in both directions (same result, same rejection).
- A Swift subset cannot switch its memory model later as Umka did. Swift's reference counting is visible to programs through deinitialisers and `weak`; if scripts have only structs, enums and closures, cycles arise mainly through closures.
- Cause 4 is a risk for the developer's own project as well. The strict subset limits the damage: if the engine is abandoned, the scripts remain valid Swift.

### Gaps
- Most evidence comes from the projects' own documents. No systematic study of failed embeddable languages turned up; it was not searched for specifically.
- No maintainer of a subset implementation was found who reports on App Store review experience in detail.
