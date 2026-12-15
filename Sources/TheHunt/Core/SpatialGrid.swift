/// Hashed uniform grid rebuilt every frame with a counting sort.
/// Queries may visit an item more than once when two cells hash to the same bucket;
/// callers must be idempotent (all damage paths use per-enemy cooldowns or hit lists).
struct SpatialGrid {
    let cellSize: Float
    private static let bits = 12
    private static let tableSize = 1 << bits
    private var starts = [Int32](repeating: 0, count: SpatialGrid.tableSize + 1)
    private var items: [Int32] = []
    private var keys: [Int32] = []

    init(cellSize: Float) { self.cellSize = cellSize }

    @inline(__always) private func cell(_ v: Float) -> Int32 { Int32((v / cellSize).rounded(.down)) }

    @inline(__always) private static func key(_ cx: Int32, _ cy: Int32) -> Int {
        let h = (UInt32(bitPattern: cx) &* 73_856_093) ^ (UInt32(bitPattern: cy) &* 19_349_663)
        return Int(h & UInt32(tableSize - 1))
    }

    mutating func build(_ positions: UnsafeBufferPointer<V2>) {
        let n = positions.count
        keys.removeAll(keepingCapacity: true)
        keys.reserveCapacity(n)
        for i in 0..<(Self.tableSize + 1) { starts[i] = 0 }
        for p in positions {
            let k = Self.key(cell(p.x), cell(p.y))
            keys.append(Int32(k))
            starts[k + 1] += 1
        }
        for i in 0..<Self.tableSize { starts[i + 1] += starts[i] }
        if items.count < n { items = [Int32](repeating: 0, count: n) }
        var cursor = starts
        for i in 0..<n {
            let k = Int(keys[i])
            items[Int(cursor[k])] = Int32(i)
            cursor[k] += 1
        }
    }

    func query(_ center: V2, _ radius: Float, _ body: (Int) -> Void) {
        let x0 = cell(center.x - radius), x1 = cell(center.x + radius)
        let y0 = cell(center.y - radius), y1 = cell(center.y + radius)
        for cy in y0...y1 {
            for cx in x0...x1 {
                let k = Self.key(cx, cy)
                let s = Int(starts[k]), e = Int(starts[k + 1])
                if s == e { continue }
                for i in s..<e { body(Int(items[i])) }
            }
        }
    }
}
