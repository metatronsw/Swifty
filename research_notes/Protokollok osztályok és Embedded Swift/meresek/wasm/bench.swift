@_extern(c, "opaque") func opaque(_ x: Int) -> Int
@_extern(c, "now_seconds") func now_seconds() -> Double
struct Particle { var x: Double; var y: Double; var vx: Double; var vy: Double }
@inline(never) func fib(_ n: Int) -> Int { if n < 2 { return n }; return fib(n - 1) + fib(n - 2) }
@inline(never) func loop(_ n: Int) -> Int { var s: Int64 = 0; for i in 0..<Int64(n) { if i % 3 == 0 { s += i } else { s -= 1 } }; return Int(truncatingIfNeeded: s) }
@inline(never) func sieve(_ n: Int, _ flags: inout [Bool]) -> Int {
  var count = 0; var i = 2
  while i <= n { if flags[i] { count += 1; if Int64(i) * Int64(i) <= Int64(n) { var j = i * i; while j <= n { flags[j] = false; j += i } } }; i += 1 }
  return count }
func makeParticles() -> [Particle] { var ps: [Particle] = []
  for i in 0..<1000 { ps.append(Particle(x: Double(i % 100), y: Double(i % 50), vx: Double(i % 7) - 3.0, vy: Double(i % 5) - 2.0)) }; return ps }
@inline(never) func simulate(_ steps: Int, _ ps: inout [Particle]) { let dt = 0.01
  for _ in 0..<steps { for i in 0..<ps.count {
    ps[i].x += ps[i].vx * dt; ps[i].y += ps[i].vy * dt
    if ps[i].x < 0.0 || ps[i].x > 100.0 { ps[i].vx = -ps[i].vx }
    if ps[i].y < 0.0 || ps[i].y > 100.0 { ps[i].vy = -ps[i].vy } } } }
let count = 1000, rounds = 600
func shapes<T>(_ mk: (Int, Double, Double) -> T) -> [T] { var seed: UInt32 = 42
  return (0..<count).map { k in seed = seed &* 1103515245 &+ 12345; return mk(Int((seed >> 16) % 3), Double(k % 10 + 1), Double(k % 7 + 1)) } }
#if !NINCS_ANY
func anyShape(_ t: Int, _ x: Double, _ y: Double) -> any Shape { if t == 0 { return Square(a: x) }; if t == 1 { return Rect(a: x, b: y) }; return Circle(r: x) }
#endif
func object(_ t: Int, _ x: Double, _ y: Double) -> Base { if t == 0 { return CSquare(x) }; if t == 1 { return CRect(x, y) }; return CCircle(x) }
func timed(_ name: StaticString, _ scale: Double, _ reps: Int, _ f: () -> Int) {
  var t = 1e9, v = 0
  for _ in 0..<reps { let a = now_seconds(); v = f(); let d = now_seconds() - a; if d < t { t = d } }
  print("wasm\t\(name)\t\(Int(t * scale * 100))\t\(v)") }
@_cdecl("swift_main") public func swiftMain() -> Int32 {
  timed("fib", 1e3, 3) { fib(opaque(32)) }
  timed("loop", 1e3, 3) { loop(opaque(20_000_000)) }
  do { var best = 1e9, v = 0
    for _ in 0..<4 { var f = [Bool](repeating: true, count: 2_000_001); let a = now_seconds(); v = sieve(opaque(2_000_000), &f); let d = now_seconds() - a; if d < best { best = d } }
    print("wasm\tsieve\t\(Int(best * 1e5))\t\(v)") }
  do { var best = 1e9, s = 0.0
    for _ in 0..<3 { var ps = makeParticles(); let a = now_seconds(); simulate(opaque(2000), &ps); let d = now_seconds() - a; if d < best { best = d }; s = 0; for p in ps { s += p.x + p.y } }
    print("wasm\tparticles\t\(Int(best * 1e5))\t\(Int(s))") }
  let per = 1e9 / Double(count * rounds)
  let squares: [Square] = shapes { _, x, _ in Square(a: x) }; let objs = shapes(object)
  let enums: [EShape] = shapes { t, x, y in t == 0 ? .square(x) : t == 1 ? .rect(x, y) : .circle(x) }
  timed("generic", per, 7) { Int(sumGeneric(opaque(rounds), squares)) }
  timed("class", per, 7) { Int(sumClass(opaque(rounds), objs)) }
#if !NINCS_ANY
  let anys = shapes(anyShape); timed("any", per, 7) { Int(sumAny(opaque(rounds), anys)) }
#endif
  timed("enum", per, 7) { Int(sumEnum(opaque(rounds), enums)) }
  timed("trees", 1e9 / Double(65535 * 10), 3) { var t = 0; for _ in 0..<10 { t += make(opaque(15)).check() }; return t }
  return 0 }
