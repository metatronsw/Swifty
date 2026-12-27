# Full Embedded Swift through the official compiler: build on the Mac, interpret in the app

Research date: 2026-12-27. "Local test" means: compiled and run on the research machine with `/usr/bin/swiftc` 5.9.2 (Xcode 15.2, x86_64, macOS 13). That compiler has no Embedded mode and no WebAssembly target, so no figure here was measured with the real tool chain. My own conclusions are marked "Inference:". "Vendor" marks claims by a project about itself.

This note builds on `tcc_and_swift_compiler_reuse.md`, `aot_optimized_bytecode.md`, `existing_swift_interpreters.md` and `app_store_rules.md` of the base study and repeats them only where something changed.

## 1. Bottom line

The route works today and is the only one that gives protocols, protocol composition, classes, inheritance, generics, `any` types, typed and untyped `throws` and actors without writing a compiler: `swiftc` does all checking and lowering, and the app only carries a WebAssembly interpreter. Since Swift 6.4 the Embedded subset covers nearly everything the supplementary study asks for; missing are `weak`/`unowned`, `Mirror`, `Codable`, casting to a protocol type and generic calls on `any` values. Modules are small (about 11 KB for pure logic, 100 to 150 KB with Unicode strings and JSON) and on Apple silicon the faster interpreters run optimised code about 4 to 8 times slower than a JIT compiler would. The weak side is the boundary: only numbers cross it, so every string, struct and object needs generated glue, and native Foundation is reachable only through a shim module that carries Foundation's names. That shim idea is not theoretical: three public projects do it, and a local test compiled one source file unchanged against both a shim and the real Foundation. Two projects found in this round are direct precedents that the base study missed: Patch (compiled Swift updates, Embedded by default, run in WasmKit inside iOS apps) and Isomer (whole app features on WasmKit); neither has a confirmed App Review history. The price is that end users cannot write scripts on the device unless the app ships a roughly 340 MB compiler package, which one open-source project has done but nobody has taken through the App Store. Inference: use it as an optional "developer-built module" tier or as a reference implementation next to the own compiler and VM, not as a replacement, because both accept strict Swift and can share the same sources.

## 2. Findings

### 2.1 Embedded Swift to WebAssembly today

**Tool chain**

- One download from swift.org installs two SDKs, `swift-6.4.4-RELEASE_wasm` and `swift-6.4.4-RELEASE_wasm-embedded`. The build command is `swift build --swift-sdk swift-6.4.4-RELEASE_wasm-embedded`, and the SDK must match the compiler version exactly. The page still calls the Embedded mode experimental. — [Swift SDKs for WebAssembly](https://www.swift.org/documentation/articles/wasm-getting-started.html)
- Without SwiftPM the flags are `-target wasm32-unknown-none-wasm -enable-experimental-feature Embedded -enable-experimental-feature Extern -wmo -Osize`; imports are declared with `@_extern(wasm, module:, name:)` and exports with `@_expose(wasm, …)` or `@_cdecl`. — [WasmKit example hello.swift](https://github.com/swiftwasm/WasmKit/blob/main/Examples/wasm/hello.swift)
- Xcode's own compiler cannot emit WebAssembly, because Apple builds its LLVM without that backend. — [Patch, 2026-05-04, updated 2026-08-22](https://patchrelease.com/blog/swift-to-webassembly) (vendor)
- The compiler's build script sets macOS 13.0 as the lowest system for the tool chain, on `release/6.4.x` as well as `main`, and still has an x86_64 branch. — [build-script-impl](https://github.com/swiftlang/swift/blob/main/utils/build-script-impl). Inference: the 6.4.4 tool chain should run on an Intel Mac with macOS 13; I did not install it.
- Download sizes on 2026-12-27: tool chain 1.59 GB, WebAssembly SDK 93 MB (HTTP `Content-Length` of the [6.4.4 package](https://download.swift.org/swift-6.4.4-release/xcode/swift-6.4.4-RELEASE/swift-6.4.4-RELEASE-osx.pkg) and the [SDK bundle](https://download.swift.org/swift-6.4.4-release/wasm-sdk/swift-6.4.4-RELEASE/swift-6.4.4-RELEASE_wasm.artifactbundle.tar.gz)).

**Language coverage**

| Feature | Embedded Swift 6.4 | Source |
|---|---|---|
| Classes, inheritance, `override`, runtime polymorphism | yes; overridable generic methods in classes are not allowed | [language subset](https://docs.swift.org/embedded/documentation/embedded/languagesubset), [non-final generic methods](https://docs.swift.org/embedded/documentation/embedded/nonfinalgenericmethods) |
| Protocols, extensions, generics | yes; generics are always specialised | [language subset](https://docs.swift.org/embedded/documentation/embedded/languagesubset) |
| `any P`, `any P & Q`, `Any`, `AnyObject` | yes since 6.4; before that only class-bound ones | [Swift.org, 2026-08-20](https://swift.org/blog/embedded-swift-improvements-coming-in-swift-6.4/), [existentials](https://docs.swift.org/embedded/documentation/embedded/existentials) |
| `is`, `as?`, `as!` to a concrete type | yes | [existentials](https://docs.swift.org/embedded/documentation/embedded/existentials) |
| Cast to a protocol type, generic call on an `any` value, opening | no | [existentials](https://docs.swift.org/embedded/documentation/embedded/existentials) |
| Untyped `throws`, metatypes, throwing tasks and task groups | yes since 6.4 | [Swift.org, 2026-08-20](https://swift.org/blog/embedded-swift-improvements-coming-in-swift-6.4/) |
| Actors, tasks | partial, experimental, single-threaded basics | [status](https://docs.swift.org/embedded/documentation/embedded/status) |
| `weak`, `unowned`, parameter packs | not yet | [status](https://docs.swift.org/embedded/documentation/embedded/status) |
| `Mirror`, `Codable`, printing arbitrary types | no | [language subset](https://docs.swift.org/embedded/documentation/embedded/languagesubset) |

- Inference: the missing `weak` matters most for class-based scripts. Parent links and delegates need either `unowned(unsafe)`, manual clearing, or integer handles.
- Comparing, hashing and counting strings needs a separately linked Unicode table library. — [Strings](https://docs.swift.org/embedded/documentation/embedded/strings). Patch reports that ordinary interpolation, `==` on strings, `prefix` and `Double("…")` fail at link time without it, and that it adds a few hundred KB. — [Patch](https://patchrelease.com/blog/swift-to-webassembly) (vendor)
- Memory layout and calling rules in Embedded mode are not stable between compiler versions. — [ABI](https://docs.swift.org/embedded/documentation/embedded/abi)
- `async` compiles, but in a passive module nothing drives the job queue, so a call simply never finishes. Patch installs the runtime's enqueue hook and lets the host pump the queue in small budgets. — [Patch, 2026-05-19](https://patchrelease.com/blog/swift-async-await-webassembly) (vendor). In October 2026 multi-threaded concurrency on `wasip1-threads` and Swift Testing for Embedded arrived as previews. — [Wasm update, October 2026](https://forums.swift.org/t/90347)

**Sizes**

| Module | Mode | Size | Source |
|---|---|---|---|
| Pure logic | Embedded | about 11 KB | [Patch, Swift 6.3](https://patchrelease.com/blog/swift-to-webassembly) (vendor) |
| Same logic | full, standard library only | about 5.3 MB | same |
| Same logic plus `import Foundation` | full | about 57 MB unstripped | same |
| JSON both ways plus Unicode | Embedded | about 140 KB | [Swift Forums 82955](https://forums.swift.org/t/82955) |
| Cloudflare worker | Embedded | about 107 KB | [Swift Forums 89175](https://forums.swift.org/t/89175) |
| SwiftUI-like counter / playground | Embedded | about 400 KB / 930 KB Brotli | [SwiftUIWeb](https://github.com/Vitorsilveira31/SwiftUIWeb) (vendor) |
| Tap counter, self-contained, with Foundation and own SwiftUI | full | 16.5 MB (4.8 MB gzip) | [Isomer side modules](https://github.com/AttilaTheFun/isomer/blob/main/docs/side_modules.md) (vendor) |
| Same feature as a side module over one shared 23.9 MB runtime | full | 12.6 KB (5 KB gzip) | same |

**Compile time**

- No published time for one small Embedded file was found. Nearby figures: an iPhone 15 Pro compiled a sample in-process about 3 s after launch, and a parse-only check takes about 10 ms. — [Playground](https://github.com/AttilaTheFun/playground/blob/main/docs/playground.md) (vendor). A project build with package resolution takes longer: Isomer gives about 1 s in one place and 10 to 15 s for a Bazel rebuild in another. — [Isomer](https://github.com/AttilaTheFun/isomer) (vendor)
- Local test: for a 30-line file with a protocol, two classes, an `any` value, a closure and a dictionary, `swiftc` 5.9.2 needed 0.22 s to type-check a comparable file, 0.44 s to reach SIL without optimisation and 0.8 s to reach LLVM IR with `-O -wmo` on this old Intel machine. Inference: with linking, one to three seconds per edit is a fair expectation on current hardware.

### 2.2 Interpreters that can live in an iOS app

| Runtime | Version, date | Licence | Lowest iOS | Notes |
|---|---|---|---|---|
| [WasmKit](https://github.com/swiftwasm/WasmKit) | 0.5.1, 2026-12-03 | MIT (debugger module Apache-2.0) | 18 | Swift API, WASI, fuel, epoch interruption, resource limits, debugger stub |
| WasmKit 0.2.2, pinned by [Patch](https://github.com/patch-release/patch-swift/blob/main/Package.swift) | SDK 1.7 | MIT | 12 according to a comment in that file; Patch itself asks for 15 or 16 | older and slower: 0.4.0 needs about half the time of 0.3.1 — [katei.dev](https://katei.dev/blog/2026/09/18/wasmkit-0-4-0/) |
| [wasm3](https://github.com/wasm3/wasm3) | 0.9.0, 2026-08-24; 0.9.1-beta.1, 2026-09-10 | MIT | none stated (C99) | about 64 KB code; gas metering, suspend and resume, tail calls, exceptions |
| [WAMR](https://github.com/wasm-micro-runtime/wasm-micro-runtime) | 2.4.6, 2026-11-17 | Apache-2.0 | iOS not in its platform list | about 59 KB fast interpreter; [wasm-benchmark](https://github.com/rebeckerspecialties/wasm-benchmark) builds it for iOS |
| [Wasmtime](https://github.com/bytecodealliance/wasmtime) with Pulley | 52.0.1, 2026-12-22 | Apache-2.0 | `aarch64-apple-ios` is tier 3, Pulley tier 2 — [tiers](https://docs.wasmtime.dev/stability-tiers.html) | best component-model support; megabytes of code |
| [wasmi](https://github.com/wasmi-labs/wasmi) | 2.0.6, 2026-12-11 | Apache-2.0 | not stated | Rust, C API |
| [libriscv](https://github.com/libriscv/libriscv) | 1.23, 2026-12-25 | BSD-3-Clause | not stated | RISC-V, see 2.4 |

**Speed against optimised code.** Geometric mean of run time relative to Wasmtime's JIT over 21 programs, calculated by me from the raw data of [wasmi-benchmarks](https://github.com/wasmi-labs/wasmi-benchmarks) (August 2026):

| Machine | silverfir-nano | wasmi 2 | Stitch | wasm3 | WAMR | Pulley |
|---|---|---|---|---|---|---|
| Apple M4 Pro | 4.0x | 5.6x | 6.8x | 7.7x | 12.9x | 16.1x |
| AMD 4750U | 6.1x | 7.3x | 9.9x | 10.5x | 11.7x | 23.6x |

- WasmKit is not in that set. In CoreMark, WasmKit 0.4.0 and wasmi 2 are level on an M4 Max (5,360 and 5,357), against 4,137 for wasm3. — [WasmKit 0.4.0, 2026-09-18](https://katei.dev/blog/2026/09/18/wasmkit-0-4-0/) (vendor). Inference: WasmKit also sits at about 5 to 8 times the time of JIT-compiled code.
- **On real iPhones**: a project that prepares an App Store leaderboard measured seven interpreters on an iPhone XS Max (A12, iOS 18.7.10, efficiency cores). Relative to the fastest in each of 17 cases: wasm3 1.04, WAMR 1.38, wasmz 1.63, Pulley 1.68, tinywasm 2.98, zwasm 8.98, WasmEdge 9.28. WasmKit was not included. Pulley needed about 2.7 s to translate a 1 MB module at load on that phone. — [wasm-benchmark, 2026-09-22](https://github.com/rebeckerspecialties/wasm-benchmark/blob/main/docs/runtime-comparison-2026-09-22.md)
- For scale, the base study has script VMs on recursive Fibonacci at 43 to 76 ms against 3.92 ms for C++, that is 11 to 19 times slower (`lua_and_vm_design.md`, dasProfile table). Inference: for plain computation an optimised Wasm module should match or beat a Lua-class VM, because `swiftc` has already inlined and specialised the code. No side-by-side test of Swift-in-Wasm against Lua on the same phone was found.
- Inference: the comparison turns around where a script VM leaves the work to native code. In a Wasm module the whole standard library is interpreted too: reference counting, `Dictionary` hashing, string comparison, allocation. Isomer shows the size of this effect: compiling about 5,000 hot runtime functions into the app cut one interaction test from 3.15 s to 0.44 s on a Mac. — [side modules](https://github.com/AttilaTheFun/isomer/blob/main/docs/side_modules.md) (vendor)
- Load time is small for small modules: 0.08 ms for 7 KB and about 1 to 2 ms for 150 KB on an M4 Pro (wasmi 2, wasm3, WAMR; same raw data). WasmKit needed 230 to 300 ms to parse a 29 MB full-Swift runtime. — [Isomer modes](https://github.com/AttilaTheFun/isomer/blob/main/docs/modes.md) (vendor)

**Cost of crossing the boundary**

| Crossing | Cost | Source |
|---|---|---|
| Host calls a tiny guest function, WasmKit | 405 ns; 193 ns after an internal change; 85 ns with a proposed API | [issue 556, 2026-12-06, open](https://github.com/swiftwasm/WasmKit/issues/556) |
| Guest calls the host, WasmKit | 0.11 µs; 0.30 µs in another document | [side modules](https://github.com/AttilaTheFun/isomer/blob/main/docs/side_modules.md), [modes](https://github.com/AttilaTheFun/isomer/blob/main/docs/modes.md) (vendor) |
| Host calls guest, libriscv / Luau | 2 ns / 87 ns | [author's gist, June 2025](https://gist.github.com/fwsGonzo/5ac8f4d8ca84e97b0c527aec76a86fe9) (vendor) |

**Async host functions.** WasmKit's `ResumableCall` can stop and continue a guest, but only for two reasons: fuel used up or a time limit reached. Waiting for a host result is not one of them, and a plain call made from inside a host function cannot be suspended. — [ResumableCall.swift](https://github.com/swiftwasm/WasmKit/blob/main/Sources/WasmKit/Execution/ResumableCall.swift). The working pattern is a call number: the guest starts an operation, returns, and the host later calls a fixed resume entry. — [Isomer swift_ffi](https://github.com/AttilaTheFun/isomer), [Patch](https://patchrelease.com/blog/swift-async-await-webassembly) (vendor)

**Memory on iOS**

- With software bounds checks, each growth of guest memory copied the whole block, and freed blocks stayed in the app's footprint: 1.9 to 3.2 GB for a 256 MB guest. — [issue 536](https://github.com/swiftwasm/WasmKit/issues/536). The fix was merged on 2026-12-05, two days after 0.5.1, so 0.5.1 does not contain it. — [PR 535](https://github.com/swiftwasm/WasmKit/pull/535)
- The alternative mode reserves 4 GiB of address space per memory and installs process-wide signal handlers. — [MprotectMemoryBoundsChecking.md](https://github.com/swiftwasm/WasmKit/blob/main/Documentation/MprotectMemoryBoundsChecking.md). An iPhone Air granted one such reservation per process. — [side modules](https://github.com/AttilaTheFun/isomer/blob/main/docs/side_modules.md) (vendor)

### 2.3 Calling host APIs, and a module with Foundation's names

**What crosses.** A core module's imports and exports carry only 32- and 64-bit integers and floats. A string goes as pointer and length into the guest's memory; the host copies it out, and for results it allocates inside the guest through an exported function. — [WasmKit StringPassing](https://github.com/swiftwasm/WasmKit/blob/main/Examples/Sources/StringPassing/StringPassing.swift), [Patch host bridge](https://patchrelease.com/blog/webassembly-host-functions-swift) (vendor). Patch ships 110 such functions in about 45 bridges and packs structured values as JSON or MessagePack. — same page

Inference: host objects (a view, a `URLSession`) can only be integer handles into a host table. The guest side wraps the handle in a `final class` whose `deinit` calls a release function, so ownership works without `weak`. The reverse, a guest class instance held by the host, needs an exported retain and release pair. Protocol conformance across the boundary (a script type used as a delegate) needs a prepared adapter class in the app, exactly as in the base study.

**Generators**

| Tool | What it does | Fit |
|---|---|---|
| [WIT tools in WasmKit](https://github.com/swiftwasm/WasmKit) | generate Swift code for guest and host from an interface file, and extract an interface from Swift declarations; the component model is behind an opt-in trait and "in progress" | promising, not finished |
| [Isomer `swift_ffi`](https://github.com/AttilaTheFun/isomer) | macros `@ExportedInterface`, `@ExportedFunction`; generated host bindings to native Swift, with `async` | closest match, one author |
| BridgeJS | glue to JavaScript only | not usable here; only a model (see base study) |

**The shim module: same source, two builds**

- Yes, this is done, in three ways:

| Project | Method | Coverage and limits |
|---|---|---|
| [SwiftUIWeb](https://github.com/Vitorsilveira31/SwiftUIWeb) (MPL-2.0, 2026-11) | Embedded Swift; compiler flag `-module-alias SwiftUI=SwiftUIWeb`, plus a module with Apple's names for `Date`, `Data`, `URL`, `UUID`, `URLSession`, `UserDefaults`, JSON | same sources build natively on iOS; needs a source rewriting step; [limits](https://github.com/Vitorsilveira31/SwiftUIWeb/blob/main/Documentation/LIMITATIONS.md): one thread, no `[String: Any]`, limited casts |
| [Isomer](https://github.com/AttilaTheFun/isomer/blob/main/docs/parity/Foundation.md) (Apache-2.0, 2026-10) | full Swift; its own module replaces Foundation in the SDK, built on Apple's open `FoundationEssentials` | 5,228 of 12,079 declarations (43%) of the iOS 27.2 Foundation; network calls go to the real `URLSession` |
| [Patch](https://docs.patchrelease.com/how-it-works/) (MIT and Apache-2.0, 2026-05) | Embedded Swift by default; a build step rewrites `Date`, `Decimal`, JSON and ISO-8601 calls into host calls answered by the app's real Foundation | what no bridge covers falls back to a bigger module or stays native; [bridge tests](https://github.com/patch-release/patch-swift/blob/main/Tests/PatchSDKTests/FoundationValueBridgeTests.swift) |

- Local test: one file with `import Foundation`, two protocols, `any Priced & Named`, a class with an overriding subclass and `Date` was compiled twice with `swiftc` 5.9.2, once normally and once with `-module-alias Foundation=HostFoundation` against a 10-line shim. Both programs printed the same line, and only the native one linked Foundation. Using `UUID`, which the shim lacked, gave an ordinary compile error with file and line. Inference: the shim build therefore acts as an exact "allowed API" checker.
- Apple's open Foundation is moving into Embedded Swift: [pull request 2368](https://github.com/swiftlang/swift-foundation/pull/2368) (merged 2026-11-02) builds more of `FoundationEssentials` and the internationalisation part, and [2456](https://github.com/swiftlang/swift-foundation/pull/2456) brought it to `release/6.5.x` on 2026-11-20. Inference: from Swift 6.5 the computing part (dates, `Data`, `URL`, `UUID`) can be compiled into the module, and only device services need host calls. Results may then differ from the system Foundation in locale data and formatting.

Inference, a workable design: a generator reads the same API list that the base study uses for native thunks and emits two things, the guest shim with Foundation's names and the host functions. Natively the shim is simply not used.

### 2.4 Embedded Swift to RISC-V, run by libriscv

- Embedded Swift's standard library is built for `riscv32-none-none-eabi` and `riscv64-none-none-eabi`. — [stdlib CMakeLists](https://github.com/swiftlang/swift/blob/main/stdlib/public/CMakeLists.txt)
- libriscv is a C++ library with a C interface, about 20,000 lines, with instruction and memory limits, pause and resume, and a debugger server. — [README](https://github.com/libriscv/libriscv)
- Speed: its author's CoreMark chart of November 2026 on a Ryzen 7950X shows 5,272 for the 32-bit interpreter, 4,605 for the 64-bit one, 3,357 for wasmi and 2,590 for wasm3, with native code at 41,382 (figures read from the chart image in the [README](https://github.com/libriscv/libriscv); vendor). That is about 8 times slower than native.
- Against Luau (author, June 2025): `fib(40)` 220 against 489 ns (so clearly not the doubly recursive form), a sieve of 10 million 138 against 574 ms, a host call with a string 6 against 114 ns. — [gist](https://gist.github.com/fwsGonzo/5ac8f4d8ca84e97b0c527aec76a86fe9) (vendor)
- A script that is final can be turned into C99 source and compiled into the app; the README names consoles and mobiles for this, and the interpreter takes over when the script changes. The built-in libtcc JIT must be off on iOS. — [README](https://github.com/libriscv/libriscv)
- Inference: technically this is the best boundary (2 to 6 ns calls) and the best path from hot reload to near-native release builds. But nobody was found who runs Swift on it, the Embedded RISC-V library assumes bare metal so allocation and output must be supplied, and code outside the browser world gets little help from the Swift project. Choose it only if call frequency dominates.

### 2.5 SIL or LLVM IR as input for an own bytecode compiler

- SIL has a textual and a binary form; the binary one is explicitly not stable between compiler versions. Reading the textual form still needs Swift's declarations parsed and typed. — [SIL.md](https://github.com/swiftlang/swift/blob/main/docs/SIL/SIL.md). The instruction reference has 238 entries. — [Instructions.md](https://github.com/swiftlang/swift/blob/main/docs/SIL/Instructions.md)
- In Embedded mode every generic function is specialised, by rule and not as an optimisation, so an interpreter would see only concrete types. — [non-final generic methods](https://docs.swift.org/embedded/documentation/embedded/nonfinalgenericmethods)
- Local test (5.9.2, not Embedded, 30-line file): 1,815 lines of SIL with about 53 different instructions and 30 built-in operations without optimisation; 6,341 lines with about 68 instructions and 40 built-ins with `-O`, because library code is copied in. The same file gives 2,251 lines of LLVM IR with 28 instruction kinds and 21 runtime functions.
- No tool that executes SIL was found, again. LLVM IR is not a stable format either, and at that level the output is as low as Wasm.
- Inference: a SIL route means following an internal format with every compiler release to get, in the best case, richer instructions than Wasm (retain, release, class and witness calls stay visible). Wasm is a frozen standard with about ten maintained interpreters. Converting Wasm into the own register bytecode at load time, as WasmKit, wasm3 and wasmi do, gives the same gain without touching compiler internals. The SIL route is not worth it.

### 2.6 Debugging, error locations, edit-run cycle

- Compile errors are the normal `swiftc` messages with file, line and fix-its, and Xcode or VS Code understand the script as Swift. No own diagnostics are needed.
- WasmKit has a debugger stub (`wasmkit run --debugger-port 4444`, trait `WasmDebuggingSupport`) used with LLDB; stepping, trap frames and reading local variables arrived in the 0.4.2 to 0.5 line. — [WasmKit](https://github.com/swiftwasm/WasmKit), [October 2026](https://forums.swift.org/t/90347), [November 2026](https://forums.swift.org/t/91230). A module kept debuggable gives up one optimisation. — [PR 479](https://github.com/swiftwasm/WasmKit/pull/479)
- A failed `fatalError`, array bound or force-unwrap becomes a Wasm trap that the host can catch. Inference: after a trap the instance must be thrown away; its memory is not in a known state. In Isomer's mixed native mode a trap ends the whole app. — [side modules](https://github.com/AttilaTheFun/isomer/blob/main/docs/side_modules.md) (vendor)
- Hot reload means compile on the Mac, send the file, make a new instance. Isomer does this for running apps. — [Isomer](https://github.com/AttilaTheFun/isomer) (vendor). State in the old instance is lost unless the script exports it.

**What is lost without a compiler on the device:** scripts typed or edited by the user, generated scripts (for example by an AI model on the phone), and quick fixes without a Mac or a build server.

**That loss is avoidable at a price.** The open-source [Playground](https://github.com/AttilaTheFun/playground) links the Swift compiler and linker (6.4.2, patched) into an iOS app, compiles to WebAssembly in-process and runs the result in WasmKit. The binary is about 145 MB and the bundled SDK 193 MB; the author reports a run on a physical iPhone 15 Pro on 2026-09-02. No TestFlight or App Store release is mentioned. — [docs](https://github.com/AttilaTheFun/playground/blob/main/docs/playground.md) (vendor)

### 2.7 App Store: what is new beyond the base study

- The guidelines page still shows 16 October 2026 as its last change. WebAssembly is not mentioned in 2.5.2 or 4.7; 4.7 speaks of HTML5 and JavaScript mini apps and plug-ins, and 4.7.2 still forbids exposing native APIs to such software without permission. — [guidelines, opened 2026-12-27](https://developer.apple.com/app-store/review/guidelines/)
- **Patch** sells updates for native Swift apps as downloaded Wasm and rests on agreement clause 3.3.1(B) on interpreted code. It states openly that no WebAssembly update tool, its own included, has an enforcement history with Apple yet, and that no approval exists for any vendor. — [Patch, 2026-05-15, updated 2026-08-22](https://patchrelease.com/blog/what-apple-allows-ota-updates), [compliance page](https://docs.patchrelease.com/apple-compliance/) (vendor)
- Isomer's documentation treats an app whose interface logic is entirely downloaded Wasm as an open review question and notes that the module can ship inside the bundle. — [modes](https://github.com/AttilaTheFun/isomer/blob/main/docs/modes.md) (vendor)
- An independent guide recommends bundling every module at submission and says interpretation guarantees nothing in review. — [Wasm on Apple platforms](https://depasqualeorg.github.io/rust-for-swift-developers/rust-and-webassembly/wasm-on-apple-platforms) (secondary)
- The wasm-benchmark project is being packaged for the App Store with seven bundled interpreters; its pull request of 2026-09-26 was still open. — [PR 7](https://github.com/rebeckerspecialties/wasm-benchmark/pull/7)
- Inference: modules inside the bundle are ordinary app content and the low-risk case. Downloaded modules stand where Hermes bytecode or a private bytecode format stands: allowed by the agreement under conditions, not protected by 2.5.2. Wasm brings no advantage over an own format in review, except that it is a known, inspectable standard. A user-visible, editable source text is impossible with modules alone, so the learning-app exception does not fit.

## 3. Comparison with the own compiler and VM (inference)

| Question | Own small compiler and VM | `swiftc` to Embedded Wasm |
|---|---|---|
| Protocols, composition, classes, generics | months of work, step by step | complete on day one |
| Same behaviour as native Swift | must be tested rule by rule | by construction, apart from the shim |
| Compile on device | yes, small | only with about 340 MB extra |
| Native Foundation | direct through thunks | through shim plus host functions, with copying |
| Passing app objects | direct references | handles |
| Computation speed | Lua class | equal or better |
| Dictionary, string and array work | native library code | interpreted library code |
| Extra size in the app | small | 64 KB (wasm3) to a few MB (WasmKit), plus module |
| Dependence on Apple and swift.org versions | only the test compiler | exact compiler and SDK pair; experimental flags |
| Lowest iOS | free choice | 18 with current WasmKit, free with wasm3 |

Inference, recommended use: (1) keep the script language a strict subset so that every script also builds with the Embedded SDK; (2) run the conformance tests three ways, native, Embedded Wasm and own VM, because this catches differences cheaply; (3) offer the Wasm tier later for heavy or feature-rich modules prepared by the developer; (4) design the host API list once, with handles and plain values only, so that both back ends can use it.

## 4. Conflicts between sources

- `Any` in Embedded Swift: SwiftUIWeb says `[String: Any]` does not work, and Patch still lists `any P` as a reason to leave Embedded mode; the Swift 6.4 announcement and the status page say all `any` types work. Patch's article measured Swift 6.3, which explains its case.
- Size of a full-Foundation module: Patch gives about 57 MB unstripped in its article and about 11.7 MB as shipped in its [documentation](https://docs.patchrelease.com/how-it-works/); Isomer gives 16.5 MB with its own Foundation. The build steps differ.
- wasm3 against WasmKit and wasmi: wasm3 is slowest of the three on the M4 Max and M4 Pro, but fastest of seven in the iPhone XS test, which has neither WasmKit nor wasmi.
- Pulley: its documentation speaks of roughly 10 times slower than compiled code (base study); the raw wasmi data gives 16 and 24 times. The iPhone project found its default loop 1.3 to 1.9 times slower than the tail-call variant, which needs an unstable Rust compiler.
- wasm3's README speaks of minimal maintenance, while two releases came out in August and September 2026.
- Guest-to-host call: 0.11 µs and 0.30 µs in two documents of the same project, on different devices.
- Reload time in Isomer: about 1 s and 10 to 15 s, for different build paths.

## 5. Not verified

- No Embedded Wasm module was built or timed here; compile time per edit and size with protocols and classes in 6.4 need one afternoon with the real tool chain.
- Whether the swift.org 6.4.4 tool chain really starts on macOS 13 on Intel (only the build script's setting was read).
- Speed of the same Swift script in WasmKit, in Lua and natively on one iPhone.
- Any App Store app that is confirmed to run Wasm through an embedded interpreter, and any review decision about one. Two possibly relevant Apple forum threads (705778, 805941) were behind a bot check and were not read.
- Behaviour of WasmKit's memory growth on a real iPhone after PR 535; it was checked on macOS only.
- How complete the shim approach is with an Embedded build of a script of real size; SwiftUIWeb and Isomer are young one-person projects, partly written with AI help, and all their numbers are their own.
- Whether libriscv accepts an Embedded Swift program without changes.
