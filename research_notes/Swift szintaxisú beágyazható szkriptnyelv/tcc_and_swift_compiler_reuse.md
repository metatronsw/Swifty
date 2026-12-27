# A TCC-style embeddable compiler for a reduced Swift, and what can be reused from the Swift compiler

Research date: 2026-12-27. Line counts marked "counted" are physical lines (comments and blanks included), obtained on that day by streaming the raw source files through `wc -l`; nothing was cloned or run. They refer to the default branch on that day unless a tag or commit is named. Items marked "measured locally" are file metadata read on the build machine (Xcode 15.2, Swift 5.9.2, Intel, macOS 13).

## Can a TCC-like embeddable compiler be built for a reduced Swift? (overall answer)

### Takeaway
Yes, as a small, dependency-free, in-process library with a libtcc-like API (compile a string, bind host symbols, look up a function, run). Two of TCC's defining properties must be dropped: the no-AST single pass, because Swift's rules do not allow it, and machine-code output on iOS, because ordinary iOS apps may not execute generated code. The realistic product is a four-stage compiler to bytecode plus a VM, about 15,000-25,000 lines for a solid first version.

### Cited Findings
- Closest existing precedent: Lobster, a statically typed embeddable language. It generates C and runs it in-process through libtcc by default, or through MIR with `--mir` — [main.cpp](https://github.com/aardappel/lobster/blob/master/dev/src/main.cpp), [tccbind.cpp](https://github.com/aardappel/lobster/blob/master/dev/src/tccbind.cpp), [mirbind.cpp](https://github.com/aardappel/lobster/blob/master/dev/src/mirbind.cpp)
- Lobster's own documentation limits the JIT to desktop platforms and requires translation to C++ for everything else, naming iOS explicitly — [Lobster implementation notes](https://aardappel.github.io/lobster/implementation.html)
- LuaJIT disables its JIT compiler in iOS builds and runs as an interpreter there — [LuaJIT install page](https://luajit.org/install.html)
- From .NET 11, .NET apps on iOS use precompiled code plus an always-enabled interpreter, because the platform does not permit JIT — [Microsoft Learn, updated 2026-10-01](https://learn.microsoft.com/en-us/dotnet/maui/macios/interpreter)

### Inferences
- Because every script is also valid Swift, the best native compiler for this product already exists: scripts shipped with an app can be compiled into the app by Xcode as ordinary Swift files. A hand-written native backend would compete with swiftc, not with other script engines.
- Conditions for "yes": (1) bytecode VM as the primary target; (2) type inference limited to one statement at a time, rejecting anything the small checker cannot resolve; (3) Array, Dictionary, Optional and String hard-wired instead of general generics; (4) a native backend postponed or left out.

### Gaps
- Existing Swift-subset compilers were not searched for systematically here, so feasibility is argued from neighbouring languages, not from a direct precedent.

## TinyCC: architecture, size, speed, backends, API, license, maintenance

### Takeaway
TCC is alive (commits on 2026-12-26) and now tests itself on arm64 macOS, but its last formal release dates from December 2017 and it is still LGPL 2.1. Its single pass works because C requires declaration before use.

### Cited Findings
- Architecture: hand-written parser that makes one pass; code is generated directly as linked binary code; the only expression state kept is a value stack; optimization happens only at expression level — [tcc-doc, developer's guide](https://github.com/TinyCC/tinycc/blob/mob/tcc-doc.texi)
- Even TCC has three exceptions to the single pass: arrays of unknown size, targets that evaluate arguments in reverse order, and inline functions, whose bodies are stored as tokens and parsed again later — [tcc-doc](https://github.com/TinyCC/tinycc/blob/mob/tcc-doc.texi)
- Component sizes, counted at commit 99bb05f — [source tree](https://github.com/TinyCC/tinycc/tree/99bb05f00fa6494edb695c2e4df8140ef85e9c0a):

| Component | Files | Lines |
|---|---|---|
| Preprocessor and lexer | tccpp.c | 3,962 |
| Parser, types, target-independent code generation | tccgen.c | 9,142 |
| Library API | libtcc.c, libtcc.h | 2,381 |
| Run from memory | tccrun.c | 1,588 |
| Generic assembler | tccasm.c | 1,529 |
| Debug info | tccdbg.c | 2,697 |
| ELF / Mach-O / PE | tccelf.c / tccmacho.c / tccpe.c | 4,786 / 2,477 / 2,300 |
| arm64 backend (generator, relocations, assembler) | arm64-*.c | 5,180 |
| x86_64 backend (also uses the 1,750-line i386 assembler) | x86_64-*.c | 2,717 |
| arm / riscv64 / i386 / c67 backends | | 5,925 / 5,151 / 3,418 / 2,668 |
| All counted files | | 60,438 |
| One arm64 macOS configuration (core, ELF, Mach-O, arm64) | | 37,308 |

- Published compile speed: 859,000 lines/s and 29.6 MB/s for version 0.9.22 on a 2.4 GHz Pentium 4, about 9 times faster than GCC 3.2 -O0; x86 executable around 100 KB — [bellard.org/tcc](https://bellard.org/tcc/). The current README claims about 10 times faster than gcc -O0 for compile plus link — [README](https://github.com/TinyCC/tinycc/blob/mob/README)
- Quality of generated code: 40-46% of gcc -O2 speed (geometric mean, 15 small benchmarks, three machines), slightly below gcc -O0 — [MIR README, late 2026](https://github.com/vnmakarov/mir)
- arm64 macOS: the CI workflow builds and runs the test suite on a macos-15 arm64 runner — [build.yml](https://github.com/TinyCC/tinycc/blob/mob/.github/workflows/build.yml). The Apple silicon code was announced by Herman ten Brugge in November 2022 — [tinycc-devel](https://lists.gnu.org/archive/html/tinycc-devel/2022-11/msg00026.html)
- libtcc API: `tcc_new`, `tcc_set_output_type(TCC_OUTPUT_MEMORY)`, `tcc_compile_string`, `tcc_add_symbol`, `tcc_relocate`, `tcc_get_symbol`, `tcc_run`, `tcc_delete`, plus a custom allocator hook and an error callback — [libtcc.h](https://github.com/TinyCC/tinycc/blob/mob/libtcc.h)
- License: LGPL 2.1 — [COPYING](https://github.com/TinyCC/tinycc/blob/mob/COPYING). A relicensing table for MIT-style terms exists; most contributors agreed, one refused for arm-gen.c, and two entries are still open (tiny_libmaker.c; tcccoff.c and c67-gen.c) — [RELICENSING](https://github.com/TinyCC/tinycc/blob/mob/RELICENSING)
- LGPL 2.1 section 6 requires that recipients can modify the library and relink the application — [LGPL 2.1 text](https://www.gnu.org/licenses/old-licenses/lgpl-2.1.txt)
- Maintenance: last commit 2026-12-26, several contributors active in that week — [repo.or.cz](https://repo.or.cz/tinycc.git). The VERSION file says 0.9.28rc; the last release files (0.9.27) are dated 2017-12-17 — [Savannah downloads](https://download.savannah.gnu.org/releases/tinycc/). Fabrice Bellard no longer works on it — [bellard.org/tcc](https://bellard.org/tcc/)

### Inferences
- What is worth copying from TCC is the API shape and the everything-in-one-library design, not the code. LGPL relinking terms are awkward for a statically linked App Store binary.
- libtcc's run code protects pages with `mprotect` and contains no `MAP_JIT` ([tccrun.c](https://github.com/TinyCC/tinycc/blob/mob/tccrun.c)), so a Hardened Runtime app would probably need the broader allow-unsigned-executable-memory entitlement. Not tested.

### Gaps
- The lines-per-second figure is about 20 years old. A newer independent compile-speed benchmark was not looked for.

## Which small code generators could replace a hand-written backend?

### Takeaway
MIR is the best fit if a macOS JIT is ever wanted: MIT license, plain C, Apple silicon support with `MAP_JIT`, and far better code than TCC. QBE is smaller but only emits assembly text, so it cannot run code in-process. None of them removes the iOS restriction.

### Cited Findings

| Project | License | Size | Apple arm64 | Runs code in-process | Published speed |
|---|---|---|---|---|---|
| [QBE 1.3](https://c9x.me/compile/releases.html) (2026-06-01) | [MIT](https://c9x.me/git/qbe.git/plain/LICENSE) | 16,106 lines [counted](https://c9x.me/git/qbe.git/tree/): core 9,082, arm64 1,970 | Yes, `arm64_apple` since 1.1 (2023) | No, writes assembly for an external assembler | 68-71% of gcc -O2 ([MIR README](https://github.com/vnmakarov/mir), via cproc) |
| [MIR 1.1.0](https://github.com/vnmakarov/mir) | [MIT](https://github.com/vnmakarov/mir/blob/master/LICENSE) | 24.3K lines, 554 KB of code (generator) | Yes, macOS on M1-M6 | Yes, JIT and an interpreter | Compiles 43x faster than gcc -O2; code at 81-92% of gcc -O2; its interpreter is 25x slower than its JIT |
| [Cranelift](https://cranelift.dev/) | [Apache-2.0 WITH LLVM-exception](https://github.com/bytecodealliance/wasmtime/blob/main/cranelift/Cargo.toml) | about 200,000 lines of Rust | [Yes](https://github.com/bytecodealliance/wasmtime/blob/main/cranelift/README.md) | Yes, but the JIT crate calls itself [extremely experimental](https://github.com/bytecodealliance/wasmtime/blob/main/cranelift/jit/README.md) | About 10x faster to compile and about 14% slower code than an LLVM-based system |
| [DynASM](https://luajit.org/dynasm.html) | MIT | 2,987 lines for the arm64 set, [counted](https://github.com/LuaJIT/LuaJIT/tree/v2.1/dynasm) | arm64 module exists | Yes, as a template assembler; the preprocessor is a Lua script | No optimizer |
| [AsmJit](https://asmjit.com/) | [Zlib](https://github.com/asmjit/asmjit/blob/master/LICENSE.md) | about 500 kB compiled with three backends | AArch64, handles `MAP_JIT` | Yes, assembler with optional register allocator | None collected |
| [sljit](https://github.com/zherczeg/sljit) | [BSD 2-clause](https://github.com/zherczeg/sljit/blob/master/LICENSE) | 12,470 lines for core plus arm64, counted | Yes, [Apple allocator with `MAP_JIT`](https://github.com/zherczeg/sljit/blob/master/sljit_src/allocator_src/sljitExecAllocatorApple.c) | Yes, low-level | None collected |
| LLVM | [Apache 2.0 with LLVM Exceptions](https://github.com/llvm/llvm-project/blob/main/LICENSE.TXT) | over 20 million lines, per [Cranelift's site](https://cranelift.dev/) | Yes | Yes | Reference quality, slowest to compile |

- QBE's own document still says under 8,000 lines — [QBE vs LLVM](https://c9x.me/compile/doc/llvm.html); this is out of date against the count above.
- MIR's author estimates that an experienced developer needs 1-2 months to port MIR to another CPU — [MIR README](https://github.com/vnmakarov/mir)
- Lobster's MIR binding is 232 lines and its TCC binding 78 lines (counted) — [mirbind.cpp](https://github.com/aardappel/lobster/blob/master/dev/src/mirbind.cpp), [tccbind.cpp](https://github.com/aardappel/lobster/blob/master/dev/src/tccbind.cpp)
- Pulley, Wasmtime's interpreter target, shows a third option: a full optimizer (Cranelift) that emits bytecode designed for an interpreter. Its documentation expects roughly a 10x slowdown against native and says the format is not portable between Wasmtime versions — [Pulley documentation](https://docs.wasmtime.dev/examples-pulley.html)

### Inferences
- Order of preference if a macOS JIT is ever added: MIR, then sljit or AsmJit. LLVM and Cranelift are out of proportion to a Lua-sized language, and Cranelift adds a Rust toolchain.
- MIR's own interpreter is no substitute for a purpose-built VM on iOS: 25x slower than native is too much.
- Pulley is the model for the separate "compile to a VM-optimized form first" mode: spend the optimization effort before execution, ship bytecode, recompile after every edit.

### Gaps
- All MIR performance figures come from MIR's author, not from an independent benchmark.
- DynASM's status on Apple arm64 and AsmJit's line count were not confirmed.

## Which Swift features prevent a true single pass, and what is the smallest reasonable pass structure?

### Takeaway
Use before declaration, inference from context, and type layout each rule out TCC's scheme. An AST plus four stages is enough: parse, resolve declarations and layouts, check bodies, emit.

### Cited Findings
- Swift's own design note treats parsing as a global phase: the top-level declarations of every file must be parsed before names can be looked up — [DeclarationTypeChecker.rst](https://github.com/swiftlang/swift/blob/main/docs/proposals/DeclarationTypeChecker.rst)
- Type information flows both ways, from leaves to root and from context down to literals and closures — [TypeChecker.md](https://github.com/swiftlang/swift/blob/main/docs/TypeChecker.md)
- That inference never crosses a single expression or statement — [TypeChecker.md](https://github.com/swiftlang/swift/blob/main/docs/TypeChecker.md), [Swift book, Types](https://github.com/swiftlang/swift-book/blob/main/TSPL.docc/ReferenceManual/Types.md)
- Closure parameter and result types are inferred from the function type the closure is passed to — [Swift book, Closures](https://github.com/swiftlang/swift-book/blob/main/TSPL.docc/LanguageGuide/Closures.md)
- Recursive enums need the `indirect` modifier, which makes the compiler insert a level of indirection — [Swift book, Declarations](https://github.com/swiftlang/swift-book/blob/main/TSPL.docc/ReferenceManual/Declarations.md)
- Umka, a statically typed scripting language that emits bytecode straight from its parser, has function prototypes in the language — [umka_stmt.c](https://github.com/vtereshkov/umka-lang/blob/master/src/umka_stmt.c), [lang.md](https://github.com/vtereshkov/umka-lang/blob/master/doc/lang.md)
- chibicc's README contrasts its own multi-pass design with TCC's one pass — [chibicc](https://github.com/rui314/chibicc). Gravity uses an AST, two semantic passes, an IR and an optimizer — [Gravity compiler sources](https://github.com/marcobambini/gravity/tree/master/src/compiler)
- Size of the general solution: the nine constraint-system files counted in swiftc total 58,167 lines — [lib/Sema](https://github.com/swiftlang/swift/tree/main/lib/Sema)

### Inferences

| Swift feature | Why a single pass fails | Smallest fix |
|---|---|---|
| Functions and types used before their declaration | The target is unknown when the call is parsed | Parse everything first, then collect declarations |
| Literals typed from context (`2 + x` with `x: Double`) | The left operand would be emitted too early | Expression tree per statement |
| Closures typed from the callee | `$0` has no type until the callee is known | Check left to right, passing the expected type down |
| Enum payloads and `indirect` | Size depends on types that may appear later | Layout step after all types are known |
| Exhaustive `switch` | Needs the complete list of cases | Same declaration step |
| Optionals (implicit wrapping, `if let`, chaining) | Needs the expected type | Handled by the same expected-type mechanism |
| Captured `var` | Must be known before the variable is placed | Flag captures during checking, before emission |

- Recommended structure: (1) lex and parse the module to an AST; (2) resolve type declarations and signatures, compute layouts; (3) check bodies statement by statement in both directions, including definite initialization and exhaustiveness; (4) emit bytecode in one walk. An optional (5), an optimizer over the bytecode or a small IR, belongs in the precompiled mode only.
- Why a small checker is safe here: the language must only accept less than Swift, never give a different meaning. Without implicit numeric conversions, a simple checker tends to fail instead of silently diverging. For `let x: Double = 5 / 2`, Swift computes 2.5; a naive bottom-up checker sees an Int and reports a mismatch. The user adds an annotation and the script still compiles in Swift.

### Gaps
- The safety argument above is own reasoning, not taken from a source, and should be tested against swiftc.

## Where may generated machine code run, and is a native backend useful for this product?

### Takeaway
Not on iOS devices for ordinary apps, confirmed by Apple staff in November 2026. On macOS it is allowed, including in the Mac App Store. A native backend is therefore an optional macOS extra, not part of the core.

### Cited Findings

| Environment | Code generated at run time | Source |
|---|---|---|
| iOS and iPadOS device | No. Asked whether ordinary third-party apps can use JIT, Quinn of Apple Developer Technical Support answered: "They cannot." The entitlement needs a provisioning profile that only alternative browser engines can get; the same applies to iOS's child platforms | [Apple forums, Nov 2026](https://developer.apple.com/forums/thread/858626) |
| iOS Simulator | Works on Intel. For arm64 the sources conflict: Microsoft says it is disallowed in arm64 simulator apps, while a FlutterFlow issue lists the simulator as working for JIT-based debug builds | [Microsoft Learn](https://learn.microsoft.com/en-us/dotnet/maui/macios/interpreter); [FlutterFlow issue](https://github.com/FlutterFlow/flutterflow-issues/issues/6607) (search extract) |
| macOS with Hardened Runtime | Yes, with `com.apple.security.cs.allow-jit` and `MAP_JIT`; one such memory region per app | [Apple, Porting JIT compilers](https://developer.apple.com/documentation/apple-silicon/porting-just-in-time-compilers-to-apple-silicon) |
| macOS on Apple silicon, any app | A thread cannot write and execute the same region at once, with or without Hardened Runtime | [same page](https://developer.apple.com/documentation/apple-silicon/porting-just-in-time-compilers-to-apple-silicon) |
| Mac App Store | Apple DTS states the store places no restrictions on JIT and still recommends enabling the Hardened Runtime | [Apple forums, Sep 2024](https://developer.apple.com/forums/thread/764282) |

- Apple's entitlement page names an app that builds a dynamically compiled macro language as a legitimate use — [allow-jit](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.security.cs.allow-jit)
- Open risk: a sandboxed Mac App Store app embedding V8 worked on macOS 15 but crashed on macOS 26 on Apple silicon (April 2026); the thread shows no fix — [Apple forums](https://developer.apple.com/forums/thread/821584)
- A sample that embeds Clang/LLVM ran on Mac Catalyst and in the simulator, but was killed on a real iPhone because the generated code was unsigned — [LLVM-On-iOS](https://github.com/light-tech/LLVM-On-iOS)
- App Review guideline 2.5.2 forbids downloading or executing code that changes app functionality, with a narrow exception for educational apps; 2.4.5(iv) has a similar rule for the Mac App Store — [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)

### Inferences
- For iOS a native backend is useless at run time and redundant at build time, since swiftc compiles the same scripts to signed native code.
- For macOS it could pay off only when end users write performance-critical scripts inside the app. Even then, emitting C or MIR for MIR's JIT is far cheaper than writing a backend.
- One code path on both platforms (the VM) also means one behaviour to test.

### Gaps
- JIT behaviour in the arm64 simulator was not settled.

## How much work is it? Sizes, history and a component table

### Takeaway
Comparable complete languages are 12,000-30,000 lines. The best match, Umka (statically typed, embeddable, bytecode VM), has 18,443 lines and took three years from first commit to 1.0. A prototype is a much smaller job, about 6,000-8,000 lines.

### Cited Findings
- Totals and history (lines counted; commit counts and dates from the repositories):

| Project | Lines | History |
|---|---|---|
| [clox](https://github.com/munificent/craftinginterpreters/tree/master/c) | 4,945 | Teaching VM, dynamically typed |
| [chibicc](https://github.com/rui314/chibicc) | 8,916 | C compiler to assembly text, no optimizer; 316 commits, history deliberately rewritten, so dates say nothing about effort |
| [Wren](https://github.com/wren-lang/wren) | 12,399 | First commit 2013-10-22; [0.4.0](https://github.com/wren-lang/wren/releases/tag/0.4.0) on 2021-04-09; 1,801 commits |
| [QBE](https://c9x.me/git/qbe.git/tree/) | 16,106 | 1.0 came [8 years after the first commit](https://c9x.me/compile/releases.html) |
| [Umka](https://github.com/vtereshkov/umka-lang) | 18,443 | First commit 2020-04-18; [1.0](https://github.com/vtereshkov/umka-lang/releases/tag/v1.0) on 2023-04-27; 1,177 commits; now at 2.0 |
| [Gravity](https://github.com/marcobambini/gravity) | 28,153 | Public since 2017-02-24; 826 commits; latest 0.9.9; README says compiler plus VM add under 200 KB |
| [Lua 5.4.7](https://github.com/lua/lua/tree/v5.4.7) | 29,375 | Repository history from 1993; 5,898 commits |
| [Lobster](https://github.com/aardappel/lobster) | about 30,000 (compiler, VM and core built-ins only) | Repository since 2013-06-10; 3,204 commits |

- A Swift-specific data point: Joe Hinkle's Swift interpreter, built on SwiftSyntax, was first shown in February 2021, rewritten as a bytecode interpreter by November 2021, and in June 2026 had over 1,000 passing end-to-end tests — [Swift Forums](https://forums.swift.org/t/demo-of-my-swift-interpreter-that-uses-swiftsyntax/44379). As of 2026-06-07 its main repository was not public; he plans an incremental release, probably under MIT, and says the latest months were almost entirely driven by an AI coding tool — [post 20](https://forums.swift.org/t/demo-of-my-swift-interpreter-that-uses-swiftsyntax/44379/20)
- Component sizes, counted from the projects above:

| Component | Range for a first version | Taken from |
|---|---|---|
| Lexer | 670-1,300 | Lua 672, chibicc 805, Lobster 867, Umka 1,137, Gravity 1,294 (clox 299; Swift's own lexer 4,029) |
| Parser and AST | 3,700-4,000 | chibicc 3,675, Lobster 3,727, Gravity 4,005 |
| Type checker | 2,650-10,350 | Umka type, identifier and constant tables 2,651 (its checks are also spread through a 5,508-line parser); Lobster 6,725, or 10,346 with its tables |
| IR and optimizer | 430-1,400, or about 4,300 for SSA | Lobster 432, Gravity 1,379, QBE passes 4,260 |
| Bytecode generator | 1,250-2,200 | Umka 1,248, Lua 1,975, Gravity 2,211 |
| VM, values, memory management | 4,150-11,550 | Lobster 4,157, Umka 4,432, Wren 5,246, Lua 11,547 (clox 2,668) |
| Runtime library | 1,200-7,850 | Umka 1,225, Wren 1,750, Gravity 3,857, Lua 7,838 |
| Host API and native bindings | 720-2,050 | Lobster 721, Umka 754, Lua 2,038 |
| Bytecode save and load | about 600 | Lua 600 |
| Command-line tool | 220-690 | Umka 217, Gravity 525, Lua 688 |
| Tests | 3,100-18,400 | chibicc 3,146, Umka 9,656, Lua 18,412 |
| Optional: native backend per CPU | 1,600-5,200 | chibicc 1,595, QBE arm64 1,970, MIR arm64 3,864, TCC arm64 5,180 (plus 2,477 for Mach-O) |

### Inferences
- Adding the low ends without tests and native backend gives about 15,600 lines. Together with the project totals this supports **15,000-25,000 lines for a first full version, plus 5,000-15,000 lines of tests**.
- **Prototype: 6,000-8,000 lines** (own estimate: clox-sized VM and emitter, plus a real parser and a basic checker).
- The type checker is the largest uncertainty and the part with the least reusable code.
- Time for one human developer: Umka suggests around three years to a mature 1.0 at a hobby pace. The basic COCOMO formula (organic mode, 2.4 x KLOC^1.05) gives 16-21 person-months for the prototype size and 41-70 for the full size. That is an old industrial model and should be read as an upper bound.
- If an AI coding agent writes the prototype, writing 6,000-8,000 lines plus tests is minutes of generation and probably a few hours with build, test and fix cycles. Checking behaviour against swiftc and human review then set the pace, not writing speed.

### Gaps
- How much of each project was written by one person was not checked. Hours worked are not published for any of them.
- An automatic generator of Foundation bindings, which this project would want, is not covered by any of the counted projects, so the table has no size reference for it.

## What do the swift-syntax modules give, and what needs the full compiler?

### Takeaway
swift-syntax provides a complete, official Swift parser that runs on iOS 13 and later, with operator precedence, name lookup and `#if` handling. It does no type checking. Everything after parsing must be written or taken from the full compiler.

### Cited Findings
- swift-syntax works on a source-accurate syntax tree, and its major versions follow Swift versions — [README](https://github.com/swiftlang/swift-syntax). Version 604.0.0 is dated 2026-09-15 — [release](https://github.com/swiftlang/swift-syntax/releases/tag/604.0.0)
- Modules, counted at 604.0.0 — [Sources](https://github.com/swiftlang/swift-syntax/tree/604.0.0/Sources):

| Module | Lines | Use here |
|---|---|---|
| SwiftParser | 28,134 (lexer 4,029) | Source text to syntax tree, with error recovery |
| SwiftSyntax | 117,504 (110,539 generated) | Node types and visitors |
| SwiftOperators | 2,001 | Turns flat operator sequences into trees; includes a ready table for the standard library operators — [OperatorTable+Defaults.swift](https://github.com/swiftlang/swift-syntax/blob/604.0.0/Sources/SwiftOperators/OperatorTable+Defaults.swift) |
| SwiftLexicalLookup | 787 | Unqualified name lookup outside the compiler; the notes list small differences from the compiler — [602 notes](https://github.com/swiftlang/swift-syntax/blob/main/Release%20Notes/602.md) |
| SwiftIfConfig | 3,359 | Evaluates `#if` conditions |
| SwiftDiagnostics, SwiftParserDiagnostics | 1,227 and 4,925 | Message model and syntax error texts |

- SwiftIfConfig and SwiftLexicalLookup are available as products from 601, not in 600 — [601.0.1 manifest](https://github.com/swiftlang/swift-syntax/blob/601.0.1/Package.swift), [600.0.1 manifest](https://github.com/swiftlang/swift-syntax/blob/600.0.1/Package.swift)
- Releases 602 to 604 declare tools version 5.9 and iOS 13 / macOS 10.15 as minimum; the main branch already requires 6.2 — [604.0.0 manifest](https://github.com/swiftlang/swift-syntax/blob/604.0.0/Package.swift), [main manifest](https://github.com/swiftlang/swift-syntax/blob/main/Package.swift)
- Size: the arm64 parts of the prebuilt libraries in Xcode 15.2 are 11.4 MiB (SwiftSyntax), 1.9 MiB (SwiftParser) and 0.3 MiB (SwiftOperators) — measured locally with `lipo -detailed_info`
- License: Apache 2.0 with Runtime Library Exception — [LICENSE.txt](https://github.com/swiftlang/swift-syntax/blob/main/LICENSE.txt)

### Inferences
- Needs the full compiler or own code: type checking, overload resolution, definite initialization, exhaustiveness, layout, SIL.
- Trade-off on device: about 13.6 MiB per architecture (upper bound, before dead-code stripping) saves roughly 4,500-5,300 hand-written lines of lexer and parser. That is large next to a VM of a few hundred kilobytes.
- Sensible split: use swift-syntax in the prototype and in the developer tools, and a hand-written parser in the shipped runtime, checked against SwiftParser in tests.
- The license exception covers code that ends up in a product by compiling with Swift. Shipping swift-syntax itself inside an app most likely still requires the normal Apache attribution. Not legal advice.

### Gaps
- The size of swift-syntax statically linked and stripped in an iOS app was not found (one search) and not measured.
- Whether 602-604 really build with Swift 5.9.2 was not tested; only the manifest was read.

## Could the C++ compiler libraries (AST, Sema, SIL, IRGen, LLVM) be embedded in an iOS app?

### Takeaway
Technically conceivable, practically no: well over 100 MB, no library interface, tied to one compiler version, and its native output still could not run on the device.

### Cited Findings
- `swift-frontend` in Xcode 15.2 is 149.4 MiB for x86_64 and 139.0 MiB for arm64, 288.4 MiB as one file, and also links ten swift-syntax libraries, ncurses, zlib and libc++ — measured locally
- Slava Pestov puts a stripped binary at about 125 MB (July 2025); Max Desiatov adds that the toolchain cannot easily be used as a library — [Swift Forums](https://forums.swift.org/t/using-swift-as-a-embedded-scripting-language-for-a-macos-app/81132)
- Apple DTS, asked about running Swift scripts on iOS (June-July 2025): possible, but embedding the compiler is not trivial. For plug-ins made by developers, Apple points to compiling Swift to WebAssembly; users typing code into the app is described as the hard case — [Apple forums](https://developer.apple.com/forums/thread/790932)
- Precedent on desktop: GitHub's CodeQL extractor links prebuilt static libraries of the Swift compiler — [build file](https://github.com/github/codeql/blob/main/swift/third_party/BUILD.swift-llvm-support.bazel), [artifact description](https://github.com/github/codeql/blob/main/swift/third_party/resources/README.md). In October 2026 it did not support Swift 6.4 on any platform — [GitHub changelog, 2026-10-19](https://blog.github.com/changelog/2026-10-19-codeql-changes-for-macos-27-xcode-27-and-swift-6-4/)
- Precedent on iPad, by Apple itself: Swift Playground 4.7 includes Swift 6 and the iOS 26 SDK — [Apple](https://developer.apple.com/swift-playground/release-notes/)
- Precedent by a third party, but not Swift: a-Shell compiles C and C++ on the device with clang to WebAssembly and interprets the result — [a-Shell](https://holzschu.github.io/a-Shell_iOS/). The App Store lists 2.4.2 (2026-12-20) at about 2.1 GB, which also covers Python, TeX and more — [App Store lookup data](https://itunes.apple.com/lookup?id=1473805438&country=us)
- License: Apache 2.0 with Runtime Library Exception, so the license is not the obstacle — [LICENSE.txt](https://github.com/swiftlang/swift/blob/main/LICENSE.txt)

### Inferences
- Even an embedded compiler would only move the problem: its output would still need an interpreter on iOS, and it would also need the standard library's module files.

### Gaps
- No third-party iOS app that embeds the Swift compiler turned up in the searches made. How Swift Playground is permitted to run its output is not publicly documented in the sources read.
- GitHub does not state why Swift 6.4 is unsupported; version coupling is a plausible reading, not a confirmed one.

## Off-device route: run the real swiftc on the developer's machine and translate its output to VM bytecode

### Takeaway
Feasible, but every rich output format is tied to the compiler version. The type-checked AST as JSON (Swift 6.1 and later) is the easiest input, SIL is workable but heavier, LLVM IR is too low-level, and WebAssembly is the only stable format. The biggest loss in all cases is editing scripts on the device.

### Cited Findings

| swiftc output | Stability | Notes |
|---|---|---|
| `-dump-ast -dump-ast-format json` | The option's help text says no format is guaranteed stable between compiler versions | Type-checked tree. Present in 6.1, absent in 5.9.2, 5.10 and 6.0 — [Options.td](https://github.com/swiftlang/swift/blob/main/include/swift/Option/Options.td) |
| `-emit-sil` (canonical SIL) | Binary form is explicitly unstable and incompatible between compiler versions; no promise was found for the text form | The text form depends on Swift's type system and declarations — [SIL.md](https://github.com/swiftlang/swift/blob/main/docs/SIL/SIL.md). 238 instruction headings — [Instructions.md](https://github.com/swiftlang/swift/blob/main/docs/SIL/Instructions.md) |
| `-emit-ir`, `-emit-bc` | Current LLVM reads bitcode back to 3.0; no promise for the text form | [LLVM Developer Policy](https://llvm.org/docs/DeveloperPolicy.html) |
| WebAssembly (Swift SDK for Wasm, from 6.2) | Standard format; the SDK version must exactly match the toolchain | Embedded Swift variant gives much smaller files but is still experimental — [swift.org](https://www.swift.org/documentation/articles/wasm-getting-started.html) |

- SIL keeps some high-level meaning: standard library operations such as array count or bounds checks carry `@_semantics` tags and appear as calls that the optimizer treats as single operations — [HighLevelSILOptimizations.rst](https://github.com/swiftlang/swift/blob/main/docs/HighLevelSILOptimizations.rst)
- Embedded Swift is a strict subset with the same meaning as full Swift, but has no Objective-C interoperability, no reflection, and no printing of arbitrary types — [language subset](https://docs.swift.org/latest/documentation/embeddedswift/languagesubset)
- WebAssembly runtimes for iOS: WasmKit, written in Swift, MIT, an interpreter without JIT. The current README names iOS 18 and macOS 15 as minimum; tag 0.2.0 still declared iOS 12 and macOS 10.13 — [README](https://github.com/swiftwasm/WasmKit), [0.2.0 manifest](https://github.com/swiftwasm/WasmKit/blob/0.2.0/Package.swift). wasm3 (MIT) lists iOS but is in minimal maintenance — [wasm3](https://github.com/wasm3/wasm3)
- Tools that consume swiftc output:
  - SWAN, an academic analyser, parses textual SIL (claimed 99% coverage) into its own simpler IR. It was tested with Swift 5.8.1, and its last commit is from April 2025 — [SWAN](https://github.com/themaplelab/swan)
  - Infer has a capture mode for `swiftc` in its bitcode integration, so it goes through LLVM bitcode — [Infer API docs](https://fbinfer.com/odoc/next/infer/Integration/Bitcode/index.html)
  - Rollout (2016) inserted hooks at SIL level so that JavaScript patches could replace Swift methods, with many limits — [InfoQ](https://www.infoq.com/news/2016/11/rollout-patches-swift-ios-apps/)
  - The compiler itself has a small SIL evaluator for constant expressions, 2,274 lines (counted) — [ConstExpr.cpp](https://github.com/swiftlang/swift/blob/main/lib/SILOptimizer/Utils/ConstExpr.cpp)
- Limits of the current build machine:
  - Since 2026-04-28, App Store uploads must be built with Xcode 26 or later — [Apple upcoming requirements](https://developer.apple.com/news/upcoming-requirements/)
  - Xcode 26 to 26.3 need macOS 15.6, 26.4.1 to 26.6 need macOS 26.2, and Xcode 27 needs macOS 26.6 — [Xcode support](https://developer.apple.com/support/xcode/)
  - On an Intel processor, Xcode 26 is the last usable version — [note on Apple's JIT porting page](https://developer.apple.com/documentation/apple-silicon/porting-just-in-time-compilers-to-apple-silicon)
  - The installed Xcode 15.2 on macOS 13 therefore cannot produce an App Store upload today.

### Inferences
- What is lost with any off-device translation: editing or evaluating scripts on the device, independence from Apple's release cycle, and simple error messages that point to script source. The developer also needs a Mac with a matching toolchain.
- What a SIL translator would face: explicit reference counting and ownership instructions, generic standard library calls with witness tables, and compiler changes every release. Reusing swiftc's checker saves the type checker but adds a parser and translator that must be repaired with each version.
- With LLVM IR, structs, enums and strings are already pointers and runtime calls. Mapping them back to safe VM values is harder than writing the front end.
- WebAssembly is a valid product for a different goal (plug-ins built by developers). Every string and array must be copied across the memory boundary, and direct calls into Foundation need hand-written bridges.
- Best use of swiftc here: (a) as a validator, running `swiftc -typecheck` on every script together with a Swift file declaring the host API; (b) as the native build path for scripts bundled with the app.
- The separate precompiled mode does not need swiftc. The language's own front end can run on the Mac or on the device and write optimized bytecode; saving and loading is about 600 lines in Lua.

### Gaps
- No project that interprets SIL, and no public hot-patch framework based on interpreting SIL, was found in English or Chinese searches. That is weak evidence of absence.
- The size and shape of real SIL output for typical scripts was not measured, because the task was limited to reading sources. A quick check on the machine is `swiftc -emit-sil -Onone script.swift` and the same with `-O`.

## What can be reused for tooling?

### Takeaway
Nearly all editor and test tooling comes for free, because scripts are valid Swift. This is the strongest practical argument for the strict-subset rule.

### Cited Findings
- SourceKit-LSP ships with Swift toolchains and Xcode — [README](https://github.com/swiftlang/sourcekit-lsp). Files outside any build system can be given their own compiler flags through `fallbackBuildSystem` — [configuration](https://github.com/swiftlang/sourcekit-lsp/blob/main/Documentation/Configuration%20File.md)
- swift-format is part of the toolchain from Swift 6 / Xcode 16 and is built on swift-syntax — [README](https://github.com/swiftlang/swift-format)
- Swift's tests are lit-based files under `swift/test` — [Testing.md](https://github.com/swiftlang/swift/blob/main/docs/Testing.md). Files directly in the folders: [test/Interpreter](https://github.com/swiftlang/swift/tree/main/test/Interpreter) 462, [test/Parse](https://github.com/swiftlang/swift/tree/main/test/Parse) 186, [test/SILGen](https://github.com/swiftlang/swift/tree/main/test/SILGen) 962 (counted from the GitHub listing)
- The standard operator and precedence table can be copied from SwiftOperators — [OperatorTable+Defaults.swift](https://github.com/swiftlang/swift-syntax/blob/604.0.0/Sources/SwiftOperators/OperatorTable+Defaults.swift)

### Inferences
- Completion, error highlighting and formatting for script files need only a stub module that declares the host API. An additional small checker must report valid Swift that is outside the subset.
- Best test strategy: run each script both as normal Swift and in the VM and compare the output. It directly tests the rule that everything accepted here must behave the same in Swift.
- Only part of Swift's own test suite will apply, since many tests use classes, protocols and generics. Filtering with the subset parser would show how many.

### Gaps
- The share of Swift's tests that fall inside the planned subset was not determined.
- Side finding, not researched: an App Store app (ID 1544749600) already uses the planned project name as part of its title. It appeared in unrelated search results.
