import Foundation

/// What the band is playing: crazy space jazz, generated live by the synth (Platform/Audio.swift).
/// Every station has its own tune (key, groove, theme), and every deck turns the craziness up:
/// tasteful swing on the first deck of the first station, a progressive fusion meltdown on the last deck of the last.
struct MusicSpec: Equatable {
    enum Kind: Int { case title, station, lounge, chapel }
    var id: Int                 // a change restarts the band on beat one
    var kind: Kind
    var seed: UInt32            // the song: chords, tunes, solos
    var bpm: Double
    var key: Int                // MIDI tonic (60...67)
    var craze: Double           // 0 laid-back city pop ... 1 full fusion meltdown
    var flavor: Int = 0         // stations: which station's theme
    var deck = 0
    var intensity: Double = 0.6 // fights bring in the brass, the guitar and the ghost notes
    var speedup: Double = 1     // Hyper mode: the whole band plays faster

    var beat: Double { 60 / bpm }

    /// The title theme: a written tune over a breakbeat, sax and piano on top.
    static let title = MusicSpec(id: 1, kind: .title, seed: 77, bpm: 152, key: 65, craze: 0.35, intensity: 1)

    /// A station deck: its own song, crazier on every deck and every station after.
    static func floor(station s: Int, floor f: Int, floors: Int) -> MusicSpec {
        let along = floors > 1 ? Double(f) / Double(floors - 1) : 0
        let craze = min(1, (Double(s) + along * 0.95) / 4.4)
        let keys = [65, 62, 67, 64, 60, 63]          // F, D, G, E, C, Eb
        return MusicSpec(id: 100 + s * 10 + f, kind: .station, seed: UInt32(9_173 &* (s + 1) &+ 131 &* f),
                         bpm: Chart.themes[s % Chart.themes.count].bpm + [0, 6, 14][min(2, f)], key: keys[(s + f) % keys.count], craze: craze, flavor: s, deck: f)
    }

    /// Chill fusion at the start, funk in the middle, jungle tempo at the end.
    static func tempo(_ c: Double) -> Double { 156 + c * 22 }      // 156 bpm on the first deck, 178 at the end

    /// The lounge band while a microgame is on.
    static func lounge(_ l: Lounge, game: Micro) -> MusicSpec {
        let bpm: Double
        switch game {
        case .rhythm: bpm = 150
        case .choir: bpm = 100
        default: bpm = [128, 120, 136, 100, 116, 132, 124][l.rawValue]
        }
        return MusicSpec(id: 1000 + game.rawValue, kind: l == .chapel ? .chapel : .lounge, seed: UInt32(4_111 + l.rawValue * 97 + game.rawValue * 13),
                         bpm: bpm, key: [67, 65, 62, 63, 65, 64, 60][l.rawValue], craze: 0.4, intensity: 0.9)
    }
}

extension Game {
    /// The band follows the game: lounge jazz on the title, the deck's tune in play (hotter in a fight), the lounge combo in microgames.
    var music: MusicSpec? {
        switch phase {
        case .menu:
            // the music room's record player
            if screen == .journal, let j = jukebox {
                if j.track == 0 { return .title }
                var m = MusicSpec.floor(station: j.track - 1, floor: j.deck, floors: 3)
                m.intensity = 0.6
                return m
            }
            return .title
        case .playing, .levelUp, .paused:
            var m = MusicSpec.floor(station: def.id, floor: floor, floors: def.floors.count)
            m.intensity = activeRoom >= 0 || escapeActive ? 1 : 0.5
            if hyper { m.speedup = 1.25; m.id += 50_000 }       // a different id: the band restarts at the new tempo
            return m
        case .minigame:
            guard let mg = minigame else { return nil }
            return .lounge(mg.lounge, game: mg.game)
        default: return nil
        }
    }
}
