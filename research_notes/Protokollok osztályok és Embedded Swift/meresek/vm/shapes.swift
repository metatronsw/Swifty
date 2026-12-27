// Ugyanaz a feladat ot nyelvi eszkozzel: 1000 alakzat teruletosszege, sokszor.
protocol Shape { func area() -> Double }

struct Square: Shape { var a: Double; func area() -> Double { a * a } }
struct Rect: Shape { var a: Double; var b: Double; func area() -> Double { a * b } }
struct Circle: Shape { var r: Double; func area() -> Double { 3.0 * r * r } }

class Base { func area() -> Double { 0 } }
final class CSquare: Base { var a: Double; init(_ a: Double) { self.a = a }; override func area() -> Double { a * a } }
final class CRect: Base { var a: Double; var b: Double; init(_ a: Double, _ b: Double) { self.a = a; self.b = b }; override func area() -> Double { a * b } }
final class CCircle: Base { var r: Double; init(_ r: Double) { self.r = r }; override func area() -> Double { 3.0 * r * r } }

enum EShape { case square(Double), rect(Double, Double), circle(Double)
  func area() -> Double { switch self { case .square(let a): return a * a; case .rect(let a, let b): return a * b; case .circle(let r): return 3.0 * r * r } } }

#if !NINCS_ANY
@inline(never) func sumAny(_ n: Int, _ xs: [any Shape]) -> Double { var t = 0.0; for _ in 0..<n { for x in xs { t += x.area() } }; return t }
#endif
@inline(never) func sumClass(_ n: Int, _ xs: [Base]) -> Double { var t = 0.0; for _ in 0..<n { for x in xs { t += x.area() } }; return t }
@inline(never) func sumEnum(_ n: Int, _ xs: [EShape]) -> Double { var t = 0.0; for _ in 0..<n { for x in xs { t += x.area() } }; return t }
@inline(never) func sumGeneric<T: Shape>(_ n: Int, _ xs: [T]) -> Double { var t = 0.0; for _ in 0..<n { for x in xs { t += x.area() } }; return t }

final class Node { let l: Node?; let r: Node?; init(_ l: Node?, _ r: Node?) { self.l = l; self.r = r }
  func check() -> Int { guard let l = l, let r = r else { return 1 }; return 1 + l.check() + r.check() } }
@inline(never) func make(_ d: Int) -> Node { d == 0 ? Node(nil, nil) : Node(make(d - 1), make(d - 1)) }
