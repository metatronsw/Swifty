import Foundation
import HostLib

@inline(never) func addInts(_ a: Int, _ b: Int) -> Int { a &+ b }
@inline(never) func join(_ a: String, _ b: Int) -> Int { a.utf8.count &+ b }

let host = ScriptHost()
host.register("add/csomag", addInts)
host.register2("add/ket", addInts)
host.registerThunk("add/thunk") { a, r in
    r.storeBytes(of: addInts(a.load(as: Int.self), a.load(fromByteOffset: 8, as: Int.self)), as: Int.self)
}
host.register("join/csomag", join)
host.registerThunk("join/thunk") { a, r in
    r.storeBytes(of: join(a.assumingMemoryBound(to: String.self).pointee, a.load(fromByteOffset: 16, as: Int.self)), as: Int.self)
}
host.register("date/csomag", { (d: Date, t: Double) in d.addingTimeInterval(t) })
host.registerThunk("date/thunk") { a, r in
    r.initializeMemory(as: Date.self, to: a.assumingMemoryBound(to: Date.self).pointee.addingTimeInterval(a.load(fromByteOffset: 8, as: Double.self)))
}

let n = 3_000_000
let regs = UnsafeMutableRawPointer.allocate(byteCount: 64, alignment: 16)
let out = UnsafeMutableRawPointer.allocate(byteCount: 64, alignment: 16)
var sink = 0
func best(_ label: String, _ body: () -> Void) {
    var t = Double.infinity
    for _ in 0..<7 {
        let a = DispatchTime.now().uptimeNanoseconds
        body()
        t = min(t, Double(DispatchTime.now().uptimeNanoseconds - a) / Double(n))
    }
    print(String(format: "%-44@ %7.1f ns", label as NSString, t))
}
best("add: kozvetlen Swift-hivas") { for i in 0..<n { sink &+= addInts(i, 1) } }
for k in ["add/thunk", "add/ket", "add/csomag"] {
    let e = host.table[k]!
    best(k) { for i in 0..<n { regs.storeBytes(of: i, as: Int.self); regs.storeBytes(of: 1, toByteOffset: 8, as: Int.self); e(regs, out); sink &+= out.load(as: Int.self) } }
}
var text = "kortefa es almafa, hosszabb szoveg"
best("join: kozvetlen Swift-hivas") { for i in 0..<n { sink &+= join(text, i) } }
let sregs = UnsafeMutableRawPointer.allocate(byteCount: 64, alignment: 16)
sregs.initializeMemory(as: String.self, to: text)
for k in ["join/thunk", "join/csomag"] {
    let e = host.table[k]!
    best(k) { for i in 0..<n { sregs.storeBytes(of: i, toByteOffset: 16, as: Int.self); e(sregs, out); sink &+= out.load(as: Int.self) } }
}
var d0 = Date(timeIntervalSince1970: 0)
var acc = 0.0
best("date: kozvetlen Foundation-hivas") { for i in 0..<n { acc += d0.addingTimeInterval(Double(i)).timeIntervalSinceReferenceDate } }
let dregs = UnsafeMutableRawPointer.allocate(byteCount: 64, alignment: 16)
dregs.initializeMemory(as: Date.self, to: d0)
for k in ["date/thunk", "date/csomag"] {
    let e = host.table[k]!
    best(k) { for i in 0..<n { dregs.storeBytes(of: Double(i), toByteOffset: 8, as: Double.self); e(dregs, out); acc += out.assumingMemoryBound(to: Date.self).pointee.timeIntervalSinceReferenceDate } }
}
print("ellenorzes:", sink != 0, acc != 0)
