#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

/// 8-bit RGBA colour used by the CPU pixel painter.
struct C8: Equatable {
    var r: UInt8, g: UInt8, b: UInt8, a: UInt8

    init(_ r: Int, _ g: Int, _ b: Int, _ a: Int = 255) {
        self.r = UInt8(max(0, min(255, r)))
        self.g = UInt8(max(0, min(255, g)))
        self.b = UInt8(max(0, min(255, b)))
        self.a = UInt8(max(0, min(255, a)))
    }
    init(_ hex: UInt32, a: Int = 255) {
        self.init(Int((hex >> 16) & 0xFF), Int((hex >> 8) & 0xFF), Int(hex & 0xFF), a)
    }
    static let clear = C8(0, 0, 0, 0)
    static let black = C8(0x141419)

    func shade(_ f: Float) -> C8 {
        C8(Int(Float(r) * f), Int(Float(g) * f), Int(Float(b) * f), Int(a))
    }
    func mix(_ o: C8, _ t: Float) -> C8 {
        C8(Int(Float(r) + (Float(o.r) - Float(r)) * t), Int(Float(g) + (Float(o.g) - Float(g)) * t),
           Int(Float(b) + (Float(o.b) - Float(b)) * t), Int(Float(a) + (Float(o.a) - Float(a)) * t))
    }
    func alpha(_ a: Int) -> C8 { C8(Int(r), Int(g), Int(b), a) }
    var v4: V4 { V4(Float(r), Float(g), Float(b), Float(a)) / 255 }
}

/// A small mutable RGBA image with pixel-art drawing helpers. y grows downward.
final class PixelCanvas {
    let w: Int, h: Int
    var px: [C8]

    init(_ w: Int, _ h: Int) {
        self.w = w; self.h = h
        px = [C8](repeating: .clear, count: w * h)
    }

    @inline(__always) func inside(_ x: Int, _ y: Int) -> Bool { x >= 0 && y >= 0 && x < w && y < h }
    @inline(__always) func get(_ x: Int, _ y: Int) -> C8 { inside(x, y) ? px[y * w + x] : .clear }

    func set(_ x: Int, _ y: Int, _ c: C8) {
        guard inside(x, y), c.a > 0 else { return }
        let i = y * w + x
        if c.a == 255 || px[i].a == 0 { px[i] = c; return }
        let d = px[i]
        let t = Float(c.a) / 255
        px[i] = C8(Int(Float(d.r) + (Float(c.r) - Float(d.r)) * t), Int(Float(d.g) + (Float(c.g) - Float(d.g)) * t),
                   Int(Float(d.b) + (Float(c.b) - Float(d.b)) * t), max(Int(d.a), Int(c.a)))
    }
    func erase(_ x: Int, _ y: Int) { if inside(x, y) { px[y * w + x] = .clear } }

    func rect(_ x: Int, _ y: Int, _ rw: Int, _ rh: Int, _ c: C8) {
        guard rw > 0, rh > 0 else { return }
        for yy in y..<(y + rh) { for xx in x..<(x + rw) { set(xx, yy, c) } }
    }
    /// Rectangle with a 1px highlight on top/left and shadow on bottom/right.
    func shaded(_ x: Int, _ y: Int, _ rw: Int, _ rh: Int, _ c: C8, hi: Float = 1.2, lo: Float = 0.68) {
        rect(x, y, rw, rh, c)
        guard rw > 1, rh > 1 else { return }
        hline(x, x + rw - 1, y, c.shade(hi))
        vline(x, y, y + rh - 1, c.shade(hi * 0.97))
        hline(x, x + rw - 1, y + rh - 1, c.shade(lo))
        vline(x + rw - 1, y + 1, y + rh - 1, c.shade(lo))
    }
    func hline(_ x0: Int, _ x1: Int, _ y: Int, _ c: C8) { for x in min(x0, x1)...max(x0, x1) { set(x, y, c) } }
    func vline(_ x: Int, _ y0: Int, _ y1: Int, _ c: C8) { for y in min(y0, y1)...max(y0, y1) { set(x, y, c) } }
    func line(_ x0: Int, _ y0: Int, _ x1: Int, _ y1: Int, _ c: C8) {
        var x = x0, y = y0
        let dx = abs(x1 - x0), sx = x0 < x1 ? 1 : -1
        let dy = -abs(y1 - y0), sy = y0 < y1 ? 1 : -1
        var err = dx + dy
        while true {
            set(x, y, c)
            if x == x1 && y == y1 { break }
            let e2 = 2 * err
            if e2 >= dy { err += dy; x += sx }
            if e2 <= dx { err += dx; y += sy }
        }
    }
    func disc(_ cx: Float, _ cy: Float, _ r: Float, _ c: C8) {
        ellipse(cx, cy, r, r, c)
    }
    func ellipse(_ cx: Float, _ cy: Float, _ rx: Float, _ ry: Float, _ c: C8) {
        let x0 = Int((cx - rx).rounded(.down)) - 1, x1 = Int((cx + rx).rounded(.up)) + 1
        let y0 = Int((cy - ry).rounded(.down)) - 1, y1 = Int((cy + ry).rounded(.up)) + 1
        for y in y0...y1 {
            for x in x0...x1 {
                let dx = (Float(x) + 0.5 - cx) / rx, dy = (Float(y) + 0.5 - cy) / ry
                if dx * dx + dy * dy <= 1 { set(x, y, c) }
            }
        }
    }
    /// Disc shaded like a sphere lit from the top-left.
    func ball(_ cx: Float, _ cy: Float, _ r: Float, _ c: C8) {
        let x0 = Int(cx - r) - 1, x1 = Int(cx + r) + 1, y0 = Int(cy - r) - 1, y1 = Int(cy + r) + 1
        for y in y0...y1 {
            for x in x0...x1 {
                let dx = (Float(x) + 0.5 - cx) / r, dy = (Float(y) + 0.5 - cy) / r
                let d = dx * dx + dy * dy
                if d > 1 { continue }
                let light = 1.0 - (dx + dy) * 0.25 - d * 0.25
                let f: Float = light > 1.05 ? 1.25 : (light > 0.75 ? 1.0 : 0.72)
                set(x, y, c.shade(f))
            }
        }
    }
    func ring(_ cx: Float, _ cy: Float, _ r: Float, _ thick: Float, _ c: C8) {
        let x0 = Int(cx - r) - 2, x1 = Int(cx + r) + 2, y0 = Int(cy - r) - 2, y1 = Int(cy + r) + 2
        for y in y0...y1 {
            for x in x0...x1 {
                let d = ((Float(x) + 0.5 - cx) * (Float(x) + 0.5 - cx) + (Float(y) + 0.5 - cy) * (Float(y) + 0.5 - cy)).squareRoot()
                if abs(d - r) <= thick * 0.5 { set(x, y, c) }
            }
        }
    }
    /// Per-pixel brightness jitter on opaque pixels.
    func noise(_ x: Int, _ y: Int, _ rw: Int, _ rh: Int, _ amount: Float, _ rng: inout RNG) {
        for yy in y..<(y + rh) {
            for xx in x..<(x + rw) where inside(xx, yy) && px[yy * w + xx].a > 0 {
                px[yy * w + xx] = px[yy * w + xx].shade(1 + (rng.float() * 2 - 1) * amount)
            }
        }
    }
    /// Dark selective outline around opaque pixels (colour taken from the neighbour).
    func outline(_ dark: Float = 0.32) {
        var out = px
        for y in 0..<h {
            for x in 0..<w where px[y * w + x].a == 0 {
                var src: C8? = nil
                for (dx, dy) in [(0, -1), (0, 1), (-1, 0), (1, 0)] {
                    let n = get(x + dx, y + dy)
                    if n.a > 200 { src = n; break }
                }
                if let s = src { out[y * w + x] = s.shade(dark).alpha(255) }
            }
        }
        px = out
    }
    func blit(_ o: PixelCanvas, _ x: Int, _ y: Int, flipX: Bool = false) {
        for yy in 0..<o.h {
            for xx in 0..<o.w {
                let c = o.px[yy * o.w + (flipX ? o.w - 1 - xx : xx)]
                set(x + xx, y + yy, c)
            }
        }
    }
    func copy() -> PixelCanvas {
        let c = PixelCanvas(w, h)
        c.px = px
        return c
    }
}

/// Shelf-packed texture atlas.
final class Atlas {
    let size: Int
    let canvas: PixelCanvas
    private(set) var frames: [(x: Int, y: Int, w: Int, h: Int)] = []
    private var cx = 1, cy = 1, rowH = 0

    init(size: Int) {
        self.size = size
        canvas = PixelCanvas(size, size)
    }

    func add(_ c: PixelCanvas) -> Int {
        if cx + c.w + 1 > size { cx = 1; cy += rowH + 1; rowH = 0 }
        precondition(cy + c.h + 1 <= size, "Atlas full")
        canvas.blit(c, cx, cy)
        frames.append((cx, cy, c.w, c.h))
        cx += c.w + 1
        rowH = max(rowH, c.h)
        return frames.count - 1
    }

    func uv(_ i: Int) -> V4 {
        let f = frames[i]
        let s = Float(size)
        return V4(Float(f.x) / s, Float(f.y) / s, Float(f.x + f.w) / s, Float(f.y + f.h) / s)
    }
    func dims(_ i: Int) -> V2 { V2(Float(frames[i].w), Float(frames[i].h)) }

    #if canImport(CoreGraphics)
    /// CGImage of one frame (for SwiftUI menus).
    func cgImage(_ i: Int) -> CGImage? {
        let f = frames[i]
        var bytes = [UInt8](repeating: 0, count: f.w * f.h * 4)
        for y in 0..<f.h {
            for x in 0..<f.w {
                let c = canvas.get(f.x + x, f.y + y)
                let o = (y * f.w + x) * 4
                bytes[o] = c.r; bytes[o + 1] = c.g; bytes[o + 2] = c.b; bytes[o + 3] = c.a
            }
        }
        let data = Data(bytes) as CFData
        guard let provider = CGDataProvider(data: data) else { return nil }
        return CGImage(width: f.w, height: f.h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: f.w * 4,
                       space: CGColorSpace(name: CGColorSpace.sRGB)!,
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.last.rawValue),
                       provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    }
    #endif
}

extension PixelCanvas {
    /// Cheap volume: light from the top-left, darker toward the bottom-right silhouette edges.
    func autoShade(light: Float = 1.12, dark: Float = 0.8) {
        var out = px
        for y in 0..<h {
            for x in 0..<w {
                let c = px[y * w + x]
                guard c.a > 200 else { continue }
                var f: Float = 1
                if get(x + 1, y).a < 128 { f *= dark }
                if get(x, y + 1).a < 128 { f *= 0.9 }
                if get(x - 1, y).a < 128 { f *= light }
                if get(x, y - 1).a < 128 { f *= 1.06 }
                if f != 1 { out[y * w + x] = c.shade(f) }
            }
        }
        px = out
    }

    /// Rotated 90° clockwise copy.
    func rotated() -> PixelCanvas {
        let o = PixelCanvas(h, w)
        for y in 0..<h { for x in 0..<w { o.px[x * o.w + (h - 1 - y)] = px[y * w + x] } }
        return o
    }

    func flippedX() -> PixelCanvas {
        let o = PixelCanvas(w, h)
        for y in 0..<h { for x in 0..<w { o.px[y * w + (w - 1 - x)] = px[y * w + x] } }
        return o
    }

    /// Fill a horizontal span per row: rows y0...y1, x range from closure.
    func spans(_ y0: Int, _ y1: Int, _ c: C8, _ range: (Int) -> (Int, Int)) {
        for y in y0...y1 {
            let (a, b) = range(y)
            if b >= a { hline(a, b, y, c) }
        }
    }
}
