import Darwin
// ---- meres
@inline(never) @_optimize(none) func opaque<T>(_ x: T) -> T { x }
func best(_ reps: Int, _ f: () -> (Double, Double)) -> (Double, Double) {
    var t = Double.infinity, res = 0.0
    for _ in 0..<reps { let (d, v) = f(); if d < t { t = d }; res = v }
    return (t, res)
}
func timed(_ f: () -> Double) -> (Double, Double) { let a = now_seconds(); let v = f(); return (now_seconds() - a, v) }
func report(_ variant: String, _ kernel: String, _ units: Double, _ x: (Double, Double)) {
    print("\(variant)\t\(kernel)\t\((x.0 / units * 1e11).rounded() / 100)\t\(x.1)")
}
sorted_order = CommandLine.arguments.contains("rendezett") ? 1 : 0
let count = 1000, rounds = 3000, reps = 9
let calls = Double(count * rounds)
func shapes<T>(_ mk: (Int, Double, Double) -> T) -> [T] {
    var seed: UInt32 = 42
    return (0..<count).map { k in seed = seed &* 1103515245 &+ 12345; return mk(sorted_order != 0 ? k * 3 / count : Int((seed >> 16) % 3), Double(k % 10 + 1), Double(k % 7 + 1)) }
}
func anyShape(_ t: Int, _ x: Double, _ y: Double) -> any Shape { if t == 0 { return Square(a: x) }; if t == 1 { return Rect(a: x, b: y) }; return Circle(r: x) }
let anys = shapes(anyShape)
func object(_ t: Int, _ x: Double, _ y: Double) -> Base { if t == 0 { return CSquare(x) }; if t == 1 { return CRect(x, y) }; return CCircle(x) }
let objs = shapes(object)
let enums: [EShape] = shapes { t, x, y in t == 0 ? .square(x) : t == 1 ? .rect(x, y) : .circle(x) }
let squares: [Square] = shapes { _, x, _ in Square(a: x) }
report("native", "generic", calls, best(reps) { let n = opaque(rounds); return timed { sumGeneric(n, squares) } })
report("native", "class", calls, best(reps) { let n = opaque(rounds); return timed { sumClass(n, objs) } })
report("native", "any", calls, best(reps) { let n = opaque(rounds); return timed { sumAny(n, anys) } })
report("native", "enum", calls, best(reps) { let n = opaque(rounds); return timed { sumEnum(n, enums) } })
let stack = UnsafeMutablePointer<Int64>.allocate(capacity: 1 << 16)
let kinds: [(Int, String, String)] = [(K_INLINE, "vm-opt", "inline"), (K_DIRECT, "vm-opt", "generic"),
    (K_CLASS, "vm-opt", "class"), (K_CLASS_RC, "vm-rc", "class"), (K_ANY, "vm-opt", "any"),
    (K_ANY_RC, "vm-rc", "any"), (K_ENUM, "vm-opt", "enum")]
for (k, variant, name) in kinds {
    let p = prog_sum(Int32(k)), a = arr_shapes(Int32(k), Int64(count))!
    report(variant, name, calls, best(reps) { stack[0] = Int64(rounds); stack[1] = Int64(Int(bitPattern: a)); return timed { double_of(objvm_run(p.code, p.consts, p.funcs, stack)) } })
    arr_drop(a, Int32(k))
}
if sorted_order != 0 { exit(0) }
let depth = 15, trees = 20
let nodes = Double(((1 << (depth + 1)) - 1) * trees)
report("native", "trees", nodes, best(5) { let d = opaque(depth); return timed { var t = 0; for _ in 0..<trees { t += make(d).check() }; return Double(t) } })
for (variant, rc, fl) in [("vm-opt", 0, 1), ("vm-rc", 1, 1), ("vm-malloc", 0, 0)] {
    use_freelist = Int32(fl)
    let p = prog_trees(Int32(rc))
    report(variant, "trees", nodes, best(5) { stack[0] = Int64(trees); stack[1] = Int64(depth); return timed { Double(objvm_run(p.code, p.consts, p.funcs, stack)) } })
}
