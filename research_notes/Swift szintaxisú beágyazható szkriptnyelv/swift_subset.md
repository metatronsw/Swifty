# A strict subset of Swift for a small embedded scripting language

Research date: 2026-12-27. The "subset guarantee" in these notes is one-directional: a script that the small front end accepts must also be accepted by swiftc and behave the same. The reverse is not required, so the front end may always reject more than swiftc does. Most of the practical rules below use that freedom.

**Local check** means: I compiled and ran the quoted snippet on the research machine with `/usr/bin/swiftc` 5.9.2 (Xcode 15, x86_64, macOS 13.7.8, Swift 5 mode, no optimisation). No Swift 6.x compiler was installed there. Repeat every local check on 6.4.x before relying on it. The code is quoted so that it can be repeated.

## 1. What does Embedded Swift really remove, what is still experimental, and is it simpler as a language or only in its runtime?

### Takeaway
Embedded Swift is smaller at run time, not as a language: it keeps generics, protocols, classes, closures and (since 6.4) every `any` type, and drops reflection, `Codable`, printing of arbitrary types and a few dynamic features. It proves that a "subset, not dialect" rule works, but it cannot serve as the definition of a Lua-sized language.

### Cited Findings

**The rule it follows**
- The documentation says Embedded Swift is "strictly a subset and not a dialect": code written for it also compiles in full Swift with the same meaning. This is exactly the guarantee wanted here — [Embedded Swift, language subset](https://docs.swift.org/embedded/documentation/embedded/languagesubset)
- The same page says most of the language works unchanged and names generics, protocols, enums with associated values, tuples, optionals, classes, inheritance, runtime polymorphism and arrays — [language subset](https://docs.swift.org/embedded/documentation/embedded/languagesubset)

**What is removed**
- Not available: `Mirror` reflection, calling generic functions on values of protocol type, `Codable`, printing or stringifying arbitrary types, non-final generic methods in classes, weak and unowned references (`unowned(unsafe)` works), library evolution, Objective-C interop, builds without whole-module optimisation — [language subset](https://docs.swift.org/embedded/documentation/embedded/languagesubset), [non-final generic methods](https://docs.swift.org/embedded/documentation/embedded/nonfinalgenericmethods)
- Existentials (`any P`) work with limits: no casting to an existential, no calling of generic methods on one, no opening of one — [existentials](https://docs.swift.org/embedded/documentation/embedded/existentials)
- `print` and string interpolation accept strings, integers, Booleans, pointers and types with their own `CustomStringConvertible`. Descriptions that rely on reflection, such as `Array.description`, are missing — [status](https://docs.swift.org/embedded/documentation/embedded/status)
- `assert`, `precondition` and `fatalError` take only static-string messages — [status](https://docs.swift.org/embedded/documentation/embedded/status)

**What is present in the standard library**
- `Array`, `Dictionary`, `Set`, `String`, ranges, lazy collections, float parsing and float printing are listed as available; input and output streams are not; C interop works, C++ interop is partial, concurrency is partial and experimental — [status](https://docs.swift.org/embedded/documentation/embedded/status)
- String equality, hashing and `count` need Unicode tables that ship as a separate static library, which the user links by hand — [strings](https://docs.swift.org/embedded/documentation/embedded/strings)

**How the runtime gets smaller**
- Generics are fully specialised at compile time and type metadata is removed where possible — [language subset](https://docs.swift.org/embedded/documentation/embedded/languagesubset), [introduction](https://docs.swift.org/embedded/documentation/embedded/introduction)

**Status in December 2026**
- The documentation still calls it an experimental preview and an experimental, fast-changing feature. It is switched on with `-enable-experimental-feature Embedded` plus whole-module mode — [language subset](https://docs.swift.org/embedded/documentation/embedded/languagesubset), [introduction](https://docs.swift.org/embedded/documentation/embedded/introduction), [basics](https://docs.swift.org/embedded/documentation/embedded/basics)
- `Embedded` is still listed as an experimental feature in the compiler's main branch — [Features.def](https://github.com/swiftlang/swift/blob/main/include/swift/Basic/Features.def)
- The `#if hasFeature(Embedded)` check is documented as not source-stable — [conditional compilation](https://docs.swift.org/embedded/documentation/embedded/conditionalcompilation)
- Swift 6.4 added all `any` types including `Any`, untyped `throws`, full metatype support and parsing of `Double` from text — [Swift.org blog, 2026-08-20](https://swift.org/blog/embedded-swift-improvements-coming-in-swift-6.4/)
- Conflict between sources: the status page lists key paths as partial, while the changelog for 6.5 (in development) says key path support is complete — [status](https://docs.swift.org/embedded/documentation/embedded/status), [CHANGELOG](https://github.com/swiftlang/swift/blob/main/CHANGELOG.md)

### Inferences
- Parsing and type-checking Embedded Swift is as hard as full Swift. "Embedded Swift like" should therefore be read as "no reflection, no dynamic features, static types, small runtime", with a much smaller language defined separately.
- Embedded Swift shows one place where a small runtime and full Swift pull apart: printing. Full Swift prints any struct or enum through reflection. The script language must either copy that format exactly (section 5) or reject printing of such values.
- Dropping user-defined generics while keeping built-in `Array`, `Dictionary` and `Optional` goes further than Embedded Swift does, and that is what makes a small type checker possible.

### Gaps
- The Embedded Swift pages carry no date, so some rows may lag behind 6.4.4 or 6.5.
- I found no announced date for the end of the experimental status.

## 2. What is the newest Swift version, what changed at source level since 5.9, and would a simple single-file script compile in both Swift 5 and Swift 6 modes?

### Takeaway
The newest release is Swift 6.4.4 (2026-12-16), and swiftc still uses Swift 5 mode unless told otherwise. A simple single-file script compiles in both modes as long as no function or method touches a mutable top-level `var`; almost everything else added since 5.9 is optional new syntax.

### Cited Findings

**Versions**
- Swift 6.4.4 was published on 2026-12-16. Before it: 6.4.0 on 2026-09-15, 6.4.1 on 2026-10-15, 6.4.2 on 2026-10-30, 6.4.3 on 2026-11-20 — [release 6.4.4](https://github.com/swiftlang/swift/releases/tag/swift-6.4.4-RELEASE), [all releases](https://github.com/swiftlang/swift/releases)
- The Swift book was updated for 6.4 on 2026-09-14 and names 6.4 as the default Swift in Xcode 27 — [revision history](https://github.com/swiftlang/swift-book/blob/main/TSPL.docc/RevisionHistory/RevisionHistory.md), [version compatibility](https://github.com/swiftlang/swift-book/blob/main/TSPL.docc/GuidedTour/Compatibility.md)
- 6.5 exists only as a section in the main-branch changelog, so it is in development — [CHANGELOG](https://github.com/swiftlang/swift/blob/main/CHANGELOG.md)

**Language modes**
- The compiler's default language version is 5.10 (Swift 5 mode) on both the 6.4 release branch and main — [LangOptions.h, release/6.4.x](https://github.com/swiftlang/swift/blob/release/6.4.x/include/swift/Basic/LangOptions.h), [main](https://github.com/swiftlang/swift/blob/main/include/swift/Basic/LangOptions.h)
- Swift 6 mode is opt-in through `-swift-version 6` — [CHANGELOG, 6.0](https://github.com/swiftlang/swift/blob/main/CHANGELOG.md)

**The one pattern that breaks between modes: functions that use a top-level `var`**
- Top-level variables in a script are implicitly isolated to the main actor. In Swift 5 mode a plain function may use them; in Swift 6 mode this is an error — [SE-0343](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0343-top-level-concurrency.md)
- The compiler's own 6.4 tests confirm both halves: the same file passes in Swift 5 mode and fails in Swift 6 mode for reads and writes from a plain function — [Swift 5 test](https://github.com/swiftlang/swift/blob/release/6.4.x/test/Concurrency/toplevel/no-async-5-top-level.swift), [Swift 6 test](https://github.com/swiftlang/swift/blob/release/6.4.x/test/Concurrency/toplevel/no-async-6-top-level.swift)
- Top-level `let` constants of simple value types stay usable from functions. Local check with `-strict-concurrency=complete`: a function reading a top-level `let` `Int`, `[String]` and a user struct gives no error, while touching a top-level `var` gives two. The compiler source has a matching rule for immutable `Sendable` values in the same module — [TypeCheckConcurrency.cpp](https://github.com/swiftlang/swift/blob/main/lib/Sema/TypeCheckConcurrency.cpp)
- Closures written directly at top level may change a top-level `var`. Local check, strict mode, no error: `var total = 0` then `[1, 2, 3].forEach { total += $0 }`.
- Keeping state in a struct with mutating methods also works in strict mode. Local check: `struct Game { var score = 0; mutating func hit(_ n: Int) { score += n } }`, `var game = Game()`, `game.hit(3)`, plus passing `&game` to an `inout` function.

**Workarounds that are not portable**
- Marking the function `@MainActor` fixes Swift 6 mode but breaks Swift 5 mode, where calling it from top-level code is an error — [Swift 5 test](https://github.com/swiftlang/swift/blob/release/6.4.x/test/Concurrency/toplevel/no-async-5-top-level.swift); confirmed by a local check.
- `nonisolated(unsafe) var` exists only since Swift 5.10 — [SE-0412](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0412-strict-concurrency-for-global-variables.md). On 5.9.2 it is a syntax error (local check).
- The compiler option `-default-isolation MainActor` (6.2 and later) removes the problem, but it is a build setting, not part of the script. The proposal itself admits that single-threaded programs are hard to write in Swift 6 mode without it — [SE-0466](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0466-control-default-actor-isolation.md)

**Reading globals too early**
- `print(a)` followed by `let a = 10` compiles in older versions and prints 0 — [SE-0343](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0343-top-level-concurrency.md); local check gives the same. Swift 6.5 makes this an error, because it read uninitialised memory — [CHANGELOG, 6.5](https://github.com/swiftlang/swift/blob/main/CHANGELOG.md)
- The 6.5 change covers references made at top level only. The author says uses inside functions and closures are too common to forbid for now — [PR 88082](https://github.com/swiftlang/swift/pull/88082)
- Local check: a function called before the global it reads has been initialised prints 0. This affects `let` as well as `var`. A closure written at top level behaves the same: `let f = { print(late) }`, `f()`, `let late = 7`, `f()` prints 0 and then 7.
- Swift 6.4 consistently rejects closures that refer to a local variable declared later — [CHANGELOG, 6.4](https://github.com/swiftlang/swift/blob/main/CHANGELOG.md)

**Behaviour changes between versions that a script could notice**
- Next version after 6.5: an unused expression such as `x!` on a mutable optional will really be evaluated and will trap; earlier compilers could skip it — [CHANGELOG, "Swift (next)"](https://github.com/swiftlang/swift/blob/main/CHANGELOG.md). Local check on 5.9.2: the trap is skipped.
- 6.4: private stored properties with a default value no longer take part in the memberwise initialiser (SE-0502) — [evolution data](https://download.swift.org/swift-evolution/v1/evolution.json). Local check on 5.9.2: a private stored property makes the memberwise initialiser unusable from outside.
- 6.5: `Float.pi` changes from about 3.1415925 to about 3.1415927 (SE-0552) — [CHANGELOG](https://github.com/swiftlang/swift/blob/main/CHANGELOG.md)

**New syntax since 5.9 (all optional; using it would exclude older compilers)**
- 5.9: `if` and `switch` as expressions (SE-0380). 6.0: typed throws (SE-0413), `count(where:)` (SE-0220), `Int128` (SE-0425). 6.1: trailing commas in more lists (SE-0439). 6.2: raw identifiers (SE-0451), default values in string interpolation (SE-0477), fixed-size array sugar (SE-0483), default isolation (SE-0466). 6.3: `Module::name` (SE-0491). 6.4: trailing closure after an array type (SE-0508), optional `some`/`any` (SE-0521). 6.5: file-level defaults (SE-0478) — [evolution data](https://download.swift.org/swift-evolution/v1/evolution.json), [CHANGELOG](https://github.com/swiftlang/swift/blob/main/CHANGELOG.md)
- Local check on 5.9.2: a trailing comma in a call argument list is an error.

### Inferences
- Rule A: functions, methods, initialisers, computed properties and closures inside them may read top-level `let` constants but may not touch top-level `var` variables. State is passed as a parameter, as `inout`, or lives in a struct with mutating methods. This one rule removes the Swift 6 isolation error and one class of early reads. It also removes the simplest run-time exclusivity traps, but not those caused by closures (section 5).
- Rule B: before each top-level statement, every top-level `let` that the called functions can reach (through the whole call graph) must already be initialised. "Declared above the function" is not enough, because Swift allows calling a function above its declaration. A top-level closure may only use variables declared above it.
- Rule C: reject unused non-`Void` expression statements, private stored properties without an explicit initialiser, and `Float.pi`. These are the version-dependent spots found above.
- Rule A costs convenience: Lua-style scripts often use globals from functions. If the host is free to fix the compiler version and flags, `-default-isolation MainActor` on 6.2 or later is the alternative, but then "compiles in Swift" is true only with that flag.
- Define the subset against Swift 5.9 syntax and test it with the newest compiler in both modes. That gives the widest range of compilers.
- My own example that follows rules A to C. Local check: it compiles without warnings, also with `-strict-concurrency=complete`, and prints `Orc 7 2`, `10` and `0.5 [1, 4, 9]`.

```swift
struct Enemy {
    var name: String
    var hp: Int

    mutating func hit(_ damage: Int) {
        hp -= damage
    }
}

enum Action {
    case attack(Int)
    case heal(Int)
    case wait
}

func apply(_ action: Action, to enemy: inout Enemy) -> Bool {
    switch action {
    case .attack(let damage):
        enemy.hit(damage)
    case .heal(let amount):
        enemy.hp += amount
    case .wait:
        return false
    }
    return true
}

var orc = Enemy(name: "Orc", hp: 10)
let plan: [Action] = [.attack(4), .wait, .heal(1)]
var used = 0
for action in plan {
    if apply(action, to: &orc) {
        used += 1
    }
}
print("\(orc.name) \(orc.hp) \(used)")

let scores: [String: Int] = ["a": 3, "b": 5]
if let best = scores["b"] {
    print(best * 2)
}
let average = 1.0 / 2.0
print(average, (1...3).map { $0 * $0 })
```

### Gaps
- Nothing was run on a Swift 6.x compiler. Swift 6 mode statements rest on compiler tests, proposals, source code and strict-concurrency checks on 5.9.2.
- I did not confirm on a 6.x compiler that `let` constants of user-defined struct types are accepted inside functions in Swift 6 mode.

## 3. Which parser: swift-syntax / SwiftParser, tree-sitter-swift, or hand-written recursive descent?

### Takeaway
On the device, use a hand-written lexer and recursive-descent parser for the subset. Use swift-syntax and swiftc only on the developer's machine, as checks in the test suite.

### Cited Findings

**swift-syntax / SwiftParser**
- Licence: Apache 2.0 with Runtime Library Exception — [LICENSE](https://github.com/swiftlang/swift-syntax/blob/main/LICENSE.txt)
- Newest release: 604.0.0 (2026-09-15). It supports macOS 10.15, iOS 13, tvOS 13, watchOS 6 and Mac Catalyst 13, and its manifest needs Swift tools 5.9 — [Package.swift 604.0.0](https://github.com/swiftlang/swift-syntax/blob/604.0.0/Package.swift)
- Major versions follow the Swift releases (509 goes with Swift 5.9) — [README](https://github.com/swiftlang/swift-syntax/blob/main/README.md)
- Size of the two needed modules, given in a pull request merged on 2026-11-01 (after 604.0.0): 7.08 MB of object files before and 6.21 MB after. Of the 6.21 MB, SwiftSyntax is 5.04 MB and SwiftParser 1.16 MB — [PR 3381](https://github.com/swiftlang/swift-syntax/pull/3381)
- Memory: on 749 test files the tree took 18.94 times the size of the source; a change merged on 2026-10-05 lowered this to 14.17 times and cut parsing instructions by about 7% — [PR 3459](https://github.com/swiftlang/swift-syntax/pull/3459)
- Speed: the documentation sets the goal of matching the C++ parser in the compiler — [SwiftParser documentation](https://github.com/swiftlang/swift-syntax/blob/main/Sources/SwiftParser/SwiftParser.docc/SwiftParser.md)
- Local measurement, which does not reach that goal: the SwiftParser library inside Xcode 15 parsed my sample script in 1.45 ms for 13 lines, 11.7 ms for 104 lines, 123 ms for 1,040 lines and 1,262 ms for 10,400 lines (447 kB). That is about 0.35 to 0.39 MB per second of CPU time on a Core i5-7600. The compiler's C++ parser needed about 0.03 s beyond start-up for the same text. Caveats: old version (5.9), a pre-built dynamic library that may be slower than a statically linked build, and `-parse` may skip function bodies.
- The parser is resilient by design: it never fails, and it records errors inside the tree for a separate pass to find — [SwiftParser documentation](https://github.com/swiftlang/swift-syntax/blob/main/Sources/SwiftParser/SwiftParser.docc/SwiftParser.md)
- It is a different parser from the one swiftc uses by default. Building the compiler's syntax tree from SwiftParser is still an experimental, non-production feature flag on main — [Features.def](https://github.com/swiftlang/swift/blob/main/include/swift/Basic/Features.def)
- SwiftLint moved to SwiftParser in October 2022: up to about 15% faster, download reduced from 20.9 MB to 11.3 MB, memory use up two to four times — [Swift Forums](https://forums.swift.org/t/october-update-on-the-new-swift-parser/61071)

**Interpreters that use swift-syntax**
- Bitrig (an iOS app) reuses it for parsing, but compiles to bytecode because walking the tree is slow and uses much memory — [parsing post, 2025-09-04](https://bitrig.com/blog/swift-interpreter), [bytecode post, 2025-09-16](https://bitrig.com/blog/interpreter-bytecode)
- SwiftScript (Cocoanetics, 2026-05-02) walks the tree directly, has about 13,000 lines of interpreter code, and does no type checking ahead of time — [Cocoanetics](https://www.cocoanetics.com/2026/05/an-interpreter-for-swift/)
- SwiftLite (Joe Hinkle, June 2026) uses it for parsing and operator folding, with its own type resolution and a bytecode VM. In that post the source was only planned for release — [Swift Forums](https://forums.swift.org/t/demo-of-my-swift-interpreter-that-uses-swiftsyntax/44379)

**Embedding the real compiler**
- A stripped `swift-frontend` binary is about 125 MB, according to a compiler engineer in July 2025 — [Swift Forums](https://forums.swift.org/t/using-swift-as-a-embedded-scripting-language-for-a-macos-app/81132)

**tree-sitter-swift**
- MIT licence, version 0.7.4 in the README, and a self-reported parse rate of 99.62% on 2026-12-27 — [repository](https://github.com/alex-pinkus/tree-sitter-swift)
- Its list of known failures names 13 real source files, from Alamofire, GRDB, Nuke and SwiftLint — [known_failures.txt](https://github.com/alex-pinkus/tree-sitter-swift/blob/main/script-data/known_failures.txt)
- The generated C parser is 18.2 MB of source; the pre-built macOS arm64 library is 3.44 MB (version 0.7.1) — [package file list](https://unpkg.com/tree-sitter-swift@0.7.1/?meta)

**Hand-written, with Lua as the yardstick**
- Lua 5.5.1 on 64-bit Linux: the interpreter with all standard libraries takes 293 KB and the Lua library 484 KB — [Lua, About](https://www.lua.org/about.html)
- Lua's parser file is 2,193 lines of C and its lexer 604 lines — [lparser.c](https://github.com/lua/lua/blob/master/lparser.c), [llex.c](https://github.com/lua/lua/blob/master/llex.c)
- Researchers who wrote their own Swift parser for a fuzzer found it surprisingly hard, because of documentation errors and ambiguities in the syntax. They consider this a reason why nobody had fuzzed Swift before — [Canto Hyatt and Dewey, ICST 2025](https://kyledewey.github.io/icst25.pdf)

### Inferences
- Size decides it. The two swift-syntax modules are 6 to 7 MB of object code, more than ten times the Lua library. The figures are not strictly comparable (object files against a linked library, different platforms), but the gap is far larger than that difference.
- swift-syntax does not remove the need for a strict front end. It accepts all of Swift and more, so a second layer would still have to reject everything outside the subset. A small parser rejects by default, which is the safe direction for the guarantee.
- Speed does not decide it. Even my slow local measurement gives about 12 ms for a 100-line script.
- tree-sitter fits an editor for highlighting. As the only parser it is wrong here: it is built to tolerate errors, its parse rate is below 100%, and it adds several megabytes.
- The difficulty reported by the fuzzing researchers concerns all of Swift. A subset parser may simply reject every ambiguous form listed in section 4.
- Good use of swift-syntax off the device: in tests, parse every accepted script with SwiftParser, require zero error nodes, and compare the shape of the tree with the small parser's tree. This finds precedence and trailing-closure mistakes even when the printed output happens to match.
- For a fast throw-away prototype, swift-syntax 604.0.0 is acceptable, and its tools version (5.9) fits the installed compiler. I have not built it.

### Gaps
- I found no published throughput in MB per second for SwiftParser, and no published figure for how much it adds to an App Store download.
- I have no measured size or line count for a hand-written Swift-subset parser. Lua's numbers are only a yardstick, and a typed language with closures, optionals and patterns will need more code.

## 4. Which Swift grammar rules are tricky for a small parser without semicolons?

### Takeaway
Swift does not insert semicolons. Newlines and spaces around tokens carry meaning in many places, and the published grammar is not a reliable specification. For each ambiguous form the cheap and safe answer is to reject it.

### Cited Findings

**The book is not the final authority**
- Most of the specification bugs found by the 2025 fuzzing study were places where the grammar in the Swift book differs from the compiler, including reserved words that are undocumented keywords — [ICST 2025](https://kyledewey.github.io/icst25.pdf)
- The keyword list in the book's source carries a note that it was last matched with the compiler at Swift 5.4 — [LexicalStructure.md](https://github.com/swiftlang/swift-book/blob/main/TSPL.docc/ReferenceManual/LexicalStructure.md)
- The book says an interpolated expression cannot contain an unescaped backslash — [Lexical Structure](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/lexicalstructure/). The compiler accepts nested interpolation (local check: `print("\(d.keys.map { "<\($0)>" }.joined(separator: ","))")` prints `<k>`).

**End of statement**
- A semicolon is optional after a statement and needed only between statements on one line — [Statements](https://github.com/swiftlang/swift-book/blob/main/TSPL.docc/ReferenceManual/Statements.md). Without it the compiler reports an error — [DiagnosticsParse.def](https://github.com/swiftlang/swift/blob/main/include/swift/AST/DiagnosticsParse.def)
- `(` or `[` at the start of a line does not continue a call or subscript — [Token.h](https://github.com/swiftlang/swift/blob/main/include/swift/Parse/Token.h). Local check: the line becomes a separate statement, so `let a = 5` followed by a line `[1, 2].forEach { ... }` works.
- `{` is different: on the next line it still attaches to the call above as a trailing closure — [ParseExpr.cpp](https://github.com/swiftlang/swift/blob/main/lib/Parse/ParseExpr.cpp); local check agrees.
- `return` followed by a newline and an expression returns that expression, with at most a warning — [ParseStmt.cpp](https://github.com/swiftlang/swift/blob/main/lib/Parse/ParseStmt.cpp). Local check: `return` with `print("after")` on the next line prints "after".
- Local check, forms that do continue over a newline: `? 1` and `: 2` of a ternary, `.map { ... }`, `= 5`, an operator with a space on both sides (`+ 2`), `-> Int` and `{` of a function header, `else` after `}`, `while` after a `repeat` block, and the opening `{` of `if` and `for`.
- Local check: `a` then `- 3` on the next line subtracts, while `a` then `-3` is two statements.

**Operators and spaces**
- Space on both sides or on neither means infix; on the left only, prefix; on the right only, postfix. An operator with no space on the left and a `.` directly after it counts as postfix. Brackets, commas, colons and semicolons next to the operator count as space — [Lexical Structure, Operators](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/lexicalstructure/#Operators); implementation in [Lexer.cpp](https://github.com/swiftlang/swift/blob/main/lib/Parse/Lexer.cpp)
- Comments count as white space, and block comments nest — [Lexical Structure](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/lexicalstructure/). Local check: `a/* c */-b` is an error, because the minus becomes a prefix operator.
- Local checks: `a -3`, `a+ b` and `a /b` are errors.
- The book requires spaces around the `?` of a ternary — [Lexical Structure](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/lexicalstructure/#Operators). The compiler is looser: `a ?1:2` compiles (local check).

**Trailing closures in conditions**
- In the header of `if`, `while`, `for`, `guard` and `switch`, a `{` is taken as a trailing closure only after a look-ahead at what follows the matching `}` — [ParseExpr.cpp, isValidTrailingClosure](https://github.com/swiftlang/swift/blob/main/lib/Parse/ParseExpr.cpp). Local check: `if xs.contains { $0 > 2 } {` compiles with a warning.

**`<` as less-than or as a generic bracket**
- The compiler tries to parse a type list after `<` and accepts it if the token after the matching `>` is on a fixed list, which includes `(`, `)`, `]`, `{`, `}`, `.`, `,` and `;` — [ParseType.cpp](https://github.com/swiftlang/swift/blob/main/lib/Parse/ParseType.cpp)
- Local check: `p(a < b, b > (c))` with three integers is an error, even with spaces.

**Regular expression literals**
- `/.../` literals are on by default in Swift 6 mode and behind a flag in Swift 5 mode. They may not start or end with a space or tab. Forms such as `foo(/a, b/)` change meaning — [SE-0354](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0354-regex-literals.md)

**Precedence differs from C**
- From high to low: shifts; `*` `/` `%` `&`; `+` `-` `|` `^`; ranges; casts; `??` (right-associative); comparisons (not associative); `&&`; `||`; ternary; assignment — [Policy.swift](https://github.com/swiftlang/swift/blob/main/stdlib/public/core/Policy.swift)
- Local checks: `1 << 2 + 3` is 7, `6 & 3 == 2` is true, `1 < 2 < 3` is an error, and `a = b = 3` is an error.

**Literals and names**
- A decimal float needs digits on both sides of the point; underscores and leading zeros are allowed — [Lexical Structure](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/lexicalstructure/). Local check: `.5` and `5.` are errors.
- Contextual keywords may be used as names outside their context — [Lexical Structure](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/lexicalstructure/). Local check: variables named `any`, `some`, `async`, `type`, `actor`, `get`, `left` and `open` compile; `protocol` does not.
- Local check: a user function `print(_: Int)` takes over integer calls, while `print("text")` still reaches the built-in.
- Local check: inside a struct that has a method `min()`, calling the global `min(3, 4)` is an error.

### Inferences
Parser rules that follow from the findings. Almost all of them only reject, so they cannot break the guarantee; where a rule interprets the text (first half of rule 2), it does the same as swiftc:
1. One statement per line; no `;` at all, as the developer wants.
2. Treat `(` and `[` at the start of a line as the start of a new statement, as swiftc does. Reject a line that starts with `{` after an expression statement.
3. After `return`, the value must start on the same line. If the next line starts with anything other than `}`, `case` or `default`, reject.
4. Binary operators need a space on both sides, or on neither. Prefix operators touch their operand. Reject everything else, including comments that touch an operator.
5. Ternary `?` and `:` need a space on both sides.
6. No trailing closure in the header of `if`, `while`, `for`, `guard` or `switch` unless the call is in parentheses.
7. If an identifier is followed by `<` and a type-like list closed by `>`, reject instead of guessing.
8. No regex literals, and no `/` where an expression starts.
9. Take the reserved words from the compiler's keyword table, not from the book. Reserve words for unsupported features too (`class`, `protocol`, `import`, `await`).
10. Reject user declarations that reuse a built-in name (`print`, `min`, `max`, `Int`), both at top level and as members.
11. Reject member access on a negative literal such as `-5.magnitude` (see section 6).
12. Nested block comments and nested string interpolation need a real recursive lexer, or should be rejected.

### Gaps
- I read the relevant parts of the parser sources, not all of them, so the list may be incomplete. Differential testing (section 7) has to find the rest.
- Newline and spacing behaviour was run only on 5.9.2. The sources cited are from main.

## 5. Which semantics must the VM copy exactly, where a re-implementation could silently differ?

### Takeaway
The riskiest areas are text output (floating-point numbers, nested structs and enums, strings), Unicode text handling, integer traps, and errors that swiftc reports at compile time where a VM would only trap or not notice. Using the host's native Swift `String`, `Double` and `Int` inside the VM, with checks before every operation that can trap, removes most of the risk.

### Cited Findings

**Integers**
- `+`, `-` and `*` trap on overflow; `&+`, `&-` and `&*` wrap — [Advanced Operators](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/advancedoperators/)
- `%` takes the sign of the left operand; the sign of the right one is ignored — [Basic Operators](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/basicoperators/). Local check: `-9 % 4` is -1, `9 % -4` is 1, `-7 / 2` is -3, and `Int.min % -1` traps.
- `<<` and `>>` accept any shift amount: negative amounts shift the other way, and too large amounts give 0 or -1 — [Integers.swift](https://github.com/swiftlang/swift/blob/main/stdlib/public/core/Integers.swift). Local check: `1 << 64` is 0, `-1 >> 100` is -1, `8 >> -1` is 16. In C such shifts are undefined.
- `Int(x)` from a `Double` rounds toward zero and traps for values that are not finite or out of range; integer division by zero traps — [IntegerTypes.swift.gyb](https://github.com/swiftlang/swift/blob/main/stdlib/public/core/IntegerTypes.swift.gyb)
- `Int` has the platform's word size, so it is 32 bits wide on a 32-bit platform — [The Basics](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/thebasics/)

**Errors found at compile time, not at run time**
- swiftc propagates constants and rejects arithmetic that must overflow, also across blocks and for mutable local variables. Its own test file lists cases it still misses, so the set can grow — [diagnostic_constant_propagation.swift](https://github.com/swiftlang/swift/blob/main/test/SILOptimizer/diagnostic_constant_propagation.swift)
- Local checks: `let a: Int8 = 100` followed by `a + 100` is a compile error even in a function that is never called, and even in a branch that is never taken. `let d = 0` followed by `10 / d` inside a function is also a compile error, but the same pattern at top level compiles and traps when run.

**Evaluation order**
- The Swift book has no general statement on evaluation order. A long-time compiler engineer describes it as strict left to right in most situations, with the receiver of a call evaluated before the arguments — [Swift Forums, 2022-07-07](https://forums.swift.org/t/confusing-evaluation-order/58761)
- The ownership document refers to left-to-right evaluation as something to preserve as far as possible — [OwnershipManifesto.md](https://github.com/swiftlang/swift/blob/main/docs/OwnershipManifesto.md)
- Exception from the same forum thread: a non-mutating method copies its receiver before the arguments run, while a mutating method accesses it afterwards — [Swift Forums](https://forums.swift.org/t/confusing-evaluation-order/58761)
- `&&`, `||` and `??` evaluate the right side only when needed — [Basic Operators](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/basicoperators/)
- Local check: in `arr[idx()] = rhs()` and `xs[step()] += step()`, the index is evaluated first.

**Printing numbers**
- `Double` and `Float` print the shortest digits that read back to the same value, always with a `.` or an exponent. According to the source, the output has stayed identical through several algorithm changes — [FloatingPointToString.swift](https://github.com/swiftlang/swift/blob/main/stdlib/public/core/FloatingPointToString.swift)
- Local checks: `1e15` prints `1000000000000000.0`, `1e16` prints `1e+16`, 9007199254740992 prints with plain digits, the next value 9007199254740994 prints `9.007199254740994e+15`, 0.0001 is plain, 0.00001 prints `1e-05`. Also `-0.0`, `nan`, `inf`, `5e-324`. `Float` switches after 16777216.
- Conflict: a comment in that source file puts the switch for `Double` at 2^54, but the code and my check put it just above 2^53 — [FloatingPointToString.swift](https://github.com/swiftlang/swift/blob/main/stdlib/public/core/FloatingPointToString.swift)

**Printing values**
- Values inside a collection are printed in debug form, with type names qualified by the module — [OutputStream.swift](https://github.com/swiftlang/swift/blob/main/stdlib/public/core/OutputStream.swift)
- Local checks (module `main`): `print(P(x: 1, y: "q"))` gives `P(x: 1, y: "q")`, but `print([P(x: 1, y: "q")])` gives `[main.P(x: 1, y: "q")]`. An enum case prints as `n` alone and as `[main.Dir.n]` in an array. `print(E2.b(1, y: "z"))` gives `b(1, y: "z")`. Optionals print as `Optional(5)`. Strings inside collections are quoted and escaped. An empty dictionary prints `[:]`, and `()` prints `()`.
- Local check: the module name follows the file name, so the same script prints different text under another file name.

**Strings and Unicode**
- Strings compare by canonical equivalence and independent of locale, and count grapheme clusters — [String.swift](https://github.com/swiftlang/swift/blob/main/stdlib/public/core/String.swift). Local check: `"e\u{301}" == "\u{e9}"` is true with count 1; `"\r\n"` and a family emoji each have count 1; `"Z" < "a"` is true and `"é" < "f"` is false.
- The Unicode version changes with Swift: grapheme tests are at 15.0 in Swift 5.9 and 6.0, 16.0 in 6.1 and 6.2, and 17.0 in 6.3 and 6.4 — [GraphemeBreakTest.txt, 5.9](https://github.com/swiftlang/swift/blob/release/5.9/test/stdlib/Inputs/GraphemeBreakTest.txt), [6.2](https://github.com/swiftlang/swift/blob/release/6.2/test/stdlib/Inputs/GraphemeBreakTest.txt), [6.4.x](https://github.com/swiftlang/swift/blob/release/6.4.x/test/stdlib/Inputs/GraphemeBreakTest.txt)
- On Apple platforms the standard library belongs to the operating system, so two devices of one user can have different Unicode versions — [Swift Forums, 2024-04-10](https://forums.swift.org/t/will-swift-strings-understanding-of-characters-remain-stable/71164)

**Dictionaries, sets and sorting**
- Hash seeds are random for every run, and the algorithm may change between versions, so iteration order is not repeatable — [Hasher.swift](https://github.com/swiftlang/swift/blob/main/stdlib/public/core/Hasher.swift)
- Setting `SWIFT_DETERMINISTIC_HASHING` turns the random seed off — [EnvironmentVariables.def](https://github.com/swiftlang/swift/blob/main/stdlib/public/runtime/EnvironmentVariables.def). Each table also mixes in a seed of its own — [HashTable.swift](https://github.com/swiftlang/swift/blob/main/stdlib/public/core/HashTable.swift)
- Local check: a dictionary literal with a repeated key compiles with a warning and traps when run.
- Sorting is documented as stable — [Sort.swift](https://github.com/swiftlang/swift/blob/main/stdlib/public/core/Sort.swift)

**Value semantics, closures and access rules**
- Overlapping access to a variable is an error at compile time or at run time — [Memory Safety](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/memorysafety/). Locals and struct properties are checked at compile time; globals and class properties at run time — [SE-0176](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0176-enforce-exclusive-access-to-memory.md). Locals captured by a stored closure are checked at run time too (local check below).
- Local checks: `add(&x, &x)` is a compile error. Passing a global as `inout` to a function that also reads this global traps at run time.
- Local checks with closures: `apply(&total) { total += $0 }` traps at run time when `total` is a top-level variable and is a compile error when it is local. With the closure first stored in a local constant, the local case traps at run time too. The same happens with mutating methods, including built-in ones: `xs.removeAll { $0 == xs.count }` traps. A VM without this check would silently print a result.
- Local checks: assigning an array copies it; `for` iterates over a copy; a slice keeps the indices of its base, so `slice[0]` can trap; closures capture variables by reference; each loop pass has a new loop variable; a capture list copies; `defer` blocks run in reverse order.
- Variables must be initialised before use — [The Basics](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/thebasics/). `switch` must cover every value — [Statements](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/statements/)
- Release timing: values under reference counting are freed when the last strong reference goes away — [ARC](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/automaticreferencecounting/)

**Floating-point arithmetic in a C or C++ VM**
- Clang fuses multiply and add inside one expression by default, which can change the last digits — [Clang User's Manual](https://clang.llvm.org/docs/UsersManual.html). In Swift, fusing is a separate, explicit operation — [FloatingPoint.swift](https://github.com/swiftlang/swift/blob/main/stdlib/public/core/FloatingPoint.swift)

### Inferences

| Area | Rule for the small language |
|---|---|
| Integer arithmetic, conversions, shifts | Same results as Swift, but checked first (`addingReportingOverflow`, a range test before `Int(x)`, an index test before array access). A trap must stop the script, not crash the host app |
| Arithmetic on constants | Fold constants in the front end and reject overflow and division by zero everywhere, also in unreachable code. Document the rest as a known exception: swiftc may refuse a script that would certainly trap |
| Number output | Call Swift's own `description`. Never use `printf` |
| Output of structs and enums | Either copy the format, including the `main.` prefix inside collections, or reject printing collections, optionals and tuples that contain user types. Rejecting is simpler |
| Strings | Wrap the host's native Swift `String`. The script then matches compiled Swift on the same device and system version |
| Dictionaries and sets | Allow them, but document that order is random. Offer sorted keys. Reject repeated literal keys |
| Exclusivity | In the front end, reject a call that modifies a variable (`&x` or a mutating method) and also receives `&x` again or a closure that uses `x`. For stored closures, let the VM keep an "in use" mark on captured and top-level variables and trap as Swift does |
| Initialisation, `switch`, missing `return` | Use simpler and stricter checks than swiftc; rejecting more is allowed |
| Release timing | Not observable without classes and `deinit`, so the VM is free to choose its memory management |
| Floating point in a C VM | Compile with `-ffp-contract=off`, above all for a combined multiply-add instruction |

- The compile-time constant errors are the one group where the guarantee cannot be met completely by copying behaviour: swiftc's analysis is an optimiser pass that changes over time. A written exception plus fuzzing is the honest answer.

### Gaps
- Left-to-right evaluation has no normative source. The best evidence is a compiler engineer's forum post and local checks.
- I found no table that maps iOS versions to Unicode versions.
- I found no official statement that Swift never fuses multiply and add on its own; this rests on the explicit API and on finding no such option in the code generator.
- `assert` depends on the optimisation level. I did not test this; excluding `assert` avoids the question.

## 6. Type inference: can a simple checker guarantee the same result as swiftc?

### Takeaway
I found no simple Swift checker with proven agreement with swiftc. Agreement is realistic only if the subset removes what makes Swift's solver hard: overloads by type, implicit conversions and mixed number literals. Literals in number expressions are where a naive checker silently computes a different result.

### Cited Findings

**Why the real checker is complex**
- The worst case is exponential and comes from choices between overloads. The compiler gives up after one million attempts or 512 MB of solver memory for one expression — [Slava Pestov, 2025-10-30](https://forums.swift.org/t/roadmap-for-improving-the-type-checker/82952)
- The same post says that without overload choices such systems are almost always solved very quickly. It also says that strict bottom-up checking would make the problem trivial, at the cost of flexible literals, leading-dot syntax and inferred closure types — [Slava Pestov, 2025-10-30](https://forums.swift.org/t/roadmap-for-improving-the-type-checker/82952)
- He wrote earlier that removing implicit conversions and overloading by type would probably be enough — [Swift Forums, 2025-04-26](https://forums.swift.org/t/replacing-the-type-checker/79518)
- An integer literal has two default types, `Int` and `Double`. Mixed integer and float literals remained the slow case in his random expression tests — [Slava Pestov, 2025-10-30 and 10-31](https://forums.swift.org/t/roadmap-for-improving-the-type-checker/82952)
- Inference works in both directions but only inside one statement or expression. Among valid solutions the compiler ranks by a score that counts, among others, literals with non-default types and conversions to `Any` or to an optional — [TypeChecker.md](https://github.com/swiftlang/swift/blob/main/docs/TypeChecker.md)

**Where a naive checker computes something else (local checks)**
- `1 / 2 * 3.0` is 1.5, not 0.0. `let d: Double = 1 / 2` is 0.5. `1 / 2 == 0.5` is true. `max(1 / 2, 0.25)` is 0.5.
- `half(3 / 2 + 1)` with a `Double` parameter passes 2.5. `t += 1 / 2` with a `Double` variable adds 0.5.
- With overloads `f(Int)` and `f(Double)`, `f(3 / 2)` picks `Int`.
- `print(true ? 1 : 2.0)` prints `1`, because each branch is converted to `Any` separately. The same happens with a variable: with `let x = 2.0`, `print(true ? 1 : x)` prints `1`. But `let v = true ? 1 : 2.0` followed by `print(v)`, and `"\(true ? 1 : x)"`, give `1.0`.
- `print(-5.magnitude)` prints `-5.0`: the solver turns the literal into a `Double` to make the expression valid.
- `[1, 2.5]` is an array of `Double`, `[1, nil, 3]` an array of optionals, and `[1, 2, 3].map { $0 * 1.5 }` gives `[1.5, 3.0, 4.5]`.

**Precedents for restricting instead of copying**
- TypeScript 5.5 added `isolatedDeclarations`: it reports an error wherever a type is not written down or trivially known, so that other tools need no full type checker. Literals count as trivial — [TypeScript 5.5 release notes](https://www.typescriptlang.org/docs/handbook/release-notes/typescript-5-5.html)
- The 2025 Swift fuzzer used its own type analysis for a subset close to the one planned here: `Int`, `Double`, `Bool`, `Char`, `String` and `Void`, with literals, variables, operators, ternaries, assignments, arrays and named functions. It produced programs that were well-typed by construction — [ICST 2025](https://kyledewey.github.io/icst25.pdf)

### Inferences
Restrictions that make a small two-direction checker safe:
1. No user overloads that differ only in types. Argument labels and argument count may differ.
2. A fixed operator table in which both operands and the result have the same number type. No implicit number conversions (Swift has none for variables either).
3. An integer literal is `Int` and a float literal is `Double`, unless a type comes from outside: an annotation, a parameter, a return type, or a non-literal operand in the same chain of operators. That type applies to all literals in the chain.
4. Reject chains, array literals, comparisons, ternaries and `min`/`max` arguments that mix integer and float literals without such an outside type. The user writes `1.0 / 2.0`. Together with rules 1, 5 and 7, and rule 11 of section 4, this rejects or correctly types every surprising case above.
5. Without an expected type from outside, both branches of a ternary must already have the same type; a literal is not adapted to the other branch. `print` does not count as an outside type.
6. Closure parameter types come from the called function or from an annotation. Closures with several statements need a written result type.
7. Empty literals (`[]`, `[:]`) and `nil` need a type from context.
8. The only implicit conversion is from `T` to `T?`. `Any` exists only as the hidden parameter type of `print` and interpolation.
9. Leading-dot syntax (`.idle`) only where the expected type is already known.
10. Put a limit on expression size, because swiftc may refuse very large expressions as too complex.

Rules 3 and 4 can be relaxed later, once fuzzing shows agreement with swiftc for mixed literals.

### Gaps
- I found no formal proof or published comparison of a small Swift checker against swiftc. The rules above follow from the documents and local checks; they are not proven.
- Swift 6.3 changed how the solver chooses overloads. I did not test whether any of the results above differ on 6.x.

## 7. How can the guarantee be tested, and does Swift's own test suite have reusable execution tests?

### Takeaway
Differential testing against swiftc is the right method and has strong precedents. Swift's repository contains small programs with expected output under a permissive licence, and a published fuzzer has already generated well-typed Swift for a very similar subset.

### Cited Findings

**Swift-specific precedent**
- Canto Hyatt and Dewey (ICST 2025) used 3,444 programs from the Swift repository as seeds and replaced typed expressions in them. They generated about 439 million programs at about 22,000 per second and found 13 bugs in swiftc or its documentation — [paper](https://kyledewey.github.io/icst25.pdf)
- They ran 1,413,648 programs through swiftc 5.8.1, which took 43 h 40 min on a MacBook Air M2 — [paper](https://kyledewey.github.io/icst25.pdf)
- Five of the bugs were valid programs that swiftc rejected — [paper](https://kyledewey.github.io/icst25.pdf)
- They note that ordinary differential testing was impossible for Swift, because there was no second implementation — [paper](https://kyledewey.github.io/icst25.pdf)

**General precedents**
- Csmith generated random C programs without undefined or unspecified behaviour, compared compilers, and led to more than 325 bug reports in about three years — [paper](https://www-old.cs.utah.edu/~regehr/papers/pldi11-preprint.pdf), [repository](https://github.com/csmith-project/csmith)
- Test262, the conformance suite for JavaScript, had more than 50,000 test files in May 2025 and is under a BSD licence — [README](https://github.com/tc39/test262/blob/main/README.md), [LICENSE](https://github.com/tc39/test262/blob/main/LICENSE)
- The WebAssembly core tests are written in a script format defined by the reference interpreter, so that any implementation can run them; Apache 2.0 — [test/core](https://github.com/WebAssembly/spec/blob/main/test/core/README.md), [LICENSE](https://github.com/WebAssembly/spec/blob/main/test/LICENSE)
- Wasmtime's `differential` fuzz target runs generated modules and compares the results with another engine or with Wasmtime under other settings. A second target compares compiled code with an interpreter — [fuzz/README](https://github.com/bytecodealliance/wasmtime/blob/main/fuzz/README.md)

**Precedents for "a subset that also runs in the big language"**
- asm.js is a small strict subset of JavaScript that remains valid JavaScript in every engine; it is now deprecated — [MDN](https://developer.mozilla.org/en-US/docs/Games/Tools/asm.js)
- RPython is a restricted subset of Python and can run on CPython. Its documentation half-jokingly defines it as whatever its tools accept. Integer overflow behaves differently after translation, so overflow checks need a special function — [RPython documentation](https://rpython.readthedocs.io/en/latest/rpython.html)

**Swift's own execution tests**
- Tests run through LLVM's `lit` tool — [Testing.md](https://github.com/swiftlang/swift/blob/main/docs/Testing.md)
- `test/Interpreter` holds programs that are compiled, run and compared with expected text. I counted at least 95 Swift files in a listing that was cut off. Examples: closures, optionals in arrays, `defer`, `break` and `continue`, `inout` capture — [test/Interpreter](https://github.com/swiftlang/swift/tree/main/test/Interpreter)
- Some of them need an internal test library, so not all can be reused directly — [switch.swift](https://github.com/swiftlang/swift/blob/main/test/Interpreter/switch.swift)
- The repository is under Apache 2.0 with Runtime Library Exception — [LICENSE](https://github.com/swiftlang/swift/blob/main/LICENSE.txt)

**Traps in the test setup (local checks)**
- When a program traps, output that was written to a pipe but not yet flushed is lost. The same program prints everything when run in a pseudo-terminal.
- The module name, and with it part of the printed text, follows the file name. `-module-name main` fixes it.
- An error thrown and not caught at top level ends the program with a trap message.

### Inferences
A workable test plan:
1. For each test script, run the small front end. If it rejects the script, record that and stop.
2. If it accepts, compile the unchanged file with the newest swiftc twice, in Swift 5 and in Swift 6 mode, with `-module-name main`. A compile error is a bug in the subset. Do the same with the oldest supported compiler.
3. Run both programs and compare standard output plus "trapped" or "finished". Do not compare the text of trap messages.
4. Run compiled programs in a pseudo-terminal or with unbuffered output, and with `SWIFT_DETERMINISTIC_HASHING=1`. Do not print unordered collections in tests.
5. Collect scripts from three sources: hand-written tests for each rule in sections 4 to 6; suitable files from `test/Interpreter`; and a generator that produces well-typed programs of the subset.
6. Fuzz number literals, operators, spacing and newlines first. That is where silent differences are most likely.
7. If there is both a source interpreter and a bytecode VM, compare them with each other as well, as Wasmtime does. This is much faster than running swiftc.
8. Let every accepted script also pass through SwiftParser and compare the tree shape (section 3).

- Cost estimate from the paper's figures: 1,413,648 programs in 43.7 hours is about 9 programs per second, so a nightly run of 100,000 programs takes roughly three hours on similar hardware.
- The guarantee can be tested but not proven. swiftc has bugs of its own that reject valid programs, so an absolute promise is not possible. State it as "tested against swiftc version X".

### Gaps
- I could not get the exact number of files in `test/Interpreter` (the listing was truncated and the GitHub API limit was used up). How many need only subset features is also unknown.
- I found no information on whether the 2025 fuzzer is published as a tool.
- The original asm.js specification site did not answer; the MDN page is used instead.

## 8. Which licence and attribution terms apply to the Swift book's grammar and the Swift repository?

### Takeaway
All relevant Swift repositories use Apache License 2.0 with the Runtime Library Exception. Copying grammar or tests, or shipping swift-syntax, is allowed if the licence text and copyright notices are kept. Writing your own parser from the documented rules avoids most of these duties.

### Cited Findings
- The Swift book, the compiler, and swift-syntax all carry this licence — [swift-book](https://github.com/swiftlang/swift-book/blob/main/LICENSE.txt), [swift](https://github.com/swiftlang/swift/blob/main/LICENSE.txt), [swift-syntax](https://github.com/swiftlang/swift-syntax/blob/main/LICENSE.txt)
- Chapters of the book repeat it in their own footer, with a copyright line of Apple and the Swift project authors — [AboutSwift.md](https://github.com/swiftlang/swift-book/blob/main/TSPL.docc/GuidedTour/AboutSwift.md)
- Anyone who redistributes the material must include the licence text, mark changed files, and keep the copyright notices (section 4 of the licence) — [LICENSE](https://github.com/swiftlang/swift/blob/main/LICENSE.txt)
- The Runtime Library Exception waives attribution for parts of the software that end up in a binary because the user compiled their own code with it — [LICENSE](https://github.com/swiftlang/swift/blob/main/LICENSE.txt)
- The licence gives no right to use the licensor's trade names or trademarks (section 6) — [LICENSE](https://github.com/swiftlang/swift/blob/main/LICENSE.txt)
- Other parsers and tests named in these notes: tree-sitter-swift is MIT — [repository](https://github.com/alex-pinkus/tree-sitter-swift); Test262 is BSD — [LICENSE](https://github.com/tc39/test262/blob/main/LICENSE)

### Inferences
- The exception was written for the standard library that every Swift program contains. An app that links swift-syntax as a library, or a repository that copies grammar or test files, is not clearly covered. The safe choice is to add the licence text and notices to the app's acknowledgements and to the test folder.
- Section 6 matters for naming: a product name built on "Swift" needs a separate trademark check.
- This is a reading of the licence texts, not legal advice.

### Gaps
- I found no `NOTICE` or `NOTICE.txt` at the root of the swift, swift-syntax, swift-book or swift-evolution repositories on 2026-12-27 (the addresses returned 404). I did not search subfolders.
- I did not research Apple's trademark guidelines.
