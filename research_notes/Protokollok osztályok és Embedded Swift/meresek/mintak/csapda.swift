protocol Greeter { func hello() -> String }
extension Greeter {
    func hello() -> String { "alap hello" }
    func bye() -> String { "alap viszlát" }          // nem követelmény
}
struct Robot: Greeter {
    func hello() -> String { "robot hello" }
    func bye() -> String { "robot viszlát" }
}
let r = Robot(); let g: any Greeter = r
print("1 követelmény:", g.hello(), "| csak bővítmény:", g.bye(), "| konkrét:", r.bye())

class Animal: Greeter {}
class Dog: Animal { func hello() -> String { "vau" } }
let d = Dog(); let dg: any Greeter = d
print("2 alosztály:", d.hello(), "| protokollon át:", dg.hello())

final class Res { let n: String; init(_ n: String) { self.n = n }; deinit { print("  deinit", n) } }
func t() { let a = Res("a"); print("3 a használata", a.n); print("  a függvény vége") }
t()
func w() { let a = Res("b"); weak var x = a; print("4 weak él:", x != nil) }
w()
class P0 { init() { print("5", name()) }; func name() -> String { "szülő" } }
class P1: P0 { let s = "gyerek"; override func name() -> String { s } }
_ = P1()
