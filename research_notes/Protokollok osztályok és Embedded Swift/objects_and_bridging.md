# Classes and protocols at run time, and across the border to native Swift

Research date: 2026-12-27. Every linked fact was read on the linked page, through a tool that summarises pages, unless marked "search summary" (page not opened). **[own]** = tested here with my own code on macOS 13.7.8, x86_64, Swift 5.9.2 (Xcode 15.2). "Inference:" = my conclusion. The base study's `native_bridging.md`, `app_store_rules.md` and `lua_and_vm_design.md` are referred to, not repeated.

## 1. Bottom line

- **Inside the VM the cost is small and well understood.** An object needs a type pointer and a reference count; a class needs a method table; each type-protocol pair needs a table of functions. Because scripts are statically typed, the compiler can turn every method name into an index. (Inference, from sections 2.1 and 2.2)
- **At the border, compiled code must already exist.** Swift has no supported way to create a protocol conformance or a class at run time. A Swift compiler engineer sees no fundamental obstacle, but it means hand-building the compiler's data structures and calling runtime entry points. Bitrig, ILRuntime and dart_eval all use precompiled forwarding types instead.
- **Recommendation (inference):** generate one stub per bridged protocol, and one bridge subclass per native class that the app explicitly allows scripts to inherit from. Leave out run-time class creation. In a first version allow protocols, and only a short list of inheritable native classes.
- **`deinit` timing is looser in Swift than most people assume.** The VM may release at the end of scope and stay within what Swift allows. Scripts must not depend on the exact moment, and "same behaviour as swiftc" cannot include it.
- **Cycles and threads need a rule from day one:** one VM belongs to one actor, native objects hold script objects through a handle that can be invalidated, and `weak` is part of the language.

## 2. Findings

### 2.1 How Swift represents objects and protocol values

**Class metadata**

- Class metadata holds a destructor pointer at word -2, the value witness table at -1, the isa at 0 and the superclass at 1. Then, from the root class down, each class adds its method table as plain function pointers in declaration order, without names — [TypeMetadata.rst](https://github.com/swiftlang/swift/blob/main/docs/ABI/TypeMetadata.rst)
- Objective-C base classes contribute no such entries — [TypeMetadata.rst](https://github.com/swiftlang/swift/blob/main/docs/ABI/TypeMetadata.rst)
- A conformance is a static record of four 32-bit fields: protocol, type, witness table or accessor, and a reserved word. The records sit in their own binary section, which the runtime scans for queries such as `swift_conformsToProtocol` — [TypeMetadata.rst](https://github.com/swiftlang/swift/blob/main/docs/ABI/TypeMetadata.rst)

**Protocol values (`any P`)**

| Kind | Layout | Size on 64-bit (computed) |
|---|---|---|
| `any P` | 3-word inline buffer, type pointer, one witness table pointer per protocol | 40 bytes for one protocol |
| `any P & Q` | same, with two witness table pointers | 48 bytes |
| `any P` where `P: AnyObject` | object pointer, one witness table pointer per protocol | 16 bytes |

- Source for all three layouts. A value goes into the buffer if its size and alignment fit; otherwise the container owns a separate allocation — [TypeLayout.rst](https://github.com/swiftlang/swift/blob/main/docs/ABI/TypeLayout.rst)
- Inference: protocol composition needs no new mechanism in a VM. It is the same value with one more table pointer, or one table built for the combination.

**Reference counts and weak references**

- An object has three counts: strong, unowned and weak. It has no side table at first; the first weak reference creates one, and it is never removed — [RefCount.h](https://github.com/swiftlang/swift/blob/main/stdlib/public/SwiftShims/swift/shims/RefCount.h)
- A weak variable points to the side table, not to the object. Strong and unowned variables point to the object — [RefCount.h](https://github.com/swiftlang/swift/blob/main/stdlib/public/SwiftShims/swift/shims/RefCount.h)
- Once `deinit` has begun, a weak load gives `nil` and an unowned load aborts. The memory is freed only when no unowned references remain — [RefCount.h](https://github.com/swiftlang/swift/blob/main/stdlib/public/SwiftShims/swift/shims/RefCount.h)
- Inference: a VM can copy this design at low cost. One header bit says "has weak references", and only such objects pay for a lookup.

**When `deinit` runs**

- Lexical lifetimes have been in place since Swift 5.7, but class `deinit`s are unordered: one may run right after the last side effect that needs the object. `withExtendedLifetime` is the tool for ordering — [Swift Forums 76587, Andrew Trick, December 2024](https://forums.swift.org/t/what-is-the-current-status-of-lexical-lifetimes/76587)
- The compiler extends lifetimes by itself around weak and unowned references, unsafe pointers and externally visible effects such as I/O — [same thread](https://forums.swift.org/t/what-is-the-current-status-of-lexical-lifetimes/76587)
- `Array`, `Set`, `Dictionary` and `String` are exempt and may be destroyed directly after last use. `deinit`s of noncopyable structs are strictly ordered — [same thread](https://forums.swift.org/t/what-is-the-current-status-of-lexical-lifetimes/76587)
- Trick adds that the detailed rules are not a language guarantee for programmers — [same thread](https://forums.swift.org/t/what-is-the-current-status-of-lexical-lifetimes/76587)
- Inference: release at end of scope is the safest VM policy, because it never destroys an object earlier than Swift might. The bytecode optimiser may shorten a lifetime only across instructions without visible effects. A comparison test against `swiftc` should not compare the position of `deinit` output unless the script uses `withExtendedLifetime`.

### 2.2 Virtual calls, interface calls and generics in other VMs

**Method calls**

- **Dalvik**'s optimiser rewrote `invoke-virtual` so that the operand is a method-table index instead of a method reference, and field access so that it holds a byte offset. The switch covers virtual and super calls; interface calls are not in it, and are resolved and cached instead — [Optimize.cpp](https://android.googlesource.com/platform/dalvik.git/+/refs/heads/jb-dev/vm/analysis/Optimize.cpp)
- **ART**, October 2018: giving these quickened calls the interpreter's fast call path made the arm64 interpreter benchmarks 6% faster. This measures the call path, not the table lookup — [commit 08cb738](https://android.googlesource.com/platform/art/+/08cb7382573f122c70b84656370dfa9a18d833b1)
- **HybridCLR** (C# interpreter inside a compiled app) publishes ratios for numeric code only: compiled code is 4.1 to 90 times as fast as its community edition. For other kinds of work it claims small differences, without readable figures for virtual or interface calls — [Performance](https://www.hybridclr.cn/en/docs/basic/performance) (vendor)
- **Luau**'s class proposal expects the same gain from a fixed shape: field access at a fixed offset instead of a hash lookup, and methods resolved without `__index` — [RFC](https://rfcs.luau.org/syntax-classes.html). It gives no measurement.
- Inference: Dalvik needed a rewriting step because its files named methods symbolically. A compiler that sees the whole script can emit the index at once: `CALL_VIRTUAL slot`, `CALL_WITNESS slot` and, where the class is `final` or never overridden in the script, a direct call.
- Inference: a witness call is no slower than a virtual call here, since the table pointer travels in the value. Only `as? any P` needs a search, by type and protocol, and that result can be cached.

**Generics: specialise or share**

| System | Method | Published effect |
|---|---|---|
| Go 1.18 | One copy per memory shape; all pointer types share one; a hidden dictionary supplies the methods | One microbenchmark: 5.06 µs specialised by hand, 6.85 µs through an interface, 7.18 µs generic, 17.6 µs generic when given a wider interface — [PlanetScale](https://planetscale.com/blog/generics-can-make-your-go-code-slower) |
| .NET | One shared body for all reference types, separate bodies for value types; a dictionary supplies the type-specific handles | Reason given is less memory and less JIT time; no figures — [shared-generics.md](https://github.com/dotnet/runtime/blob/main/docs/design/coreclr/botr/shared-generics.md) |
| Embedded Swift | Always specialised | see `embedded_swift_inventory.md` |

- Inference: with untagged 64-bit slots, sharing is natural. `Int`, `Double` and object references all fill one slot; only copy, release and protocol calls differ. Two workable steps: specialise in the first version, because scripts are small and it needs no dictionary; later merge copies whose bytecode is identical.
- Inference: specialisation alone cannot run polymorphic recursion, so the compiler needs a depth limit and a clear error, as Embedded Swift 6.5 has.

### 2.3 A script type where native code expects a Swift protocol

**Can Swift create a conformance at run time?**

- **Not through a supported API, but it is technically possible.** On 14 August 2025 Joe Groff (Swift team) wrote that he sees no fundamental obstacle, since the runtime can load classes and protocols dynamically and create them for the REPL — [Swift Forums 81646, post 3](https://forums.swift.org/t/feasibility-of-runtime-class-generation-api-for-swift/81646/3)
- The price, in his words summarised: build the records in the layout that the compiler and runtime use, taken from the `swift/ABI` headers, then register them with `swift_registerProtocolConformances`, `swift_registerProtocols` and `swift_registerTypeMetadataRecords` — [post 5](https://forums.swift.org/t/feasibility-of-runtime-class-generation-api-for-swift/81646/5)
- The thread leaves open how to tell which table entry is which method, because the ABI stores no method names — [Swift Forums 81646](https://forums.swift.org/t/feasibility-of-runtime-class-generation-api-for-swift/81646)
- Inference: each table entry must be a machine-code function with the Swift calling convention and the right signature. Without a JIT these functions have to be in the app already. Run-time registration would therefore save only the small stub type, not the compiled code, and would add undocumented dependencies. It is not worth it.

**What projects do instead**

| Project | Mechanism | Limits |
|---|---|---|
| **Bitrig** (Swift) | One compiled stub type per protocol. It holds the interpreter and the script instance and forwards each requirement. For `View` the associated type is erased to `AnyView` — [Bitrig](https://bitrig.com/blog/swift-interpreter) | Conformance must exist at compile time |
| **ILRuntime** (C#) | An adaptor class in the host project inherits the host class or interface, overrides every virtual method and forwards it; it must be registered. Script classes inheriting script classes need none — [guide](https://ourpalm.github.io/ILRuntime/public/v1/guide/cross-domain.html) | A method that the adaptor does not override cannot be overridden by scripts |
| **dart_eval** (Dart) | A bridge class extends the native class; overridden members call into the VM — [wiki](https://github.com/ethanblake4/dart_eval/wiki/Bridge-classes) | Bridges cannot be generated for every combination of interfaces and mixins — [wiki](https://github.com/ethanblake4/dart_eval/wiki/Bridge-classes) |

What this means for a stub generator (all Inference):

- **Simple protocols** (methods and properties with bridgeable types) can be generated from the same symbol graph as the thunks.
- **Compositions** multiply. `P & Q` needs a stub that conforms to both. Generate only the combinations that bridged APIs mention, plus those the app lists.
- **Associated types and `Self`** need a fixed choice, as Bitrig makes with `AnyView`. `Equatable`, `Hashable`, `Comparable`, `Codable`, `Identifiable`, `Sequence` and `Error` deserve hand-written stubs.
- **`static` and `init` requirements** have no instance through which the stub could find the script type. They are not generally possible with one stub type per protocol.
- **Identity:** native code that casts the value back sees the stub, not the script type. The bridge must unwrap a stub when it returns to the script, and keep one stub per object for class-bound protocols so that `===` holds.

### 2.4 A script class that inherits from a native class

**What the Objective-C runtime can and cannot do**

- Swift's generated Objective-C header marks exported Swift classes with `objc_subclassing_restricted`, so Clang refuses to subclass them. **[own]** (header emitted by 5.9.2)
- **[own]** Creating a subclass of a Swift class with `objc_allocateClassPair` succeeded here, and gave this result when Swift code called the overridden methods:

| Method of the Swift superclass | Override seen by Objective-C calls | Override seen by compiled Swift calls |
|---|---|---|
| `@objc open dynamic func` | yes | **yes** |
| `@objc open func` | yes | **no, silently runs the original** |
| `open func` (Swift only) | not addressable | no selector to override |

- **[own]** For an `@objc` protocol, `class_addProtocol` on a run-time class was enough for `as? P` and the call to work. This is the one kind of protocol that can be adopted at run time through public API.
- A 2018 developer report describes crashes when properties of such run-time classes were used — [Swift Forums 12295](https://forums.swift.org/t/how-to-run-mixed-objective-c-swift-code-with-llvm-jit/12295) (the crash itself: search summary; no answer from the Swift team in the thread)
- Inference: run-time subclassing is reliable only for true Objective-C classes such as `UIViewController`, and for `dynamic` members. The silent failure in the middle row is the worst kind of error for a scripting engine.

**The compiled alternative**

- ILRuntime and dart_eval show the pattern: a compiled subclass overrides each overridable member, asks whether the script has an override, and otherwise calls `super` — [ILRuntime](https://ourpalm.github.io/ILRuntime/public/v1/guide/cross-domain.html), [dart_eval](https://github.com/ethanblake4/dart_eval/wiki/Bridge-classes)
- Inference: this works for any `open` Swift class, with compiler checking. The costs are one check per overridable call and code size for classes with hundreds of members, so the app should list both classes and members. A native `final` or non-`open` class cannot be inherited; the script compiler must report this, just as `swiftc` would.
- Inference: the script object and the native object should be one object seen from two sides. The bridge subclass holds the script's fields; the script reference is a handle to it.

**App Store risk**

- Guideline 2.5.2 today: an app must be self-contained and may not download, install or run code that introduces or changes features. The only exception is for teaching apps whose code the user can fully view and edit — [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- Guideline 2.5.1 allows public APIs only — [same page](https://developer.apple.com/app-store/review/guidelines/)
- The March 2017 notices, which the JSPatch and Rollout style of patching triggered, objected to arbitrary parameters passed to `respondsToSelector:`, `performSelector:`, `method_exchangeImplementations` and `dlsym` together with remote scripts — source and details in the base study, `app_store_rules.md` section 6 (not reopened here)
- Inference: creating a class with a name and selectors taken from a script comes close to that pattern. Compiled stubs and bridge classes do not: every reachable override was in the reviewed binary. This does not make *downloaded* scripts acceptable; 2.5.2 applies to them either way.

### 2.5 Cycles, actors and threads

**Cycles between script and host**

- JavaScriptCore warns against storing a plain script value in a native object that is itself exported to the script, because the value keeps its whole context alive — [JSManagedValue](https://developer.apple.com/documentation/javascriptcore/jsmanagedvalue)
- Its answer is a conditional reference. The value lives while it is reachable from the script, or while the native owner reported through `addManagedReference(_:withOwner:)` is reachable. Without that report it behaves like a weak reference — [same page](https://developer.apple.com/documentation/javascriptcore/jsmanagedvalue)
- Inference: this depends on a tracing collector that can ask both sides. With reference counting on both sides nobody sees the whole cycle. Practical rules:
  1. A native object refers to the script through a handle (VM identity plus index), never through a pointer that keeps the VM alive.
  2. Closing the VM invalidates all handles. A stub called afterwards throws, or returns a declared default.
  3. `weak` and `[weak self]` work in scripts from the first version with classes, also for native objects.
  4. In debug builds, closing the VM lists the script objects still alive, with their types. That finds leaks without a cycle collector.
- AngelScript and Nim add a cycle collector to reference counting (base study, `lua_and_vm_design.md` section 7). Inference: this would hide leaks that the same source has under `swiftc`, so it is a safety net and not a semantic feature.

**Actors and `deinit`**

- A normal `deinit` runs on whichever thread releases the last reference. `isolated deinit` (Swift 6.2) runs it on the actor instead, directly if already there, otherwise as a scheduled job, so cleanup may come later — [SE-0371](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0371-isolated-synchronous-deinit.md)
- For a `@preconcurrency` conformance the Swift 6.0 compiler inserts a run-time check when an isolated method fulfils a nonisolated synchronous requirement. Calling it off the actor stops the program — [SE-0423](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0423-dynamic-actor-isolation.md)
- The manual form is a `nonisolated` method whose body calls `MainActor.assumeIsolated` — [SE-0423](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0423-dynamic-actor-isolation.md)

Inference, a consistent rule set:

- One VM belongs to one actor, `@MainActor` by default, so its reference counts need not be atomic.
- The stub's stored handle to a script object may be released on any thread. The stub's `deinit` must therefore put the handle into a locked queue which the VM empties, and must not touch a VM count directly.
- Stubs for main-actor protocols (`View`, most delegates) are `@MainActor`. Stubs for nonisolated protocols check the thread and stop with a clear message instead of corrupting memory.
- A script class is never `Sendable` across VMs. Between VMs only copied values travel.
- A protocol that requires `Sendable` can only get a stub declared `@unchecked Sendable`, which is honest only with the thread check above.

### 2.6 Languages that added classes, interfaces or traits later

| Language | What | Why, and state |
|---|---|---|
| **Luau** | `class` blocks with fixed fields, nominal types, `isinstance`; instances are a new VM type, not tables | `setmetatable` objects are hard to type, and a fixed shape allows optimisation. The RFC defers inheritance and generic classes, and gives interfaces low priority because structural types cover them — [RFC](https://rfcs.luau.org/syntax-classes.html) |
| **Luau, implementation** | Private fields, base constructors, child classes, nested classes, October to December 2026 | Beyond the RFC, inheritance is being tried. Release 0.746 still needs two `DebugLuau…` flags — [releases](https://github.com/luau-lang/luau/releases) |
| **GDScript, abstract** | `@abstract` for classes and methods | A class with an abstract method must be abstract itself — [class reference](https://docs.godotengine.org/en/4.7/classes/class_%40gdscript.html) (search summary) |
| **GDScript, traits** | Proposed in 2023: reusable members plus required methods | Scripts share code through forced parent classes, and `has_method()` cannot check signatures. The issue is open without a milestone; discussion was paused in August 2024 — [proposal 6416](https://github.com/godotengine/godot-proposals/issues/6416) |
| **Umka** | Go-like interfaces, met implicitly; struct embedding; no classes | Conversion copies a value to new memory and stores a pointer — [language reference](https://github.com/vtereshkov/umka-lang/blob/master/doc/lang.md) |

- Inference, two lessons. Dynamic languages add classes mainly for types and fixed layouts, both of which this language has from the start. Inheritance is what everybody postpones, while protocol-like features give most of the reuse. The order "protocols with default implementations first, `final` classes second, inheritance third" fits that experience, and each step is still valid Swift.

## 3. Suggested representation (all Inference)

| Item | In the VM |
|---|---|
| Object | 16-byte header (count and flags, type pointer), then 64-bit fields |
| Type record | size, superclass, map of reference fields, method table, `deinit`, conformance list |
| `any P` | payload slot (or box) plus a pointer to a (type, protocol) table |
| `any P & Q` | payload plus one table for the combination, built by the compiler |
| `weak` | flag in the header plus a table entry, cleared before `deinit` runs |
| Native object in a script | handle to a retained reference, with a type record for calls through thunks |
| Script object in native code | stub or bridge subclass with VM identity and handle |

## 4. Not verified

- No published time was found for one virtual or one interface call in an interpreter. HybridCLR's charts are images; Luau gives none.
- No published code-size figures were found for shared versus specialised generics. The Go figures come from one microbenchmark by one company, on Go 1.18, and say nothing about size.
- AngelScript's virtual and interface call instructions were not studied.
- The header size of a native Swift object (16 bytes on 64-bit) is common knowledge but was not on the pages I opened.
- Apple's current page on importing Swift into Objective-C did not mention the subclassing ban; the evidence is the generated header.
- The subclassing test ran on macOS x86_64 with Swift 5.9.2 only: not on iOS, not on arm64, not with Swift 6.x.
- GDScript traits: only the proposal was read. Work in pull requests may be further along.
- The Luau release page shows no years; 2026 follows from the notes of 0.750 and 0.751.
- That `static` and `init` requirements cannot be served by one stub type was reasoned, not tested.
