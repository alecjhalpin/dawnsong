import Foundation

/// A set of board cells, stored as 128 bits so boards up to 11x11 fit without allocation.
public struct CellSet: Hashable, Sendable {
    public var lo: UInt64
    public var hi: UInt64

    public init(lo: UInt64 = 0, hi: UInt64 = 0) { self.lo = lo; self.hi = hi }
    public init<S: Sequence>(_ cells: S) where S.Element == Int {
        self.init()
        for c in cells { insert(c) }
    }

    public static let empty = CellSet()

    @inline(__always) public var isEmpty: Bool { lo | hi == 0 }
    @inline(__always) public var count: Int { lo.nonzeroBitCount + hi.nonzeroBitCount }
    @inline(__always) public var first: Int? {
        if lo != 0 { return lo.trailingZeroBitCount }
        if hi != 0 { return 64 + hi.trailingZeroBitCount }
        return nil
    }

    @inline(__always) public func contains(_ c: Int) -> Bool {
        c < 64 ? (lo >> UInt64(c)) & 1 == 1 : (hi >> UInt64(c - 64)) & 1 == 1
    }
    @inline(__always) public mutating func insert(_ c: Int) {
        if c < 64 { lo |= 1 << UInt64(c) } else { hi |= 1 << UInt64(c - 64) }
    }
    @inline(__always) public mutating func remove(_ c: Int) {
        if c < 64 { lo &= ~(1 << UInt64(c)) } else { hi &= ~(1 << UInt64(c - 64)) }
    }
    @inline(__always) public func isSubset(of o: CellSet) -> Bool { lo & ~o.lo == 0 && hi & ~o.hi == 0 }

    @inline(__always) public static func & (a: CellSet, b: CellSet) -> CellSet { .init(lo: a.lo & b.lo, hi: a.hi & b.hi) }
    @inline(__always) public static func | (a: CellSet, b: CellSet) -> CellSet { .init(lo: a.lo | b.lo, hi: a.hi | b.hi) }
    @inline(__always) public static func - (a: CellSet, b: CellSet) -> CellSet { .init(lo: a.lo & ~b.lo, hi: a.hi & ~b.hi) }
    @inline(__always) public static func |= (a: inout CellSet, b: CellSet) { a = a | b }
    @inline(__always) public static func -= (a: inout CellSet, b: CellSet) { a = a - b }
    @inline(__always) public static func &= (a: inout CellSet, b: CellSet) { a = a & b }
}

extension CellSet: Sequence {
    public struct Iterator: IteratorProtocol {
        var rest: CellSet
        public mutating func next() -> Int? {
            guard let c = rest.first else { return nil }
            rest.remove(c)
            return c
        }
    }
    public func makeIterator() -> Iterator { Iterator(rest: self) }
}

/// Small deterministic generator, so a seed always produces the same puzzle on every device.
public struct SeededRandom: RandomNumberGenerator, Sendable {
    private var state: UInt64
    public init(seed: UInt64) { state = seed }
    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
    public mutating func below(_ n: Int) -> Int { Int(next() % UInt64(n)) }
    public mutating func chance(_ percent: Int) -> Bool { below(100) < percent }
}
