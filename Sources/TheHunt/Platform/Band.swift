import Foundation

// The band: 80s/90s Japanese jazz-fusion and city pop, played live by the synth.
// Songs are composed once (sections, chord changes, written melodies, a solo per loop), then performed
// step by step on a 16th-note grid: a synthesized drum kit (pre-rendered samples), finger and slap bass,
// a Rhodes-style FM electric piano, brass, strings, a lyricon lead, a sax, DX bells and muted funk guitar.

private let TAU = 2 * Double.pi

// MARK: - Theory

enum ChordQ: Int { case maj7, m7, dom7, m7b5, sus, maj69, dim7 }

struct Chord {
    var root: Int           // semitones above the key
    var q: ChordQ
    init(_ root: Int, _ q: ChordQ) { self.root = root; self.q = q }

    var tones: [Int] {
        switch q {
        case .maj7: [0, 4, 7, 11]
        case .m7: [0, 3, 7, 10]
        case .dom7: [0, 4, 7, 10]
        case .m7b5: [0, 3, 6, 10]
        case .sus: [0, 5, 7, 10]
        case .maj69: [0, 4, 7, 9]
        case .dim7: [0, 3, 6, 9]
        }
    }
    /// Notes that sound good held on a strong beat (chord tones plus the 9th).
    var color: [Int] { q == .dim7 || q == .m7b5 ? tones : tones + [2] }
    /// Rootless keyboard voicing (3rds, 7ths, 9ths, 13ths): the city-pop sound.
    var voicing: [Int] {
        switch q {
        case .maj7: [4, 7, 11, 14]
        case .m7: [3, 7, 10, 14]
        case .dom7: [4, 9, 10, 14]
        case .m7b5: [3, 6, 10, 15]
        case .sus: [5, 10, 14, 19]
        case .maj69: [4, 9, 14, 19]
        case .dim7: [3, 6, 9, 12]
        }
    }
    var scale: [Int] {
        switch q {
        case .maj7, .maj69: [0, 2, 4, 7, 9, 11]
        case .m7: [0, 2, 3, 5, 7, 9, 10]
        case .dom7: [0, 2, 4, 7, 9, 10]
        case .m7b5: [0, 3, 5, 6, 8, 10]
        case .sus: [0, 2, 5, 7, 9, 10]
        case .dim7: [0, 2, 3, 5, 6, 8, 9, 11]
        }
    }
}

enum Instrument: Int { case ep, bass, slap, pop, brass, lead, sax, pad, bell, gtr, piano, sub }

struct MNote {
    var at: Int             // 16th step within the section
    var len: Int            // in 16ths
    var pitch: Int          // MIDI
    var inst: Instrument
    var vol: Double
    var scoop: Double = 0   // semitones to slide up from (sax squeals, lyricon scoops)
}

struct Section {
    enum Kind { case intro, verse, pre, chorus, solo, bridge, outro }
    var kind: Kind
    var bars: [[(Int, Chord)]]
    var notes: [MNote] = []
    var groove = 0, bassPat = 0, comp = 0
    var energy = 0.6
    var transpose = 0
    var kime: [Int] = []            // steps where the whole band hits together
    var fill = 0                    // fill at the end (-1: none)
    var brass = false, guitar = false, pad = false, arp = false
    var bar = 16                    // 16ths per bar: 16 is 4/4, 14 is 7/8, 12 is 6/8 (prog sections)
    // written arrangements (Charts): used instead of the generators when set
    var drums: [DrumBar] = []       // cycled bar by bar
    var drumFill: DrumBar? = nil    // replaces the last bar of every phrase
    var phrase = 8                  // bars per phrase (where the fill goes)
    var bassRiff = ""               // 16 chars per bar, following the chords (see Chart)
    var compRiff = ""               // the piano's comping rhythm, 16 chars
    var crash = true                // a crash on the downbeat
    var steps: Int { bars.count * bar }

    func chord(at step: Int) -> Chord {
        let b = bars[max(0, min(bars.count - 1, step / bar))]
        var c = b[0].1
        for (s, ch) in b where s <= step % bar { c = ch }
        return c
    }
}

/// One written bar of drums: kick, snare and cymbal lanes, 16 characters each (see Band.writtenDrums).
struct DrumBar {
    var k: String, s: String, h: String
    var brk = false                 // the sampled-break kit
}

struct Song {
    var written = false             // a composed chart: never rewrite its solos
    var bpm: Double
    var key: Int            // MIDI tonic in the lead's octave (60...67)
    var shuffle: Double     // how late the odd 16ths fall (0 straight)
    var sections: [Section]
    var loopTo: Int
    var soloSeed: UInt32 = 1
    var craze: Double = 0.3
}

struct Dice {
    var s: UInt32
    init(_ seed: UInt32) { s = seed &* 2_654_435_761 | 1; for _ in 0..<4 { _ = next() } }
    mutating func next() -> Double { s ^= s << 13; s ^= s >> 17; s ^= s << 5; return Double(s) / Double(UInt32.max) }
    mutating func int(_ n: Int) -> Int { min(n - 1, Int(next() * Double(n))) }
    mutating func chance(_ p: Double) -> Bool { next() < p }
    mutating func pick<T>(_ a: [T]) -> T { a[int(a.count)] }
}

// MARK: - Composer

enum Composer {
    typealias Bar = [(Int, Chord)]

    // Chords by function, in a major key.
    static let I = Chord(0, .maj7), I69 = Chord(0, .maj69), I7 = Chord(0, .dom7), ii = Chord(2, .m7), II7 = Chord(2, .dom7)
    static let iii = Chord(4, .m7), III7 = Chord(4, .dom7), IV = Chord(5, .maj7), iv = Chord(5, .m7), V = Chord(7, .dom7)
    static let Vsus = Chord(7, .sus), v = Chord(7, .m7), vi = Chord(9, .m7), VI7 = Chord(9, .dom7), bVI = Chord(8, .maj7)
    static let bVII = Chord(10, .dom7), bIII = Chord(3, .maj7), sharpIVh = Chord(6, .m7b5)

    static func one(_ c: Chord) -> Bar { [(0, c)] }
    static func two(_ a: Chord, _ b: Chord) -> Bar { [(0, a), (8, b)] }

    /// Four-bar progressions.
    static let progs: [[Bar]] = [
        [one(IV), one(III7), one(vi), two(v, I7)],                    // 0: "just the two of us"
        [one(IV), one(V), one(iii), one(vi)],                         // 1: the royal road (J-pop's own)
        [one(IV), one(V), two(iii, VI7), two(ii, V)],                 // 2: royal road with secondary dominants
        [one(ii), one(V), one(I), one(vi)],                           // 3: ii-V-I
        [one(IV), one(iii), one(ii), one(I)],                         // 4: stepping down
        [one(ii), one(iii), one(IV), two(Vsus, V)],                   // 5: climbing
        [one(bVI), one(bVII), one(I69), one(I69)],                    // 6: the lift
        [one(vi), one(vi), one(IV), one(V)],                          // 7: a fusion vamp
        [two(I, vi), two(ii, V), two(iii, VI7), two(ii, V)],          // 8: turnaround
        [one(IV), one(iv), one(iii), one(vi)],                        // 9: the bittersweet minor iv
    ]

    /// Two-bar melody rhythms: (start, length) in 16ths.
    static let cells: [[(Int, Int)]] = [
        [(0, 3), (3, 3), (6, 2), (8, 4), (14, 2), (16, 6), (24, 2), (26, 6)],
        [(2, 2), (4, 2), (6, 2), (8, 6), (16, 2), (18, 2), (20, 4), (26, 6)],
        [(0, 2), (2, 4), (6, 2), (10, 6), (18, 3), (21, 3), (24, 8)],
        [(4, 2), (6, 2), (8, 2), (10, 2), (12, 4), (16, 2), (18, 4), (22, 10)],
        [(0, 6), (6, 2), (8, 2), (10, 4), (14, 2), (16, 4), (22, 2), (24, 8)],
        [(0, 1), (1, 1), (2, 2), (4, 2), (6, 1), (7, 1), (8, 4), (12, 2), (14, 2), (16, 8), (26, 2), (28, 4)],
    ]
    /// Hooks: the same rhythm twice, for choruses.
    static let hooks: [[(Int, Int)]] = [
        [(0, 2), (2, 2), (4, 4), (10, 2), (12, 4), (16, 2), (18, 2), (20, 4), (26, 6)],
        [(2, 2), (4, 2), (6, 6), (14, 2), (16, 2), (18, 2), (20, 4), (24, 2), (26, 6)],
        [(0, 3), (3, 3), (6, 4), (12, 2), (14, 2), (16, 3), (19, 3), (22, 10)],
    ]
    /// Phrase endings: a long last note.
    static let cadences: [[(Int, Int)]] = [
        [(0, 2), (2, 2), (4, 4), (8, 2), (10, 6), (16, 16)],
        [(2, 2), (4, 2), (6, 2), (8, 8), (16, 14)],
        [(0, 4), (4, 2), (6, 2), (8, 2), (10, 2), (12, 4), (16, 12)],
    ]
    static let kimes: [[Int]] = [[0, 3, 6, 10, 12], [0, 2, 3, 6, 8, 11, 14], [0, 6, 8, 10, 12, 13, 14, 15], [0, 3, 6, 9, 12, 14]]

    static func section(_ kind: Section.Kind, _ prog: [Bar], times: Int = 2) -> Section {
        Section(kind: kind, bars: Array(repeating: prog, count: times).flatMap { $0 })
    }

    // MARK: Melody writing

    /// Notes of a chord's scale between lo and hi.
    static func scaleNotes(_ ch: Chord, _ key: Int, _ lo: Int, _ hi: Int) -> [Int] {
        let r = key + ch.root
        return (lo...hi).filter { ch.scale.contains((($0 - r) % 12 + 12) % 12) }
    }
    static func nearest(_ m: Int, in set: [Int], _ key: Int, _ ch: Chord) -> Int {
        let r = key + ch.root
        var best = m, bd = 99
        for d in -7...7 where set.contains(((m + d - r) % 12 + 12) % 12) && abs(d) < bd { bd = abs(d); best = m + d }
        return best
    }

    /// A written line over a section: phrases of two bars, each a rhythm cell; a repeated cell keeps its contour
    /// (so motifs come back, refitted to the new chords). The last phrase lands on the tonic chord.
    static func line(_ sec: Section, key: Int, plan: [[(Int, Int)]], lo: Int, hi: Int, inst: Instrument, vol: Double, dice: inout Dice) -> [MNote] {
        var out: [MNote] = []
        var contours: [Int: [Int]] = [:]
        var prev = (lo + hi) / 2 + dice.int(5) - 2
        let k = key + sec.transpose
        for (p, cell) in plan.enumerated() {
            let id = cell.count * 100 + cell[0].0 * 10 + cell[cell.count - 1].1
            if contours[id] == nil {
                var moves: [Int] = []
                for _ in cell { moves.append(dice.pick([-1, -1, -1, 1, 1, 1, -2, 2, 2, 3, -3, 0])) }
                contours[id] = moves
            }
            let moves = contours[id]!
            for (i, (at, len)) in cell.enumerated() {
                let s = p * 32 + at
                guard s < sec.steps else { continue }
                let ch = sec.chord(at: s)
                let sc = scaleNotes(ch, k, lo - 4, hi + 4)
                var idx = sc.indices.min { abs(sc[$0] - prev) < abs(sc[$1] - prev) } ?? 0
                var mv = moves[i]
                if prev > hi - 3 && mv > 0 { mv = -mv }
                if prev < lo + 3 && mv < 0 { mv = -mv }
                idx = max(0, min(sc.count - 1, idx + mv))
                var m = sc.isEmpty ? prev : sc[idx]
                let strong = at % 4 == 0 || len >= 4
                if strong { m = nearest(m, in: ch.color, k, ch) }
                let last = p == plan.count - 1 && i == cell.count - 1
                if last { m = nearest(m, in: [0, 4, 7], k, ch) }
                while m > hi { m -= 12 }
                while m < lo { m += 12 }
                out.append(MNote(at: s, len: max(1, len - (len > 2 ? 1 : 0)), pitch: m, inst: inst, vol: vol * (strong ? 1 : 0.86),
                                 scoop: len >= 4 && dice.chance(0.3) ? 1 : 0))
                prev = m
            }
        }
        return out
    }

    /// The same notes again, shifted (for doublings).
    static func double(_ ns: [MNote], by: Int, inst: Instrument, vol: Double) -> [MNote] {
        ns.map { var n = $0; n.pitch += by; n.inst = inst; n.vol = vol; n.scoop = 0; return n }
    }

    /// An improvised-sounding solo, written for the whole section: phrases and rests, runs, enclosures,
    /// riffs repeated up the changes, and (when things are crazy) squeals and side-slips.
    static func solo(_ sec: Section, key: Int, craze: Double, insts: [Instrument], dice: inout Dice) -> [MNote] {
        var out: [MNote] = []
        let k = key + sec.transpose
        let lo = key + 7, hi = key + 26
        var s = 0
        var prev = key + 12
        var riff: [(Int, Int)] = []
        while s < sec.steps - 2 {
            let inst = insts[(s / 64) % insts.count]
            let r = dice.next()
            let ch0 = sec.chord(at: s)
            var sc = scaleNotes(ch0, k, lo, hi)
            if sc.isEmpty { sc = [prev] }
            func idx(_ m: Int) -> Int { sc.indices.min { abs(sc[$0] - m) < abs(sc[$1] - m) } ?? 0 }
            if r < 0.24 - craze * 0.08 {
                // a lyrical line: a few longer notes, chord tones on the beat
                var i = idx(prev)
                for n in 0..<(3 + dice.int(3)) {
                    let len = dice.pick([2, 3, 4, 2, 6])
                    guard s < sec.steps else { break }
                    let ch = sec.chord(at: s)
                    i = max(0, min(sc.count - 1, i + dice.pick([-1, 1, 2, -2, 1])))
                    var m = sc[i]
                    if s % 4 == 0 { m = nearest(m, in: ch.color, k, ch) }
                    out.append(MNote(at: s, len: len, pitch: m, inst: inst, vol: 0.9, scoop: n == 0 ? 1 : 0))
                    prev = m; s += len
                }
                s += 2 + dice.int(4)
            } else if r < 0.5 {
                // a run: 16ths up or down the scale (chromatic when things are crazy), landing on a chord tone
                let n = 5 + dice.int(Int(4 + craze * 8))
                let up = prev < (lo + hi) / 2 ? true : (prev > hi - 4 ? false : dice.chance(0.5))
                let chrom = dice.chance(craze * 0.5)
                var i = idx(prev), m = prev
                for _ in 0..<n {
                    guard s < sec.steps else { break }
                    if chrom { m += up ? 1 : -1 } else { i = max(0, min(sc.count - 1, i + (up ? 1 : -1))); m = sc[i] }
                    out.append(MNote(at: s, len: 1, pitch: m, inst: inst, vol: 0.8))
                    s += 1
                }
                if s < sec.steps {
                    let ch = sec.chord(at: s)
                    let land = nearest(m + (up ? 1 : -1), in: ch.tones, k, ch)
                    out.append(MNote(at: s, len: 4, pitch: land, inst: inst, vol: 0.95))
                    prev = land; s += 4
                }
                s += 2 + dice.int(3)
            } else if r < 0.68 {
                // a riff: a short rhythmic motif, repeated and moved to fit the next chord
                if riff.isEmpty || dice.chance(0.4) {
                    riff = []
                    var at = 0
                    for _ in 0..<(3 + dice.int(3)) { let l = dice.pick([1, 2, 2, 3]); riff.append((at, l)); at += l }
                }
                let reps = 2 + dice.int(2)
                var start = idx(prev)
                for _ in 0..<reps {
                    let base = s
                    for (j, (at, l)) in riff.enumerated() {
                        let st = base + at
                        guard st < sec.steps else { break }
                        let ch = sec.chord(at: st)
                        var m = sc[max(0, min(sc.count - 1, start + [0, 1, 2, 1, 0, -1][j % 6]))]
                        if j == 0 { m = nearest(m, in: ch.tones, k, ch) }
                        out.append(MNote(at: st, len: l, pitch: m, inst: inst, vol: j == 0 ? 0.95 : 0.8))
                        prev = m
                    }
                    s = base + (riff.last.map { $0.0 + $0.1 } ?? 4) + 1
                    start = max(0, min(sc.count - 2, start + dice.pick([1, 2, -1])))
                }
                s += 3
            } else if r < 0.8 {
                // an enclosure: above, below, then the target
                let ch = sec.chord(at: s + 2)
                let t = nearest(prev + dice.pick([-3, 2, 4]), in: ch.tones, k, ch)
                for (j, m) in [t + 1, t - 1, t].enumerated() where s + j < sec.steps {
                    out.append(MNote(at: s + j, len: j == 2 ? 6 : 1, pitch: m, inst: inst, vol: 0.9))
                }
                prev = t; s += 8
            } else if r < 0.8 + craze * 0.12 {
                // the squeal: scoop way up and hold it, wobbling
                let ch = sec.chord(at: s)
                let m = nearest(hi + 2, in: ch.color, k, ch)
                out.append(MNote(at: s, len: 6, pitch: m, inst: .sax, vol: 1, scoop: 5))
                prev = m - 5; s += 9
            } else {
                // a side-slip: a little phrase a semitone up, then back in
                var i = idx(prev)
                for j in 0..<4 where s + j * 2 < sec.steps {
                    i = max(0, min(sc.count - 1, i + (j < 2 ? 1 : -1)))
                    out.append(MNote(at: s + j * 2, len: 2, pitch: sc[i] + (j < 2 ? 1 : 0), inst: inst, vol: 0.85))
                }
                prev = sc[i]; s += 10
            }
        }
        return out.filter { $0.at < sec.steps }
    }

    /// A unison line for the band's kime hits: everyone plays the same rhythm, the lead and brass in octaves.
    static func kimeLine(_ sec: Section, key: Int, dice: inout Dice) -> [MNote] {
        var out: [MNote] = []
        let k = key + sec.transpose
        var m = key + 14
        let up = dice.chance(0.5)
        for s in sec.kime {
            let ch = sec.chord(at: s)
            let sc = scaleNotes(ch, k, key + 5, key + 26)
            let i = sc.indices.min { abs(sc[$0] - m) < abs(sc[$1] - m) } ?? 0
            m = sc[max(0, min(sc.count - 1, i + (up ? 1 : -1)))]
            if m > key + 24 || m < key + 6 { m = key + 14 }
            out.append(MNote(at: s, len: 2, pitch: m, inst: .lead, vol: 0.9))
            out.append(MNote(at: s, len: 2, pitch: m - 12, inst: .brass, vol: 0.7))
        }
        return out
    }

    /// A 16th-note arpeggio of the chords (DX bells, or a synth when things get crazy).
    static func arp(_ sec: Section, key: Int, inst: Instrument, every: Int = 2, vol: Double) -> [MNote] {
        var out: [MNote] = []
        for s in stride(from: 0, to: sec.steps, by: every) {
            let ch = sec.chord(at: s)
            let v = ch.voicing.map { key + sec.transpose + ch.root + $0 }
            let up = (s / 16) % 2 == 0
            let seq = up ? v : v.reversed()
            var m = seq[(s / every) % seq.count]
            while m < key + 2 { m += 12 }
            while m > key + 26 { m -= 12 }
            out.append(MNote(at: s, len: every, pitch: m + 12, inst: inst, vol: vol * ((s % 4 == 0) ? 1 : 0.7)))
        }
        return out
    }

    // MARK: Songs

    /// The title theme: written by hand. A late-night drive past the station lights.
    static func title() -> Song {
        let key = 65                                    // F major
        let A: [Bar] = progs[0]                         // Bbmaj7 | A7 | Dm7 | Cm7 F7
        let B: [Bar] = [one(ii), one(Chord(7, .dom7)), one(iii), one(vi), one(ii), one(Chord(7, .sus)), one(I), two(I, III7)]
        // (beat, length in beats, MIDI)
        let a: [(Double, Double, Int)] = [
            (0.5, 0.5, 81), (1, 0.5, 84), (1.5, 1, 86), (2.5, 0.5, 84), (3, 1, 81),
            (4, 0.5, 79), (4.5, 1, 81), (5.5, 0.5, 85), (6, 2, 88),
            (8, 1, 86), (9, 0.5, 84), (9.5, 0.5, 81), (10, 1, 84), (11, 1, 81),
            (12, 0.5, 79), (12.5, 0.5, 75), (13, 1, 79), (14, 0.5, 81), (14.5, 0.5, 84), (15, 1, 87),
            (16.5, 0.5, 81), (17, 0.5, 84), (17.5, 1, 86), (18.5, 0.5, 84), (19, 1, 81),
            (20, 0.5, 79), (20.5, 1, 81), (21.5, 0.5, 85), (22, 2, 88),
            (24, 1, 86), (25, 0.5, 84), (25.5, 0.5, 81), (26, 1, 84), (27, 1, 81),
            (28, 0.5, 79), (28.5, 0.5, 81), (29, 0.5, 84), (29.5, 2.5, 86),
        ]
        let b: [(Double, Double, Int)] = [
            (0, 1, 82), (1, 1, 81), (2, 1, 79), (3, 1, 77),
            (4, 1.5, 76), (5.5, 0.5, 77), (6, 0.5, 79), (6.5, 1.5, 82),
            (8, 1, 84), (9, 1, 79), (10, 2, 81),
            (12, 0.5, 77), (12.5, 0.5, 79), (13, 0.5, 81), (13.5, 0.5, 84), (14, 2, 86),
            (16, 1, 86), (17, 0.5, 84), (17.5, 0.5, 82), (18, 2, 81),
            (20, 0.5, 79), (20.5, 0.5, 82), (21, 0.5, 84), (21.5, 2.5, 88),
            (24, 0.5, 86), (24.5, 0.5, 88), (25, 3, 89),
            (30, 1, 85), (31, 1, 88),
        ]
        func notes(_ m: [(Double, Double, Int)], _ inst: Instrument, _ vol: Double, shift: Int = 0) -> [MNote] {
            m.map { MNote(at: Int(($0.0 * 4).rounded()), len: max(1, Int(($0.1 * 4).rounded()) - ($0.1 >= 1 ? 1 : 0)), pitch: $0.2 + shift, inst: inst, vol: vol, scoop: $0.1 >= 2 ? 1 : 0) }
        }
        var dice = Dice(77)
        var intro = section(.intro, A, times: 1)
        intro.groove = 4; intro.bassPat = 3; intro.comp = 2; intro.energy = 0.4; intro.fill = 0
        intro.notes = notes(Array(a.prefix(9)), .bell, 0.8, shift: 12).filter { $0.at < 32 } + arp(intro, key: key, inst: .bell, every: 2, vol: 0.45).filter { $0.at >= 32 }
        intro.kime = [56, 59, 62]
        var verse = section(.verse, A)
        verse.groove = 6; verse.bassPat = 5; verse.comp = -1; verse.energy = 0.9; verse.fill = 3
        verse.notes = notes(a, .sax, 1) + notes(a, .piano, 0.7, shift: 12) + pianoStabs(verse, key: key, busy: 0.5, dice: &dice)
        var bridge = Section(kind: .pre, bars: B)
        bridge.groove = 6; bridge.bassPat = 5; bridge.comp = -1; bridge.energy = 0.9; bridge.fill = 3
        bridge.notes = notes(b, .sax, 1) + pianoStabs(bridge, key: key, busy: 0.6, dice: &dice)
        var chorus = section(.chorus, A)
        chorus.groove = 7; chorus.bassPat = 2; chorus.comp = -1; chorus.energy = 1; chorus.brass = true; chorus.guitar = true; chorus.fill = 3
        chorus.notes = notes(a, .sax, 1) + notes(a, .brass, 0.55, shift: -12) + notes(a, .piano, 0.7, shift: 12) + pianoStabs(chorus, key: key, busy: 0.7, dice: &dice)
        var solo = section(.solo, A)
        solo.groove = 7; solo.bassPat = 5; solo.comp = -1; solo.energy = 1; solo.guitar = true; solo.fill = 3
        solo.notes = Composer.solo(solo, key: key, craze: 0.8, insts: [.sax, .piano], dice: &dice) + pianoStabs(solo, key: key, busy: 0.5, dice: &dice)
        var kime = Section(kind: .bridge, bars: [one(ii), one(Chord(7, .dom7)), two(iii, VI7), two(ii, Chord(7, .sus))])
        kime.groove = 7; kime.bassPat = 4; kime.comp = 0; kime.energy = 1; kime.brass = true; kime.fill = 3
        kime.kime = [0, 3, 6, 10, 12, 16, 19, 22, 26, 28, 32, 34, 35, 38, 40, 43, 46, 48, 51, 54]
        kime.notes = kimeLine(kime, key: key, dice: &dice)
        var last = chorus
        last.transpose = 1
        last.notes = notes(a, .sax, 1, shift: 1) + notes(a, .brass, 0.55, shift: -11) + notes(a, .piano, 0.7, shift: 13) + pianoStabs(last, key: key, busy: 0.8, dice: &dice)
        var outro = section(.outro, A, times: 1)
        outro.groove = 0; outro.bassPat = 3; outro.comp = 2; outro.energy = 0.5; outro.fill = 0
        outro.notes = notes(Array(a.prefix(9)), .bell, 0.7, shift: 12).filter { $0.at < 32 } + arp(outro, key: key, inst: .bell, every: 2, vol: 0.4).filter { $0.at >= 32 }
        return Song(bpm: 164, key: key, shuffle: 0, sections: [intro, verse, bridge, chorus, solo, kime, last, outro], loopTo: 1, soloSeed: 77, craze: 0.6)
    }

    /// A station deck's song: fast from the first deck. Breakbeat drums, walking and sub bass, the sax and the
    /// piano trading wild solos. Craze makes it wilder: chopped breaks, a 7/8 bridge, both soloists at once.
    static func station(seed: UInt32, craze c: Double, bpm: Double, key: Int, flavor: Int) -> Song {
        var dice = Dice(seed)
        let wild = c >= 0.45
        let verseP = progs[dice.pick([1, 2, 3, 7])]
        let chorusP = progs[dice.pick([1, 2, 8, 0])]
        let vCell2 = cells[dice.int(cells.count)]
        let hook = hooks[dice.int(hooks.count)], hook2 = hooks[dice.int(hooks.count)]
        let cad = cadences[dice.int(cadences.count)], cad2 = cadences[dice.int(cadences.count)]

        // the break on its own, the piano stabbing over it, then the band crashes in
        var drop = section(.intro, chorusP, times: 1)
        drop.groove = 6; drop.bassPat = 4; drop.comp = -1; drop.energy = 1; drop.fill = 3
        drop.notes = pianoStabs(drop, key: key, busy: 0.6, dice: &dice)

        var head = section(.verse, verseP)
        head.groove = 6; head.bassPat = 5; head.comp = -1; head.energy = 0.95; head.fill = 3; head.guitar = true
        let hl = line(head, key: key, plan: [cells[5], cells[5], vCell2, cad], lo: key + 9, hi: key + 26, inst: .sax, vol: 1, dice: &dice)
        head.notes = hl + double(hl, by: 12, inst: .piano, vol: 0.75) + pianoStabs(head, key: key, busy: 0.5, dice: &dice)

        var hookA = section(.chorus, chorusP)
        hookA.groove = wild ? 7 : 6; hookA.bassPat = 2; hookA.comp = -1; hookA.energy = 1; hookA.brass = true; hookA.guitar = true; hookA.fill = 3
        let al = line(hookA, key: key, plan: [hook, hook, hook2, cad2], lo: key + 10, hi: key + 26, inst: .sax, vol: 1, dice: &dice)
        hookA.notes = al + double(al, by: -12, inst: .brass, vol: 0.5) + double(al, by: 12, inst: .piano, vol: 0.7) + pianoStabs(hookA, key: key, busy: 0.7, dice: &dice)

        // the sax solo, the piano hammering away underneath
        var solo1 = section(.solo, progs[7], times: 4)
        solo1.groove = wild ? 7 : 6; solo1.bassPat = 5; solo1.comp = -1; solo1.energy = 1; solo1.guitar = true; solo1.fill = 3
        solo1.notes = Composer.solo(solo1, key: key, craze: max(0.5, c), insts: [.sax], dice: &dice) + pianoStabs(solo1, key: key, busy: 0.8, dice: &dice)

        // a unison bridge (in 7/8 once things are wild): the whole band slamming the same hits
        var prog = section(.bridge, [one(ii), one(Chord(1, .maj7)), one(iii), two(bVI, bVII)], times: 2)
        if wild { prog.bar = 14 }
        prog.groove = 7; prog.bassPat = 4; prog.comp = -1; prog.energy = 1; prog.brass = true; prog.fill = 3
        var hits: [Int] = []
        for b in 0..<prog.bars.count { hits += (wild ? [0, 3, 6, 8, 10, 12] : [0, 3, 6, 10, 12, 14]).map { b * prog.bar + $0 } }
        prog.kime = hits
        let kl = kimeLine(prog, key: key, dice: &dice)
        prog.notes = kl + double(kl.filter { $0.inst == .lead || $0.inst == .sax }, by: 0, inst: .piano, vol: 0.9)

        // the piano's turn: right hand running riot, the sax shouting back every four bars
        var solo2 = section(.solo, chorusP, times: 4)
        solo2.groove = 7; solo2.bassPat = 5; solo2.comp = -1; solo2.energy = 1; solo2.guitar = true; solo2.brass = wild; solo2.fill = 3
        solo2.notes = Composer.solo(solo2, key: key, craze: min(1, c + 0.3), insts: [.piano, .piano, .piano, .sax], dice: &dice)
            + pianoStabs(solo2, key: key, busy: 0.4, dice: &dice)

        // everyone at once: both soloists flat out over the chopped break
        var both = section(.solo, progs[7], times: 2)
        both.groove = 7; both.bassPat = 4; both.comp = -1; both.energy = 1; both.brass = true; both.guitar = true; both.fill = 3
        both.notes = Composer.solo(both, key: key, craze: 1, insts: [.sax], dice: &dice)
            + Composer.solo(both, key: key, craze: 1, insts: [.piano], dice: &dice).map { var n = $0; n.pitch -= 12; n.vol *= 0.85; return n }

        var out = hookA
        out.transpose = 2
        let ol = line(out, key: key, plan: [hook, hook, hook2, cad], lo: key + 10, hi: key + 26, inst: .sax, vol: 1, dice: &dice)
        out.notes = ol + double(ol, by: -12, inst: .brass, vol: 0.5) + double(ol, by: 12, inst: .piano, vol: 0.7) + pianoStabs(out, key: key, busy: 0.8, dice: &dice)

        let form = wild ? [drop, head, hookA, solo1, prog, solo2, both, head, out] : [drop, head, hookA, solo1, prog, solo2, head, out]
        return Song(bpm: bpm, key: key, shuffle: 0, sections: form, loopTo: 1, soloSeed: seed, craze: c)
    }

    /// Piano comping, the hard-bop way: syncopated chord stabs, an octave in the left hand on the big ones.
    static func pianoStabs(_ sec: Section, key: Int, busy: Double, dice: inout Dice) -> [MNote] {
        let pats: [[Int]] = [[0, 3, 6, 10, 14], [2, 6, 8, 11, 14], [0, 3, 7, 10, 12, 15], [3, 6, 11, 14], [0, 6, 10]]
        var out: [MNote] = []
        let k = key + sec.transpose
        for b in 0..<sec.bars.count {
            let pat = pats[dice.int(pats.count)].filter { $0 < sec.bar && ($0 == 0 || dice.chance(0.45 + busy * 0.5)) }
            for st in pat {
                let at = b * sec.bar + st
                let ch = sec.chord(at: at)
                var v = ch.voicing.map { k + ch.root + $0 }
                while (v.min() ?? 60) > 62 { v = v.map { $0 - 12 } }
                while (v.min() ?? 60) < 55 { v = v.map { $0 + 12 } }
                let len = dice.pick([1, 1, 2, 1])
                for (j, m) in v.enumerated() { out.append(MNote(at: at, len: len, pitch: m, inst: .piano, vol: j == v.count - 1 ? 0.62 : 0.5)) }
                if st == 0 || st == 6 || st == 10 {
                    let root = k + ch.root - 24 + (k + ch.root - 24 < 36 ? 12 : 0)
                    out.append(MNote(at: at, len: len + 1, pitch: root, inst: .piano, vol: 0.55))
                    out.append(MNote(at: at, len: len + 1, pitch: root + 12, inst: .piano, vol: 0.45))
                }
            }
        }
        return out
    }

    /// The lounge combo for microgames: bouncy, straight 8ths (Beat Machine counts on that), a show-off sax.
    static func lounge(seed: UInt32, bpm: Double, key: Int, chapel: Bool) -> Song {
        var dice = Dice(seed)
        let p = progs[chapel ? 4 : dice.pick([0, 3, 1])]
        let cell = cells[dice.int(cells.count)], cad = cadences[dice.int(cadences.count)]
        var intro = section(.intro, p, times: 1)
        intro.groove = 4; intro.bassPat = chapel ? 3 : 1; intro.comp = 2; intro.energy = 0.5; intro.fill = 0
        intro.notes = arp(intro, key: key, inst: .bell, every: 2, vol: 0.4)
        var a = section(.verse, p)
        a.groove = chapel ? 4 : 1; a.bassPat = chapel ? 3 : 1; a.comp = chapel ? 2 : 1; a.energy = 0.7; a.pad = chapel; a.fill = 0
        a.notes = line(a, key: key, plan: [cell, cell, cell, cad], lo: key + 7, hi: key + 22, inst: chapel ? .lead : .sax, vol: chapel ? 0.6 : 0.9, dice: &dice)
        var b = section(.solo, p)
        b.groove = chapel ? 4 : 2; b.bassPat = chapel ? 3 : 2; b.comp = 3; b.energy = 0.8; b.guitar = !chapel; b.pad = chapel; b.fill = 1
        b.notes = chapel ? arp(b, key: key, inst: .bell, every: 4, vol: 0.4) : Composer.solo(b, key: key, craze: 0.45, insts: [.sax], dice: &dice)
        return Song(bpm: bpm, key: key, shuffle: 0, sections: [intro, a, b, a], loopTo: 1, soloSeed: seed, craze: 0.4)
    }

    static func song(for spec: MusicSpec) -> Song {
        var s: Song
        switch spec.kind {
        case .title: s = Chart.title()
        case .station: s = Chart.station(spec.flavor, deck: spec.deck)
        case .lounge: s = lounge(seed: spec.seed, bpm: spec.bpm, key: spec.key, chapel: false)
        case .chapel: s = lounge(seed: spec.seed, bpm: spec.bpm, key: spec.key, chapel: true)
        }
        s.bpm *= spec.speedup
        return s
    }
}

// MARK: - The drum kit (synthesized once into samples)

private struct BQ {
    var b0 = 1.0, b1 = 0.0, b2 = 0.0, a1 = 0.0, a2 = 0.0, z1 = 0.0, z2 = 0.0
    /// type 0 lowpass, 1 highpass, 2 bandpass (RBJ cookbook).
    init(_ type: Int, _ f: Double, _ q: Double, _ sr: Double) {
        let w = TAU * min(f, sr * 0.45) / sr, cw = cos(w), sw = sin(w), al = sw / (2 * q)
        let a0 = 1 + al
        switch type {
        case 0: b0 = (1 - cw) / 2; b1 = 1 - cw; b2 = b0
        case 1: b0 = (1 + cw) / 2; b1 = -(1 + cw); b2 = b0
        default: b0 = al; b1 = 0; b2 = -al
        }
        b0 /= a0; b1 /= a0; b2 /= a0; a1 = -2 * cw / a0; a2 = (1 - al) / a0
    }
    mutating func run(_ x: Double) -> Double {
        let y = b0 * x + z1
        z1 = b1 * x - a1 * y + z2
        z2 = b2 * x - a2 * y
        return y
    }
}

enum Drum: Int, CaseIterable { case kick, snare, rim, hatC, hatO, hatP, ride, bell, crash, tomH, tomM, tomL, clap, shaker, breakSnare, breakKick }

final class DrumKit {
    let samples: [[Float]]

    init(sr: Double) {
        var r: UInt32 = 0x9E37_79B9
        func white() -> Double { r ^= r << 13; r ^= r >> 17; r ^= r << 5; return Double(r) / Double(UInt32.max) * 2 - 1 }
        func make(_ secs: Double, _ f: (Double, Int) -> Double) -> [Float] {
            let n = Int(secs * sr)
            var out = [Float](repeating: 0, count: n)
            var peak = 1e-9
            var tmp = [Double](repeating: 0, count: n)
            for i in 0..<n { tmp[i] = f(Double(i) / sr, i); peak = max(peak, abs(tmp[i])) }
            for i in 0..<n {
                let fade = i > n - 64 ? Double(n - i) / 64 : 1
                out[i] = Float(tmp[i] / peak * fade)
            }
            return out
        }
        // metal: six square waves at inharmonic ratios (the 808/909 cymbal trick), scaled
        func metal(_ scale: Double) -> (Double) -> Double {
            let fs = [205.3, 304.4, 369.6, 522.7, 540.0, 800.0].map { $0 * scale }
            return { t in fs.reduce(0) { acc, f in acc + ((t * f).truncatingRemainder(dividingBy: 1) < 0.5 ? 1 : -1) } / 6 }
        }
        var s: [[Float]] = []
        // kick: a sine diving from 150 Hz to 48 Hz, a beater click, a little saturation
        do {
            var ph = 0.0
            var lp = BQ(0, 2500, 0.7, sr)
            s.append(make(0.55) { t, _ in
                let f = 48 + 105 * exp(-t / 0.028)
                ph += f / sr
                let body = sin(TAU * ph) * exp(-t / 0.3) * min(1, t / 0.001)
                let click = lp.run(white()) * exp(-t / 0.0025) * 0.6
                return tanh((body + click) * 1.8)
            })
        }
        // snare: two drum-head tones and a band of rattling wires
        do {
            var bp = BQ(2, 3800, 0.8, sr), hp = BQ(1, 1200, 0.7, sr)
            var ph1 = 0.0, ph2 = 0.0
            s.append(make(0.4) { t, _ in
                ph1 += (185 + 40 * exp(-t / 0.01)) / sr; ph2 += 330 / sr
                let tone = sin(TAU * ph1) * exp(-t / 0.055) * 0.55 + sin(TAU * ph2) * exp(-t / 0.035) * 0.3
                let wires = hp.run(bp.run(white())) * exp(-t / 0.13) * 1.6
                return tanh((tone + wires) * 1.3)
            })
        }
        // rim click (cross-stick)
        do {
            var bp = BQ(2, 2600, 3, sr)
            var ph = 0.0
            s.append(make(0.08) { t, _ in ph += 1750 / sr; return sin(TAU * ph) * exp(-t / 0.007) + bp.run(white()) * exp(-t / 0.012) * 2 })
        }
        // hats: metal through a bandpass and a highpass; closed, open and pedal
        for decay in [0.032, 0.32, 0.018] {
            var bp = BQ(2, 10_000, 0.9, sr), hp = BQ(1, 7000, 0.7, sr)
            let m = metal(1.7)
            s.append(make(decay * 5) { t, _ in hp.run(bp.run(m(t) * 0.7 + white() * 0.35)) * exp(-t / decay) * min(1, t / 0.0006) })
        }
        // ride: a washy metal with a long tail, and its bell
        do {
            var bp = BQ(2, 6500, 0.7, sr), hp = BQ(1, 3500, 0.7, sr)
            let m = metal(2.35)
            var ph = 0.0
            s.append(make(1.6) { t, _ in
                ph += 2950 / sr
                return hp.run(bp.run(m(t) * 0.5 + white() * 0.5)) * exp(-t / 0.6) + sin(TAU * ph) * exp(-t / 0.18) * 0.12
            })
            var ph2 = 0.0, ph3 = 0.0
            var hp2 = BQ(1, 2000, 0.7, sr)
            s.append(make(1.2) { t, _ in
                ph2 += 2950 / sr; ph3 += 4410 / sr
                return (sin(TAU * ph2) + 0.6 * sin(TAU * ph3)) * exp(-t / 0.4) + hp2.run(m(t)) * exp(-t / 0.3) * 0.4
            })
        }
        // crash: a burst of noise and metal, opening up
        do {
            var hp = BQ(1, 3200, 0.6, sr), bp = BQ(2, 8000, 0.5, sr)
            let m = metal(2.9)
            s.append(make(2.4) { t, _ in hp.run(bp.run(white() * 0.8 + m(t) * 0.4)) * exp(-t / 0.75) * min(1, t / 0.002) })
        }
        // toms: pitched skins with a thud
        for base in [178.0, 128.0, 92.0] {
            var ph = 0.0
            var lp = BQ(0, 1500, 0.7, sr)
            s.append(make(0.7) { t, _ in
                ph += base * (1 + 0.45 * exp(-t / 0.04)) / sr
                return tanh(sin(TAU * ph) * exp(-t / 0.24) * 1.4 + lp.run(white()) * exp(-t / 0.012) * 0.5)
            })
        }
        // clap: three quick slaps and a short room
        do {
            var bp = BQ(2, 1150, 1.6, sr)
            s.append(make(0.35) { t, _ in
                var e = 0.0
                for k in 0..<3 { let tk = Double(k) * 0.011; if t >= tk { e = max(e, exp(-(t - tk) / 0.004)) } }
                e = max(e, t > 0.022 ? exp(-(t - 0.022) / 0.08) * 0.7 : 0)
                return bp.run(white()) * e * 2
            })
        }
        // shaker
        do {
            var hp = BQ(1, 6000, 0.7, sr)
            s.append(make(0.09) { t, _ in hp.run(white()) * min(1, t / 0.012) * exp(-t / 0.03) })
        }
        // the break kit: a tight, ringing, crunchy funk snare and a short boomy kick, like a sampled 60s drum break
        do {
            var bp = BQ(2, 5200, 0.9, sr), hp = BQ(1, 1800, 0.7, sr), lp = BQ(0, 9000, 0.7, sr)
            var ph1 = 0.0, ph2 = 0.0
            s.append(make(0.32) { t, _ in
                ph1 += (238 + 60 * exp(-t / 0.006)) / sr; ph2 += 412 / sr
                let tone = sin(TAU * ph1) * exp(-t / 0.045) * 0.7 + sin(TAU * ph2) * exp(-t / 0.03) * 0.35
                let wires = hp.run(bp.run(white())) * exp(-t / 0.085) * 1.9
                let room = white() * exp(-t / 0.16) * 0.12
                return lp.run(tanh((tone + wires + room) * 2.2))       // driven: that sampled-off-vinyl crunch
            })
        }
        do {
            var ph = 0.0
            var lp = BQ(0, 1800, 0.8, sr)
            s.append(make(0.32) { t, _ in
                let f = 56 + 90 * exp(-t / 0.018)
                ph += f / sr
                let body = sin(TAU * ph) * exp(-t / 0.14)
                return tanh((body + lp.run(white()) * exp(-t / 0.004) * 0.8) * 2.4)
            })
        }
        samples = s
    }
}

// MARK: - The players

private struct Tone {
    var on = false
    var inst: Instrument = .ep
    var delay = 0.0, t = 0.0, dur = 0.2
    var f = 440.0, fFrom = 0.0, glide = 0.0
    var vol = 0.1
    var ph = 0.0, ph2 = 0.0, ph3 = 0.0
    var z1 = 0.0, z2 = 0.0, z3 = 0.0
    var env = 1.0, envMul = 1.0
    var mod = 1.0, modMul = 1.0
    var attack = 0.003, release = 0.05
    var growl = 0.0
    // the sax's bore: write heads, loop filter, breath, DC blocker
    var wa = 0, wb = 0, lp = 0.0, breath = 0.0, dcx = 0.0, dcy = 0.0
    // legato: the next slurred note, waiting on this voice (voice time; -1 none)
    var legAt = -1.0, legF = 0.0, legDur = 0.0, glideStart = 0.0, noteStart = 0.0
}

private struct Hit { var on = false; var drum = 0; var pos = 0; var delay = 0.0; var vol = 0.0; var choke = false }

final class Band {
    /// Snapshot testing: render one instrument alone.
    nonisolated(unsafe) static var debugOnly: Instrument? = nil
    let sr: Double
    private let kit: DrumKit
    private(set) var spec: MusicSpec?
    private var song: Song?
    var gain = 0.0
    private var clock = 0.0, nextStep = 0.0
    private var secIdx = 0, step = 0, loops = 0
    private var tones = [Tone](repeating: Tone(), count: 80)
    private var saxVoice: Int? = nil
    private var bores = [[Double]](repeating: [Double](repeating: 0, count: 2048), count: 80)   // two delay lines per voice
    private var hits = [Hit](repeating: Hit(), count: 32)
    private var dice = Dice(1)
    private var lastVoicing: [Int] = []
    // what the game asks about (minigames)
    private(set) var chordRoot = 48
    private var chordNow = Chord(0, .maj7)
    private var leadLast = 72
    private var calls: [Double] = [], callRead = 0

    init(sampleRate: Double) {
        sr = sampleRate
        kit = DrumKit(sr: sampleRate)
    }

    func start(_ s: MusicSpec?) {
        spec = s
        song = s.map { Composer.song(for: $0) }
        clock = 0; nextStep = 0; secIdx = 0; step = 0; loops = 0
        dice = Dice((s?.seed ?? 1) &+ 99)
        calls.removeAll(); callRead = 0
        if let k = song?.key { chordRoot = k - 12; leadLast = k + 12 }
    }
    func setIntensity(_ v: Double) { spec?.intensity = v }

    // MARK: Triggering

    @discardableResult
    private func tone(_ inst: Instrument, _ midi: Double, _ dur: Double, vol: Double, delay: Double, scoop: Double = 0) -> Int? {
        if let only = Band.debugOnly, only != inst { return nil }
        guard let i = tones.firstIndex(where: { !$0.on }) else { return nil }
        // the sax is a tenor: the lines are written an octave up, it sounds them where a tenor lives
        let midi = inst == .sax ? midi - 12 : midi
        var x = Tone()
        x.on = true; x.inst = inst; x.delay = delay; x.dur = dur; x.vol = vol
        x.f = 440 * pow(2, (midi - 69) / 12)
        if scoop > 0 { x.fFrom = 440 * pow(2, (midi - scoop - 69) / 12); x.glide = scoop > 2 ? 0.12 : 0.05 }
        let (att, rel, tau, mtau): (Double, Double, Double, Double)
        switch inst {
        case .ep: (att, rel, tau, mtau) = (0.002, 0.08, 1.6, 0.3)
        case .bass: (att, rel, tau, mtau) = (0.003, 0.025, 1.4, 0.07)
        case .slap: (att, rel, tau, mtau) = (0.001, 0.02, 0.6, 0.03)
        case .pop: (att, rel, tau, mtau) = (0.001, 0.02, 0.3, 0.035)
        case .brass: (att, rel, tau, mtau) = (0.018, 0.06, 2.5, 0.22)
        case .lead: (att, rel, tau, mtau) = (0.02, 0.06, 6, 0.4)
        case .sax: (att, rel, tau, mtau) = (0.006, 0.12, 60, 0.25)
        case .pad: (att, rel, tau, mtau) = (0.28, 0.35, 30, 1)
        case .bell: (att, rel, tau, mtau) = (0.001, 0.1, 1.1, 0.45)
        case .gtr: (att, rel, tau, mtau) = (0.001, 0.01, 0.07, 0.025)
        case .piano: (att, rel, tau, mtau) = (0.001, 0.09, 1.3 * pow(2, -(midi - 60) / 24), 0.12)
        case .sub: (att, rel, tau, mtau) = (0.004, 0.04, 2.2, 0.05)
        }
        x.attack = att; x.release = rel
        x.envMul = exp(-1 / (tau * sr)); x.modMul = exp(-1 / (mtau * sr))
        x.growl = inst == .sax && scoop > 2 ? 1 : 0
        if inst == .sax {
            // a player's air column is already moving: prime the bore with a period of the note so it speaks at once
            let f0 = scoop > 0 ? x.fFrom : x.f
            let L = max(8, sr / f0 - 0.5)
            for k in 0..<1024 { let w = sin(TAU * Double(k) / L); bores[i][k] = 0.6 * w; bores[i][1024 + k] = -0.3 * w }
            x.breath = 0.45
        }
        tones[i] = x
        // deep end: every bass note gets a sine sub an octave down
        if inst == .bass || inst == .slap { tone(.sub, midi - 12, dur, vol: vol * 0.85, delay: delay) }
        return i
    }

    private func drum(_ d: Drum, _ vol: Double, delay: Double) {
        if Band.debugOnly != nil { return }
        if d == .hatC || d == .hatP { for i in hits.indices where hits[i].on && hits[i].drum == Drum.hatO.rawValue { hits[i].choke = true } }
        guard let i = hits.firstIndex(where: { !$0.on }) else { return }
        hits[i] = Hit(on: true, drum: d.rawValue, pos: 0, delay: delay, vol: vol, choke: false)
    }

    // MARK: The performance

    /// Grooves: kick, snare, ghost notes and hats over 16 steps ("x" hit, "g" ghost, "c" closed, "o" open, "p" pedal, "R" ride).
    private static let grooves: [(k: String, s: String, h: String)] = [
        ("x.....x...x.....", "....x..g.g..x..g", "c.c.c.c.c.c.c.o."),   // 0 laid-back city pop
        ("x...x...x...x...", "....x.......x...", "c.o.c.o.c.o.c.o."),   // 1 disco drive
        ("x..x..x...x..x..", "....x..g.g..x..g", "cccccccccccccccc"),   // 2 funk 16ths
        ("x.......x.x.....", "........x.......", "c.cc.cc.c.cc.cc."),   // 3 half-time
        ("x.......x.......", "....r.......r...", "c.c.c.c.c.c.c.c."),   // 4 light, rim clicks
        ("x..x...x..x...x.", "....x..g....x.g.", "R.R.R.R.R.R.R.R."),   // 5 fusion burner on the ride
    ]
    /// The Amen-style break, four bars (kick, snare, cymbals): "x" hit, "g" ghost, "R" ride, "C" crash.
    private static let amen: [(k: String, s: String, h: String)] = [
        ("x.x.......xx....", "....x..g.g..x..g", "R.R.R.R.R.R.R.R."),
        ("x.x.......xx....", "....x..g.g..x..g", "R.R.R.R.R.R.R.R."),
        ("x.x.......x.....", "....x..g.g..x..g", "R.R.R.R.R.R.R.R."),
        ("..xx......x.....", ".g..x..g.g....x.", "R.R.R.R.R.C.R.R."),
    ]
    private var chops: [(bar: Int, chunk: Int, mode: Int)] = []   // chopped break: where each quarter of this bar comes from

    /// Bass patterns: (step, what, length). what: 0 root, 1 octave, 2 fifth, 3 seventh, 4 approach, 5 dead note, 6 octave pop.
    private static let basslines: [[(Int, Int, Int)]] = [
        [(0, 0, 3), (3, 0, 1), (6, 1, 1), (8, 2, 2), (10, 0, 2), (13, 3, 1), (14, 4, 2)],
        [(0, 0, 2), (2, 1, 2), (4, 0, 2), (6, 1, 2), (8, 0, 2), (10, 1, 2), (12, 0, 2), (14, 1, 2)],
        [(0, 0, 1), (2, 5, 1), (3, 6, 1), (4, 0, 2), (6, 0, 1), (7, 6, 1), (8, 2, 2), (10, 5, 1), (11, 6, 1), (12, 3, 1), (14, 6, 1), (15, 4, 1)],
        [(0, 0, 6), (6, 0, 2), (8, 2, 4), (12, 1, 2), (14, 4, 2)],
        [(0, 0, 1), (1, 5, 1), (2, 1, 1), (3, 0, 1), (4, 2, 1), (6, 3, 1), (7, 1, 1), (8, 0, 1), (10, 0, 1), (11, 6, 1), (12, 2, 1), (13, 3, 1), (14, 4, 2)],
    ]
    /// Keyboard comping: (step, length).
    private static let comps: [[(Int, Int)]] = [
        [(0, 6), (6, 2), (10, 6)],
        [(2, 2), (6, 2), (10, 2), (14, 2)],
        [(0, 16)],
        [(0, 3), (3, 3), (8, 2), (11, 5)],
    ]
    private static let fills: [[(Int, Drum, Double)]] = [
        [(12, .snare, 0.7), (13, .snare, 0.45), (14, .snare, 0.8), (15, .snare, 0.6)],
        [(8, .tomH, 0.8), (9, .tomH, 0.6), (10, .tomM, 0.8), (11, .tomM, 0.6), (12, .tomL, 0.85), (13, .tomL, 0.65), (14, .snare, 0.9), (15, .snare, 0.7)],
        [(12, .tomH, 0.8), (13, .tomM, 0.75), (14, .tomL, 0.85), (15, .tomL, 0.7)],
        [(4, .snare, 0.7), (5, .tomH, 0.6), (6, .tomH, 0.7), (7, .snare, 0.5), (8, .tomM, 0.8), (9, .tomM, 0.6), (10, .snare, 0.8), (11, .tomL, 0.7),
         (12, .tomL, 0.85), (13, .snare, 0.6), (14, .tomH, 0.8), (15, .tomL, 0.9)],
    ]

    private func tick() {
        guard let song, !song.sections.isEmpty else { return }
        let sec = song.sections[secIdx]
        let s = step, bar = s / sec.bar, st = s % sec.bar
        let beat = 60 / song.bpm, sixteenth = beat / 4
        let lag = st % 2 == 1 ? song.shuffle * sixteenth : 0
        let delay = max(0, nextStep - clock) + lag
        let I = spec?.intensity ?? 0.7
        let fight = I > 0.75
        let key = song.key + sec.transpose
        let ch = sec.chord(at: s)
        let root = key + ch.root
        if st == 0 || ch.root != chordNow.root || ch.q != chordNow.q {
            chordNow = ch
            var r = root - 24; while r > 50 { r -= 12 }; while r < 38 { r += 12 }
            chordRoot = r
        }
        let lastBar = bar == sec.bars.count - 1
        let inKime = !sec.kime.isEmpty
        let kimeHit = sec.kime.contains(s)
        let kimeZone = inKime && (sec.kind == .bridge || s >= (sec.kime.first ?? 0))
        let off = 16 - sec.bar      // odd-meter bars end early: fills slide back to fit
        let fill = lastBar && sec.fill >= 0 && !kimeZone ? Band.fills[min(sec.fill, Band.fills.count - 1)].map { ($0.0 - off, $0.1, $0.2) } : []
        let fillStart = fill.first?.0 ?? 99
        let energy = sec.energy * (fight ? 1 : 0.85)

        // --- drums
        if kimeZone {
            if kimeHit {
                drum(.kick, 0.95, delay: delay)
                drum(s == sec.kime.first || st == 0 ? .crash : .snare, s == sec.kime.first ? 0.6 : 0.55, delay: delay)
            } else if st % 4 == 0 { drum(.hatP, 0.35, delay: delay) }
        } else if !sec.drums.isEmpty {
            let fillHere = sec.drumFill != nil && ((bar + 1) % max(1, sec.phrase) == 0 || bar == sec.bars.count - 1)
            writtenDrums(fillHere ? sec.drumFill! : sec.drums[bar % sec.drums.count], st: st, delay: delay, sixteenth: sixteenth, fight: fight)
        } else if st >= fillStart {
            for (fs, d, v) in fill where fs == st { drum(d, v * (0.8 + 0.2 * energy), delay: delay) }
            if st == fillStart { drum(.kick, 0.8, delay: delay) }
        } else if sec.groove >= 6 {
            breakbeat(st: st, bar: bar, chopped: sec.groove == 7, delay: delay, sixteenth: sixteenth, energy: energy)
        } else if sec.groove >= 0 {
            let g = Band.grooves[min(sec.groove, Band.grooves.count - 1)]
            let k = g.k[g.k.index(g.k.startIndex, offsetBy: st)], sn = g.s[g.s.index(g.s.startIndex, offsetBy: st)]
            let h = g.h[g.h.index(g.h.startIndex, offsetBy: st)]
            if k == "x" { drum(.kick, 0.95, delay: delay) }
            if sn == "x" { drum(.snare, 0.75 + 0.15 * energy, delay: delay) }
            if sn == "r" { drum(.rim, 0.6, delay: delay) }
            if sn == "g" && fight { drum(.snare, 0.13, delay: delay) }
            let acc = st % 4 == 0 ? 1.0 : (st % 2 == 0 ? 0.72 : 0.5)
            switch h {
            case "c": drum(.hatC, 0.55 * acc * (fight ? 1 : 0.85), delay: delay)
            case "o": drum(.hatO, 0.42, delay: delay)
            case "p": drum(.hatP, 0.4, delay: delay)
            case "R": drum(st % 4 == 0 ? .bell : .ride, st % 4 == 0 ? 0.32 : 0.42, delay: delay); if st % 8 == 4 { drum(.hatP, 0.35, delay: delay) }
            default: break
            }
            if sec.groove == 1 && st % 4 == 2 && fight { drum(.shaker, 0.35, delay: delay) }
            if sec.groove == 1 && (st == 4 || st == 12) && energy > 0.8 { drum(.clap, 0.35, delay: delay) }
        }
        // a crash where a section starts
        if s == 0 && sec.kind != .intro && !kimeZone && sec.crash { drum(.crash, 0.5, delay: delay) }

        // --- bass
        let nextCh = sec.chord(at: min(sec.steps - 1, (bar + 1) * sec.bar))
        var low = root - 24; while low > 47 { low -= 12 }; while low < 36 { low += 12 }
        if kimeZone {
            if kimeHit { tone(.bass, Double(low), sixteenth * 2.2, vol: 0.3, delay: delay) }
        } else if !sec.bassRiff.isEmpty {
            let r = Array(sec.bassRiff)
            let c = r[st % r.count]
            if c != "." && c != "-" {
                var len = 1; while st + len < sec.bar && r[(st + len) % r.count] == "-" { len += 1 }
                var m = low
                let t = ch.tones
                switch c {
                case "3": m = low + t[1]
                case "5": m = low + t[2]
                case "7": m = low + t[3]
                case "o": m = low + 12
                case "9": m = low + 14
                case "a", "A":
                    var target = key + nextCh.root - 24; while target > 47 { target -= 12 }; while target < 36 { target += 12 }
                    m = target + (c == "a" ? -1 : 1)
                default: m = low
                }
                tone(.bass, Double(m), sixteenth * (Double(len) - 0.15), vol: c == "R" || st == 0 ? 0.36 : 0.3, delay: delay)
            }
        } else if sec.bassPat == 5 {
            // walking bass: a quarter-note line, chord tones, and a chromatic step into the next chord
            if st % 4 == 0 && st < sec.bar {
                let beatN = st / 4, beats = (sec.bar + 3) / 4
                var m = low
                switch beatN {
                case 0: m = low
                case beats - 1:
                    var target = key + nextCh.root - 24; while target > 47 { target -= 12 }; while target < 36 { target += 12 }
                    m = target + (dice.chance(0.5) ? 1 : -1)
                default: m = low + [ch.tones[1], ch.tones[2], ch.tones[3], 12, ch.tones[2] + 12][dice.int(beatN == 1 ? 3 : 5)]
                }
                tone(.bass, Double(m), sixteenth * 3.6, vol: 0.34, delay: delay)
                if dice.chance(0.12 * (song.craze)) { tone(.bass, Double(m + (dice.chance(0.5) ? 2 : -1)), sixteenth * 0.9, vol: 0.2, delay: delay + sixteenth * 2.67) }
            }
        } else if sec.bassPat >= 0 {
            for (bs, what, len) in Band.basslines[min(sec.bassPat, Band.basslines.count - 1)] where bs == st && st < fillStart {
                var m = low
                var inst: Instrument = sec.bassPat == 2 || sec.bassPat == 4 ? .slap : .bass
                var v = 0.3
                switch what {
                case 1: m = low + 12
                case 2: m = low + 7
                case 3: m = low + ch.tones[3]
                case 4:
                    var target = key + nextCh.root - 24; while target > 47 { target -= 12 }; while target < 36 { target += 12 }
                    m = target + (dice.chance(0.5) ? 1 : -1)
                case 5: v = 0.1
                case 6: m = low + 12; inst = .pop; v = 0.22
                default: break
                }
                tone(inst, Double(m), sixteenth * Double(len) * 0.92, vol: v, delay: delay)
            }
        }

        // --- keys: a rootless Rhodes voicing, led smoothly from the last one
        func voicing(_ c: Chord) -> [Int] {
            var v = c.voicing.map { key + c.root + $0 - 12 }
            while (v.min() ?? 60) > 60 { v = v.map { $0 - 12 } }
            while (v.min() ?? 60) < 50 { v = v.map { $0 + 12 } }
            if let last = lastVoicing.first, abs((v.min() ?? 0) - last) > 6 {
                let alt = v.map { $0 + ((v.min() ?? 0) > last ? -12 : 12) }
                if (alt.min() ?? 0) >= 47 && (alt.max() ?? 0) <= 79 { v = alt }
            }
            lastVoicing = v.sorted()
            return v
        }
        if kimeZone {
            if kimeHit {
                let v = voicing(ch)
                for n in v { tone(.ep, Double(n), sixteenth * 2, vol: 0.05, delay: delay) }
                if sec.brass || fight { for n in v.suffix(3) { tone(.brass, Double(n + 12), sixteenth * 2, vol: 0.04, delay: delay) } }
            }
        } else if !sec.compRiff.isEmpty {
            let r = Array(sec.compRiff)
            let c = r[st % r.count]
            if c == "x" || c == "X" {
                var len = c == "x" ? 1.5 : 1.0
                if c == "X" { var k = 1; while st + k < sec.bar && r[(st + k) % r.count] == "-" { k += 1 }; len = Double(k) }
                var v = voicing(ch).map { $0 < 55 ? $0 + 12 : $0 }.sorted()
                if v.count > 3 && (v.last ?? 0) > 76 { v.removeLast() }
                for (j, n) in v.enumerated() { tone(.piano, Double(n), sixteenth * len, vol: Band.level(.piano) * (j == v.count - 1 ? 0.62 : 0.5), delay: delay + Double(j) * 0.003) }
                if c == "X" { tone(.piano, Double(low + 12), sixteenth * len, vol: Band.level(.piano) * 0.45, delay: delay) }
            }
            if sec.brass && fight && (st == 0 || st == 6 || st == 10) && bar % 2 == 1 {
                for n in voicing(ch).suffix(3) { tone(.brass, Double(n + 12), sixteenth * (st == 10 ? 3 : 1.5), vol: 0.035, delay: delay) }
            }
            if sec.guitar && fight {
                let pat = "x.xx.x.xx.x.xx.x"
                if pat[pat.index(pat.startIndex, offsetBy: st % 16)] == "x" {
                    let v = voicing(ch)
                    let chop = st % 4 == 2
                    for n in (chop ? v : [v[0]]) { tone(.gtr, Double(n + 12), sixteenth * 0.7, vol: chop ? 0.026 : 0.018, delay: delay) }
                }
            }
        } else {
            for (cs, len) in (sec.comp >= 0 ? Band.comps[min(sec.comp, Band.comps.count - 1)] : []) where cs == st {
                let v = voicing(ch)
                for (j, n) in v.enumerated() { tone(.ep, Double(n), sixteenth * Double(len), vol: 0.048, delay: delay + Double(j) * 0.004) }
            }
            if sec.pad && st == 0 {
                for n in voicing(ch) { tone(.pad, Double(n + 12), beat * 4 * 0.98, vol: 0.016 * (fight ? 1 : 0.7), delay: delay) }
            }
            if sec.brass && fight && (st == 0 || st == 6 || st == 10) && bar % 2 == 1 {
                for n in voicing(ch).suffix(3) { tone(.brass, Double(n + 12), sixteenth * (st == 10 ? 3 : 1.5), vol: 0.035, delay: delay) }
            }
            if sec.guitar && fight {
                // muted funk guitar: a 16th scratch with chord chops on the accents
                let pat = "x.xx.x.xx.x.xx.x"
                if pat[pat.index(pat.startIndex, offsetBy: st)] == "x" {
                    let v = voicing(ch)
                    let chop = st % 4 == 2
                    for n in (chop ? v : [v[0]]) { tone(.gtr, Double(n + 12), sixteenth * 0.7, vol: chop ? 0.026 : 0.018, delay: delay) }
                }
            }
        }

        // --- written lines
        for n in sec.notes where n.at == s {
            if n.inst == .sax && song.written {
                // the horn phrases: a note that follows straight on from the last is slurred on the same breath
                let slur = sec.notes.contains { $0.inst == .sax && $0.at + $0.len == n.at } && n.scoop < 5
                if slur, let i = saxVoice, tones[i].on, tones[i].inst == .sax {
                    let at = tones[i].t + delay - max(0, tones[i].delay)
                    tones[i].legAt = at
                    tones[i].legF = 440 * pow(2, (Double(n.pitch - 12) - 69) / 12)
                    tones[i].legDur = sixteenth * Double(n.len)
                    tones[i].dur = max(tones[i].dur, at + sixteenth * Double(n.len))
                } else {
                    saxVoice = tone(.sax, Double(n.pitch), sixteenth * Double(n.len) * 0.97, vol: Band.level(.sax) * n.vol, delay: delay, scoop: n.scoop)
                }
                leadLast = n.pitch
                continue
            }
            tone(n.inst, Double(n.pitch), sixteenth * Double(n.len) * 0.96, vol: Band.level(n.inst) * n.vol, delay: delay, scoop: n.scoop)
            if n.inst == .lead || n.inst == .sax { leadLast = n.pitch }
        }

        // advance
        step += 1
        nextStep += sixteenth
        if step >= sec.steps {
            step = 0
            secIdx += 1
            if secIdx >= song.sections.count {
                secIdx = song.loopTo; loops += 1
                // a fresh solo every time round
                if !song.written, let i = self.song?.sections.firstIndex(where: { $0.kind == .solo }), var ss = self.song?.sections[i] {
                    var d = Dice(song.soloSeed &+ UInt32(loops) &* 7919)
                    let insts: [Instrument] = [.sax, .piano]
                    if ss.notes.contains(where: { $0.inst == .bell }) == false {
                        let comp = ss.notes.filter { $0.inst == .piano && $0.vol < 0.7 }
                        ss.notes = comp + Composer.solo(ss, key: song.key, craze: song.craze, insts: insts, dice: &d)
                        self.song?.sections[i] = ss
                    }
                }
            }
        }
    }

    /// One step of a written drum bar. Accents follow the beat, so the hats breathe like a drummer's.
    private func writtenDrums(_ b: DrumBar, st: Int, delay: Double, sixteenth: Double, fight: Bool) {
        func at(_ lane: String) -> Character { let a = Array(lane); return st < a.count ? a[st] : "." }
        let kick: Drum = b.brk ? .breakKick : .kick, snare: Drum = b.brk ? .breakSnare : .snare
        switch at(b.k) {
        case "x": drum(kick, 0.95, delay: delay)
        case "g": drum(kick, 0.55, delay: delay)
        default: break
        }
        switch at(b.s) {
        case "x": drum(snare, 0.88, delay: delay)
        case "g": drum(snare, fight ? 0.3 : 0.22, delay: delay)
        case "f": drum(snare, 0.35, delay: delay); drum(snare, 0.9, delay: delay + 0.014)
        case "c": drum(.clap, 0.6, delay: delay); drum(snare, 0.45, delay: delay)
        case "r": drum(.rim, 0.6, delay: delay)
        case "t": drum(.tomH, 0.8, delay: delay)
        case "m": drum(.tomM, 0.8, delay: delay)
        case "l": drum(.tomL, 0.85, delay: delay)
        default: break
        }
        let acc = st % 4 == 0 ? 1.0 : (st % 2 == 0 ? 0.78 : 0.55)
        switch at(b.h) {
        case "c": drum(.hatC, 0.6 * acc, delay: delay)
        case "x": drum(.hatC, 0.8, delay: delay)
        case "o": drum(.hatO, 0.45, delay: delay)
        case "p": drum(.hatP, 0.4, delay: delay)
        case "R": drum(.ride, 0.36 + 0.14 * acc, delay: delay)
        case "B": drum(.bell, 0.4, delay: delay)
        case "C": drum(.crash, 0.6, delay: delay); drum(kick, 0.8, delay: delay)
        case "s": drum(.shaker, 0.4 * acc, delay: delay)
        default: break
        }
    }

    /// The break: straight Amen, or chopped (quarters swapped between bars, stutters, snare rolls).
    private func breakbeat(st: Int, bar: Int, chopped: Bool, delay: Double, sixteenth: Double, energy: Double) {
        if st == 0 {
            chops = (0..<4).map { q in
                guard chopped else { return (bar % 4, q, 0) }
                let r = dice.next()
                if r < 0.45 { return (bar % 4, q, 0) }
                if r < 0.75 { return (dice.int(4), dice.int(4), 0) }
                if r < 0.88 { return (bar % 4, max(0, q - 1), 1) }        // stutter: the last quarter again
                return (0, 0, 2)                                          // a snare roll
            }
            if bar % 4 == 3 && chopped && dice.chance(0.5) { chops[3] = (0, 0, 2) }
        }
        let q = min(3, st / 4), within = st % 4
        let c: (bar: Int, chunk: Int, mode: Int) = chops.indices.contains(q) ? chops[q] : (bar % 4, q, 0)
        if c.mode == 2 {
            // a roll in 32nds, swelling
            let v = 0.35 + 0.15 * Double(within)
            drum(.breakSnare, v, delay: delay)
            drum(.breakSnare, v * 0.8, delay: delay + sixteenth / 2)
            if within == 0 { drum(.breakKick, 0.7, delay: delay) }
            return
        }
        let src = Band.amen[c.bar]
        let i = c.chunk * 4 + within
        func at(_ str: String) -> Character { str[str.index(str.startIndex, offsetBy: i)] }
        if at(src.k) == "x" { drum(.breakKick, 0.95, delay: delay) }
        switch at(src.s) {
        case "x": drum(.breakSnare, 0.85 + 0.15 * energy, delay: delay)
        case "g": drum(.breakSnare, 0.32, delay: delay)
        default: break
        }
        switch at(src.h) {
        case "R": drum(.ride, within == 0 ? 0.5 : 0.38, delay: delay)
        case "C": drum(.crash, 0.55, delay: delay)
        default: if dice.chance(0.25) { drum(.hatC, 0.3, delay: delay) }
        }
        if c.mode == 1 && within == 3 && dice.chance(0.5) { drum(.breakSnare, 0.4, delay: delay + sixteenth / 2) }
    }

    private static func level(_ i: Instrument) -> Double {
        switch i {
        case .ep: 0.05
        case .bass: 0.3
        case .slap: 0.3
        case .pop: 0.2
        case .brass: 0.07
        case .lead: 0.1
        case .sax: 0.24
        case .pad: 0.02
        case .bell: 0.06
        case .gtr: 0.025
        case .piano: 0.11
        case .sub: 0.4
        }
    }
    private static let drumLevel: [Double] = [0.62, 0.42, 0.18, 0.11, 0.1, 0.09, 0.1, 0.07, 0.16, 0.34, 0.36, 0.38, 0.22, 0.06, 0.5, 0.62]

    // MARK: Rendering

    /// One output sample of the band (before the music volume).
    func render(white: Double) -> Double {
        guard song != nil || tones.contains(where: { $0.on }) || hits.contains(where: { $0.on }) else { return 0 }
        let dt = 1 / sr
        clock += dt
        if song != nil {
            var g = 0
            while clock >= nextStep && g < 4 { tick(); g += 1 }
        }
        var out = 0.0
        for i in hits.indices where hits[i].on {
            if hits[i].delay > 0 { hits[i].delay -= dt; continue }
            let smp = kit.samples[hits[i].drum]
            if hits[i].pos >= smp.count { hits[i].on = false; continue }
            if hits[i].choke { hits[i].vol *= 0.996; if hits[i].vol < 0.001 { hits[i].on = false; continue } }
            out += Double(smp[hits[i].pos]) * hits[i].vol * Band.drumLevel[hits[i].drum]
            hits[i].pos += 1
        }
        for i in tones.indices where tones[i].on { out += Band.play(&tones[i], &bores[i], dt: dt, sr: sr, white: white) }
        return out
    }

    @inline(__always) private static func lpc(_ hz: Double, _ sr: Double) -> Double { min(1, TAU * hz / sr) }

    private static func play(_ v: inout Tone, _ bore: inout [Double], dt: Double, sr: Double, white: Double) -> Double {
        if v.delay > 0 { v.delay -= dt; return 0 }
        v.t += dt
        if v.t >= v.dur + v.release { v.on = false; return 0 }
        var f = v.f
        if v.legAt >= 0 && v.t >= v.legAt {
            // a slurred note: same breath, the pitch slides over, a little dip as the tongue/fingers move
            v.fFrom = v.f; v.f = v.legF; v.glideStart = v.t; v.glide = 0.035
            v.dur = v.legAt + v.legDur; v.noteStart = v.t; v.legAt = -1
            v.breath *= 0.88; v.mod = max(v.mod, 0.45)
        }
        if v.glide > 0 && v.t - v.glideStart < v.glide { f = v.fFrom * pow(v.f / v.fFrom, (v.t - v.glideStart) / v.glide) }
        v.env *= v.envMul; v.mod *= v.modMul
        let att = v.t < v.attack ? v.t / v.attack : 1
        let rel = v.t > v.dur ? max(0, 1 - (v.t - v.dur) / v.release) : 1
        var o = 0.0
        switch v.inst {
        case .ep:
            // Rhodes-ish FM: a soft bell body and a short tine bark
            v.ph += f * dt; v.ph2 += f * 14 * dt
            let idx = 0.3 + 1.5 * v.mod
            let tine = v.mod * v.mod * v.mod * 0.9
            o = sin(TAU * v.ph + idx * sin(TAU * v.ph) + tine * sin(TAU * v.ph2))
        case .bass, .slap:
            v.ph += f * dt
            let saw = (v.ph - floor(v.ph)) * 2 - 1
            let cut = v.inst == .slap ? 140 + 3800 * v.mod : 90 + 1100 * v.mod
            let c = lpc(cut, sr)
            v.z1 += c * (saw - v.z1); v.z2 += c * (v.z1 - v.z2)
            o = sin(TAU * v.ph) * 0.65 + v.z2 * 0.75
            if v.inst == .slap { o += white * v.mod * v.mod * 0.25 }
            o = tanh(o * 1.3)
        case .piano:
            // two slightly detuned strings, bright partials that die first, and the felt hammer's knock
            v.ph += f * dt; v.ph2 += f * 1.0016 * dt
            let p1 = TAU * v.ph, p2 = TAU * v.ph2
            let bright = v.mod
            var str = sin(p1) + 0.55 * sin(2 * p1) * (0.4 + 0.6 * bright) + 0.32 * sin(3 * p1) * bright
            str += 0.2 * sin(4 * p1) * bright * bright + 0.12 * sin(5.02 * p1) * bright * bright
            str += 0.7 * sin(p2) + 0.3 * sin(2 * p2) * bright
            o = str * 0.6 + white * exp(-v.t / 0.004) * 0.35
        case .sub:
            v.ph += f * dt
            o = tanh(sin(TAU * v.ph) * 1.6)
        case .pop:
            v.ph += f * dt
            o = sin(TAU * v.ph + 2.6 * v.mod * sin(TAU * v.ph * 2)) + white * v.mod * 0.15
        case .brass:
            v.ph += f * dt; v.ph2 += f * 1.0065 * dt
            let saw = ((v.ph - floor(v.ph)) + (v.ph2 - floor(v.ph2))) - 1
            let open = min(1, v.t / 0.035)
            let c = lpc(350 + 3000 * open * (0.35 + 0.65 * v.mod), sr)
            v.z1 += c * (saw - v.z1); v.z2 += c * (v.z1 - v.z2)
            o = v.z2 * 1.4
        case .lead:
            // lyricon/EWI and alto: saw and pulse, a breathy edge, delayed vibrato, scoops
            let vibOn = max(0, min(1, (v.t - 0.18) / 0.2))
            f *= 1 + (v.inst == .sax ? 0.011 : 0.008) * sin(TAU * 5.4 * v.t) * vibOn
            v.ph += f * dt
            let p = v.ph - floor(v.ph)
            let saw = p * 2 - 1, pulse = p < 0.32 ? 1.0 : -1.0
            var x = v.inst == .sax ? saw * 0.85 + pulse * 0.15 : saw * 0.55 + pulse * 0.45
            x += white * (v.inst == .sax ? 0.09 : 0.03)
            let cut = v.inst == .sax ? 1500 + 2200 * v.mod + 1500 * v.growl : 1700 + 1400 * v.mod
            let c = lpc(cut, sr)
            v.z1 += c * (x - v.z1); v.z2 += c * (v.z1 - v.z2)
            o = v.z2 * 1.3
            if v.growl > 0 { o *= 1 + 0.35 * sin(TAU * 31 * v.t) }
        case .sax:
            // A tenor sax as a physical model (after Cook's STK Saxofony): breath pushes on a reed, the reed lets
            // air into a conical bore (two delay lines either side of the reed), the bore's reflections push back.
            // vibrato only on held notes, easing in late and slow, the way a tenor player leans into a long tone
            let held = v.t - v.noteStart
            let vibOn = max(0, min(1, (held - 0.28) / 0.35))
            f *= 1 + 0.0045 * sin(TAU * 4.8 * held) * vibOn
            // soft and dark: just above the reed's speaking threshold, swelling a little into long notes
            let swell = min(1, held / 0.6)
            let target = v.t < v.dur ? 0.56 + 0.1 * v.mod + 0.05 * swell + 0.1 * v.growl : 0
            v.breath += (target - v.breath) * (v.t < v.dur ? 0.02 : 0.003)
            var br = v.breath * (1 + 0.17 * white)                            // breath noise rides on the pressure
            if v.growl > 0 { br *= 1 + 0.25 * sin(TAU * 33 * v.t) + 0.12 * white }  // the growl: humming into the horn
            let L = max(8, sr / f - 0.5)
            func tap(_ base: Int, _ w: Int, _ d: Double) -> Double {
                let p = Double(w) - d, fl = floor(p), fr = p - fl
                let i0 = ((Int(fl) % 1024) + 1024) % 1024
                return bore[base + i0] * (1 - fr) + bore[base + (i0 + 1) % 1024] * fr
            }
            let a = tap(0, v.wa, 0.8 * L)
            let filt = 0.5 * (a + v.lp); v.lp = a
            let temp = -0.95 * filt
            let bell = temp - tap(1024, v.wb, 0.2 * L)
            let pd = br - bell
            let reed = max(-1, min(1, 0.7 + 0.3 * pd))
            bore[1024 + v.wb] = temp; v.wb = (v.wb + 1) % 1024
            bore[v.wa] = br - pd * reed - temp; v.wa = (v.wa + 1) % 1024
            let y = bell - v.dcx + 0.995 * v.dcy; v.dcx = bell; v.dcy = y
            // the body: round off the fizz above the reed's buzz, keep the honk
            let c = lpc(1700 + 1500 * v.mod + 500 * swell, sr)
            v.z1 += c * (y - v.z1); v.z2 += c * (v.z1 - v.z2)
            // air through the horn: a breathy hiss that follows the breath, heard most on soft notes
            v.z3 += lpc(3200, sr) * (white - v.z3)
            o = v.z2 * 0.85 + v.z3 * v.breath * 0.09
        case .pad:
            v.ph += f * dt; v.ph2 += f * 1.007 * dt; v.ph3 += f * 0.994 * dt
            let saw = (v.ph - floor(v.ph)) + (v.ph2 - floor(v.ph2)) + (v.ph3 - floor(v.ph3)) - 1.5
            let c = lpc(1100, sr)
            v.z1 += c * (saw - v.z1); v.z2 += c * (v.z1 - v.z2)
            o = v.z2
        case .bell:
            // a DX-style FM bell
            v.ph += f * dt
            o = sin(TAU * v.ph + 2.2 * v.mod * sin(TAU * v.ph * 3.5)) * 0.8 + sin(TAU * v.ph * 2) * 0.15 * v.mod
        case .gtr:
            v.ph += f * dt
            let saw = (v.ph - floor(v.ph)) * 2 - 1
            let c = lpc(500 + 3500 * v.mod, sr)
            v.z1 += c * (saw - v.z1)
            o = v.z1 * 1.4 + white * v.mod * 0.2
        }
        return o * v.env * att * rel * v.vol
    }

    // MARK: Minigame voices

    /// The player's sax note in Beat Machine: a chord tone near what the lead last played.
    func lick() {
        let ns = chordNow.tones.map { chordRoot + $0 }
        var best = leadLast
        var bd = 99
        for n0 in ns { for o in [12, 24, 36] where abs(n0 + o - leadLast) < bd { bd = abs(n0 + o - leadLast); best = n0 + o } }
        tone(.sax, Double(best), 0.17, vol: 0.12, delay: 0)
    }
    /// The choir sings a line; the player sings it back in the same order.
    func choirCall() {
        if callRead > 0 || calls.count >= 4 { calls.removeAll(); callRead = 0 }
        let ladder = [12, 16, 19, 24, 19, 16]
        let m = Double(chordRoot + ladder[calls.count % ladder.count] + 12)
        calls.append(m)
        tone(.pad, m, 0.5, vol: 0.07, delay: 0)
        tone(.pad, m - 12, 0.5, vol: 0.05, delay: 0)
        tone(.lead, m, 0.45, vol: 0.05, delay: 0)
    }
    func choirAnswer() {
        let m = callRead < calls.count ? calls[callRead] : Double(chordRoot + 24)
        callRead += 1
        tone(.lead, m, 0.42, vol: 0.09, delay: 0, scoop: 0.5)
        tone(.pad, m, 0.42, vol: 0.05, delay: 0)
    }
}
