// A negy feladat natív Swiftben, C-ben irt VM-en, Swiftben irt VM-en es egy naiv, enum-alapu Swift VM-en.
#if canImport(Darwin)
import Darwin
#endif

// MARK: - Natív Swift (ez egyben a szkript forrasa is lehetne)

struct Particle {
    var x: Double
    var y: Double
    var vx: Double
    var vy: Double
}

@inline(never) func fib(_ n: Int) -> Int {
    if n < 2 { return n }
    return fib(n - 1) + fib(n - 2)
}

@inline(never) func loop(_ n: Int) -> Int {
    var s = 0
    for i in 0..<n {
        if i % 3 == 0 { s += i } else { s -= 1 }
    }
    return s
}

@inline(never) func sieve(_ n: Int, _ flags: inout [Bool]) -> Int {
    var count = 0
    var i = 2
    while i <= n {
        if flags[i] {
            count += 1
            var j = i * i
            while j <= n {
                flags[j] = false
                j += i
            }
        }
        i += 1
    }
    return count
}

func makeParticles() -> [Particle] {
    var ps: [Particle] = []
    for i in 0..<1000 {
        ps.append(Particle(x: Double(i % 100), y: Double(i % 50), vx: Double(i % 7) - 3.0, vy: Double(i % 5) - 2.0))
    }
    return ps
}

@inline(never) func simulate(_ steps: Int, _ ps: inout [Particle]) {
    let dt = 0.01
    for _ in 0..<steps {
        for i in 0..<ps.count {
            ps[i].x += ps[i].vx * dt
            ps[i].y += ps[i].vy * dt
            if ps[i].x < 0.0 || ps[i].x > 100.0 { ps[i].vx = -ps[i].vx }
            if ps[i].y < 0.0 || ps[i].y > 100.0 { ps[i].vy = -ps[i].vy }
        }
    }
}

@inline(never) func countWords(_ n: Int, _ w: [String]) -> Int {
    var counts: [String: Int] = [:]
    for i in 0..<n {
        counts[w[i % 1000], default: 0] += 1
    }
    return counts["word7"]!
}

// MARK: - Swiftben irt VM, ugyanazzal a bajtkoddal, nyers mutatokkal

enum Op: UInt8 {
    case halt, mov, ldi, ldk
    case add, sub, mul, rem
    case lt, le, eq
    case jmp, jf, call, ret
    case aget8, aset8, elem, elemm, fld, fst
    case fadd, fsub, fmul, fneg, flt, or, count
    case addi, subi, remi, jge, jle, jgt, jgei, jnei, incjlt, jz8, fmadd, jflt, jfle
}

typealias Regs = UnsafeMutablePointer<Int64>
struct SwiftFrame { var pc: UnsafePointer<UInt64>; var r: Regs }

@inline(__always) func dbl(_ x: Int64) -> Double { Double(bitPattern: UInt64(bitPattern: x)) }
@inline(__always) func bits(_ x: Double) -> Int64 { Int64(bitPattern: x.bitPattern) }
@inline(__always) func s16(_ x: Int) -> Int { Int(Int16(truncatingIfNeeded: x)) }
@inline(__always) func arr(_ x: Int64) -> UnsafeMutablePointer<ArrObj> {
    UnsafeMutablePointer(bitPattern: Int(x)).unsafelyUnwrapped
}
@inline(__always) func fields(_ x: Int64) -> Regs { Regs(bitPattern: Int(x)).unsafelyUnwrapped }

@inline(never) func trap(_ m: String) -> Never { fatalError(m) }

let frameBase = UnsafeMutablePointer<SwiftFrame>.allocate(capacity: 4096)

@inline(never)
func runSwiftVM(_ p: Program, _ stack: Regs) -> Int64 {
    let code = UnsafeRawPointer(p.code!).assumingMemoryBound(to: UInt64.self)
    let funcs = p.funcs!
    let consts = p.consts
    let base = frameBase
    let limit = base + 4096
    var fp = base
    var pc = code + Int(funcs[0])
    var r = stack
    while true {
        let w = pc.pointee
        pc += 1
        let a = Int(truncatingIfNeeded: (w >> 16) & 0xffff)
        let b = Int(truncatingIfNeeded: (w >> 32) & 0xffff)
        let c = Int(truncatingIfNeeded: w >> 48)
        switch unsafeBitCast(UInt8(truncatingIfNeeded: w), to: Op.self) {
        case .halt: return r[0]
        case .mov: r[a] = r[b]
        case .ldi: r[a] = Int64(Int32(truncatingIfNeeded: w >> 32))
        case .ldk: r[a] = consts.unsafelyUnwrapped[b]
        case .add:
            let (v, o) = r[b].addingReportingOverflow(r[c]); if o { trap("overflow") }; r[a] = v
        case .sub:
            let (v, o) = r[b].subtractingReportingOverflow(r[c]); if o { trap("overflow") }; r[a] = v
        case .mul:
            let (v, o) = r[b].multipliedReportingOverflow(by: r[c]); if o { trap("overflow") }; r[a] = v
        case .rem:
            let x = r[b], y = r[c]
            if (x | y) >> 32 == 0 && y != 0 { r[a] = Int64(UInt32(truncatingIfNeeded: x) % UInt32(truncatingIfNeeded: y)) }
            else if y == 0 || y == -1 { if y == 0 { trap("div0") }; r[a] = 0 } else { r[a] = x % y }
        case .lt: r[a] = r[b] < r[c] ? 1 : 0
        case .le: r[a] = r[b] <= r[c] ? 1 : 0
        case .eq: r[a] = r[b] == r[c] ? 1 : 0
        case .jmp: pc += Int(Int32(truncatingIfNeeded: w >> 32))
        case .jf: if _slowPath(r[a] == 0) { pc += Int(Int32(truncatingIfNeeded: w >> 32)) }
        case .call:
            if fp == limit { trap("stack") }
            fp.pointee = SwiftFrame(pc: pc, r: r); fp += 1
            r += a; pc = code + Int(funcs[b])
        case .ret:
            let v = r[a]; r[0] = v
            if fp == base { return v }
            fp -= 1; pc = fp.pointee.pc; r = fp.pointee.r
        case .aget8:
            let o = arr(r[b]); let ix = UInt64(bitPattern: r[c])
            if ix >= UInt64(bitPattern: o.pointee.count) { trap("index") }
            r[a] = Int64(o.pointee.data[Int(ix)])
        case .aset8:
            let o = arr(r[a]); let ix = UInt64(bitPattern: r[b])
            if o.pointee.rc != 1 { trap("cow") }
            if ix >= UInt64(bitPattern: o.pointee.count) { trap("index") }
            o.pointee.data[Int(ix)] = UInt8(truncatingIfNeeded: r[c])
        case .elem:
            let o = arr(r[b]); let ix = UInt64(bitPattern: r[c])
            if ix >= UInt64(bitPattern: o.pointee.count) { trap("index") }
            r[a] = Int64(Int(bitPattern: o.pointee.data + Int(ix) &* 32))
        case .elemm:
            let o = arr(r[b]); let ix = UInt64(bitPattern: r[c])
            if o.pointee.rc != 1 { trap("cow") }
            if ix >= UInt64(bitPattern: o.pointee.count) { trap("index") }
            r[a] = Int64(Int(bitPattern: o.pointee.data + Int(ix) &* 32))
        case .fld: r[a] = fields(r[b])[c]
        case .fst: fields(r[a])[b] = r[c]
        case .fadd: r[a] = bits(dbl(r[b]) + dbl(r[c]))
        case .fsub: r[a] = bits(dbl(r[b]) - dbl(r[c]))
        case .fmul: r[a] = bits(dbl(r[b]) * dbl(r[c]))
        case .fneg: r[a] = bits(-dbl(r[b]))
        case .flt: r[a] = dbl(r[b]) < dbl(r[c]) ? 1 : 0
        case .or: r[a] = r[b] | r[c]
        case .count: r[a] = arr(r[b]).pointee.count
        case .addi:
            let (v, o) = r[b].addingReportingOverflow(Int64(s16(c))); if o { trap("overflow") }; r[a] = v
        case .subi:
            let (v, o) = r[b].subtractingReportingOverflow(Int64(s16(c))); if o { trap("overflow") }; r[a] = v
        case .remi:
            let x = r[b], y = Int64(s16(c))
            if (x | y) >> 32 == 0 { r[a] = Int64(UInt32(truncatingIfNeeded: x) % UInt32(truncatingIfNeeded: y)) }
            else { r[a] = x % y }
        case .jge: if _slowPath(r[a] >= r[b]) { pc += s16(c) }
        case .jle: if _fastPath(r[a] <= r[b]) { pc += s16(c) }
        case .jgt: if _slowPath(r[a] > r[b]) { pc += s16(c) }
        case .jgei: if _slowPath(r[a] >= Int64(s16(b))) { pc += s16(c) }
        case .jnei: if _slowPath(r[a] != Int64(s16(b))) { pc += s16(c) }
        case .incjlt:
            let v = r[a] &+ 1; r[a] = v
            if _fastPath(v < r[b]) { pc += s16(c) }
        case .jz8:
            let o = arr(r[a]); let ix = UInt64(bitPattern: r[b])
            if ix >= UInt64(bitPattern: o.pointee.count) { trap("index") }
            if o.pointee.data[Int(ix)] == 0 { pc += s16(c) }
        case .fmadd: r[a] = bits(dbl(r[a]) + dbl(r[b]) * dbl(r[c]))
        case .jflt: if dbl(r[a]) < dbl(r[b]) { pc += s16(c) }
        case .jfle: if dbl(r[a]) <= dbl(r[b]) { pc += s16(c) }
        }
    }
}

// MARK: - Naiv Swift VM: enum utasitasok, enum ertekek, Swift-tombok (amit elsore irna az ember)

final class Box { var bytes: [Value]; init(_ b: [Value]) { bytes = b } }

enum Value {
    case int(Int)
    case double(Double)
    case bool(Bool)
    case string(String)
    case array(Box)
}

enum Instr {
    case loadInt(Int, Int)
    case move(Int, Int)
    case add(Int, Int, Int), sub(Int, Int, Int), mul(Int, Int, Int), rem(Int, Int, Int)
    case less(Int, Int, Int), lessEqual(Int, Int, Int), equal(Int, Int, Int)
    case jump(Int)
    case jumpIfFalse(Int, Int)
    case call(Int, Int)
    case ret(Int)
    case arrayGet(Int, Int, Int)
    case arraySet(Int, Int, Int)
}

func asInt(_ v: Value) -> Int { if case .int(let i) = v { return i }; fatalError() }
func asBool(_ v: Value) -> Bool { if case .bool(let b) = v { return b }; fatalError() }

/// Az optimalizalatlan C-bajtkodot alakitja at, igy ugyanaz a program fut.
func toNaive(_ p: Program) -> [Instr] {
    var out: [Instr] = []
    for k in 0..<Int(p.n) {
        let i = p.code![k]
        let a = Int(i.a), b = Int(i.b), c = Int(i.c)
        let wide = Int(Int32(bitPattern: UInt32(i.b) | UInt32(i.c) << 16))
        switch Op(rawValue: UInt8(i.op))! {
        case .ldi: out.append(.loadInt(a, wide))
        case .mov: out.append(.move(a, b))
        case .add: out.append(.add(a, b, c))
        case .sub: out.append(.sub(a, b, c))
        case .mul: out.append(.mul(a, b, c))
        case .rem: out.append(.rem(a, b, c))
        case .lt: out.append(.less(a, b, c))
        case .le: out.append(.lessEqual(a, b, c))
        case .eq: out.append(.equal(a, b, c))
        case .jmp: out.append(.jump(k + 1 + wide))
        case .jf: out.append(.jumpIfFalse(a, k + 1 + wide))
        case .call: out.append(.call(a, b))
        case .ret: out.append(.ret(a))
        case .aget8: out.append(.arrayGet(a, b, c))
        case .aset8: out.append(.arraySet(a, b, c))
        default: fatalError("nincs naiv megfelelo")
        }
    }
    return out
}

final class NaiveVM {
    var registers = [Value](repeating: .int(0), count: 4096)
    var frames: [(pc: Int, base: Int)] = []
    let code: [Instr]
    init(_ code: [Instr]) { self.code = code }

    func run() -> Value {
        var pc = 0
        var base = 0
        frames.removeAll(keepingCapacity: true)
        while true {
            let instr = code[pc]
            pc += 1
            switch instr {
            case .loadInt(let a, let v): registers[base + a] = .int(v)
            case .move(let a, let b): registers[base + a] = registers[base + b]
            case .add(let a, let b, let c): registers[base + a] = .int(asInt(registers[base + b]) + asInt(registers[base + c]))
            case .sub(let a, let b, let c): registers[base + a] = .int(asInt(registers[base + b]) - asInt(registers[base + c]))
            case .mul(let a, let b, let c): registers[base + a] = .int(asInt(registers[base + b]) * asInt(registers[base + c]))
            case .rem(let a, let b, let c): registers[base + a] = .int(asInt(registers[base + b]) % asInt(registers[base + c]))
            case .less(let a, let b, let c): registers[base + a] = .bool(asInt(registers[base + b]) < asInt(registers[base + c]))
            case .lessEqual(let a, let b, let c): registers[base + a] = .bool(asInt(registers[base + b]) <= asInt(registers[base + c]))
            case .equal(let a, let b, let c): registers[base + a] = .bool(asInt(registers[base + b]) == asInt(registers[base + c]))
            case .jump(let t): pc = t
            case .jumpIfFalse(let a, let t): if !asBool(registers[base + a]) { pc = t }
            case .call(let a, _): frames.append((pc, base)); base += a; pc = 0
            case .ret(let a):
                let v = registers[base + a]
                registers[base] = v
                guard let f = frames.popLast() else { return v }
                pc = f.pc; base = f.base
            case .arrayGet(let a, let b, let c):
                guard case .array(let box) = registers[base + b] else { fatalError() }
                registers[base + a] = box.bytes[asInt(registers[base + c])]
            case .arraySet(let a, let b, let c):
                guard case .array(let box) = registers[base + a] else { fatalError() }
                box.bytes[asInt(registers[base + b])] = .bool(asInt(registers[base + c]) != 0)
            }
        }
    }
}

// MARK: - Meres

@inline(never) @_optimize(none) func opaque(_ x: Int) -> Int { x }

func best(_ reps: Int, _ f: () -> (Double, String)) -> (Double, String) {
    var t = Double.infinity
    var res = ""
    for _ in 0..<reps {
        let (d, r) = f()
        if d < t { t = d }
        res = r
    }
    return (t, res)
}
func timed(_ f: () -> String) -> (Double, String) {
    let a = now_seconds()
    let r = f()
    return (now_seconds() - a, r)
}
func report(_ variant: String, _ kernel: String, _ x: (Double, String)) {
    let ms = (x.0 * 100000).rounded() / 100000
    print("\(variant)\t\(kernel)\t\(ms)\t\(x.1)")
}

let stack = Regs.allocate(capacity: 1 << 16)
let reps = 9
let only = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "all"
func want(_ k: String) -> Bool { only == "all" || only == k }

typealias Runner = (Program) -> Int64
let runners: [(String, Runner)] = [
    ("c-goto", { vm_run_goto($0.code, $0.consts, $0.funcs, stack) }),
    ("c-switch", { vm_run_switch($0.code, $0.consts, $0.funcs, stack) }),
    ("swift-vm", { runSwiftVM($0, stack) }),
]

if want("fib") {
    report("native", "fib", best(reps) { let n = opaque(32); return timed { "\(fib(n))" } })
    for o in 0...1 {
        let p = prog_fib(Int32(o))
        for (name, run) in runners {
            report("\(name)-\(o == 0 ? "plain" : "opt")", "fib", best(reps) { stack[0] = 32; return timed { "\(run(p))" } })
        }
    }
}
if want("loop") {
    let n = 20_000_000
    report("native", "loop", best(reps) { let m = opaque(n); return timed { "\(loop(m))" } })
    for o in 0...1 {
        let p = prog_loop(Int32(o))
        for (name, run) in runners {
            report("\(name)-\(o == 0 ? "plain" : "opt")", "loop", best(reps) { stack[0] = Int64(n); return timed { "\(run(p))" } })
        }
    }
}
if want("sieve") {
    let n = 2_000_000
    report("native", "sieve", best(reps) {
        var f = [Bool](repeating: true, count: n + 1)
        return timed { "\(sieve(n, &f))" }
    })
    for o in 0...1 {
        let p = prog_sieve(Int32(o))
        for (name, run) in runners {
            report("\(name)-\(o == 0 ? "plain" : "opt")", "sieve", best(reps) {
                let a = arr_bytes(Int64(n + 1), 1)!
                stack[0] = Int64(n); stack[1] = Int64(Int(bitPattern: a))
                defer { arr_free(a) }
                return timed { "\(run(p))" }
            })
        }
    }
}
if want("particles") {
    let steps = 2000
    func total(_ ps: [Particle]) -> Double { var s = 0.0; for p in ps { s += p.x + p.y }; return s }
    report("native", "particles", best(reps) {
        var ps = makeParticles()
        let (t, _) = timed { simulate(steps, &ps); return "" }
        return (t, "\(total(ps))")
    })
    for o in 0...1 {
        let p = prog_particles(Int32(o))
        for (name, run) in runners {
            report("\(name)-\(o == 0 ? "plain" : "opt")", "particles", best(reps) {
                let a = arr_particles(1000)!
                stack[0] = Int64(steps); stack[1] = Int64(Int(bitPattern: a))
                defer { arr_free(a) }
                let (t, _) = timed { "\(run(p))" }
                var s = 0.0
                let d = UnsafeRawPointer(a.pointee.data!).assumingMemoryBound(to: Double.self)
                for k in 0..<1000 { s += d[k * 4] + d[k * 4 + 1] }
                return (t, "\(s)")
            })
        }
    }
}
if want("words") {
    var w: [String] = []
    for i in 0..<1000 { w.append("word\(i)") }
    report("native", "words", best(3) { timed { "\(countWords(5_000_000, w))" } })
}
if want("naive") {
    let f = NaiveVM(toNaive(prog_fib(0)))
    report("swift-naive", "fib", best(3) { f.registers[0] = .int(32); return timed { "\(asInt(f.run()))" } })
    let l = NaiveVM(toNaive(prog_loop(0)))
    report("swift-naive", "loop", best(2) { l.registers[0] = .int(20_000_000); return timed { "\(asInt(l.run()))" } })
    let s = NaiveVM(toNaive(prog_sieve(0)))
    report("swift-naive", "sieve", best(2) {
        s.registers[0] = .int(2_000_000)
        s.registers[1] = .array(Box([Value](repeating: .bool(true), count: 2_000_001)))
        return timed { "\(asInt(s.run()))" }
    })
}
