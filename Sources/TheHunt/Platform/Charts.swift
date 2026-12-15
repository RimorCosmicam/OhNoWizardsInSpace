import Foundation

/// Written music: the station themes and the title, composed note by note (not generated).
///
/// Notation
///   lines   "F5:2 G5:2 r:4 | ..."  pitch:length in 16ths, "r" a rest, "|" a bar line (checked).
///           After the length: "!" accent, "~" a small scoop into the note, "^" a big scoop with a growl.
///           The sax is a tenor: it sounds an octave below what is written, the piano plays as written.
///   chords  "Bbmaj7 | C7 | Am7 D7 | ..."  one, two (halves) or four (beats) chords a bar.
///   bass    16 characters a bar, following the chords: R root, 3 5 7 chord tones, o octave, 9 ninth,
///           a/A a step into the next chord from below/above, "-" hold, "." rest.
///   comp    the piano's comping rhythm: x a short stab, X a held chord ("-" holds it).
///   drums   kick lane: x hit, g soft. snare: x hit, g ghost, f flam, c clap, r rim, t m l toms.
///           cymbals: c closed hat, x accented hat, o open, p pedal, R ride, B bell, C crash, s shaker.
enum Chart {
    nonisolated(unsafe) static var problems: [String] = []

    // MARK: Parsing

    static func pitchClass(_ s: Substring) -> (Int, Substring)? {
        guard let f = s.first, let base = ["C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11][String(f)] else { return nil }
        var pc = base
        var rest = s.dropFirst()
        while let c = rest.first, c == "#" || c == "b" { pc += c == "#" ? 1 : -1; rest = rest.dropFirst() }
        return ((pc + 12) % 12, rest)
    }

    static func midi(_ s: Substring) -> Int? {
        guard let (pc, rest) = pitchClass(s), let oct = Int(rest) else { return nil }
        // B#/Cb cross octaves: keep the letter's octave
        let letter = s.first!
        var m = 12 * (oct + 1) + pc
        if letter == "C" && pc == 11 { m -= 12 }
        if letter == "B" && pc == 0 { m += 12 }
        return m
    }

    static func line(_ text: String, _ inst: Instrument, vol: Double = 1, shift: Int = 0, name: String = "", bar: Int = 16) -> [MNote] {
        var out: [MNote] = []
        var at = 0, barN = 0
        for tok in text.split(whereSeparator: { $0 == " " || $0 == "\n" }) {
            if tok == "|" {
                barN += 1
                if at != barN * bar { problems.append("\(name): bar \(barN) ends at \(at), expected \(barN * bar)"); at = barN * bar }
                continue
            }
            let parts = tok.split(separator: ":")
            guard parts.count == 2 else { problems.append("\(name): bad token \(tok)"); continue }
            var lenS = parts[1]
            var accent = false, scoop = 0.0
            while let c = lenS.last, !c.isNumber {
                if c == "!" { accent = true }
                if c == "~" { scoop = 2 }
                if c == "^" { scoop = 5 }
                lenS = lenS.dropLast()
            }
            guard let len = Int(lenS) else { problems.append("\(name): bad length \(tok)"); continue }
            if parts[0] != "r" {
                if let m = midi(parts[0]) {
                    out.append(MNote(at: at, len: len, pitch: m + shift, inst: inst, vol: vol * (accent ? 1.15 : 1), scoop: scoop))
                } else { problems.append("\(name): bad pitch \(tok)") }
            }
            at += len
        }
        return out
    }

    static func chord(_ s: Substring, key: Int) -> Chord {
        guard let (pc, rest) = pitchClass(s) else { problems.append("bad chord \(s)"); return Chord(0, .maj7) }
        let q: ChordQ
        switch rest {
        case "maj7", "": q = .maj7
        case "m7", "m": q = .m7
        case "7": q = .dom7
        case "m7b5": q = .m7b5
        case "7sus", "sus": q = .sus
        case "69": q = .maj69
        case "dim7": q = .dim7
        default: problems.append("bad chord quality \(s)"); q = .maj7
        }
        return Chord(((pc - key) % 12 + 12) % 12, q)
    }

    /// In 5/4 (20 steps) two chords split 3 + 2 beats.
    static func chords(_ text: String, key: Int, bar: Int = 16) -> [Composer.Bar] {
        text.split(separator: "|").map { b in
            let cs = b.split(separator: " ").map { chord($0, key: key) }
            let step = cs.count <= 1 ? bar : (cs.count == 2 ? (bar == 20 ? 12 : bar / 2) : bar / 4)
            return cs.enumerated().map { ($0.offset * step, $0.element) }
        }
    }

    // MARK: Drums

    static let introKick = DrumBar(k: "x.........x.....", s: "................", h: "c.c.c.c.c.c.c.c.", brk: true)
    static let jungle1 = DrumBar(k: "x.x.......x.....", s: "....x..g.g..x..g", h: "c.c.c.c.c.c.c.c.", brk: true)
    static let jungle2 = DrumBar(k: "x.x.......xx....", s: "....x..g.g..x.g.", h: "c.c.c.c.c.c.c.o.", brk: true)
    static let jungleR1 = DrumBar(k: "x.x.......x.....", s: "....x..g.g..x..g", h: "R.R.R.R.R.R.R.R.", brk: true)
    static let jungleR2 = DrumBar(k: "x.x.......xx....", s: "....x..g.g..x.g.", h: "R.R.R.R.R.R.R.B.", brk: true)
    static let jungleFill = DrumBar(k: "x.x.......x.....", s: "....x..g.g..xgxx", h: "c.c.c.c.c.c.....", brk: true)
    static let halfTime = DrumBar(k: "x.........x.....", s: "........x.......", h: "R.R.R.R.R.R.R.R.", brk: true)
    static let halfFill = DrumBar(k: "x.........x.....", s: "........x...xxxx", h: "R.R.R.R.R.......", brk: true)

    static let funkIntro = DrumBar(k: "x..x..x...x..x..", s: "................", h: "cccccccccccccco.")
    static let funk1 = DrumBar(k: "x..x..x...x..x..", s: "....x..g.g..x..g", h: "cccccccccccccco.")
    static let funk2 = DrumBar(k: "x..x......xx..x.", s: "....x..g.g..x.g.", h: "cccccccccccccco.")
    static let funkRide = DrumBar(k: "x..x..x...x..x..", s: "....x..g.g..x..g", h: "R.RRR.RRR.RRR.RR")
    static let funkFill = DrumBar(k: "x..x..x.........", s: "....x..g.gttmmll", h: "ccccccccc.......")

    static let houseIntro = DrumBar(k: "x...x...x...x...", s: "................", h: "..o...o...o...o.")
    static let house1 = DrumBar(k: "x...x...x...x...", s: "....c.......c...", h: "c.o.c.o.c.o.c.oc")
    static let house2 = DrumBar(k: "x...x...x...x.x.", s: "....c.......c..g", h: "c.o.c.o.c.o.c.o.")
    static let houseRide = DrumBar(k: "x...x...x...x...", s: "....c.......c...", h: "RcRoRcRoRcRoRcRo")
    static let houseFill = DrumBar(k: "x...x...x...x...", s: "....c...g.g.xxxx", h: "c.o.c.o.c.......")

    static let sambaIntro = DrumBar(k: "x..x..x.x..x..x.", s: "................", h: "s.ss.ss.s.ss.ss.")
    static let samba1 = DrumBar(k: "x..x..x.x..x..x.", s: "r..r..r...r.r...", h: "s.ss.ss.s.ss.ss.")
    static let samba2 = DrumBar(k: "x..x..x.x..x..x.", s: "..r..r....r..r..", h: "s.ss.ss.s.ss.so.")
    static let sambaFill = DrumBar(k: "x..x..x.........", s: "r..r..r.t.t.m.ll", h: "s.ss.ss.........")

    // MARK: Building

    struct Theme {
        var name: String
        var key: Int                // MIDI pitch class root used for the chords (in the sax's written octave: 60...71)
        var bpm: Double
        var swing: Double
        var introChords: String
        var aChords: String, aTune: String
        var bChords: String, bSax: String, bPiano: String
        var solo: String
        var introBass: String, aBass: String, bBass: String, soloBass: String
        var aComp: String, bComp: String, soloComp: String
        var intro: [DrumBar], a: [DrumBar], b: [DrumBar], soloDrums: [DrumBar]
        var fill: DrumBar, bFill: DrumBar
        var meter = 16              // 16ths per bar: 16 is 4/4, 20 is 5/4 (riffs and drum lanes are this long)
        var title = ""              // for the Journal's music room
        var after = ""              // the classic it's arranged after
        var note = ""               // the wizard's sleeve note
    }

    static func noteName(_ pc: Int) -> String { ["C", "Db", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"][((pc % 12) + 12) % 12] }
    static let deckUp = [0, 2, 3], deckBpm: [Double] = [0, 6, 14]

    /// The band grows deck by deck: drums and bass, then the piano, then (fastest of all) the sax.
    static func build(_ t: Theme, deck: Int) -> Song {
        let up = deckUp[min(2, deck)]                          // each deck climbs a little higher
        let key = t.key + up
        let piano = deck >= 1, sax = deck >= 2
        func sec(_ kind: Section.Kind, _ ch: String, drums: [DrumBar], fill: DrumBar?, bass: String, comp: String, notes: [MNote]) -> Section {
            var s = Section(kind: kind, bars: chords(ch, key: t.key, bar: t.meter))
            s.bar = t.meter; s.drums = drums; s.drumFill = fill; s.bassRiff = bass; s.compRiff = piano ? comp : ""
            s.notes = notes.map { var n = $0; n.pitch += up; return n }
            s.fill = -1; s.groove = -1; s.bassPat = -1; s.comp = -1
            return s
        }
        // who carries the tune: nobody on deck 1 (the bass and drums are the tune), the piano on deck 2, the sax on deck 3
        let lead: Instrument? = sax ? .sax : (piano ? .piano : nil)
        func melody(_ text: String, _ name: String, vol: Double = 1) -> [MNote] {
            guard let lead else { return [] }
            return line(text, lead, vol: lead == .piano ? 0.85 * vol : vol, name: t.name + " " + name, bar: t.meter)
        }
        let tune = melody(t.aTune, "A")
        let doubled = sax ? line(t.aTune, .piano, vol: 0.45, name: t.name + " A", bar: t.meter) : []

        var intro = sec(.intro, t.introChords, drums: t.intro, fill: t.fill, bass: t.introBass, comp: t.aComp, notes: [])
        intro.phrase = 4; intro.crash = false
        let a = sec(.verse, t.aChords, drums: t.a, fill: t.fill, bass: t.aBass, comp: t.aComp, notes: tune)
        var a2 = sec(.chorus, t.aChords, drums: t.a, fill: t.fill, bass: t.aBass, comp: t.aComp, notes: tune + doubled)
        a2.crash = false
        let b = sec(.bridge, t.bChords, drums: t.b, fill: t.bFill, bass: t.bBass, comp: t.bComp,
                    notes: melody(t.bSax, "B") + (piano ? line(t.bPiano, .piano, vol: 0.85, name: t.name + " B piano", bar: t.meter) : []))
        let solo = sec(.solo, t.aChords, drums: t.soloDrums, fill: t.fill, bass: t.soloBass, comp: t.soloComp, notes: melody(t.solo, "solo"))
        let last = sec(.chorus, t.aChords, drums: t.a, fill: t.fill, bass: t.aBass, comp: t.aComp, notes: tune + doubled)

        var song = Song(bpm: t.bpm + deckBpm[min(2, deck)], key: key, shuffle: t.swing, sections: [intro, a, a2, b, solo, last], loopTo: 1, soloSeed: 1, craze: 0.5)
        song.written = true
        return song
    }

    static func station(_ s: Int, deck: Int) -> Song { build(themes[((s % themes.count) + themes.count) % themes.count], deck: deck) }

    static func title() -> Song { build(titleTheme, deck: 2) }

    /// The music room's numbering: 0 the title, then the stations.
    static func theme(track i: Int) -> Theme { i == 0 ? titleTheme : themes[(i - 1) % themes.count] }

    /// Run every chart through the parser and report bars that don't add up.
    static func check() -> [String] {
        problems = []
        for t in [titleTheme] + themes {
            for d in 0..<3 {
                let s = build(t, deck: d)
                for sec in s.sections where sec.notes.contains(where: { $0.at + $0.len > sec.steps }) {
                    problems.append("\(t.name): a note runs past the end of a \(sec.kind) section")
                }
                for sec in s.sections {
                    for (lane, str) in [("bass", sec.bassRiff), ("comp", sec.compRiff)] where !str.isEmpty && str.count != t.meter { problems.append("\(t.name): \(lane) riff is \(str.count) long") }
                    for d in sec.drums + [sec.drumFill].compactMap({ $0 }) where d.k.count != t.meter || d.s.count != t.meter || d.h.count != t.meter {
                        problems.append("\(t.name): a drum bar isn't 16 wide (\(d.k.count)/\(d.s.count)/\(d.h.count))")
                    }
                }
                if s.sections[1].bars.count != 8 || s.sections[3].bars.count != 8 { problems.append("\(t.name): A or B isn't 8 bars") }
            }
        }
        return problems
    }

    // MARK: The songs

    /// "Oh No! Wizards in Space": the title. Cheeky and heroic, a jungle break under a sax hook.
    static let titleTheme = Theme(
        name: "Title", key: 65, bpm: 152, swing: 0.2,
        introChords: "Fmaj7 | Fmaj7 | Bbmaj7 | C7",
        aChords: "Bbmaj7 | C7 | Am7 | Dm7 | Gm7 | C7 | Fmaj7 | Fmaj7 A7",
        aTune: """
        r:2 F5:2 G5:2 A5:2 r:2 C6:3 A5:3 | G5:4 E5:2 C5:2 r:4 D5:2 E5:2 |
        r:2 F5:2 G5:2 A5:2 r:2 C6:3 D6:3 | C6:6 A5:2 F5:4 r:4 |
        r:2 Bb5:2 A5:2 G5:2 r:2 F5:2 G5:2 Bb5:2 | A5:2 G5:2 F5:2 E5:2 G5:4 Bb5:4 |
        A5:6 G5:2 F5:4 r:2 C5:2 | F5:8 r:4 E5:2 C#5:2 |
        """,
        bChords: "Dm7 | G7 | Cmaj7 | Am7 | Dm7 | G7 | Bbmaj7 | C7sus C7",
        bSax: """
        r:16 | r:4 B5:2 A5:2 G5:2 F5:2 D5:4 | r:16 | r:4 C6:2 B5:2 A5:2 G5:2 E5:4 |
        r:16 | r:4 F5:2 G5:2 A5:2 B5:2 D6:4 | D6:4 C6:2 A5:2 F5:4 D5:4 | E5:2 F5:2 G5:4 Bb5:4 C6:4 |
        """,
        bPiano: """
        D5:2 F5:2 A5:2 C6:2 A5:2 F5:2 r:4 | r:16 | E5:2 G5:2 B5:2 D6:2 B5:2 G5:2 r:4 | r:16 |
        D5:2 F5:2 A5:2 C6:2 D6:2 F6:2 r:4 | r:16 | D6:4 C6:2 A5:2 F5:4 D5:4 | E5:2 F5:2 G5:4 Bb5:4 C6:4 |
        """,
        solo: """
        r:4 C6:4~ A5:2 G5:2 F5:4 | E5:8 r:4 G5:2 Bb5:2 | r:4 C6:4~ A5:2 G5:2 E5:4 | F5:6 E5:2 D5:8 |
        r:2 D6:6~ C6:2 Bb5:2 A5:4 | G5:4 Bb5:4 E6:6^ r:2 | C6:8 A5:4 F5:4 | G5:8 r:2 E5:2 G5:2 C#6:2 |
        """,
        introBass: "R-.R..o.5-.7..a.", aBass: "R-.R..o.5-.7..a.", bBass: "R.R.o.R.5.R.o.a.", soloBass: "R---5---o---a---",
        aComp: "x..x..x...x.x...", bComp: "X-------x..x....", soloComp: "x..x..x..x..x.x.",
        intro: [introKick, introKick, jungle1], a: [jungle1, jungle2], b: [halfTime], soloDrums: [jungleR1, jungleR2],
        fill: jungleFill, bFill: halfFill,
        title: "Oh No! Wizards in Space", after: "the title theme, my own",
        note: "My theme. I wrote it in the bath, with a sponge for a conductor. It plays while you decide where to go next.")

    // 5/4 kit for Meridian: a 3 + 2 feel on the break kit
    static let fiveIntro = DrumBar(k: "x...........x.......", s: "....................", h: "R...R.RRR...R.RRR...", brk: true)
    static let five1 = DrumBar(k: "x.....x.....x.......", s: "....g...x..g....x...", h: "R...R.RRR...R.RRR...", brk: true)
    static let five2 = DrumBar(k: "x.....x...x.x.......", s: "....g...x..g....x.gg", h: "R...R.RRR...R.RRR.o.", brk: true)
    static let fiveFill = DrumBar(k: "x.....x.............", s: "....g...x..gttmmllxx", h: "R...R.RR............", brk: true)
    static let fiveHalf = DrumBar(k: "x...........x.......", s: "........x.......x...", h: "R.R.R.R.R.R.R.R.R.R.", brk: true)

    /// One jazz classic per station, played as space jazz. The public-domain tunes keep their melodies;
    /// Giant Steps and Take Five are still under copyright, so those two borrow the changes and the meter
    /// (which anyone may use) under heads written here.
    static let themes: [Theme] = [
        // Kestrel: "When the Saints Go Marching In" (traditional) as a funk shuffle
        Theme(
            name: "Saints", key: 65, bpm: 138, swing: 0.28,
            introChords: "Fmaj7 | Fmaj7 | Bbmaj7 | C7",
            aChords: "Fmaj7 | Fmaj7 | Fmaj7 | C7 | Fmaj7 | F7 | Bbmaj7 | C7 Fmaj7",
            aTune: """
            r:4 F5:2 A5:2 Bb5:2 C6:6 | r:4 F5:2 A5:2 Bb5:2 C6:6 |
            r:4 F5:2 A5:2 Bb5:2 C6:4 A5:2 | F5:4 A5:4 G5:8 |
            r:2 A5:2 A5:2 G5:2 F5:4 F5:2 A5:2 | C6:4 C6:2 Bb5:6 r:4 |
            r:2 A5:2 Bb5:2 C6:2 A5:4 F5:4 | G5:8 F5:8 |
            """,
            bChords: "Bbmaj7 | Bbmaj7 | Fmaj7 | Fmaj7 | G7 | G7 | C7sus | C7",
            bSax: """
            r:16 | r:4 D6:2 C6:2 Bb5:2 A5:2 F5:4 | r:16 | r:4 C6:2 A5:2 G5:2 F5:2 C5:4 |
            r:16 | r:4 F6:2 D6:2 B5:2 G5:2 F5:4 | E5:2 G5:2 Bb5:2 C6:2 D6:4 Bb5:4 | C6:2 E6:2 G6:2 Bb6:2 A6:8^ |
            """,
            bPiano: """
            Bb5:2 D6:2 F6:2 A6:2 F6:2 D6:2 r:4 | r:16 | A5:2 C6:2 F6:2 A6:2 F6:2 C6:2 r:4 | r:16 |
            G5:2 B5:2 D6:2 F6:2 D6:2 B5:2 r:4 | r:16 | r:16 | r:16 |
            """,
            solo: """
            r:2 C6:6~ A5:4 F5:4 | A5:4 C6:4 F6:8 | r:2 D6:6~ C6:4 A5:4 | G5:8 E5:4 Bb5:4 |
            r:4 A5:4 C6:4 F6:4 | Eb6:8~ C6:4 A5:4 | D6:6 C6:2 A5:4 F5:4 | G5:4 E5:4 F5:8 |
            """,
            introBass: "R.oR..7.R..5o.a.", aBass: "R.oR..7.R..5o.a.", bBass: "R..R..o.5..R.7a.", soloBass: "R---5---o---a---",
            aComp: "..x..x...x..x...", bComp: "X-------x..x.x..", soloComp: "x..x..x...x.x...",
            intro: [funkIntro, funkIntro, funk1], a: [funk1, funk2], b: [funk1, funk2], soloDrums: [funkRide],
            fill: funkFill, bFill: funkFill,
            title: "When the Saints Go Marching Out", after: "after When the Saints Go Marching In (traditional)",
            note: "A hymn for the airlock. The miners hum it while they dig. I hum it while they float past the window."),

        // Halcyon: "I Got Rhythm" (Gershwin, 1930) on the rhythm changes, four on the floor
        Theme(
            name: "Rhythm", key: 70, bpm: 146, swing: 0.18,
            introChords: "Bbmaj7 G7 | Cm7 F7 | Bbmaj7 G7 | Cm7 F7",
            aChords: "Bbmaj7 G7 | Cm7 F7 | Bbmaj7 G7 | Cm7 F7 | Bbmaj7 Bb7 | Ebmaj7 Edim7 | Bbmaj7 F7 | Bbmaj7",
            aTune: """
            F5:3 G5:3 Bb5:2 C6:8 | r:8 Eb6:2 D6:2 C6:2 A5:2 |
            G5:3 Bb5:3 C6:2 Eb6:8 | r:8 F6:2 Eb6:2 D6:2 C6:2 |
            D6:3 D6:3 C6:2 Bb5:2 Ab5:6 | G5:4 Bb5:4 Db6:4 Bb5:4 |
            C6:3 Bb5:3 G5:2 F5:4 Eb6:4 | D6:8 r:8 |
            """,
            bChords: "D7 | D7 | G7 | G7 | C7 | C7 | F7 | F7",
            bSax: """
            F#6:6 E6:2 D6:4 C6:4 | A5:8 r:8 | B5:6 A5:2 G5:4 F5:4 | D5:8 r:8 |
            E6:6 D6:2 C6:4 Bb5:4 | G5:8 r:8 | A5:4 C6:4 Eb6:4 F6:4 | G6:4 F6:2 Eb6:2 C6:4 A5:4 |
            """,
            bPiano: """
            r:16 | r:8 A6:2 F#6:2 D6:4 | r:16 | r:8 F6:2 D6:2 B5:4 |
            r:16 | r:8 E6:2 C6:2 G5:4 | r:16 | r:16 |
            """,
            solo: """
            r:2 D6:6~ C6:4 B5:4 | C6:8 A5:8 | r:2 F6:6~ D6:4 B5:4 | Eb6:8 C6:4 A5:4 |
            r:4 D6:4 F6:4 Ab6:4 | G6:8 Db6:8 | D6:6 C6:2 A5:4 Eb6:4 | D6:12 r:4 |
            """,
            introBass: "R.o.R.o.R.o.R.oa", aBass: "R.o.R.o.R.o.R.oa", bBass: "R---o.R.5.R.o.a.", soloBass: "R.o.R.o.R.o.R.oa",
            aComp: "x..x..x...x..x..", bComp: "X---x..x..x.x...", soloComp: "x..x..x...x..x..",
            intro: [houseIntro, houseIntro, house1], a: [house1, house2], b: [houseRide], soloDrums: [house1, house2],
            fill: houseFill, bFill: houseFill,
            title: "I Got Rhythm (and a Wand)", after: "after I Got Rhythm (George Gershwin, 1930)",
            note: "Gershwin wrote it for a Broadway show. I play it for a lab so clean you could eat off the scientists."),

        // Meridian: a 5/4 vamp in E-flat minor, the way Take Five sits, with a head of my own
        Theme(
            name: "Five", key: 63, bpm: 160, swing: 0.2,
            introChords: "Ebm7 Bbm7 | Ebm7 Bbm7 | Ebm7 Bbm7 | Ebm7 Bbm7",
            aChords: "Ebm7 Bbm7 | Ebm7 Bbm7 | Ebm7 Bbm7 | Ebm7 Bbm7 | Ebm7 Bbm7 | Ebm7 Bbm7 | Ebm7 Bbm7 | Ebm7 Bbm7",
            aTune: """
            Gb6:6 F6:2 Db6:4 Bb5:4 r:4 | Ab5:2 Bb5:2 Db6:2 Eb6:6 r:8 |
            Gb6:6 F6:2 Db6:4 Eb6:4 r:4 | Db6:2 Bb5:2 Ab5:2 Gb5:6 r:8 |
            Bb5:4 Db6:4 Eb6:4 F6:4 Gb6:4 | F6:6 Db6:2 Bb5:4 r:8 |
            Eb6:2 Gb6:2 Ab6:2 Bb6:6 Ab6:4 Gb6:4 | F6:8 Db6:4 r:8 |
            """,
            bChords: "Bmaj7 | Abm7 | Bbm7 | Ebm7 | Abm7 | Db7 | Gbmaj7 | F7",
            bSax: """
            D#6:8 C#6:4 A#5:4 F#5:4 | Eb6:8 B5:4 Ab5:8 | Db6:4 F6:4 Ab6:8 F6:4 | Gb6:12 r:8 |
            B5:4 Eb6:4 Gb6:8 Eb6:4 | F6:4 Ab6:4 B6:4 Ab6:4 F6:4 | F6:8 Db6:4 Bb5:8 | A5:4 C6:4 Eb6:4 F6:4 A6:4 |
            """,
            bPiano: """
            r:20 | r:20 | r:20 | r:12 Bb5:2 Db6:2 Eb6:4 |
            r:20 | r:20 | r:20 | r:20 |
            """,
            solo: """
            r:2 Bb5:6~ Db6:4 Eb6:8 | Db6:8 Bb5:4 F5:8 | r:2 Eb6:6~ Gb6:4 F6:8 | Eb6:4 Db6:4 Bb5:4 Ab5:8 |
            r:4 Gb6:8^ F6:4 Eb6:4 | Db6:12 F6:8 | r:2 Bb6:6~ Ab6:4 Gb6:4 F6:4 | Eb6:12 r:8 |
            """,
            introBass: "R-----5---o-R---5---", aBass: "R-----5---o-R---5---", bBass: "R-----5-----R---a---", soloBass: "R-----5---o-R---5---",
            aComp: "X-----x---x-X---x---", bComp: "X-----------X-------", soloComp: "x.....x...x.x...x...",
            intro: [fiveIntro, fiveIntro, five1], a: [five1, five2], b: [fiveHalf], soloDrums: [five1, five2],
            fill: fiveFill, bFill: fiveFill, meter: 20,
            title: "Take Five Airlocks", after: "in 5/4 like Take Five (Paul Desmond, 1959): the vamp's feel, my own tune",
            note: "Five beats to the bar. Security can't march to it, which is the whole point. They trip on beat four."),

        // Halo: the choro "Tico-Tico no Fubá" (Zequinha de Abreu, 1917) as samba fusion
        Theme(
            name: "Tico", key: 69, bpm: 150, swing: 0.1,
            introChords: "Am7 | Am7 | E7 | E7",
            aChords: "Am7 | Am7 | E7 | E7 | Dm7 | Am7 | E7 | Am7",
            aTune: """
            E5:1 D#5:1 E5:1 F5:1 E5:2 C6:2 B5:1 A#5:1 B5:1 C6:1 B5:2 A5:2 | G#5:2 A5:2 C6:2 E6:2 A6:4 r:4 |
            D#5:1 E5:1 D#5:1 E5:1 G#5:2 B5:2 D6:2 C6:1 B5:1 A5:2 G#5:2 | B5:4 E6:4 D6:4 r:4 |
            A5:1 G#5:1 A5:1 B5:1 C6:2 D6:2 F6:2 E6:2 D6:2 C6:2 | E6:4 C6:2 A5:2 E5:4 r:4 |
            F5:1 E5:1 D#5:1 E5:1 G#5:2 B5:2 D6:2 F6:2 E6:2 D6:2 | C6:2 B5:2 A5:8 r:4 |
            """,
            bChords: "Amaj7 | Amaj7 | F#m7 | F#m7 | Bm7 | E7 | Amaj7 | E7",
            bSax: """
            C#6:6 E6:2 A6:8 | G#6:4 E6:4 C#6:8 | A5:6 C#6:2 F#6:8 | E6:4 C#6:4 A5:8 |
            B5:4 D6:4 F#6:4 A6:4 | G#6:6 F#6:2 E6:4 D6:4 | C#6:12 r:4 | B5:2 D6:2 E6:2 G#6:2 B6:8 |
            """,
            bPiano: """
            r:8 E6:1 F#6:1 E6:1 C#6:1 A5:4 | r:16 | r:8 C#6:1 D6:1 C#6:1 A5:1 F#5:4 | r:16 |
            r:16 | r:16 | r:12 B5:1 C#6:1 D6:1 E6:1 | r:16 |
            """,
            solo: """
            r:2 E6:6~ C6:4 A5:4 | B5:4 C6:4 E6:8 | r:2 G#5:6~ B5:4 D6:4 | F6:8^ E6:8 |
            r:2 F6:6~ D6:4 A5:4 | C6:8 E6:8 | r:2 D6:6 B5:4 G#5:4 | A5:12 r:4 |
            """,
            introBass: "R..5R..5R..5R.a.", aBass: "R..5R..5R..5R.a.", bBass: "R..R..5.o..R.5a.", soloBass: "R..5R..5R..5R.a.",
            aComp: "x.x..x.x.x..x.x.", bComp: "x.x..x.x.x..x.x.", soloComp: "x..x..x...x.x...",
            intro: [sambaIntro, sambaIntro, samba1], a: [samba1, samba2], b: [samba1, samba2], soloDrums: [samba1, samba2],
            fill: sambaFill, bFill: sambaFill,
            title: "Tico-Tico in Orbit", after: "after the choro Tico-Tico no Fubá (Zequinha de Abreu, 1917)",
            note: "A Brazilian choro for a five-star resort. The notes hop about like a sparrow in the fruit bowl, and so do I."),

        // Erebus: the Coltrane changes (keys a major third apart, two beats each), the way Giant Steps runs, with a head of my own
        Theme(
            name: "Leaps", key: 71, bpm: 166, swing: 0.15,
            introChords: "Bmaj7 D7 | Gmaj7 Bb7 | Ebmaj7 | C#m7 F#7",
            aChords: "Bmaj7 D7 | Gmaj7 Bb7 | Ebmaj7 | Am7 D7 | Gmaj7 Bb7 | Ebmaj7 F#7 | Bmaj7 | Fm7 Bb7",
            aTune: """
            D#5:2 F#5:2 B5:4 C6:2 A5:2 F#5:4 | B5:2 D6:2 G6:4 F6:2 D6:2 Bb5:4 |
            Eb6:6 D6:2 Bb5:4 G5:4 | r:2 A5:2 C6:2 E6:2 D6:2 C6:2 A5:2 F#5:2 |
            G5:2 B5:2 D6:4 Bb5:2 D6:2 F6:4 | Eb6:2 Bb5:2 G5:4 A#5:2 C#6:2 E6:4 |
            D#6:6 C#6:2 B5:8 | r:2 C6:2 Ab5:2 F5:2 D5:2 F5:2 Ab5:2 C6:2 |
            """,
            bChords: "Ebmaj7 | Am7 D7 | Gmaj7 | C#m7 F#7 | Bmaj7 | Fm7 Bb7 | Ebmaj7 | C#m7 F#7",
            bSax: """
            G5:4 Bb5:4 Eb6:6 r:2 | E6:2 C6:2 A5:4 F#5:2 A5:2 C6:4 | B5:6 A5:2 G5:4 D5:4 | E5:2 G#5:2 B5:4 A#5:2 C#6:2 E6:4 |
            D#6:8 B5:4 F#5:4 | Ab5:2 C6:2 Eb6:4 D6:2 Bb5:2 F5:4 | G5:6 Bb5:2 Eb6:8 | r:2 E6:2 C#6:2 G#5:2 A#5:2 C#6:2 E6:2 F#6:2 |
            """,
            bPiano: """
            r:12 Eb6:2 G6:2 | r:16 | r:12 D6:2 B5:2 | r:16 |
            r:8 F#6:2 D#6:2 B5:4 | r:16 | r:8 G6:2 Eb6:2 Bb5:4 | r:16 |
            """,
            solo: """
            r:2 B5:6~ A5:2 F#5:2 D5:4 | B5:8 D6:4 F6:4 | Eb6:6~ D6:2 Bb5:8 | r:4 C6:2 E6:2 F#6:4 D6:4 |
            G6:8^ F6:4 D6:4 | Eb6:4 Bb5:4 A#5:4 C#6:4 | B5:12 r:4 | r:2 Ab5:2 C6:2 Eb6:2 D6:4 F6:4 |
            """,
            introBass: "R---3---R---a---", aBass: "R---3---R---a---", bBass: "R---5---R---a---", soloBass: "R-.R5-..R-.Ra-..",
            aComp: "x..x....x..x....", bComp: "X-------X-------", soloComp: "x.....x.x.....x.",
            intro: [introKick, introKick, jungle1], a: [jungle1, jungle2], b: [jungle1, jungle2], soloDrums: [jungleR1, jungleR2],
            fill: jungleFill, bFill: jungleFill,
            title: "Giant Leaps", after: "on the Coltrane changes of Giant Steps (John Coltrane, 1959), my own tune",
            note: "The key jumps every two beats. Nobody in a black site can keep up. I can. Mostly."),
        // Boreas: a cool bossa on the Autumn Leaves changes, with a head of my own
        Theme(
            name: "Cold", key: 67, bpm: 132, swing: 0.12,
            introChords: "Cm7 | F7 | Bbmaj7 | Ebmaj7",
            aChords: "Cm7 | F7 | Bbmaj7 | Ebmaj7 | Am7b5 | D7 | Gm7 | Gm7",
            aTune: """
            r:2 Eb5:2 F5:2 G5:2 Bb5:6 G5:2 | A5:4 F5:2 Eb5:2 C5:8 |
            r:2 D5:2 Eb5:2 F5:2 A5:6 F5:2 | G5:4 Eb5:2 D5:2 Bb4:8 |
            r:2 C5:2 D5:2 Eb5:2 G5:4 A5:4 | F#5:4 A5:2 C6:2 D6:4 C6:4 |
            Bb5:6 A5:2 G5:4 D5:4 | G5:8 r:4 D5:2 F5:2 |
            """,
            bChords: "Ebmaj7 | Ebmaj7 | Am7b5 | D7 | Gm7 | Gm7 | Cm7 | D7",
            bSax: """
            r:16 | r:4 G5:2 Bb5:2 D6:2 Eb6:2 G6:4 | r:16 | r:4 F#5:2 A5:2 C6:2 D6:2 F#6:4 |
            Bb5:4 A5:2 G5:2 D6:8 | r:4 G5:2 A5:2 Bb5:2 C6:2 D6:4 | Eb6:6 D6:2 C6:4 G5:4 | F#5:4 A5:4 C6:4 D6:4 |
            """,
            bPiano: """
            Eb5:2 G5:2 Bb5:2 D6:2 Bb5:2 G5:2 r:4 | r:16 | C5:2 Eb5:2 G5:2 A5:2 G5:2 Eb5:2 r:4 | r:16 |
            r:16 | r:16 | r:16 | r:16 |
            """,
            solo: """
            r:2 G5:6~ F5:2 Eb5:2 C5:4 | A5:4 C6:4 Eb6:8 | r:2 F5:6~ D5:4 Bb4:4 | G5:8 Eb6:4 D6:4 |
            r:4 C6:4 Eb6:4 G6:4 | F#6:8 D6:4 A5:4 | Bb5:6 A5:2 G5:4 D5:4 | G5:12 r:4 |
            """,
            introBass: "R..5R..5R..5R.a.", aBass: "R..5R..5R..5R.a.", bBass: "R..R..5.o..R.5a.", soloBass: "R..5R..5R..5R.a.",
            aComp: "x.x..x.x.x..x.x.", bComp: "X-------x..x....", soloComp: "x..x..x...x.x...",
            intro: [sambaIntro, sambaIntro, samba1], a: [samba1, samba2], b: [halfTime], soloDrums: [samba1, samba2],
            fill: sambaFill, bFill: halfFill,
            title: "Cold Feet", after: "on the changes of Autumn Leaves (Joseph Kosma, 1945), my own tune",
            note: "Everyone on an ice relay moves at the speed of a glacier, so I wrote them a bossa nova to shuffle to."),

        // Jubilee: a circus march, oom-pah and chromatic, in the style of Entry of the Gladiators, my own tune
        Theme(
            name: "Circus", key: 60, bpm: 172, swing: 0,
            introChords: "C | G7 | C | G7",
            aChords: "C | C | G7 | G7 | G7 | G7 | C | C",
            aTune: """
            E5:2 D#5:2 E5:2 G5:2 C6:4 G5:4 | A5:2 G#5:2 A5:2 C6:2 E6:4 C6:4 |
            D6:2 C#6:2 D6:2 F6:2 B5:4 G5:4 | F5:2 E5:2 D5:2 B4:2 G4:8 |
            D6:2 C#6:2 D6:2 F6:2 G6:4 F6:4 | E6:2 D6:2 C6:2 B5:2 A5:4 B5:4 |
            C6:4 G5:2 E5:2 G5:2 E5:2 C5:4 | C5:4 r:4 G5:2 A5:2 B5:4 |
            """,
            bChords: "F | F | C | C | D7 | D7 | G7 | G7",
            bSax: """
            A5:6 G5:2 F5:4 C5:4 | A5:4 C6:4 F6:8 | E6:6 D6:2 C6:4 G5:4 | E5:4 G5:4 C6:8 |
            F#5:2 A5:2 D6:4 F#6:2 E6:2 D6:4 | C6:4 A5:4 F#5:8 | G5:2 B5:2 D6:2 F6:2 G6:8 | F6:2 E6:2 D6:2 C6:2 B5:4 G5:4 |
            """,
            bPiano: """
            r:8 F5:2 A5:2 C6:4 | r:16 | r:8 E5:2 G5:2 C6:4 | r:16 |
            r:8 D5:2 F#5:2 A5:4 | r:16 | r:16 | r:16 |
            """,
            solo: """
            r:2 G5:2 C6:2 E6:2 G6:8 | E6:4 C6:4 A5:8 | r:2 F5:2 B5:2 D6:2 F6:8 | D6:4 B5:4 G5:8 |
            r:2 D6:2 F6:2 G6:2 B6:8 | A6:4 G6:4 F6:4 D6:4 | E6:6 D6:2 C6:4 G5:4 | C6:12 r:4 |
            """,
            introBass: "R...5...R...5.a.", aBass: "R...5...R...5.a.", bBass: "R...5...R...5...", soloBass: "R.5.R.5.R.5.R.5a",
            aComp: "..x...x...x...x.", bComp: "..x...x...x...x.", soloComp: "..x...x...x..xx.",
            intro: [houseIntro, houseIntro, house1], a: [house1, house2], b: [house1, house2], soloDrums: [houseRide],
            fill: houseFill, bFill: houseFill,
            title: "Entry of the Wizards", after: "in the style of Entry of the Gladiators (Julius Fucik, 1897), my own tune",
            note: "Every circus has this song. Now every circus has a wizard. The clowns are not happy about either."),

        // Kharon: a dark minor tune for the Syndicate, on a jungle break
        Theme(
            name: "Syndicate", key: 62, bpm: 162, swing: 0.12,
            introChords: "Dm7 | Dm7 | Bbmaj7 | A7",
            aChords: "Dm7 | A7 | Dm7 | Gm7 | Dm7 | Bbmaj7 | A7 | Dm7",
            aTune: """
            A5:4 D6:2 E6:2 F6:6 E6:2 | C#6:4 A5:4 E5:8 |
            r:2 D5:2 F5:2 A5:2 D6:4 F6:4 | E6:2 D6:2 Bb5:4 G5:8 |
            A5:4 D6:2 E6:2 F6:4 A6:4 | G6:2 F6:2 D6:4 Bb5:8 |
            C#6:2 E6:2 G6:4 F6:2 E6:2 C#6:4 | D6:12 r:4 |
            """,
            bChords: "Gm7 | Gm7 | Dm7 | Dm7 | Bbmaj7 | A7 | Dm7 | A7",
            bSax: """
            r:16 | r:4 Bb5:2 A5:2 G5:2 F5:2 D5:4 | r:16 | r:4 F5:2 A5:2 D6:2 E6:2 F6:4 |
            D6:6 C6:2 Bb5:4 F5:4 | E5:4 G5:4 C#6:8 | D6:4 F6:4 A6:8 | G6:2 F6:2 E6:2 C#6:2 A5:8 |
            """,
            bPiano: """
            G5:2 Bb5:2 D6:2 F6:2 D6:2 Bb5:2 r:4 | r:16 | F5:2 A5:2 D6:2 F6:2 D6:2 A5:2 r:4 | r:16 |
            r:16 | r:16 | r:16 | r:16 |
            """,
            solo: """
            r:2 F6:6~ E6:2 D6:2 A5:4 | C#6:8 E6:4 G6:4 | r:2 D6:6~ F6:4 A6:4 | G6:8 Bb5:8 |
            r:4 A5:4 D6:4 F6:4 | Bb6:8^ F6:4 D6:4 | E6:6 C#6:2 A5:4 G5:4 | F5:4 E5:4 D5:8 |
            """,
            introBass: "R-.R..o.5-.R..a.", aBass: "R-.R..o.5-.R..a.", bBass: "R.R.o.R.5.R.o.a.", soloBass: "R---5---o---a---",
            aComp: "X.....x...x.....", bComp: "X-------x..x....", soloComp: "x..x..x..x..x.x.",
            intro: [introKick, introKick, jungle1], a: [jungle1, jungle2], b: [halfTime], soloDrums: [jungleR1, jungleR2],
            fill: jungleFill, bFill: halfFill,
            title: "Red Carpet, Black Gloves", after: "my own tune, in a minor key for the Syndicate",
            note: "The Syndicate plays it at their parties. Nobody dances. They just nod, slowly, at somebody across the room."),

        // Tartarus: "In the Hall of the Mountain King" (Grieg, 1875) as plasma funk
        Theme(
            name: "Mountain", key: 71, bpm: 150, swing: 0.1,
            introChords: "Bm7 | Bm7 | F#7 | F#7",
            aChords: "Bm7 | F#7 | Bm7 | Bm7 F#7 | Bm7 | F#7 | Bm7 | F#7 Bm7",
            aTune: """
            B5:2 C#6:2 D6:2 E6:2 F#6:2 D6:2 F#6:4 | F6:2 C#6:2 F6:4 E6:2 C6:2 E6:4 |
            B5:2 C#6:2 D6:2 E6:2 F#6:2 D6:2 F#6:2 B6:2 | A6:2 F#6:2 D6:2 F#6:2 A6:8 |
            B5:2 C#6:2 D6:2 E6:2 F#6:2 D6:2 F#6:4 | F6:2 C#6:2 F6:4 E6:2 C6:2 E6:4 |
            B5:2 C#6:2 D6:2 E6:2 F#6:2 D6:2 F#6:2 B6:2 | A6:2 F#6:2 D6:2 F#6:2 B5:8 |
            """,
            bChords: "F#m7 | C#7 | F#m7 | F#m7 C#7 | F#m7 | C#7 | F#m7 | C#7",
            bSax: """
            F#5:2 G#5:2 A5:2 B5:2 C#6:2 A5:2 C#6:4 | C6:2 G#5:2 C6:4 B5:2 G5:2 B5:4 |
            F#5:2 G#5:2 A5:2 B5:2 C#6:2 A5:2 C#6:2 F#6:2 | E6:2 C#6:2 A5:2 C#6:2 E6:8 |
            F#5:2 G#5:2 A5:2 B5:2 C#6:2 A5:2 C#6:4 | C6:2 G#5:2 C6:4 B5:2 G5:2 B5:4 |
            F#5:2 G#5:2 A5:2 B5:2 C#6:2 A5:2 C#6:2 F#6:2 | E6:2 C#6:2 A5:2 G#5:2 F#5:8 |
            """,
            bPiano: """
            r:8 F#6:2 C#6:2 A5:4 | r:16 | r:8 F#6:2 C#6:2 A5:4 | r:16 |
            r:16 | r:16 | r:8 A6:2 F#6:2 C#6:4 | r:16 |
            """,
            solo: """
            r:2 F#6:6~ D6:4 B5:4 | C#6:4 F6:4 E6:4 C6:4 | r:2 D6:6~ F#6:4 B6:4 | A6:8 F#6:4 C#6:4 |
            B5:2 D6:2 F#6:2 B6:2 A6:2 F#6:2 D6:2 B5:2 | C#6:2 F6:2 G#6:2 B6:2 A6:2 G#6:2 F6:2 C#6:2 | B5:2 D6:2 F#6:2 B6:2 A6:4 F#6:4 | B6:12 r:4 |
            """,
            introBass: "R.oR..7.R..5o.a.", aBass: "R.oR..7.R..5o.a.", bBass: "R..R..o.5..R.7a.", soloBass: "R.R.R.R.R.R.R.Ra",
            aComp: "..x..x...x..x...", bComp: "X-------x..x.x..", soloComp: "x.x.x.x.x.x.x.x.",
            intro: [funkIntro, funkIntro, funk1], a: [funk1, funk2], b: [funk1, funk2], soloDrums: [funkRide],
            fill: funkFill, bFill: funkFill,
            title: "In the Hall of the Plasma King", after: "after In the Hall of the Mountain King (Edvard Grieg, 1875)",
            note: "Grieg wrote it for trolls under a mountain. Plasma engineers under a lava moon are close enough. Every deck it gets faster. So do I."),

        // Central Command: a swinging fanfare for the fleet, my own tune
        Theme(
            name: "Admiral", key: 68, bpm: 144, swing: 0.3,
            introChords: "Abmaj7 | Fm7 | Bbm7 | Eb7",
            aChords: "Abmaj7 | Fm7 | Bbm7 | Eb7 | Abmaj7 | Db7 | Cm7 F7 | Bbm7 Eb7",
            aTune: """
            Eb5:2 Ab5:2 C6:4 Eb6:6 C6:2 | Ab5:4 F5:4 C6:8 |
            r:2 Db6:2 C6:2 Bb5:2 F5:4 Bb5:4 | G5:6 Bb5:2 Eb6:4 Db6:4 |
            C6:2 Eb6:2 Ab6:4 G6:2 Eb6:2 C6:4 | F6:6 Eb6:2 Db6:4 B5:4 |
            Eb6:4 C6:4 A5:4 C6:4 | Db6:4 Bb5:4 G5:4 Eb5:4 |
            """,
            bChords: "Dbmaj7 | Dbmaj7 | Cm7 | F7 | Bbm7 | Eb7 | Abmaj7 | Eb7",
            bSax: """
            r:16 | r:4 F6:2 Eb6:2 Db6:2 C6:2 Ab5:4 | r:16 | r:4 A5:2 C6:2 Eb6:2 F6:2 A6:4 |
            Ab6:6 F6:2 Db6:4 Bb5:4 | G5:4 Bb5:4 Db6:4 Eb6:4 | C6:6 Bb5:2 Ab5:4 Eb5:4 | G5:2 Bb5:2 Db6:2 Eb6:2 G6:8 |
            """,
            bPiano: """
            Db5:2 F5:2 Ab5:2 C6:2 Ab5:2 F5:2 r:4 | r:16 | C5:2 Eb5:2 G5:2 Bb5:2 G5:2 Eb5:2 r:4 | r:16 |
            r:16 | r:16 | r:16 | r:16 |
            """,
            solo: """
            r:2 Eb6:6~ C6:2 Ab5:2 Eb5:4 | F5:4 Ab5:4 C6:8 | r:2 F6:6~ Db6:4 Bb5:4 | G5:8 Eb6:4 Db6:4 |
            r:4 Ab5:4 C6:4 Eb6:4 | F6:8 Eb6:4 B5:4 | C6:4 Eb6:4 A5:4 C6:4 | Ab5:12 r:4 |
            """,
            introBass: "R---5---R---a---", aBass: "R...3...5...a...", bBass: "R---5---R---a---", soloBass: "R.3.5.a.R.3.5.a.",
            aComp: "x..x....x..x....", bComp: "X-------X-------", soloComp: "x.....x.x.....x.",
            intro: [introKick, introKick, jungleR1], a: [jungleR1, jungleR2], b: [halfTime], soloDrums: [jungle1, jungle2],
            fill: jungleFill, bFill: halfFill,
            title: "Hail to the Admiral", after: "my own fanfare for the fleet",
            note: "Central Command plays this when an admiral walks in. I made sure it plays when I walk in too."),
    ]
}