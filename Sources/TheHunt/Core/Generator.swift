import Foundation

/// A deck's objective: a room at the end of a side branch, holding a structure to destroy.
struct Requirement {
    let room: String
    let kind: RoomKind
    let structure: EnemyKind
    let count: Int
}

/// Procedural deck layout: rooms sit in slots on a grid and form a maze.
///   - The main path runs from the lift lobby (west) to the head's arena (east).
///   - One side branch leads to the requirement room. The boss arena stays sealed until it's done.
///   - Dead ends hold lounges (safe, lively rooms with rewards) and a challenge or a hidden stash.
///   - The grid grows with the campaign: the first station is a small 5x3 maze, the last an 8x5 sprawl.
///   - Big rooms (two or three slots) get their doors on every slot they cover, and on bigger decks a few
///     extra halls close loops between neighbouring rooms.
/// Coordinates are map tiles (x right, y down).
enum Generator {
    static let slot = 20, margin = 2
    /// Snapshot testing: put this head in charge of every deck whose pool has them.
    nonisolated(unsafe) static var forcedBoss: Role? = nil
    /// The biggest grid any deck uses (station definitions are sized for it).
    static let maxCols = 8, maxRows = 5
    static var width: Int { maxCols * slot + margin * 2 }
    static var height: Int { maxRows * slot + margin * 2 }

    /// How big one deck is.
    struct Layout {
        var cols: Int, rows: Int
        var pathLen: Int
        var bigRooms: Int
        var loops: Int
        var w: Int { cols * Generator.slot + Generator.margin * 2 }
        var h: Int { rows * Generator.slot + Generator.margin * 2 }
    }

    /// Station 1 deck 1 is the smallest; every station (and each deck within it) is a little bigger.
    static func layout(_ def: StationDef, floor k: Int) -> Layout {
        let decks = max(1, def.floors.count - 1)
        let t = max(0, min(1, (Float(def.id) + 0.9 * Float(k) / Float(decks)) / 10))
        return Layout(cols: 5 + Int((t * 3).rounded()), rows: 3 + Int((t * 2).rounded()),
                      pathLen: 5 + Int((t * 5).rounded()), bigRooms: 1 + Int((t * 4).rounded()),
                      loops: t < 0.25 ? 0 : (t < 0.6 ? 1 : 2))
    }

    private struct Node {
        var gx: Int, gy: Int
        var parent: Int
        var event: RoomEvent
        var lounge: Lounge? = nil
        var miniboss: Role? = nil
        /// Extra slots the room spills into (a long hall: one; an L: two, the second turning off the first).
        var ext: [(Int, Int)] = []
        /// The slots of this room and its parent that the joining hall runs between.
        var link: ((Int, Int), (Int, Int))? = nil
        var cells: [(Int, Int)] { [(gx, gy)] + ext }
    }

    static func build(_ b: StationBuilder, station def: StationDef, floor k: Int) {
        let fl = def.floors[k]
        let theme = def.theme
        b.runnerStyle = theme.runner
        let L = layout(def, floor: k)
        let cols = L.cols, rows = L.rows
        b.gridCols = cols; b.gridRows = rows
        let tier = def.difficulty + k - (k == 0 && def.difficulty > 1 ? 1 : 0)   // deck 1 eases you in: you arrive at level 1
        var rng = b.rng
        // who's running this deck today
        let heads = Maps.bossPool(def, k)
        var head = heads[rng.int(heads.count)]
        if let f = forcedBoss, let h = heads.first(where: { $0.0 == f }) { head = h }
        b.boss = head.0
        var nodes: [Node] = []
        var cell = [[Int]](repeating: [Int](repeating: -1, count: rows), count: cols)
        func free(_ x: Int, _ y: Int) -> Bool { x >= 0 && y >= 0 && x < cols && y < rows && cell[x][y] < 0 }
        func around(_ c: (Int, Int)) -> [(Int, Int)] { [(c.0 + 1, c.1), (c.0, c.1 + 1), (c.0, c.1 - 1), (c.0 - 1, c.1)] }
        @discardableResult func add(_ n: Node) -> Int {
            nodes.append(n)
            for c in n.cells { cell[c.0][c.1] = nodes.count - 1 }
            return nodes.count - 1
        }
        /// Spill room n into a free neighbouring slot (and maybe round a corner into an L).
        func grow(_ n: Int, prefer: (Int, Int)? = nil, corner: Bool) -> Bool {
            let c0 = (nodes[n].gx, nodes[n].gy)
            var dirs = [(1, 0), (-1, 0), (0, 1), (0, -1)].filter { free(c0.0 + $0.0, c0.1 + $0.1) }
            if let p = prefer, dirs.contains(where: { $0 == p }) { dirs = [p] }
            guard !dirs.isEmpty else { return false }
            let d = dirs[rng.int(dirs.count)]
            let c1 = (c0.0 + d.0, c0.1 + d.1)
            cell[c1.0][c1.1] = n
            nodes[n].ext = [c1]
            if corner && rng.chance(0.5) {
                let side = [(d.1, d.0), (-d.1, -d.0)].filter { free(c1.0 + $0.0, c1.1 + $0.1) }
                if !side.isEmpty {
                    let s2 = side[rng.int(side.count)]
                    let c2 = (c1.0 + s2.0, c1.1 + s2.1)
                    cell[c2.0][c2.1] = n
                    nodes[n].ext.append(c2)
                }
            }
            return true
        }
        /// A free slot next to any slot of room `at`, and the slot it touches.
        func spot(beside at: Int) -> ((Int, Int), (Int, Int))? {
            var opts: [((Int, Int), (Int, Int))] = []
            for c in nodes[at].cells { for n in around(c) where free(n.0, n.1) { opts.append((n, c)) } }
            // big rooms hand out their extra slots first, so their doors spread over the whole room
            let onExt = opts.filter { o in nodes[at].ext.contains { $0 == o.1 } }
            if !onExt.isEmpty && rng.chance(0.7) { return onExt[rng.int(onExt.count)] }
            return opts.isEmpty ? nil : opts[rng.int(opts.count)]
        }

        // 1. Main path: a self-avoiding walk drifting east.
        let pathLen = L.pathLen
        var path: [(Int, Int)] = []
        let startY = rows > 2 ? 1 + rng.int(rows - 2) : 0
        for _ in 0..<600 {
            var p = [(0, startY)]
            var used: Set<Int> = [startY]
            while p.count < pathLen {
                let (x, y) = p.last!
                var opts: [((Int, Int), Float)] = []
                for (dx, dy, w) in [(1, 0, 3.0), (0, 1, 1.5), (0, -1, 1.5), (-1, 0, 0.2)] as [(Int, Int, Float)] {
                    let n = (x + dx, y + dy)
                    guard n.0 >= 0, n.1 >= 0, n.0 < cols, n.1 < rows, !used.contains(n.0 * 10 + n.1) else { continue }
                    opts.append((n, w))
                }
                if opts.isEmpty { break }
                let total = opts.reduce(0) { $0 + $1.1 }
                var r = rng.range(0, total)
                var pick = opts[0].0
                for (n, w) in opts { if r < w { pick = n; break }; r -= w }
                p.append(pick); used.insert(pick.0 * 10 + pick.1)
            }
            // the arena at the end wants room to spread: a free slot beside the last step
            guard p.count == pathLen && p.last!.0 >= cols - 2 else { continue }
            let end = p.last!
            let roomy = around(end).contains { n in n.0 >= 0 && n.1 >= 0 && n.0 < cols && n.1 < rows && !used.contains(n.0 * 10 + n.1) }
            if roomy || path.isEmpty { path = p }
            if roomy { break }
        }
        if path.isEmpty { path = (0..<min(pathLen, cols)).map { ($0, startY) } }
        for (i, (x, y)) in path.enumerated() {
            var n = Node(gx: x, gy: y, parent: i - 1, event: i == 0 ? .arrivals : (i == path.count - 1 ? .boss : .combat))
            if i > 0 { n.link = ((x, y), path[i - 1]) }
            add(n)
        }
        let bossNode = nodes.count - 1
        // The arena: always two slots wide when there's space, east-west if it can be.
        _ = grow(bossNode, prefer: free(path.last!.0 + 1, path.last!.1) ? (1, 0) : (free(path.last!.0 - 1, path.last!.1) ? (-1, 0) : nil), corner: false)

        // Some rooms on the main path are big from the start, so side rooms can hang off their far ends.
        var bigLeft = L.bigRooms
        var pathRooms = Array(1..<max(1, bossNode))
        rng.shuffle(&pathRooms)
        for n in pathRooms where bigLeft > 0 && nodes[n].ext.isEmpty && rng.chance(0.45) {
            if grow(n, corner: true) { bigLeft -= 1 }
        }

        // 2. The requirement branch, off the middle of the path.
        func branch(from root: Int, length: Int) -> Bool {
            guard let first = spot(beside: root) else { return false }
            var chain = [first.0]
            var taken: Set<Int> = [first.0.0 * 10 + first.0.1]
            var cur = first.0
            for _ in 1..<length {
                let opts = around(cur).filter { free($0.0, $0.1) && !taken.contains($0.0 * 10 + $0.1) }
                guard !opts.isEmpty else { return false }
                cur = opts[rng.int(opts.count)]
                chain.append(cur); taken.insert(cur.0 * 10 + cur.1)
            }
            var parent = root
            var touch = first.1
            for (i, c) in chain.enumerated() {
                var n = Node(gx: c.0, gy: c.1, parent: parent, event: i == chain.count - 1 ? .requirement : .combat)
                n.link = (c, touch)
                parent = add(n)
                touch = c
            }
            return true
        }
        var grown = false
        let mid = max(1, (bossNode - 1) / 2)
        for attempt in 0..<160 where !grown {
            let root = max(1, min(bossNode - 1, mid - 1 + rng.int(3)))
            let len = attempt < 80 ? (rng.chance(cols >= 7 ? 0.7 : 0.4) ? 2 : 1) : 1
            grown = branch(from: root, length: len)
        }

        // 3. Dead ends: two lounges and a challenge (or a hidden stash).
        var lounges = fl.lounges
        rng.shuffle(&lounges)
        var extras: [Node] = [Node(gx: 0, gy: 0, parent: 0, event: .lounge, lounge: lounges[0]),
                              Node(gx: 0, gy: 0, parent: 0, event: .lounge, lounge: lounges[1 % lounges.count]),
                              Node(gx: 0, gy: 0, parent: 0, event: rng.chance(0.6) ? .challenge : .stash)]
        let legends = Maps.minibossPool(def, k)
        if !legends.isEmpty {
            extras.insert(Node(gx: 0, gy: 0, parent: 0, event: .miniboss, miniboss: legends[rng.int(legends.count)]), at: 0)
        }
        // the Lucky Seven: a special room that pays out rerolls, on about half the decks
        // (placed right after the two lounges, so it doesn't lose out when space runs short)
        if rng.chance(0.55) { extras.insert(Node(gx: 0, gy: 0, parent: 0, event: .lounge, lounge: .lucky), at: extras.count - 1) }
        if rng.chance(0.4) && lounges.count > 2 { extras.append(Node(gx: 0, gy: 0, parent: 0, event: .lounge, lounge: lounges[2])) }
        // the biggest decks have room for a supply closet too
        if cols >= 7 && rng.chance(0.6) { extras.append(Node(gx: 0, gy: 0, parent: 0, event: .supply)) }
        var placed = 0
        for _ in 0..<300 where placed < extras.count {
            let at = 1 + rng.int(nodes.count - 1)
            guard nodes[at].event == .combat, let (n, touch) = spot(beside: at) else { continue }
            var e = extras[placed]
            e.gx = n.0; e.gy = n.1; e.parent = at
            e.link = (n, touch)
            add(e)
            placed += 1
        }

        // Timed hold-outs: one main-path room per deck (two on the last deck) becomes a survival room.
        let holdouts = k == def.floors.count - 1 ? [2, min(4, bossNode - 1)] : [2 + rng.int(max(1, min(3, bossNode - 2)))]
        for h in holdouts where h < nodes.count && nodes[h].event == .combat { nodes[h].event = .survival }

        // More big rooms in whatever space is left.
        var order = Array(nodes.indices)
        rng.shuffle(&order)
        for n in order where bigLeft > 0 {
            guard [.combat, .survival, .requirement, .miniboss].contains(nodes[n].event), nodes[n].ext.isEmpty, rng.chance(0.5) else { continue }
            if grow(n, corner: true) { bigLeft -= 1 }
        }

        // Loops: an extra hall between two neighbouring fighting rooms, through a big room's far slot if there is one.
        var loops: [(Int, (Int, Int), Int, (Int, Int))] = []
        if L.loops > 0 {
            func linked(_ a: Int, _ c: Int) -> Bool {
                nodes[a].parent == c || nodes[c].parent == a || loops.contains { ($0.0 == a && $0.2 == c) || ($0.0 == c && $0.2 == a) }
            }
            var cands: [(Int, (Int, Int), Int, (Int, Int), Bool)] = []
            for a in nodes.indices where [.combat, .survival].contains(nodes[a].event) {
                for ca in nodes[a].cells { for cb in around(ca) where cb.0 >= 0 && cb.1 >= 0 && cb.0 < cols && cb.1 < rows {
                    let c = cell[cb.0][cb.1]
                    guard c > a, [.combat, .survival].contains(nodes[c].event) else { continue }
                    let viaExt = nodes[a].ext.contains { $0 == ca } || nodes[c].ext.contains { $0 == cb }
                    cands.append((a, ca, c, cb, viaExt))
                } }
            }
            rng.shuffle(&cands)
            cands.sort { $0.4 && !$1.4 }
            for c in cands where loops.count < L.loops && !linked(c.0, c.2) { loops.append((c.0, c.1, c.2, c.3)) }
        }
        let ext = nodes.map(\.ext)

        // 4. Rooms.
        var rest = Array(fl.rooms.dropFirst(fl.staples))
        rng.shuffle(&rest)
        var pool = Array(fl.rooms.prefix(fl.staples)) + rest
        var ids: [Int] = []
        var anchors: [[Int: (Int, Int)]] = []
        for (ni, n) in nodes.enumerated() {
            var name: String, kind: RoomKind
            var w = 10 + rng.int(5), h = 9 + rng.int(4)
            var windows = rng.chance(0.3)
            switch n.event {
            case .arrivals:
                name = k == 0 ? "Arrivals Dock" : "Lift Lobby"; kind = .arrivals; w = 11; h = 10; windows = true
            case .boss: (name, kind) = head.1; w = 16; h = 16
            case .requirement: name = fl.req.room; kind = fl.req.kind; w = 14; h = 12
            case .stash: name = "Hidden Stash"; kind = .storage; w = 8; h = 7
            case .supply: name = "Supply Closet"; kind = .storage; w = 9; h = 7
            case .challenge: name = "Training Simulator"; kind = .robotics; w = 13; h = 11
            case .lounge:
                let l = n.lounge ?? .bar
                name = l.name; kind = l.kind; w = 12 + rng.int(2); h = 10 + rng.int(2); windows = l == .chapel || rng.chance(0.5)
            case .miniboss:
                (name, kind) = (n.miniboss ?? .clown).lair; w = 14; h = 12
            case .combat, .survival:
                if pool.isEmpty { pool = fl.rooms; rng.shuffle(&pool) }
                (name, kind) = pool.removeFirst()
                if n.event == .survival { w = max(w, 13); h = max(h, 11) }
            }
            let sx = margin + n.gx * slot, sy = margin + n.gy * slot
            let jx = max(0, slot - 4 - w), jy = max(0, slot - 4 - h)
            var x = sx + 2 + (jx > 0 ? rng.int(jx + 1) : 0)
            var y = sy + 2 + (jy > 0 ? rng.int(jy + 1) : 0)
            var parts: [RoomRect] = []
            if !ext[ni].isEmpty {
                // A band across two slots; for an L a second band turns the corner at the middle slot,
                // flush with the outside of the first so the two make a clean L.
                func slotX(_ g: Int) -> Int { margin + g * slot }
                func slotY(_ g: Int) -> Int { margin + g * slot }
                let thick = n.event == .boss ? 16 : 13 + rng.int(4)
                func band(_ a: (Int, Int), _ c: (Int, Int), flushHigh: Bool?, thickness t: Int) -> RoomRect {
                    if a.1 == c.1 {   // horizontal
                        let gx0 = min(a.0, c.0)
                        let yy = flushHigh == nil ? slotY(a.1) + 2 + rng.int(slot - 4 - t + 1) : (flushHigh! ? slotY(a.1) + slot - 2 - t : slotY(a.1) + 2)
                        return RoomRect(x: slotX(gx0) + 2, y: yy, w: 2 * slot - 4, h: t)
                    } else {
                        let gy0 = min(a.1, c.1)
                        let xx = flushHigh == nil ? slotX(a.0) + 2 + rng.int(slot - 4 - t + 1) : (flushHigh! ? slotX(a.0) + slot - 2 - t : slotX(a.0) + 2)
                        return RoomRect(x: xx, y: slotY(gy0) + 2, w: t, h: 2 * slot - 4)
                    }
                }
                let c0 = (n.gx, n.gy), c1 = ext[ni][0]
                if ext[ni].count == 1 {
                    parts = [band(c0, c1, flushHigh: nil, thickness: thick)]
                } else {
                    let c2 = ext[ni][1]
                    // first band flush with the side the L turns away from; second flush with the far end of the first
                    let turnsHigh = c2.0 > c1.0 || c2.1 > c1.1
                    let farHigh = c1.0 > c0.0 || c1.1 > c0.1
                    let a = band(c0, c1, flushHigh: !turnsHigh, thickness: thick)
                    var bnd = band(c1, c2, flushHigh: farHigh, thickness: 12 + rng.int(4))
                    // trim the overlap off the second band so the parts don't overlap
                    if a.h < a.w {   // first band horizontal, second vertical
                        if turnsHigh { let top = a.y + a.h; bnd.h -= top - bnd.y; bnd.y = top } else { bnd.h = a.y - bnd.y }
                    } else {
                        if turnsHigh { let left = a.x + a.w; bnd.w -= left - bnd.x; bnd.x = left } else { bnd.w = a.x - bnd.x }
                    }
                    parts = [a, bnd]
                }
                x = parts[0].x; y = parts[0].y; w = parts[0].w; h = parts[0].h
            }
            let id = b.room(name, kind, x, y, w, h, windows: windows, furnish: n.event != .stash, parts: parts)
            // halls meet the room inside the slot they come from (a long room's centre sits on the slot boundary)
            let rects = parts.isEmpty ? [RoomRect(x: x, y: y, w: w, h: h)] : parts
            var here: [Int: (Int, Int)] = [:]
            for c in n.cells {
                let cx0 = margin + c.0 * slot, cy0 = margin + c.1 * slot
                for p in rects {
                    let ix0 = max(p.x, cx0 + 2), ix1 = min(p.x + p.w, cx0 + slot - 2), iy0 = max(p.y, cy0 + 2), iy1 = min(p.y + p.h, cy0 + slot - 2)
                    if ix1 > ix0 && iy1 > iy0 { here[c.0 * 10 + c.1] = ((ix0 + ix1) / 2, (iy0 + iy1) / 2); break }
                }
            }
            anchors.append(here)
            if n.event == .boss {
                // cover: squat pillars in the arena, off the lines the halls come in on
                for p in rects {
                    let across = p.w >= p.h
                    let long = across ? p.w : p.h, short = across ? p.h : p.w
                    let along: [Float] = long >= 28 ? [0.3, 0.7] : [0.5]
                    let side: [Float] = short >= 12 ? [0.25, 0.72] : [0.5]
                    for u in along { for v in side {
                        let a = Int(Float(long) * u) - 1, c = Int(Float(short) * v) - 1
                        let (px, py) = across ? (p.x + a, p.y + c) : (p.x + c, p.y + a)
                        b.pillar(px, py)
                    } }
                }
            }
            b.rooms[id].event = n.event
            b.rooms[id].dept = fl.dept.rawValue
            b.rooms[id].tier = tier
            b.rooms[id].gx = n.gx
            b.rooms[id].gy = n.gy
            b.rooms[id].lounge = n.lounge
            b.rooms[id].miniboss = n.miniboss
            ids.append(id)

            let cx = Float(x) + Float(w) / 2, cy = Float(y) + Float(h) / 2
            switch n.event {
            case .arrivals: b.teleporter(x + w / 2, y + h / 2)
            case .requirement:
                let r = fl.req
                if r.count == 1 { b.structure(r.structure, cx, cy - 1.5) }
                else {
                    for j in 0..<r.count {
                        let a = Float(j) / Float(r.count) * 2 * .pi + 0.6
                        b.structure(r.structure, cx + cos(a) * 3.6, cy + sin(a) * 2.8)
                    }
                }
            case .combat:
                if (fl.dept == .security || fl.dept == .command) && w >= 12 {
                    b.turret(x + 1, y + 1)
                    b.turret(x + w - 2, y + h - 2)
                }
            default: break
            }
        }

        // 5. Halls along the tree edges (and the loops), each between the two slots that touch.
        func anchor(_ n: Int, _ c: (Int, Int)) -> (Int, Int) {
            anchors[n][c.0 * 10 + c.1] ?? anchors[n][nodes[n].gx * 10 + nodes[n].gy] ?? anchors[n].values.first!
        }
        var joins: [(Int, (Int, Int), Int, (Int, Int))] = []
        for (i, n) in nodes.enumerated() where n.parent >= 0 {
            let (mine, theirs) = n.link ?? ((n.gx, n.gy), (nodes[n.parent].gx, nodes[n.parent].gy))
            joins.append((n.parent, theirs, i, mine))
        }
        joins += loops
        for (pa, ca, ch, cb) in joins {
            let (acx, acy) = anchor(pa, ca), (bcx, bcy) = anchor(ch, cb)
            var pts: [(Int, Int)]
            if ca.1 == cb.1 {
                let mx = margin + max(ca.0, cb.0) * slot
                pts = [(acx, acy), (mx, acy), (mx, bcy), (bcx, bcy)]
            } else {
                let my = margin + max(ca.1, cb.1) * slot
                pts = [(acx, acy), (acx, my), (bcx, my), (bcx, bcy)]
            }
            b.hall(pts, width: theme.hallWidth, style: theme.hall)
            // a theme decoration at the bend
            if !theme.hallDecor.isEmpty && rng.chance(0.7) {
                b.decorAt(pts[1].0, pts[1].1, theme.hallDecor[rng.int(theme.hallDecor.count)])
            }
            b.links.append((ids[pa], ids[ch]))
        }
        b.rng = rng
    }
}
