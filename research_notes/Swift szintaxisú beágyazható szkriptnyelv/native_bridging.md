# Native bridging: calling Foundation, the app's own Swift code and C from an embedded interpreter

**How to read these notes.** Status: 2026-12-27.

- **Read on the linked page:** facts with a link. Long pages were read only in the relevant parts.
- **Inferred:** everything under "Inferences" and in the recommendation table. These are my conclusions, not sourced facts.
- **Not checked or not found:** everything under "Gaps".
- **Measured, no link:** facts marked **[own]**. I measured them on 2026-12-27 on an Intel i5-7600 Mac (macOS 13.7.8, Xcode 15.2, Swift 5.9.2, macOS 14.2 and iOS 17.2 SDKs), using only Apple's installed toolchain and my own test code. Other jobs ran on the machine, so times are approximate.
- A *thunk* is a small compiled wrapper function that the VM can call. It reads the arguments from VM slots, calls the real function and stores the result.
- *Live callables* are functions, methods, initializers, properties and global variables that are available and not deprecated. Subscripts and operators are not counted.

## Which combination of techniques fits best?

### Takeaway

Generate thunks at build time from the SDK's own interface description: it is the only route found that reaches most of Foundation through public API alone. Add a macro or build plugin for the app's own types, a parameter-pack `register` for single functions, and let the Clang importer handle C.

### Cited Findings

- Both interpreters for Swift-syntax scripts that I found calling Apple frameworks use generated, precompiled bridge code: Bitrig (commercial, app on the App Store) — [Bitrig, 2025-09-04](https://bitrig.com/blog/swift-interpreter) — and SwiftScript (open source, MIT) — [Cocoanetics, 2026-05-02](https://www.cocoanetics.com/2026/05/an-interpreter-for-swift/).
- The most developed .NET-to-Swift binding project is built around .NET's support for Swift's calling convention, yet routes the great majority of its calls through C-convention thunks and compiled wrappers — [Known limitations](https://github.com/justinwojo/swift-dotnet-bindings/wiki/Known-Limitations).
- **[own]** A generator of roughly 170 lines (including the classifier and the compile-and-drop loop) produced type-correct thunks for 7,918 of Foundation's 9,720 live callables, 81%. Details are in the section on generated thunks.

### Inferences

The table summarises the sections below, where each point has its source.

| Technique | Reaches | Does not reach | Cost | Risk |
|---|---|---|---|---|
| Generated thunks | Most of Foundation, any framework with a Swift or Clang module, all imported C functions | Open generics, macros; closures and `async` need extra work | A generator (SwiftScript's is about 3,500 lines), build time, about 140 bytes per thunk, upkeep for each SDK | Low: public API only, checked by the compiler. Size grows if modules are not split |
| Macro on the app's own code | Types and functions the developer can annotate | Foundation, third-party types, anything that needs type information | swift-syntax build | Low |
| Build plugin that scans the app's source | Same as the macro, plus an automatic registration list | Same as the macro | A parser and a plugin | Low |
| `register("name", f)` with parameter packs | Any concrete function or closure, any number of parameters | Generic functions, `inout` functions; argument labels and defaults are lost | One line per function, about 30 ns extra per call | Low |
| Objective-C runtime | `NSObject` subclasses and `@objc` members | Swift structs, enums, free functions, generics | C or Objective-C shim | Medium: no compile-time check, and dynamic calls driven by downloaded scripts have triggered App Review warnings |
| `dlsym` plus the Swift calling convention | Exported, non-generic, synchronous functions | Generics, `async`, closures, code emitted only into clients | Own assembly for each CPU type, or compiled wrappers anyway | High |

Recommended combination, in order of importance:

1. **Build-time generator** for a curated part of Foundation. Take the inventory and exact type identities from the symbol graph. Take attributes and defaults from `.swiftinterface` where the symbol graph lacks them. Compile everything and drop members that fail.
2. **Two outputs from that generator.** One is the thunks linked into the app. The other is a compact signature table for the script's own type checker, holding labels, defaults, overloads, optionality, `throws`, `async`, `mutating` and availability. Without the second, a script that passes the script compiler may fail as real Swift.
3. **Resolve calls when the script is compiled.** The language is statically typed, so an overload can become a table index. No name lookup and no dynamic cast is needed at run time.
4. **Pass arguments in typed VM slots**, in their native memory layout, not as an array of tagged values.
5. **App's own types:** a `@ScriptExport`-style macro, or a build plugin on Swift 5.9 if the swift-syntax build time hurts.
6. **Escape hatch:** `register("name", f)` as a parameter-pack *function*. Avoid parameter packs in generic *types*, which raise the minimum OS to macOS 14 / iOS 17.
7. **Split bridges into opt-in modules** and build them with `-internalize-at-link`, so an app only pays for what it uses.

### Gaps

- No project has published a like-for-like comparison of these techniques in one VM. The ranking is my synthesis.

## What does Swift offer at run time for calling a function by name?

### Takeaway

Nothing general. Swift's run-time metadata holds no method names and no way to invoke by name, and every proposal that came near it was returned, never became a proposal, or is still a pitch. The Objective-C runtime can call by name but only reaches Objective-C-visible members.

### Cited Findings

**Swift reflection**

- `Mirror` exposes stored properties, tuple elements and enum payloads. It has no access to methods — [How Mirror Works](https://www.swift.org/blog/how-mirror-works/).
- In type metadata, a class method table is a list of function pointers in declaration order, without names — [TypeMetadata.rst](https://github.com/swiftlang/swift/blob/main/docs/ABI/TypeMetadata.rst).
- A January 2026 forum answer confirms that a method name does not exist at ABI or runtime level, for dispatch or for reflection. In the same thread Joe Groff (Swift team) says creating classes or conformances at run time has no fundamental obstacle and names the registration entry points — [Swift Forums 81646](https://forums.swift.org/t/81646).
- A closure of unknown type found through reflection cannot be cast or called generically. The advice given is to make the type conform to a protocol with a type-erased interface — [Swift Forums 30869, 2019](https://forums.swift.org/t/30869).

**Proposals and pitches**

| Item | Status | Relevance |
|---|---|---|
| Reflection module pitch — [Swift Forums 61438](https://forums.swift.org/t/pitch-reflection/61438) | Pitched 2022-11-14, last post 2024-06-10 | Fields, cases and key paths only; functions and computed properties were listed as future directions |
| SE-0385 Custom Reflection Metadata — [proposal](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0385-custom-reflection-metadata.md) | Returned for revision | Would have let a library find annotated declarations |
| SE-0479 Method and Initializer Key Paths — [proposal](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0479-method-and-initializer-keypaths.md) | Returned for revision, behind an experimental flag | Would make a method a value, but still written in source |
| SE-0492 `@section` / `@used` — [proposal](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0492-section-control.md) | Implemented in Swift 6.3 | Function references can be placed in a binary section; reading sections at run time is not included |
| Custom metadata attributes and section access — [Swift Forums 90136](https://forums.swift.org/t/90136) | Pitch of 2026-10-18; section access is a draft pull request | Would let an engine find all exported thunks without a registration list |
| `@_dynamicReplacement(for:)` — [Underscored attributes](https://github.com/swiftlang/swift/blob/main/docs/ReferenceGuides/UnderscoredAttributes.md) | Underscored; the page strongly discourages use outside the Swift project | Swaps the body of a `dynamic` function at program start. It is not a lookup by name |

**The one official call-by-name path**

- Distributed actors can invoke a target from its identifier: `executeDistributedTarget` decodes the arguments one by one and calls the function (Swift 5.7). It works only for functions declared `distributed`, and the call is asynchronous — [SE-0344](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0344-distributed-actor-runtime.md). The runtime looks the function up in a table of "accessible functions" — [AccessibleFunction.cpp](https://github.com/swiftlang/swift/blob/main/stdlib/public/runtime/AccessibleFunction.cpp).
- **[own]** The iOS 17.2 SDK marks this API as available from macOS 13 and iOS 16.

**Objective-C runtime**

- `NSInvocation` has only an Objective-C page in Apple's documentation — [NSInvocation](https://developer.apple.com/documentation/foundation/nsinvocation).
- **[own]** The macOS 14.2 header marks `NSInvocation` as unavailable in Swift, and declares `objc_msgSend` without parameters, so it must be cast to the exact function type before each call. Both therefore need a small C or Objective-C shim.

### Inferences

- An engine cannot take a string such as `"URL.appendingPathComponent"` and call it. Something compiled must exist for every function a script can reach.
- The Objective-C route misses exactly what makes Foundation pleasant in Swift: `URL`, `Date`, `Data`, `Calendar` and the format styles are Swift structs.
- SE-0492 plus the October 2026 pitch could later remove the registration step for exported app types. They would not remove the thunks.

### Gaps

- I did not find a numbered proposal that followed the 2022 Reflection pitch. That is absence of evidence from searching, not a statement by the Swift team.

## Generated thunks: which inputs exist, who does this, and how much of an API can be covered?

### Takeaway

The symbol graph is the best inventory because it also contains the imported Objective-C API. In my test 81% of Foundation's live callables got a type-correct thunk with no hand-written code. The missing part is small in number but includes valuable pieces: `Codable` entry points, closures and `async` networking.

### Cited Findings

**Inputs**

| Input | Contains | Limits |
|---|---|---|
| Symbol graph (`swift-symbolgraph-extract`, JSON) | Symbol kind, unique identifier, declaration fragments with the identifier of each type, function signature, generic parameters and constraints, availability, relationships — [openapi.yaml](https://github.com/swiftlang/swift-docc-symbolkit/blob/main/openapi.yaml) | Leaves out some attributes, for example `@inlinable` — [SymbolGraph.cpp](https://github.com/swiftlang/swift/blob/main/lib/SymbolGraphGen/SymbolGraph.cpp) |
| `.swiftinterface` | Full Swift declarations with attributes and default values | Swift part only; imported Objective-C API is not in the file |
| `swift-synthesize-interface` | Swift view of a Clang module — [source](https://github.com/swiftlang/swift/blob/main/lib/DriverTool/swift_synthesize_interface_main.cpp) | In the Swift main branch; **[own]** not in Xcode 15.2 |
| SwiftSyntax | Parser for the text of the above; Bitrig uses it for scripts and for interfaces — [Bitrig, 2025-10-09](https://bitrig.com/blog/interpreter-expressions) | Syntax only, no type resolution |

- In Swift 5.9 the symbol graph writes `functionSignature` only for functions and methods — [Symbol.cpp, release/5.9](https://github.com/swiftlang/swift/blob/release/5.9/lib/SymbolGraphGen/Symbol.cpp). Swift 6.0 adds initializers and subscripts — [Symbol.cpp, release/6.0](https://github.com/swiftlang/swift/blob/release/6.0/lib/SymbolGraphGen/Symbol.cpp). **[own]** On 5.9.2 none of Foundation's 1,280 initializers has the field, so the generator must parse the declaration fragments instead.
- **[own]** Foundation does ship a `.swiftinterface` in the SDK. The macOS 14.2 x86_64 file has 17,471 lines and was built with library evolution on. The iOS 17.2 SDK has arm64 and arm64e versions. There, 99 of 214 frameworks ship a Swift module; the others are C or Objective-C only.
- **[own]** Extensions of standard-library types are written to separate files such as `Foundation@Swift.symbols.json`. This is easy to miss, and it is where nearly all of Foundation's `String` API lives.

**Foundation measured [own], macOS 14.2 SDK**

- Extraction took about 6 seconds and gave 8 JSON files, 44 MB in total. They hold 12,669 symbols of Foundation's own, of which 9,720 are live callables: 5,057 imported from Objective-C or C and 4,663 native Swift. A few dozen Objective-C methods count twice, because Swift shows them in a completion-handler form and in an `async` form.
- My generator skipped open generics, closures, pointers, `async`, variadics and key paths, and replaced `StringProtocol` by `String`. It emitted 8,093 thunks. The compiler rejected 175, mostly because a generic parameter could not be inferred. **7,918 remained: 81% overall, 87% of the imported API and 76% of the native Swift API.**
- On the iOS 17.2 SDK an earlier version that skipped most initializers gave 5,893 compiling thunks out of 6,053 emitted.
- 2,709 of the 7,918 (34%) are static properties or global variables, mostly constants.
- About a quarter of the thunks use API that needs macOS 11 or later (880 need macOS 12, 861 need 13, 117 need 14), so generated code must carry availability checks.
- "Compiles" means type-correct. I ran only three thunks (`Date`, `Data`, `URL`); all three returned the right value.

What stopped the rest, counting members with exactly one blocking feature: member of a generic type 261, unsafe pointer 192, own generic parameter 154, closure 122, constrained extension 80, `async` 56, `Self` 41, key path 20, variadic 18. Another 153 were blocked only by `inout`. Passing the address of a VM slot made 152 of them compile, but 144 of those are just `hash(into:)`, so the practical gain is small.

| Type (nested types included) | Live | Thunk compiles | Main blockers |
|---|---|---|---|
| `Date` | 388 | 385 | own generics |
| `Calendar` / `DateComponents` / `TimeZone` | 79 / 30 / 24 | 78 / 30 / 24 | closure |
| `URL` / `URLComponents` / `URLRequest` | 155 / 38 / 26 | 139 / 38 / 26 | own generics |
| `Data` | 51 | 35 | pointers, own generics |
| `String` / `StringProtocol` extensions | 102 / 60 | 87 / 51 | generics, pointers, variadics |
| `FileManager` / `Bundle` / `UserDefaults` | 91 / 57 / 40 | 78 / 57 / 40 | pointers, closures |
| `JSONEncoder` / `JSONDecoder` | 15 / 11 | 12 / 8 | own generics: the `encode` and `decode` calls themselves |
| `JSONSerialization` / `NSRegularExpression` | 17 / 34 | 17 / 33 | closure |
| `DateFormatter` / `NumberFormatter` | 43 / 75 | 42 / 74 | pointer |
| `URLSession` | 64 | 33 | `async` 18, closure 12 |
| `Measurement` | 66 | 27 | generic type |
| `AttributedString` | 173 | 97 | generics, key paths |

**Existing projects**

- **Bitrig.** Generates bridges from each framework's `.swiftinterface`, because writing them by hand was impractical. Native values are held as `Any`. Script types conform to framework protocols through precompiled stub types — [part 1](https://bitrig.com/blog/swift-interpreter). Every SDK method name gets an integer, and a large switch selects the name and then tests types — [part 3](https://bitrig.com/blog/interpreter-expressions). No coverage figure is published; in August 2025 the author described adding frameworks piece by piece — [Hacker News](https://news.ycombinator.com/item?id=45041185).
- **SwiftScript**, the closest open analogue (tree-walking, no static type check). About 30,000 lines, of which about 13,500 are generated Foundation bridges — [article](https://www.cocoanetics.com/2026/05/an-interpreter-for-swift/). The generator is about 3,500 lines; it reads the symbol graph and rejects `inout`, closures, existentials and most generics; it adds one entry for each default argument a script may omit — [generator source](https://github.com/Cocoanetics/SwiftScript/blob/main/Sources/BridgeGeneratorTool/main.swift). A blocklist records members that cannot be generated, such as ambiguous names — [blocklist](https://github.com/Cocoanetics/SwiftScript/blob/main/Resources/foundation-blocklist.txt).
- **SwiftScript's own audit (2026-08-09)** is the best public evidence that a raw count misleads. Of 2,593 Foundation entries 54% were constants, 80 of 203 types had five entries or fewer, and only 11 of 112 `Data` members were bridged. The causes were generator limits: collections rejected, optional parameters skipped, labels missing from the key, and no write-back for mutating methods and setters. The issue was closed the same day — [issue 7](https://github.com/Cocoanetics/SwiftScript/issues/7).
- **swift-java (jextract).** Needs Swift 6.2 or later and is still before 1.0 — [repository](https://github.com/swiftlang/swift-java). Its JNI mode covers throwing functions, enums with payloads, `async`, dictionaries and protocol parameters. Members with their own type parameters are not exported, and generic types need an explicit list of specializations — [feature list](https://github.com/swiftlang/swift-java/blob/main/Sources/SwiftJavaDocumentation/Documentation.docc/FeaturesJextract.md).
- **.NET.** Microsoft's experiment read the ABI description produced from `.swiftinterface` and ignored unsupported elements — [runtimelab](https://github.com/dotnet/runtimelab/tree/feature/swift-bindings). A community fork continued it and states about 230,000 lines of production code — [SwiftBindings.Sdk](https://www.nuget.org/packages/SwiftBindings.Sdk). It withdraws members that do not compile and emits the module again — [architecture](https://github.com/justinwojo/swift-dotnet-bindings/wiki/Architecture).
- **SwiftGodot.** Generated bindings for the Godot API plus macros for user code — [repository](https://github.com/migueldeicaza/SwiftGodot).
- **BridgeJS (JavaScriptKit), experimental.** `@JS` marks declarations and a build plugin parses the source and writes the glue. Dictionaries, sets, `Foundation.URL` and generic exports are not supported — [README](https://github.com/swiftwasm/JavaScriptKit/blob/main/Plugins/BridgeJS/README.md).

**What makes an API hard to bridge**

| Feature | Why | What works |
|---|---|---|
| Own generic parameters | The thunk must name a concrete type | One thunk per allowed type, as with swift-java's specialization list. For `Codable`, SwiftScript wraps script values in an adapter so the real `JSONEncoder` can run — [article](https://www.cocoanetics.com/2026/05/an-interpreter-for-swift/) |
| `some` / `any` | Hidden or erased type | Parameters: specialize. Results: store as an existential; swift-java's JNI mode boxes them — [feature list](https://github.com/swiftlang/swift-java/blob/main/Sources/SwiftJavaDocumentation/Documentation.docc/FeaturesJextract.md) |
| `inout`, `mutating`, setters | The changed value must get back into the variable | Pass the address of the VM slot **[own]** |
| `throws` | Not a blocker | Catch in the thunk and raise a script error |
| `async` | The VM frame must be suspended as well | A thunk starts a task and resumes the VM later |
| Closures | Every function type needs an adapter that calls back into the VM | Generate one adapter per function type; Foundation needs roughly 60 for its 122 closure-only members **[own, rough count]** |
| Noncopyable types | `Any` means `any Copyable`, so they cannot be boxed in it — [SE-0427](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0427-noncopyable-generics.md) | Typed slots only. The macOS 14.2 Foundation interface contains none **[own]** |
| Macros | They expand while compiling | Not reachable. Foundation's interface has one, `#Predicate` **[own]** |
| Script type conforming to a native protocol | A conformance must be compiled | Precompiled stub types, as in Bitrig — [part 1](https://bitrig.com/blog/swift-interpreter) |

### Inferences

- 81% is a ceiling for *type-correct* thunks, not a promise of usefulness. SwiftScript's audit shows that everyday scripting depends on collections, optional parameters, defaults and write-back, so those should be design goals from the first version.
- In-place slots avoid the write-back problem that SwiftScript reported for mutating methods and setters.
- Default arguments can be handled in the signature table. When a script omits one, the script compiler inserts simple defaults such as `nil`, `[]` or `false`. This avoids one thunk for each combination.
- `encode` and `decode` with `Codable` need a hand-written adapter; no generator removes that work.
- A curated first set (`String`, `Date`, `Calendar`, `URL`, `Data`, `FileManager`, `JSONSerialization`, formatters, `UserDefaults`, `NSRegularExpression`) is almost fully reachable without closures or `async`.

### Gaps

- Not measured: newer SDKs (iOS 18 and later), subscripts, operators and enum cases.
- Bitrig's coverage and SwiftScript's coverage after issue 7 are not published. SwiftScript's minimum OS is stated inconsistently: macOS/iOS 26 in the README, macOS 13 / iOS 16 in the issue.
- SourceKit was not studied as an input. The symbol graph covered the need.
- Whether each tool handles noncopyable types is not documented on the pages I read.

## How can a Swift macro generate the thunks for the app's own types?

### Takeaway

An attached macro can write the thunk next to the developer's own function or type, and the compiler then type-checks it. It sees only source text, cannot touch Foundation's types and cannot build a program-wide list, so a registration line or a build plugin is still needed.

### Cited Findings

- Attached macros are implemented since Swift 5.9. They can add declarations but not change the one they are attached to, and peer macros on top-level declarations cannot introduce arbitrary names — [SE-0389](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0389-attached-macros.md).
- The expansion context offers unique names, diagnostics, source locations and a stripped view of the surrounding declarations. It has no type lookup — [MacroExpansionContext.swift](https://github.com/swiftlang/swift-syntax/blob/main/Sources/SwiftSyntaxMacros/MacroExpansionContext.swift).
- Macros run in a sandbox without file system or network access — [The Swift Programming Language, Macros](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/macros/).
- **Working example.** SwiftGodot's `@Callable` is a peer macro. It emits a static wrapper that fetches each argument by its written type, calls the method and wraps the result, using the default expression when an argument is missing. It rejects `throws` and `async` functions — [MacroCallable.swift](https://github.com/migueldeicaza/SwiftGodot/blob/main/Sources/SwiftGodotMacroLibrary/MacroCallable.swift).
- SwiftGodot solves the missing list with a build plugin that scans the source for annotated classes and generates the registration code — [repository](https://github.com/migueldeicaza/SwiftGodot).

**Build cost**

- Developers reported 5 minutes or more to build swift-syntax. Prebuilt copies arrived as an option with Swift 6.1.1 and Xcode 16.4 — [Swift Forums 80202](https://forums.swift.org/t/preview-swift-syntax-prebuilts-for-macros/80202). In the same thread a SwiftPM maintainer wrote in July and September 2025 that they are on by default in Swift 6.2.
- In June 2026 a maintainer still described the feature as experimental, with a formal proposal planned for 6.5 — [Swift Forums 87601](https://forums.swift.org/t/swift-syntax-prebuilts/87601).
- SwiftGodot ships its macro plugin as a prebuilt binary, so users of the binary package never build swift-syntax — [PrebuiltEntry.swift](https://github.com/migueldeicaza/SwiftGodot/blob/main/Sources/SwiftGodotMacroLibrary/PrebuiltEntry.swift).

### Inferences

- A wrong type in generated code becomes a compile error in the app, not a crash in a script. This is the main safety advantage over run-time techniques.
- Because a macro sees only text, exported properties need written type annotations; `var speed = 5` gives the macro no type.
- Suggested shape: `@ScriptExport` on a type adds a static table of members and a conformance, and the app calls `engine.register(Player.self)` once per type.
- On Swift 5.9.2 swift-syntax must be built from source. A build plugin or a separate generator tool gives the same result without charging every clean app build.

### Gaps

- I did not measure the swift-syntax build time on this Mac.

## Can `register("name", function)` work for any number of parameters?

### Takeaway

Yes, on Swift 5.9 and without raising the minimum OS, as long as parameter packs are used in a generic *function* and not in a generic *type*. The price is about 30 ns per call compared with a generated thunk, which is fine for app functions but not for the hot Foundation API.

### Cited Findings

- Parameter packs are implemented since Swift 5.9, and the proposal expects pack functions to need no runtime support and so to run on older systems — [SE-0393](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0393-parameter-packs.md). Generic types with packs do need new runtime support and cannot be deployed backwards — [SE-0398](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0398-variadic-types.md). Iterating a pack with `for` came in Swift 6.0 — [SE-0408](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0408-pack-iteration.md).
- **[own]** Compiler checks with 5.9.2:

| Construct | Minimum OS accepted |
|---|---|
| Generic function with a parameter pack | Compiles for macOS 11 and iOS 13, the lowest I tried; ran on macOS 13.7.8 |
| Generic type with a parameter pack | macOS 14, iOS 17 |
| Cast to a constrained existential such as `any Box<Int>` | macOS 13, iOS 16 |

- **[own]** The pack version of `register` accepts functions with labels and defaults. It rejects generic functions with an unhelpful message. An `inout` function passes the type checker and then crashes the 5.9.2 compiler.
- Argument labels are not part of a function's type — [SE-0111](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0111-remove-arg-label-type-significance.md).
- A September 2026 paper finds that unspecialized generics work through run-time metadata and that pack iteration adds no further penalty — [arXiv 2609.28822](https://arxiv.org/abs/2609.28822).

**Cost of one call to `add(Int, Int)` [own]**, best of several runs, `-O`, Swift 5.9.2:

| How the call is made | Tagged enum slots | Array of tagged values | Typed slots, native layout |
|---|---|---|---|
| Direct Swift call | 1.2 ns | 1.2 ns | 1.1 ns |
| Generated thunk | 33 ns | 125 ns | **4 ns** |
| Generic `register`, one overload per parameter count | 36 ns | 124 ns | 5 ns |
| Generic `register`, parameter pack | 68 ns | 146 ns | 32 ns |
| `[Any]` in, `Any` out, dynamic casts | – | 161 ns | – |

### Inferences

- The way arguments travel matters more than how the thunk is made. Typed slots are about eight times faster than tagged enum slots and thirty times faster than building an array. They are safe only because the script compiler has already checked the types.
- Because labels are lost, the registration call must also carry the script-visible name with labels, for example `register("move(to:speed:)", move)`.
- A few overloads for zero to about six parameters are a faster alternative to packs and work on older compilers.

### Gaps

- Not measured: Swift 6.x optimization of packs, and Apple silicon.

## Can the VM call Swift functions directly through the ABI?

### Takeaway

Technically possible for a subset, but not worth it. libffi does not support Swift's convention, much of modern Swift is outside the reachable subset, and script-driven `dlsym` is a pattern App Review has objected to.

### Cited Findings

- The Swift ABI has been stable on Apple platforms since Swift 5 — [ABI stability and more](https://www.swift.org/blog/abi-stability-and-more/).
- Swift uses extra dedicated registers for `self`, errors and the async context; on x86-64 these are r13, r12 and r14 — [CallingConventionSummary.rst](https://github.com/swiftlang/swift/blob/main/docs/ABI/CallingConventionSummary.rst).
- Library types that may change their layout are passed indirectly, and their size and alignment come from the value witness table at run time — [ABIStabilityManifesto.md](https://github.com/swiftlang/swift/blob/main/docs/ABIStabilityManifesto.md).
- libffi's arm64 port defines only the standard and Windows conventions — [ffitarget.h](https://github.com/libffi/libffi/blob/master/src/aarch64/ffitarget.h). A request for Swift support on arm64 has been open since 2024-07-19, after 32-byte struct returns were found to be corrupted — [issue 845](https://github.com/libffi/libffi/issues/845).
- .NET supports the convention in its own runtime: resilient structs by pointer, frozen ones split into up to four registers — [design document](https://github.com/dotnet/designs/blob/main/proposed/swift-interop.md).
- The .NET fork's direct thunks exclude `async`, generics, closures, `inout` and typed throws. Functions marked `@_alwaysEmitIntoClient` have no symbol to call — [Known limitations](https://github.com/justinwojo/swift-dotnet-bindings/wiki/Known-Limitations). **[own]** Foundation's macOS 14.2 interface uses that attribute 469 times; compiled thunks are not affected.
- Echo, a Swift metadata reader, warns that several metadata layouts are not considered stable on any platform — [Echo](https://github.com/Azoy/Echo). SwiftTrace patches method tables for tracing and cannot reach final or directly dispatched methods — [SwiftTrace](https://github.com/johnno1962/SwiftTrace).

**App Review**

- Guideline 2.5.1 allows only public APIs, and 2.5.2 forbids downloading or running code that changes the app's features — [App Review Guidelines, last updated 2026-10-16](https://developer.apple.com/app-store/review/guidelines/).
- Guideline 4.7 covers software not embedded in the binary, such as mini apps and plug-ins. Rule 4.7.2 says the app "may not extend or expose native platform APIs or technologies to the software" without prior permission — [same page](https://developer.apple.com/app-store/review/guidelines/).
- In March 2017 Apple sent notices about apps that pass arbitrary parameters to calls such as `dlopen`, `dlsym` and `performSelector` in combination with remote scripts — [Michael Tsai, 2017-03-08](https://mjtsai.com/blog/2017/03/08/apple-rejecting-apps-that-use-rollout).

### Inferences

- A fixed table of compiled thunks differs from what Apple objected to in 2017: a script can only reach functions that were in the reviewed binary, and no name is resolved at run time.
- Rule 4.7.2 matters for the product's main selling point. Scripts shipped inside the app are the safe case. Scripts downloaded later that reach Foundation may need Apple's permission, so the engine should let the host app switch bridge modules off per script.

### Gaps

- I found no Apple statement about calling *public* Swift functions through `dlsym` with mangled names. "High risk" is my judgment.
- I found no Swift-team statement about libffi. The conclusion rests on its source code and the open issue.

## How can the VM hold opaque native values such as `URL`, `Date` and `Data`?

### Takeaway

`Any` is the simple solution and most Foundation values fit in it without a heap allocation, but each wrap and unwrap costs tens of nanoseconds. Storing the value in a VM slot in its native layout is about three to twelve times cheaper and needs only public generic Swift.

### Cited Findings

- `Any` consists of a buffer of three pointers, a type pointer and, for protocols, witness tables. Larger values move to a separate allocation — [TypeLayout.rst](https://github.com/swiftlang/swift/blob/main/docs/ABI/TypeLayout.rst).
- Bitrig stores native values as `nativeValue(Any)` — [part 1](https://bitrig.com/blog/swift-interpreter). SwiftScript stores an `Any` together with a type name — [article](https://www.cocoanetics.com/2026/05/an-interpreter-for-swift/).
- **[own]** Sizes in bytes on macOS 13.7.8: `Any` 32, `URL` 8, `Date` 8, `Data` 16, `UUID` 16, `String` 16, `Calendar` 16, `Locale` 24, `Decimal` 20, `DateComponents` 8, `URLRequest` 8.
- **[own]** Of 409 non-generic Foundation value types, 352 fit in 24 bytes (no allocation inside `Any`) and 371 fit in 32. The largest is `Locale.Components` with 352; `Date.FormatStyle` has 114. No type needs more than 8-byte alignment.
- **[own]** Cost of storing a value and reading it back:

| Type | `Any` plus cast | `class Box<T>` plus cast | Native layout in a slot, copy and destroy |
|---|---|---|---|
| `Int` | 32 ns | 105 ns | 3 ns |
| `Date` | 40 ns | 106 ns | 15 ns |
| `URL` | 111 ns | 130 ns | 35 ns |
| `Data` | 41 ns | 104 ns | 11 ns |
| `Date.FormatStyle` | 237 ns | 155 ns | 59 ns |

### Inferences

- The VM needs a small operations record per native type: size, copy, destroy, and optionally equality, hash and description. A generic function can build it from `MemoryLayout<T>` and typed pointers. This is a hand-made value witness table without touching Swift's internal one.
- 32-byte slots cover about 90% of Foundation's value types. Larger ones can use several slots or a box.
- The VM must destroy each slot exactly once, also when a call throws. Otherwise reference-counted values leak or crash.
- Sizes are not guaranteed for resilient types and must be read at run time, never hard-coded in bytecode.

### Gaps

- Sizes on other OS versions and on iOS were not measured.

## How do C libraries fit in?

### Takeaway

C needs no separate mechanism. The Clang importer presents C functions as Swift functions, so the same thunks and the same `register` work. libffi is unnecessary.

### Cited Findings

- C functions and types are imported into Swift. Variadic functions are not, although versions that take a `va_list` are. Constant macros arrive as read-only variables; other macros generally do not — [HowSwiftImportsCAPIs.md](https://github.com/swiftlang/swift/blob/main/docs/HowSwiftImportsCAPIs.md).
- C function pointers become `@convention(c)` and carry no context, and incomplete C types arrive only as opaque pointers — [same page](https://github.com/swiftlang/swift/blob/main/docs/HowSwiftImportsCAPIs.md).
- **[own]** The system `ffi.h` in the macOS 14.2 SDK is marked unavailable on iOS, tvOS and watchOS. An iOS app would have to ship its own copy.
- libffi supports arm64 iOS and creates callbacks there without a JIT, by remapping a prepared page of trampolines — [closures.c](https://github.com/libffi/libffi/blob/master/src/closures.c), [README](https://github.com/libffi/libffi/blob/master/README.md).
- Swift 6.3 has an official `@c` attribute for exporting Swift functions to C — [SE-0495](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0495-cdecl.md) — and module selectors such as `ModuleName::name`, which help generated code avoid ambiguous names — [SE-0491](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0491-module-selectors.md).

### Inferences

- A C library added as a Clang module can go through the same generator, because the symbol graph also lists imported C declarations.
- Work that remains by hand: a small C or Swift shim for variadic functions and function-like macros, and an ownership rule for returned pointers.
- libffi would only pay off if scripts had to call C functions unknown when the app was built. That conflicts with the App Review rules above.

### Gaps

- I tested the generator on Foundation only, not on a separate C library.

## How do comparable embeddable languages reduce glue, and what can be copied?

### Takeaway

All of them either derive the wrapper from the function's type at compile time or generate it from an interface description. None calls arbitrary native code without preparation, except through a dynamic runtime such as Python's or Objective-C's.

### Cited Findings

| Project | How glue is reduced | Worth copying |
|---|---|---|
| sol2 (Lua, C++) — [c_call](https://sol2.readthedocs.io/en/latest/api/c_call.html) | Templates read the signature; `c_call` fixes the function at compile time for speed | One-line registration, with a faster form for hot functions |
| LuaBridge3 — [repository](https://github.com/kunitoki/LuaBridge3) | Header-only templates, no macros or scripts | Simple registration interface |
| daslang — [C++ API](https://daslang.io/doc/reference/embedding/cpp_api.html) | One `addExtern` line per function with argument names and a declared side-effect class; annotations for native struct layout | Record side effects and argument names in the signature table |
| daslang generator — [dasClangBind](https://github.com/GaijinEntertainment/daScript/tree/master/modules/dasClangBind) | Clang-based generator with one small script per C library, for example SQLite and OpenGL | One configuration file per bridged module |
| AngelScript — [registration](https://www.angelcode.com/angelscript/sdk/docs/manual/doc_register_func.html), [generic convention](https://www.angelcode.com/angelscript/sdk/docs/manual/doc_generic.html), [wrappers](https://www.angelcode.com/angelscript/sdk/docs/manual/doc_addon_autowrap.html) | Declaration string in script syntax, function pointer and calling convention. A wrong convention corrupts the stack; a generic convention is the portable fallback | Declare signatures in the script's own syntax, here plain Swift |
| JSExport (JavaScriptCore) — [Apple](https://developer.apple.com/documentation/javascriptcore/jsexport) | A protocol lists the members to expose; Objective-C classes only | Explicit allow-list |
| PythonKit — [repository](https://github.com/pvieito/PythonKit) | Dynamic member lookup over Python's own runtime, Swift calling Python | Nothing: Swift has no such runtime to call into |
| UniFFI — [repository](https://github.com/mozilla/uniffi-rs) | Interface file or procedural macros generate bindings; used in Firefox | Support both an interface file and annotations |

### Inferences

- AngelScript's idea is especially cheap here. The signature table can be a file of ordinary Swift declarations, which the script compiler already knows how to parse and which people can read.
- daslang's side-effect mark would let the bytecode compiler fold or reorder calls to pure functions safely.

### Gaps

- I found little documentation for daslang's generator, so its effort per library is unknown.
- The three AngelScript pages were read during the research but refused my final automated link check (HTTP 406). All other links answered.

## What does bridging do to app size?

### Takeaway

Bridging about 81% of Foundation's callables costs about 1.1 MB per CPU type, so size is manageable for thunks alone. The real danger is that Swift keeps unused public code: without the right build flag an app pays for the whole bridge even if it uses two types.

### Cited Findings

**Thunk size [own]**, `-Osize`, stripped, compared with an empty program:

| Set | Thunks | Added size | Per thunk | Compile time (CPU) |
|---|---|---|---|---|
| macOS x86_64, all compiling thunks | 7,918 | 1.10 MB | 139 bytes | 85 s |
| iOS arm64, most initializers missing | 5,893 | 0.84 MB | 142 bytes | 30 s |

- **[own]** The declaration texts of 6,596 bridged members take 437 KB as plain text and 77 KB compressed, so the signature table for the type checker is small by comparison.

**Unused code is not removed by default**

- Swift marks public symbols so that the linker keeps them. Joe Groff explained in 2021 that this comes from the original focus on dynamic libraries and that work to change it for static libraries was under way — [Swift Forums 47264](https://forums.swift.org/t/why-public-symbols-are-always-no-dead-strip/47264).
- **[own]** Static library with 6,596 thunks in 319 public groups, one group per top-level type:

| App | Binary size |
|---|---|
| Uses nothing from the library | 51 KB |
| Uses all 319 groups | 783 KB |
| Uses `URL` and `Date` only, default build | 766 KB |
| Same, one object file per source file | 449 KB |
| Same, built with `-Xfrontend -internalize-at-link` | **188 KB** |

**Large bindings in practice**

- SwiftGodot wraps about 1,000 types and over 14,000 functions and properties. Its library was about 111 MB, and 23 MB after `-internalize-at-link` plus full link-time optimization. The thread blames reflection metadata, static members and virtual methods — [Swift Forums 82785, 2025-10-22](https://forums.swift.org/t/how-do-i-put-my-swift-libraries-on-a-diet/82785).
- swift-java's guide recommends `-Osize`, an export list, full link-time optimization and `-internalize-at-link`, without giving figures — [ReducingBinarySize.md](https://github.com/swiftlang/swift-java/blob/main/Sources/SwiftJavaDocumentation/Documentation.docc/ReducingBinarySize.md).

### Inferences

- Emit plain internal functions grouped by type, with one public entry point per group. Do not create a class or a closure object per member; SwiftGodot shows where that leads.
- Ship the bridge as separate modules, for example core, dates, files, networking and text, so that size and script permissions are controlled by the same switch.
- Compile time also argues for a prebuilt or separately built bridge module: 85 seconds of CPU time for the full set on this Intel Mac.

### Gaps

- `-internalize-at-link` is a frontend flag, not a documented stable option. Its behaviour should be checked again on Swift 6.x.
- The thunks measured pass every parameter and do no availability checks. Setters, closure adapters and `async` support would add size that I did not measure.
