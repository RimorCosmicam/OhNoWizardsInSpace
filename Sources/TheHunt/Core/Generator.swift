import Foundation

/// A deck's objective: a room at the end of a side branch, holding a structure to destroy.
struct Requirement {
    let room: String
    let kind: RoomKind
    let structure: EnemyKind
    let count: Int
}

/// Procedural deck layout: rooms sit in slots on a grid and form a maze.
///   - The main path runs from the lift lobby (west) to the head's office (east).
///   - One side branch leads to the requirement room. The boss room stays sealed until it's done.
///   - Dead ends hold lounges (safe, lively rooms with rewards) and a challenge or a hidden stash.
/// Coordinates are map tiles (x right, y down).
enum Generator {
    static let cols = 6, rows = 4, slot = 20, margin = 2
    static var width: Int { cols * slot + margin * 2 }
    static var height: Int { rows * slot + margin * 2 }

    private struct Node {
        var gx: Int, gy: Int
        var parent: Int
        var event: RoomEvent
        var lounge: Lounge? = nil
        var miniboss: Role? = nil
    }

    static func build(_ b: StationBuilder, station def: StationDef, floor k: Int) {
        let fl = def.floors[k]
        let theme = def.theme
        b.runnerStyle = theme.runner
        let tier = def.difficulty + k - (k == 0 && def.difficulty > 1 ? 1 : 0)   // deck 1 eases you in: you arrive at level 1
        var rng = b.rng
        var nodes: [Node] = []
        var cell = [[Int]](repeating: [Int](repeating: -1, count: rows), count: cols)
        func free(_ x: Int, _ y: Int) -> Bool { x >= 0 && y >= 0 && x < cols && y < rows && cell[x][y] < 0 }
        @discardableResult func add(_ n: Node) -> Int { nodes.append(n); cell[n.gx][n.gy] = nodes.count - 1; return nodes.count - 1 }

        // 1. Main path: a self-avoiding walk drifting east.
        let pathLen = 7
        var path: [(Int, Int)] = []
        let startY = 1 + rng.int(rows - 2)
        for _ in 0..<400 {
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
            if p.count == pathLen && p.last!.0 >= cols - 2 { path = p; break }
        }
        if path.isEmpty { path = (0..<pathLen).map { (min(cols - 1, $0), startY) } }
        for (i, (x, y)) in path.enumerated() {
            add(Node(gx: x, gy: y, parent: i - 1, event: i == 0 ? .arrivals : (i == pathLen - 1 ? .boss : .combat)))
        }

        // 2. The requirement branch, off the middle of the path.
        func grow(from root: Int, length: Int) -> Bool {
            var chain: [(Int, Int)] = []
            var (x, y) = (nodes[root].gx, nodes[root].gy)
            var taken = Set<Int>()
            for _ in 0..<length {
                let opts = [(x + 1, y), (x, y + 1), (x, y - 1), (x - 1, y)].filter { free($0.0, $0.1) && !taken.contains($0.0 * 10 + $0.1) }
                guard !opts.isEmpty else { return false }
                let n = opts[rng.int(opts.count)]
                chain.append(n); taken.insert(n.0 * 10 + n.1)
                (x, y) = n
            }
            var parent = root
            for (i, (cx, cy)) in chain.enumerated() {
                parent = add(Node(gx: cx, gy: cy, parent: parent, event: i == chain.count - 1 ? .requirement : .combat))
            }
            return true
        }
        var grown = false
        for attempt in 0..<120 where !grown {
            grown = grow(from: 2 + rng.int(3), length: attempt < 60 ? (rng.chance(0.5) ? 1 : 2) : 1)
        }

        // 3. Dead ends: two lounges and a challenge (or a hidden stash).
        var lounges = fl.lounges
        rng.shuffle(&lounges)
        var extras: [Node] = [Node(gx: 0, gy: 0, parent: 0, event: .lounge, lounge: lounges[0]),
                              Node(gx: 0, gy: 0, parent: 0, event: .lounge, lounge: lounges[1 % lounges.count]),
                              Node(gx: 0, gy: 0, parent: 0, event: rng.chance(0.6) ? .challenge : .stash)]
        if !fl.minibosses.isEmpty {
            extras.insert(Node(gx: 0, gy: 0, parent: 0, event: .miniboss, miniboss: fl.minibosses[rng.int(fl.minibosses.count)]), at: 0)
        }
        // the Lucky Seven: a special room that pays out rerolls, on about half the decks
        // (placed right after the two lounges, so it doesn't lose out when space runs short)
        if rng.chance(0.55) { extras.insert(Node(gx: 0, gy: 0, parent: 0, event: .lounge, lounge: .lucky), at: extras.count - 1) }
        if rng.chance(0.4) && lounges.count > 2 { extras.append(Node(gx: 0, gy: 0, parent: 0, event: .lounge, lounge: lounges[2])) }
        var placed = 0
        for _ in 0..<200 where placed < extras.count {
            let at = 1 + rng.int(nodes.count - 1)
            guard nodes[at].event == .combat else { continue }
            let (x, y) = (nodes[at].gx, nodes[at].gy)
            let opts = [(x + 1, y), (x, y + 1), (x, y - 1), (x - 1, y)].filter { free($0.0, $0.1) }
            guard !opts.isEmpty else { continue }
            let n = opts[rng.int(opts.count)]
            var e = extras[placed]
            e.gx = n.0; e.gy = n.1; e.parent = at
            add(e)
            placed += 1
        }

        // Timed hold-outs: one main-path room per deck (two on the last deck) becomes a survival room.
        let holdouts = k == def.floors.count - 1 ? [2, 4] : [2 + rng.int(3)]
        for h in holdouts where h < nodes.count && nodes[h].event == .combat { nodes[h].event = .survival }

        // Big rooms: some rooms spill into free neighbouring slots, making long halls (2 slots) and Ls (3 slots).
        var ext = [[(Int, Int)]](repeating: [], count: nodes.count)
        var grownRooms = 0
        var order = Array(nodes.indices)
        rng.shuffle(&order)
        for n in order where grownRooms < 4 {
            guard [.combat, .survival, .requirement, .boss, .miniboss].contains(nodes[n].event), rng.chance(0.5) else { continue }
            let (x, y) = (nodes[n].gx, nodes[n].gy)
            let dirs = [(1, 0), (-1, 0), (0, 1), (0, -1)].filter { free(x + $0.0, y + $0.1) }
            guard !dirs.isEmpty else { continue }
            let d = dirs[rng.int(dirs.count)]
            let c1 = (x + d.0, y + d.1)
            cell[c1.0][c1.1] = n
            ext[n] = [c1]
            grownRooms += 1
            // and maybe turn the corner into an L
            if rng.chance(0.5) {
                let side = [(d.1, d.0), (-d.1, -d.0)].filter { free(c1.0 + $0.0, c1.1 + $0.1) }
                if !side.isEmpty {
                    let s2 = side[rng.int(side.count)]
                    let c2 = (c1.0 + s2.0, c1.1 + s2.1)
                    cell[c2.0][c2.1] = n
                    ext[n].append(c2)
                }
            }
        }

        // 4. Rooms.
        var rest = Array(fl.rooms.dropFirst(fl.staples))
        rng.shuffle(&rest)
        var pool = Array(fl.rooms.prefix(fl.staples)) + rest
        var ids: [Int] = []
        var anchors: [(Int, Int)] = []
        for (ni, n) in nodes.enumerated() {
            var name: String, kind: RoomKind
            var w = 10 + rng.int(5), h = 9 + rng.int(4)
            var windows = rng.chance(0.3)
            switch n.event {
            case .arrivals:
                name = k == 0 ? "Arrivals Dock" : "Lift Lobby"; kind = .arrivals; w = 11; h = 10; windows = true
            case .boss: (name, kind) = fl.bossRoom; w = 16; h = 15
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
                let thick = 13 + rng.int(4)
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
            // halls meet the room inside its own slot (a long room's centre sits on the slot boundary)
            let ix0 = max(x, sx + 2), ix1 = min(x + w, sx + slot - 2), iy0 = max(y, sy + 2), iy1 = min(y + h, sy + slot - 2)
            anchors.append(ix1 > ix0 && iy1 > iy0 ? ((ix0 + ix1) / 2, (iy0 + iy1) / 2) : (x + w / 2, y + h / 2))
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

        // 5. Halls along the tree edges, dressed for the station's theme.
        for (i, n) in nodes.enumerated() where n.parent >= 0 {
            let a = nodes[n.parent], A = b.rooms[ids[n.parent]], B = b.rooms[ids[i]]
            _ = (A, B)
            let (acx, acy) = anchors[n.parent], (bcx, bcy) = anchors[i]
            var pts: [(Int, Int)]
            if a.gy == n.gy {
                let mx = margin + max(a.gx, n.gx) * slot
                pts = [(acx, acy), (mx, acy), (mx, bcy), (bcx, bcy)]
            } else {
                let my = margin + max(a.gy, n.gy) * slot
                pts = [(acx, acy), (acx, my), (bcx, my), (bcx, bcy)]
            }
            b.hall(pts, width: theme.hallWidth, style: theme.hall)
            // a theme decoration at the bend
            if !theme.hallDecor.isEmpty && rng.chance(0.7) {
                b.decorAt(pts[1].0, pts[1].1, theme.hallDecor[rng.int(theme.hallDecor.count)])
            }
            b.links.append((ids[n.parent], ids[i]))
        }
        b.rng = rng
    }
}
