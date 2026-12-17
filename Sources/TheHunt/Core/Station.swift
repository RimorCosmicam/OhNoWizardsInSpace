#if canImport(simd)
import simd
#else
import Foundation
#endif

/// Tile codes.
enum Tile: UInt8 {
    case space = 0, floor, wall, window, door, machine, breach, shutter
}

/// Floor looks (see ArtBank.floors).
enum FloorStyle: Int, CaseIterable {
    case steel, dark, white, wood, plating, hydro, freezer, checker, carpetRed, carpetBlue, engine, blueTile
}

/// Blocking, destructible furniture and machines.
enum Fixture: Int, CaseIterable {
    case none = 0
    case console, consoleRed, consoleBlue, consoleAmber
    case server, locker, lockerSec, lockerMed, lockerEng, emergencyCloset, fireCloset
    case crate, crateSteel, table, tableWood, counter
    case vending, vendingSoda, bed, medBed, plant, hydroTray
    case generator, smes, canisterO2, canisterN2, canisterPlasma
    case bookshelf, fabricator, pew, piano, oven, fridge, filing, gasPump
    case arcade, jukebox, bottleShelf, weights, slimePen, slots, treadmill
    // department furniture
    case sink, surgeryTable, ivStand, sleeper, cryoTube, medVendor, chemDispenser, chemMaster
    case seedVendor, nutriVendor, waterTank, compost, stove, deepFryer, smartFridge
    case desk, deskComputer, weaponRack, secVendor, displayCase, engiVendor, portaGen
    case cargoCrate, oreBox, techfab, dresser, bunkBed, keg, trashBin
    case pylon            // boss arenas: a steel column to duck behind

    var tall: Bool {
        switch self {
        case .server, .locker, .lockerSec, .lockerMed, .lockerEng, .emergencyCloset, .fireCloset,
             .vending, .vendingSoda, .smes, .canisterO2, .canisterN2, .canisterPlasma, .bookshelf, .fridge, .filing, .plant,
             .arcade, .jukebox, .bottleShelf, .slots,
             .ivStand, .cryoTube, .medVendor, .chemDispenser, .seedVendor, .nutriVendor, .smartFridge, .weaponRack,
             .secVendor, .engiVendor, .bunkBed, .pylon:
            return true
        default: return false
        }
    }
    /// Machines that cast a little light.
    var glow: V3? {
        switch self {
        case .console: V3(0.3, 1.0, 0.5)
        case .consoleRed: V3(1.0, 0.3, 0.25)
        case .consoleBlue: V3(0.3, 0.6, 1.0)
        case .consoleAmber: V3(1.0, 0.7, 0.2)
        case .server: V3(0.3, 0.9, 0.4)
        case .vending, .vendingSoda: V3(0.9, 0.9, 1.0)
        case .smes: V3(0.4, 1.0, 0.4)
        case .generator: V3(1.0, 0.7, 0.3)
        case .arcade: V3(0.9, 0.4, 1.0)
        case .jukebox: V3(1.0, 0.5, 0.8)
        case .slots: V3(1.0, 0.85, 0.3)
        case .slimePen: V3(0.4, 1.0, 0.5)
        case .medVendor, .seedVendor, .nutriVendor, .secVendor, .engiVendor, .smartFridge: V3(0.85, 0.9, 1.0)
        case .cryoTube: V3(0.4, 0.9, 1.0)
        case .chemDispenser, .chemMaster: V3(1.0, 0.65, 0.3)
        case .deskComputer: V3(0.4, 0.7, 1.0)
        case .sleeper: V3(0.4, 0.8, 1.0)
        case .portaGen: V3(0.9, 0.4, 1.0)
        default: nil
        }
    }
}

/// Non-blocking floor decoration (also used for space dressing).
enum Decor: Int, CaseIterable {
    case none = 0, vent, scrubber, chair, stool, hazard, drain, rug, solar, lattice, chairUp, arrowsH, wires
    case holopad, medCross, loadingZone, pipes, plantBed, officeChair
}

/// Things fixed to the face of a wall above a room (map/world: the wall tile just north of a room's floor).
enum WallItem: Int, CaseIterable {
    case none = 0, fireCab, apc, airAlarm, intercom, posterA, posterB, posterC, posterD, defib, firstAid, clock, newscaster, noticeBoard
    case signMed, signSec, signSci, signEng, signCargo, signService, signCommand, signChem, signAtmos
    case shelfJars, knifeRack, monitorWall
}

/// Little props on tables, counters and desks (drawn on the tabletop).
enum TableItem: Int, CaseIterable {
    case none = 0, beakers, pills, medkit, papers, laptop, plate, pizza, mug, bottleGlass, toolbox, wrench, flask
    case plantPot, seeds, flourBag, cuttingBoard, chips, cards, taser, cuffs, donuts, candle, books, circuit, radio, phone
}

enum RoomKind: Int, CaseIterable {
    case arrivals, atrium, bridge, captain, security, medbay, chemistry, research, vault, robotics
    case aiCore, engineering, reactor, atmos, telecomms, cargo, hydroponics, kitchen, bar, dorms
    case chapel, library, storage, mining
    case cafeteria, arcade, lounge, gym, pens, casino

    var floor: FloorStyle {
        switch self {
        case .arrivals, .atrium, .cargo, .mining, .storage: .steel
        case .bridge, .security, .telecomms, .aiCore: .dark
        case .medbay, .chemistry, .research, .robotics: .white
        case .captain, .library: .carpetBlue
        case .vault: .dark
        case .engineering, .atmos: .engine
        case .reactor: .engine
        case .hydroponics: .hydro
        case .kitchen: .checker
        case .bar, .dorms: .wood
        case .chapel: .carpetRed
        case .cafeteria: .checker
        case .arcade: .carpetBlue
        case .lounge: .wood
        case .gym: .blueTile
        case .pens: .white
        case .casino: .carpetRed
        }
    }

    var lightColor: V3 {
        switch self {
        case .medbay, .chemistry, .research, .robotics: V3(0.85, 0.95, 1.0)
        case .engineering, .atmos: V3(1.0, 0.82, 0.55)
        case .reactor: V3(0.75, 1.0, 0.75)
        case .security, .vault: V3(1.0, 0.85, 0.85)
        case .bar, .dorms, .chapel, .library, .captain: V3(1.0, 0.78, 0.55)
        case .hydroponics: V3(0.85, 1.0, 0.75)
        case .arcade: V3(0.85, 0.7, 1.0)
        case .casino: V3(1.0, 0.82, 0.5)
        case .cafeteria, .lounge: V3(1.0, 0.9, 0.7)
        case .pens: V3(0.8, 1.0, 0.85)
        case .aiCore, .telecomms: V3(0.7, 0.85, 1.0)
        default: V3(1.0, 0.96, 0.88)
        }
    }

    var reinforced: Bool { self == .vault || self == .aiCore || self == .reactor || self == .bridge || self == .security }

    /// Door style: 0 standard, 1 command, 2 security, 3 medical, 4 engineering, 5 science
    /// Airlock livery (see FurnitureArt.airlocks).
    var doorStyle: Int {
        switch self {
        case .bridge, .captain, .vault, .aiCore: 1
        case .security: 2
        case .medbay: 3
        case .engineering, .reactor, .telecomms: 4
        case .research, .robotics, .pens: 5
        case .cargo, .mining, .storage: 6
        case .hydroponics, .kitchen, .bar, .cafeteria, .library, .chapel: 7
        case .chemistry: 8
        case .atmos: 9
        default: 0
        }
    }
    /// SS14 department colour for the trim line along the walls (nil: wood, carpets and public rooms go without).
    var trim: V3? {
        switch self {
        case .bridge, .captain, .vault, .aiCore: V3(0.3, 0.45, 0.75)
        case .security: V3(0.85, 0.24, 0.22)
        case .medbay: V3(0.32, 0.72, 0.93)
        case .chemistry: V3(0.9, 0.55, 0.2)
        case .research, .robotics, .pens: V3(0.7, 0.4, 0.82)
        case .engineering, .reactor, .telecomms: V3(0.92, 0.68, 0.2)
        case .atmos: V3(0.25, 0.72, 0.8)
        case .cargo, .mining, .storage: V3(0.7, 0.48, 0.24)
        case .hydroponics, .kitchen: V3(0.45, 0.75, 0.32)
        case .arrivals: V3(0.62, 0.66, 0.72)
        default: nil
        }
    }
    /// What ends up lying on this room's tables and counters.
    var tableItems: [TableItem] {
        switch self {
        case .medbay: [.medkit, .pills, .papers, .beakers]
        case .chemistry: [.beakers, .flask, .pills, .beakers]
        case .research, .pens: [.flask, .circuit, .laptop, .papers]
        case .robotics: [.circuit, .toolbox, .wrench]
        case .security, .vault: [.taser, .cuffs, .donuts, .papers, .radio]
        case .bridge, .captain, .aiCore, .telecomms: [.papers, .laptop, .mug, .phone]
        case .engineering, .reactor, .atmos: [.toolbox, .wrench, .circuit, .radio]
        case .cargo, .mining, .storage: [.papers, .toolbox, .radio, .mug]
        case .hydroponics: [.seeds, .plantPot, .wrench]
        case .kitchen: [.cuttingBoard, .flourBag, .plate, .pizza]
        case .cafeteria: [.plate, .mug, .pizza, .plate]
        case .bar, .lounge: [.bottleGlass, .cards, .mug]
        case .casino: [.chips, .cards, .bottleGlass]
        case .library: [.books, .candle, .papers]
        case .chapel: [.candle, .books]
        case .dorms: [.books, .mug, .papers]
        case .arcade: [.chips, .mug]
        case .gym: [.bottleGlass]
        default: [.papers, .mug]
        }
    }
}

/// What a room is for in a run.
enum RoomEvent: Equatable {
    /// requirement: side-branch objective room guarded by a department head; boss: the final head's room.
    case arrivals, combat, requirement, boss, stash, supply, challenge, lounge
    case miniboss, survival     // a legend in a side room; a timed hold-out
}

/// One rectangle of a room's floor (rooms can be long, or L-shaped from two).
struct RoomRect {
    var x: Int, y: Int, w: Int, h: Int
    func contains(_ tx: Int, _ ty: Int) -> Bool { tx >= x && ty >= y && tx < x + w && ty < y + h }
    var center: V2 { V2(Float(x) + Float(w) / 2, Float(y) + Float(h) / 2) * Station.tileSize }
}

struct Room {
    var id: Int
    var name: String
    var x: Int, y: Int, w: Int, h: Int      // interior, world tiles (y up)
    var kind: RoomKind
    var event: RoomEvent = .combat
    var dept: Int = -1                      // Dept raw value whose roster fights here
    var tier: Int = 1
    var floorOverride: FloorStyle? = nil
    var gx = -1, gy = -1                    // slot in the station grid (map coords, y down)
    var lounge: Lounge? = nil
    var miniboss: Role? = nil
    /// The floor rectangles; empty means the plain bounding box. The first is the main (largest) one.
    var parts: [RoomRect] = []
    var rects: [RoomRect] { parts.isEmpty ? [RoomRect(x: x, y: y, w: w, h: h)] : parts }
    var center: V2 { rects[0].center }
    var area: Int { rects.reduce(0) { $0 + $1.w * $1.h } }
    func contains(_ tx: Int, _ ty: Int) -> Bool {
        guard tx >= x && ty >= y && tx < x + w && ty < y + h else { return false }
        return parts.isEmpty || parts.contains { $0.contains(tx, ty) }
    }
}

struct StationLight {
    var x: Int, y: Int
    var color: V3
    var radius: Float     // tiles
    var intensity: Float
    var flicker: Bool
    var seed: Float
    var alive = true
}

enum TileEvent { case none, damaged, windowBroken, machineDestroyed }

/// A placed objective structure / special object, in world space.
struct Placement {
    enum What { case structure(EnemyKind), turret, artifact, boss(EnemyKind), teleporter }
    var what: What
    var pos: V2
}

/// A space station built from an authored layout: tiles, rooms, navigation and light propagation.
final class Station {
    static let tileSize: Float = 32
    /// Unique per station built (caches key on this: a new deck can reuse the old one's memory address).
    nonisolated(unsafe) private static var serials = 0
    let serial: Int = { Station.serials += 1; return Station.serials }()
    let w: Int
    let h: Int
    let name: String

    var tiles: [Tile]
    var floorStyle: [UInt8]
    var wallStyle: [UInt8]       // 0 normal, 1 reinforced; for doors: door style
    var fixture: [UInt8]
    var decor: [UInt8]
    var wallItem: [UInt8]
    var hp: [Float]
    var maxHP: [Float]
    var doorOpen: [Float]
    /// How far each doorway's blast shutter is down (0 up, 1 sealed), animated while its room is in a fight.
    var doorSeal: [Float]
    let theme: Theme
    var doorLocked: [Bool]
    /// Door tiles on each room's wall ring, by room id.
    var roomDoors: [[Int]] = []
    var region: [Int32]
    var rooms: [Room] = []
    var lights: [StationLight] = []
    var doorTiles: [Int] = []
    var floorTiles: [Int] = []
    var placements: [Placement] = []
    /// Room pairs joined by a hall (the maze graph).
    var links: [(Int, Int)] = []
    /// The deck's room grid (columns x rows of slots).
    var gridCols = 6, gridRows = 4
    /// The head running this deck (picked from its pool when the deck was built).
    var boss: Role = .hop

    // Navigation
    private(set) var flow: [Int32]
    private var queue: [Int32]

    // Lighting (RGB per tile, uploaded as RGBA8 with a 0..2 range)
    private var light: [V3]
    private(set) var lightBytes: [UInt8]
    private var stamp: [Int32]
    private var stampID: Int32 = 0

    init(_ def: StationDef, floor: Int = 0, seed: UInt64? = nil) {
        let size = Generator.layout(def, floor: floor)
        let b = StationBuilder(w: size.w, h: size.h, seed: seed ?? (def.seed &+ UInt64(floor * 97)))
        Generator.build(b, station: def, floor: floor)
        b.finish()
        theme = def.theme
        w = size.w; h = size.h
        gridCols = b.gridCols; gridRows = b.gridRows
        boss = b.boss
        name = def.name
        let n = w * h
        tiles = b.tiles
        floorStyle = def.theme.restyle.isEmpty ? b.floorStyle : b.floorStyle.map { s in
            FloorStyle(rawValue: Int(s)).flatMap { def.theme.restyle[$0] }.map { UInt8($0.rawValue) } ?? s
        }
        wallStyle = b.wallStyle
        fixture = b.fixture
        decor = b.decor
        wallItem = b.wallItem
        hp = b.hp
        maxHP = b.maxHP
        doorOpen = [Float](repeating: 0, count: n)
        doorSeal = [Float](repeating: 0, count: n)
        doorLocked = [Bool](repeating: false, count: n)
        region = b.region
        rooms = b.rooms
        lights = b.lights.map { var l = $0; l.color *= def.theme.light; return l }
        doorTiles = b.doorTiles
        placements = b.placements
        links = b.links
        flow = [Int32](repeating: .max, count: n)
        queue = [Int32](repeating: 0, count: n)
        light = [V3](repeating: .zero, count: n)
        lightBytes = [UInt8](repeating: 0, count: n * 4)
        stamp = [Int32](repeating: 0, count: n)
        floorTiles = (0..<n).filter { tiles[$0] == .floor }
        roomDoors = rooms.map { r in
            doorTiles.filter { i in
                let x = i % w, y = i / w
                guard x >= r.x - 1 && x <= r.x + r.w && y >= r.y - 1 && y <= r.y + r.h, !r.contains(x, y) else { return false }
                return r.contains(x + 1, y) || r.contains(x - 1, y) || r.contains(x, y + 1) || r.contains(x, y - 1)
            }
        }
    }

    func setLocked(room: Int, _ locked: Bool) {
        guard room >= 0 && room < roomDoors.count else { return }
        for i in roomDoors[room] { doorLocked[i] = locked }
    }

    // MARK: Indexing

    @inline(__always) func idx(_ x: Int, _ y: Int) -> Int { y * w + x }
    @inline(__always) func inBounds(_ x: Int, _ y: Int) -> Bool { x >= 0 && y >= 0 && x < w && y < h }
    @inline(__always) func tile(_ x: Int, _ y: Int) -> Tile { inBounds(x, y) ? tiles[idx(x, y)] : .space }
    @inline(__always) func tileCoord(_ p: V2) -> (Int, Int) {
        (Int((p.x / Station.tileSize).rounded(.down)), Int((p.y / Station.tileSize).rounded(.down)))
    }
    @inline(__always) func index(at p: V2) -> Int {
        let (x, y) = tileCoord(p)
        return inBounds(x, y) ? idx(x, y) : -1
    }
    @inline(__always) func center(_ x: Int, _ y: Int) -> V2 {
        V2(Float(x) + 0.5, Float(y) + 0.5) * Station.tileSize
    }
    func center(of i: Int) -> V2 { center(i % w, i / w) }

    @inline(__always) func passable(_ t: Tile) -> Bool { t == .floor || t == .door }
    @inline(__always) func isSolid(_ x: Int, _ y: Int) -> Bool {
        guard inBounds(x, y) else { return true }
        let i = idx(x, y)
        return !passable(tiles[i]) || doorLocked[i]
    }
    @inline(__always) func walkable(_ i: Int) -> Bool { passable(tiles[i]) && !doorLocked[i] }
    @inline(__always) func blocksSight(_ i: Int) -> Bool {
        switch tiles[i] {
        case .wall, .shutter, .space: return true
        case .machine: return Fixture(rawValue: Int(fixture[i]))?.tall ?? false
        case .door: return doorOpen[i] < 0.5
        default: return false
        }
    }
    /// Blocks projectiles/beams.
    @inline(__always) func blocksShot(_ i: Int) -> Bool {
        switch tiles[i] {
        case .floor: return false
        case .door: return doorOpen[i] < 0.6
        default: return true
        }
    }
    /// Wall-like tiles that walls/windows visually connect to.
    @inline(__always) func connects(_ x: Int, _ y: Int) -> Bool {
        switch tile(x, y) {
        case .wall, .window, .door, .shutter, .breach: return true
        default: return false
        }
    }

    func regionAt(_ p: V2) -> Int32 {
        let i = index(at: p)
        return i >= 0 ? region[i] : -1
    }

    func room(at p: V2) -> Room? {
        let r = regionAt(p)
        if r >= 0 && Int(r) < rooms.count { return rooms[Int(r)] }
        return nil
    }

    func roomName(at p: V2) -> String {
        if let r = room(at: p) { return r.name }
        let i = index(at: p)
        if i >= 0 && tiles[i] == .door { return "Airlock" }
        if i >= 0 && floorStyle[i] == UInt8(FloorStyle.plating.rawValue) { return "Maintenance" }
        return "Hallway"
    }

    // MARK: Damage

    func damageTile(_ i: Int, _ amount: Float) -> TileEvent {
        guard i >= 0 else { return .none }
        switch tiles[i] {
        case .window:
            return .none        // reinforced glass: wizards don't get spaced by their own spells
        case .machine:
            hp[i] -= amount
            if hp[i] <= 0 {
                tiles[i] = .floor
                fixture[i] = 0
                decor[i] = UInt8(Decor.wires.rawValue)
                floorTiles.append(i)
                return .machineDestroyed
            }
            return .damaged
        default:
            return .none
        }
    }

    func killLights(near p: V2, radius: Float) {
        for li in lights.indices where lights[li].alive {
            if (center(lights[li].x, lights[li].y) - p).length < radius { lights[li].alive = false }
        }
    }

    // MARK: Collision

    /// Pushes a circle out of solid tiles.
    func resolve(_ p: inout V2, radius r: Float) {
        let ts = Station.tileSize
        for _ in 0..<2 {
            let x0 = Int(((p.x - r) / ts).rounded(.down)), x1 = Int(((p.x + r) / ts).rounded(.down))
            let y0 = Int(((p.y - r) / ts).rounded(.down)), y1 = Int(((p.y + r) / ts).rounded(.down))
            for y in y0...y1 {
                for x in x0...x1 where isSolid(x, y) {
                    let mn = V2(Float(x), Float(y)) * ts
                    let mx = mn + ts
                    let c = simd_clamp(p, mn, mx)
                    let d = p - c
                    let dist = d.length
                    if dist < r {
                        if dist > 1e-4 {
                            p += d / dist * (r - dist)
                        } else {
                            let o = p - (mn + ts / 2)
                            if abs(o.x) > abs(o.y) { p.x = o.x > 0 ? mx.x + r : mn.x - r } else { p.y = o.y > 0 ? mx.y + r : mn.y - r }
                        }
                    }
                }
            }
        }
    }

    /// March along a segment; returns distance and tile index of the first tile matching `blocks`.
    func march(_ a: V2, _ b: V2, step: Float = 8, blocks: (Int) -> Bool) -> (Float, Int)? {
        let d = b - a
        let len = d.length
        guard len > 0.01 else { return nil }
        let dir = d / len
        var t: Float = 0
        while t <= len {
            let i = index(at: a + dir * t)
            if i < 0 { return (t, -1) }
            if blocks(i) { return (t, i) }
            t += step
        }
        return nil
    }

    func lineOfSight(_ a: V2, _ b: V2) -> Bool { march(a, b, step: 10) { self.blocksSight($0) } == nil }

    // MARK: Navigation

    /// Breadth-first distance field toward `target` over walkable tiles.
    func buildFlow(to target: V2, into field: inout [Int32]) {
        if field.count != w * h { field = [Int32](repeating: .max, count: w * h) }
        for i in field.indices { field[i] = .max }
        var start = index(at: target)
        if start >= 0 && !walkable(start) {
            let sx = start % w, sy = start / w
            start = -1
            search: for r in 1...5 {
                for dy in -r...r { for dx in -r...r where max(abs(dx), abs(dy)) == r {
                    if inBounds(sx + dx, sy + dy) && walkable(idx(sx + dx, sy + dy)) { start = idx(sx + dx, sy + dy); break search }
                } }
            }
        }
        guard start >= 0 else { return }
        var head = 0, tail = 0
        field[start] = 0
        queue[tail] = Int32(start); tail += 1
        while head < tail {
            let c = Int(queue[head]); head += 1
            let cx = c % w, cy = c / w
            let nd = field[c] + 1
            for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
                let nx = cx + dx, ny = cy + dy
                guard inBounds(nx, ny) else { continue }
                let ni = idx(nx, ny)
                if field[ni] == .max && walkable(ni) {
                    field[ni] = nd
                    queue[tail] = Int32(ni); tail += 1
                }
            }
        }
    }

    func updateFlow(to target: V2) { buildFlow(to: target, into: &flow) }

    /// Direction to walk to descend a distance field.
    func descend(_ field: [Int32], from p: V2) -> V2? {
        let (x, y) = tileCoord(p)
        guard inBounds(x, y) else { return nil }
        let here = field[idx(x, y)]
        var best = here
        var target: V2? = nil
        for dy in -1...1 {
            for dx in -1...1 where dx != 0 || dy != 0 {
                let nx = x + dx, ny = y + dy
                guard inBounds(nx, ny), !isSolid(nx, ny) else { continue }
                if dx != 0 && dy != 0 && (isSolid(x + dx, y) || isSolid(x, y + dy)) { continue }
                let v = field[idx(nx, ny)]
                if v < best { best = v; target = center(nx, ny) }
            }
        }
        if let t = target { return (t - p).normalized }
        if here == .max { return nil }
        return (center(x, y) - p).normalized
    }

    func flowDistance(_ i: Int) -> Int32 { flow[i] }

    // MARK: Lighting

    struct DynamicLight { var pos: V2; var color: V3; var radius: Float }

    func computeLighting(view: (V2, V2), dynamic: [DynamicLight], alarm: Float, meltdown: Bool, time: Float) {
        let ts = Station.tileSize
        let margin = 10
        let x0 = max(0, Int(view.0.x / ts) - margin), x1 = min(w - 1, Int(view.1.x / ts) + margin)
        let y0 = max(0, Int(view.0.y / ts) - margin), y1 = min(h - 1, Int(view.1.y / ts) + margin)
        guard x0 <= x1, y0 <= y1 else { return }
        for y in y0...y1 {
            for x in x0...x1 {
                let i = idx(x, y)
                let t = tiles[i]
                light[i] = (t == .space || t == .breach) ? V3(0.95, 0.95, 1.0) : V3(0.07, 0.07, 0.1)
            }
        }
        let alarmCol = V3(1.0, 0.18, 0.12)
        let pulse = 0.5 + 0.5 * sin(time * 4)
        for l in lights where l.alive {
            if l.x < x0 - 10 || l.x > x1 + 10 || l.y < y0 - 10 || l.y > y1 + 10 { continue }
            var inten = l.intensity
            if l.flicker || meltdown {
                let hsh = fract(sin(Float(Int(time * (meltdown ? 7 : 11))) * 12.9898 + l.seed * 78.233) * 43758.55)
                if hsh < (meltdown ? 0.3 : 0.15) { inten *= 0.15 }
            }
            var c = l.color
            if alarm > 0 { c = simd_mix(c, alarmCol, V3(repeating: min(1, alarm) * 0.75 * pulse)) }
            addLight(x: l.x, y: l.y, origin: center(l.x, l.y), color: c * inten, radius: l.radius, bounds: (x0, x1, y0, y1))
        }
        for d in dynamic {
            let (x, y) = tileCoord(d.pos)
            guard inBounds(x, y) else { continue }
            addLight(x: x, y: y, origin: d.pos, color: d.color, radius: d.radius, bounds: (x0, x1, y0, y1))
        }
        for y in y0...y1 {
            for x in x0...x1 {
                let i = idx(x, y)
                let c = light[i] * 127.5
                lightBytes[i * 4 + 0] = UInt8(min(255, c.x))
                lightBytes[i * 4 + 1] = UInt8(min(255, c.y))
                lightBytes[i * 4 + 2] = UInt8(min(255, c.z))
                lightBytes[i * 4 + 3] = 255
            }
        }
    }

    private func fract(_ x: Float) -> Float { x - x.rounded(.down) }

    private func addLight(x: Int, y: Int, origin: V2, color: V3, radius: Float, bounds: (Int, Int, Int, Int)) {
        stampID &+= 1
        let ts = Station.tileSize
        var head = 0, tail = 0
        let s = idx(x, y)
        stamp[s] = stampID
        queue[tail] = Int32(s); tail += 1
        let r2 = radius * radius
        while head < tail {
            let c = Int(queue[head]); head += 1
            let cx = c % w, cy = c / w
            let d = (center(cx, cy) - origin) / ts
            let dsq = d.lengthSq
            if dsq > r2 { continue }
            let f = 1 - dsq.squareRoot() / radius
            if cx >= bounds.0 && cx <= bounds.1 && cy >= bounds.2 && cy <= bounds.3 {
                light[c] += color * (f * (0.6 + 0.4 * f))
            }
            if c != s && blocksSight(c) { continue }
            for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
                let nx = cx + dx, ny = cy + dy
                guard inBounds(nx, ny) else { continue }
                let ni = idx(nx, ny)
                if stamp[ni] != stampID && tiles[ni] != .space {
                    stamp[ni] = stampID
                    queue[tail] = Int32(ni); tail += 1
                }
            }
        }
    }
}

// MARK: - Authoring

/// One authored station: layout script plus metadata (see Maps.swift).
struct StationDef {
    let id: Int
    let name: String
    let subtitle: String
    let blurb: String
    let w: Int, h: Int
    let seed: UInt64
    let difficulty: Int
    let theme: Theme
    let floors: [FloorDef]
    let meltdown: Bool
    var company = ""          // who runs the place (station select logo)
    var motto = ""

    /// Every floor's objectives in order (for menus).
    func objectives(floor k: Int, boss: Role? = nil) -> [ObjectiveDef] {
        let f = floors[k]
        let b = boss ?? f.boss
        return [.destroy(f.req.structure, count: f.req.count, text: f.reqText), .head(b, text: "Defeat \(b.bossName)")]
    }
}

/// Layout DSL. Coordinates are map coordinates: x right, y DOWN (as you'd read a map),
/// flipped to world space (y up) in `finish()`.
final class StationBuilder {
    let w: Int, h: Int
    var runnerStyle: FloorStyle?     // the theme's own runner carpet, if it has one
    var rng: RNG
    var tiles: [Tile]
    var floorStyle: [UInt8]
    var wallStyle: [UInt8]
    var fixture: [UInt8]
    var decor: [UInt8]
    var wallItem: [UInt8]
    var hp: [Float]
    var maxHP: [Float]
    var region: [Int32]
    var rooms: [Room] = []
    var lights: [StationLight] = []
    var doorTiles: [Int] = []
    var placements: [Placement] = []
    var links: [(Int, Int)] = []
    /// The deck's room grid (see Generator.layout).
    var gridCols = 6, gridRows = 4
    /// The head picked from the deck's pool.
    var boss: Role = .hop
    private var pillars: [(Int, Int)] = []
    private var hallMask: [Bool]
    private var roomWindows: [Bool] = []
    private var hallLights: [(Int, Int)] = []
    private var explicitDoors: [(Int, Int)] = []
    private var fixed: [(Fixture, Int, Int)] = []
    private var noFurnish: Set<Int> = []
    private var reserved: Set<Int> = []
    private var mapPlacements: [(Placement.What, Float, Float)] = []
    private var solars: [(Int, Int, Int, Int)] = []
    private var windowHalls: [[(Int, Int)]] = []

    init(w: Int, h: Int, seed: UInt64) {
        self.w = w; self.h = h
        rng = RNG(seed: seed)
        let n = w * h
        tiles = [Tile](repeating: .space, count: n)
        floorStyle = [UInt8](repeating: 0, count: n)
        wallStyle = [UInt8](repeating: 0, count: n)
        fixture = [UInt8](repeating: 0, count: n)
        decor = [UInt8](repeating: 0, count: n)
        wallItem = [UInt8](repeating: 0, count: n)
        hp = [Float](repeating: 0, count: n)
        maxHP = [Float](repeating: 1, count: n)
        region = [Int32](repeating: -1, count: n)
        hallMask = [Bool](repeating: false, count: n)
    }

    @inline(__always) private func i(_ x: Int, _ y: Int) -> Int { y * w + x }
    @inline(__always) private func ok(_ x: Int, _ y: Int) -> Bool { x >= 0 && y >= 0 && x < w && y < h }
    private func t(_ x: Int, _ y: Int) -> Tile { ok(x, y) ? tiles[i(x, y)] : .space }

    // MARK: Script API (map coords, y down)

    @discardableResult
    func room(_ name: String, _ kind: RoomKind, _ x: Int, _ y: Int, _ rw: Int, _ rh: Int,
              windows: Bool = false, furnish: Bool = true, parts: [RoomRect] = []) -> Int {
        let id = rooms.count
        var r = Room(id: id, name: name, x: x, y: y, w: rw, h: rh, kind: kind)
        if parts.count > 1 {
            let ax = parts.map(\.x).min()!, ay = parts.map(\.y).min()!
            let bx = parts.map { $0.x + $0.w }.max()!, by = parts.map { $0.y + $0.h }.max()!
            r.x = ax; r.y = ay; r.w = bx - ax; r.h = by - ay
            r.parts = parts
        }
        rooms.append(r)
        roomWindows.append(windows)
        if !furnish { noFurnish.insert(id) }
        return id
    }

    /// A corridor along a polyline of points (usually room centres), `width` tiles wide.
    func hall(_ pts: [(Int, Int)], width: Int = 3, style: FloorStyle = .steel, windows: Bool = false) {
        let lo = -(width - 1) / 2, hi = width / 2
        var path: [(Int, Int)] = []
        for k in 0..<(pts.count - 1) {
            let (ax, ay) = pts[k], (bx, by) = pts[k + 1]
            if ax == bx {
                for y in stride(from: ay, through: by, by: by >= ay ? 1 : -1) { path.append((ax, y)) }
            } else {
                for x in stride(from: ax, through: bx, by: bx >= ax ? 1 : -1) { path.append((x, ay)) }
            }
        }
        for (s, (x, y)) in path.enumerated() {
            for dy in lo...hi {
                for dx in lo...hi {
                    let px = x + dx, py = y + dy
                    guard px > 0, py > 0, px < w - 1, py < h - 1 else { continue }
                    let k = i(px, py)
                    if tiles[k] == .space || hallMask[k] {
                        tiles[k] = .floor
                        floorStyle[k] = UInt8(style.rawValue)
                        hallMask[k] = true
                    }
                }
            }
            if s % 7 == 3 && width >= 2 { hallLights.append((x, y)) }
            if s % 11 == 5 && width >= 3 { decorAt(x + hi, y, rng.chance(0.5) ? .vent : .scrubber) }
        }
        if windows { windowHalls.append(path) }
    }

    func door(_ x: Int, _ y: Int) { explicitDoors.append((x, y)) }
    /// A 2x2 block of wall standing inside a room: cover in boss arenas.
    func pillar(_ x: Int, _ y: Int) { pillars.append((x, y)) }
    func place(_ f: Fixture, _ x: Int, _ y: Int) { fixed.append((f, x, y)) }
    func decorAt(_ x: Int, _ y: Int, _ d: Decor) { if ok(x, y) { decor[i(x, y)] = UInt8(d.rawValue) } }
    func structure(_ k: EnemyKind, _ x: Float, _ y: Float) { mapPlacements.append((.structure(k), x, y)); reserve(x, y, k.radius) }
    func turret(_ x: Int, _ y: Int) { mapPlacements.append((.turret, Float(x) + 0.5, Float(y) + 0.5)); reserve(Float(x) + 0.5, Float(y) + 0.5, 16) }
    func artifact(_ x: Int, _ y: Int) { mapPlacements.append((.artifact, Float(x) + 0.5, Float(y) + 0.5)); reserve(Float(x) + 0.5, Float(y) + 0.5, 40) }
    func boss(_ k: EnemyKind, _ x: Int, _ y: Int) { mapPlacements.append((.boss(k), Float(x) + 0.5, Float(y) + 0.5)); reserve(Float(x) + 0.5, Float(y) + 0.5, 40) }
    func teleporter(_ x: Int, _ y: Int) { mapPlacements.append((.teleporter, Float(x) + 0.5, Float(y) + 0.5)); reserve(Float(x) + 0.5, Float(y) + 0.5, 56) }
    func solar(_ x: Int, _ y: Int, _ sw: Int, _ sh: Int) { solars.append((x, y, sw, sh)) }

    /// Keeps furniture away from a spot (map coords in tiles, radius in world units).
    private func reserve(_ x: Float, _ y: Float, _ radius: Float) {
        let r = Int((radius + 24) / Station.tileSize) + 1
        let cx = Int(x), cy = Int(y)
        for yy in (cy - r)...(cy + r) { for xx in (cx - r)...(cx + r) where ok(xx, yy) { reserved.insert(i(xx, yy)) } }
    }

    // MARK: Finalisation

    func finish() {
        // Room floors override halls.
        for r in rooms {
            for p in r.rects { for y in p.y..<(p.y + p.h) {
                for x in p.x..<(p.x + p.w) where ok(x, y) {
                    let k = i(x, y)
                    tiles[k] = .floor
                    floorStyle[k] = UInt8((r.floorOverride ?? r.kind.floor).rawValue)
                    hallMask[k] = false
                    region[k] = Int32(r.id)
                }
            } }
        }
        for (px, py) in pillars {
            for (dx, dy) in [(0, 0), (1, 0), (0, 1), (1, 1)] where ok(px + dx, py + dy) {
                let k = i(px + dx, py + dy)
                tiles[k] = .wall
                hallMask[k] = false
                region[k] = -1
            }
        }
        // Walls around every floor.
        for y in 0..<h {
            for x in 0..<w where tiles[i(x, y)] == .space {
                var touches = false
                for dy in -1...1 { for dx in -1...1 where t(x + dx, y + dy) == .floor { touches = true } }
                if touches { tiles[i(x, y)] = .wall }
            }
        }
        // Reinforced walls around secure rooms.
        for r in rooms where r.kind.reinforced {
            for y in (r.y - 1)...(r.y + r.h) {
                for x in (r.x - 1)...(r.x + r.w) where ok(x, y) && tiles[i(x, y)] == .wall { wallStyle[i(x, y)] = 1 }
            }
        }
        // Doors: hall tiles sitting on a room's wall ring.
        for r in rooms {
            for y in (r.y - 1)...(r.y + r.h) {
                for x in (r.x - 1)...(r.x + r.w) where ok(x, y) && !r.contains(x, y) {
                    let k = i(x, y)
                    guard hallMask[k], tiles[k] == .floor else { continue }
                    let adj4 = [(1, 0), (-1, 0), (0, 1), (0, -1)].contains { r.contains(x + $0.0, y + $0.1) }
                    let adj8 = adj4 || [(1, 1), (-1, 1), (1, -1), (-1, -1)].contains { r.contains(x + $0.0, y + $0.1) }
                    guard adj8 else { continue }
                    if !adj4 { tiles[k] = .wall; continue }
                    makeDoor(k, style: r.kind.doorStyle)
                }
            }
        }
        for (x, y) in explicitDoors where ok(x, y) {
            let k = i(x, y)
            let style = rooms.first { $0.contains(x + 1, y) || $0.contains(x - 1, y) || $0.contains(x, y + 1) || $0.contains(x, y - 1) }?.kind.doorStyle ?? 0
            makeDoor(k, style: style)
        }
        for k in doorTiles { region[k] = -2 }

        // Hall regions (flood fill, sealed by doors).
        var next = Int32(rooms.count)
        for k in 0..<(w * h) where tiles[k] == .floor && region[k] == -1 {
            var stack = [k]
            region[k] = next
            while let c = stack.popLast() {
                let cx = c % w, cy = c / w
                for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
                    let nx = cx + dx, ny = cy + dy
                    guard ok(nx, ny) else { continue }
                    let ni = i(nx, ny)
                    if tiles[ni] == .floor && region[ni] == -1 { region[ni] = next; stack.append(ni) }
                }
            }
            next += 1
        }

        // Windows on exterior walls of windowed rooms / glass halls.
        func exterior(_ x: Int, _ y: Int) -> Bool {
            guard t(x, y) == .wall else { return false }
            let hRun = t(x - 1, y) != .space && t(x + 1, y) != .space && t(x - 1, y) != .floor && t(x + 1, y) != .floor
            let vRun = t(x, y - 1) != .space && t(x, y + 1) != .space && t(x, y - 1) != .floor && t(x, y + 1) != .floor
            let hFace = (t(x, y - 1) == .space && t(x, y + 1) == .floor) || (t(x, y + 1) == .space && t(x, y - 1) == .floor)
            let vFace = (t(x - 1, y) == .space && t(x + 1, y) == .floor) || (t(x + 1, y) == .space && t(x - 1, y) == .floor)
            return (hRun && hFace) || (vRun && vFace)
        }
        var windowSpots: [Int] = []
        for r in rooms where roomWindows[r.id] {
            for y in (r.y - 1)...(r.y + r.h) {
                for x in (r.x - 1)...(r.x + r.w) where ok(x, y) && exterior(x, y) {
                    let along = (y == r.y - 1 || y == r.y + r.h) ? x - r.x : y - r.y
                    if along % 4 != 3 { windowSpots.append(i(x, y)) }
                }
            }
        }
        for path in windowHalls {
            for (s, (x, y)) in path.enumerated() where s % 4 != 0 {
                for dy in -2...2 { for dx in -2...2 where ok(x + dx, y + dy) && exterior(x + dx, y + dy) { windowSpots.append(i(x + dx, y + dy)) } }
            }
        }
        for k in windowSpots where tiles[k] == .wall {
            tiles[k] = .window
            hp[k] = 45; maxHP[k] = 45
        }

        // Solar arrays in open space.
        for (sx, sy, sw, sh) in solars {
            for y in sy..<(sy + sh) {
                for x in sx..<(sx + sw) where ok(x, y) && tiles[i(x, y)] == .space {
                    decor[i(x, y)] = UInt8((y - sy) % 3 == 1 ? Decor.lattice.rawValue : Decor.solar.rawValue)
                }
            }
        }

        // Fixed fixtures first, then furnish rooms.
        for (f, x, y) in fixed where ok(x, y) { setFixture(i(x, y), f) }
        for r in rooms where !noFurnish.contains(r.id) { furnish(r) }

        // Lights.
        for r in rooms { for p in r.rects {
            let stepX = p.w > 10 ? 5 : max(3, p.w / 2), stepY = p.h > 9 ? 5 : max(3, p.h / 2)
            for gy in stride(from: p.y + stepY / 2, to: p.y + p.h, by: stepY) {
                for gx in stride(from: p.x + stepX / 2, to: p.x + p.w, by: stepX) {
                    lights.append(StationLight(x: gx, y: gy, color: r.kind.lightColor, radius: 7, intensity: 1.05,
                                               flicker: rng.chance(0.06), seed: rng.float()))
                }
            }
        } }
        for (x, y) in hallLights where ok(x, y) && tiles[i(x, y)] == .floor {
            let maint = floorStyle[i(x, y)] == UInt8(FloorStyle.plating.rawValue)
            if rng.chance(maint ? 0.5 : 0.15) { continue }
            lights.append(StationLight(x: x, y: y, color: maint ? V3(0.85, 0.75, 0.55) : V3(0.95, 0.95, 0.9),
                                       radius: maint ? 4.5 : 6.5, intensity: maint ? 0.7 : 0.95,
                                       flicker: rng.chance(maint ? 0.4 : 0.12), seed: rng.float()))
        }
        for k in 0..<(w * h) where tiles[k] == .machine {
            if let g = Fixture(rawValue: Int(fixture[k]))?.glow {
                lights.append(StationLight(x: k % w, y: k / w, color: g, radius: 2.2, intensity: 0.5, flicker: false, seed: rng.float()))
            }
        }

        flipToWorld()
    }

    private func makeDoor(_ k: Int, style: Int) {
        tiles[k] = .door
        wallStyle[k] = UInt8(style)
        hallMask[k] = false
        if !doorTiles.contains(k) { doorTiles.append(k) }
    }

    private func setFixture(_ k: Int, _ f: Fixture) {
        guard tiles[k] == .floor else { return }
        tiles[k] = .machine
        fixture[k] = UInt8(f.rawValue)
        decor[k] = 0
        let base: Float = f.tall ? 14 : 9      // props are flimsy: stray spells wreck rooms
        hp[k] = base; maxHP[k] = base
    }

    // MARK: Furnishing

    /// Every room is laid out the way that department really works (SS14 style): equipment against the walls,
    /// islands and rows with aisles lined up on the doors. Plans are written facing a "back wall" and turned to fit
    /// each rectangle of the room; long rectangles are split into two work areas.
    private func furnish(_ r: Room) {
        for (pi, p) in r.rects.enumerated() { furnishPart(r, p, index: pi) }
        let big = r.rects.count > 1 || r.rects.contains { max($0.w, $0.h) >= 22 }
        if r.event == .boss { arena(r) } else { fillGaps(r); if big { runner(r) } else { inlay(r) } }
        hangWallItems(r)
    }

    /// The boss's room keeps its furniture round the edges, but the middle is cleared into a ring:
    /// hazard paint at the edge, a holopad in the centre and four steel pylons to duck behind.
    private func arena(_ r: Room) {
        let p = r.rects.first ?? RoomRect(x: r.x, y: r.y, w: r.w, h: r.h)
        let cx = Float(p.x) + Float(p.w) / 2 - 0.5, cy = Float(p.y) + Float(p.h) / 2 - 0.5
        let rw = max(3, Float(min(p.w, p.h * 2)) * 0.4), rh = max(3, Float(p.h) * 0.4)
        func d(_ x: Int, _ y: Int) -> Float { let u = (Float(x) - cx) / rw, v = (Float(y) - cy) / rh; return u * u + v * v }
        for y in p.y..<(p.y + p.h) { for x in p.x..<(p.x + p.w) where ok(x, y) {
            let k = i(x, y), dd = d(x, y)
            guard dd < 1.15 else { continue }
            if tiles[k] == .machine && fixture[k] != 0 { tiles[k] = .floor; fixture[k] = 0; hp[k] = 0; maxHP[k] = 0 }
            if tiles[k] == .floor && decor[k] != UInt8(Decor.rug.rawValue) { decor[k] = 0 }
        } }
        // the fighting floor: dark plating inside the ring, bright steel round its edge
        let ax0 = Int((cx - rw * 0.95).rounded()), ax1 = Int((cx + rw * 0.95).rounded())
        let ay0 = max(p.y + 1, Int((cy - rh * 1.05).rounded())), ay1 = min(p.y + p.h - 2, Int((cy + rh * 1.05).rounded()))
        for y in ay0...ay1 { for x in ax0...ax1 where ok(x, y) && r.contains(x, y) {
            let edgeX = x == ax0 || x == ax1, edgeY = y == ay0 || y == ay1
            if edgeX && edgeY { continue }                       // clipped corners
            floorStyle[i(x, y)] = UInt8((edgeX || edgeY ? FloorStyle.steel : FloorStyle.dark).rawValue)
        } }
        let ci = i(Int(cx.rounded()), Int(cy.rounded()))
        if tiles[ci] == .floor { decor[ci] = UInt8(Decor.holopad.rawValue) }
        for (sx, sy) in [(-1, -1), (1, -1), (-1, 1), (1, 1)] {
            let x = Int((cx + Float(sx) * rw * 0.55).rounded()), y = Int((cy + Float(sy) * rh * 0.58).rounded())
            if ok(x, y) { decor[i(x, y)] = 0; _ = tryPlace(.pylon, x, y, room: r) }
        }
        if p.w >= 26 {
            // a long hall gets a second pair further out, so the ends aren't bare
            for sx in [-1, 1] {
                let x = Int((cx + Float(sx) * rw * 1.15).rounded()), y = Int(cy.rounded())
                if ok(x, y) && d(x, y) > 1.15 { decor[i(x, y)] = 0; _ = tryPlace(.pylon, x, y, room: r) }
            }
        }
    }

    /// The floor material that sets off a base floor (a plaza, a runner), if any.
    private func accent(_ base: FloorStyle) -> FloorStyle? {
        switch base {
        case .steel: .dark
        case .white: .blueTile
        case .dark: .steel
        case .plating, .engine: .dark
        case .hydro: .steel
        case .blueTile: .white
        default: nil
        }
    }

    /// A big room's spine: one continuous runner down every stretch, meeting at the elbow,
    /// so a long hall or an L reads as one room, with the areas strung along it.
    private func runner(_ r: Room) {
        let ps = r.rects
        guard let p0 = ps.first else { return }
        let base = FloorStyle(rawValue: Int(floorStyle[i(p0.x + p0.w / 2, p0.y + p0.h / 2)])) ?? .steel
        let style = UInt8((runnerStyle ?? accent(base) ?? (base == .wood ? .carpetRed : .dark)).rawValue)
        let trim = UInt8(FloorStyle.steel.rawValue)
        // each stretch's centre line, along its long axis
        func line(_ p: RoomRect) -> (horizontal: Bool, c: Int) { p.w >= p.h ? (true, p.y + p.h / 2) : (false, p.x + p.w / 2) }
        let l0 = line(p0)
        for (pi, p) in ps.enumerated() {
            let (hz, c) = line(p)
            var a = hz ? p.x + 1 : p.y + 1, b = hz ? p.x + p.w - 2 : p.y + p.h - 2
            // the second stretch of an L runs on into the first until it meets that runner
            if pi > 0 && hz != l0.horizontal { a = min(a, l0.c - 1); b = max(b, l0.c + 1) }
            for s in a...b { for d in -2...2 {
                let (x, y) = hz ? (s, c + d) : (c + d, s)
                guard ok(x, y), r.contains(x, y), tiles[i(x, y)] == .floor || tiles[i(x, y)] == .machine else { continue }
                floorStyle[i(x, y)] = abs(d) == 2 ? (base == .steel || base == .dark ? UInt8(FloorStyle.plating.rawValue) : trim) : style
            } }
        }
    }

    /// Big rooms get their floor laid in two materials: a trim along the walls and a plaza in the middle,
    /// the way a real deck is tiled, so the floor isn't one flat field.
    private func inlay(_ r: Room) {
        for p in r.rects where p.w * p.h >= 110 && p.w >= 10 && p.h >= 9 {
            let base = FloorStyle(rawValue: Int(floorStyle[i(p.x + p.w / 2, p.y + p.h / 2)])) ?? .steel
            let plaza: FloorStyle?
            switch base {
            case .steel: plaza = .dark
            case .white: plaza = .blueTile
            case .dark: plaza = .steel
            case .wood: plaza = nil
            case .plating, .engine: plaza = .dark
            case .hydro: plaza = .steel
            case .blueTile: plaza = .white
            default: plaza = nil
            }
            guard let plaza else { continue }
            // the plaza: inset two tiles, corners clipped so it reads as laid, not painted
            let x0 = p.x + 2, x1 = p.x + p.w - 3, y0 = p.y + 2, y1 = p.y + p.h - 3
            guard x1 - x0 >= 4, y1 - y0 >= 3 else { continue }
            for y in y0...y1 { for x in x0...x1 where ok(x, y) && r.contains(x, y) {
                let corner = (x == x0 || x == x1) && (y == y0 || y == y1)
                if !corner { floorStyle[i(x, y)] = UInt8(plaza.rawValue) }
            } }
        }
    }

    /// Big rooms get islands in their empty middles, so the floor isn't one bare field.
    /// An island only goes where a 5x5 patch is clear, so there is always a walkway round it.
    private func fillGaps(_ r: Room) {
        for p in r.rects where p.w * p.h >= 110 && p.w >= 10 && p.h >= 9 {
            let islands: [[(Fixture?, Decor?, Int, Int)]]
            switch r.kind {
            case .atrium, .arrivals, .chapel:
                islands = [[(.plant, nil, 0, 0), (.pew, nil, 1, 0), (.pew, nil, -1, 0)], [(.vending, nil, 0, 0), (.trashBin, nil, 1, 0)]]
            case .dorms, .cafeteria, .bar, .lounge, .library, .captain, .casino, .arcade:
                islands = [[(.tableWood, nil, 0, 0), (.tableWood, nil, 1, 0), (nil, .chair, 0, -1), (nil, .chair, 1, -1), (nil, .chairUp, 0, 1), (nil, .chairUp, 1, 1)],
                           [(.plant, nil, 0, 0), (nil, .rug, 1, 0), (nil, .rug, -1, 0)]]
            case .cargo, .storage, .mining:
                islands = [[(.cargoCrate, nil, 0, 0), (.crate, nil, 1, 0), (.crateSteel, nil, 0, 1), (nil, .loadingZone, 1, 1)], [(.oreBox, nil, 0, 0), (.crate, nil, 1, 0)]]
            case .engineering, .reactor, .atmos:
                islands = [[(.canisterO2, nil, 0, 0), (.canisterN2, nil, 1, 0), (nil, .hazard, 0, 1), (nil, .hazard, 1, 1)], [(.portaGen, nil, 0, 0), (nil, .wires, 1, 0), (nil, .wires, -1, 0)]]
            case .medbay, .chemistry:
                islands = [[(.medBed, nil, 0, 0), (.ivStand, nil, 1, 0)], [(.table, nil, 0, 0), (.sink, nil, 1, 0)]]
            case .research, .robotics:
                islands = [[(.techfab, nil, 0, 0), (.console, nil, 1, 0), (nil, .holopad, 0, 1)], [(.table, nil, 0, 0), (.table, nil, 1, 0)]]
            case .security, .vault:
                islands = [[(.desk, nil, 0, 0), (.deskComputer, nil, 1, 0), (nil, .officeChair, 0, 1), (nil, .officeChair, 1, 1)], [(.crateSteel, nil, 0, 0), (.weaponRack, nil, 1, 0)]]
            case .telecomms, .aiCore, .bridge:
                islands = [[(.server, nil, 0, 0), (.server, nil, 1, 0)], [(.console, nil, 0, 0), (.consoleBlue, nil, 1, 0)]]
            case .hydroponics:
                islands = [[(.hydroTray, nil, 0, 0), (.hydroTray, nil, 1, 0)], [(.waterTank, nil, 0, 0), (nil, .drain, 1, 0)]]
            default:
                islands = [[(.plant, nil, 0, 0)]]
            }
            func clear(_ x: Int, _ y: Int) -> Bool {
                for yy in (y - 2)...(y + 2) { for xx in (x - 1)...(x + 2) {
                    guard p.contains(xx, yy), ok(xx, yy) else { return false }
                    let k = i(xx, yy)
                    guard tiles[k] == .floor, !reserved.contains(k), decor[k] == 0 || decor[k] == UInt8(Decor.rug.rawValue) else { return false }
                } }
                for yy in (y - 3)...(y + 3) { for xx in (x - 3)...(x + 4) where ok(xx, yy) && tiles[i(xx, yy)] == .door { return false } }
                // and keep a tile of air from the walls' furniture
                for yy in (y - 1)...(y + 2) { for xx in (x - 2)...(x + 3) where ok(xx, yy) && tiles[i(xx, yy)] == .machine { return false } }
                return true
            }
            let cx = p.x + p.w / 2, cy = p.y + p.h / 2
            var spots: [(Int, Int)] = []
            for y in (p.y + 2)..<(p.y + p.h - 2) { for x in (p.x + 2)..<(p.x + p.w - 3) { spots.append((x, y)) } }
            // spread out from the middle; every island picks the next clear spot
            spots.sort { abs($0.0 - cx) + abs($0.1 - cy) * 2 < abs($1.0 - cx) + abs($1.1 - cy) * 2 }
            var placed = 0
            let maxIslands = max(1, p.w * p.h / 50)
            for (x, y) in spots where placed < maxIslands && clear(x, y) {
                for (f, dcr, dx, dy) in islands[placed % islands.count] {
                    if let f = f { _ = tryPlace(f, x + dx, y + dy, room: r) }
                    else if let dcr = dcr, ok(x + dx, y + dy), tiles[i(x + dx, y + dy)] == .floor { decor[i(x + dx, y + dy)] = UInt8(dcr.rawValue) }
                }
                placed += 1
            }
        }
    }

    private func furnishPart(_ r: Room, _ p: RoomRect, index pi: Int) {
        let kind = r.kind
        // Which sides open onto another part of the same room (an L's elbow)?
        func open(_ side: Int) -> Bool {
            switch side {
            case 0: return (p.x..<(p.x + p.w)).contains { r.contains($0, p.y - 1) }          // north
            case 1: return (p.x..<(p.x + p.w)).contains { r.contains($0, p.y + p.h) }        // south
            case 2: return (p.y..<(p.y + p.h)).contains { r.contains(p.x - 1, $0) }          // west
            default: return (p.y..<(p.y + p.h)).contains { r.contains(p.x + p.w, $0) }       // east
            }
        }
        // Pick the back wall: a real wall, ideally the north one (where wall-mounted kit shows) and along the long side.
        var best = 0, bestScore = -1
        for side in 0..<4 {
            var s = open(side) ? 0 : 100
            let along = side < 2 ? p.w : p.h, across = side < 2 ? p.h : p.w
            if along >= across { s += 20 }
            if side == 0 { s += 12 } else if side == 1 { s += 4 }
            if s > bestScore { bestScore = s; best = side }
        }
        let W = best < 2 ? p.w : p.h, H = best < 2 ? p.h : p.w
        func map(_ u: Int, _ v: Int) -> (Int, Int) {
            switch best {
            case 0: return (p.x + u, p.y + v)
            case 1: return (p.x + u, p.y + p.h - 1 - v)
            case 2: return (p.x + v, p.y + u)
            default: return (p.x + p.w - 1 - v, p.y + u)
            }
        }
        /// Doorways keep their lane clear (the tile beside a door and the two in front), and so does an L's elbow.
        func blocked(_ x: Int, _ y: Int) -> Bool {
            // only the two tiles straight in front of each door tile; furniture may stand right beside the frame
            for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1), (2, 0), (-2, 0), (0, 2), (0, -2)] where t(x + dx, y + dy) == .door { return true }
            for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1), (2, 0), (-2, 0), (0, 2), (0, -2)] where r.contains(x + dx, y + dy) && !p.contains(x + dx, y + dy) { return true }
            return false
        }
        let flipChairs = best == 1
        // Zones: a long rectangle becomes two work areas side by side.
        let zones = W >= 22 ? 2 : 1
        for z in 0..<zones {
            let zx0 = zones == 1 ? 0 : (z == 0 ? 0 : W / 2 + 1)
            let zx1 = zones == 1 ? W - 1 : (z == 0 ? W / 2 - 2 : W - 1)
            let x0 = zx0, x1 = zx1, y0 = 0, y1 = H - 1
            let cx = (x0 + x1 + 1) / 2, cy = H / 2
            let zw = x1 - x0 + 1
            @discardableResult func put(_ f: Fixture, _ u: Int, _ v: Int) -> Bool {
                guard u >= x0, u <= x1, v >= y0, v <= y1 else { return false }
                let (x, y) = map(u, v)
                guard !blocked(x, y) else { return false }
                return tryPlace(f, x, y, room: r)
            }
            func deco(_ u: Int, _ v: Int, _ d: Decor) {
                guard u >= x0, u <= x1, v >= y0, v <= y1 else { return }
                let (x, y) = map(u, v)
                guard ok(x, y), t(x, y) == .floor, decor[i(x, y)] == 0 else { return }
                var dd = d
                if flipChairs { if d == .chair { dd = .chairUp } else if d == .chairUp { dd = .chair } }
                decor[i(x, y)] = UInt8(dd.rawValue)
            }
            func run(_ pattern: [Fixture], _ v: Int, _ a: Int, _ b: Int, gap: Int = 0) {
                guard a <= b, !pattern.isEmpty else { return }
                var k = 0
                for u in stride(from: a, through: b, by: 1 + gap) { if put(pattern[k % pattern.count], u, v) { k += 1 } }
            }
            func runV(_ pattern: [Fixture], _ u: Int, _ a: Int, _ b: Int, gap: Int = 0) {
                guard a <= b, !pattern.isEmpty else { return }
                var k = 0
                for v in stride(from: a, through: b, by: 1 + gap) { if put(pattern[k % pattern.count], u, v) { k += 1 } }
            }
            /// Along the back wall, centred, `pattern` laid out once (not cycled).
            func can(_ u: Int, _ v: Int) -> Bool {
                guard u >= x0, u <= x1, v >= y0, v <= y1 else { return false }
                let (x, y) = map(u, v)
                return ok(x, y) && t(x, y) == .floor && !reserved.contains(i(x, y)) && !blocked(x, y)
            }
            /// Along the back wall: the pattern packed into the free spots nearest the middle (doors break it up), in order.
            func backRow(_ pattern: [Fixture], v: Int = 0) {
                let mid2 = x0 + x1
                let spots = (x0...x1).filter { can($0, v) }.sorted { abs(2 * $0 - mid2) < abs(2 * $1 - mid2) }.prefix(pattern.count).sorted()
                for (k, u) in spots.enumerated() { put(pattern[k], u, v) }
            }
            /// The whole back wall, cycling the pattern.
            func back(_ pattern: [Fixture], inset: Int = 0, gap: Int = 0) { run(pattern, y0, x0 + inset, x1 - inset, gap: gap) }
            func sides(_ pattern: [Fixture], from a: Int, to b: Int, gap: Int = 0) {
                // only real walls: in a two-zone room the inner edge of each zone faces the other zone
                if zones == 1 || z == 0 { runV(pattern, x0, a, b, gap: gap) }
                if zones == 1 || z == 1 { runV(pattern, x1, a, b, gap: gap) }
            }
            func front(_ pattern: [Fixture], inset: Int = 1, gap: Int = 0) { run(pattern, y1, x0 + inset, x1 - inset, gap: gap) }
            /// Two runs either side of a centre aisle.
            func aisle(_ pattern: [Fixture], _ v: Int, inset: Int = 1, gap: Int = 0) {
                run(pattern, v, x0 + inset, cx - 2, gap: gap); run(pattern, v, cx + 1, x1 - inset, gap: gap)
            }
            func table(_ u: Int, _ v: Int, _ f: Fixture = .tableWood, seats: Bool = true) {
                guard put(f, u, v) else { return }
                let two = put(f, u + 1, v)
                if seats {
                    deco(u, v + 1, .chair); deco(u, v - 1, .chairUp)
                    if two { deco(u + 1, v + 1, .chair); deco(u + 1, v - 1, .chairUp) }
                }
            }
            func tables(_ top: Int, _ bottom: Int, _ f: Fixture = .tableWood, step: Int = 4) {
                guard top <= bottom else { return }
                for v in stride(from: top, through: bottom, by: 3) {
                    for u in stride(from: x0 + 2, through: x1 - 3, by: step) where !(u <= cx && u + 1 >= cx - 1) || zw < 8 { table(u, v, f) }
                }
            }
            func rug(_ a: Int, _ b: Int, _ c: Int, _ d: Int) {
                guard a <= c, b <= d else { return }
                for v in b...d { for u in a...c { deco(u, v, .rug) } }
            }
            func corners(_ f: Fixture, front: Bool = true, rear: Bool = false) {
                if rear { put(f, x0, y0); put(f, x1, y0) }
                if front { put(f, x0, y1); put(f, x1, y1) }
            }
            /// A desk with a computer and an office chair in front of it.
            func workstation(_ u: Int, _ v: Int, computer: Bool = true) {
                if put(computer ? .deskComputer : .desk, u, v) { deco(u, v + 1, .officeChair) }
            }
            let mid = H >= 9
            let variant = zones == 2 ? z : (pi % 2)

            // A big room has one main area; every other stretch is a different kind of space that belongs to it
            // (a waiting area off an office, a loading bay off engineering), never a copy of the main room.
            if !(pi == 0 && z == 0) && kind != .arrivals {
                let style = (pi + z + r.id) % 2
                switch kind {
                case .captain, .bridge, .library, .security, .vault, .aiCore, .telecomms:
                    if style == 0 {
                        // the waiting area: shelves and a vending machine, a rug, two tables to wait at
                        backRow([.bookshelf, .plant, kind == .security ? .secVendor : .vending, .plant, .bookshelf])
                        rug(cx - 4, cy - 1, cx + 3, cy + 2)
                        table(cx - 3, cy); table(cx + 1, cy)
                        corners(.plant)
                        sides([.filing, .plant], from: 2, to: y1 - 1, gap: 2)
                    } else {
                        // the records corner: filing along the wall, two clerks' desks, a holopad between
                        back([.filing, .bookshelf, .filing], inset: 1)
                        workstation(cx - 3, cy - 1); workstation(cx + 2, cy - 1)
                        deco(cx, cy + 1, .holopad)
                        front([.filing, .plant], inset: 2, gap: 2)
                    }
                case .engineering, .reactor, .atmos, .cargo, .storage, .mining, .robotics:
                    if style == 0 {
                        // the loading bay: pallets in the corners, a painted bay in the middle, hazard tape at the edge
                        backRow([.consoleAmber, .locker, .locker])
                        for (u, v, f) in [(x0 + 1, 2, Fixture.cargoCrate), (x0 + 2, 2, .crate), (x0 + 1, 3, .crateSteel),
                                          (x1 - 1, 2, .crate), (x1 - 2, 2, .cargoCrate), (x1 - 1, 3, .oreBox)] {
                            deco(u, v, .loadingZone); put(f, u, v)
                        }
                        if mid { for v in (cy - 1)...(cy + 1) { for u in (cx - 2)...(cx + 1) { deco(u, v, .loadingZone) } }; put(.crateSteel, cx - 1, cy) }
                        for u in (x0 + 1)...(x1 - 1) { deco(u, y1, .hazard) }
                    } else {
                        // the workbench: lathes on the wall, a bench down the middle, gas bottles along the sides
                        backRow([.fabricator, .techfab, .lockerEng, .lockerEng])
                        if mid { aisle([.table, .table], cy, inset: 3); for u in (x0 + 3)...(x1 - 3) where abs(u - cx) > 1 { deco(u, cy + 1, .stool) } }
                        sides(kind == .reactor || kind == .atmos ? [.canisterPlasma, .canisterO2] : [.canisterO2, .canisterN2, .portaGen], from: 2, to: y1 - 1, gap: 1)
                        for u in (x0 + 1)...(x1 - 1) { deco(u, y1, .wires) }
                    }
                case .research, .pens, .chemistry, .medbay:
                    let locker: Fixture = kind == .research || kind == .pens ? .lockerEng : .lockerMed
                    if style == 0 {
                        // the break nook: a sink and the fridge, a table, plants
                        backRow([.sink, .vendingSoda, .smartFridge, .sink])
                        table(cx - 1, cy)
                        corners(.plant, front: true, rear: false)
                        sides([locker, .plant], from: 2, to: y1 - 1, gap: 2)
                    } else {
                        // the stores: lockers and fridges, a sorting counter
                        back([locker, .smartFridge, locker], inset: 1, gap: 1)
                        if mid { aisle([.counter, .counter], cy, inset: 3) }
                        front([.trashBin, .plant], inset: 2, gap: 3)
                    }
                default:
                    if style == 0 {
                        // more seating
                        tables(2, y1 - 1)
                        corners(.plant, front: true, rear: true)
                        sides([.plant, .vending], from: 2, to: y1 - 1, gap: 2)
                    } else {
                        // a green corner: planters, benches round a rug
                        aisle([.plant], 0, inset: 1, gap: 2)
                        if mid { rug(cx - 3, cy - 1, cx + 2, cy + 1); aisle([.pew, .pew], cy - 2, inset: 2); aisle([.pew, .pew], cy + 2, inset: 2) }
                        front([.plant, .trashBin], inset: 1, gap: 2)
                    }
                }
                continue
            }

            switch kind {
            case .arrivals:
                backRow([.vendingSoda, .vending, .trashBin, .emergencyCloset, .fireCloset])
                for v in [cy - 2, cy + 2] where v > 1 && v < y1 { for u in (x0 + 1)...(x1 - 1) where abs(u - cx) > 2 { deco(u, v, v < cy ? .chair : .chairUp) } }
                sides([.plant, .emergencyCloset, .vending], from: 2, to: y1 - 1, gap: 1)
                front([.locker, .plant], inset: 1, gap: 1)
                corners(.plant, front: true, rear: true)
            case .atrium:
                corners(.plant, front: true, rear: true)
                put(.plant, x0, cy); put(.plant, x1, cy)
                deco(cx, cy, .holopad)
                for u in [cx - 3, cx + 2] { put(.pew, u, cy - 2); put(.pew, u + 1, cy - 2) }
                for u in [cx - 3, cx + 2] { put(.pew, u, cy + 2); put(.pew, u + 1, cy + 2) }
                backRow([.vending, .trashBin, .vendingSoda])
                sides([.vending, .plant], from: 2, to: y1 - 1, gap: 2)
            case .bridge:
                // the command horseshoe: consoles across the front window and down both sides, the meeting table behind
                back([.consoleBlue, .console, .consoleAmber, .console], inset: 1)
                runV([.console, .consoleRed], x0, 1, min(3, y1 - 2)); runV([.console, .consoleBlue], x1, 1, min(3, y1 - 2))
                for u in (x0 + 2)...(x1 - 2) where abs(u - cx) <= 1 || u == cx - 2 { deco(u, 1, .officeChair) }
                if mid {
                    for u in (cx - 2)...(cx + 1) { put(.tableWood, u, cy + 1) }
                    for u in (cx - 2)...(cx + 1) { deco(u, cy, .chairUp); deco(u, cy + 2, .chair) }
                }
                deco(cx, y1 - 1, .holopad)
                corners(.filing); put(.plant, x0, y1 - 1); put(.plant, x1, y1 - 1)
            case .captain:
                backRow([.bookshelf, .bookshelf, .displayCase, .filing, .bookshelf, .bookshelf])
                workstation(cx - 1, 2); put(.desk, cx, 2)
                if variant == 0 {
                    put(.bed, x1 - 1, y1); put(.dresser, x1, y1); put(.locker, x1, y1 - 2)
                    rug(cx - 3, cy, cx + 2, y1 - 1)
                    table(x0 + 1, y1 - 1, .tableWood)
                    runV([.bookshelf, .plant], x0, 1, cy, gap: 0)
                } else {
                    for u in (cx - 2)...(cx + 1) { put(.tableWood, u, cy + 1) }
                    for u in (cx - 2)...(cx + 1) { deco(u, cy, .chairUp); deco(u, cy + 2, .chair) }
                }
                sides([.filing, .plant, .bookshelf], from: 1, to: y1 - 1, gap: 1)
                corners(.plant)
            case .security:
                if variant == 0 {
                    // the office: gear on the back wall, two officers' desks facing each other, the evidence lockers
                    back([.lockerSec, .lockerSec, .secVendor, .lockerSec, .weaponRack], inset: 1)
                    if mid { workstation(cx - 2, cy - 1); workstation(cx + 1, cy - 1); put(.desk, cx - 1, cy - 1); put(.desk, cx, cy - 1) }
                    sides([.filing, .lockerSec, .lockerSec], from: 1, to: y1 - 1)
                    front([.crateSteel, .lockerSec, .table], inset: 1)
                    table(x0 + 3, y1 - 2, .table); table(x1 - 4, y1 - 2, .table)
                    deco(cx, cy + 2, .holopad)
                } else {
                    // the armory: racks on the walls, ammo crates, a briefing table
                    back([.weaponRack, .weaponRack, .lockerSec], inset: 1)
                    sides([.weaponRack, .crateSteel], from: 2, to: y1 - 1, gap: 1)
                    for v in stride(from: 3, to: y1, by: 3) { aisle([.crateSteel, .crateSteel], v, inset: 3) }
                    put(.table, cx - 1, y1 - 1); put(.table, cx, y1 - 1)
                }
            case .medbay:
                if variant == 0 {
                    // the ward: beds along both walls with a drip beside each, supplies on the back wall, a cross on the floor
                    backRow([.lockerMed, .sink, .medVendor, .smartFridge, .medVendor, .sink, .lockerMed])
                    // beds head-to-wall down both sides, a drip stand between each pair
                    sides([.medBed, .ivStand], from: 1, to: y1 - 1)
                    front([.medBed, .ivStand], inset: 2)
                    // the nurses' station in the middle
                    if mid && zw >= 10 {
                        put(.counter, cx - 2, cy - 1); put(.deskComputer, cx - 1, cy - 1); put(.counter, cx, cy - 1); put(.counter, cx + 1, cy - 1)
                        deco(cx - 1, cy, .officeChair)
                        deco(cx - 1, cy + 2, .medCross); deco(cx, cy + 2, .medCross)
                    }
                } else {
                    // treatment: the operating table under its lamp, cryo tubes and sleepers, a tool tray
                    backRow([.cryoTube, .cryoTube, .sink, .chemMaster, .cryoTube, .cryoTube])
                    if mid {
                        put(.surgeryTable, cx - 1, cy); put(.surgeryTable, cx, cy)
                        put(.ivStand, cx - 2, cy - 1); put(.table, cx + 1, cy - 1)
                        put(.medVendor, x1, 2)
                    }
                    sides([.sleeper, .lockerMed], from: 2, to: y1 - 1)
                    front([.sleeper, .ivStand], inset: 2)
                }
                corners(.plant, front: zones == 1)
            case .chemistry:
                // dispensers and ChemMasters on the back wall, two lab benches, the reagent fridge
                back([.chemDispenser, .chemMaster, .sink, .chemDispenser, .chemMaster, .smartFridge], inset: 1)
                if mid {
                    aisle([.counter, .counter, .counter], cy - 1, inset: 2); aisle([.counter, .chemMaster, .counter], cy + 1, inset: 2)
                    for u in (x0 + 2)...(x1 - 2) where abs(u - cx) > 1 { deco(u, cy + 2, .stool) }
                }
                sides([.lockerMed, .sink, .smartFridge, .lockerMed], from: 1, to: y1 - 1)
                front([.counter, .counter, .chemMaster], inset: 2)
                corners(.trashBin)
            case .research, .pens:
                if kind == .pens {
                    back([.slimePen], inset: 1, gap: 1); run([.slimePen], y1, x0 + 1, x1 - 1, gap: 1)
                    workstation(cx - 1, cy); put(.techfab, cx + 1, cy); put(.sink, x0, cy); put(.lockerMed, x1, cy)
                } else if variant == 0 {
                    // the lab: protolathe and servers on the back wall, benches with experiments
                    backRow([.server, .techfab, .console, .server, .techfab, .server])
                    if mid { aisle([.table, .table], cy - 1, inset: 2); aisle([.table, .table], cy + 2, inset: 2) }
                    for u in (x0 + 2)...(x1 - 2) where abs(u - cx) > 1 { deco(u, cy, .stool) }
                    sides([.filing, .server, .lockerEng], from: 1, to: y1 - 1)
                    front([.table, .table, .techfab], inset: 2)
                    corners(.plant)
                } else {
                    // the server room: rows of R&D servers, a monitoring desk
                    back([.console, .server], inset: 1)
                    for v in stride(from: 2, through: y1 - 2, by: 3) { aisle([.server], v) }
                    workstation(cx - 1, y1 - 1)
                    deco(cx, 1, .holopad)
                }
            case .robotics:
                backRow([.techfab, .fabricator, .console, .fabricator, .techfab])
                if mid { put(.surgeryTable, cx - 1, cy); put(.surgeryTable, cx, cy); put(.table, cx + 1, cy) }
                sides([.lockerEng, .portaGen], from: 2, to: y1 - 1, gap: 1)
                table(x0 + 2, y1 - 1, .table, seats: false); table(x1 - 3, y1 - 1, .table, seats: false)
            case .aiCore, .telecomms:
                // server racks along the back and front, a monitoring ring round the core in the middle
                backRow([.server, .server, .consoleBlue, .server, .consoleBlue, .server, .server])
                aisle([.server], 2, inset: 2); if y1 >= 8 { aisle([.server], y1 - 2, inset: 2) }
                if mid {
                    deco(cx, cy, .holopad); deco(cx - 1, cy, .holopad)
                    put(.consoleBlue, cx - 3, cy); put(.console, cx + 2, cy)
                    deco(cx - 3, cy + 1, .officeChair); deco(cx + 2, cy + 1, .officeChair)
                }
                sides([.server, .consoleBlue], from: 1, to: y1 - 1, gap: 1)
            case .vault:
                // the strongroom: displays on the back wall, a counting table under the lamp, cages of crates at the ends
                back([.displayCase, .server], inset: 1, gap: 1)
                if mid {
                    for u in (cx - 2)...(cx + 1) { put(.tableWood, u, cy) }
                    for u in (cx - 2)...(cx + 1) { deco(u, cy - 1, .chairUp); deco(u, cy + 1, .chair) }
                    rug(cx - 3, cy - 2, cx + 2, cy + 2)
                }
                for u in [x0 + 2, x0 + 3, x1 - 3, x1 - 2] { for v in [2, 3] { put(.crateSteel, u, v) }; put(.crateSteel, u, y1 - 2) }
                sides([.displayCase, .crateSteel], from: 2, to: y1 - 1, gap: 1)
            case .engineering:
                if variant == 0 {
                    // power: the SMES bank, the engineering vendors, the tool bench
                    backRow([.smes, .smes, .smes, .consoleAmber, .engiVendor, .engiVendor])
                    sides([.lockerEng, .lockerEng, .smes], from: 1, to: y1 - 1)
                    if mid { aisle([.table, .table], cy + 1, inset: 3) }
                    front([.canisterO2, .canisterN2, .portaGen], inset: 2)
                    put(.portaGen, x0 + 1, y1); put(.portaGen, x1 - 1, y1)
                } else {
                    // the workshop: lathes and canisters
                    backRow([.fabricator, .techfab, .consoleAmber, .fabricator])
                    sides([.canisterO2, .canisterN2, .canisterPlasma], from: 2, to: y1 - 1)
                    if mid { aisle([.table, .table], cy, inset: 3) }
                    for u in (x0 + 1)...(x1 - 1) { deco(u, y1, .pipes) }
                }
                for u in x0...x1 { deco(u, 1, .hazard) }
            case .reactor:
                backRow([.smes, .consoleAmber, .consoleAmber, .smes])
                sides([.canisterPlasma], from: 2, to: y1 - 1, gap: 1)
                for u in (x0 + 1)...(x1 - 1) { deco(u, y1, .pipes) }
                corners(.portaGen, front: false, rear: true)
            case .atmos:
                backRow([.gasPump, .canisterPlasma, .consoleAmber, .consoleAmber, .canisterPlasma, .gasPump])
                runV([.canisterO2], x0, 1, y1); runV([.canisterN2], x1, 1, y1)
                for v in stride(from: 3, through: y1 - 1, by: 3) { for u in (x0 + 2)...(x1 - 2) { deco(u, v, .pipes) } }
                if mid { put(.gasPump, cx - 3, cy); put(.gasPump, cx + 2, cy) }
            case .cargo, .storage:
                if variant == 0 || kind == .storage {
                    // the warehouse: pallets on painted loading bays, aisles to every door
                    backRow([.consoleAmber, .deskComputer, .filing, .locker])
                    let bay: [Fixture] = kind == .storage ? [.crate, .cargoCrate, .crateSteel, .crate] : [.cargoCrate, .cargoCrate, .crate, .cargoCrate]
                    for v in stride(from: 2, through: y1 - 2, by: 3) {
                        for u in stride(from: x0 + 1, through: x1 - 2, by: 3) where !(u <= cx && u + 1 >= cx - 1) {
                            for (du, dv) in [(0, 0), (1, 0), (0, 1), (1, 1)] { deco(u + du, v + dv, .loadingZone) }
                            put(bay[(u + v) % bay.count], u, v); put(bay[(u + v + 1) % bay.count], u + 1, v + 1)
                        }
                    }
                } else {
                    // the front office: the request desk and the mail
                    backRow([.locker, .locker, .filing, .consoleAmber, .filing])
                    workstation(cx - 1, cy - 1); workstation(cx + 1, cy - 1)
                    run([.counter], y1 - 2, x0 + 1, x1 - 1)
                    for u in (x0 + 1)...(x1 - 1) { deco(u, y1 - 1, .arrowsH) }
                }
            case .mining:
                backRow([.locker, .locker, .consoleAmber, .locker, .locker])
                for v in stride(from: 2, through: y1 - 1, by: 3) { aisle([.oreBox, .crateSteel], v, inset: 2) }
                sides([.oreBox], from: 2, to: y1 - 1, gap: 1)
            case .hydroponics:
                // the farm: rows of trays with walkways between, the seed and nutrient vendors, sinks and water tanks
                backRow([.seedVendor, .nutriVendor, .sink, .compost, .sink, .nutriVendor, .seedVendor])
                for v in stride(from: 2, through: y1 - 2, by: 3) {
                    run([.hydroTray], v, x0 + 2, cx - 2); run([.hydroTray], v, cx + 1, x1 - 2)
                }
                sides([.hydroTray, .hydroTray, .waterTank], from: 1, to: y1 - 1)
                front([.compost, .sink, .seedVendor, .trashBin], inset: 1, gap: 1)
            case .kitchen:
                // the line: stoves and fryer on the back wall, a prep island, the fridges at the end, the pass at the front
                backRow([.counter, .stove, .stove, .counter, .oven, .deepFryer, .counter])
                sides([.smartFridge, .fridge, .counter, .sink, .counter], from: 1, to: y1 - 1)
                if mid { aisle([.counter, .counter], cy, inset: 3) }
                run([.counter], y1 - 1, x0 + 1, cx - 2); run([.counter], y1 - 1, cx + 1, x1 - 1)
            case .cafeteria:
                backRow([.vendingSoda, .counter, .counter, .counter, .counter, .smartFridge])
                tables(3, y1 - 1)
                sides([.vendingSoda, .plant, .trashBin], from: 2, to: y1 - 1, gap: 1)
                corners(.plant)
            case .bar:
                backRow([.keg, .bottleShelf, .bottleShelf, .bottleShelf, .bottleShelf, .keg])
                run([.counter], 2, cx - 3, cx + 2)
                for u in (cx - 3)...(cx + 2) { deco(u, 3, .stool) }
                put(.jukebox, x0, 0); put(.piano, x1, 0)
                tables(6, y1 - 1)
                sides([.pew, .pew, .plant], from: 4, to: y1 - 1)
                corners(.plant)
            case .dorms:
                // bunks along the walls with a dresser and locker each; a rug down the middle
                run([.bunkBed, .dresser, .bunkBed, .locker], 0, x0, x1)
                if H >= 8 { run([.bunkBed, .locker, .bunkBed, .dresser], y1, x0, x1) }
                sides([.bunkBed, .dresser, .locker], from: 1, to: y1 - 1)
                rug(cx - 2, 2, cx + 1, y1 - 2)
                table(cx - 1, cy, .tableWood)
            case .chapel:
                put(.tableWood, cx - 1, 1); put(.tableWood, cx, 1)
                put(.bookshelf, x0, 0); put(.bookshelf, x1, 0); put(.plant, cx - 3, 0); put(.plant, cx + 2, 0)
                for v in stride(from: 3, through: y1 - 1, by: 2) { aisle([.pew], v) }
                sides([.plant, .bookshelf], from: 2, to: y1 - 1, gap: 1)
                rug(cx - 1, 2, cx, y1)
            case .library:
                for v in stride(from: 0, through: y1 - 4, by: 3) { aisle([.bookshelf], v, inset: 0) }
                table(cx - 3, y1 - 1); table(cx + 1, y1 - 1)
                workstation(x0, y1 - 2, computer: true)
            case .arcade:
                back([.vendingSoda, .arcade, .arcade, .arcade, .arcade, .vending])
                sides([.arcade], from: 2, to: y1 - 1, gap: 1)
                if mid { table(cx - 1, cy, .tableWood) }
                corners(.trashBin)
            case .casino:
                backRow([.bottleShelf, .slots, .slots, .slots, .slots, .bottleShelf])
                sides([.slots], from: 2, to: y1 - 1, gap: 1)
                tables(cy - 1, y1 - 1)
                put(.jukebox, x0, 0); put(.plant, x1, 0)
                front([.slots, .plant], inset: 2, gap: 1)
            case .lounge:
                backRow([.vending, .vendingSoda, .jukebox, .bookshelf, .bookshelf])
                table(cx - 3, cy); table(cx + 1, cy)
                put(.pew, x0 + 1, y1); put(.pew, x0 + 2, y1); put(.pew, x1 - 2, y1); put(.pew, x1 - 1, y1)
                corners(.plant, front: false, rear: true)
                sides([.bookshelf, .plant, .vending], from: 2, to: y1 - 2, gap: 1)
                rug(cx - 3, cy - 1, cx + 2, cy + 1)
            case .gym:
                back([.weights], inset: 1, gap: 1)
                run([.treadmill], y1, x0 + 2, x1 - 2, gap: 1)
                sides([.locker, .locker, .weights], from: 2, to: y1 - 1)
                put(.sink, x1, y1 - 1); put(.waterTank, x0, y1 - 1)
                rug(cx - 2, cy - 1, cx + 1, cy + 1)
            }
        }
        // Where one area of a long room opens into the next: a pair of columns either side, like an archway
        if W >= 22 {
            for v in [0, H - 1] { for u in [W / 2 - 1, W / 2] {
                let (x, y) = map(u, v)
                if !blocked(x, y) { _ = tryPlace(.pylon, x, y, room: r) }
            } }
        }
        // Air: a vent and a scrubber at mirrored spots; hazard tape round the hot rooms.
        let (vx, vy) = map(2, H - 3), (sx, sy) = map(W - 3, H - 3)
        for (x, y, d) in [(vx, vy, Decor.vent), (sx, sy, Decor.scrubber)] where ok(x, y) && t(x, y) == .floor && decor[i(x, y)] == 0 {
            decor[i(x, y)] = UInt8(d.rawValue)
        }
        if kind == .reactor || kind == .vault {
            for x in p.x..<(p.x + p.w) {
                for y in [p.y, p.y + p.h - 1] where t(x, y) == .floor && decor[i(x, y)] == 0 { decor[i(x, y)] = UInt8(Decor.hazard.rawValue) }
            }
        }
    }

    /// Fire cabinets, APCs, air alarms, department signs and posters on the room's north walls.
    private func hangWallItems(_ r: Room) {
        let kind = r.kind
        let kit: [WallItem]
        switch kind {
        case .medbay: kit = [.signMed, .defib, .apc, .firstAid, .fireCab, .airAlarm, .posterB]
        case .chemistry: kit = [.signChem, .shelfJars, .apc, .fireCab, .airAlarm]
        case .research, .robotics, .pens: kit = [.signSci, .monitorWall, .apc, .fireCab, .airAlarm, .posterB]
        case .security: kit = [.signSec, .monitorWall, .noticeBoard, .apc, .fireCab, .posterC]
        case .bridge, .captain, .vault, .aiCore: kit = [.signCommand, .monitorWall, .clock, .apc, .fireCab]
        case .engineering, .reactor, .telecomms: kit = [.signEng, .apc, .posterA, .fireCab, .airAlarm]
        case .atmos: kit = [.signAtmos, .apc, .posterA, .fireCab, .airAlarm]
        case .cargo, .mining, .storage: kit = [.signCargo, .noticeBoard, .apc, .fireCab, .posterA]
        case .hydroponics: kit = [.signService, .shelfJars, .apc, .fireCab, .posterD]
        case .kitchen: kit = [.signService, .knifeRack, .shelfJars, .apc, .fireCab]
        case .cafeteria, .bar, .lounge: kit = [.newscaster, .posterB, .clock, .fireCab, .apc]
        case .library, .chapel: kit = [.clock, .posterD, .fireCab, .apc]
        case .dorms: kit = [.posterB, .clock, .posterD, .fireCab, .apc]
        case .arrivals, .atrium: kit = [.newscaster, .noticeBoard, .posterC, .fireCab, .apc, .intercom]
        case .gym, .arcade, .casino: kit = [.posterA, .clock, .posterC, .fireCab, .apc]
        }
        // wall tiles directly north of the room (map y - 1) with nothing tall standing in front
        var spots: [Int] = []
        for p in r.rects {
            for x in p.x..<(p.x + p.w) {
                let wy = p.y - 1
                guard ok(x, wy), tiles[i(x, wy)] == .wall, !r.contains(x, wy) else { continue }
                let below = i(x, p.y)
                if tiles[below] == .machine, let f = Fixture(rawValue: Int(fixture[below])), f.tall { continue }
                if t(x - 1, wy) == .door || t(x + 1, wy) == .door { continue }
                spots.append(i(x, wy))
            }
        }
        guard !spots.isEmpty else { return }
        let n = min(kit.count, max(1, spots.count / 3))
        for k in 0..<n {
            let s = spots[min(spots.count - 1, (k * spots.count) / n + spots.count / (2 * n))]
            wallItem[s] = UInt8(kit[k].rawValue)
        }
    }

    /// Places a blocking fixture only if the room stays fully walkable.
    private func tryPlace(_ f: Fixture, _ x: Int, _ y: Int, room r: Room) -> Bool {
        guard r.contains(x, y), ok(x, y) else { return false }
        let k = i(x, y)
        guard tiles[k] == .floor, !reserved.contains(k) else { return false }
        tiles[k] = .machine
        var seen = Set<Int>()
        var start = -1
        var total = 0
        for yy in r.y..<(r.y + r.h) {
            for xx in r.x..<(r.x + r.w) where tiles[i(xx, yy)] == .floor && r.contains(xx, yy) {
                total += 1
                if start < 0 { start = i(xx, yy) }
            }
        }
        if start >= 0 {
            var stack = [start]
            seen.insert(start)
            while let c = stack.popLast() {
                let cx = c % w, cy = c / w
                for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
                    let nx = cx + dx, ny = cy + dy
                    guard r.contains(nx, ny), ok(nx, ny) else { continue }
                    let ni = i(nx, ny)
                    if tiles[ni] == .floor && !seen.contains(ni) { seen.insert(ni); stack.append(ni) }
                }
            }
        }
        tiles[k] = .floor
        guard seen.count == total else { return false }
        setFixture(k, f)
        return true
    }

    // MARK: y-down map → y-up world

    private func flipToWorld() {
        func flip<T>(_ a: inout [T]) {
            for y in 0..<(h / 2) {
                for x in 0..<w { a.swapAt(y * w + x, (h - 1 - y) * w + x) }
            }
        }
        flip(&tiles); flip(&floorStyle); flip(&wallStyle); flip(&fixture); flip(&decor); flip(&wallItem)
        flip(&hp); flip(&maxHP); flip(&region)
        rooms = rooms.map { var r = $0; r.y = h - r.y - r.h; r.parts = r.parts.map { var p = $0; p.y = h - p.y - p.h; return p }; return r }
        lights = lights.map { var l = $0; l.y = h - 1 - l.y; return l }
        doorTiles = doorTiles.map { k in (h - 1 - k / w) * w + k % w }
        let ts = Station.tileSize
        placements = mapPlacements.map { Placement(what: $0.0, pos: V2($0.1, Float(h) - $0.2) * ts) }
    }
}
