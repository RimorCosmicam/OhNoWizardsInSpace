#if canImport(CoreText)
import CoreGraphics
import CoreText
#endif
import Foundation

/// A pixel font rasterised once into the atlas (no anti-aliasing).
struct PixelFont {
    var glyph: [Int] = []       // atlas frame per ASCII code 32...126, then the extras
    var advance: [Int] = []
    var height = 0
    var ascent = 0

    /// Letters past ASCII the game needs (names): ã and Ã.
    static let extras: [UInt32] = [0xE3, 0xC3]
    /// Every code point the font has, in glyph order.
    static let codes: [UInt32] = (32...126).map { UInt32($0) } + extras

    /// The glyph slot for a code point (unknown ones show as a space).
    func index(_ v: UInt32) -> Int {
        if v >= 32 && v <= 126 { return Int(v) - 32 }
        if let k = PixelFont.extras.firstIndex(of: v), 95 + k < glyph.count { return 95 + k }
        return 0
    }

    func width(_ s: String) -> Int {
        var w = 0
        for u in s.unicodeScalars { w += advance[index(u.value)] }
        return w
    }
}

/// Every sprite in the game, painted procedurally at launch into one atlas.
final class ArtBank {
    nonisolated(unsafe) static let shared = ArtBank()

    let atlas = Atlas(size: 4096)
    private(set) var white = 0
    private(set) var floors: [[Int]] = []          // [style][variant]
    private(set) var walls: [[Int]] = []           // [reinforced][mask]
    private(set) var windows: [Int] = []           // [mask]
    private(set) var windowCrack = 0
    private(set) var breach = 0
    private(set) var shutter = 0
    private(set) var doors: [[[Int]]] = []         // [style][orientation][frame]
    private(set) var fixtures: [[Int]] = []        // [fixture raw][frame]
    private(set) var decor: [Int] = []
    private(set) var rugs: [Int] = []
    private(set) var shutters: [[Int]] = []      // [orientation][frame]
    private(set) var wallItems: [Int] = [], tableItems: [Int] = [], trims: [Int] = []
    private(set) var crew: [[[Int]]] = []          // [look][dir][frame]
    private(set) var security: [[[Int]]] = []
    private(set) var captain: [[Int]] = []
    private(set) var wizards: [[[Int]]] = []
    private(set) var people: [[[[Int]]]] = []      // [role][variant][dir][frame]
    private(set) var borg: [[Int]] = []
    private(set) var chest: [Int] = []
    private(set) var shroom = 0
    private(set) var lobArt: [[Int]] = []          // [Lobbed raw][tumble frame]
    private(set) var lobMark: [[Int]] = []         // [Lobbed raw][frame]
    private(set) var cleaver: [Int] = []           // [spin frame]
    private(set) var fuse: [Int] = []
    private(set) var telly: [Int] = []
    private(set) var drone: [Int] = []
    private(set) var mech: [[Int]] = []
    private(set) var shadowS = 0, shadowL = 0
    private(set) var core: [Int] = []
    private(set) var generator: [Int] = []
    private(set) var comms: [Int] = []
    private(set) var aiCore: [Int] = []
    private(set) var turretBase = 0
    private(set) var turretGun: [Int] = []
    private(set) var artifact: [Int] = []
    private(set) var pedestal = 0
    private(set) var teleporter = 0
    private(set) var lift = 0
    private(set) var logos: [Int] = []
    private(set) var slimes: [[Int]] = []   // [size][frame]
    private(set) var carp: [Int] = [], spiders: [[Int]] = [], mice: [Int] = [], beacons: [Int] = []
    private(set) var bossSheets: [Int: [[Int]]] = [:]
    private(set) var wizardHasStaff: [Bool] = []
    private(set) var owls: [Int] = [], page = 0, moon = 0
    private(set) var dragonfire: [Int] = []
    private(set) var peelArt = 0, lampArt = 0, mothArt = 0, rodArt = 0, syringeArt = 0, canisterArt = 0, cutoutArt = 0, corgi: [Int] = []
    private(set) var cardbox = 0, stampArt = 0, glove = 0, mirrorArt = 0, gnomes: [Int] = [], anvilArt = 0
    private(set) var shard = 0, rune = 0, star5 = 0, ice = 0, hairball = 0, books: [Int] = [], note = 0, flame = 0, sword = 0, title = 0, puff = 0, titleStation = 0, titleTall = 0
    private(set) var crystals: [Int] = []
    private(set) var potion = 0
    private(set) var blood: [Int] = []
    private(set) var oil: [Int] = []
    private(set) var scorch = 0
    private(set) var weaponIcons: [Int] = []
    private(set) var passiveIcons: [Int] = []
    private(set) var icons: [String: Int] = [:]
    private(set) var lounge = LoungeKit()

    /// The microgame stages and props (see LoungeArt).
    struct LoungeKit {
        var back: [Int] = [], front: [Int?] = []
        var food: [Int] = [], snacks: [Int] = [], prizes: [Int] = [], notes: [Int] = [], reel: [Int] = [], bags: [Int] = [], wheel: [Int] = []
        var claw: [Int] = [], cleaver: [Int] = [], candle: [Int] = [], mug: [Int] = [], choristers: [[Int]] = []
        var room = 0, band: [Int] = [], spot = 0       // the Journal music room: backdrop, drums/bass/piano/sax, a spotlight
        var tray = 0, coaster = 0, shaker = 0, pint = 0, carrotTop = 0, pancake = 0, mallet = 0, taper = 0, bell = 0
        var spill = 0, mop = 0, wetSign = 0, coffeeMug = 0, barbell = 0, bench = 0, treadmill = 0, cardFace = 0, cardBack = 0, pointer = 0
    }
    private(set) var font = PixelFont()
    private(set) var bigFont = PixelFont()

    var crewLookCount: Int { crew.count }

    private init() {
        let a = atlas
        let w = PixelCanvas(4, 4); w.rect(0, 0, 4, 4, C8(255, 255, 255))
        white = a.add(w)

        floors = FloorStyle.allCases.map { s in (0..<4).map { a.add(StationArt.floor(s, variant: $0)) } }
        walls = [false, true].map { r in (0..<16).map { a.add(StationArt.wall(mask: $0, reinforced: r)) } }
        windows = (0..<16).map { a.add(StationArt.window(mask: $0)) }
        windowCrack = a.add(StationArt.windowCrack())
        breach = a.add(StationArt.breach())
        shutter = a.add(StationArt.shutter())
        doors = (0..<FurnitureArt.airlocks.count).map { style in
            let frames = (0..<6).map { FurnitureArt.door(style: style, frame: $0) }
            return [frames.map { a.add($0) }, frames.map { a.add($0.rotated()) }]
        }
        let blast = (0..<6).map { FurnitureArt.shutter(frame: $0) }
        shutters = [blast.map { a.add($0) }, blast.map { a.add($0.rotated()) }]
        wallItems = WallItem.allCases.map { a.add(FurnitureArt.wallItem($0)) }
        tableItems = TableItem.allCases.map { a.add(FurnitureArt.tableItem($0)) }
        trims = (0..<16).map { a.add(FurnitureArt.trim(mask: $0)) }
        fixtures = Fixture.allCases.map { f in
            let animated: Bool = [.server, .smes, .hydroTray, .arcade, .jukebox, .slimePen, .slots, .treadmill, .cryoTube, .stove, .portaGen, .deepFryer].contains(f)
            return (0..<(animated ? 2 : 1)).map { a.add(StationArt.fixture(f, frame: $0)) }
        }
        decor = Decor.allCases.map { a.add(StationArt.decor($0)) }
        rugs = (0..<16).map { a.add(StationArt.rug(mask: $0)) }

        func sheet(_ look: Look) -> [[Int]] {
            (0..<3).map { dir in (0..<3).map { fr in a.add(PeopleArt.human(look, dir: dir, frame: fr)) } }
        }
        crew = PeopleArt.crewLooks().map(sheet)
        security = PeopleArt.securityLooks().map(sheet)
        captain = sheet(PeopleArt.captainLook())
        // Wizards get 6 frames per direction: walk 0...2, then the same walk while casting.
        wizardHasStaff = PeopleArt.wizardLooks().map { $0.staffGem != nil }
        wizards = PeopleArt.wizardLooks().map { look in
            (0..<3).map { dir in (0..<6).map { fr in a.add(PeopleArt.human(look, dir: dir, frame: fr)) } }
        }
        people = Role.allCases.map { PeopleArt.roleLooks($0).map(sheet) }
        for r in Role.allCases where r.isHead || r == .captain {
            let look = PeopleArt.roleLooks(r)[0]
            bossSheets[r.rawValue] = (0..<3).map { dir in (0..<3).map { fr in a.add(BossArt.sprite(r, look: look, dir: dir, frame: fr)) } }
        }
        borg = (0..<3).map { dir in (0..<3).map { a.add(PeopleArt.borg(dir: dir, frame: $0)) } }
        chest = [a.add(StationArt.chest(open: false)), a.add(StationArt.chest(open: true))]
        shroom = a.add(StationArt.shroom())
        lobArt = (0..<3).map { k in (0..<4).map { a.add(StationArt.turned(StationArt.lobbed(k), $0)) } }
        let marks: [(Int, C8)] = [(34, C8(0x9CFF5A)), (42, C8(0x9AD8FF)), (56, C8(0xFF5A3A))]
        lobMark = marks.map { m in (0..<4).map { a.add(StationArt.landingMark(radius: m.0, color: m.1, frame: $0)) } }
        fuse = (0..<3).map { a.add(StationArt.fuseSpark($0)) }
        cleaver = (0..<4).map { a.add(StationArt.turned(StationArt.cleaver(), $0)) }
        telly = [a.add(StationArt.telly(zap: false)), a.add(StationArt.telly(zap: true))]
        drone = (0..<2).map { a.add(PeopleArt.drone(frame: $0)) }
        mech = (0..<3).map { dir in (0..<3).map { a.add(PeopleArt.mech(dir: dir, frame: $0)) } }
        shadowS = a.add(PeopleArt.shadow(20, 7))
        shadowL = a.add(PeopleArt.shadow(44, 14))

        core = (0..<2).map { a.add(StationArt.reactorCore(frame: $0)) }
        generator = (0..<2).map { a.add(StationArt.generator(frame: $0)) }
        comms = (0..<2).map { a.add(StationArt.commsArray(frame: $0)) }
        aiCore = (0..<2).map { a.add(StationArt.aiCore(frame: $0)) }
        turretBase = a.add(StationArt.turretBase())
        turretGun = (0..<8).map { a.add(StationArt.turretGun(dir: $0)) }
        artifact = (0..<4).map { a.add(StationArt.artifact(frame: $0)) }
        pedestal = a.add(StationArt.pedestal())
        teleporter = a.add(StationArt.teleporterCircle())
        lift = a.add(StationArt.liftPad())
        logos = Maps.all.indices.map { a.add(StationArt.logo($0)) }
        slimes = [false, true].map { big in (0..<3).map { a.add(PeopleArt.slime(big: big, frame: $0)) } }
        carp = (0..<2).map { a.add(PeopleArt.carp(frame: $0)) }
        spiders = [false, true].map { big in (0..<2).map { a.add(PeopleArt.spider(big: big, frame: $0)) } }
        mice = (0..<2).map { a.add(PeopleArt.mouse(frame: $0)) }
        beacons = (0..<2).map { a.add(PeopleArt.beacon(frame: $0)) }
        owls = (0..<4).map { a.add(PeopleArt.owl(frame: $0)) }
        page = a.add(PeopleArt.page())
        moon = a.add(StationArt.moonSprite())
        shard = a.add(SpellArt.shard()); rune = a.add(SpellArt.runeCircle()); star5 = a.add(SpellArt.star())
        ice = a.add(SpellArt.iceShard()); hairball = a.add(SpellArt.hairball()); note = a.add(SpellArt.note()); flame = a.add(SpellArt.flame()); sword = a.add(SpellArt.sword()); title = a.add(TitleArt.scene()); puff = a.add(TitleArt.puff()); titleStation = a.add(TitleArt.stationSprite())
        do {
            typealias L = LoungeArt
            var k = LoungeKit()
            for g in Micro.allCases { let (b, f) = L.stage(g); k.back.append(a.add(b)); k.front.append(f.map { a.add($0) }) }
            k.food = (0..<4).map { a.add(L.food($0)) }; k.snacks = (0..<4).map { a.add(L.snack($0)) }
            k.prizes = (0..<4).map { a.add(L.prize($0)) }; k.notes = (0..<3).map { a.add(L.note($0)) }
            k.reel = (0..<5).map { a.add(L.reelSymbol($0)) }; k.bags = (0..<4).map { a.add(L.punchBag($0)) }
            k.claw = [a.add(L.claw(open: true)), a.add(L.claw(open: false))]
            k.cleaver = [a.add(L.cleaver(down: false)), a.add(L.cleaver(down: true))]
            k.candle = (0..<3).map { a.add(L.candle(lit: $0)) }
            k.mug = [a.add(L.mug(full: true)), a.add(L.mug(full: false))]
            k.choristers = [C8(0x7A2A2A), C8(0x2A3A6A), C8(0x3A5A3A)].map { r in [a.add(L.chorister(singing: false, robe: r)), a.add(L.chorister(singing: true, robe: r))] }
            k.tray = a.add(L.tray()); k.coaster = a.add(L.coaster()); k.shaker = a.add(L.shaker()); k.pint = a.add(L.pint())
            k.carrotTop = a.add(L.carrotTop()); k.pancake = a.add(L.pancake()); k.mallet = a.add(L.mallet()); k.taper = a.add(L.taper())
            k.bell = a.add(L.bell()); k.spill = a.add(L.spill()); k.mop = a.add(L.mop()); k.wetSign = a.add(L.wetSign())
            k.coffeeMug = a.add(L.coffeeMug()); k.barbell = a.add(L.barbell()); k.bench = a.add(L.bench()); k.treadmill = a.add(L.treadmill())
            k.cardFace = a.add(L.card(back: false)); k.cardBack = a.add(L.card(back: true)); k.pointer = a.add(L.pointer())
            k.wheel = (0..<96).map { a.add(L.wheel(Float($0) / 96 * 2 * .pi, pockets: Minigame.wheel)) }
            k.room = a.add(L.musicRoom()); k.band = [a.add(L.drumKit()), a.add(L.uprightBass()), a.add(L.grandPiano()), a.add(L.tenorSax())]; k.spot = a.add(L.spotlight())
            lounge = k
        }
        books = (0..<2).map { a.add(SpellArt.book(frame: $0)) }
        peelArt = a.add(SpellArt.peel()); lampArt = a.add(SpellArt.lamp()); mothArt = a.add(SpellArt.moth()); rodArt = a.add(SpellArt.rod())
        syringeArt = a.add(SpellArt.syringe()); canisterArt = a.add(SpellArt.canister()); cutoutArt = a.add(SpellArt.cutout())
        corgi = [a.add(SpellArt.corgi(frame: 0)), a.add(SpellArt.corgi(frame: 1))]
        dragonfire = (0..<6).map { a.add(SpellArt.dragonfire(frame: $0)) }
        cardbox = a.add(SpellArt.box()); stampArt = a.add(SpellArt.stamp()); glove = a.add(SpellArt.glove()); mirrorArt = a.add(SpellArt.mirror())
        gnomes = [a.add(SpellArt.gnome(throwing: false)), a.add(SpellArt.gnome(throwing: true))]; anvilArt = a.add(SpellArt.anvil())
        crystals = (0..<3).map { a.add(StationArt.crystal(size: $0)) }
        potion = a.add(StationArt.potion())
        blood = (0..<3).map { a.add(StationArt.splat(kind: 0, variant: $0)) }
        oil = (0..<2).map { a.add(StationArt.splat(kind: 1, variant: $0)) }
        scorch = a.add(StationArt.scorch())
        weaponIcons = WeaponID.allCases.map { a.add(StationArt.weaponIcon($0)) }
        passiveIcons = PassiveID.allCases.map { a.add(StationArt.passiveIcon($0)) }
        for n in ["heart", "lock", "check", "target", "skull", "star", "potion", "focus", "fortify"] { icons[n] = a.add(StationArt.icon(n)) }
        // the tall title backdrop goes in last: a 290-pixel row would waste the sheet for everything after it
        titleTall = a.add(TitleArt.sceneTall())

        if ArtBank.fontName == "pixel" {
            font = ArtBank.pixelFont(into: a)
            bigFont = ArtBank.pixelFont(into: a, bold: true)
        } else {
            #if canImport(CoreText)
            font = ArtBank.rasterFont(name: ArtBank.fontName, size: 10, into: a)
            bigFont = ArtBank.rasterFont(name: ArtBank.fontName, size: 10, into: a, bold: true)
            #endif
        }
    }

    // MARK: Font rasterisation

    /// Monaco is Mac-only, and any system font rasterized this small on iOS loses strokes: iOS uses the
    /// hand-drawn pixel font instead (same 6x14 grid, so every layout stays put).
    #if os(iOS) || os(Windows)
    nonisolated(unsafe) static var fontName = "pixel"
    #else
    nonisolated(unsafe) static var fontName = "Monaco"
    #endif

    private static func pixelFont(into atlas: Atlas, bold: Bool = false) -> PixelFont {
        var pf = PixelFont()
        pf.height = 14
        pf.ascent = 10
        let top = 4                                  // capitals: rows 4...10, baseline under row 10
        for code in PixelFont.codes {
            // ã and Ã: the plain letter with a tilde drawn above it
            let base: UInt32 = code == 0xE3 ? 97 : (code == 0xC3 ? 65 : code)
            let bits = PixelGlyphs.bits[Int(base) - 32]
            let adv = 6 + (bold ? 1 : 0)
            let c = PixelCanvas(adv + 2, pf.height)
            for r in 0..<9 { for x in 0..<5 where bits >> UInt64(r * 5 + x) & 1 == 1 {
                c.set(x, top + r, C8(255, 255, 255))
                if bold { c.set(x + 1, top + r, C8(255, 255, 255)) }
            } }
            if base != code {
                let row0 = code == 0xE3 ? top : top - 2     // lowercase sits two rows lower: the tilde fits above it
                for (x, y) in [(1, 0), (2, 0), (4, 0), (0, 1), (2, 1), (3, 1)] {
                    c.set(x, row0 + y, C8(255, 255, 255))
                    if bold { c.set(x + 1, row0 + y, C8(255, 255, 255)) }
                }
            }
            pf.glyph.append(atlas.add(c))
            pf.advance.append(adv)
        }
        return pf
    }

    #if canImport(CoreText)
    private static func rasterFont(name: String, size: CGFloat, into atlas: Atlas, bold: Bool = false) -> PixelFont {
        var pf = PixelFont()
        let font = CTFontCreateWithName(name as CFString, size, nil)
        let ascent = Int(CTFontGetAscent(font).rounded(.up))
        let descent = Int(CTFontGetDescent(font).rounded(.up))
        let height = ascent + descent + 1
        pf.height = height
        pf.ascent = ascent
        for code in PixelFont.codes {
            let s = String(Character(UnicodeScalar(code)!))
            let attr = NSAttributedString(string: s, attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font, NSAttributedString.Key(kCTForegroundColorFromContextAttributeName as String): true])
            let line = CTLineCreateWithAttributedString(attr)
            let adv = max(1, Int(CTLineGetTypographicBounds(line, nil, nil, nil).rounded())) + (bold ? 1 : 0)
            let w = adv + 2
            var buf = [UInt8](repeating: 0, count: w * height)
            let ctx = CGContext(data: &buf, width: w, height: height, bitsPerComponent: 8, bytesPerRow: w,
                                space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)!
            ctx.setShouldAntialias(false)
            ctx.setAllowsFontSmoothing(false)
            ctx.setFillColor(gray: 1, alpha: 1)
            ctx.textPosition = CGPoint(x: 0, y: CGFloat(descent))
            CTLineDraw(line, ctx)
            if bold { ctx.textPosition = CGPoint(x: 1, y: CGFloat(descent)); CTLineDraw(line, ctx) }
            let c = PixelCanvas(w, height)
            for y in 0..<height {
                for x in 0..<w where buf[y * w + x] > 110 {
                    c.px[y * w + x] = C8(255, 255, 255)
                }
            }
            pf.glyph.append(atlas.add(c))
            pf.advance.append(adv)
        }
        return pf
    }
    #endif
}
