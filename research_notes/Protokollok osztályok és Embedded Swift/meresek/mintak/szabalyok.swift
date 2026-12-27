final class R { let n: String; init(_ n: String) { self.n = n }; deinit { print("deinit", n) }; func hi() { print("hi", n) } }
@inline(never) func nop(_ x: Int) -> Int { x &+ 1 }
func korai() { let a = R("a"); a.hi(); var s = 0; for i in 0..<3 { s = nop(s + i) }; print("vege", s) }
func gyenge() { let a = R("b"); weak var w = a; print("w", w != nil); let b = R("c"); weak var v = b; _ = v; print("v", v != nil) }
class P { let x: R; init(_ n: String) { x = R(n + ".x") }; deinit { print("deinit P") } }
final class Q: P { let y = R("q.y"); deinit { print("deinit Q") } }
func sorrend() { _ = Q("q") }
class C { var v = 1 { didSet { print("alap didSet") } } }
final class D: C { override var v: Int { didSet { print("al didSet", oldValue) } } }
struct S { var c: C; var k = 1 }
protocol Cnt { var n: Int { get set }; mutating func inc() }
struct V: Cnt { var n = 0; mutating func inc() { n += 1 } }
final class K: Cnt { var n = 0; func inc() { n += 1 } }
protocol Named { var name: String { get } }
protocol Aged { var age: Int { get } }
struct Pers: Named, Aged { var name = "A"; var age = 3 }
func both(_ x: Named & Aged) -> String { x.name + "\(x.age)" }
func ov(_ x: any Named) -> String { "any" }
func ov<T: Named>(_ x: T) -> String { "gen" }
func ov(_ x: Pers) -> String { "konkret" }
korai(); gyenge(); sorrend()
let d = D(); d.v = 5
let s1 = S(c: C()); var s2 = s1; s2.c.v = 9; s2.k = 2; print("struct masolat:", s1.c.v, s1.k)
var a1: any Cnt = V(); var a2 = a1; a2.inc(); print("any struct:", a1.n, a2.n)
a1 = K(); a2 = a1; a2.inc(); print("any class:", a1.n, a2.n)
print(both(Pers()), ov(Pers()), ov(Pers() as any Named))
print(Pers(), K(), (Pers() as Any) is Named)
