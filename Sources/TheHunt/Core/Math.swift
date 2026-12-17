#if canImport(simd)
import simd
#else
import Foundation
#endif

typealias V2 = SIMD2<Float>
typealias V3 = SIMD3<Float>
typealias V4 = SIMD4<Float>

extension SIMD2 where Scalar == Float {
    var length: Float { simd_length(self) }
    var lengthSq: Float { simd_length_squared(self) }
    var normalized: V2 {
        let l = simd_length(self)
        return l > 1e-6 ? self / l : V2(0, 0)
    }
    var angle: Float { atan2(y, x) }
    static func polar(_ a: Float, _ r: Float = 1) -> V2 { V2(cos(a) * r, sin(a) * r) }
    /// This vector turned by `a` radians (counter-clockwise).
    func rotated(_ a: Float) -> V2 { let c = cos(a), s = sin(a); return V2(x * c - y * s, x * s + y * c) }
    var perp: V2 { V2(-y, x) }
}

@inline(__always) func lerp(_ a: Float, _ b: Float, _ t: Float) -> Float { a + (b - a) * t }
@inline(__always) func clamp01(_ x: Float) -> Float { min(max(x, 0), 1) }

/// Distance from p to segment ab.
@inline(__always) func distToSegment(_ p: V2, _ a: V2, _ b: V2) -> Float {
    let pa = p - a, ba = b - a
    let h = clamp01(simd_dot(pa, ba) / max(simd_dot(ba, ba), 1e-6))
    return simd_length(pa - ba * h)
}

/// SplitMix64: small, fast, deterministic.
struct RNG {
    var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
    mutating func float() -> Float { Float(next() >> 40) / Float(1 << 24) }
    mutating func range(_ a: Float, _ b: Float) -> Float { a + (b - a) * float() }
    mutating func int(_ n: Int) -> Int { n <= 0 ? 0 : Int(next() % UInt64(n)) }
    mutating func chance(_ p: Float) -> Bool { float() < p }
    mutating func direction() -> V2 { V2.polar(range(0, 2 * .pi)) }
    mutating func shuffle<T>(_ a: inout [T]) {
        guard a.count > 1 else { return }
        for i in stride(from: a.count - 1, to: 0, by: -1) {
            a.swapAt(i, int(i + 1))
        }
    }
}

enum Palette {
    static let magenta = V4(1.0, 0.12, 0.78, 1)
    static let hotPink = V4(1.0, 0.35, 0.85, 1)
    static let purple = V4(0.60, 0.25, 1.0, 1)
    static let violet = V4(0.42, 0.18, 0.95, 1)
    static let green = V4(0.22, 1.0, 0.45, 1)
    static let acid = V4(0.55, 1.0, 0.30, 1)
    static let mint = V4(0.45, 1.0, 0.75, 1)
    static let white = V4(1, 1, 1, 1)
}
