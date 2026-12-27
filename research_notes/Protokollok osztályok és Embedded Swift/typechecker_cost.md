# What protocols, composition, classes and generics add to the compiler

Research date: 2026-12-27. Nothing was cloned, built or run. Sizes are byte sizes from the GitHub tree API on the default branches that day. **Line figures derived from them are my conversion at 35-45 bytes per line, marked "about"; they were not counted.** "Base study" means the two earlier notes in the sibling folder; facts taken from there were not re-opened.

## 1. Bottom line

All Inference, reasoning in section 5.

- **Protocols, composition `P & Q`, `any P` and single-inheritance classes (level 0) are affordable: about 3,100-5,300 added lines**, on top of the 6,000-8,000 line prototype. This does not need Swift's constraint solver or its requirement machine.
- **Generic functions with arguments-only inference (level 1): another 900-1,600. Generic types (level 2): another 900-1,800.** Levels 0-2 together: about 4,900-8,700 lines, so the prototype roughly doubles.
- **The cliff is level 3, associated types with `where` clauses:** 3,000-6,000 lines even when restricted, with low confidence. Level 4 has no useful upper bound for a small project.
- Recommended cut: levels 0 and 1, then level 2; hard-wire the library protocols (`Equatable`, `Hashable`, `Comparable`, a built-in `Sequence`), and reject user-written `associatedtype`.
- No Swift-syntax interpreter whose documentation I read has a *checked* implementation of even all of level 0. The nearest, Paper Plane, rejects composition, protocol inheritance (except `Sendable`), class inheritance and `weak`.
- The largest correctness risk is not size. It is silently choosing a different overload or witness than `swiftc`. The safe rule is to reject on doubt.

## 2. What Swift-syntax interpreters support (question 1)

| Project | Protocols | `any` / `some` / composition | Classes | Generics, associated types | Size |
|---|---|---|---|---|---|
| Paper Plane | Checked: property and method requirements, default implementations, dynamic dispatch | `any P` yes; `some P` and composition rejected for the program's own protocols | Reference semantics, `===`; no inheritance, `override`, `deinit`, `weak`, `unowned` | Generic functions, structs and enums, specialised; no `where`, generic classes or associated types | Resolver 2.01 MB without the generated API file |
| SwiftScript | Accepted, conformance not verified, dispatch by run-time value | `some P` works at run time; composition not mentioned | Single inheritance, `super`, `required init` | Simple constraints; no conditional conformance or primary associated types | `Execution` folder 422 KB |
| Lantern | Conformance tracked, not verified; lookup by name | `any P` not supported; `some`/`any` not enforced | Superclass stored, but `super`, overriding and `deinit` missing; objects never freed | Type parameters stripped; associated types not implemented | Compiler 280 KB, VM 131 KB |
| Kiln | Accepted, conformance not checked | Not stated | Reference types; inheritance not stated | Not stated | `Engine` 481 KB, `Parser` 234 KB |
| SwiftLite (closed) | Yes | `<T: P>` is rewritten to `any P` | Not stated in the posts read | Type-erased boxes; claims parameter packs | Not public |
| Bitrig (closed) | Base study: precompiled stub types for native protocols | Base study: values are type-erased | Not found | Not found | Not public |

Sources and details:

- Paper Plane turns each program protocol into a synthesized enum with one case per conforming type; each requirement becomes a dispatch function that switches over the cases — [EngineResolve.md](https://github.com/guseducampos/paper-plane/blob/main/Sources/EngineResolve/EngineResolve.md)
- It rejects associated types, `Self`, protocol inheritance other than `Sendable`, composition and `some P` for such protocols, and more than 256 conformers — [EngineResolve.md](https://github.com/guseducampos/paper-plane/blob/main/Sources/EngineResolve/EngineResolve.md)
- It rejects a conformer that has an extra member named like a requirement it takes from a default, because Swift would pick by overload ranking that the engine does not follow — [EngineResolve.md](https://github.com/guseducampos/paper-plane/blob/main/Sources/EngineResolve/EngineResolve.md)
- Each generic declaration is checked once with a placeholder type per parameter that carries only its constraint, then specialised per set of type arguments, at most 64 times — [EngineResolve.md](https://github.com/guseducampos/paper-plane/blob/main/Sources/EngineResolve/EngineResolve.md)
- Type arguments come from matching parameter types with argument types and finally the expected result type; an unknown one is rejected with a request for an annotation — [EngineResolve.md](https://github.com/guseducampos/paper-plane/blob/main/Sources/EngineResolve/EngineResolve.md)
- File sizes: `ResolveProtocols` 48.3 KB, `ResolveConformances` 27.8, `ResolveGenericFunctions` 27.6, `ResolveClasses` 24.9, `ResolveGenerics` 21.2, `ResolveEquality` 17.2, `ResolveSpeculation` 14.3, `TypeSolver` 11.8, `ResolveComparable` 6.6; together 200 KB, about 4,400-5,700 lines — [tree API](https://api.github.com/repos/guseducampos/paper-plane/git/trees/main?recursive=1)
- The summary page also says generic classes and class inheritance are unsupported and protocols have limited support — [SupportedSwift.md](https://github.com/guseducampos/paper-plane/blob/main/Docs/SupportedSwift.md)
- SwiftScript: no static type checking, protocol witnesses not checked, single inheritance supported — [README](https://github.com/Cocoanetics/SwiftScript). Its class file is 41 KB — [tree API](https://api.github.com/repos/Cocoanetics/SwiftScript/git/trees/main?recursive=1)
- Lantern lists the gaps above in its README — [README](https://github.com/alldritt/Lantern); sizes — [tree API](https://api.github.com/repos/alldritt/Lantern/git/trees/main?recursive=1). Reported conformance is 455 of 460 (base study). Inference: that suite is the project's own, so the score does not measure these gaps.
- Kiln accepts protocols without checking conformance — [README](https://github.com/haplollc/Kiln); sizes — [tree API](https://api.github.com/repos/haplollc/Kiln/git/trees/main?recursive=1)
- SwiftLite, 2026-06-01: generics work by being rewritten to type-erased boxes, `<T: Protocol>` becoming `any Protocol`; over 1,000 end-to-end tests pass — [forum thread, post 17](https://forums.swift.org/t/demo-of-my-swift-interpreter-that-uses-swiftsyntax/44379/17)
- **Subrust is not a Swift interpreter.** It interprets a strict subset of Rust, with the same promise as this project: accepted code compiles with `rustc` and behaves the same. It deliberately excludes closures, generics and traits — [README](https://github.com/orbitalhigh/subrust)
- Two searches for newer Swift interpreters found none beyond the base study's list.

**What authors call hardest.** I found no explicit ranking. The closest: SwiftLite's author named constructing generic types at run time as the most important feature of his rewrite — [post 4](https://forums.swift.org/t/demo-of-my-swift-interpreter-that-uses-swiftsyntax/44379/4) — and in 2026 named native interop with types like `TupleView<...>` as the open blocker — [post 17](https://forums.swift.org/t/demo-of-my-swift-interpreter-that-uses-swiftsyntax/44379/17).

## 3. Swift's own checker (question 2)

State: `main` on 2026-12-23, latest commit `6228f666` — [commit API](https://api.github.com/repos/swiftlang/swift/commits/main). `.cpp` and `.h` files only; headers under `include/` are not included. All sizes: [lib tree API](https://api.github.com/repos/swiftlang/swift/git/trees/main:lib?recursive=1).

| Part | Files | Bytes | Lines (about) |
|---|---|---|---|
| `lib/Sema` | 127 | 8,496,847 | 190,000-240,000 |
| of which `CS*.cpp` and `Constraint*.cpp` | 17 | 2,589,379 | 58,000-74,000 |
| of which `TypeCheckProtocol.cpp` | 1 | 323,498 | 7,200-9,200 |
| of which `AssociatedTypeInference.cpp` | 1 | 184,628 | 4,100-5,300 |
| `lib/AST`, requirement machine included | 175 | 5,742,851 | 130,000-165,000 |
| `lib/AST/RequirementMachine` | 43 | 695,938 | 15,000-20,000 |

The base study counted 58,167 lines in nine constraint-system files, the same order of magnitude.

Why it is hard, from the forum posts on the implementation:

- Overload resolution is turned into constraint solving; with overload choices the worst case is trying every combination, so time is exponential. The solver gives up after one million attempted choices or 512 MB per expression — [type checker roadmap](https://forums.swift.org/t/roadmap-for-improving-the-type-checker/82952)
- Without overloading, a constraint system can almost always be solved very quickly. Purely bottom-up checking would "trivialize" the problem, but would cost polymorphic literals, leading-dot members, closures with inferred types and parts of generics — [same post](https://forums.swift.org/t/roadmap-for-improving-the-type-checker/82952)
- Overloading by argument label is resolved by name lookup and adds no algorithmic complexity; only overloading by type does — [same post](https://forums.swift.org/t/roadmap-for-improving-the-type-checker/82952)
- Associated types constrained by `where` clauses (SE-0142) together with recursive protocol constraints (SE-0157) made computing canonical types undecidable: a protocol can encode a semi-group whose word problem is undecidable. The post proposes a restriction that rejects such protocols — [Swift type checking is undecidable](https://forums.swift.org/t/swift-type-checking-is-undecidable/39024)

Inference: the two hard cores are separable. Avoiding type-based overload sets avoids the first; avoiding user-written associated types with same-type constraints avoids the second.

## 4. What restricted designs cost (question 3)

- **Go (interfaces, generics, inference mostly from arguments).** The compiler's checker package `types2` is 788,086 bytes of non-test `.go` files, about 17,500-22,500 lines. The files specific to generics (`infer`, `unify`, `instantiate`, `subst`, `typeparam`, `typeset`, `union`, `typeterm`, `termlist`, `typelists`, `mono`, `context`) are 134,570 bytes, 17 %, about 3,000-3,800 lines — [tree API](https://api.github.com/repos/golang/go/git/trees/master:src/cmd/compile/internal/types2?recursive=1). The file selection is mine; generics code spread through other files is missed.
- **Paper Plane.** A trail-based solver of 11.8 KB plus 14.3 KB for speculative trials is enough for local inference. It tries overloads one by one, rolls back, reports a tie as ambiguous, and stops after 4,096 trials per unit — [EngineResolve.md](https://github.com/guseducampos/paper-plane/blob/main/Sources/EngineResolve/EngineResolve.md), [sizes](https://api.github.com/repos/guseducampos/paper-plane/git/trees/main?recursive=1)
- **MSF (own C front end for Swift, aiming at wide coverage).** `src/sema` is 3.03 MB of `.c`/`.h`, about 67,000-86,000 lines; its solver folder alone is 1.41 MB — [tree API](https://api.github.com/repos/toprakdeviren/msf/git/trees/main?recursive=1). Inference: this is what following the full language costs a small project.
- **Subrust (no traits, generics or closures).** Even so its checker `src/check.rs` is 126,678 bytes, about 2,800-3,600 lines, the largest file of the shipped library — [tree API](https://api.github.com/repos/orbitalhigh/subrust/git/trees/HEAD?recursive=1)
- Base study, not re-opened: Lobster's type checker is 6,725 lines, 10,346 with its tables; Umka is 18,443 lines in total.

I read no paper on local bidirectional inference. The evidence for it here is practical: Paper Plane's small solver and the roadmap's remark on bottom-up checking.

## 5. Estimate by level (question 4) — all Inference

Own code in all compiler stages plus VM; tests excluded (add at least the same again). Bridging of host protocols and classes excluded.

### Level 0: 3,100-5,300 lines. Confidence: medium

| Item | Lines |
|---|---|
| Parsing and AST: `protocol`, `class`, `any`, `&`, `override`, `super`, `init` kinds | 300-500 |
| Protocol checking: requirements, matching, default implementations, protocol inheritance, retroactive conformance | 700-1,200 |
| `any P` and composition: normalising member sets, conversion, `is` / `as?` | 400-700 |
| Classes: inheritance, override rules, designated/convenience/required `init`, two-phase initialisation | 800-1,300 |
| Heap objects: `deinit`, `weak`, `unowned` | 300-600 |
| Subtype conversions and overload ranking that now involve protocols and superclasses | 300-500 |
| Bytecode, method tables, witness tables | 300-500 |

Reasoning: Paper Plane's protocol and class files (73 KB, about 1,600-2,100 lines) cover a narrower feature set and only the resolver stage. Composition itself is small: a sorted set of protocols, member lookup in the union, one witness table per member. Class initialisation rules are the item most often underestimated.

### Level 1: 900-1,600 lines. Confidence: medium

Matching parameter types against argument types, constraint check, body checked once against a placeholder type, explicit rejection when a parameter stays unknown. Reference: Paper Plane's 27.6 KB file, about 600-800 lines, resolver only. `some P` in parameter position is the same thing with an unnamed parameter; `some P` as a result needs an opaque type identity and belongs at the upper end.

### Level 2: 900-1,800 lines. Confidence: medium to low

Substitution through nested types, members and extensions, `Box<Int>` as a distinct type, inference through initialisers, generic superclasses, termination limits. Reference: 21.2 KB in Paper Plane for structs and enums only, without classes, extensions or `where`. Go's whole generics set, about 3,000-3,800 lines, is a plausibility check for levels 1 and 2 together (1,800-3,400).

### Level 3: 3,000-6,000 lines when restricted. Confidence: low

Needs witness inference for associated types, equality of dependent types such as `T.Iterator.Element` and `T.Element`, and constraint propagation. A restricted form (no recursive protocol constraints, associated types always written with `typealias`, same-type constraints only to a concrete type or directly between two parameters) stays decidable by plain unification. The full form is what Swift needs 15,000-20,000 lines of requirement machine and a 185 KB inference file for.

### Level 4: 5,000-15,000 lines or more. Confidence: very low

Conditional conformance, parameter packs, opaque result types in full, `~Copyable`, key paths. MSF's 3 MB is the warning. Not recommended.

### Running total

| Up to level | Added lines | Compiler plus VM, from a 6,000-8,000 base |
|---|---|---|
| 0 | 3,100-5,300 | 9,100-13,300 |
| 1 | 4,000-6,900 | 10,000-14,900 |
| 2 | 4,900-8,700 | 10,900-16,700 |
| 3 | 7,900-14,700 | 13,900-22,700 |
| 4 | 12,900-29,700+ | 18,900-37,700+ |

Two design rules follow:

1. **Reject on doubt.** If more than one candidate remains after labels and exact types, or a near-miss witness exists, issue an error. A strict subset may refuse valid Swift; it may never pick differently.
2. **One implementation strategy for generics.** Specialisation gives typed, fast bytecode but needs limits; erasure to `any P` is smaller but loses static type identity. Specialisation with a placeholder check is the proven fit for a register VM.

## 6. Swift's test suite as conformance tests (question 5)

Counted recursively from the [test tree API](https://api.github.com/repos/swiftlang/swift/git/trees/main:test?recursive=1), `.swift` files on `main`, helper inputs included:

| Folder | `.swift` files |
|---|---|
| `test` in total | 14,574 |
| `test/embedded` | 480 |
| `test/Interpreter` | 617 (95 in `SDK`, 56 in `Inputs`) |
| `test/Generics` | 317 |
| `test/Constraints` | 345 |
| `test/decl` | 430 (214 in `protocol`, 18 in `class`) |
| `test/expr` | 123 |
| `test/AssociatedTypeInference` | 64 |

- Licence: Apache 2.0 with a Runtime Library Exception — [LICENSE.txt](https://github.com/swiftlang/swift/blob/main/LICENSE.txt). Inference: copies may be used and shipped if notices are kept; the exception covers compiled output, not copied test sources. A lay reading.
- The sibling note gives 433 for `test/embedded`; that counted top-level entries, this counts recursively.
- Inference: the folders are a source of cases, not a ready suite. Many files check compiler output or diagnostics, or use language features outside the subset. `Interpreter` is the best start for run-time behaviour, `decl/protocol` and `decl/class` for programs that must be rejected. A filter with the project's own parser would show the usable share.
- Paper Plane's own suite is a closer model: 472 accepted and 1,886 rejected Swift programs — [tree API](https://api.github.com/repos/guseducampos/paper-plane/git/trees/main?recursive=1). The accepted folder has 20 files under `classes` and 11 under `protocols`.

## 7. What I could not verify

- Line counts: all "about" values are converted from bytes, not counted. Comment density is unknown and shifts them.
- Paper Plane's 2 MB resolver is mostly SwiftUI and library work; I attributed files by name and did not read their source.
- Kiln: whether it supports inheritance, `weak`, `any`, composition or generics. The README does not say.
- SwiftScript: `weak`, `any P` and composition are not mentioned in the parts of the README I read.
- SwiftLite's and Bitrig's claims, since both are closed. Bitrig's posts were not re-read.
- An explicit statement by any interpreter author on the hardest part.
- Which of Swift's test files would run on the subset, and how many are run-time tests. No test file was opened.
- The undecidability post is older than the requirement machine. How today's compiler rejects such protocols was seen only in search summaries.
- No published figure was found for adding protocols or classes to an existing small compiler, so level totals rest on analogies.
