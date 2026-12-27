import Foundation

// Egy natív érték a VM rekeszeiben, a saját memóriaelrendezésében.
public protocol SlotValue {}
extension SlotValue {
    static var slots: Int { (MemoryLayout<Self>.size + 7) / 8 }
    static func read(_ p: UnsafeMutableRawPointer) -> Self { p.assumingMemoryBound(to: Self.self).pointee }
    func write(_ p: UnsafeMutableRawPointer) { p.initializeMemory(as: Self.self, to: self) }
}
extension Int: SlotValue {}
extension Double: SlotValue {}
extension Bool: SlotValue {}
extension String: SlotValue {}
extension Date: SlotValue {}

public final class ScriptHost {
    public typealias Entry = (_ args: UnsafeMutableRawPointer, _ result: UnsafeMutableRawPointer) -> Void
    public private(set) var table: [String: Entry] = [:]
    public init() {}

    // Tetszőleges argumentumszám egyetlen függvénnyel
    public func register<each A: SlotValue, R: SlotValue>(_ name: String, _ f: @escaping (repeat each A) -> R) {
        table[name] = { args, result in
            var p = args
            func next<T: SlotValue>(_ t: T.Type) -> T { let v = T.read(p); p += T.slots * 8; return v }
            f(repeat next((each A).self)).write(result)
        }
    }
    // Ugyanaz két argumentumra külön kiírva
    public func register2<A: SlotValue, B: SlotValue, R: SlotValue>(_ name: String, _ f: @escaping (A, B) -> R) {
        table[name] = { args, result in f(A.read(args), B.read(args + A.slots * 8)).write(result) }
    }
    public func registerThunk(_ name: String, _ f: @escaping Entry) { table[name] = f }
}
