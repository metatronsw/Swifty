P={}
P['protocol + default impl']='''protocol S { func a() -> Int; func b() -> Int }
extension S { func b() -> Int { a() + 1 } }
struct X: S { func a() -> Int { 1 } }
func f(_ s: any S) -> Int { s.b() }
public func go() -> Int { f(X()) }'''
P['composition P & Q']='''protocol A { var x: Int { get } }
protocol B { var y: Int { get } }
struct X: A, B { var x = 1; var y = 2 }
func f(_ s: any A & B) -> Int { s.x + s.y }
public func go() -> Int { f(X()) }'''
P['any P array']='''protocol S { func a() -> Int }
struct X: S { func a() -> Int { 1 } }
struct Y: S { var q = (1,2,3,4,5); func a() -> Int { q.4 } }
public func go() -> Int { let l: [any S] = [X(), Y()]; var t = 0; for s in l { t += s.a() }; return t }'''
P['as? concrete type']='''protocol S { func a() -> Int }
struct X: S { func a() -> Int { 1 } }
func f(_ s: any S) -> Int { if let x = s as? X { return x.a() }; return 0 }
public func go() -> Int { f(X()) }'''
P['as? any P']='''protocol S { func a() -> Int }
protocol R { func r() -> Int }
struct X: S, R { func a() -> Int { 1 }; func r() -> Int { 2 } }
func f(_ s: any S) -> Int { if let x = s as? any R { return x.r() }; return 0 }
public func go() -> Int { f(X()) }'''
P['Any + as?']='''public func go() -> Int { let l: [Any] = [1, true, 2.5]; var t = 0; for v in l { if let i = v as? Int { t += i } }; return t }'''
P['any P with associated type']='''protocol Box { associatedtype T; var v: T { get }; func n() -> Int }
struct IB: Box { var v = 3; func n() -> Int { v } }
func f(_ b: any Box) -> Int { b.n() }
public func go() -> Int { f(IB()) }'''
P['open existential into generic']='''protocol S { func a() -> Int }
struct X: S { func a() -> Int { 1 } }
func g<T: S>(_ t: T) -> Int { t.a() }
func f(_ s: any S) -> Int { g(s) }
public func go() -> Int { f(X()) }'''
P['generic requirement via any']='''protocol S { func a<T: BinaryInteger>(_ t: T) -> Int }
struct X: S { func a<T: BinaryInteger>(_ t: T) -> Int { Int(t) } }
func f(_ s: any S) -> Int { s.a(3) }
public func go() -> Int { f(X()) }'''
P['some P param/return']='''protocol S { func a() -> Int }
struct X: S { func a() -> Int { 1 } }
func mk() -> some S { X() }
func f(_ s: some S) -> Int { s.a() }
public func go() -> Int { f(mk()) }'''
P['class inheritance + super']='''class A { func n() -> Int { 1 } }
class B: A { override func n() -> Int { super.n() + 1 } }
func f(_ a: A) -> Int { a.n() }
public func go() -> Int { f(B()) }'''
P['deinit']='''nonisolated(unsafe) var g = 0
final class A { deinit { g += 1 } }
public func go() -> Int { do { _ = A() }; return g }'''
P['class downcast as?']='''class A { func n() -> Int { 1 } }
class B: A { var k = 3 }
func f(_ a: A) -> Int { (a as? B)?.k ?? 0 }
public func go() -> Int { f(B()) }'''
P['weak']='''final class A { var k = 1 }
public func go() -> Int { let a = A(); weak var w = a; return w?.k ?? 0 }'''
P['unowned']='''final class A { var k = 1 }
final class H { unowned let a: A; init(_ a: A) { self.a = a } }
public func go() -> Int { let a = A(); return H(a).a.k }'''
P['unowned(unsafe)']='''final class A { var k = 1 }
final class H { unowned(unsafe) let a: A; init(_ a: A) { self.a = a } }
public func go() -> Int { let a = A(); return withExtendedLifetime(a) { H(a).a.k } }'''
P['generic class']='''class Box<T> { var v: T; init(_ v: T) { self.v = v }; func get() -> T { v } }
public func go() -> Int { Box(4).get() }'''
P['generic class subclassed']='''class Box<T> { var v: T; init(_ v: T) { self.v = v }; func get() -> T { v } }
class IB: Box<Int> { override func get() -> Int { v + 1 } }
func f(_ b: Box<Int>) -> Int { b.get() }
public func go() -> Int { f(IB(4)) }'''
P['non-final generic method']='''class A { func g<T: BinaryInteger>(_ t: T) -> Int { Int(t) } }
class B: A { override func g<T: BinaryInteger>(_ t: T) -> Int { Int(t) + 1 } }
func f(_ a: A) -> Int { a.g(3) }
public func go() -> Int { f(B()) }'''
P['conditional conformance']='''protocol S { func a() -> Int }
struct X: S { func a() -> Int { 1 } }
extension Array: S where Element: S { func a() -> Int { var t = 0; for e in self { t += e.a() }; return t } }
func f<T: S>(_ t: T) -> Int { t.a() }
public func go() -> Int { f([X(), X()]) }'''
P['parameter pack']='''func cnt<each T: BinaryInteger>(_ t: repeat each T) -> Int { var n = 0; repeat (n += Int(each t)); return n }
public func go() -> Int { cnt(1, Int8(2), UInt16(3)) }'''
P['integer generic param']='''struct V<let N: Int> { var a: InlineArray<N, Int> ; func s() -> Int { var t = 0; for i in 0..<N { t += a[i] }; return t } }
public func go() -> Int { V<3>(a: [1,2,3]).s() }'''
P['polymorphic recursion']='''struct W<T> { var v: T }
func d<T>(_ t: T, _ n: Int) -> Int { n == 0 ? 0 : 1 + d(W(v: t), n - 1) }
public func go(_ n: Int) -> Int { d(1, n) }'''
P['typed throws']='''enum E: Error { case x(Int) }
func f(_ n: Int) throws(E) -> Int { if n > 2 { throw .x(n) }; return n }
public func go(_ n: Int) -> Int { do { return try f(n) } catch { switch error { case .x(let k): return k } } }'''
P['untyped throws']='''enum E: Error { case x(Int) }
func f(_ n: Int) throws -> Int { if n > 2 { throw E.x(n) }; return n }
public func go(_ n: Int) -> Int { do { return try f(n) } catch { if let e = error as? E, case .x(let k) = e { return k }; return -1 } }'''
P['noncopyable + deinit']='''nonisolated(unsafe) var g = 0
struct F: ~Copyable { var k: Int; deinit { g += k } ; consuming func close() -> Int { k } }
public func go() -> Int { let f = F(k: 3); return f.close() }'''
P['Span']='''func s(_ a: Span<Int>) -> Int { var t = 0; for i in a.indices { t += a[i] }; return t }
public func go() -> Int { let a = [1,2,3]; return s(a.span) }'''
P['key path read']='''struct A { var k = 1 }
public func go() -> Int { let p = \\A.k; return A()[keyPath: p] }'''
P['key path map']='''struct A { var k = 1 }
public func go() -> Int { [A(), A()].map(\\.k).reduce(0, +) }'''
P['type(of:) / metatype']='''protocol S { static var n: Int { get } }
struct X: S { static let n = 5 }
func f(_ s: any S) -> Int { type(of: s).n }
public func go() -> Int { f(X()) }'''
P['ObjectIdentifier / ===']='''final class A {}
public func go() -> Bool { let a = A(), b = a; return a === b && ObjectIdentifier(a) == ObjectIdentifier(b) }'''
P['print Int/String']='''public func go() { print("a \\(1 + 1) \\(true)") }'''
P['print Double']='''public func go() { print("\\(2.5)") }'''
P['print struct (reflection)']='''struct A { var k = 1 }
public func go() { print(A()) }'''
P['print array']='''public func go() { print([1, 2]) }'''
P['print class instance']='''final class A {}
public func go() { print(A()) }'''
P['Mirror']='''struct A { var k = 1 }
public func go() -> Int { Mirror(reflecting: A()).children.count }'''
P['Codable']='''struct A: Codable { var k = 1 }
public func go() -> Int { A().k }'''
P['Dictionary/Set/String']='''public func go() -> Int { var d: [String: Int] = [:]; d["a", default: 0] += 1; let s: Set<Int> = [1,2]; return d["a"]! + s.count + "abc".count }'''
P['String split/uppercased']='''public func go() -> Int { "a;b;c".split(separator: ";").count + "ab".uppercased().utf8.count }'''
P['Double from text']='''public func go() -> Double { Double("2.5") ?? 0 }'''
P['Regex literal']='''import _StringProcessing
public func go() -> Bool { "ab12".contains(/[0-9]+/) }'''
P['import Foundation (Date)']='''import Foundation
public func go() -> Double { Date(timeIntervalSince1970: 0).timeIntervalSince1970 }'''
P['import FoundationEssentials (Date)']='''import FoundationEssentials
public func go() -> Double { Date(timeIntervalSince1970: 0).timeIntervalSince1970 }'''
P['async/await']='''import _Concurrency
func f() async -> Int { 1 }
public func go() async -> Int { await f() }'''
P['Task + actor']='''import _Concurrency
actor A { var k = 0; func inc() -> Int { k += 1; return k } }
public func go() -> Task<Int, Never> { let a = A(); return Task { await a.inc() } }'''
P['TaskGroup']='''import _Concurrency
public func go() async -> Int { await withTaskGroup(of: Int.self) { g in for i in 0..<3 { g.addTask { i } }; var t = 0; for await v in g { t += v }; return t } }'''
P['@MainActor class']='''import _Concurrency
@MainActor final class M { var k = 0; func up() { k += 1 } }
public func go(_ m: M) async { await m.up() }'''
P['Mutex']='''import Synchronization
public func go() -> Int { let m = Mutex(1); return m.withLock { $0 += 1; return $0 } }'''
P['Atomic']='''import Synchronization
let c = Atomic<Int>(0)
public func go() -> Int { c.add(1, ordering: .relaxed).newValue }'''
P['property wrapper']='''@propertyWrapper struct C { var v = 0; var wrappedValue: Int { get { v } set { v = min(newValue, 9) } } }
struct A { @C var k: Int }
public func go() -> Int { var a = A(); a.k = 20; return a.k }'''
P['result builder']='''@resultBuilder struct B { static func buildBlock(_ x: Int...) -> Int { x.reduce(0, +) } }
func m(@B _ f: () -> Int) -> Int { f() }
public func go() -> Int { m { 1; 2; 3 } }'''
P['indirect enum']='''indirect enum E { case n(Int), add(E, E); var v: Int { switch self { case .n(let k): return k; case .add(let a, let b): return a.v + b.v } } }
public func go() -> Int { E.add(.n(1), .n(2)).v }'''
P['escaping closure capture']='''func mk() -> () -> Int { var n = 0; return { n += 1; return n } }
public func go() -> Int { let f = mk(); _ = f(); return f() }'''
P['lazy var / observers']='''final class A { lazy var k = 3; var o = 0 { didSet { k = o } } }
public func go() -> Int { let a = A(); a.o = 5; return a.k }'''
P['@c export']='''@c public func twice(_ x: Int32) -> Int32 { x * 2 }'''
P['unsafe pointers']='''public func go() -> Int { let p = UnsafeMutablePointer<Int>.allocate(capacity: 2); p.initialize(repeating: 3, count: 2); defer { p.deallocate() }; return p[0] + p[1] }'''
P['AsyncStream']='''import _Concurrency
public func go() async -> Int { let s = AsyncStream<Int> { c in c.yield(1); c.finish() }; var t = 0; for await v in s { t += v }; return t }'''
P['Observation']='''import Observation
@Observable final class A { var k = 0 }
public func go() -> Int { let a = A(); a.k = 2; return a.k }'''
P['zip/sorted/lazy/map']='''public func go() -> Int { zip([3,1,2].sorted(), (1...3).lazy.map { $0 * 2 }).reduce(0) { $0 + $1.0 * $1.1 } }'''
