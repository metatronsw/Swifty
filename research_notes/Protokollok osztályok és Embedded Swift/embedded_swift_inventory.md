# Embedded Swift at the end of 2026: complete inventory

Research date: 2026-12-27. Extends section 1 of the earlier note `swift_subset.md`; it does not repeat it.

**How to read the evidence.** "Works" means one of three things, and the source link shows which: (a) the compiler's own test for that branch passes a program using it, (b) the official status page says so, (c) the standard library source is built for the embedded target. I compiled nothing in Embedded mode: the machine has Swift 5.9.2, which has no such mode. "6.4" is the stable line, "6.5" is the branch `release/6.5.x`, which is not released. My own conclusions are marked "Inference:".

## 1. Bottom line

Swift 6.4.4 (2026-12-16) is the stable release; 6.5 was branched on 2026-11-17 and is not out, and Embedded Swift is still switched on as an experimental feature in both. In 6.4 the language inside Embedded mode already covers structs, enums, closures, generics, protocols with associated types, every `any` type, class inheritance, casts to concrete types, typed and untyped `throws`, and most of the concurrency features. The 6.5 branch adds the big missing pieces: `weak` and `unowned` (64-bit only), parameter packs, complete key paths, generic methods in non-final classes, `@Observable`, `@MainActor` and tested `Mutex`. What stays out by design is a short list with one cause, no unspecialised generics and no full runtime metadata: casts to a protocol type, generic methods called on `any P`, overriding a generic method, `Mirror`, `Codable`, full `print`, Objective-C, library evolution. `import Foundation` does not work in Embedded mode with 6.4; the 6.5 branch of swift-foundation can be built from source as an embedded `Foundation` module, but without `JSONEncoder`, `JSONDecoder`, `Predicate` and `NotificationCenter`. Embedded Swift is not a perfect behavioural subset: interpolating a value it cannot print compiles and gives a placeholder text, and run-time exclusivity checks are off by default. Inference: these limits come from compile-time specialisation, so a bytecode VM with run-time type descriptors does not inherit them; full `swiftc`, not Embedded mode, has to stay the behavioural reference for the script language.

## 2. Question 1: versions, status, switching on, targets

### 2.1 Versions

| Version | Date | What it gave Embedded Swift | Source |
|---|---|---|---|
| 6.0 | 2024 | first preview, ARM and RISC-V bare metal | [swift.org](https://www.swift.org/blog/announcing-swift-6/) |
| 6.2 | 2025-09-17 | full `String` APIs, `any` for class-bound protocols only, `InlineArray`, `Span` | [swift.org](https://www.swift.org/blog/swift-6.2-released/), [releases](https://github.com/swiftlang/swift/releases) |
| 6.3 | 2026-03-27 | float printing, `EmbeddedRestrictions` diagnostics, `@c`, `@section`/`@used`, `@export`, better linking | [swift.org](https://swift.org/blog/embedded-swift-improvements-coming-in-swift-6.3) |
| 6.4 | 2026-09-15 | all `any` types including `Any`, untyped `throws`, full metatypes, float parsing, throwing tasks and task groups | [swift.org, 2026-08-20](https://swift.org/blog/embedded-swift-improvements-coming-in-swift-6.4/) |
| **6.4.4 (stable)** | 2026-12-16 | patch release | [releases](https://github.com/swiftlang/swift/releases) |
| 6.5 (branch) | cut 2026-11-17 | see 2.2 | [release process, 2026-11-05](https://forums.swift.org/t/swift-6-5-release-process/90442) |

- The 6.5 release-process post promises an "estimated schedule" but gives only the branch date, no release date — [release process](https://forums.swift.org/t/swift-6-5-release-process/90442)
- The compiler's embedded test folder grew from 274 entries on 6.4.x to 422 on 6.5.x and 433 on main (counted 2026-12-27) — [6.4.x](https://github.com/swiftlang/swift/tree/release/6.4.x/test/embedded), [6.5.x](https://github.com/swiftlang/swift/tree/release/6.5.x/test/embedded), [main](https://github.com/swiftlang/swift/tree/main/test/embedded)

### 2.2 What 6.5 adds (state of the branch, 2026-12-27)

- `weak` and `unowned` work on 64-bit targets. On 32-bit they are an error; `unowned(unsafe)` works everywhere — [6.5.x test: weak-unowned](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/weak-unowned.swift), [6.5.x test: weak-basic](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/weak-basic.swift), [6.5.x test: unowned-basic](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/unowned-basic.swift). On 6.4 the same code is an error — [6.4.x test: weak-unowned](https://github.com/swiftlang/swift/blob/release/6.4.x/test/embedded/weak-unowned.swift)
- Parameter packs run, including loops over packs with `break`, `return`, `continue`, `if` and `throw` — [6.5.x test: packs](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/packs.swift)
- Key paths have "complete support"; a key path that captures values (a subscript argument) allocates — [CHANGELOG, 6.5](https://github.com/swiftlang/swift/blob/release/6.5.x/CHANGELOG.md)
- Generic methods in non-final classes are accepted if they are neither `open` nor overridden; they are called statically — [6.5.x test: classes-generic-methods](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/classes-generic-methods.swift)
- `@Observable` with `withObservationTracking` runs — [6.5.x test: observation](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/observation.swift)
- `@MainActor`, `MainActor.run` and `assumeIsolated` are tested — [6.5.x test: concurrency-main-actor](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/concurrency-main-actor.swift); clocks too — [6.5.x test: concurrency-clock](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/concurrency-clock.swift); `Mutex` too — [6.5.x test: synchronization-mutex](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/synchronization-mutex.swift)
- Casts with noncopyable `any` types (SE-0572) also work in Embedded mode — [6.5.x test: noncopyable-existential-casts](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/noncopyable-existential-casts.swift)
- The platform abstraction layer becomes the default way to connect to the host system: the build option is `FALSE` on 6.4.x and `TRUE` on 6.5.x — [6.4.x](https://github.com/swiftlang/swift/blob/release/6.4.x/stdlib/public/CMakeLists.txt), [6.5.x](https://github.com/swiftlang/swift/blob/release/6.5.x/stdlib/public/CMakeLists.txt)
- An embedded build of swift-foundation, see section 4

### 2.3 Still experimental, and how it is switched on

- `Embedded` is declared `EXPERIMENTAL_FEATURE(Embedded, true)` on 6.5.x — [Features.def](https://github.com/swiftlang/swift/blob/release/6.5.x/include/swift/Basic/Features.def). The documentation calls it experimental and rapidly developing — [introduction](https://docs.swift.org/embedded/documentation/embedded/introduction)
- Command: `swiftc -target <triple> -enable-experimental-feature Embedded -wmo`. The documentation says the toolchain inside Xcode does not support it and a swift.org toolchain is needed — [basics](https://docs.swift.org/embedded/documentation/embedded/basics)
- The compiler enforces whole-module mode, refuses library evolution, turns Objective-C interop off, and stops the implicit import of `_StringProcessing`, and of `_Concurrency` except on WASI — [CompilerInvocation.cpp](https://github.com/swiftlang/swift/blob/release/6.5.x/lib/Frontend/CompilerInvocation.cpp). Concurrency then needs an explicit `import _Concurrency` — [CHANGELOG, 6.3](https://github.com/swiftlang/swift/blob/release/6.5.x/CHANGELOG.md)
- The ABI is not stable: all parts must come from the same compiler version, and embedded and full Swift code must not be mixed — [ABI](https://docs.swift.org/embedded/documentation/embedded/abi)
- The restriction warnings can be switched on in normal Swift with `-Wwarning EmbeddedRestrictions` — [swift.org, 6.3](https://swift.org/blog/embedded-swift-improvements-coming-in-swift-6.3), [diagnostic group](https://github.com/swiftlang/swift/blob/main/userdocs/diagnostics/embedded-restrictions.md)

### 2.4 Targets

The embedded standard library is built for the following on 6.5.x — [stdlib/public/CMakeLists.txt](https://github.com/swiftlang/swift/blob/release/6.5.x/stdlib/public/CMakeLists.txt)

| Group | Triples |
|---|---|
| Apple devices | `arm64-apple-ios18`, `arm64e-apple-ios18` (also on [6.4.x](https://github.com/swiftlang/swift/blob/release/6.4.x/stdlib/public/CMakeLists.txt)) |
| Apple hosts | macOS 14 (x86_64, arm64, arm64e); Mac Catalyst (new on 6.5.x) |
| Other hosts | Linux, Windows (Windows without embedded Concurrency) |
| WebAssembly | wasm32 (WASI, Emscripten, none), wasm64 |
| Bare metal | armv6/6m/7/7m/7em/8m/8.1m, armv4t, armv5te, arm64, riscv32, riscv64, i686, x86_64, avr |

- Xtensa chips such as ESP32-S2/S3 are not supported by the official toolchains — [integrating with platforms](https://docs.swift.org/embedded/documentation/embedded/integratingwithplatforms)
- Embedded Swift inside an iOS app is technically possible: a hobby project runs it on iOS 6 (built for bare-metal armv7, UI through hand-written Objective-C files) — [forum, 2026-10-31](https://forums.swift.org/t/90355)

## 3. Question 2: element by element

Basic rule: the status page lists only exceptions, and its first row says that anything not listed works — [status](https://docs.swift.org/embedded/documentation/embedded/status). Rows whose only proof is that rule are marked "by the general rule".

### 3.1 Values and basic language

| Element | 6.4.4 | 6.5 branch | Limits | Source |
|---|---|---|---|---|
| Structs, tuples, optionals, pattern matching | works | works | none found | [subset page](https://docs.swift.org/embedded/documentation/embedded/languagesubset) |
| Enums with payload, `indirect` | works | works | `indirect` allocates on the heap | [vision](https://github.com/swiftlang/swift-evolution/blob/main/visions/embedded-swift.md) |
| Closures | works | works | an escaping closure with captures allocates | [vision](https://github.com/swiftlang/swift-evolution/blob/main/visions/embedded-swift.md), [6.5.x test: closures](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/closures.swift) |
| Custom operators, subscripts, observers, `lazy` properties | works | works | by the general rule | [status](https://docs.swift.org/embedded/documentation/embedded/status) |
| Property wrappers, result builders, `@dynamicMemberLookup` | works | works | by the general rule; I found no embedded test under those names | [status](https://docs.swift.org/embedded/documentation/embedded/status) |
| `dynamic`, `@_dynamicReplacement` | missing | missing | ignored with a warning on 6.5 | [6.5.x test: restrictions](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/restrictions.swift) |

### 3.2 Protocols and existentials

| Element | 6.4.4 | 6.5 branch | Limits | Source |
|---|---|---|---|---|
| Requirements, default implementations, inheritance | works | works | also through `any P` | [6.5.x test: existential-default-method](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/existential-default-method.swift), [6.5.x test: general-existentials1](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/general-existentials1.swift) |
| Associated types, primary associated types, `any P<Int>` | works | works | generic requirements cannot be called through `any` | [6.5.x test: general-existentials1](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/general-existentials1.swift), [6.5.x test: existential-generic-requirement](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/existential-generic-requirement.swift) |
| Composition `P & Q`, `any P & Q`, `any AnyObject & Q` | works | works | the test's own comment says "not supported", but it compiles without an expected error | [6.4.x test: existential-composition](https://github.com/swiftlang/swift/blob/release/6.4.x/test/embedded/existential-composition.swift), [6.5.x test: existential-composition](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/existential-composition.swift) |
| `some P` as parameter or result | works | works | none found | [6.5.x test: opaque-return-types](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/opaque-return-types.swift) |
| `any P` for every protocol, `Any`, `AnyObject` | works (up to 6.3: class-bound only) | works | a value too large for the inline buffer goes to the heap | [swift.org, 6.4](https://swift.org/blog/embedded-swift-improvements-coming-in-swift-6.4/), [existentials](https://docs.swift.org/embedded/documentation/embedded/existentials) |
| `is`, `as?`, `as!` to a concrete type or subclass | works | works | a class from another module may fail to match at run time unless it is exported with one definition; the compiler warns | [6.5.x test: dynamic-cast](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/dynamic-cast.swift), [6.5.x test: cast-to-nonunique-type](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/cast-to-nonunique-type.swift) |
| Cast to a protocol type (`x as? any P`) | missing | missing | by design; a type-check error on 6.5 | [existentials](https://docs.swift.org/embedded/documentation/embedded/existentials), [6.5.x test: restrictions](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/restrictions.swift) |
| Generic method on an `any P` value | missing | missing | by design | [6.5.x test: existential-generic-error](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/existential-generic-error.swift) |
| Opening: passing `any P` to `func f<T: P>(_: T)` | missing | missing | warning first, then a hard error when the code is lowered; `f(x as any P)` passes the box itself, but only fits a generic parameter that accepts it | [6.5.x test: existential-opening-unsafebitcast](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/existential-opening-unsafebitcast.swift) |
| Plain extension method (not a requirement) on a class-bound `any P` | works | works | for a protocol that is not class-bound I found no test | [6.4.x test: existential-class-bound1](https://github.com/swiftlang/swift/blob/release/6.4.x/test/embedded/existential-class-bound1.swift), [6.5.x test: existential-class-bound1](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/existential-class-bound1.swift) |
| Metatypes: `type(of:)`, `any P.Type`, `.init()` through it | works | works | no cast to a protocol metatype | [6.5.x test: metatypes-run](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/metatypes-run.swift), [6.5.x test: metatypes](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/metatypes.swift) |

- The run-time cast code compares metadata, walks the superclass chain and unwraps optionals and existentials; it has no conformance lookup, which is why casts to protocols cannot exist — [EmbeddedCasting.swift](https://github.com/swiftlang/swift/blob/release/6.5.x/stdlib/public/core/EmbeddedCasting.swift)

### 3.3 Classes and references

| Element | 6.4.4 | 6.5 branch | Limits | Source |
|---|---|---|---|---|
| Inheritance, `override`, `class func`, `deinit`, `Self` | works | works | none found | [6.5.x test: classes](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/classes.swift), [6.5.x test: class-func](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/class-func.swift), [6.5.x test: dynamic-self](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/dynamic-self.swift) |
| Generic classes | works | works | methods that use only the class's own parameters are ordinary virtual methods | [6.5.x test: generic-classes](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/generic-classes.swift), [6.5.x test: classes-generic-methods-vtable](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/classes-generic-methods-vtable.swift) |
| Generic method in a non-final class | missing (must be `final`) | works | no `open`, no `override`; a `required` generic `init` gives a warning | [6.4.x test: classes-generic-methods](https://github.com/swiftlang/swift/blob/release/6.4.x/test/embedded/classes-generic-methods.swift), [6.5.x test: classes-generic-methods](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/classes-generic-methods.swift) |
| `weak`, `unowned` | missing | 64-bit only | no side table: `deinit` runs at once, the memory is freed when the last weak reference is gone | [6.5.x test: weak-unowned](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/weak-unowned.swift), [PR 92462, 2026-09-24](https://github.com/swiftlang/swift/pull/92462) |
| `unowned(unsafe)`, `Unmanaged` | works | works | no safety check | [6.4.x test: weak-unowned](https://github.com/swiftlang/swift/blob/release/6.4.x/test/embedded/weak-unowned.swift), [6.5.x test: existential-opening-unsafebitcast](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/existential-opening-unsafebitcast.swift) |
| `===`, `ObjectIdentifier` | works | works | `===` by the general rule | [status](https://docs.swift.org/embedded/documentation/embedded/status), [core/CMakeLists.txt](https://github.com/swiftlang/swift/blob/release/6.5.x/stdlib/public/core/CMakeLists.txt) |

### 3.4 Generics and errors

| Element | 6.4.4 | 6.5 branch | Limits | Source |
|---|---|---|---|---|
| Generic functions, types, constraints, conditional conformance | works | works | every use must be specialised at compile time | [subset page](https://docs.swift.org/embedded/documentation/embedded/languagesubset), [6.5.x test: existential-class-bound1](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/existential-class-bound1.swift) |
| Parameter packs | missing | works | the written diagnostics page still lists early exits as a problem, see section 7 | [6.5.x test: packs](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/packs.swift), [status](https://docs.swift.org/embedded/documentation/embedded/status) |
| Integer generic parameters | works | works | seen only through `InlineArray` | [swift.org, 6.2](https://www.swift.org/blog/swift-6.2-released/) |
| Polymorphic recursion | missing | missing | cannot be specialised; 6.5 has a clear error for functions, classes and conformances | [6.5.x test: infinite-specialization](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/infinite-specialization.swift) |
| Typed `throws` | works | works | no allocation needed | [swift.org, 6.0](https://www.swift.org/blog/announcing-swift-6/) |
| Untyped `throws`, `any Error`, `catch let e as MyError` | works (new in 6.4) | works | usually allocates; an unknown `any Error` cannot be printed | [swift.org, 6.4](https://swift.org/blog/embedded-swift-improvements-coming-in-swift-6.4/), [6.4.x test: untyped-throws-exec](https://github.com/swiftlang/swift/blob/release/6.4.x/test/embedded/untyped-throws-exec.swift), [forum, 2026-08-26](https://forums.swift.org/t/embedded-swift-improvements-coming-in-swift-6-4/89085) |

### 3.5 Ownership, memory, C

| Element | 6.4.4 | 6.5 branch | Limits | Source |
|---|---|---|---|---|
| `~Copyable` | works | works | none found | [6.5.x test: noncopyable-captures-exec](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/noncopyable-captures-exec.swift), [status](https://docs.swift.org/embedded/documentation/embedded/status) |
| `~Escapable` | works | works | by the general rule; `Span` depends on it | [status](https://docs.swift.org/embedded/documentation/embedded/status) |
| `Span` family, `InlineArray`, `UniqueBox`, `UniqueArray` | works | works | none found | [core/CMakeLists.txt](https://github.com/swiftlang/swift/blob/release/6.5.x/stdlib/public/core/CMakeLists.txt) |
| `Unsafe...Pointer`, `ManagedBuffer`, SIMD | works | works | none found | [status](https://docs.swift.org/embedded/documentation/embedded/status) |
| C interop, `@c`, `@section`, `@used` | works | works | since 6.3 for the three attributes | [swift.org, 6.3](https://swift.org/blog/embedded-swift-improvements-coming-in-swift-6.3) |
| C++ interop | partly | partly | the interoperability libraries are not shipped; 6.5 has a `std::vector` test | [status](https://docs.swift.org/embedded/documentation/embedded/status), [6.5.x test: cxx-std-vector](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/cxx-std-vector.swift) |
| Volatile access | partly | partly | second experimental feature: `Volatile` plus `import _Volatile` | [6.5.x test: volatile-exec](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/volatile-exec.swift) |

### 3.6 Concurrency

| Element | 6.4.4 | 6.5 branch | Limits | Source |
|---|---|---|---|---|
| `async`/`await`, `Task`, `async let`, task groups, actors | works | works | officially "partial, experimental", single-threaded mode | [6.4.x test: concurrency-actors](https://github.com/swiftlang/swift/blob/release/6.4.x/test/embedded/concurrency-actors.swift), [6.4.x test: concurrency-async-let](https://github.com/swiftlang/swift/blob/release/6.4.x/test/embedded/concurrency-async-let.swift), [6.4.x test: concurrency-taskgroup](https://github.com/swiftlang/swift/blob/release/6.4.x/test/embedded/concurrency-taskgroup.swift), [status](https://docs.swift.org/embedded/documentation/embedded/status) |
| `AsyncStream` and `for await` | works | works | none found | [6.4.x test: concurrency-stream](https://github.com/swiftlang/swift/blob/release/6.4.x/test/embedded/concurrency-stream.swift) |
| `@MainActor` | not tested | works | test exists only from 6.5 | [6.5.x test: concurrency-main-actor](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/concurrency-main-actor.swift) |
| `Atomic` | works | works | none found | [6.4.x test: synchronization](https://github.com/swiftlang/swift/blob/release/6.4.x/test/embedded/synchronization.swift) |
| `Mutex` | listed as working | works | the platform must supply the lock functions | [status](https://docs.swift.org/embedded/documentation/embedded/status), [6.5.x test: synchronization-mutex](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/synchronization-mutex.swift) |
| Real multi-threading | missing | in progress | the thread-pool test exists only on main | [main test: concurrency-thread-pool](https://github.com/swiftlang/swift/blob/main/test/embedded/concurrency-thread-pool.swift) |

### 3.7 Library, text, macros, key paths, reflection

| Element | 6.4.4 | 6.5 branch | Limits | Source |
|---|---|---|---|---|
| `Array`, `Dictionary`, `Set`, ranges, lazy collections, algorithms | works | works | no `description` for collections | [status](https://docs.swift.org/embedded/documentation/embedded/status) |
| `String`, `Character`, Unicode | works | works | comparing, hashing, counting and splitting need a separate Unicode table library | [strings](https://docs.swift.org/embedded/documentation/embedded/strings) |
| `print` | partly | partly | exactly one value and a `terminator`; no list of values, no `separator` | [EmbeddedPrint.swift](https://github.com/swiftlang/swift/blob/release/6.5.x/stdlib/public/core/EmbeddedPrint.swift) |
| Interpolation of any value | partly | partly | without `CustomStringConvertible` it compiles and gives "(cannot print value in embedded Swift)" | [StringInterpolation.swift](https://github.com/swiftlang/swift/blob/release/6.5.x/stdlib/public/core/StringInterpolation.swift) |
| Float printing and parsing | works | works | printing since 6.3, parsing since 6.4 | [6.3](https://swift.org/blog/embedded-swift-improvements-coming-in-swift-6.3), [6.4](https://swift.org/blog/embedded-swift-improvements-coming-in-swift-6.4/) |
| Key paths | partly (stored properties, compile-time constants) | works | no key path to a protocol member, no `appending` | [status](https://docs.swift.org/embedded/documentation/embedded/status), [6.5.x test: keypaths-exec](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/keypaths-exec.swift), [6.5.x test: restrictions](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/restrictions.swift) |
| Macros | works | works | indirect proof: `@Observable` (6.5) and the Foundation macros | [6.5.x test: observation](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/observation.swift), [PR 2476](https://github.com/swiftlang/swift-foundation/pull/2476) |
| Observation | missing | works | only where Concurrency is built | [6.5.x test: observation](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/observation.swift), [CMakeLists.txt](https://github.com/swiftlang/swift/blob/release/6.5.x/stdlib/public/Observation/Sources/Observation/CMakeLists.txt) |
| `Codable` | missing | missing | by design; a conformance is an error unless marked unavailable | [6.5.x test: codable-unavailable-in-embedded](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/codable-unavailable-in-embedded.swift) |
| `Mirror`, `dump`, `String(reflecting:)` | missing | missing | by design | [status](https://docs.swift.org/embedded/documentation/embedded/status) |
| `Regex` | missing | missing | the library has no embedded build | [StringProcessing/CMakeLists.txt](https://github.com/swiftlang/swift/blob/release/6.5.x/stdlib/public/StringProcessing/CMakeLists.txt) |
| `AnyHashable` | missing | missing | marked unavailable | [AnyHashable.swift](https://github.com/swiftlang/swift/blob/release/6.5.x/stdlib/public/core/AnyHashable.swift) |

### 3.8 Two places where behaviour differs from full Swift

The documentation says "strictly a subset and not a dialect" — [subset page](https://docs.swift.org/embedded/documentation/embedded/languagesubset). The source shows two exceptions.

1. **Interpolation.** `"\(value)"` for a struct without `CustomStringConvertible` compiles in both modes but gives a fixed placeholder text in Embedded mode — [StringInterpolation.swift, 6.4.x](https://github.com/swiftlang/swift/blob/release/6.4.x/stdlib/public/core/StringInterpolation.swift), [6.5.x](https://github.com/swiftlang/swift/blob/release/6.5.x/stdlib/public/core/StringInterpolation.swift)
2. **Exclusive access.** Run-time exclusivity checks are off unless `EmbeddedDynamicExclusivity` and `-enforce-exclusivity=checked` are given — [CompilerInvocation.cpp](https://github.com/swiftlang/swift/blob/release/6.5.x/lib/Frontend/CompilerInvocation.cpp), [6.5.x test: exclusivity_runtime](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/exclusivity_runtime.swift). Inference: a program that traps in full Swift can continue in Embedded mode.

### 3.9 One change in 6.5 that touches every script, Embedded or not

- In script files, using a top-level variable before its declaration becomes an error; before 6.5 it read uninitialised memory — [CHANGELOG, 6.5](https://github.com/swiftlang/swift/blob/release/6.5.x/CHANGELOG.md). Inference: the script compiler should reject this from the first version.

## 4. Question 3: does `import Foundation` work in Embedded mode?

**6.4: no. 6.5: yes, but only as a separately built open-source module, not Apple's framework.**

- The compiler refuses any module that was not built for Embedded mode ("cannot be imported in embedded Swift mode") — [DiagnosticsSema.def](https://github.com/swiftlang/swift/blob/release/6.5.x/include/swift/AST/DiagnosticsSema.def); `canImport` gives false for such modules — [6.5.x test: can-import](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/can-import.swift)
- Inference: the `Foundation.framework` that ships with iOS and macOS is therefore out of reach for Embedded code. It is a library-evolution, Objective-C-based module.
- swift-foundation on `release/6.4.x` has no embedded setting in its package file — [Package.swift, 6.4.x](https://github.com/swiftlang/swift-foundation/blob/release/6.4.x/Package.swift)
- On `release/6.5.x`, the environment variable `SWIFT_FOUNDATION_EMBEDDED=1` builds FoundationEssentials and FoundationInternationalization as one module called `Foundation` — [Package.swift, 6.5.x](https://github.com/swiftlang/swift-foundation/blob/release/6.5.x/Package.swift). So the import line is `import Foundation`, not `import FoundationEssentials`.
- The work was done between September and December 2026: first types [PR 2272, 2026-09-30](https://github.com/swiftlang/swift-foundation/pull/2272), URL and UUID [PR 2287, 2026-10-14](https://github.com/swiftlang/swift-foundation/pull/2287), non-WebAssembly targets including Apple's [PR 2352, 2026-10-22](https://github.com/swiftlang/swift-foundation/pull/2352), most of the rest [PR 2368, 2026-11-02](https://github.com/swiftlang/swift-foundation/pull/2368), macros [PR 2476, 2026-12-01](https://github.com/swiftlang/swift-foundation/pull/2476)

| In the 6.5.x embedded build | Status | Source |
|---|---|---|
| `Data`, `Date`, `DateInterval`, `UUID`, `URL`, `URLComponents`, `Decimal`, `IndexPath` | present, some parts cut | [Sources/FoundationEssentials](https://github.com/swiftlang/swift-foundation/tree/release/6.5.x/Sources/FoundationEssentials) |
| `Calendar`, `DateComponents`, `Locale`, `TimeZone`, `AttributedString`, `CharacterSet` | present, some parts cut | [same](https://github.com/swiftlang/swift-foundation/tree/release/6.5.x/Sources/FoundationEssentials) |
| `FileManager`, `ProcessInfo`, date and number format styles | present; localised formats need the ICU option | [same](https://github.com/swiftlang/swift-foundation/tree/release/6.5.x/Sources/FoundationEssentials), [Package.swift](https://github.com/swiftlang/swift-foundation/blob/release/6.5.x/Package.swift) |
| `JSONEncoder`, `JSONDecoder` | **missing** (whole file excluded) | [JSONEncoder.swift](https://github.com/swiftlang/swift-foundation/blob/release/6.5.x/Sources/FoundationEssentials/JSON/JSONEncoder.swift), [JSONDecoder.swift](https://github.com/swiftlang/swift-foundation/blob/release/6.5.x/Sources/FoundationEssentials/JSON/JSONDecoder.swift) |
| `Predicate`, `Expression` | **missing** (whole file excluded) | [Predicate.swift](https://github.com/swiftlang/swift-foundation/blob/release/6.5.x/Sources/FoundationEssentials/Predicate/Predicate.swift), [Expression.swift](https://github.com/swiftlang/swift-foundation/blob/release/6.5.x/Sources/FoundationEssentials/Predicate/Expression.swift) |
| `NotificationCenter` | **missing** (whole file excluded) | [NotificationCenter.swift](https://github.com/swiftlang/swift-foundation/blob/release/6.5.x/Sources/FoundationEssentials/NotificationCenter/NotificationCenter.swift) |

- A Foundation engineer called `URLSession` in Embedded mode "rather non-trivial" — [forum thread, January to July 2026](https://forums.swift.org/t/foundation-in-embedded-swift/84483)
- For JSON without Foundation there is swift-serialization 0.0.1 (2026-12-04). It works in Embedded mode, needs Swift 6.4, and on Apple systems needs the 27 generation — [forum](https://forums.swift.org/t/new-codable-now-lives-in-swift-serialization/91400)
- Inference, for the script project: an Embedded-compiled script could reach Foundation only from 6.5 on, by linking a second, source-built copy next to the system one, and the two copies' `Date` or `URL` would be different types to the host app. A script VM that calls the system Foundation through thunks compiled with normal Swift has neither problem.

## 5. Question 4: run-time needs and sizes

### 5.1 What the host must supply

Only what the program really uses gets linked — [porting guide](https://docs.swift.org/embedded/documentation/embedded/portingtonewplatforms).

| Needed by | 6.4 (classic symbols) | 6.5 (platform layer) |
|---|---|---|
| Classes, arrays, strings, closures | `posix_memalign`, `free` | `_swift_allocate`, `_swift_deallocate` |
| `print` | `putchar` | `_swift_writeToStandardOutput`, lock and unlock |
| `Dictionary`, `Set`, random numbers | `arc4random_buf` | `_swift_generateRandomHashSeed`, `_swift_generateRandom` |
| `Mutex`, concurrency | n/a | `_swift_mutex_*`, `_swift_mutexRecursive_*` |
| Task-local values, exclusivity checks | n/a | `_swift_tls_init`, `_get`, `_set`, `_swift_thread_isMain` |
| Clocks, executors | n/a | `_swift_clock*`, `_swift_concurrency_*` |
| Errors, exit | trap | `_swift_reportError`, `_swift_exit` |
| Memory helpers | `memcpy`, `memmove`, `memset` | the same |

Sources: classic list — [external dependencies](https://docs.swift.org/embedded/documentation/embedded/externaldependencies); 6.5 list — [SwiftPlatform headers, 6.5.x](https://github.com/swiftlang/swift/tree/release/6.5.x/stdlib/public/EmbeddedPlatform/include/SwiftPlatform). The 6.4 header has an earlier, smaller and differently named set — [EmbeddedPlatform.h, 6.4.x](https://github.com/swiftlang/swift/blob/release/6.4.x/stdlib/public/EmbeddedPlatform/swift/EmbeddedPlatform.h).

- Ready-made versions exist for POSIX, single-threaded, POSIX threads and Apple systems — [porting guide](https://docs.swift.org/embedded/documentation/embedded/portingtonewplatforms)
- An object is a metadata pointer plus one word of reference count; class metadata is the superclass pointer, two destructors and the method table — [ABI](https://docs.swift.org/embedded/documentation/embedded/abi). Inference: this is close to what a small script VM would use for its own classes.
- With heap allocation forbidden (`-no-allocations`), classes, `indirect` enums, capturing closures, capturing key paths, async calls, arrays, dictionaries and strings are all out — [vision](https://github.com/swiftlang/swift-evolution/blob/main/visions/embedded-swift.md)

### 5.2 Published sizes

| What | Size | Version / date | Source |
|---|---|---|---|
| Hello world on macOS, machine code only | 176 bytes | undated page | [macOS guide](https://docs.swift.org/embedded/documentation/embedded/macosguide) |
| Embedded run-time library | under 1 KB | undated page | [introduction](https://docs.swift.org/embedded/documentation/embedded/introduction) |
| Unicode tables | 50 to 500+ KB | 2026-01-14 | [D. Gregor, forum](https://forums.swift.org/t/84143) |
| Playdate "Life" | 788 bytes (C version: 904) | 2024 | [swift.org](https://www.swift.org/blog/byte-sized-swift-tiny-games-playdate/) |
| Web app demo, gzip | 527 KB; 179 KB at start after splitting | 2026-12-21 | [forum](https://forums.swift.org/t/91884) |
| Typical web apps, one user's figure | 500 to 3000 KiB | 2026-08-13 | [forum](https://forums.swift.org/t/updated-embedded-swift-vision/88931) |
| Full Swift run-time and standard library, for comparison | about 5 MB | vision text | [vision](https://github.com/swiftlang/swift-evolution/blob/main/visions/embedded-swift.md) |

- I found no official size for `any` types, concurrency, or the embedded Foundation.

## 6. Question 5: official statements about what comes next

- The vision document was rewritten in August 2026. The old text ruled out metatypes and existentials; the new one allows them and makes the program pay only when it uses them — [announcement, 2026-08-11](https://forums.swift.org/t/88930), [vision](https://github.com/swiftlang/swift-evolution/blob/main/visions/embedded-swift.md)
- The vision calls the remaining restrictions "fundamental to the implementation model": library evolution, Objective-C, reflection, full `print`, generic methods on `any`, casts to `any` types, overriding generic methods, building or inspecting key paths at run time; Unicode-table APIs are opt-in — [vision](https://github.com/swiftlang/swift-evolution/blob/main/visions/embedded-swift.md)
- It also names a use close to this project: high-performance runtimes embedded in a larger Swift application — [vision](https://github.com/swiftlang/swift-evolution/blob/main/visions/embedded-swift.md)
- How the mode will be enabled once it is no longer experimental is still open in the vision — [vision](https://github.com/swiftlang/swift-evolution/blob/main/visions/embedded-swift.md)
- Platform layer: to be kept "as small as is reasonable" and to cover threading as well — [D. Gregor, 2026-08-28](https://forums.swift.org/t/introducing-the-embedded-swift-platform-abstraction-layer/89248), [threading thread, June 2026](https://forums.swift.org/t/87129)
- Swift Testing has a preview for Embedded mode on main, without parallel tests and type names — [forum, 2026-10-26](https://forums.swift.org/t/preview-embedded-swift-support-in-swift-testing/90281)
- Apple's WWDC 2026 session 262 presents it as a subset, with existentials and untyped throws as news — [session 262](https://developer.apple.com/videos/play/wwdc2026/262/)

## 7. What this means for the script language (all Inference)

1. **Two different promises.** "The script is valid Swift" and "the script is valid Embedded Swift" are not the same. The first needs the output of full Swift, for example for `print`; the second would forbid `print(a, b)` and printing an array. The earlier note's sample line `print(average, (1...3).map { $0 * $0 })` breaks both of those limits.
2. **The limits are not natural laws.** Casting to a protocol, opening an existential, generic methods on `any` and overriding them are missing because Embedded Swift specialises everything at compile time. A VM that keeps a type descriptor per value and a conformance table can offer them.
3. **"Everything Embedded Swift offers" is nearly all of Swift.** As of 6.5 it means full Swift minus reflection, `Codable`, `Regex`, Objective-C and four generic/existential operations. As a target for a small own compiler that is not a reduction in type-checker work.
4. **Useful as a design model:** the object layout, the two-counter `weak` design without a side table, and the short host-function list.

## 8. Conflicts between sources

| Topic | One source | Other source | My reading |
|---|---|---|---|
| `weak`, packs, generic methods, key paths | [status page](https://docs.swift.org/embedded/documentation/embedded/status): missing or partial | 6.5.x tests: work | the page describes 6.4 and earlier |
| Packs with early exit | [diagnostics page](https://github.com/swiftlang/swift/blob/main/userdocs/diagnostics/embedded-restrictions.md): can fail | [6.5.x test: packs](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/packs.swift): runs | the page is behind, or some forms still fail |
| Failure messages | [status page](https://docs.swift.org/embedded/documentation/embedded/status): `StaticString` only | [6.5.x test: traps-string-interpolations](https://github.com/swiftlang/swift/blob/release/6.5.x/test/embedded/traps-string-interpolations.swift): `String` accepted | accepted, but optimised builds only trap |
| `#Predicate` | [PR 2476](https://github.com/swiftlang/swift-foundation/pull/2476): expands correctly in embedded builds | [Predicate.swift](https://github.com/swiftlang/swift-foundation/blob/release/6.5.x/Sources/FoundationEssentials/Predicate/Predicate.swift): whole file excluded | the macro expands, but the type is absent on this branch; treat as missing |
| "Subset, not a dialect" | [subset page](https://docs.swift.org/embedded/documentation/embedded/languagesubset) | [StringInterpolation.swift](https://github.com/swiftlang/swift/blob/release/6.5.x/stdlib/public/core/StringInterpolation.swift) | true for accepted syntax, not for every result |
| Xcode | [basics page](https://docs.swift.org/embedded/documentation/embedded/basics): Xcode's toolchain lacks it | [forum user](https://forums.swift.org/t/90355): "built with Xcode 27 and Swift 6.4" | unclear; the user may have added a swift.org toolchain |

## 9. What I could not verify

- Nothing was compiled in Embedded mode. All results come from tests, sources and documentation.
- 6.5 is unreleased; anything in its column can still change, and I found no release date.
- The first version for the basic elements (structs to observers) was not traced one by one; they are in the 6.0 preview or shortly after.
- Property wrappers, result builders, dynamic member lookup, integer generic parameters, `~Escapable`, `===` and user-written macros have no embedded test that I found by name.
- A non-requirement extension method called on an `any P` that is not class-bound: no test found.
- Whether Xcode 27 contains an embedded standard library for iOS, and whether 6.5 toolchains will ship a ready-built embedded Foundation.
- Sizes for existentials, concurrency and embedded Foundation.
