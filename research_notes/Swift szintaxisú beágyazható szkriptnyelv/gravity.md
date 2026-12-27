# Gravity (Marco Bambini) as a reference for an embeddable, statically typed Swift-subset scripting language

Status date: 2026-12-27. Basis: the docs, tests and C source of `marcobambini/gravity` at commit `fd28a73` (version 0.9.9), read as web pages and raw files. Gravity itself was **not built or run**, so statements about its behaviour come from its docs, tests and source. The Swift side **was run**: every quoted Gravity line was checked with `swiftc -typecheck` (Apple Swift 5.9.2, Swift 5 mode), and the "valid Swift" equivalents were compiled and executed. "Own line" marks a line written from Gravity's grammar because the docs have no example. Code excerpts © 2017 Marco Bambini, MIT licence.

## 1. What do Gravity's syntax and semantics look like, feature by feature?

### Takeaway
Gravity resembles Swift in its keywords, ranges, literals and string interpolation, but it is a dynamically typed, class-based language. It has no return types, no argument labels, no `let`, no optionals, no `case` inside enums and no enforced type annotations.

### Cited Findings

**Typing and variables**
- Gravity is dynamically typed. The docs say annotations are used only for autocompletion and that full static checking will come in a future release. Examples: `var s:String = "Hello World"; var n:Int = 100;` and `func sum (a:Int, b: Int) { return a + b; }` [types.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/types.md).
- The source agrees: the annotation lookup in the second semantic pass is commented out [gravity_semacheck2.c L828-840](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_semacheck2.c#L828-L840). The AdaEngine fork's docs also state that the VM does not enforce parameter annotations [AOT.md](https://github.com/AdaEngine/gravity-lang/blob/master/docs/AOT.md).
- An annotation is one identifier, so `[Int]`, `Int?` or `(Int) -> Int` cannot be written [gravity_parser.c L473-490](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_parser.c#L473-L490).
- Declarations use `var` or `const`, several per line with commas; there is no `let` [gravity_parser.c L1327-1418](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_parser.c#L1327-L1418). An uninitialised `var a;` holds `null` [null.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/null.md).
- `const` appears in the docs only as a keyword [syntax.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/syntax.md). Its token is used only when the parser starts a declaration [gravity_parser.c L2398](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_parser.c#L2398); no semantic pass, code generator or VM file tests it.

**Functions and closures**
- `func sum(a, b) { return a + b; }`, called as `sum(10,20);`. Missing arguments become `undefined`; extra ones are in `_args` [func.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/func.md). The grammar has no `->` return type [gravity_parser.c L266-323](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_parser.c#L266-L323).
- There are no argument labels: `f(a: 1)` ends in the error "Missing , in function call." [gravity_parser.c L919-986](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_parser.c#L919-L986).
- Default values must be literals [gravity_parser.c L492-510](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_parser.c#L492-L510). Example: `func init (a = 0, b = 0, c = 0)` [README](https://github.com/marcobambini/gravity/blob/fd28a73/README.md).
- Closures are anonymous functions, `return func(b) { return a + b; }` [closure.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/closure.md), or bare blocks without parameters, `var closure = { System.print("1") ... }` [fiber.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/fiber.md). There is no `{ x in ... }` form and no trailing-closure rule [gravity_parser.c L600-628](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_parser.c#L600-L628), [L988-1037](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_parser.c#L988-L1037).

**Classes, structs, enums**
- Class: `class Rectangle { var width; var height; func area() { return width*height; } func init(w, h) { width = w; height = h; } }` [syntax.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/syntax.md). Single inheritance is `class Owl : Bird {`; the destructor is `func deinit() {` [class.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/class.md).
- Struct: listed as a feature in the README, but the language guide has no page for it [docs index](https://github.com/marcobambini/gravity/blob/fd28a73/docs/_sidebar.md). The parser uses the class routine with an `is_struct` flag [gravity_parser.c L1745-1819](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_parser.c#L1745-L1819). The official test is `struct P2 { var x = 0; var y = 0; func init (a, b) { x = a; y = b; } func sum() { return x + y; } }`, and it expects `var obj2 = p2;` to copy [struct.gravity](https://github.com/marcobambini/gravity/blob/fd28a73/test/unittest/struct.gravity).
- Struct copies are incomplete: call arguments are not copied. The author's comment says he skips the overhead "because it should be a type based decision" [gravity_codegen.c L1581-1583](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_codegen.c#L1581-L1583).
- Enum: `enum state { nothing, active, inactive, undetermined = 666, error }`; `var a = state.active; // a = 1` [enum.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/enum.md). Values are Int, Float, String or Bool literals. There is no `case` keyword and no payload [gravity_parser.c L1420-1605](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_parser.c#L1420-L1605).
- **Conflict:** enum.md shows `enum mixed` with String, Float, Int and Bool values, but the parser rejects a value whose type differs from the first one [gravity_parser.c L1551-1561](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_parser.c#L1551-L1561).

**Control flow**
- `if` and `switch` require parentheses but not braces: `if (n<2) return n;` [func.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/func.md), [gravity_parser.c L2177-2209](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_parser.c#L2177-L2209). Swift's `if x < 2 {` is therefore not valid Gravity.
- `switch` falls through as in C. In the official test `case 3: value = "3"; case 4: value = "4"; break;` must give "4" for 3; one switch also mixes Int and String cases [flow_switch.gravity](https://github.com/marcobambini/gravity/blob/fd28a73/test/unittest/flow_switch.gravity). A `case` takes a single expression [gravity_parser.c L2153-2175](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_parser.c#L2153-L2175).
- Loops: `while (i < 50000) { i += 1; }`, `repeat { i += 1; } while (i < 50000);`, `for (var i in 0...40) { count += i; }`, and `4.loop({System.print("Hello World");});` [loop.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/loop.md).
- The loop variable must be a `var` declaration or an existing local [gravity_semacheck2.c L669-700](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_semacheck2.c#L669-L700). Swift's normal `for i in 0...3` is rejected when `i` is undeclared.

**Literals, strings, collections**
- Strings take single or double quotes and have integer indexing, including negative: `a[6]`, `a[-7]`. Interpolation is the same as in Swift: `"You have \(amount) \(fruit)!"` [string.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/string.md). Unicode escapes have no braces (`\u` plus 4 hex digits) [gravity_parser.c L724-878](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_parser.c#L724-L878).
- Numbers: `0xFF`, `0O7777`, `0B0101` [int.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/int.md). The scanner has no rule for `1_000` [gravity_lexer.c L273-348](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_lexer.c#L273-L348).
- Ranges: `var a = 1...3; var b = 1..<3;`, `a.count` [range.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/range.md). `4...0` counts down [loop.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/loop.md).
- Lists: `[1, 2, "Hello", 3.1415, true]`; `names[-1]; // "Max"`; `list[30] = 22;` grows a 5-element list to 31 [list.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/list.md). Maps: `["Mark":1, "Andrew":2]`, empty `[:]` [map.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/map.md).

**Null, equality, conversion**
- `null` and `undefined` replace optionals. Messages to null are silently ignored by default (`GRAVITY_NULL_SILENT 1`) [gravity_value.h L81-90](https://github.com/marcobambini/gravity/blob/fd28a73/src/shared/gravity_value.h#L81-L90).
- `==` converts at run time: `1 == "1"` is true, `1 === '1'` is false [operators.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/operators.md). `is` walks the superclass chain [gravity_core.c L609-620](https://github.com/marcobambini/gravity/blob/fd28a73/src/runtime/gravity_core.c#L609-L620).
- Int plus Float gives Float, and null counts as 0 in arithmetic [gravity_vmmacros.h L209-223](https://github.com/marcobambini/gravity/blob/fd28a73/src/runtime/gravity_vmmacros.h#L209-L223). Int overflow wraps [gravity_value.h L196](https://github.com/marcobambini/gravity/blob/fd28a73/src/shared/gravity_value.h#L196).

**Errors, modules, access, properties, operators**
- There is no `throw`, `try` or `catch` keyword [gravity_token.c](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_token.c). Runtime errors go to the host's `error_callback` [gravity_delegate.h](https://github.com/marcobambini/gravity/blob/fd28a73/src/shared/gravity_delegate.h); inside scripts there are `Fiber.abort` and `fiber.try()` [gravity_core.c L3601-3609](https://github.com/marcobambini/gravity/blob/fd28a73/src/runtime/gravity_core.c#L3601-L3609).
- Files are combined with `#include "adder.gravity"`; `import` is described as still in development [syntax.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/syntax.md). **Conflict:** the README lists modules as a feature, but the parser reports "Module declarations not yet supported." [gravity_parser.c L1607-1646](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_parser.c#L1607-L1646).
- Access words are `private`, `internal`, `public`; storage words are `static`, `extern`, `lazy` [gravity_token.c](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_token.c). A leading underscore makes a name private by default [gravity_parser.c L345-374](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_parser.c#L345-L374). Host-supplied names need `extern var Foo;` [extending.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/extending.md).
- Computed property: `var a { set {_a = value * 100;} get {return _a/2;} };`. The implicit setter argument is `value` (Swift: `newValue`), and write-only properties are allowed [class.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/class.md).
- Operators are instance methods: `func + (v) { if (v is Int) return Vector(x+v, y+v, z+v); ... }` [README](https://github.com/marcobambini/gravity/blob/fd28a73/README.md).

**Semicolons and newlines**
- Semicolons are completely optional [syntax.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/syntax.md), [gravity_parser.c L256-264](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_parser.c#L256-L264).
- Newlines have no meaning. The token record has a line number but no "starts a line" or "preceded by space" flag [gravity_token.h L100-110](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_token.h#L100-L110).
- The operator precedence table is commented "as defined in Swift" [gravity_parser.c L50-66](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_parser.c#L50-L66).

### Inferences
- Gravity never aimed at Swift compatibility. Its docs say work began a year before Apple announced Swift [syntax.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/syntax.md), so the likeness is partly coincidence.
- Reassigning a `const` is very probably accepted, because nothing after the parser looks at the token.
- `var a = 1 var b = 2` on one line should parse, and a line starting with `(` or `-` should continue the previous expression, because the parser has no newline rule.

### Gaps
- Not executed in Gravity: `const` reassignment, the `enum mixed` example, and `5.loop() { ... }` from [int.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/int.md), which the postfix parser does not seem to accept (loop.md uses `4.loop({...})`).
- controlflow.md shows only `if`/`else`; switch rules come from the parser and the test file.

## 2. Where exactly does Gravity code stop being valid Swift?

### Takeaway
Of 61 checked constructs, 18 compile unchanged as Swift and one more does in part (hex literals only). Eight of those 18 differ in type, checking or run-time behaviour (rows 4, 14, 17, 18, 29, 36, 37, 39), and that is the more dangerous group. Every function with parameters, every constructor and enum, computed properties and the documented `for (var i in ...)` form fail.

### Cited Findings
The Gravity column is quoted from the linked official page unless marked "own line". Swift messages are from `swiftc` 5.9.2.

| # | Feature | Gravity | Valid Swift for the same result | Does the Gravity line compile as Swift? |
|---|---|---|---|---|
| 1 | Variable with value | `var a = 50;` ([operators](https://github.com/marcobambini/gravity/blob/fd28a73/docs/operators.md)) | `var a = 50` | **Yes** |
| 2 | Variable without value | `var a;` = null ([null](https://github.com/marcobambini/gravity/blob/fd28a73/docs/null.md)) | `var a: Int? = nil` | No: type annotation missing in pattern |
| 3 | Constant | `const PI = 3.14;` (own line) | `let pi = 3.14` | No: cannot find 'const' in scope |
| 4 | Type annotation | `var s:String = "Hello World"; var n:Int = 100;` ([types](https://github.com/marcobambini/gravity/blob/fd28a73/docs/types.md)) | same | **Yes**, but Gravity does not check it |
| 5 | Function, untyped | `func sum(a, b) { return a + b; }` ([func](https://github.com/marcobambini/gravity/blob/fd28a73/docs/func.md)) | `func sum(_ a: Int, _ b: Int) -> Int { return a + b }` | No: unnamed parameters must be written with the empty name '_' |
| 6 | Function, annotated | `func sum (a:Int, b: Int) { return a + b; }` ([types](https://github.com/marcobambini/gravity/blob/fd28a73/docs/types.md)) | as row 5 | No: unexpected non-void return value in void function (no `->`) |
| 7 | Call | `sum(10,20);` ([func](https://github.com/marcobambini/gravity/blob/fd28a73/docs/func.md)) | `sum(a: 10, b: 20)`, or unlabelled only if declared with `_` | No for a normal declaration: missing argument labels 'a:b:' in call |
| 8 | Missing or extra arguments | `sum();`, `_args[i]` ([func](https://github.com/marcobambini/gravity/blob/fd28a73/docs/func.md)) | default values, or `_ args: Int...` | No: missing arguments for parameters |
| 9 | Constructor, defaults | `func init (a = 0, b = 0, c = 0) {` ([README](https://github.com/marcobambini/gravity/blob/fd28a73/README.md)) | `init(_ a: Int = 0, _ b: Int = 0, _ c: Int = 0) {` | No: keyword 'init' cannot be used as an identifier here |
| 10 | Closure with parameter | `return func(b) { return a + b; }` ([closure](https://github.com/marcobambini/gravity/blob/fd28a73/docs/closure.md)) | `return { b in return a + b }` | No: expected identifier in function declaration |
| 11 | Closure, no parameter | `var closure = { ... }` ([fiber](https://github.com/marcobambini/gravity/blob/fd28a73/docs/fiber.md)) | `let closure = { print("1") }` | **Yes** (the form) |
| 12 | Closure as argument | `numbers.map(func(num) { return num*num })` ([list](https://github.com/marcobambini/gravity/blob/fd28a73/docs/list.md)) | `numbers.map { num in return num * num }` | No: expected identifier in function declaration |
| 13 | Class | `class Rectangle { var width; ... func init(w, h) {...} }` ([syntax](https://github.com/marcobambini/gravity/blob/fd28a73/docs/syntax.md)) | `struct Rectangle { var width: Int; ... init(_ w: Int, _ h: Int) {...} }` | No: 'init' after `func`, types missing |
| 14 | Inheritance | `class Owl : Bird {` ([class](https://github.com/marcobambini/gravity/blob/fd28a73/docs/class.md)) | outside the target language | **Yes**, but redefined methods need `override` |
| 15 | Struct | `struct P2 { var x = 0; ... func init (a, b) {...} func sum() { return x + y; } }` ([test](https://github.com/marcobambini/gravity/blob/fd28a73/test/unittest/struct.gravity)) | `struct P2 { var x = 0; ... init(_ a: Int, _ b: Int) {...}; func sum() -> Int { return x + y } }` | No: same reasons as 6 and 9 |
| 16 | Enum | `enum state { nothing, active, inactive, undetermined = 666, error }` ([enum](https://github.com/marcobambini/gravity/blob/fd28a73/docs/enum.md)) | `enum State: Int { case nothing, active, inactive, undetermined = 666, error }` | No: enums must not contain stored properties |
| 17 | Enum value | `var a = state.active; // a = 1` ([enum](https://github.com/marcobambini/gravity/blob/fd28a73/docs/enum.md)) | `let a = State.active.rawValue` | **Yes**, but `a` has the enum type, not Int |
| 18 | switch | `case 3: value = "3"; case 4: value = "4"; break;` ([test](https://github.com/marcobambini/gravity/blob/fd28a73/test/unittest/flow_switch.gravity)) | add `fallthrough` after `value = "3"` | **Yes, different result**: Gravity "4", Swift "3" |
| 19 | switch over mixed types | `case 4: ... case "str2":` ([test](https://github.com/marcobambini/gravity/blob/fd28a73/test/unittest/flow_switch.gravity)) | enum with payload | No: pattern of type 'String' cannot match values of type 'Int' |
| 20 | switch without default | `switch (x) { case 0: break; }` (own line) | add `default:` or cover all cases | No: switch must be exhaustive |
| 21 | if without braces | `if (n<2) return n;` ([func](https://github.com/marcobambini/gravity/blob/fd28a73/docs/func.md)) | `if n < 2 { return n }` | No: expected '{' after 'if' condition |
| 22 | if / else if | `if (counter <= 10) {...} else if (counter <= 20) {...} else {...}` ([controlflow](https://github.com/marcobambini/gravity/blob/fd28a73/docs/controlflow.md)) | same; parentheses optional | **Yes** |
| 23 | Truthiness | `if (!a) a = 30;` ([func](https://github.com/marcobambini/gravity/blob/fd28a73/docs/func.md)) | `if a == nil { a = 30 }` | No: type 'Int' cannot be used as a boolean |
| 24 | while | `while (i < 50000) { i += 1; }` ([loop](https://github.com/marcobambini/gravity/blob/fd28a73/docs/loop.md)) | same | **Yes** |
| 25 | repeat | `repeat { i += 1; } while (i < 50000);` ([loop](https://github.com/marcobambini/gravity/blob/fd28a73/docs/loop.md)) | same | **Yes** |
| 26 | for | `for (var i in 0...40) { count += i; }` ([loop](https://github.com/marcobambini/gravity/blob/fd28a73/docs/loop.md)) | `for i in 0...40 { count += i }` | No: expected pattern. `for var i in 0...40 {}` is accepted by both |
| 27 | Loop method | `4.loop({System.print("Hello World");});` ([loop](https://github.com/marcobambini/gravity/blob/fd28a73/docs/loop.md)) | `for _ in 0..<4 { print("Hello World") }` | No: value of type 'Int' has no member 'loop' |
| 28 | Range | `var a = 1...3; var b = 1..<3; var n1 = a.count;` ([range](https://github.com/marcobambini/gravity/blob/fd28a73/docs/range.md)) | same | **Yes** |
| 29 | Descending range | `var target = 4...0;` ([loop](https://github.com/marcobambini/gravity/blob/fd28a73/docs/loop.md)) | `(0...4).reversed()` | **Yes, but stops at run time** |
| 30 | String quotes | `var b = 'Hello World';` ([string](https://github.com/marcobambini/gravity/blob/fd28a73/docs/string.md)) | `var b = "Hello World"` | No: single-quoted string literal found |
| 31 | Interpolation | `"You have \(amount) \(fruit)!"` ([string](https://github.com/marcobambini/gravity/blob/fd28a73/docs/string.md)) | same | **Yes** |
| 32 | String + number | `"Hello World " + value` ([loop](https://github.com/marcobambini/gravity/blob/fd28a73/docs/loop.md)) | `"Hello World \(value)"` | No: '+' cannot be applied to 'String' and 'Int' |
| 33 | String length, index | `b.length`, `a[6]` ([string](https://github.com/marcobambini/gravity/blob/fd28a73/docs/string.md)) | `b.count`; `String.Index` | No: cannot subscript String with an Int |
| 34 | Mixed list | `var r = [1, 2, "Hello", 3.1415, true];` ([list](https://github.com/marcobambini/gravity/blob/fd28a73/docs/list.md)) | `let r: [Any] = [...]` | No: heterogeneous collection literal |
| 35 | Uniform list | `var names = ["Mark", "Andrew", ...];` ([list](https://github.com/marcobambini/gravity/blob/fd28a73/docs/list.md)) | same | **Yes** |
| 36 | Negative index | `names[-1]; // "Max"` ([list](https://github.com/marcobambini/gravity/blob/fd28a73/docs/list.md)) | `names[names.count - 1]` | **Yes, but stops at run time** |
| 37 | Write past the end | `list[30] = 22;` ([list](https://github.com/marcobambini/gravity/blob/fd28a73/docs/list.md)) | none; `append` adds one element at the end | **Yes, but stops at run time** |
| 38 | List methods | `list.push(100); list.pop();` ([list](https://github.com/marcobambini/gravity/blob/fd28a73/docs/list.md)) | `list.append(100)`, `list.removeLast()` | No: no member 'push' |
| 39 | Map | `["Mark":1, "Andrew":2]` ([map](https://github.com/marcobambini/gravity/blob/fd28a73/docs/map.md)) | same | **Yes**, but a lookup is `Int?` in Swift |
| 40 | Empty map | `var map = [:];` ([map](https://github.com/marcobambini/gravity/blob/fd28a73/docs/map.md)) | `var map: [String: Int] = [:]` | No: empty collection literal requires an explicit type |
| 41 | Null | `return null;` ([README](https://github.com/marcobambini/gravity/blob/fd28a73/README.md)) | `return nil` with an optional return type | No: cannot find 'null' in scope |
| 42 | Type test | `1 is Int` ([operators](https://github.com/marcobambini/gravity/blob/fd28a73/docs/operators.md)) | same | **Yes** (warning: always true) |
| 43 | Converting equality | `1 == "1"` is true ([operators](https://github.com/marcobambini/gravity/blob/fd28a73/docs/operators.md)) | none; convert explicitly | No: '==' cannot be applied to 'Int' and 'String' |
| 44 | Identity | `1 === 1` ([operators](https://github.com/marcobambini/gravity/blob/fd28a73/docs/operators.md)) | `1 == 1` | No: `===` needs class instances |
| 45 | Logic | `1 && 0`; `c == "a" or c == "e"` ([operators](https://github.com/marcobambini/gravity/blob/fd28a73/docs/operators.md), [loop](https://github.com/marcobambini/gravity/blob/fd28a73/docs/loop.md)) | `c == "a" \|\| c == "e"` on Bool | No: integers are not Bool; no `or` operator |
| 46 | Int + Float | `a + b` with 1 and 2.5 (own line) | `Double(a) + b` | No: '+' cannot be applied to 'Int' and 'Double' |
| 47 | Number prefixes | `0xFF`, `0O7777`, `0B0101` ([int](https://github.com/marcobambini/gravity/blob/fd28a73/docs/int.md)) | `0xFF`, `0o7777`, `0b0101` | Hex **yes**; capital O and B no |
| 48 | Operator overload | `func + (v) {...}` in a class ([README](https://github.com/marcobambini/gravity/blob/fd28a73/README.md)) | `static func + (a: Vector, v: Vector) -> Vector {...}` | No: operator '+' must be 'static' |
| 49 | Computed property | `var a { set {_a = value * 100;} get {return _a/2;} };` ([class](https://github.com/marcobambini/gravity/blob/fd28a73/docs/class.md)) | `var a: Int { get { return _a / 2 } set { _a = newValue * 100 } }` | No: explicit type required; no `value` |
| 50 | Write-only property | `var b { set (newb) {...} };` ([class](https://github.com/marcobambini/gravity/blob/fd28a73/docs/class.md)) | a method | No: a setter needs a getter |
| 51 | Static variable | `static var population = 60656000;` ([class](https://github.com/marcobambini/gravity/blob/fd28a73/docs/class.md)) | `static let population = 60656000` | **Yes** in Swift 5 mode; see Inferences for Swift 6 |
| 52 | Static method | `static func density() { return population/area; }` ([class](https://github.com/marcobambini/gravity/blob/fd28a73/docs/class.md)) | add `-> Int` | No: non-void return in void function |
| 53 | Private property | `private var _value;` ([class](https://github.com/marcobambini/gravity/blob/fd28a73/docs/class.md)) | `private var value: String` | No: type annotation missing |
| 54 | Destructor | `func deinit() {...}` ([class](https://github.com/marcobambini/gravity/blob/fd28a73/docs/class.md)) | `deinit {...}` (classes only) | No: keyword 'deinit' cannot be used as an identifier here |
| 55 | String conversion | `func String() { return "[\(x),\(y),\(z)]"; }` ([README](https://github.com/marcobambini/gravity/blob/fd28a73/README.md)) | `var description: String { return "[\(x),\(y),\(z)]" }` | No: non-void return in void function |
| 56 | Host-supplied name | `extern var Foo;` ([extending](https://github.com/marcobambini/gravity/blob/fd28a73/docs/extending.md)) | none; needs a real Swift declaration | No: cannot find 'extern' in scope |
| 57 | Include | `#include "adder.gravity"` ([syntax](https://github.com/marcobambini/gravity/blob/fd28a73/docs/syntax.md)) | none; files of a module see each other | No: no macro named 'include' |
| 58 | Fiber | `Fiber.create({...})`, `Fiber.yield()` ([fiber](https://github.com/marcobambini/gravity/blob/fd28a73/docs/fiber.md)) | no direct equivalent | No: cannot find 'Fiber' in scope |
| 59 | Program entry | `func main() {... return a + b; }` ([func](https://github.com/marcobambini/gravity/blob/fd28a73/docs/func.md)) | top-level code | No: non-void return; Swift also never calls `main()` by itself |
| 60 | Print | `System.print("Hello World!")` ([quickstart](https://github.com/marcobambini/gravity/blob/fd28a73/docs/quickstart.md)) | `print("Hello World!")` | No: cannot find 'System' in scope |
| 61 | Two statements on a line | `var a = 1 var b = 2` (own line) | newline or `;` between them | No: consecutive statements must be separated by ';' |

**Same text, different behaviour** (Swift column executed; Gravity column from the sources above)

| Construct | Gravity | Swift |
|---|---|---|
| `case 3:` without `break` | continues into `case 4` | leaves the switch |
| `4...0` | counts down | fatal error: Range requires lowerBound <= upperBound |
| `names[-1]`, `list[30] = 22` | last item; list grows | fatal error: Index out of range |
| `Int.max + 1` | wraps | stops the program |
| `f` then a new line starting with `(3)` | one call (inferred from the parser) | two statements |
| struct passed to a function | not copied (author's comment) | copied; the parameter is a constant |
| `names["Mark"]` | the value, or null | `Int?`, must be unwrapped |
| type annotation | ignored | enforced |

### Inferences
- A strict-subset language must decide the second table exactly as Swift does. A test that compiles the same file with both compilers and compares the output would catch these cases; a syntax test alone would not.
- `static var` and global `var` are a trap. The proposal requires each global or static variable to be isolated to a global actor, or to be immutable and `Sendable`, under strict concurrency checking [SE-0412](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0412-strict-concurrency-for-global-variables.md). A script with a mutable `static var` that compiles in Swift 5 mode may fail in Swift 6 mode, so the subset should state which language mode it targets.
- Precedence alone is not enough: Swift rejects `1 < 2 < 3` because comparison is non-associative (checked with swiftc). Whether Gravity accepts it was not checked.

### Gaps
- Only Swift 5.9.2 was available locally. Nothing was compiled in Swift 6 language mode.
- The Gravity lines were not run in Gravity.

## 3. How is Gravity implemented?

### Takeaway
Gravity is a compact C99 system: a Pratt parser, two semantic passes, an intermediate code and an optimizer feed a register VM with 32-bit instructions and computed-goto dispatch. Its costs come from dynamic typing: 16-byte tagged values, name-based member access and a stop-the-world mark-and-sweep collector.

### Cited Findings
- **Pipeline.** Lexer and Pratt parser to AST; pass 1 gathers non-local declarations; pass 2 resolves locals and upvalues; then intermediate code, optimizer and register bytecode [gravity_compiler.c L148-198](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_compiler.c#L148-L198), [ARCHITECTURE.md](https://github.com/marcobambini/gravity/blob/fd28a73/ARCHITECTURE.md).
- **VM type.** Register-based, according to the opcode header [gravity_opcodes.h L58](https://github.com/marcobambini/gravity/blob/fd28a73/src/shared/gravity_opcodes.h#L58) and the [docs cover page](https://github.com/marcobambini/gravity/blob/fd28a73/docs/_coverpage.md). **Conflict:** the README project tree says "Stack-based VM". ARCHITECTURE.md explains both words: register bytecode whose register windows lie on a growable stack.
- **Instruction width.** 32 bits: 6-bit opcode, 8-bit A, 8-bit B, 8 or 10-bit C or constant; 26-bit jumps; 17-bit immediates plus a sign bit [gravity_opcodes.h](https://github.com/marcobambini/gravity/blob/fd28a73/src/shared/gravity_opcodes.h). Limits: 256 registers, 200 locals, 200 upvalues, 768 instance variables [gravity_value.h L122-127](https://github.com/marcobambini/gravity/blob/fd28a73/src/shared/gravity_value.h#L122-L127).
- **Opcode count.** The header comment and ARCHITECTURE.md say 56. The enum has 57 entries by my count, 5 of them reserved [gravity_opcodes.h L55-138](https://github.com/marcobambini/gravity/blob/fd28a73/src/shared/gravity_opcodes.h#L55-L138). `SWITCH` is an unimplemented stub [gravity_vm.c L1361-1365](https://github.com/marcobambini/gravity/blob/fd28a73/src/runtime/gravity_vm.c#L1361-L1365), so source-level switches become a chain of compares [gravity_codegen.c L458-524](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_codegen.c#L458-L524). That leaves 51 working opcodes.
- **Dispatch.** Computed goto on GCC and Clang, `switch` on MSVC: `goto *dispatchTable[op = (opcode_t)OPCODE_GET_OPCODE(inst)];` [gravity_vmmacros.h L122-153](https://github.com/marcobambini/gravity/blob/fd28a73/src/runtime/gravity_vmmacros.h#L122-L153). A compare followed by `JUMPF` runs as one step [ARCHITECTURE.md](https://github.com/marcobambini/gravity/blob/fd28a73/ARCHITECTURE.md).
- **Value.** 16 bytes: `typedef struct { gravity_class_t *isa; union { gravity_int_t n; gravity_float_t f; gravity_object_t *p; }; } gravity_value_t;` [gravity_value.h L213-220](https://github.com/marcobambini/gravity/blob/fd28a73/src/shared/gravity_value.h#L213-L220). The author notes that 8-byte NaN tagging "would mean nearly double performance" [L37](https://github.com/marcobambini/gravity/blob/fd28a73/src/shared/gravity_value.h#L37); that is his estimate, with no measurement given.
- **Arithmetic.** Each `ADD` tests both operands' class pointers for Int, Float, null and String before computing [gravity_vmmacros.h L209-223](https://github.com/marcobambini/gravity/blob/fd28a73/src/runtime/gravity_vmmacros.h#L209-L223).
- **Member access.** `LOAD` looks up a closure through the target's class and calls it with the member name as key [gravity_vm.c L455-513](https://github.com/marcobambini/gravity/blob/fd28a73/src/runtime/gravity_vm.c#L455-L513). `for` calls `iterate` and `next` methods dynamically [gravity_codegen.c L653-796](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_codegen.c#L653-L796).
- **Garbage collector.** Tri-colour mark-and-sweep, full stop-the-world run, starting at 5 MB [gravity_vm.c L2251-2353](https://github.com/marcobambini/gravity/blob/fd28a73/src/runtime/gravity_vm.c#L2251-L2353), [gravity_value.h L137-139](https://github.com/marcobambini/gravity/blob/fd28a73/src/shared/gravity_value.h#L137-L139). It is switched off while C code runs [gravity_vmmacros.h L43-77](https://github.com/marcobambini/gravity/blob/fd28a73/src/runtime/gravity_vmmacros.h#L43-L77).
- **Closures and fibers.** Lua-style open and closed upvalues with a `CLOSE` opcode; each fiber has its own stack and call frames [ARCHITECTURE.md](https://github.com/marcobambini/gravity/blob/fd28a73/ARCHITECTURE.md). The README credits Lua for closures and Wren for fibers, upvalues and parts of the collector [README](https://github.com/marcobambini/gravity/blob/fd28a73/README.md).
- **Struct values.** Heap instances with a flag; the `CHECK` opcode tests the flag at run time and clones the object [gravity_vm.c L1493-1504](https://github.com/marcobambini/gravity/blob/fd28a73/src/runtime/gravity_vm.c#L1493-L1504).
- **Compiled form.** JSON: one object per function, the bytecode as a string of hex digits (8 per instruction) and line numbers likewise [gravity_value.c L733-816](https://github.com/marcobambini/gravity/blob/fd28a73/src/shared/gravity_value.c#L733-L816), [L868-922](https://github.com/marcobambini/gravity/blob/fd28a73/src/shared/gravity_value.c#L868-L922). Commands: `./gravity -c file.gravity` and `./gravity -x gravity.g` [README](https://github.com/marcobambini/gravity/blob/fd28a73/README.md). The loader checks the JSON structure, not the instructions [gravity_vm.c L2071-2159](https://github.com/marcobambini/gravity/blob/fd28a73/src/runtime/gravity_vm.c#L2071-L2159).
- **Size claims.** README: VM about 6.5K lines, compiler about 10K, shared code about 4.7K; compiler plus VM add less than 200 KB on 64-bit [README](https://github.com/marcobambini/gravity/blob/fd28a73/README.md). My count for `src/`: 28,153 lines, 23,139 of them non-blank.
- **Dependencies and standard.** C99, standard library only [README](https://github.com/marcobambini/gravity/blob/fd28a73/README.md); built with `-std=gnu99` [ARCHITECTURE.md](https://github.com/marcobambini/gravity/blob/fd28a73/ARCHITECTURE.md). Fiber stacks grow from 4 KB to at most 16 MB [gravity_value.h L134-135](https://github.com/marcobambini/gravity/blob/fd28a73/src/shared/gravity_value.h#L134-L135).

### Inferences
- **Collector threshold looks wrong.** The code computes `memallocated + (memallocated * gcratio / 100)` [gravity_vm.c L2336](https://github.com/marcobambini/gravity/blob/fd28a73/src/runtime/gravity_vm.c#L2336), while the default ratio is `0.5` with the comment "50%" [gravity_value.h L139](https://github.com/marcobambini/gravity/blob/fd28a73/src/shared/gravity_value.h#L139). That gives a margin of 0.5 %, not 50 %, so a program with a live heap above 5 MB would collect far too often. This is from reading, not measurement.
- **Several VMs in one process share state.** Core classes are global ("All VM shares the same foundation classes" [gravity_value.h L222](https://github.com/marcobambini/gravity/blob/fd28a73/src/shared/gravity_value.h#L222)) and the operator cache is static [gravity_vm.c L31-33](https://github.com/marcobambini/gravity/blob/fd28a73/src/runtime/gravity_vm.c#L31-L33). Running VMs on several threads looks unsafe without extra locking.
- There is no JIT in the source tree. The design is a pure interpreter, which suits platforms that forbid run-time code generation.

### Gaps
- Real binary size, memory use and collector pauses were not measured.
- ARCHITECTURE.md says null has `isa = NULL`, but the macros use the Null class. The document is not fully in step with the code.

## 4. How does a host embed Gravity and expose native code?

### Takeaway
The host API is small, but each native function needs a hand-written C wrapper with manual argument checks. The only zero-glue route in the main repository is an Objective-C sample bridge built on runtime reflection. A third-party fork has a Swift binding where a macro generates the glue.

### Cited Findings
- **Running a script from C:** `gravity_compiler_create(&delegate)`, `gravity_compiler_run(...)`, `gravity_vm_new(&delegate)`, `gravity_compiler_transfer(compiler, vm)`, `gravity_compiler_free(compiler)`, `gravity_vm_runmain(vm, closure)`, `gravity_vm_result(vm)` [embedding.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/embedding.md). Calling one script function uses `gravity_vm_getvalue` and `gravity_vm_runclosure` (same page).
- **Calling C from a script:** one wrapper per function, plus class creation, binding and registration. The docs example leaves the checks out ("SKIPPED") [extending.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/extending.md):

```c
static bool sum (gravity_vm *vm, gravity_value_t *args, uint16_t nargs, uint32_t rindex) {
    // SKIPPED: check nargs (must be 3 because arg[0] is self)
    gravity_value_t v1 = GET_VALUE(1);
    gravity_value_t v2 = GET_VALUE(2);
    // SKIPPED: check that both v1 and v2 are int numbers
    RETURN_VALUE(VALUE_FROM_INT(v1.n + v2.n), rindex);
}
gravity_class_t *c = gravity_class_new_pair (vm, "Foo", NULL, 0, 0);
gravity_class_bind(c, "sum", NEW_CLOSURE_VALUE(sum));
gravity_vm_setvalue(vm, "Foo", VALUE_FROM_OBJECT(c));
```

- The script must also declare the name: `extern var Foo;` [extending.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/extending.md).
- **Delegate:** one struct with 10 general callbacks (errors, log, file loading, file names, unit tests and so on) and 12 bridge callbacks (init, get, set, execute, mark, string, equals, clone, size, free and so on) [gravity_delegate.h](https://github.com/marcobambini/gravity/blob/fd28a73/src/shared/gravity_delegate.h).
- **Objective-C bridge:** a sample that scans a class with `objc/runtime.h`. The script writes `Alert = ObjC.register("NSAlert")` and then uses methods and properties directly. The README says languages without reflection need header extraction or a list made by hand [binding/README.md](https://github.com/marcobambini/gravity/blob/fd28a73/binding/README.md). Calls go through a cached `NSInvocation` with per-argument type conversion [gravity_objc.m L1475-1580](https://github.com/marcobambini/gravity/blob/fd28a73/binding/GravityObjC/ObjC/gravity_objc.m#L1475-L1580).
- **Swift:** no Swift bridge in the main repository. The fork AdaEngine/gravity-lang (MIT, 1 star, last commits 2026-10-01) has one:
  - `@GSExportable` on a Swift class or struct generates `container.bind(...)` lines for its non-private properties, methods and initialisers [GSExportableMacro.swift](https://github.com/AdaEngine/gravity-lang/blob/master/binding/GravitySwiftMacros/GSExportableMacro.swift).
  - The host calls `vm.bindClass(with: SwiftObject.self)`, `vm.setValue(SwiftObject(), forKey: "sw")` and `vm.execute(binary)` [main.swift](https://github.com/AdaEngine/gravity-lang/blob/master/examples/GravitySwiftExample/main.swift).
  - It targets iOS 16+ and macOS 12+ and depends on swift-syntax [Package.swift](https://github.com/AdaEngine/gravity-lang/blob/master/Package.swift).
- **Ahead-of-time compilation in the same fork:** an experimental backend emits C11 from the checked AST. The generated library needs no Gravity VM, and the docs show an iOS target. Closures, inheritance, maps, string interpolation and concatenation, default arguments and `repeat` are not supported yet [AOT.md](https://github.com/AdaEngine/gravity-lang/blob/master/docs/AOT.md). The emitter is small: `gravity_aot.c` has 531 lines and `gravity_aot_metadata.c` 205 (my count).

### Inferences
- For a language that calls Foundation, both models are useful: reflection covers only Objective-C classes, while Swift structs and free functions need generated wrappers. The fork's macro shows generation at build time works, but it needs access to the Swift source, so it cannot be applied to Foundation's own types directly.
- `NSInvocation` with conversion per argument is a slow path. Typed direct thunks would be the better fit for a statically typed VM.
- The fork's C backend is a real example of the "same front end, second back end" idea, with about 800 lines for a limited subset.

### Gaps
- The fork was only read, not built. Its quality, stability and use in the AdaEngine product were not checked.
- No page states whether the Objective-C sample is used in production.

## 5. What performance data exists?

### Takeaway
No published benchmark was found, neither by the maintainer nor by a third party. Any statement on Gravity's speed relative to Lua or others is unsupported.

### Cited Findings
- Issue 201 (2018-01-07) asked for benchmarks. The maintainer answered on 2018-01-17 that Gravity should be fast, that there was no official benchmark suite, and that a third party (not named) had run tests [issue 201](https://github.com/marcobambini/gravity/issues/201).
- In March 2017 he wrote that the VM's performance is always compared with the Lua VM, but gave no numbers [issue 48](https://github.com/marcobambini/gravity/issues/48).
- A Hacker News reader asked the same question when Gravity was announced in 2017 [comment 13803879](https://news.ycombinator.com/item?id=13803879).

### Inferences
- The design choices with a known effect on speed (16-byte values, type checks on each arithmetic instruction, member access by name, chained compares for `switch`) all follow from dynamic typing. A typed VM can avoid them, so Gravity's speed would not predict the new VM's speed in either direction.

### Gaps
- No numbers, no date, no test machine. A fair comparison would need own measurements.

## 6. How healthy is the project?

### Takeaway
Gravity is alive again but fragile: one maintainer, a 4.5-year gap between releases, a 2026 burst driven mostly by security fixes, and new memory-safety reports still open. Its original product, Creo, is gone.

### Cited Findings
- **Licence:** MIT [LICENSE](https://github.com/marcobambini/gravity/blob/fd28a73/LICENSE). Details are in section 7.
- **Popularity:** about 4,600 stars and 240 forks; created 2017-02-24; not archived [repository](https://github.com/marcobambini/gravity).
- **Releases:** 0.9.9 on 2026-10-11, 0.9.8 on 2026-08-05, 0.9.7 and 0.9.6 on 2026-04-14, 0.9.5 on 2026-02-23, 0.9.0 on 2026-01-24; before that 0.8.5 on 2021-07-22 [releases](https://github.com/marcobambini/gravity/releases). **Conflict:** CHANGELOG.md dates 0.9.5 "2024", 0.9.0 "2023" and 0.8.5 "2022" [CHANGELOG.md](https://github.com/marcobambini/gravity/blob/fd28a73/CHANGELOG.md).
- **Commits:** last one 2026-11-16 (docs fix) [commits](https://github.com/marcobambini/gravity/commits/master/). In four years only 16 commits: 4 in 2022, 8 in 2023 (all on one day), 2 in 2024, 2 in 2025 (GitHub commit pages filtered by year). Almost all recent commits are by the maintainer.
- **Issues:** about 40 open. "2023 roadmap?" (2023-05-15) has no maintainer answer [issue 408](https://github.com/marcobambini/gravity/issues/408). On the collector being disabled during native calls he answered that it is a deliberate choice to trust user code for performance [issue 387](https://github.com/marcobambini/gravity/issues/387).
- **Open security reports, filed about 2026-12-24:** heap out-of-bounds read in `string_loadat` [issue 470](https://github.com/marcobambini/gravity/issues/470); 8,192-byte heap write through a duplicate `nivar` key in the bytecode JSON [issue 469](https://github.com/marcobambini/gravity/issues/469), with an unmerged fix [PR 471](https://github.com/marcobambini/gravity/pull/471).
- **CVEs:** 12 found. The newest, CVE-2026-40504 (2026-04-16, CVSS 3.1 score 9.8), is a heap overflow triggered by a script with many string literals, fixed in 0.9.6 [CVE record](https://cveawg.mitre.org/api/cve/CVE-2026-40504). Five from 2021 affect versions up to 0.8.1, for example [CVE-2021-32281](https://cveawg.mitre.org/api/cve/CVE-2021-32281); six date from 2017-2018, for example [CVE-2017-1000437](https://cveawg.mitre.org/api/cve/CVE-2017-1000437).
- **Quality work in 2026:** version 0.9.8 fixed many loader and compiler crashes found by outside fuzzing and added sanitizer CI and a malformed-bytecode test suite; 0.9.9 fixed three more memory-safety bugs reachable from scripts [CHANGELOG.md](https://github.com/marcobambini/gravity/blob/fd28a73/CHANGELOG.md).
- **Users:** the README names Creo and the Untold game engine [README](https://github.com/marcobambini/gravity/blob/fd28a73/README.md). Creo's site says the company was acquired and that Creo can no longer be downloaded [creolabs.com](https://creolabs.com). The Untold Engine page now describes its own scripting system and does not mention Gravity [UntoldEngine](https://github.com/untoldengine/UntoldEngine). AdaEngine maintains the fork described in section 4.
- **Reception:** commenters criticised null for uninitialised variables [2020](https://news.ycombinator.com/item?id=23467956), dynamic typing and brace-less bodies [2018](https://news.ycombinator.com/item?id=17373885), and doubted that it looks like Swift at all [2017](https://news.ycombinator.com/item?id=13804158).

### Inferences
- Depending on Gravity as a library would mean relying on one person and on C code that still yields memory bugs under fuzzing. Using it as a model carries no such risk.
- The loader bugs show that untrusted bytecode is a separate attack surface. A new VM needs a bytecode verifier, or must load only bytecode it compiled or signed itself.

### Gaps
- Not verified: who acquired Creolabs, whether Untold Engine ever shipped with Gravity, and the 15 or so older open issues on the second page.
- The changelog says the 0.9.9 bugs are tracked as GitHub advisories, but the public advisories page showed none.

## 7. Which parts of Gravity's C source could be reused directly?

### Takeaway
Very little: about 6 % of `src/` could be taken as is (dynamic-array macros and the JSON parser), about 20 % only after real changes (lexer, AST, symbol table, declaration pass, intermediate code, hash table, helpers), and about 74 % not at all. Everything built on dynamic values, run-time lookup and classes is unusable for a statically typed VM. The code is MIT-licensed, except the JSON parser, which is BSD 2-clause.

### Cited Findings
Line counts are "lines (lines of code)" as GitHub displays them. Four files were compared with GitHub's own display and matched; the rest were counted the same way from the raw files. Verdicts are my judgement against the stated target: strict static typing, untagged 64-bit registers, inline value structs, enums with payloads, optionals, reference-counted copy-on-write collections.

| File(s) | What it does | Lines (loc) | Reuse | Why |
|---|---|---|---|---|
| [gravity_lexer.c/.h](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_lexer.c) | Tokens, nested comments, shebang, positions | 696 (578) + 62 (48) | After changes | Independent of the value type. Needs "starts a line" and "space before/after" flags for Swift's statement and operator rules, plus `1_000`, `\u{...}`, `"""`; must drop `'...'`, `0O`, `0B` |
| [gravity_token.c/.h](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_token.c) | Token and keyword table | 388 (334) + 148 (132) | After changes | Add `let`, `nil`, `init`, `->`, `?`, `!`, `??`; remove `const`, `extern`, `null`, `undefined`, `and`, `or`, `not` |
| [gravity_parser.c/.h](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_parser.c) | Pratt parser, declarations, statements | 2,724 (2,202) + 39 (30) | Not reusable | The grammar lacks labels, return types, optionals, payloads, patterns, `{ x in }` and the newline rule. Only the Pratt rule-table technique carries over |
| [gravity_ast.c/.h](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_ast.c) | Node types, constructors, free | 782 (650) + 338 (291) | After changes | Nodes hold an annotation string but no resolved type. Needs a type per expression and nodes for optionals, patterns and payload enums |
| [gravity_visitor.c/.h](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_visitor.c) | Tree walker with callbacks | 65 (53) + 57 (46) | After changes | Generic; extend for new nodes |
| [gravity_symboltable.c/.h](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_symboltable.c) | Scope stack of hash tables | 191 (152) + 44 (36) | After changes | Good shape, but wraps nodes in `gravity_value_t` and has no type namespace |
| [gravity_semacheck1.c/.h](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_semacheck1.c) | Pass 1: gathers file-level declarations | 240 (192) + 62 (47) | After changes | Lets functions refer to later ones; must also collect types and signatures |
| [gravity_semacheck2.c/.h](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_semacheck2.c) | Pass 2: names, upvalues, class rules | 1,275 (1,042) + 88 (72) | Not reusable | No type checking at all; a type checker is new work |
| [gravity_ircode.c/.h](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_ircode.c) | Instruction list, labels, 256-register bitmask allocator | 659 (553) + 126 (111) | After changes | Independent of the value type. Needs typed opcodes and structs that occupy several registers |
| [gravity_optimizer.c/.h](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_optimizer.c) | Constant folding, dead code, register encoding | 577 (489) + 17 (13) | Not reusable | Tied to Gravity's opcodes and to wrapping, untyped arithmetic |
| [gravity_codegen.c/.h](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_codegen.c) | AST to intermediate code | 2,193 (1,805) + 18 (14) | Not reusable | Emits access by name, dynamic `iterate`/`next`, run-time struct cloning, class setup |
| [gravity_compiler.c/.h](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_compiler.c), debug_macros.h | Pipeline driver | 221 (181) + 38 (30) + 126 (107) | Not reusable | Glue; the order of passes is the useful part |
| [gravity_vm.c/.h](https://github.com/marcobambini/gravity/blob/fd28a73/src/runtime/gravity_vm.c), [gravity_vmmacros.h](https://github.com/marcobambini/gravity/blob/fd28a73/src/runtime/gravity_vmmacros.h) | Interpreter, calls, bytecode loader, collector | 2,447 (1,992) + 93 (79) + 344 (298) | Not reusable | Every handler works on tagged values. Ideas only: dispatch macro, register windows, stack growth, compare-and-jump fusion |
| Garbage collector (inside gravity_vm.c, from [L2161](https://github.com/marcobambini/gravity/blob/fd28a73/src/runtime/gravity_vm.c#L2161)) | Mark-and-sweep | about 290 | Not reusable | The target counts references. Only the marking idea matters, if closures or host objects can form cycles |
| [gravity_value.c/.h](https://github.com/marcobambini/gravity/blob/fd28a73/src/shared/gravity_value.c) | Value and object model, serialization | 2,558 (2,083) + 603 (517) | Not reusable | This is the dynamic object model itself |
| [gravity_core.c/.h](https://github.com/marcobambini/gravity/blob/fd28a73/src/runtime/gravity_core.c) | Built-in classes, conversions, operators | 3,857 (3,164) + 40 (32) | Not reusable | Dynamic conversions; names and rules differ from Swift's library |
| [gravity_hash.c/.h](https://github.com/marcobambini/gravity/blob/fd28a73/src/shared/gravity_hash.c) | Chained hash table | 518 (432) + 77 (65) | After changes | Keys and values are `gravity_value_t`. Usable for compiler tables; script dictionaries need typed storage, reference count and copy-on-write |
| [gravity_array.h](https://github.com/marcobambini/gravity/blob/fd28a73/src/shared/gravity_array.h) | Dynamic-array macros | 51 (45) | **As is** | Compiler internals only. A failed `realloc` is silently ignored |
| [gravity_memory.c/.h](https://github.com/marcobambini/gravity/blob/fd28a73/src/shared/gravity_memory.c) | Allocation wrappers, leak checker | 368 (308) + 67 (59) | After changes | Counts memory for the collector; compiler sanitizers replace the debug part |
| [gravity_utils.c/.h](https://github.com/marcobambini/gravity/blob/fd28a73/src/utils/gravity_utils.c) | Files, folders, UTF-8, strings, timer | 674 (564) + 71 (61) | After changes | Usable helpers, but several are copied from other sites (see licence below) |
| [gravity_json.c/.h](https://github.com/marcobambini/gravity/blob/fd28a73/src/utils/gravity_json.c) | JSON parser and writer | 1,429 (1,120) + 341 (258) | **As is**, if JSON is needed | Needs only an allocator and one file-write helper. Not advised as a bytecode format |
| gravity_opcodes.h, gravity_macros.h, gravity_delegate.h, gravity_config.h ([folder](https://github.com/marcobambini/gravity/tree/fd28a73/src/shared)) | Opcodes, value macros, callbacks, platform | 233 (208) + 177 (161) + 91 (80) + 47 (38) | Not reusable | Untyped opcodes and value constructors. The delegate struct is a good design model |
| [gravity_debug.c/.h](https://github.com/marcobambini/gravity/blob/fd28a73/src/utils/gravity_debug.c) | Disassembler | 259 (229) + 18 (14) | Not reusable | Bound to the opcode set |
| [Optional modules](https://github.com/marcobambini/gravity/tree/fd28a73/src/optionals): Math | C maths wrappers, random | 1,028 (834) + 21 (16) | Not reusable | Wrappers over tagged values; Swift names (`sqrt`, `Int.random(in:)`) must be used instead |
| Optional: File | File class | 481 (381) + 21 (16) | Not reusable | Same; Foundation's `FileManager` is the target API |
| Optional: JSON | Script-side JSON class | 241 (199) + 21 (16) | Not reusable | Same |
| Optional: ENV, gravity_optionals.h | Environment variables; registration | 176 (139) + 14 (10) + 88 (80) | Not reusable | Same |
| [Command-line tool](https://github.com/marcobambini/gravity/blob/fd28a73/src/cli/gravity.c) | Options, run, compile, test runner | 525 (433) | Not reusable | Short and Gravity-specific; its option set is a fair model |
| [Objective-C bridge](https://github.com/marcobambini/gravity/blob/fd28a73/binding/GravityObjC/ObjC/gravity_objc.m) (outside `src/`) | Class scan, `NSInvocation` calls | 2,190 | Not reusable | Design reference for calling Objective-C classes |

Totals: 28,153 lines in `src/`; as is 1,821 (6.5 %); after changes 5,633 (20.0 %); not reusable 20,699 (73.5 %).

**What static typing makes unusable**
- *Dynamic value tags.* The class pointer in each value and every check on it ([gravity_vmmacros.h L209-223](https://github.com/marcobambini/gravity/blob/fd28a73/src/runtime/gravity_vmmacros.h#L209-L223)). With known types the compiler emits an Int or Double add, and a register needs 8 bytes, not 16.
- *Run-time method lookup.* Operators and members are found through `gravity_class_lookup_closure` ([gravity_vmmacros.h L244](https://github.com/marcobambini/gravity/blob/fd28a73/src/runtime/gravity_vmmacros.h#L244)). In a typed VM a field is an offset and a method a function index, both fixed at compile time.
- *The class model.* Class and metaclass pairs, member hash tables, the superclass chain, run-time `bind`/`unbind` ([class.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/class.md)) and introspection.
- *Dynamic conveniences.* Converting `==`, null arithmetic, `undefined`, `_args`.
- *Collector plumbing.* Mark bits, size and free callbacks on every object.

**Licence**
- The repository licence is **MIT**, "Copyright (c) 2017 Marco Bambini". Its one condition: the copyright notice and the permission notice must be included in all copies or substantial portions. The software comes without warranty [LICENSE](https://github.com/marcobambini/gravity/blob/fd28a73/LICENSE).
- `gravity_json.c` has a different licence, **BSD 2-clause**, by James McLaughlin and others (2012-2014). Source copies must keep the notice, conditions and disclaimer; binary distributions must reproduce them in the documentation or other materials [gravity_json.c L1-29](https://github.com/marcobambini/gravity/blob/fd28a73/src/utils/gravity_json.c#L1-L29).
- 53 of the 57 source files carry the header "CreoLabs. All rights reserved.", which does not match the name in the LICENSE file, for example [gravity_array.h](https://github.com/marcobambini/gravity/blob/fd28a73/src/shared/gravity_array.h).
- `gravity_utils.c` names outside origins for several functions: Stack Overflow, Apple/FreeBSD `strnstr`, creativeandcritical.net, utf8.lua, Wren and the Stanford bit hacks page [gravity_utils.c L383-625](https://github.com/marcobambini/gravity/blob/fd28a73/src/utils/gravity_utils.c#L383-L625). The random generator in the Math module credits Pierre L'Ecuyer [gravity_opt_math.c L808-813](https://github.com/marcobambini/gravity/blob/fd28a73/src/optionals/gravity_opt_math.c#L808-L813).

### Inferences
- In practice, copied code means keeping the file headers, adding the MIT text to the source tree, and showing it in the app's licences screen or a bundled file. MIT asks for no source release and does not affect the licence of the rest of the product. This is a plain reading, not legal advice.
- Using ideas (instruction layout, dispatch pattern, pass order) without copying code should need no notice, though credit is good manners.
- Avoid `gravity_utils.c`: the helpers are easy to rewrite and their origins would each need a licence check.
- The realistic gain is a head start on the front end, not the VM. Adapting the "after changes" files means touching most of them, and the two largest pieces of a typed design (type checker and typed VM) have no counterpart in Gravity.
- If the new compiler is written in Swift rather than C, even the "after changes" group is reference material only.

### Gaps
- No file was compiled or tried in isolation, so "as is" rests on reading the includes and calls.
- Copyright ownership after the sale of Creolabs was not checked. For a large copy, a short confirmation from the maintainer would be sensible.
- The licence terms of the Stack Overflow and other copied snippets were not checked one by one.

## 8. What should a statically typed Swift-subset VM adopt, and what should it avoid?

### Takeaway
Take Gravity's overall architecture and tooling ideas, not its language rules or its runtime. The most useful lessons are the small two-part design (compiler separate from VM), the compact register bytecode, and the evidence of what goes wrong with unchecked bytecode and half-finished value semantics.

### Cited Findings

**Worth adopting**

| Idea | Evidence in Gravity | Use in the new language |
|---|---|---|
| Compiler and VM as separate parts | the front end can be freed after `gravity_compiler_transfer` [embedding.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/embedding.md) | Ship only the VM plus precompiled bytecode when maximum speed or small size matters |
| Pratt parser with Swift's precedence levels | [gravity_parser.c L50-66, L1181-1253](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_parser.c#L1181-L1253) | Same technique, plus associativity and whitespace rules |
| Declarations gathered first | [gravity_semacheck1.c](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_semacheck1.c) | Functions and types may refer to later ones, as in a Swift module |
| 32-bit register instructions, sliding windows | [gravity_opcodes.h](https://github.com/marcobambini/gravity/blob/fd28a73/src/shared/gravity_opcodes.h) | Keep the layout, make opcodes typed |
| Computed goto with `switch` fallback; compare-and-jump fusion | [gravity_vmmacros.h L122-153](https://github.com/marcobambini/gravity/blob/fd28a73/src/runtime/gravity_vmmacros.h#L122-L153) | Direct fit for a C core |
| One delegate struct for host callbacks | [gravity_delegate.h](https://github.com/marcobambini/gravity/blob/fd28a73/src/shared/gravity_delegate.h) | Error, log and file-loading hooks |
| Tests with expected result inside each file, fuzz corpus, sanitizer CI | [flow_switch.gravity](https://github.com/marcobambini/gravity/blob/fd28a73/test/unittest/flow_switch.gravity), [CHANGELOG.md](https://github.com/marcobambini/gravity/blob/fd28a73/CHANGELOG.md) | Start with these, and run each test through `swiftc` as well |
| Generated Swift glue by macro; C backend from the same AST | fork: [GSExportableMacro.swift](https://github.com/AdaEngine/gravity-lang/blob/master/binding/GravitySwiftMacros/GSExportableMacro.swift), [AOT.md](https://github.com/AdaEngine/gravity-lang/blob/master/docs/AOT.md) | Models for host binding and for an optional ahead-of-time path |

**To avoid**

| Problem | Evidence | Better choice |
|---|---|---|
| 16-byte tagged values | [gravity_value.h L213-220](https://github.com/marcobambini/gravity/blob/fd28a73/src/shared/gravity_value.h#L213-L220) | Untagged 64-bit registers |
| Member access and operators by name at run time | [gravity_vm.c L455-513](https://github.com/marcobambini/gravity/blob/fd28a73/src/runtime/gravity_vm.c#L455-L513) | Offsets and function indices |
| Struct copying decided at run time, missing for arguments | [gravity_codegen.c L1581-1583](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_codegen.c#L1581-L1583) | Copy decided by the type checker, inline storage |
| Annotations and `const` accepted but not enforced | [types.md](https://github.com/marcobambini/gravity/blob/fd28a73/docs/types.md) | Reject anything not checked |
| Newlines ignored | [gravity_token.h L100-110](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_token.h#L100-L110) | Swift's newline and operator-spacing rules in the lexer from day one |
| C-style fallthrough, silent null, converting `==`, negative indices, wrapping Int | section 2 | Swift's rules, including run-time stops |
| JSON and hex bytecode without instruction checks | [gravity_vm.c L2071-2159](https://github.com/marcobambini/gravity/blob/fd28a73/src/runtime/gravity_vm.c#L2071-L2159), [issue 469](https://github.com/marcobambini/gravity/issues/469) | Compact binary format, version number, verifier |
| Core classes shared by all VMs | [gravity_value.h L222](https://github.com/marcobambini/gravity/blob/fd28a73/src/shared/gravity_value.h#L222) | All state inside the VM instance |
| Collector off during native calls | [issue 387](https://github.com/marcobambini/gravity/issues/387) | Reference counting with clear ownership at the boundary |
| `switch` as a chain of compares | [gravity_codegen.c L458-524](https://github.com/marcobambini/gravity/blob/fd28a73/src/compiler/gravity_codegen.c#L458-L524) | Jump table for enum and dense Int cases |
| Docs that disagree with the parser | section 1 (mixed enum, modules) | Compile every documentation example in CI |

### Inferences
- The hardest promise, that every accepted script also compiles and behaves the same in Swift, gets no help from Gravity. It depends on the type checker and on testing against the real compiler.
- Gravity's later effort on static typing never landed: the docs promise it and the code for it is commented out. This suggests types must be in the design from the start, since the value format, bytecode and library all depend on them.

### Gaps
- How much faster a typed register VM would be than Gravity is unknown, because no Gravity numbers exist (section 5).
- The choice between C and Swift for the VM core is not answered by this source.
