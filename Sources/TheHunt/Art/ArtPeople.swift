import Foundation

/// Clothing / body description for the procedural humanoid painter.
struct Look {
    enum Hat { case none, hardhat, helmet, cap, wizard, chef, beret, hood, fedora, dome, surgical, crown }
    enum Held { case none, toolbox, mop, cleaver, shotgun, hatchet, crowbar, pickaxe, pka, medkit, flaskGreen, flaskPurple,
                wrench, canister, clipboard, pistol, revolver, syringeGun, rifle, sabre, defib, tablet, remote, briefcase, baton, book, horn }

    var skin = C8(0xE8C2A0)
    var hair = C8(0x4A3020)
    var hairStyle = 0            // 0 short, 1 long, 2 bald, 3 bun
    var top = C8(0x8A8D93)
    var pants = C8(0x55585E)
    var shoes = C8(0x2A2A2E)
    var belt: C8? = C8(0x3A3A3E)
    var coat: C8? = nil
    var armor: C8? = nil
    var hat: Hat = .none
    var hatColor = C8(0x888888)
    var robe: C8? = nil
    var trim: C8? = nil
    var beard: C8? = nil
    var staffGem: C8? = nil
    var gloves: C8? = nil
    var badge: C8? = nil
    var held: Held = .none
    var glasses: C8? = nil
    var mask: C8? = nil
    var slim = false
    var hugeHat: C8? = nil
    var tie: C8? = nil
    var smirk = false
    var crt: C8? = nil           // CRT television for a head; colour of the face on the screen
    var mushroomCap: C8? = nil
    var noRobeHat = false
    var special = 0              // 1 sun head, 2 cat in a fishbowl, 3 three-eyed goo, 4 DJ headphones
    var starry: C8? = nil        // speckled galaxy robe
    var visor: C8? = nil         // helmet visor colour (default: glassy blue)
}

enum PeopleArt {
    static let skins = [C8(0xF0CDB0), C8(0xD9A57E), C8(0xA8714A), C8(0x6E4A33)]
    static let hairs = [C8(0x3B2A1E), C8(0x1F1C1E), C8(0xD8B46A), C8(0xA8542A), C8(0x8E8E92), C8(0x5A3A26)]

    /// Crew looks in a fixed order (index = Enemy.look for crew).
    static func crewLooks() -> [Look] {
        var out: [Look] = []
        var rng = RNG(seed: 77)
        func vary(_ l: Look) -> Look {
            var v = l
            v.skin = skins[rng.int(skins.count)]
            v.hair = hairs[rng.int(hairs.count)]
            v.hairStyle = [0, 0, 1, 2, 3][rng.int(5)]
            return v
        }
        let assistant = Look(top: C8(0x8C8F96), pants: C8(0x6A6D73))
        let engineer = Look(top: C8(0xD9822B), pants: C8(0xB86A1E), belt: C8(0xC9A13A), hat: .hardhat, hatColor: C8(0xF2C230))
        let medic = Look(top: C8(0xE6EEF4), pants: C8(0xC5D2DC), shoes: C8(0xE0E0E0), belt: nil, trim: C8(0x3C8BD9))
        let scientist = Look(top: C8(0xEDEDED), pants: C8(0x4A4E57), coat: C8(0xF2F2F2), trim: C8(0x8A4FD0))
        let cargo = Look(top: C8(0x9C7A4A), pants: C8(0x4D4A44), belt: C8(0x2E2A24), hat: .cap, hatColor: C8(0x7B5E35))
        let chef = Look(top: C8(0xF4F4F4), pants: C8(0x3A3A40), belt: nil, hat: .chef, hatColor: C8(0xFAFAFA))
        let janitor = Look(top: C8(0x6E4A9A), pants: C8(0x553A78), gloves: C8(0xE8C53A))
        let botanist = Look(top: C8(0x4F8A3E), pants: C8(0x3E5E8A), belt: C8(0x7A5A2E), hat: .beret, hatColor: C8(0x3E6E2E))
        for base in [assistant, engineer, medic, scientist, cargo, chef, janitor, botanist] {
            out.append(vary(base))
            out.append(vary(base))
        }
        // Assistants are the most common sight on any station.
        out.append(vary(assistant)); out.append(vary(assistant))
        return out
    }

    /// Two looks per role (index = Enemy.look % 2).
    static func roleLooks(_ r: Role) -> [Look] {
        var rng = RNG(seed: UInt64(500 + r.rawValue * 13))
        func vary(_ l: Look) -> Look {
            var v = l
            v.skin = skins[rng.int(skins.count)]
            v.hair = hairs[rng.int(hairs.count)]
            v.hairStyle = [0, 0, 1, 2, 3][rng.int(5)]
            return v
        }
        let L: Look
        switch r {
        case .assistant: L = Look().with { $0.top = C8(0x8C8F96); $0.pants = C8(0x6A6D73); $0.held = .toolbox }
        case .janitor: L = Look().with { $0.top = C8(0x6E4A9A); $0.pants = C8(0x553A78); $0.gloves = C8(0xE8C53A); $0.held = .mop }
        case .chef: L = Look().with { $0.top = C8(0xF4F4F4); $0.pants = C8(0x3A3A40); $0.belt = nil; $0.hat = .chef; $0.hatColor = C8(0xFAFAFA); $0.held = .cleaver }
        case .bartender: L = Look().with { $0.top = C8(0xF0F0F0); $0.pants = C8(0x26262C); $0.belt = nil; $0.coat = C8(0x2A2A30); $0.tie = C8(0xB02424) }
                            .with { $0.held = .shotgun }
        case .botanist: L = Look().with { $0.top = C8(0x4F8A3E); $0.pants = C8(0x3E5E8A); $0.belt = C8(0x7A5A2E); $0.hat = .beret; $0.hatColor = C8(0x3E6E2E); $0.held = .hatchet }
        case .cargoTech: L = Look().with { $0.top = C8(0x9C7A4A); $0.pants = C8(0x4D4A44); $0.belt = C8(0x2E2A24); $0.hat = .cap; $0.hatColor = C8(0x7B5E35); $0.gloves = C8(0x5A4A3A); $0.held = .crowbar }
        case .miner: L = Look().with { $0.top = C8(0x6A5A44); $0.pants = C8(0x4A3E30); $0.belt = C8(0x2E2A24); $0.hat = .hardhat; $0.hatColor = C8(0x8A8A8A); $0.gloves = C8(0x3A3A3A); $0.held = .pickaxe }
        case .salvager: L = Look().with { $0.top = C8(0x8A5A2E); $0.pants = C8(0x5A3E24); $0.armor = C8(0xA06A34); $0.hat = .dome; $0.hatColor = C8(0xB07A3A); $0.gloves = C8(0x3A3A3A); $0.held = .pka }
        case .doctor: L = Look().with { $0.top = C8(0xE6EEF4); $0.pants = C8(0xC5D2DC); $0.shoes = C8(0xE0E0E0); $0.belt = nil; $0.coat = C8(0xF4F6F8); $0.trim = C8(0x3C8BD9); $0.held = .medkit; $0.mask = C8(0x8FD0E8) }
        case .chemist: L = Look().with { $0.top = C8(0xEDEDED); $0.pants = C8(0x4A4E57); $0.coat = C8(0xF2F2F2); $0.trim = C8(0xE08A2A); $0.held = .flaskGreen; $0.glasses = C8(0x3A3A40) }
        case .paramedic: L = Look().with { $0.top = C8(0x3C6EC8); $0.pants = C8(0x2A3E6A); $0.belt = C8(0xE8C040); $0.hat = .cap; $0.hatColor = C8(0x2A4E98); $0.held = .defib }
        case .engineer: L = Look().with { $0.top = C8(0xD9822B); $0.pants = C8(0xB86A1E); $0.belt = C8(0xC9A13A); $0.hat = .hardhat; $0.hatColor = C8(0xF2C230); $0.gloves = C8(0xE8C53A); $0.held = .wrench }
        case .atmosTech: L = Look().with { $0.top = C8(0x3E7ABE); $0.pants = C8(0xD9A22B); $0.belt = C8(0xC9A13A); $0.hat = .hardhat; $0.hatColor = C8(0x5A9AE0); $0.held = .canister }
        case .scientist: L = Look().with { $0.top = C8(0xEDEDED); $0.pants = C8(0x4A4E57); $0.coat = C8(0xF2F2F2); $0.trim = C8(0x8A4FD0); $0.held = .flaskPurple; $0.glasses = C8(0xE08AF0) }
        case .roboticist: L = Look().with { $0.top = C8(0x2A2A30); $0.pants = C8(0x1E1E24); $0.coat = C8(0x2E2E36); $0.trim = C8(0xB43030); $0.gloves = C8(0x26262A); $0.held = .tablet; $0.glasses = C8(0x3AD0F0) }
        case .officer: L = Look().with { $0.hair = C8(0x2A2020); $0.top = C8(0xA82424); $0.pants = C8(0x3A2A2C); $0.shoes = C8(0x1E1E22); $0.belt = C8(0x2A2A2A); $0.armor = C8(0x4A4E58); $0.hat = .helmet; $0.hatColor = C8(0x40444E); $0.gloves = C8(0x26262A); $0.held = .pistol }
        case .warden: L = Look().with { $0.top = C8(0x8A1E1E); $0.pants = C8(0x2A2A30); $0.shoes = C8(0x1E1E22); $0.belt = C8(0xE8C040); $0.coat = C8(0x2A2A32); $0.trim = C8(0xC83030); $0.hat = .cap; $0.hatColor = C8(0x2A2A32); $0.badge = C8(0xE8C040); $0.held = .shotgun }
        case .detective: L = Look().with { $0.top = C8(0xE8E2D0); $0.pants = C8(0x4A3E30); $0.shoes = C8(0x3A2A1E); $0.coat = C8(0x9A7A50); $0.trim = C8(0x7A5A38); $0.hat = .fedora; $0.hatColor = C8(0x6A5236); $0.held = .revolver }
        case .hop: L = Look().with { $0.top = C8(0x2A4E98); $0.pants = C8(0x1E2A52); $0.belt = nil; $0.coat = C8(0x2F5AB0); $0.trim = C8(0xE3BC4A); $0.hat = .cap; $0.hatColor = C8(0x2A4E98); $0.badge = C8(0xF2CF55); $0.held = .clipboard }
        case .quartermaster: L = Look().with { $0.top = C8(0x9C7A4A); $0.pants = C8(0x4D4A44); $0.belt = C8(0xE8C040); $0.coat = C8(0x7B5E35); $0.trim = C8(0xE8C040); $0.hat = .cap; $0.hatColor = C8(0x5A4426); $0.gloves = C8(0x3A3A3A); $0.badge = C8(0xF2CF55); $0.held = .crowbar; $0.glasses = C8(0x121216) }
        case .cmo: L = Look().with { $0.top = C8(0x8FC8F0); $0.pants = C8(0x5A8AB8); $0.shoes = C8(0xE0E0E0); $0.coat = C8(0xF4F6F8); $0.trim = C8(0x3C8BD9); $0.hat = .surgical; $0.hatColor = C8(0x5AA8E0); $0.badge = C8(0xF2CF55); $0.held = .syringeGun; $0.mask = C8(0x8FD0E8) }
        case .chiefEngineer: L = Look().with { $0.top = C8(0x3E8A4E); $0.pants = C8(0x2E5E3A); $0.belt = C8(0xE8C040); $0.coat = nil; $0.hat = .hardhat; $0.hatColor = C8(0xF4F4F4); $0.gloves = C8(0xE8C53A); $0.badge = C8(0xF2CF55); $0.held = .wrench; $0.glasses = C8(0x3A3A40) }
        case .researchDirector: L = Look().with { $0.top = C8(0x6A3A9A); $0.pants = C8(0x3A2A5A); $0.coat = C8(0x7E4AB8); $0.trim = C8(0xE3BC4A); $0.badge = C8(0xF2CF55); $0.held = .tablet; $0.glasses = C8(0xE08AF0) }
        case .hos: L = Look().with { $0.top = C8(0x8A1E1E); $0.pants = C8(0x2A2A30); $0.shoes = C8(0x1E1E22); $0.belt = C8(0xE8C040); $0.coat = C8(0x6A1616); $0.trim = C8(0xE3BC4A); $0.armor = C8(0x3A3E48); $0.hat = .beret; $0.hatColor = C8(0xB02020); $0.gloves = C8(0x26262A); $0.badge = C8(0xF2CF55); $0.held = .rifle; $0.glasses = C8(0x121216) }
        case .captain: L = captainLook().with { $0.held = .sabre }
        case .chaplain: L = Look().with { $0.top = C8(0x1E1E24); $0.pants = C8(0x1E1E24); $0.belt = nil; $0.robe = C8(0x22222A); $0.trim = C8(0xF4F4F4); $0.held = .book; $0.noRobeHat = true }
        case .lawyer: L = Look().with { $0.top = C8(0xEDEFF2); $0.pants = C8(0x3E424C); $0.belt = nil; $0.coat = C8(0x4A4E5A); $0.tie = C8(0x5A2A7A); $0.held = .briefcase; $0.slim = true }
        case .blueshield: L = Look().with { $0.top = C8(0x2A3A6A); $0.pants = C8(0x1E2A4A); $0.shoes = C8(0x18181C); $0.armor = C8(0x3A4E86); $0.hat = .beret; $0.hatColor = C8(0x3060C0); $0.gloves = C8(0x26262A); $0.badge = C8(0x8AB8F0); $0.held = .baton }
        case .xenobiologist: L = Look().with { $0.top = C8(0xEDEDED); $0.pants = C8(0x4A4E57); $0.coat = C8(0xF2F2F2); $0.trim = C8(0x4CC060); $0.held = .flaskGreen; $0.glasses = C8(0x60E080); $0.gloves = C8(0x6AD07A) }
        case .ntRep: L = Look().with { $0.top = C8(0xEDEFF2); $0.pants = C8(0x1A2C24); $0.belt = nil; $0.coat = C8(0x1E3A2E); $0.tie = C8(0xE3BC4A); $0.badge = C8(0xF2CF55); $0.held = .briefcase; $0.glasses = C8(0x121216); $0.hairStyle = 0 }
        case .clown: L = Look().with { $0.skin = C8(0xF6F4F0); $0.hair = C8(0xF04080); $0.hairStyle = 1; $0.top = C8(0xF0D840); $0.pants = C8(0xE04040)
            $0.shoes = C8(0xE04040); $0.belt = nil; $0.trim = C8(0x40A0F0); $0.glasses = C8(0xE02020); $0.held = .horn; $0.gloves = C8(0xF4F4F4) }
        case .mime: L = Look().with { $0.skin = C8(0xF6F4F0); $0.hair = C8(0x1E1C1E); $0.top = C8(0xF4F4F4); $0.pants = C8(0x1E1E22); $0.belt = C8(0xD02A2A)
            $0.hat = .beret; $0.hatColor = C8(0x1E1E22); $0.gloves = C8(0xF8F8F8); $0.trim = C8(0x1E1E22) }
        case .cargoKing: L = Look().with { $0.top = C8(0x9C7A4A); $0.pants = C8(0x4D4A44); $0.belt = C8(0xE8C040); $0.coat = C8(0xA02424); $0.trim = C8(0xF2CF55)
            $0.hat = .crown; $0.hatColor = C8(0xF2CF55); $0.badge = C8(0xF2CF55); $0.held = .crowbar; $0.beard = C8(0x6A4426); $0.gloves = C8(0x5A4A3A) }
        case .atmosPriest: L = Look().with { $0.top = C8(0x3E7ABE); $0.pants = C8(0xD9A22B); $0.robe = C8(0x2E5E9E); $0.trim = C8(0xF2CF55)
            $0.hat = .hood; $0.hatColor = C8(0x2E5E9E); $0.held = .canister; $0.mask = C8(0x3A3E44); $0.noRobeHat = true }
        case .rogueChemist: L = Look().with { $0.top = C8(0x4A4E57); $0.pants = C8(0x2A2C30); $0.coat = C8(0xD8E0C0); $0.trim = C8(0x9AD040)
            $0.held = .flaskPurple; $0.mask = C8(0x2A2E26); $0.glasses = C8(0x9AF040); $0.gloves = C8(0xE0A030) }
        case .madRoboticist: L = Look().with { $0.top = C8(0x2A2A30); $0.pants = C8(0x1E1E24); $0.coat = C8(0x1A1A1E); $0.trim = C8(0xE02A2A)
            $0.hairStyle = 1; $0.hair = C8(0xE8E8EC); $0.held = .tablet; $0.glasses = C8(0xF04040); $0.gloves = C8(0x8A9098) }
        case .slimeRancher: L = Look().with { $0.top = C8(0x4CC060); $0.pants = C8(0x3E5E8A); $0.belt = C8(0x6A4426); $0.coat = C8(0x8A5A2E)
            $0.hat = .fedora; $0.hatColor = C8(0x7A4E2A); $0.held = .flaskGreen; $0.gloves = C8(0x6AD07A) }
        case .validHunter: L = Look().with { $0.hair = C8(0x2A2020); $0.top = C8(0xA82424); $0.pants = C8(0x2A2A30); $0.shoes = C8(0x1E1E22); $0.armor = C8(0x2A2C32)
            $0.hat = .beret; $0.hatColor = C8(0xB02020); $0.glasses = C8(0x121216); $0.held = .rifle; $0.badge = C8(0xF2CF55); $0.gloves = C8(0x1A1A1E) }
        case .tourist: L = Look().with { $0.top = C8(0xE85A8A); $0.pants = C8(0xC8B080); $0.belt = nil; $0.hat = .cap; $0.hatColor = C8(0xF0E0A0); $0.glasses = C8(0x2A2A30); $0.held = .tablet; $0.trim = C8(0xF8E060) }
        case .bellhop: L = Look().with { $0.top = C8(0xB02030); $0.pants = C8(0x2A1A20); $0.trim = C8(0xE3BC4A); $0.hat = .cap; $0.hatColor = C8(0xB02030); $0.held = .briefcase; $0.badge = C8(0xE3BC4A) }
        case .croupier: L = Look().with { $0.top = C8(0xF4F4F4); $0.pants = C8(0x1A1A1E); $0.coat = C8(0x1A4A32); $0.tie = C8(0x101010); $0.gloves = C8(0xF4F4F4); $0.belt = nil }
        case .bouncer: L = Look().with { $0.top = C8(0x16161A); $0.pants = C8(0x101014); $0.glasses = C8(0x101012); $0.hairStyle = 2; $0.held = .baton; $0.badge = C8(0xE3BC4A) }
        case .butler: L = Look().with { $0.top = C8(0xF4F4F4); $0.pants = C8(0x16161A); $0.coat = C8(0x16161A); $0.tie = C8(0x101010); $0.gloves = C8(0xF8F8F8); $0.held = .tablet; $0.belt = nil }
        case .testSubject: L = Look().with { $0.skin = C8(0xB8C0A8); $0.top = C8(0xE0DCC8); $0.pants = C8(0xD8D2BC); $0.shoes = C8(0xB8C0A8); $0.belt = nil; $0.hairStyle = 2; $0.badge = C8(0xE04040) }
        case .operative: L = Look().with { $0.top = C8(0xA02020); $0.pants = C8(0x2A1A1A); $0.armor = C8(0x2A2A30); $0.hat = .helmet; $0.hatColor = C8(0x8A1A1A); $0.held = .rifle; $0.gloves = C8(0x1A1A1E) }
        case .concierge: L = Look().with { $0.top = C8(0x2A2A5A); $0.pants = C8(0x1A1A3A); $0.coat = C8(0x2A2A5A); $0.trim = C8(0xE3BC4A); $0.tie = C8(0xE3BC4A); $0.badge = C8(0xF2CF55); $0.hat = .cap; $0.hatColor = C8(0x2A2A5A); $0.held = .clipboard }
        case .pitBoss: L = Look().with { $0.top = C8(0x5A1A1A); $0.pants = C8(0x1A1010); $0.coat = C8(0x2A0A0A); $0.trim = C8(0xE3BC4A); $0.hat = .fedora; $0.hatColor = C8(0x1A1A1A); $0.glasses = C8(0x121216); $0.held = .revolver; $0.tie = C8(0xE3BC4A) }
        case .tycoon: L = Look().with { $0.top = C8(0xF4F4F4); $0.pants = C8(0xB8902A); $0.coat = C8(0xE3BC4A); $0.trim = C8(0xFFF0A0); $0.hat = .fedora; $0.hatColor = C8(0x101010); $0.held = .briefcase; $0.glasses = C8(0xE3BC4A); $0.beard = C8(0xE8E8EC); $0.hair = C8(0xE8E8EC); $0.badge = C8(0x60E0FF) }
        case .headVirologist: L = Look().with { $0.top = C8(0x6ABA6A); $0.pants = C8(0x4A8A4A); $0.hat = .hood; $0.hatColor = C8(0x6ABA6A); $0.mask = C8(0x2A3A2A); $0.held = .syringeGun; $0.gloves = C8(0xE0E040); $0.badge = C8(0xF2CF55) }
        case .opCommander: L = Look().with { $0.top = C8(0x2A2A30); $0.pants = C8(0x1A1A1E); $0.armor = C8(0x8A1A1A); $0.hat = .helmet; $0.hatColor = C8(0x1A1A1E); $0.mask = C8(0x101010); $0.held = .rifle; $0.badge = C8(0xE04040); $0.gloves = C8(0x1A1A1E) }
        case .overseer: L = Look().with { $0.top = C8(0x1A1A22); $0.pants = C8(0x101016); $0.coat = C8(0x3A0A4A); $0.trim = C8(0x9A40E0); $0.hat = .hood; $0.hatColor = C8(0x2A0A3A); $0.mask = C8(0x9A40E0); $0.held = .tablet }
        case .iceCutter: L = Look().with { $0.top = C8(0x5A8AB0); $0.pants = C8(0x3A4A5A); $0.armor = C8(0xC8D8E8); $0.hat = .hood; $0.hatColor = C8(0xD8E4EE); $0.held = .pickaxe; $0.gloves = C8(0x2A3A4A); $0.mask = C8(0x3A4A5A) }
        case .cryoTech: L = Look().with { $0.top = C8(0xDCEAF4); $0.pants = C8(0x5A7A9A); $0.coat = C8(0xEAF2F8); $0.trim = C8(0x5AC8E8); $0.hat = .surgical; $0.hatColor = C8(0x8AD8F0); $0.held = .canister; $0.mask = C8(0x8AD8F0) }
        case .carny: L = Look().with { $0.top = C8(0xC83A3A); $0.pants = C8(0x2A2A4A); $0.coat = C8(0xE8D8B0); $0.trim = C8(0xC83A3A); $0.hat = .fedora; $0.hatColor = C8(0xE0C878); $0.held = .baton; $0.tie = C8(0x2A2A4A) }
        case .clownCadet: L = Look().with { $0.skin = C8(0xF6F4F0); $0.hair = C8(0x40A0F0); $0.hairStyle = 1; $0.top = C8(0x8AD0F0); $0.pants = C8(0xF0D840)
            $0.shoes = C8(0xE04040); $0.belt = nil; $0.trim = C8(0xF04080); $0.glasses = C8(0xE02020); $0.held = .horn; $0.gloves = C8(0xF4F4F4) }
        case .strongman: L = Look().with { $0.top = C8(0xC83A3A); $0.pants = C8(0x2A2A30); $0.belt = C8(0xE3BC4A); $0.hairStyle = 2; $0.beard = C8(0x2A1A10); $0.gloves = C8(0x2A2A30); $0.trim = C8(0xF4F4F4) }
        case .syndieAgent: L = Look().with { $0.top = C8(0x1A1A1E); $0.pants = C8(0x101012); $0.coat = C8(0x1A1A1E); $0.tie = C8(0xC02020); $0.glasses = C8(0x101012); $0.held = .revolver; $0.badge = C8(0xC02020); $0.belt = nil }
        case .syndieMedic: L = Look().with { $0.top = C8(0x8A1A1A); $0.pants = C8(0x2A1A1A); $0.coat = C8(0x2A2A30); $0.trim = C8(0xE04040); $0.hat = .surgical; $0.hatColor = C8(0x2A2A30); $0.mask = C8(0x1A1A1E); $0.held = .syringeGun; $0.gloves = C8(0x1A1A1E) }
        case .smelter: L = Look().with { $0.top = C8(0x6A4A3A); $0.pants = C8(0x3A2A22); $0.armor = C8(0xB86A2A); $0.hat = .dome; $0.hatColor = C8(0xC8783A); $0.held = .hatchet; $0.gloves = C8(0x3A2A22); $0.mask = C8(0x2A2A2A) }
        case .gladiator: L = Look().with { $0.top = C8(0xB89A6A); $0.pants = C8(0x6A3A2A); $0.armor = C8(0xB8902A); $0.hat = .helmet; $0.hatColor = C8(0xC8A040); $0.held = .sabre; $0.belt = C8(0x6A4426) }
        case .ertAgent: L = Look().with { $0.top = C8(0x2A4E98); $0.pants = C8(0x1A2A4A); $0.armor = C8(0xD8DCE4); $0.hat = .helmet; $0.hatColor = C8(0x2A4E98); $0.held = .rifle; $0.badge = C8(0xF2CF55); $0.gloves = C8(0x1A1A1E) }
        case .centcomOfficer: L = Look().with { $0.top = C8(0x2E5E3A); $0.pants = C8(0x1A2A1E); $0.coat = C8(0x2E5E3A); $0.trim = C8(0xE3BC4A); $0.hat = .beret; $0.hatColor = C8(0x2E6E3A); $0.held = .pistol; $0.badge = C8(0xF2CF55) }
        case .harbormaster: L = Look().with { $0.top = C8(0x2A3A5A); $0.pants = C8(0x1A2238); $0.coat = C8(0x1E2A44); $0.trim = C8(0xE3BC4A); $0.hat = .cap; $0.hatColor = C8(0xF4F4F4); $0.beard = C8(0xD8D8D8); $0.hair = C8(0xD8D8D8); $0.held = .pka; $0.badge = C8(0xF2CF55) }
        case .cryoMatron: L = Look().with { $0.top = C8(0xDCEAF4); $0.pants = C8(0x5A7A9A); $0.coat = C8(0xF4F8FC); $0.trim = C8(0x3AA8D8); $0.hat = .surgical; $0.hatColor = C8(0x3AA8D8); $0.held = .syringeGun; $0.mask = C8(0xBEE6F4); $0.hairStyle = 3; $0.hair = C8(0xE8E8EC); $0.badge = C8(0xF2CF55) }
        case .listener: L = Look().with { $0.top = C8(0x1A2A3A); $0.pants = C8(0x101820); $0.robe = C8(0x2A3E5A); $0.trim = C8(0x8ACAE8); $0.held = .tablet; $0.noRobeHat = true; $0.special = 4; $0.glasses = C8(0x8ACAE8) }
        case .ringmaster: L = Look().with { $0.top = C8(0xF4F4F4); $0.pants = C8(0x1A1A1E); $0.coat = C8(0xB02020); $0.trim = C8(0xE3BC4A); $0.hat = .fedora; $0.hatColor = C8(0x1A1A1E); $0.held = .baton; $0.beard = C8(0x3A2A1E); $0.tie = C8(0x1A1A1E); $0.badge = C8(0xF2CF55) }
        case .deanOfHonk: L = Look().with { $0.skin = C8(0xF6F4F0); $0.hair = C8(0xF0D840); $0.hairStyle = 1; $0.robe = C8(0x2A2A6A); $0.trim = C8(0xF04080); $0.glasses = C8(0xE02020); $0.held = .book; $0.noRobeHat = true; $0.gloves = C8(0xF4F4F4) }
        case .honkmother: L = Look().with { $0.skin = C8(0xF6F4F0); $0.hair = C8(0xF04080); $0.hairStyle = 1; $0.robe = C8(0xF0D840); $0.trim = C8(0x40A0F0); $0.hat = .crown; $0.hatColor = C8(0xF2CF55)
            $0.glasses = C8(0xE02020); $0.held = .horn; $0.noRobeHat = true; $0.gloves = C8(0xF4F4F4) }
        case .drillSergeant: L = Look().with { $0.top = C8(0x8A1A1A); $0.pants = C8(0x1A1A1E); $0.hat = .beret; $0.hatColor = C8(0x1A1A1E); $0.armor = C8(0x2A2A30); $0.held = .shotgun; $0.glasses = C8(0x101012); $0.hairStyle = 2; $0.badge = C8(0xE04040) }
        case .uplinkBroker: L = Look().with { $0.top = C8(0x2A0A0A); $0.pants = C8(0x101012); $0.coat = C8(0x1A1A1E); $0.trim = C8(0xC02020); $0.tie = C8(0xC02020); $0.glasses = C8(0xC02020); $0.held = .briefcase; $0.hat = .fedora; $0.hatColor = C8(0x1A0A0A); $0.smirk = true; $0.badge = C8(0xE04040) }
        case .warlord: L = Look().with { $0.top = C8(0x2A1A1A); $0.pants = C8(0x101012); $0.armor = C8(0x6A1010); $0.hat = .helmet; $0.hatColor = C8(0x2A0A0A); $0.mask = C8(0xC02020); $0.held = .rifle; $0.gloves = C8(0x101012); $0.badge = C8(0xE04040) }
        case .foreman: L = Look().with { $0.top = C8(0x6A4A3A); $0.pants = C8(0x3A2A22); $0.armor = C8(0xE07A20); $0.hat = .hardhat; $0.hatColor = C8(0xE8E8E8); $0.held = .wrench; $0.glasses = C8(0x3A3A40); $0.beard = C8(0x5A3A26); $0.gloves = C8(0x3A2A22); $0.badge = C8(0xF2CF55) }
        case .crystalWarden: L = Look().with { $0.top = C8(0x2A2A30); $0.pants = C8(0x1A1A20); $0.robe = C8(0x3A3A20); $0.trim = C8(0xF2D040); $0.hat = .hood; $0.hatColor = C8(0x3A3A20); $0.mask = C8(0xF2D040); $0.held = .tablet; $0.noRobeHat = true }
        case .magistrate: L = Look().with { $0.top = C8(0xF4F4F4); $0.pants = C8(0x101014); $0.robe = C8(0x101014); $0.trim = C8(0xE3BC4A); $0.held = .book; $0.hair = C8(0xE8E8EC); $0.hairStyle = 1; $0.noRobeHat = true; $0.glasses = C8(0xE3BC4A); $0.badge = C8(0xF2CF55) }
        case .champion: L = Look().with { $0.top = C8(0xB02020); $0.pants = C8(0x2A1A10); $0.armor = C8(0xE3BC4A); $0.hat = .helmet; $0.hatColor = C8(0xE3BC4A); $0.held = .sabre; $0.badge = C8(0xF2CF55); $0.gloves = C8(0x6A4426); $0.hairStyle = 2 }
        case .fleetAdmiral: L = Look().with { $0.top = C8(0x1E3A28); $0.pants = C8(0x10201A); $0.coat = C8(0x163020); $0.trim = C8(0xF2CF55); $0.hat = .cap; $0.hatColor = C8(0x163020); $0.badge = C8(0xF2CF55); $0.held = .sabre; $0.beard = C8(0xE8E8EC); $0.hair = C8(0xE8E8EC); $0.gloves = C8(0xF4F4F4) }
        // Stand-in heads
        case .shiftBoss: L = Look().with { $0.top = C8(0x5A4A3A); $0.pants = C8(0x2E2A26); $0.armor = C8(0xD8A030); $0.hat = .hardhat; $0.hatColor = C8(0xE8C040)
            $0.held = .pickaxe; $0.beard = C8(0x3A2A1E); $0.gloves = C8(0x2A2420); $0.glasses = C8(0x6AC8F0); $0.badge = C8(0xF2CF55) }
        case .chiefSurgeon: L = Look().with { $0.top = C8(0x3A8A8A); $0.pants = C8(0x2A6A6A); $0.coat = C8(0x4AA0A0); $0.trim = C8(0xE8F4F4); $0.hat = .surgical; $0.hatColor = C8(0x3A8A8A)
            $0.mask = C8(0x9ADADA); $0.gloves = C8(0x8AD0F0); $0.held = .cleaver; $0.badge = C8(0xF2CF55) }
        case .blueshieldCommander: L = Look().with { $0.top = C8(0x1A3A7A); $0.pants = C8(0x10204A); $0.armor = C8(0x2A5AB0); $0.hat = .beret; $0.hatColor = C8(0x2A5AB0)
            $0.held = .baton; $0.glasses = C8(0x101012); $0.badge = C8(0xF2CF55); $0.gloves = C8(0x1A1A1E); $0.hairStyle = 2 }
        case .headChef: L = Look().with { $0.top = C8(0xF4F4F4); $0.pants = C8(0x2A2A30); $0.coat = C8(0xF8F8F8); $0.trim = C8(0xC83A3A); $0.hat = .chef; $0.hatColor = C8(0xFAFAFA)
            $0.held = .cleaver; $0.beard = C8(0x2A1A10); $0.tie = C8(0xC83A3A); $0.belt = nil }
        case .chiefGeneticist: L = Look().with { $0.top = C8(0x2A6A5A); $0.pants = C8(0x1A3A34); $0.coat = C8(0xE8F0EC); $0.trim = C8(0x6AF0C0); $0.glasses = C8(0x6AF0C0)
            $0.held = .syringeGun; $0.hairStyle = 1; $0.hair = C8(0x8AE0C0); $0.gloves = C8(0x3A8A6A); $0.badge = C8(0xF2CF55) }
        case .relayChief: L = Look().with { $0.top = C8(0x3A5A7A); $0.pants = C8(0x22344A); $0.coat = C8(0xC8DCEC); $0.trim = C8(0x4AB0E8); $0.hat = .hood; $0.hatColor = C8(0xE4EEF6)
            $0.held = .remote; $0.mask = C8(0x4AB0E8); $0.gloves = C8(0x22344A); $0.badge = C8(0xF2CF55) }
        case .lionTamer: L = Look().with { $0.top = C8(0xF4F4F4); $0.pants = C8(0xE8D8A8); $0.coat = C8(0x2A6A3A); $0.trim = C8(0xE3BC4A); $0.hat = .cap; $0.hatColor = C8(0x2A6A3A)
            $0.held = .baton; $0.beard = C8(0x6A3A1E); $0.hair = C8(0x6A3A1E); $0.badge = C8(0xF2CF55); $0.shoes = C8(0x3A2014) }
        case .armsDealer: L = Look().with { $0.top = C8(0x3A3A2A); $0.pants = C8(0x22221A); $0.coat = C8(0x5A4A2A); $0.trim = C8(0xC02020); $0.hat = .fedora; $0.hatColor = C8(0x2A2418)
            $0.held = .shotgun; $0.glasses = C8(0x101012); $0.smirk = true; $0.beard = C8(0x1A1A1A); $0.badge = C8(0xE04040) }
        case .furnaceMaster: L = Look().with { $0.top = C8(0x4A2A1A); $0.pants = C8(0x2A1A12); $0.armor = C8(0x8A3A1A); $0.hat = .dome; $0.hatColor = C8(0xE06A20)
            $0.held = .wrench; $0.mask = C8(0xF0A030); $0.gloves = C8(0x1A1210); $0.badge = C8(0xF2CF55) }
        case .auditorGeneral: L = Look().with { $0.top = C8(0xF4F4F4); $0.pants = C8(0x1A1A22); $0.coat = C8(0x22222E); $0.trim = C8(0x2E6E3A); $0.tie = C8(0x2E6E3A)
            $0.held = .clipboard; $0.glasses = C8(0xE3BC4A); $0.hair = C8(0x8E8E92); $0.badge = C8(0xF2CF55); $0.belt = nil }
        // More legends
        case .bartenderLegend: L = Look().with { $0.top = C8(0xF4F4F4); $0.pants = C8(0x1A1A1E); $0.coat = C8(0x5A1A2A); $0.trim = C8(0xE3BC4A); $0.tie = C8(0x101010)
            $0.held = .flaskPurple; $0.beard = C8(0x8E8E92); $0.hair = C8(0x8E8E92); $0.glasses = C8(0x2A2A30); $0.belt = nil }
        case .carpWrangler: L = Look().with { $0.top = C8(0x3A6A9A); $0.pants = C8(0x2A3A4A); $0.coat = C8(0xE0A030); $0.hat = .fedora; $0.hatColor = C8(0x6A4A2A)
            $0.held = .pka; $0.gloves = C8(0xE0A030); $0.beard = C8(0x6A4A2A) }
        case .tiderLord: L = Look().with { $0.top = C8(0x6A6A6E); $0.pants = C8(0x4A4A4E); $0.shoes = C8(0x2A2A2E); $0.hat = .crown; $0.hatColor = C8(0xE8C040)
            $0.held = .toolbox; $0.gloves = C8(0xE8C040); $0.mask = C8(0x3A3A40); $0.badge = C8(0xE8C040) }
        case .hydroDruid: L = Look().with { $0.top = C8(0x3A6A2A); $0.pants = C8(0x2A4A1E); $0.robe = C8(0x4A7A2E); $0.trim = C8(0xA8E060); $0.noRobeHat = true
            $0.hairStyle = 1; $0.hair = C8(0x6AA040); $0.beard = C8(0x6AA040); $0.held = .book; $0.mushroomCap = C8(0xC83A3A) }
        case .quack: L = Look().with { $0.top = C8(0xC8D8C8); $0.pants = C8(0x6A7A6A); $0.coat = C8(0xE8E4D0); $0.trim = C8(0x9AE060); $0.glasses = C8(0x2A2A30)
            $0.held = .medkit; $0.mask = C8(0xE8C040); $0.hat = .surgical; $0.hatColor = C8(0x9AE060) }
        case .stageMagician: L = Look().with { $0.top = C8(0xF4F4F4); $0.pants = C8(0x101014); $0.coat = C8(0x1A1A22); $0.trim = C8(0xC02060); $0.hat = .fedora; $0.hatColor = C8(0x101014)
            $0.held = .book; $0.gloves = C8(0xF8F8F8); $0.tie = C8(0xC02060); $0.smirk = true; $0.beard = C8(0x1A1A1A) }
        // João Silva: a regular guy with a beard, in his gardening t-shirt and jeans, hatchet for the vines
        case .joaoSilva: L = Look().with { $0.skin = C8(0xF0CDB0); $0.hair = C8(0x5A3A26); $0.hairStyle = 0; $0.beard = C8(0x5A3A26)
            $0.top = C8(0x4F8A3E); $0.pants = C8(0x3E5E8A); $0.shoes = C8(0x5A4230); $0.belt = C8(0x7A5A2E); $0.held = .hatchet }
        // Death Squad: a black hardsuit, a red visor across the helmet, a rifle and a red flash on the chest
        case .deathSquad: L = Look().with { $0.top = C8(0x1C1C22); $0.pants = C8(0x141418); $0.shoes = C8(0x0E0E10); $0.armor = C8(0x2E3038); $0.belt = C8(0x5A1A1A)
            $0.hat = .helmet; $0.hatColor = C8(0x24262C); $0.visor = C8(0xA81E1E); $0.mask = C8(0x18181C); $0.gloves = C8(0x101014); $0.held = .rifle; $0.badge = C8(0xD02020) }
        case .xenoChief: L = Look().with { $0.top = C8(0x3A6A44); $0.pants = C8(0x2A4A30); $0.coat = C8(0xF4F6F8); $0.trim = C8(0x4CC060); $0.hat = .surgical; $0.hatColor = C8(0x4CC060); $0.badge = C8(0xF2CF55); $0.held = .syringeGun; $0.mask = C8(0x9AE0A8) }
        }
        // João is João: always himself, never re-rolled
        let a = r == .joaoSilva ? L : vary(L), b = r == .joaoSilva ? L : vary(L)
        // [plain, plain, veteran, veteran, elite, elite]: same people, better kit
        return [a, b, ranked(a, r, 1), ranked(b, r, 1), ranked(a, r, 2), ranked(b, r, 2)]
    }

    /// Visible promotions. Rank 1 = veteran (proper kit), rank 2 = elite (armour, helmets, masks).
    static func ranked(_ base: Look, _ r: Role, _ rank: Int) -> Look {
        guard rank > 0, !r.isHead, r != .captain else { return base }
        var L = base
        let gold = C8(0xF2CF55), silver = C8(0xB8BEC8)
        switch (r, rank) {
        // Service: the greytide's kit, then improvised armour
        case (.assistant, 1): L.gloves = C8(0xE8C53A); L.mask = C8(0x3A3E44); L.belt = C8(0xC9A13A)
        case (.assistant, _): L.gloves = C8(0xE8C53A); L.mask = C8(0x3A3E44); L.belt = C8(0xC9A13A)
            L.armor = C8(0x7A6A50); L.hat = .helmet; L.hatColor = C8(0x6E7278); L.held = .crowbar
        case (.janitor, 1): L.hat = .cap; L.hatColor = C8(0x553A78); L.shoes = C8(0xE8C53A); L.trim = C8(0xE8C53A)
        case (.janitor, _): L.armor = C8(0xD8B030); L.hat = .hood; L.hatColor = C8(0xD8B030); L.mask = C8(0x3A3E44); L.shoes = C8(0xE8C53A)
        case (.botanist, 1): L.armor = C8(0x7A5A2E); L.gloves = C8(0x5A4A2E)
        case (.botanist, _): L.armor = C8(0x3E6E2E); L.hat = .hood; L.hatColor = C8(0x4F8A3E); L.mask = C8(0x6A8A5A); L.gloves = C8(0x5A4A2E)
        case (.chef, 1): L.trim = C8(0xC02A2A); L.gloves = C8(0xF4F4F4)
        case (.chef, _): L.armor = C8(0xD0D4DA); L.trim = C8(0xC02A2A); L.glasses = C8(0x121216); L.held = .hatchet
        case (.bartender, 1): L.glasses = C8(0x121216); L.badge = silver
        case (.bartender, _): L.armor = C8(0x34363C); L.glasses = C8(0x121216); L.hat = .fedora; L.hatColor = C8(0x26262C)
        // Cargo: hi-vis, then hardsuits
        case (.cargoTech, 1), (.miner, 1), (.salvager, 1): L.armor = C8(0xE07A20); L.badge = silver
        case (.cargoTech, _), (.miner, _), (.salvager, _): L.armor = C8(0x8A5A2E); L.hat = .dome; L.hatColor = C8(0xB07A3A); L.gloves = C8(0x2A2A2E)
        // Engineering
        case (.engineer, 1), (.atmosTech, 1): L.armor = C8(0xE8C53A); L.gloves = C8(0xE8C53A)
        case (.engineer, _): L.armor = C8(0xC8A030); L.hat = .dome; L.hatColor = C8(0xE0B830); L.gloves = C8(0xE8C53A)
        case (.atmosTech, _): L.armor = C8(0x3E7ABE); L.hat = .dome; L.hatColor = C8(0x5A9AE0); L.mask = C8(0x2A2E36)
        // Science: goggles, then bomb suits
        case (.scientist, 1), (.roboticist, 1), (.xenobiologist, 1): L.glasses = C8(0x3AD0F0); L.gloves = C8(0x8A9098)
        case (.scientist, _), (.xenobiologist, _): L.armor = C8(0xD8D0B0); L.hat = .dome; L.hatColor = C8(0xE0D8B8); L.gloves = C8(0x5A5E66)
        case (.roboticist, _): L.armor = C8(0x3A3E48); L.hat = .helmet; L.hatColor = C8(0x2A2A30); L.glasses = C8(0xF04040)
        // Medical
        case (.doctor, 1), (.chemist, 1), (.paramedic, 1): L.gloves = C8(0x8FD0E8); L.badge = silver
        case (.doctor, _), (.chemist, _), (.paramedic, _): L.armor = C8(0xE6EEF4); L.hat = .dome; L.hatColor = C8(0xDCE8F0); L.mask = C8(0x8FD0E8)
        // Security: vests, then riot gear
        case (.officer, 1), (.warden, 1), (.detective, 1), (.blueshield, 1): L.armor = (L.armor ?? L.top).shade(0.75); L.badge = silver
        case (.officer, _), (.warden, _), (.blueshield, _): L.armor = C8(0x24262C); L.hat = .dome; L.hatColor = C8(0x2A2C34); L.gloves = C8(0x1A1A1E); L.badge = gold; L.held = .shotgun
        case (.detective, _): L.armor = C8(0x4A3E30); L.glasses = C8(0x121216); L.badge = gold
        // Command
        case (.lawyer, 1): L.badge = gold; L.glasses = C8(0x121216)
        case (.lawyer, _): L.coat = C8(0x1E1E26); L.tie = C8(0xC8282E); L.badge = gold; L.glasses = C8(0x121216)
        default:
            L.armor = (L.armor ?? L.top).shade(rank == 1 ? 0.75 : 0.5)
            L.badge = rank == 1 ? silver : gold
            if rank == 2 && L.hat == .none { L.hat = .helmet; L.hatColor = L.top.shade(0.6) }
        }
        return L
    }

    static func securityLooks() -> [Look] {
        [C8(0xE2B08C), C8(0x8A5A3A), C8(0xC08A64)].map { skin in
            Look(skin: skin, hair: C8(0x2A2020), top: C8(0xA82424), pants: C8(0x3A2A2C), shoes: C8(0x1E1E22),
                 belt: C8(0x2A2A2A), armor: C8(0x4A4E58), hat: .helmet, hatColor: C8(0x40444E), gloves: C8(0x26262A))
        }
    }

    static func captainLook() -> Look {
        Look(skin: C8(0xE8C2A0), hair: C8(0x8E8E92), hairStyle: 0, top: C8(0x2B3E78), pants: C8(0x1F2A52),
             shoes: C8(0x18181C), belt: C8(0xD8B040), coat: C8(0x23356A), hat: .cap, hatColor: C8(0x1E2C5C),
             trim: C8(0xE3BC4A), beard: C8(0x9A9A9E), gloves: C8(0xF0F0F0), badge: C8(0xF2CF55))
    }

    static func wizardLooks() -> [Look] {
        [
            // Aldric: the modern wizard. Skinny, sharp light-blue suit, enormous matching hat, shades, all confidence.
            Look().with { $0.skin = C8(0xEBC7A6); $0.hair = C8(0x3B2A1E); $0.hairStyle = 0; $0.top = C8(0xF4F6F8); $0.pants = C8(0x86BFEA); $0.shoes = C8(0xF4F4F4); $0.belt = nil; $0.coat = C8(0x9ACFF2); $0.trim = C8(0x6FA8D8); $0.gloves = nil; $0.staffGem = C8(0x7FE3FF); $0.glasses = C8(0x121216); $0.slim = true; $0.hugeHat = C8(0x9ACFF2); $0.tie = C8(0x1F3A6E); $0.smirk = true },
            // Ignatius Vent: a plasma man. A purple crystal skeleton in a scorched, patched charcoal envirosuit with a sooty dome; the suit leaks pink fire.
            Look().with { $0.skin = C8(0x8A4AB0); $0.hairStyle = 2; $0.top = C8(0x3A3440); $0.pants = C8(0x2A2030); $0.shoes = C8(0x18141C); $0.belt = C8(0x5A2A4A); $0.gloves = C8(0x241C28); $0.slim = true; $0.staffGem = C8(0xFF5A9A); $0.special = 12 },
            // Tellivox: sharp dark slim suit, red tie, a CRT for a head, and the remote that controls it.
            Look().with { $0.skin = C8(0xE2BFA0); $0.top = C8(0xEDEFF2); $0.pants = C8(0x1E2027); $0.shoes = C8(0x101012); $0.belt = nil; $0.coat = C8(0x262932); $0.gloves = nil; $0.slim = true; $0.tie = C8(0xC8282E); $0.crt = C8(0x7CF0C8); $0.held = .remote; $0.hairStyle = 2 },
            // Mortimer Mulch: a walking tree. Bark skin, a cloak of moss and leaves, a leafy crown with blossoms, toadstools growing on him.
            Look().with { $0.skin = C8(0x8A6A46); $0.hair = C8(0x4E7A34); $0.hairStyle = 2; $0.top = C8(0x3E5E2E); $0.robe = C8(0x3E5E2E); $0.trim = C8(0x8AB45A); $0.staffGem = C8(0x9CF060); $0.noRobeHat = true; $0.special = 13 },
            // Magus Quasar: a retired star in a deep-space robe; the head is still burning.
            Look().with { $0.skin = C8(0xFFC040); $0.hairStyle = 2; $0.top = C8(0x2A2458); $0.robe = C8(0x2A2458); $0.trim = C8(0xF0B040); $0.staffGem = C8(0xFF8A30); $0.noRobeHat = true; $0.special = 1; $0.starry = C8(0xF0D890) },
            // Sir Whiskerton: a ginger cat in a fishbowl helmet and a knight's cape-robe.
            Look().with { $0.skin = C8(0xE89A48); $0.hairStyle = 2; $0.top = C8(0x6A3A9A); $0.robe = C8(0x6A3A9A); $0.trim = C8(0xE0C060); $0.staffGem = C8(0x60E0FF); $0.noRobeHat = true; $0.special = 2 },
            // Glorp: a slime person (translucent goo, a nucleus in the chest), striped scarf, satchel, floppy hat.
            Look().with { $0.skin = C8(0x5AD88A, a: 165); $0.hairStyle = 2; $0.top = C8(0x5AD88A, a: 165); $0.pants = C8(0x5AD88A, a: 165); $0.shoes = C8(0x48B070, a: 175); $0.belt = nil; $0.slim = true; $0.staffGem = C8(0xB0FF60); $0.special = 3 },
            // Pharaoh Microwave: dusty linen wraps, a gold-and-lapis collar and apron, a tinfoil nemes, glowing green eyes.
            Look().with { $0.skin = C8(0xD2BC92); $0.hairStyle = 2; $0.top = C8(0xC4AA80); $0.robe = C8(0xC4AA80); $0.trim = C8(0xD8A838); $0.staffGem = C8(0x60FF80); $0.noRobeHat = true; $0.special = 4 },
            // Chronos Fumblewick: sepia robe on backwards, a brass pocket watch for a head.
            Look().with { $0.skin = C8(0xE2C29E); $0.hairStyle = 2; $0.top = C8(0x6A4A2E); $0.robe = C8(0x6A4A2E); $0.trim = C8(0xD8B048); $0.staffGem = C8(0xF0C060); $0.noRobeHat = true; $0.special = 5; $0.starry = C8(0xD8B048) },
            // Sir Slowington: a snail knight. Heraldic tabard, a slug foot for legs, a spiral shell, eyes on stalks, a very small crown.
            Look().with { $0.skin = C8(0xB8C890); $0.hairStyle = 2; $0.top = C8(0xE8E0C8); $0.pants = C8(0xB8C890); $0.shoes = C8(0xB8C890); $0.belt = C8(0x6A4A2A); $0.coat = C8(0x34448E); $0.trim = C8(0xE0B848); $0.slim = true; $0.staffGem = C8(0x9CF060); $0.special = 6 },
            // Boxwell: a cardboard box over whatever it is, eyes in the dark of the handle hole.
            Look().with { $0.skin = C8(0x2A2420); $0.hairStyle = 2; $0.top = C8(0x4A4038); $0.robe = C8(0x4A4038); $0.trim = C8(0xB88A56); $0.staffGem = C8(0xFFE080); $0.noRobeHat = true; $0.special = 7 },
            // Keeper Lumen: a red-and-white lighthouse of a man, lantern for a head.
            Look().with { $0.skin = C8(0xE8C8A8); $0.hairStyle = 2; $0.top = C8(0xC8302E); $0.robe = C8(0xC8302E); $0.trim = C8(0xF4F4F4); $0.staffGem = C8(0xFFF0A0); $0.noRobeHat = true; $0.special = 8 },
            // Auditor Ledgerwick: shirt and waistcoat, green eyeshade, round specs, a clipboard.
            Look().with { $0.skin = C8(0xE6C6A8); $0.hair = C8(0x5A4A3A); $0.hairStyle = 0; $0.top = C8(0xF2F2EC); $0.pants = C8(0x2E3440); $0.shoes = C8(0x18181C); $0.belt = nil; $0.coat = C8(0x3A5A44); $0.glasses = C8(0xC8D8E0); $0.tie = C8(0x2A8A4A); $0.held = .clipboard; $0.slim = true; $0.special = 9 },
            // The Twins: two gnomes stacked in one oversized wizard coat, fighting over who gets to be the top.
            Look().with { $0.skin = C8(0xE8A890); $0.hairStyle = 2; $0.top = C8(0x4A3A8A); $0.pants = C8(0x4A3A8A); $0.shoes = C8(0x5A3A22); $0.belt = nil; $0.slim = true; $0.special = 10 },
            // Noodlebeard: a tomato-red robe with basil trim and a beard of spaghetti to the floor.
            Look().with { $0.skin = C8(0xE8B898); $0.hair = C8(0xF0D890); $0.hairStyle = 1; $0.top = C8(0xB8302A); $0.robe = C8(0xB8302A); $0.trim = C8(0x4AA040); $0.staffGem = C8(0xF0D890); $0.special = 11 },
            // Lady Lampwing: a moth woman. Fluffy cream collar, huge black eyes, feathery antennae, dusty wings, a nibbled robe.
            Look().with { $0.skin = C8(0xE6DAC2); $0.hairStyle = 2; $0.top = C8(0x6A5A72); $0.robe = C8(0x6A5A72); $0.trim = C8(0xE8D8A8); $0.staffGem = C8(0xFFE8A0); $0.special = 14 },
            // Madame Eightfold: an arachnid. Dark carapace, four red eyes, little fangs, four extra legs, a plum robe with a knitted trim.
            Look().with { $0.skin = C8(0x4A3442); $0.hairStyle = 2; $0.top = C8(0x6A2A5A); $0.robe = C8(0x6A2A5A); $0.trim = C8(0xE8A8C8); $0.staffGem = C8(0xF0E0F0); $0.special = 15 },
            // Skreeki: a Vox raider. Green scales, a hooked yellow beak, quills, a nitrogen mask and tank, a stolen ragged hat.
            Look().with { $0.skin = C8(0x6E9A4A); $0.hairStyle = 2; $0.top = C8(0x5A4A62); $0.robe = C8(0x5A4A62); $0.trim = C8(0xC8A848); $0.staffGem = C8(0x80C0FF); $0.special = 16 },
            // W1-Z4RD: a station cyborg. Gunmetal chassis, a red visor, a small wizard hat bolted on.
            Look().with { $0.skin = C8(0x8A9098); $0.hairStyle = 2; $0.top = C8(0x6A7078); $0.pants = C8(0x50565E); $0.shoes = C8(0x34383E); $0.belt = C8(0xD8B040); $0.gloves = C8(0x50565E); $0.staffGem = C8(0xFF5040); $0.special = 17 },
            // Smoulderby: a very small space dragon. Red scales, horns, yellow slit eyes, leathery wings, a tail, a very big hat.
            Look().with { $0.skin = C8(0xC4502E); $0.hairStyle = 2; $0.top = C8(0x2A4A5A); $0.robe = C8(0x2A4A5A); $0.trim = C8(0xF0B040); $0.staffGem = C8(0xFF9030); $0.special = 18 },
        ]
    }

    // MARK: Humanoid painter (32×40, feet on the bottom row)

    /// dir: 0 facing down (toward camera), 1 up, 2 right. frame: 0 idle, 1/2 walk.
    static func human(_ L: Look, dir: Int, frame: Int) -> PixelCanvas {
        let c = body(L, dir: dir, frame: frame)
        if L.hugeHat != nil || L.mushroomCap != nil {
            let e = PixelCanvas(40, 60)
            e.blit(c, 4, 20)
            if let hat = L.hugeHat { hugeHat(e, hat, trim: L.trim ?? hat.shade(0.6), dir: dir) }
            if let cap = L.mushroomCap { mushroomCap(e, cap, dir: dir) }
            e.autoShade()
            e.outline(0.28)
            return e
        }
        c.autoShade()
        c.outline(0.28)
        return c
    }

    private static func body(_ L: Look, dir: Int, frame: Int) -> PixelCanvas {
        let cast = frame >= 3          // frames 3...5: the walk cycle with a casting pose
        let frame = frame % 3
        let c = PixelCanvas(32, 40)
        let sl = L.slim ? 1 : 0
        let side = dir == 2
        let lift = frame == 0 ? (0, 0) : (frame == 1 ? (1, 0) : (0, 1))   // raised (left, right) foot
        let skinD = L.skin.shade(0.85)

        if L.special == 6 && dir != 1 { snailShell(c, dir: dir) }
        // Staff behind the body when walking away.
        if let gem = L.staffGem, dir == 1 { staff(c, x: 24, gem: gem, cast: cast) }
        if dir == 1 && L.held != .none && !(cast && L.held == .remote) { held(c, L.held, hx: 22, hy: 29, side: false) }

        // Legs / robe
        if let robe = L.robe {
            let trim = L.trim ?? robe.shade(1.3)
            if side {
                c.spans(20, 38, robe) { y in let t = (y - 20) / 4; return (11 - t / 2, 20 + t / 3) }
                c.hline(9, 21, 38, trim); c.hline(10, 21, 37, trim.shade(0.85))
                c.rect(frame == 1 ? 17 : 15, 39, 5, 1, L.shoes)
            } else {
                c.spans(20, 38, robe) { y in let t = (y - 20) / 3; return (10 - t, 21 + t) }
                c.hline(7, 24, 38, trim); c.hline(8, 23, 37, trim.shade(0.85))
                if dir == 0 { c.vline(15, 21, 36, trim.shade(0.9)); c.vline(16, 21, 36, trim) }
                if lift.0 == 0 { c.rect(10, 39, 4, 1, L.shoes) }
                if lift.1 == 0 { c.rect(18, 39, 4, 1, L.shoes) }
                // embroidered stars
                for (sx, sy) in [(11, 26), (20, 31), (12, 34), (19, 24)] { c.set(sx, sy, trim.alpha(200)) }
            }
            c.hline(side ? 11 : 10, side ? 20 : 21, 28, (L.trim ?? robe).shade(0.7))
        } else {
            if side {
                if frame == 0 {
                    c.rect(13, 31, 6, 6, L.pants)
                    c.rect(13, 37, 7, 3, L.shoes)
                } else {
                    let a = frame == 1 ? 0 : 1
                    c.rect(11, 31, 4, 5 - a, L.pants.shade(0.85)); c.rect(10, 36 - a, 5, 3, L.shoes.shade(0.85))
                    c.rect(16, 31, 4, 6 - (1 - a), L.pants); c.rect(16, 37 - (1 - a), 6, 3, L.shoes)
                }
            } else {
                c.rect(11 + sl, 30, 10 - 2 * sl, 2, L.pants)
                c.rect(11 + sl, 32 - lift.0, 4 - sl, 5, L.pants); c.rect(11 + sl, 37 - lift.0, 4, 3, L.shoes)
                c.rect(17, 32 - lift.1, 4 - sl, 5, L.pants); c.rect(17 - sl, 37 - lift.1, 4, 3, L.shoes)
            }
        }

        // Torso
        if L.robe == nil {
            if side { c.rect(12 + sl, 20, 8 - sl, 11, L.top) } else { c.rect(10 + sl, 20, 12 - 2 * sl, 11, L.top) }
            if let b = L.belt { if side { c.hline(12, 19, 29, b) } else { c.hline(10 + sl, 21 - sl, 29, b); c.set(15, 29, b.shade(1.5)); c.set(16, 29, b.shade(1.5)) } }
            if let t = L.trim, L.coat == nil {
                if dir == 0 { c.vline(15, 21, 28, t); c.vline(16, 21, 28, t) }
                if side { c.vline(13, 21, 28, t) }
            }
            if dir == 0 && L.armor == nil && L.coat == nil { c.hline(14, 17, 20, L.top.shade(1.2)); c.set(15, 21, skinD); c.set(16, 21, skinD) }
        } else {
            if side { c.rect(12, 20, 8, 9, L.robe!) } else { c.rect(10, 20, 12, 9, L.robe!) }
        }
        if let coat = L.coat {
            if side {
                c.rect(11, 20, 10, 14, coat)
                c.vline(20, 21, 33, coat.shade(0.85))
            } else {
                c.rect(10 + sl, 20, 12 - 2 * sl, 15, coat)
                if dir == 0 {
                    c.rect(15, 21, 2, 9, L.top)
                    if let tie = L.tie {
                        if L.crt != nil { c.set(14, 20, L.top); c.set(17, 20, L.top); c.set(14, 21, L.top); c.set(17, 21, L.top); c.set(15, 20, L.top); c.set(16, 20, L.top) }
                        c.vline(15, 22, 28, tie); c.vline(16, 22, 28, tie.shade(0.8)); c.hline(15, 16, 21, tie.shade(1.2))
                    }
                    c.vline(14, 21, 34, coat.shade(0.82)); c.vline(17, 21, 34, coat.shade(0.82))
                    if let t = L.trim { c.vline(13, 21, 34, t); c.vline(18, 21, 34, t) }
                }
            }
            if let b = L.badge, dir == 0 { c.set(12, 23, b); c.set(19, 23, b) }
        }
        if let armor = L.armor {
            if side { c.rect(12, 20, 8, 9, armor); c.hline(12, 19, 24, armor.shade(0.75)) } else {
                c.rect(10, 20, 12, 9, armor)
                c.hline(10, 21, 24, armor.shade(0.75))
                if dir == 0 { c.rect(12, 21, 3, 2, C8(0xC8C8C8)); c.set(19, 22, C8(0xD02828)) }
            }
        }

        // Arms
        let sleeve = L.coat ?? L.robe ?? L.top
        let hand = L.gloves ?? L.skin
        let pointing = cast && L.held == .remote
        if side && pointing {
            // arm thrust forward, remote aimed
            c.rect(14, 21, 4, 3, sleeve.shade(0.92))
            c.rect(17, 21, 5, 3, sleeve.shade(0.92)); c.hline(17, 21, 23, sleeve.shade(0.75))
            c.rect(22, 21, 2, 3, hand)
        } else if side {
            let ax = frame == 1 ? 16 : (frame == 2 ? 13 : 14)
            c.rect(ax, 21, 4, 8, sleeve.shade(0.92))
            c.vline(ax + 3, 21, 28, sleeve.shade(0.75))
            c.rect(ax, 29, 4, 2, hand)
        } else if pointing {
            let la = frame == 1 ? 1 : 0
            c.rect(8 + sl, 21 + la, 2, 8, sleeve.shade(0.9))
            c.rect(8 + sl, 29 + la, 2, 2, hand)
            // right arm thrust out sideways, remote aimed at the room
            c.rect(22 - sl, 21, 3, 3, sleeve.shade(0.9))
            c.rect(24 - sl, 20, 4, 3, sleeve.shade(0.9)); c.hline(24 - sl, 27 - sl, 22, sleeve.shade(0.75))
            c.rect(28 - sl, 20, 2, 3, hand)
        } else {
            let wide = L.robe != nil ? 1 : 0
            let la = frame == 1 ? 1 : 0, ra = frame == 2 ? 1 : 0
            c.rect(8 - wide + sl, 21 + la, 2 + wide, 8, sleeve.shade(0.9))
            c.rect(22 - sl, 21 + ra, 2 + wide, 8, sleeve.shade(0.9))
            if L.armor != nil { c.rect(8, 20, 2, 2, L.armor!.shade(1.1)); c.rect(22, 20, 2, 2, L.armor!.shade(1.1)) }
            c.rect(8 + sl, 29 + la, 2, 2, hand)
            c.rect(22 - sl, 29 + ra, 2, 2, hand)
        }

        // Head
        if side {
            c.rect(12, 9, 9, 11, L.skin)
            c.erase(12, 9); c.erase(20, 9); c.erase(12, 19); c.erase(20, 19)
            c.set(21, 15, L.skin); c.set(21, 16, skinD)
            c.set(18, 14, C8(0x1A1A1E)); c.set(18, 15, C8(0x1A1A1E))
            c.set(19, 18, skinD)
        } else {
            c.rect(11, 9, 10, 11, L.skin)
            c.erase(11, 9); c.erase(20, 9); c.erase(11, 19); c.erase(20, 19)
            if dir == 0 {
                for ex in [13, 18] { c.set(ex, 14, C8(0x1A1A1E)); c.set(ex, 15, C8(0x1A1A1E)) }
                if L.smirk {
                    c.set(14, 17, skinD.shade(0.8)); c.set(15, 17, skinD.shade(0.7)); c.set(16, 17, skinD.shade(0.7)); c.set(17, 16, skinD.shade(0.7))
                } else {
                    c.hline(15, 16, 17, skinD)
                }
                c.set(11, 15, skinD); c.set(20, 15, skinD)
            }
        }

        // Hair
        if L.hairStyle != 2 || dir == 1 {
            let hr = L.hair
            if side {
                c.rect(12, 9, 9, 3, hr); c.erase(12, 9); c.erase(20, 9)
                c.rect(12, 12, 4, 4, hr)
                if L.hairStyle == 1 { c.rect(12, 16, 4, 7, hr) }
                if L.hairStyle == 3 { c.rect(10, 11, 3, 3, hr) }
            } else if dir == 0 {
                c.rect(11, 9, 10, 3, hr); c.erase(11, 9); c.erase(20, 9)
                c.rect(11, 12, 2, 2, hr); c.rect(19, 12, 2, 2, hr); c.hline(13, 15, 12, hr)
                if L.hairStyle == 1 { c.rect(11, 14, 2, 8, hr); c.rect(19, 14, 2, 8, hr) }
                if L.hairStyle == 3 { c.rect(14, 7, 4, 2, hr) }
            } else {
                c.rect(11, 9, 10, L.hairStyle == 2 ? 3 : 9, L.hairStyle == 2 ? L.skin.shade(0.95) : hr)
                c.erase(11, 9); c.erase(20, 9)
                if L.hairStyle == 1 { c.rect(11, 18, 10, 5, hr) }
                if L.hairStyle == 3 { c.rect(14, 7, 4, 3, hr) }
            }
        }

        // Beard
        if let bd = L.beard, dir != 1 {
            if side {
                c.spans(16, 25, bd) { y in y < 21 ? (15, 21) : (16 + (y - 21) / 2, 20 - (y - 21) / 3) }
            } else {
                c.spans(15, 27, bd) { y in
                    if y < 21 { return (12, 19) }
                    let t = (y - 21) / 2
                    return (13 + t, 18 - t)
                }
                c.hline(14, 17, 15, bd.shade(1.05))
                c.set(14, 16, L.skin); c.set(17, 16, L.skin)
            }
        }

        // Eyewear & masks
        if let g = L.glasses, dir != 1 {
            if side {
                c.rect(16, 14, 5, 2, g); c.set(21, 14, g)
                c.set(17, 14, C8(0xFFFFFF).alpha(220))
            } else {
                c.rect(12, 14, 3, 2, g); c.rect(17, 14, 3, 2, g); c.hline(12, 19, 13, g.shade(0.8))
                c.set(15, 14, g); c.set(16, 14, g)
                c.set(12, 14, C8(0xFFFFFF).alpha(230)); c.set(17, 14, C8(0xFFFFFF).alpha(200))
            }
        }
        if let m = L.mask, dir != 1 {
            if side { c.rect(17, 16, 5, 3, m) } else { c.rect(12, 16, 8, 3, m); c.hline(12, 19, 16, m.shade(1.1)) }
        }

        // Hats
        switch L.hat {
        case .none: break
        case .hardhat:
            c.rect(10, 7, 12, 5, L.hatColor); c.erase(10, 7); c.erase(21, 7)
            c.hline(9, 22, 11, L.hatColor.shade(0.8)); c.hline(12, 19, 8, L.hatColor.shade(1.2))
        case .helmet:
            c.rect(10, 6, 12, 9, L.hatColor); c.erase(10, 6); c.erase(21, 6)
            let vz = L.visor ?? C8(0x3A6EA8)
            if dir == 0 { c.rect(11, 12, 10, 3, vz); c.hline(12, 19, 12, L.visor.map { $0.shade(1.4) } ?? C8(0x8CC8F0)) }
            if side { c.rect(17, 12, 5, 3, vz) }
            c.hline(12, 19, 7, L.hatColor.shade(1.25))
        case .cap:
            c.rect(10, 7, 12, 4, L.hatColor); c.erase(10, 7); c.erase(21, 7)
            if dir == 0 { c.hline(11, 20, 11, L.hatColor.shade(0.6)) }
            if side { c.rect(19, 10, 4, 1, L.hatColor.shade(0.6)) }
            if let b = L.badge ?? L.trim, dir == 0 { c.set(15, 8, b); c.set(16, 8, b) }
        case .chef:
            c.rect(11, 1, 10, 9, L.hatColor); c.erase(11, 1); c.erase(20, 1)
            c.hline(11, 20, 9, L.hatColor.shade(0.85)); c.vline(15, 2, 7, L.hatColor.shade(0.9))
        case .beret:
            c.rect(10, 7, 11, 3, L.hatColor); c.rect(19, 8, 3, 2, L.hatColor.shade(0.9))
        case .crown:
            c.rect(11, 6, 10, 3, L.hatColor); c.hline(11, 20, 8, L.hatColor.shade(0.75))
            for x in [11, 14, 17, 20] { c.set(x, 5, L.hatColor); c.set(x, 4, L.hatColor.shade(1.2)) }
            c.set(15, 7, C8(0xD02A2A)); c.set(13, 7, C8(0x3A6AD0)); c.set(18, 7, C8(0x3AA050))
        case .hood:
            c.rect(10, 7, 12, 8, L.hatColor)
        case .fedora:
            c.hline(8, 23, 11, L.hatColor.shade(0.75)); c.hline(9, 22, 10, L.hatColor)
            c.rect(11, 5, 10, 5, L.hatColor); c.erase(11, 5); c.erase(20, 5)
            c.hline(11, 20, 9, (L.trim ?? L.hatColor.shade(0.5))); c.hline(13, 18, 5, L.hatColor.shade(0.85))
        case .dome:
            c.rect(9, 5, 14, 15, L.hatColor); c.erase(9, 5); c.erase(22, 5); c.erase(9, 19); c.erase(22, 19)
            c.erase(10, 5); c.erase(21, 5)
            if dir == 0 { c.rect(11, 11, 10, 5, C8(0x23384A)); c.hline(12, 15, 11, C8(0x8FD0F0)) }
            if side { c.rect(17, 11, 6, 5, C8(0x23384A)); c.set(18, 11, C8(0x8FD0F0)) }
            c.hline(11, 20, 6, L.hatColor.shade(1.25)); c.hline(9, 22, 19, L.hatColor.shade(0.7))
        case .surgical:
            c.rect(11, 8, 10, 3, L.hatColor); c.erase(11, 8); c.erase(20, 8)
        case .wizard:
            break
        }
        if let screen = L.crt { crtHead(c, screen, dir: dir, frame: frame, cast: cast) }
        if L.special > 0 { specialHead(c, L, dir: dir, frame: frame, cast: cast) }
        if let st = L.starry, L.robe != nil { for (sx, sy) in [(12, 23), (19, 27), (14, 31), (18, 35), (11, 35), (20, 22), (16, 25)] { c.set(sx, sy, k(st, sx + sy)) } }
        if L.robe != nil && !L.noRobeHat {
            let hc = L.robe!, band = L.trim ?? hc.shade(1.3)
            // Brim
            c.rect(side ? 9 : 7, 10, side ? 15 : 18, 2, hc.shade(0.8))
            c.hline(side ? 10 : 8, side ? 22 : 23, 10, hc.shade(0.95))
            // Cone, tip bending to the right
            for y in 0...9 {
                let t = Float(9 - y)
                let half = 6.2 - t * 0.62
                let off = t * t * 0.05
                let x0 = Int((15.5 - half + off).rounded()), x1 = Int((15.5 + half + off).rounded())
                if x1 >= x0 { c.hline(x0, x1, y, hc) }
            }
            c.hline(10, 21, 9, band); c.hline(10, 21, 8, band.shade(0.85))
            c.set(14, 5, band); c.set(15, 4, band.shade(1.2)); c.set(13, 5, band.shade(0.7))
        }

        // Held item
        if pointing {
            if side { c.rect(24, 21, 4, 2, C8(0x1A1A1E)); c.set(27, 21, C8(0xE03A30)) }
            else { c.rect(29 - sl, 19, 3, 2, C8(0x1A1A1E)); c.set(31 - sl, 19, C8(0xE03A30)) }
        } else if dir != 1 && L.held != .none {
            if side {
                let ax = frame == 1 ? 16 : (frame == 2 ? 13 : 14)
                held(c, L.held, hx: ax + 2, hy: 29, side: true)
            } else {
                held(c, L.held, hx: 22 - sl, hy: 29 + (frame == 2 ? 1 : 0), side: false)
            }
        }

        // Staff in front
        if let gem = L.staffGem, dir != 1 {
            staff(c, x: side ? 20 : 6, gem: gem, cast: cast)
            // hand over the staff (raised with it while casting)
            c.rect(side ? 19 : 5, cast ? 26 : 29, 3, 2, L.gloves ?? L.skin)
        }
        return c
    }

    /// A tool or weapon in the right hand. (hx, hy) = hand position.
    private static func held(_ c: PixelCanvas, _ item: Look.Held, hx: Int, hy: Int, side: Bool) {
        let steel = C8(0xB8BEC8), dark = C8(0x34363C), wood = C8(0x7A4E2A)
        let x = hx + 1, y = hy
        switch item {
        case .none: break
        case .toolbox:
            c.rect(x - 3, y + 1, 7, 5, C8(0x3A6FC8)); c.hline(x - 1, x + 1, y, dark); c.hline(x - 3, x + 3, y + 3, C8(0x2A4F98))
            c.set(x, y + 2, C8(0xE8C040))
        case .mop:
            c.vline(x, y - 14, y + 7, wood); c.rect(x - 3, y + 7, 7, 3, C8(0xD8D8D0)); c.hline(x - 3, x + 3, y + 9, C8(0xA8A8A0))
        case .cleaver:
            c.vline(x, y - 1, y + 1, wood); c.rect(x - 1, y - 6, 4, 5, steel); c.hline(x - 1, x + 2, y - 6, C8(0xE8ECF2))
        case .shotgun, .rifle:
            let len = item == .rifle ? 12 : 10
            if side {
                c.hline(x - 3, x + len - 3, y - 1, dark); c.hline(x - 3, x + len - 4, y, dark.shade(1.2))
                c.rect(x - 5, y, 3, 3, item == .rifle ? dark : wood)
            } else {
                c.vline(x, y - len + 2, y + 3, dark); c.vline(x + 1, y - len + 4, y + 1, dark.shade(1.3))
                c.rect(x - 1, y + 2, 3, 4, item == .rifle ? dark : wood)
            }
        case .hatchet:
            c.vline(x, y - 4, y + 4, wood); c.rect(x + 1, y - 5, 3, 3, steel)
        case .crowbar:
            c.vline(x, y - 7, y + 5, C8(0xC83030)); c.set(x + 1, y - 7, C8(0xC83030)); c.set(x + 1, y + 5, C8(0xC83030))
        case .pickaxe:
            c.vline(x, y - 8, y + 5, wood); c.hline(x - 4, x + 4, y - 8, steel); c.set(x - 4, y - 7, steel); c.set(x + 4, y - 7, steel)
        case .pka:
            if side { c.rect(x - 1, y - 2, 8, 4, C8(0xD07A2A)); c.hline(x + 7, x + 8, y - 1, dark); c.set(x + 2, y - 2, C8(0x8FE8FF)) }
            else { c.rect(x - 1, y - 6, 4, 9, C8(0xD07A2A)); c.vline(x, y - 8, y - 6, dark); c.set(x + 1, y - 3, C8(0x8FE8FF)) }
        case .medkit:
            c.rect(x - 3, y + 1, 7, 5, C8(0xF2F2F2)); c.hline(x - 1, x + 1, y + 3, C8(0xD82828)); c.vline(x, y + 2, y + 4, C8(0xD82828))
        case .flaskGreen, .flaskPurple:
            let liq = item == .flaskGreen ? C8(0x6FE85A) : C8(0xB45AF0)
            c.rect(x - 1, y - 4, 3, 5, C8(0xD8F0F8).alpha(200)); c.rect(x - 1, y - 2, 3, 3, liq); c.set(x, y - 5, C8(0xC8C8C8))
        case .wrench:
            c.vline(x, y - 5, y + 3, steel); c.rect(x - 1, y - 8, 3, 3, steel); c.erase(x, y - 8)
        case .canister:
            c.rect(x - 2, y - 1, 5, 8, C8(0x3A78C8)); c.hline(x - 2, x + 2, y - 1, C8(0x8FB8E8)); c.set(x, y - 2, dark)
        case .clipboard:
            c.rect(x - 3, y - 4, 6, 8, C8(0x9A6A3A)); c.rect(x - 2, y - 3, 4, 6, C8(0xF4F4EE)); c.hline(x - 1, x, y - 4, steel)
        case .pistol:
            if side { c.rect(x, y - 1, 5, 2, dark); c.set(x, y + 1, dark) } else { c.rect(x - 1, y - 3, 3, 4, dark) }
        case .revolver:
            if side { c.rect(x, y - 1, 7, 2, C8(0x5A5E66)); c.rect(x, y + 1, 2, 2, wood) } else { c.rect(x - 1, y - 5, 3, 6, C8(0x5A5E66)); c.rect(x - 1, y + 1, 3, 2, wood) }
        case .syringeGun:
            if side { c.rect(x, y - 2, 6, 3, C8(0xEAEAF0)); c.hline(x + 1, x + 4, y - 1, C8(0x5AD0F0)) } else { c.rect(x - 1, y - 6, 3, 7, C8(0xEAEAF0)); c.vline(x, y - 5, y - 1, C8(0x5AD0F0)) }
        case .sabre:
            c.vline(x, y - 14, y - 1, C8(0xE8ECF2)); c.vline(x + 1, y - 13, y - 2, steel); c.hline(x - 2, x + 2, y, C8(0xE8C040)); c.set(x, y + 1, C8(0xE8C040))
        case .defib:
            c.rect(x - 3, y + 1, 7, 5, C8(0xE8C040)); c.rect(x - 2, y + 2, 2, 2, C8(0xD82828)); c.rect(x + 1, y + 2, 2, 2, dark)
        case .tablet:
            c.rect(x - 2, y - 4, 5, 7, dark); c.rect(x - 1, y - 3, 3, 5, C8(0x6FC8F0))
        case .horn:
            c.rect(x - 1, y - 1, 3, 3, C8(0xE8C040)); c.set(x + 2, y, C8(0xE8C040)); c.rect(x - 3, y - 2, 2, 5, C8(0xD02A2A))
        case .briefcase:
            c.rect(x - 3, y + 1, 7, 5, C8(0x6A4426)); c.hline(x - 3, x + 3, y + 1, C8(0x8A5E36)); c.hline(x - 1, x + 1, y, dark)
            c.set(x, y + 3, C8(0xE8C040))
        case .baton:
            c.vline(x, y - 9, y + 1, C8(0x1E1E22)); c.vline(x + 1, y - 8, y, C8(0x3A3A40)); c.set(x, y - 10, C8(0x60A0F0))
        case .book:
            c.rect(x - 2, y - 2, 5, 6, C8(0x2A2A30)); c.vline(x - 2, y - 2, y + 3, C8(0xE8C040)); c.set(x + 1, y, C8(0xE8C040))
        case .remote:
            // chunky TV remote: black body, red power button, grey keys
            c.rect(x - 1, y - 5, 3, 7, C8(0x1A1A1E)); c.set(x, y - 5, C8(0xE03A30))
            c.set(x - 1, y - 3, C8(0x6A6A72)); c.set(x + 1, y - 3, C8(0x6A6A72)); c.set(x, y - 2, C8(0x6A6A72))
        }
    }

    /// Oversized, tilted wizard hat for the modern wizard (canvas 40×60, body blitted at (4, 20)).
    private static func hugeHat(_ c: PixelCanvas, _ hc: C8, trim: C8, dir: Int) {
        let side = dir == 2
        // Brim: wide, cocked a little to one side.
        let bx0 = side ? 7 : 2, bx1 = side ? 35 : 37
        for x in bx0...bx1 {
            let tilt = (x - bx0) * 3 / max(1, bx1 - bx0)     // 0..3 rows, higher on the left
            c.rect(x, 28 + tilt - 1, 1, 3, hc.shade(0.85))
            c.set(x, 28 + tilt - 1, hc.shade(1.1))
        }
        // Tall cone with a dramatic droop at the tip.
        for y in 3...28 {
            let t = Float(28 - y)                // 0 at base, 25 at top
            let half = 10.5 - t * 0.38
            let lean = t * t * 0.018 + (side ? 1.5 : 0)
            let x0 = Int((20 - half + lean).rounded()), x1 = Int((20 + half + lean).rounded())
            if x1 >= x0 { c.hline(x0, x1, y, hc) }
        }
        // Drooping tip
        c.rect(30, 3, 4, 3, hc); c.rect(33, 5, 3, 3, hc); c.rect(35, 7, 2, 3, hc.shade(0.9)); c.set(36, 10, hc.shade(0.8))
        // Band with a star buckle
        c.hline(10, 30, 25, trim); c.hline(10, 30, 26, trim.shade(0.8))
        let sx = side ? 26 : 20
        c.set(sx, 24, C8(0xF2D85A)); c.hline(sx - 1, sx + 1, 25, C8(0xF2D85A)); c.set(sx, 26, C8(0xF2D85A))
        // A few stars on the cone
        for (x, y) in [(16, 18), (23, 12), (19, 8), (25, 20)] { c.set(x, y, C8(0xFFFFFF).alpha(210)) }
    }

    /// A 14-inch CRT where the head should be (32×40 body canvas).
    private static func crtHead(_ c: PixelCanvas, _ face: C8, dir: Int, frame: Int, cast: Bool = false) {
        let casing = C8(0x5E5E68), dark = C8(0x34343C), screen = C8(0x0E2A26)
        let side = dir == 2
        let x0 = side ? 10 : 8, x1 = side ? 22 : 23
        c.line(13, 5, 9, 0, C8(0x8A8A94)); c.line(18, 5, 22, 0, C8(0x8A8A94))
        c.set(9, 0, C8(0xF05050)); c.set(22, 0, C8(0xF05050))
        c.rect(x0, 5, x1 - x0 + 1, 15, casing)
        c.hline(x0, x1, 5, casing.shade(1.25)); c.hline(x0, x1, 19, dark)
        if dir == 0 && cast {
            // broadcasting: colour bars and a test-card strip
            let bars: [UInt32] = [0xF0F0F0, 0xF0E040, 0x40E0E0, 0x40E040, 0xE040E0, 0xE04040, 0x4040E0]
            for (k, b) in bars.enumerated() { c.rect(10 + k * 11 / 7, 7, 2, 7, C8(b)) }
            c.rect(10, 14, 11, 2, C8(0x16161A)); c.hline(12, 18, 15, C8(0xF0F0F0))
            c.set(21, 17, C8(0xF05050)); c.set(19, 17, C8(0x9A9AA4)); c.hline(10, 16, 17, dark)
        } else if dir == 0 {
            c.rect(10, 7, 11, 9, screen)
            for y in stride(from: 8, through: 15, by: 2) { c.hline(10, 20, y, screen.shade(1.25)) }
            let blink = frame == 2
            for ex in [12, 17] {
                if blink { c.hline(ex, ex + 1, 10, face) } else { c.rect(ex, 9, 2, 2, face) }
            }
            c.hline(13, 17, 13, face); c.set(12, 12, face); c.set(18, 12, face)
            c.set(21, 17, C8(0xD8D040)); c.set(19, 17, C8(0x9A9AA4)); c.hline(10, 16, 17, dark)
        } else if side {
            c.rect(20, 7, 3, 9, screen); c.vline(22, 8, 14, cast ? C8(0xF0F0F0) : face.shade(0.8))
            if cast { c.set(21, 9, C8(0xF0E040)); c.set(21, 11, C8(0x40E0E0)); c.set(21, 13, C8(0xE040E0)) }
            for y in stride(from: 8, through: 16, by: 3) { c.hline(11, 18, y, dark) }
        } else {
            for y in stride(from: 8, through: 16, by: 2) { c.hline(11, 20, y, dark) }
            c.rect(14, 17, 4, 2, dark)
        }
    }

    /// A giant toadstool hat (40×60 canvas, body blitted at (4, 20)).
    private static func mushroomCap(_ c: PixelCanvas, _ cap: C8, dir: Int) {
        let lean = dir == 2 ? 2 : 0
        for y in 12...30 {
            let t = Float(30 - y) / 18
            let half = Int((17.5 * (1 - t * t).squareRoot()).rounded())
            if half > 0 { c.hline(20 - half + lean, 19 + half + lean, y, cap) }
        }
        c.hline(4 + lean, 35 + lean, 31, C8(0xE8D8B8)); c.hline(6 + lean, 33 + lean, 32, C8(0xD8C4A0))
        for x in stride(from: 7 + lean, through: 33 + lean, by: 3) { c.set(x, 32, C8(0xB8A27E)) }
        for (x, y, r) in [(12, 22, 2.2), (22, 17, 2.6), (29, 24, 1.8), (17, 27, 1.5), (30, 18, 1.2), (8, 27, 1.2)] as [(Int, Int, Float)] {
            c.disc(Float(x + lean), Float(y), r, C8(0xF4F0E6))
        }
        c.hline(14 + lean, 25 + lean, 13, cap.shade(1.3))
    }

    private static func staff(_ c: PixelCanvas, x: Int, gem: C8, cast: Bool = false) {
        let wood = C8(0x7A4E2A)
        let up = cast ? 3 : 0
        c.vline(x, 7 - up, 38 - up, wood); c.vline(x + 1, 7 - up, 38 - up, wood.shade(0.75))
        let g = cast ? gem.shade(1.5) : gem
        c.rect(x - 1, 2 - up, 4, 4, g)
        c.erase(x - 1, 2 - up); c.erase(x + 2, 2 - up); c.erase(x - 1, 5 - up); c.erase(x + 2, 5 - up)
        c.set(x, 3 - up, C8(0xFFFFFF)); c.rect(x - 1, 6 - up, 4, 1, wood.shade(1.2))
        if cast { c.set(x - 2, 3 - up, C8(0xFFFFFF)); c.set(x + 3, 3 - up, C8(0xFFFFFF)); c.set(x, 0, C8(0xFFFFFF)) }
    }

    // MARK: Cyborg (32×40), dir 0 down 1 up 2 right; frame 0..2

    static func borg(dir: Int, frame: Int) -> PixelCanvas {
        let c = PixelCanvas(32, 40)
        let shell = C8(0xA8B0BC), dark = C8(0x3C424C), joint = C8(0x5A616C)
        let side = dir == 2
        let bob = frame == 0 ? 0 : 1
        // tracks / legs
        if side {
            c.rect(10, 33, 13, 6, dark); c.hline(11, 21, 38, joint)
            for x in stride(from: 11 + frame, through: 21, by: 3) { c.set(x, 35, joint) }
        } else {
            c.rect(9, 32 + (frame == 1 ? 1 : 0), 5, 7, dark); c.rect(18, 32 + (frame == 2 ? 1 : 0), 5, 7, dark)
        }
        // chassis
        let bx = side ? 10 : 8, bw = side ? 13 : 16
        c.rect(bx, 15 + bob, bw, 18, shell)
        c.hline(bx, bx + bw - 1, 15 + bob, shell.shade(1.25))
        c.rect(bx + 2, 22 + bob, bw - 4, 2, dark)
        if dir == 0 { c.rect(13, 26 + bob, 6, 4, C8(0x2A3038)); c.set(14, 27 + bob, C8(0x6FF0A0)); c.set(16, 27 + bob, C8(0xF0D040)) }
        // arm cannon
        if side { c.rect(20, 22 + bob, 8, 4, joint); c.rect(27, 23 + bob, 2, 2, C8(0xFF5050)) }
        else { c.rect(4, 18 + bob, 4, 10, joint); c.rect(24, 18 + bob, 4, 10, joint); c.rect(25, 27 + bob, 2, 2, C8(0xFF5050)) }
        // head
        let hx = side ? 12 : 11
        c.rect(hx, 6 + bob, 10, 9, shell)
        c.erase(hx, 6 + bob); c.erase(hx + 9, 6 + bob)
        if dir != 1 {
            let ex = side ? 16 : 12
            c.rect(ex, 9 + bob, side ? 6 : 8, 2, C8(0xFF3030)); c.hline(ex, ex + 1, 9 + bob, C8(0xFFB0B0))
        }
        c.vline(hx + 5, 2 + bob, 5 + bob, dark); c.set(hx + 5, 2 + bob, C8(0xFF4040))
        c.autoShade(); c.outline(0.3)
        return c
    }

    // MARK: Drone (24×22)

    static func drone(frame: Int) -> PixelCanvas {
        let c = PixelCanvas(24, 22)
        let body = C8(0xC9A33A), dark = C8(0x5A5A60)
        c.vline(12, 0, 3, dark); c.set(12, 0, frame == 0 ? C8(0xFF4040) : C8(0x802020))
        c.rect(5, 4, 14, 11, body)
        c.erase(5, 4); c.erase(18, 4); c.erase(5, 14); c.erase(18, 14)
        c.hline(6, 17, 4, body.shade(1.25))
        c.rect(7, 7, 10, 4, C8(0x1C2A30))
        c.set(9, 8, C8(0x6FF0FF)); c.set(14, 8, C8(0x6FF0FF))
        c.rect(3, 8, 2, 4, dark); c.rect(19, 8, 2, 4, dark)
        c.rect(7, 15, 3, 2, dark); c.rect(14, 15, 3, 2, dark)
        let flame = frame == 0 ? C8(0x8FE8FF) : C8(0x4FA8FF)
        c.rect(8, 17, 1, 1 + frame, flame); c.rect(15, 17, 1, 1 + frame, flame)
        c.autoShade(); c.outline(0.3)
        return c
    }

    // MARK: Mech (48×56), dir 0 down 1 up 2 right; frame 0..2

    static func mech(dir: Int, frame: Int) -> PixelCanvas {
        let c = PixelCanvas(48, 56)
        let hull = C8(0xD8DCE2), trim = C8(0xB82828), dark = C8(0x3C4048), glass = C8(0x2C5C8C)
        let side = dir == 2
        // legs
        let l = frame == 1 ? 2 : 0, r = frame == 2 ? 2 : 0
        if side {
            c.rect(14, 36, 8, 14 - l, dark); c.rect(12, 50 - l, 12, 5, hull.shade(0.8))
            c.rect(24, 36, 8, 14 - r, dark.shade(1.2)); c.rect(23, 50 - r, 13, 5, hull.shade(0.9))
        } else {
            c.rect(11, 36, 9, 14 - l, dark); c.rect(9, 50 - l, 13, 5, hull.shade(0.85))
            c.rect(28, 36, 9, 14 - r, dark); c.rect(26, 50 - r, 13, 5, hull.shade(0.85))
        }
        // torso
        if side {
            c.rect(12, 12, 24, 25, hull)
            c.rect(12, 30, 24, 4, trim)
            c.rect(26, 15, 9, 9, glass); c.hline(27, 33, 16, C8(0x8CC8F0))
            c.rect(30, 24, 14, 5, dark); c.rect(42, 25, 4, 3, dark.shade(0.7))
        } else {
            c.rect(8, 12, 32, 25, hull)
            c.erase(8, 12); c.erase(39, 12)
            c.rect(8, 30, 32, 4, trim)
            if dir == 0 {
                c.rect(17, 15, 14, 9, glass); c.hline(18, 29, 16, C8(0x8CC8F0)); c.hline(18, 22, 17, C8(0x8CC8F0))
                c.rect(21, 26, 6, 3, C8(0xF2C230))
            } else {
                c.rect(14, 16, 20, 10, hull.shade(0.85)); c.rect(18, 18, 12, 2, dark)
            }
            // arms with guns
            c.rect(1, 16, 7, 18, hull.shade(0.9)); c.rect(40, 16, 7, 18, hull.shade(0.9))
            c.rect(2, 34, 5, 8, dark); c.rect(41, 34, 5, 8, dark)
            c.rect(1, 16, 7, 3, trim); c.rect(40, 16, 7, 3, trim)
        }
        c.hline(side ? 13 : 9, side ? 34 : 38, 12, hull.shade(1.2))
        c.autoShade(); c.outline(0.3)
        return c
    }

    // MARK: Shadow

    static func shadow(_ w: Int, _ h: Int) -> PixelCanvas {
        let c = PixelCanvas(w, h)
        c.ellipse(Float(w) / 2, Float(h) / 2, Float(w) / 2, Float(h) / 2, C8(0, 0, 0, 70))
        c.ellipse(Float(w) / 2, Float(h) / 2, Float(w) / 2 - 2, Float(h) / 2 - 1, C8(0, 0, 0, 40))
        return c
    }
}


extension Look {
    func with(_ f: (inout Look) -> Void) -> Look { var l = self; f(&l); return l }
}

extension PeopleArt {
    /// Slime, painted pale so it can be tinted. frame 0 rest, 1 squashed (about to hop), 2 stretched (airborne).
    static func slime(big: Bool, frame: Int) -> PixelCanvas {
        let W = big ? 24 : 16, H = big ? 22 : 15
        let c = PixelCanvas(W, H)
        let cx = Float(W) / 2
        let rx: Float = (big ? 10 : 6.5) * (frame == 1 ? 1.2 : (frame == 2 ? 0.82 : 1))
        let ry: Float = (big ? 8 : 5.5) * (frame == 1 ? 0.72 : (frame == 2 ? 1.25 : 1))
        let cy = Float(H) - ry - 1
        let body = C8(0xD8E8DC), dark = C8(0xA8BCAE), hi = C8(0xFFFFFF)
        c.ellipse(cx, cy, rx, ry, body)
        c.ellipse(cx, cy + ry * 0.45, rx * 0.9, ry * 0.5, dark)
        c.ellipse(cx - rx * 0.4, cy - ry * 0.45, rx * 0.25, ry * 0.2, hi)
        // a core floating inside, and two dot eyes
        c.ellipse(cx + rx * 0.1, cy + ry * 0.15, big ? 2.2 : 1.5, big ? 2.2 : 1.5, C8(0x7A8A80))
        let ey = Int(cy - ry * 0.05)
        c.set(Int(cx - rx * 0.35), ey, C8(0x1A1E1C)); c.set(Int(cx + rx * 0.35), ey, C8(0x1A1E1C))
        if big { c.set(Int(cx - rx * 0.35), ey + 1, C8(0x1A1E1C)); c.set(Int(cx + rx * 0.35), ey + 1, C8(0x1A1E1C)) }
        c.outline(0.45)
        return c
    }
}

extension PeopleArt {
    /// Space carp, facing right. frame 0 cruising, 1 tail flick.
    static func carp(frame: Int) -> PixelCanvas {
        let c = PixelCanvas(30, 20)
        let body = C8(0x8A4AB0), belly = C8(0xC89AE0), fin = C8(0x5A2A80)
        c.ellipse(15, 10, 10, 6, body)
        c.ellipse(16, 12, 7, 3, belly)
        // tail
        let t = frame == 0 ? 0 : 2
        c.line(5, 10, 1, 5 + t, fin); c.line(5, 10, 1, 15 - t, fin); c.line(4, 10, 1, 8 + t, fin); c.line(4, 10, 1, 12 - t, fin)
        // fins
        c.line(13, 4, 17, 2, fin); c.line(14, 4, 18, 3, fin); c.line(14, 16, 17, 18, fin)
        // big mouth with teeth
        c.rect(22, 9, 4, 3, C8(0x2A0A2A)); c.set(23, 9, C8(0xF4F4F4)); c.set(25, 9, C8(0xF4F4F4)); c.set(24, 11, C8(0xF4F4F4))
        c.disc(20, 7, 1.6, C8(0xF0E040)); c.set(20, 7, C8(0x1A1A1A))
        c.outline(0.4)
        return c
    }

    /// Giant spider (big) or spiderling, top-down. frame alternates leg pairs.
    static func spider(big: Bool, frame: Int) -> PixelCanvas {
        let W = big ? 30 : 18, H = big ? 24 : 15
        let c = PixelCanvas(W, H)
        let cx = Float(W) / 2, cy = Float(H) / 2 + 1
        let leg = C8(0x2A2A22), body = C8(0x3A4A22), mark = C8(0xB0D040)
        let s: Float = big ? 1 : 0.6
        for k in 0..<4 {
            let fy = cy - 4 * s + Float(k) * 3 * s
            let kick: Float = ((k + frame) % 2 == 0 ? 2 : -1) * s
            for side in [-1, 1] as [Float] {
                let kx = cx + side * 4 * s, ex = cx + side * 12 * s, ey = fy + kick + (Float(k) - 1.5) * 2 * s
                c.line(Int(kx), Int(fy), Int(cx + side * 9 * s), Int(fy - 3 * s), leg)
                c.line(Int(cx + side * 9 * s), Int(fy - 3 * s), Int(ex), Int(ey), leg)
            }
        }
        c.ellipse(cx, cy + 3 * s, 6 * s, 5 * s, body)
        c.ellipse(cx, cy - 3 * s, 4 * s, 3.4 * s, body.shade(0.8))
        if big { c.rect(Int(cx) - 1, Int(cy + 2), 3, 3, mark); c.set(Int(cx), Int(cy + 1), mark) }
        c.set(Int(cx - 1.5 * s), Int(cy - 4 * s), C8(0xE02020)); c.set(Int(cx + 1.5 * s), Int(cy - 4 * s), C8(0xE02020))
        c.outline(0.45)
        return c
    }

    /// A station mouse, facing right.
    static func mouse(frame: Int) -> PixelCanvas {
        let c = PixelCanvas(14, 9)
        c.ellipse(7, 5, 4.5, 2.6, C8(0x8A8A90))
        c.ellipse(11, 4.5, 2, 1.8, C8(0x9A9AA0))
        c.set(12, 4, C8(0x1A1A1A)); c.set(13, 5, C8(0xE8A0B0)); c.set(10, 2, C8(0xE8A0B0))
        c.line(2, 5, 0, frame == 0 ? 3 : 7, C8(0xC890A0))
        c.set(5, 8, C8(0x5A5A60)); c.set(9, 8, C8(0x5A5A60))
        c.outline(0.5)
        return c
    }

    /// Hivebot beacon: a squat transmitter pylon with a pulsing eye. frame 0/1 = eye dim/bright.
    static func beacon(frame: Int) -> PixelCanvas {
        let c = PixelCanvas(32, 42)
        let metal = C8(0x5A5E66), dark = C8(0x34363C), hot = frame == 0 ? C8(0xC0402A) : C8(0xFF7040)
        c.rect(6, 30, 20, 10, dark); c.rect(4, 36, 24, 5, metal.shade(0.8))
        c.rect(9, 12, 14, 20, metal); c.vline(9, 12, 31, metal.shade(1.25)); c.vline(22, 12, 31, metal.shade(0.7))
        for y in stride(from: 15, to: 30, by: 4) { c.hline(10, 21, y, dark) }
        c.ellipse(16, 18, 4, 4, C8(0x1A1A1E)); c.ellipse(16, 18, 2.6, 2.6, hot); c.set(15, 17, C8(0xFFE0C0))
        c.vline(16, 2, 11, C8(0x8A9098)); c.disc(16, 2, 1.8, hot)
        c.line(11, 11, 7, 5, C8(0x8A9098)); c.line(21, 11, 25, 5, C8(0x8A9098))
        c.outline(0.4)
        return c
    }
}

extension PeopleArt {
    /// Spectral owl familiar, facing right. frame 0 wings up, 1 wings down.
    /// The Owl Familiar: a cosmic owl, 36x28. Frames 0-2 flap (up, level, down), 3 is the stoop (wings folded, talons out).
    static func owl(frame: Int) -> PixelCanvas {
        let c = PixelCanvas(36, 28)
        let wingC = C8(0x2C2C5C), wingHi = C8(0x5858A0), tipC = C8(0x9A9AE0)
        let bodyC = C8(0x3A3A70), belly = C8(0x6A6AA8), face = C8(0xD0C8EC), rim = C8(0x8A80B8)
        let star = C8(0xFFF2B8)
        func tri(_ a: (Float, Float), _ b: (Float, Float), _ d: (Float, Float), _ col: C8) {
            let minX = Int(min(a.0, b.0, d.0)), maxX = Int(max(a.0, b.0, d.0)) + 1
            let minY = Int(min(a.1, b.1, d.1)), maxY = Int(max(a.1, b.1, d.1)) + 1
            func side(_ p: (Float, Float), _ q: (Float, Float), _ r: (Float, Float)) -> Float { (p.0 - r.0) * (q.1 - r.1) - (q.0 - r.0) * (p.1 - r.1) }
            for y in minY...maxY { for x in minX...maxX {
                let pt = (Float(x) + 0.5, Float(y) + 0.5)
                let d1 = side(pt, a, b), d2 = side(pt, b, d), d3 = side(pt, d, a)
                let neg = d1 < 0 || d2 < 0 || d3 < 0, pos = d1 > 0 || d2 > 0 || d3 > 0
                if !(neg && pos) { c.set(x, y, col) }
            } }
        }
        // (tip, trailing edge) for the left wing; the right wing mirrors it
        let shapes: [((Float, Float), (Float, Float))] = [((2, 1), (6, 12)), ((0, 9), (5, 17)), ((3, 22), (10, 21)), ((11, 0), (13, 7))]
        let (tip, trail) = shapes[min(frame, 3)]
        for mirror in [false, true] {
            func m(_ p: (Float, Float)) -> (Float, Float) { mirror ? (36 - p.0, p.1) : p }
            let sTop = m((13, 10)), sBot = m((14, 17)), t = m(tip), tr = m(trail)
            tri(sTop, t, tr, wingC); tri(sTop, tr, sBot, wingC)
            // primaries: lighter feather lines fanning from the shoulder
            for k in 0..<4 {
                let f = Float(k) / 3
                let e = (t.0 + (tr.0 - t.0) * f, t.1 + (tr.1 - t.1) * f)
                c.line(Int(sTop.0), Int(sTop.1 + 2), Int(e.0), Int(e.1), wingHi)
                c.set(Int(e.0), Int(e.1), tipC)
            }
            c.line(Int(sTop.0), Int(sTop.1), Int(t.0), Int(t.1), tipC)
        }
        // body, belly chevrons, face disc
        c.ellipse(18, 15, 6, 8, bodyC)
        c.ellipse(18, 17, 4, 5.5, belly)
        for y in stride(from: 14, through: 21, by: 3) { c.set(16, y, bodyC); c.set(17, y + 1, bodyC); c.set(19, y + 1, bodyC); c.set(20, y, bodyC) }
        c.ellipse(18, 10, 5.5, 4.5, rim)
        c.ellipse(18, 10, 4.5, 3.6, face)
        // ear tufts
        c.line(14, 7, 12, 3, bodyC); c.line(15, 7, 13, 3, bodyC); c.set(12, 2, tipC)
        c.line(22, 7, 24, 3, bodyC); c.line(21, 7, 23, 3, bodyC); c.set(24, 2, tipC)
        // big amber eyes (narrowed into a glare while stooping)
        for ex in [15.5, 20.5] as [Float] {
            if frame == 3 {
                c.hline(Int(ex) - 1, Int(ex) + 1, 10, C8(0xFFB020)); c.set(Int(ex), 10, C8(0xFFFFFF))
            } else {
                c.disc(ex, 10, 2.1, C8(0xFFB830)); c.disc(ex, 10, 1.0, C8(0x140C10)); c.set(Int(ex) - 1, 9, C8(0xFFFFFF))
            }
        }
        c.set(18, 12, C8(0xE8A030)); c.set(18, 13, C8(0xA86A18))
        // talons (stretched out on the stoop)
        let ty = frame == 3 ? 25 : 23
        for tx in [16, 20] { c.set(tx, ty, C8(0xE8B040)); c.set(tx - 1, ty + 1, C8(0xE8B040)); c.set(tx + 1, ty + 1, C8(0xE8B040)) }
        // a few stars in the plumage
        for (x, y) in [(8, 9), (27, 12), (16, 19), (21, 16), (6, 14), (30, 7), (19, 22)] where c.get(x, y).a > 0 { c.set(x, y, star) }
        c.outline(0.3)
        return c
    }

    /// A loose grimoire page.
    static func page() -> PixelCanvas {
        let c = PixelCanvas(10, 12)
        c.rect(1, 1, 8, 10, C8(0xF4EEDA)); c.vline(8, 1, 10, C8(0xD8CCAE))
        for y in stride(from: 3, through: 9, by: 2) { c.hline(2, 6 + (y % 3 == 0 ? 0 : -1), y, C8(0x8A7A5A)) }
        c.set(6, 3, C8(0xC04040))
        c.outline(0.5)
        return c
    }
}


extension PeopleArt {
    fileprivate static func k(_ c: C8, _ n: Int) -> C8 { n % 3 == 0 ? C8(0xF060C0) : c }

    /// Heads for the stranger wizards (drawn over the normal head, canvas 32x40).
    /// Sir Slowington's spiral shell, painted before the body (and over it from behind).
    static func snailShell(_ c: PixelCanvas, dir: Int) {
        let sh = C8(0xC88A48), sp = C8(0x8A5A2A), hi = C8(0xE8B070)
        let cx: Float = dir == 2 ? 11 : 16, cy: Float = 24
        let r: Float = dir == 1 ? 9 : 8
        c.disc(cx, cy, r, sh)
        var a: Float = 0, rr: Float = 1
        while rr < r - 1 { c.set(Int(cx + cos(a) * rr), Int(cy + sin(a) * rr), sp); a += 0.3; rr += 0.17 }
        c.disc(cx - r * 0.4, cy - r * 0.45, 1.8, hi)
    }

    static func specialHead(_ c: PixelCanvas, _ L: Look, dir: Int, frame: Int, cast: Bool = false) {
        let side = dir == 2
        switch L.special {
        case 1:
            // a small sun: corona, bright disc, white-hot eyes
            let flick = frame % 2
            for kk in 0..<12 {
                let a = Float(kk) * 0.5236 + Float(flick) * 0.26
                c.line(16, 14, Int(16 + cos(a) * (8.5 + Float(kk % 2))), Int(14 + sin(a) * (8.5 + Float(kk % 2))), C8(0xF06A1A))
            }
            c.disc(16, 14, 6.6, C8(0xFFA020)); c.disc(16, 14, 5.2, C8(0xFFD040)); c.disc(15, 13, 2.6, C8(0xFFF4C0))
            if dir == 0 { for ex in [13, 18] { c.rect(ex, 13, 2, 2, C8(0xFFFFFF)) }; c.hline(14, 17, 17, C8(0xD86A10)) }
            if side { c.rect(18, 13, 2, 2, C8(0xFFFFFF)) }
        case 2:
            // cat face with ears and whiskers, inside a glass bowl
            let fur = L.skin, light = C8(0xF8E0C0)
            c.rect(11, 10, 10, 9, fur)
            c.spans(6, 10, fur) { y in (11, 11 + (y - 6) / 2 + 1) }; c.spans(6, 10, fur) { y in (20 - (y - 6) / 2 - 1, 20) }
            c.set(12, 8, C8(0xF0A0A8)); c.set(19, 8, C8(0xF0A0A8))
            for y in [11, 13] { c.hline(12, 19, y, fur.shade(0.8)) }
            if dir == 0 {
                c.rect(13, 14, 6, 4, light)
                for ex in [13, 18] { c.rect(ex, 13, 2, 2, C8(0x70E060)); c.set(ex + (ex == 13 ? 1 : 0), 13, C8(0x101010)) }
                c.set(15, 16, C8(0xE07080)); c.set(16, 16, C8(0xE07080))
                c.line(8, 15, 12, 16, C8(0xF4F4F4)); c.line(8, 17, 12, 17, C8(0xF4F4F4)); c.line(19, 16, 23, 15, C8(0xF4F4F4)); c.line(19, 17, 23, 17, C8(0xF4F4F4))
            } else if side {
                c.rect(18, 14, 4, 4, light); c.rect(18, 13, 2, 2, C8(0x70E060)); c.line(20, 16, 24, 15, C8(0xF4F4F4))
            }
            // fishbowl helmet
            let glass = C8(0xBFE8FF, a: 120)
            for a in stride(from: Float(0), to: 6.283, by: 0.08) { c.set(Int(16 + cos(a) * 9.5), Int(13 + sin(a) * 9), glass) }
            c.line(10, 8, 12, 6, C8(0xFFFFFF, a: 200)); c.set(11, 9, C8(0xFFFFFF, a: 200))
            c.hline(8, 23, 21, C8(0x8A8E98)); c.hline(9, 22, 22, C8(0x6A6E78))
        case 3:
            // Glorp, slime person: a domed goo head, big eyes, a nucleus in the chest, melting into a puddle
            let goo = L.skin, gooD = C8(0x2E8A52), gooL = C8(0xA8F8C0, a: 230)
            for y in 6...19 { for x in 9...22 {
                let dx = (Float(x) - 15.5) / 6.6, dy = (Float(y) - 13) / 7
                if dx * dx + dy * dy <= 1 { c.set(x, y, goo) }
            } }
            c.set(12, 9, gooL); c.set(12, 10, gooL); c.set(13, 8, gooL)
            c.hline(8, 23, 39, goo); c.hline(9, 22, 38, goo)
            for (x, l) in [(10, 2), (21, 3), (13, 1)] { c.vline(x, 31, 31 + l, goo) }
            if dir == 0 {
                for ex in [11, 18] { c.rect(ex, 11, 3, 3, C8(0xF4FFF4)); c.set(ex + 1, 12, C8(0x101010)) }
                c.hline(14, 17, 17, gooD); c.set(13, 16, gooD); c.set(18, 16, gooD)
                c.disc(15, 26, 1.6, C8(0xF0F080, a: 230)); c.set(15, 25, C8(0xFFFFE0))
                // satchel on a strap
                c.line(11, 21, 19, 28, C8(0x6A4A2A)); c.rect(18, 28, 4, 3, C8(0x8A6038)); c.hline(18, 21, 28, C8(0xA87A48))
            } else if side {
                c.rect(18, 11, 3, 3, C8(0xF4FFF4)); c.set(20, 12, C8(0x101010)); c.disc(15, 26, 1.4, C8(0xF0F080, a: 230))
            }
            // knitted scarf, one end dangling
            let s1 = C8(0xE8743A), s2 = C8(0xF4E0B0)
            for x in 10...21 { c.set(x, 19, x % 2 == 0 ? s1 : s2); c.set(x, 20, x % 2 == 0 ? s2 : s1) }
            if dir != 1 { for y in 21...27 { c.set(side ? 12 : 13, y, y % 2 == 0 ? s1 : s2); c.set(side ? 13 : 14, y, y % 2 == 0 ? s2 : s1) } }
            // a floppy hat that has given up standing
            let hat = C8(0x5A3A9A)
            c.hline(9, 22, 7, hat); c.hline(10, 21, 6, hat)
            c.rect(12, 3, 7, 3, hat); c.rect(16, 1, 4, 3, hat); c.rect(19, 2, 3, 2, hat.shade(0.85))
            c.set(22, 4, C8(0xF0D040)); c.hline(12, 18, 5, C8(0xF0D040))
        case 4:
            // Pharaoh Microwave: bandaged face, tinfoil nemes, green eyes, a gold cobra
            let foil = C8(0xC8CCD6), foilD = C8(0x8E949E), wrapD = L.skin.shade(0.8)
            for y in 9...19 { for x in 11...20 where (x + y * 2) % 5 == 0 && c.get(x, y) == L.skin { c.set(x, y, wrapD) } }
            if let robe = L.robe { for y in 20...38 { for x in 6...25 where (x + y) % 4 == 0 && c.get(x, y) == robe { c.set(x, y, robe.shade(0.84)) } } }
            if dir == 1 {
                c.rect(10, 6, 12, 15, foil)
                for y in stride(from: 7, to: 21, by: 2) { c.hline(10, 21, y, foilD) }
                break
            }
            c.rect(10, 6, 12, 4, foil); c.hline(11, 20, 5, foil)
            for x in stride(from: 10, to: 22, by: 2) { c.vline(x, 6, 9, foilD) }
            if side {
                c.rect(11, 10, 4, 11, foil); for y in stride(from: 11, to: 21, by: 2) { c.hline(11, 14, y, foilD) }
                c.rect(18, 13, 2, 1, C8(0x60FF80))
            } else {
                c.rect(8, 10, 3, 12, foil); c.rect(21, 10, 3, 12, foil)
                for y in stride(from: 11, to: 22, by: 2) { c.hline(8, 10, y, foilD); c.hline(21, 23, y, foilD) }
                if dir == 0 { c.rect(13, 13, 2, 1, C8(0x60FF80)); c.rect(17, 13, 2, 1, C8(0x60FF80)); c.hline(14, 17, 17, wrapD) }
            }
            c.set(16, 4, C8(0xE0B040)); c.set(16, 3, C8(0xE0B040)); c.set(17, 3, C8(0xF0D060))
            // a broad gold-and-lapis collar, a gold belt and a striped apron
            let gold = C8(0xE0B040), lapis = C8(0x2A5AB8), tq = C8(0x40B8B0)
            let (x0, x1) = side ? (12, 19) : (10, 21)
            c.hline(x0 + 2, x1 - 2, 19, gold); c.hline(x0, x1, 20, lapis); c.hline(x0, x1, 21, gold); c.hline(x0 + 1, x1 - 1, 22, tq)
            for x in stride(from: x0 + 1, through: x1 - 1, by: 2) { c.set(x, 23, gold) }
            c.hline(x0, x1, 28, gold)
            if dir == 0 { for y in 29...36 { c.hline(14, 17, y, y % 2 == 0 ? gold : lapis) } }
        case 5:
            // a brass pocket watch: case, white dial, hands, a winding crown on top
            c.disc(16, 14, 6.8, C8(0xB88A30)); c.disc(16, 14, 5.8, C8(0xE0B848))
            if dir == 1 {
                c.disc(16, 14, 4.6, C8(0xC89A3A)); c.ring(16, 14, 3, 0.6, C8(0xE8C860))
            } else {
                c.disc(side ? 17 : 16, 14, 4.8, C8(0xF6F0E0))
                for kk in 0..<4 { let a = Float(kk) * 1.5708; c.set(Int(16.5 + cos(a) * 3.8), Int(14.5 + sin(a) * 3.8), C8(0x6A5A40)) }
                let tick = frame % 3
                c.line(16, 14, 16, 11, C8(0x2A2A30)); c.line(16, 14, 18 + (tick == 1 ? 1 : 0), 16, C8(0x2A2A30)); c.set(16, 14, C8(0xC03030))
            }
            c.rect(15, 6, 3, 2, C8(0xC89A3A)); c.set(16, 5, C8(0xE8C860))
        case 6:
            // Sir Slowington: a slug foot instead of legs, a heraldic tabard, eyes on stalks, a very small crown
            if dir == 1 { snailShell(c, dir: 1) }
            let foot = L.skin, footD = L.skin.shade(0.78), footL = L.skin.shade(1.15)
            for y in 35...39 { for x in 8...23 where !(dir == 1 && x >= 24) { c.erase(x, y) } }
            if side {
                c.rect(12, 34, 9, 5, foot); c.spans(36, 39, foot) { y in (6 + (39 - y), 21) }
                c.hline(6, 21, 39, footD); c.hline(13, 20, 35, footL)
            } else {
                c.spans(35, 39, foot) { y in (11 - (y - 35) / 2, 20 + (y - 35) / 2) }
                c.hline(9, 22, 39, footD); c.vline(12, 36, 38, footL)
            }
            if dir == 0 {
                // the house crest: a gold spiral on the tabard
                c.ring(15.5, 25, 2.4, 0.6, C8(0xE0B848)); c.set(16, 25, C8(0xE0B848)); c.set(15, 24, C8(0xE0B848))
            }
            c.rect(10, 20, 2, 1, C8(0xE0B848)); c.rect(20, 20, 2, 1, C8(0xE0B848))
            let stalk = L.skin.shade(0.85)
            let tips = side ? [(19, 3)] : [(12, 3), (19, 3)]
            for (tx, ty) in tips {
                c.line(tx < 16 ? 14 : 17, 10, tx, ty + 1, stalk)
                c.disc(Float(tx), Float(ty), 1.6, C8(0xF4F4EC))
                if dir != 1 { c.set(tx + (side ? 1 : 0), ty, C8(0x1A1A1E)) }
            }
            c.rect(14, 6, 4, 2, C8(0xE0B848)); c.set(14, 5, C8(0xE0B848)); c.set(16, 5, C8(0xE0B848)); c.set(17, 5, C8(0xE0B848)); c.set(15, 7, C8(0xD03A3A))
            if dir == 0 { c.hline(14, 17, 16, L.skin.shade(0.6)); c.set(13, 15, L.skin.shade(0.6)); c.set(18, 15, L.skin.shade(0.6)) }
        case 7:
            // a cardboard box over the head, eyes glinting in the handle hole
            c.shaded(9, 6, 14, 13, C8(0xB88A56))
            c.rect(9, 6, 14, 2, C8(0xD8AA70)); c.line(9, 6, 7, 3, C8(0xD0A26A)); c.line(22, 6, 24, 3, C8(0xD0A26A))
            if dir == 0 {
                c.rect(12, 11, 8, 3, C8(0x140E0A))
                let blink = frame == 2
                if !blink { c.set(13, 12, C8(0xFFF080)); c.set(18, 12, C8(0xFFF080)) }
                c.rect(17, 15, 4, 2, C8(0xE8E0D0)); c.set(11, 16, C8(0x5A4030))
            } else if side {
                c.rect(17, 11, 5, 3, C8(0x140E0A)); c.set(20, 12, C8(0xFFF080))
            } else {
                c.vline(16, 6, 18, C8(0x8A6036)); c.hline(10, 21, 12, C8(0xA07A48))
            }
        case 8:
            // a lighthouse lantern: black cap, glass room with the lamp, a gallery rail
            c.rect(11, 3, 10, 2, C8(0x1E1E24)); c.spans(1, 3, C8(0x1E1E24)) { y in (16 - (y - 1) * 2, 16 + (y - 1) * 2) }
            c.rect(11, 5, 10, 8, C8(0x3A3A44))
            c.rect(12, 6, 8, 6, C8(0xFFF4B0)); c.rect(14, 7, 4, 4, C8(0xFFFFFF))
            c.vline(14, 6, 11, C8(0x3A3A44)); c.vline(18, 6, 11, C8(0x3A3A44))
            c.hline(9, 22, 13, C8(0x2A2A30)); c.hline(9, 22, 14, C8(0x5A5A64))
            c.rect(11, 15, 10, 4, C8(0xF4F4F4)); c.hline(11, 20, 17, C8(0xC8302E))
            if dir == 0 { c.rect(13, 16, 2, 1, C8(0x2A2A30)); c.rect(17, 16, 2, 1, C8(0x2A2A30)) }
        case 9:
            // a green celluloid eyeshade with a comb-over beneath
            c.rect(9, 8, 14, 2, C8(0x2A8A4A)); c.hline(10, 21, 8, C8(0x4AC070))
            if dir == 0 { c.rect(10, 10, 12, 1, C8(0x1A5A30)) } else if side { c.rect(18, 9, 6, 2, C8(0x2A8A4A)) }
            c.hline(12, 19, 7, L.hair); c.set(13, 6, L.hair)
        case 10:
            // The Twins: two gnomes in one long wizard coat. Red-hat is on top; Blue-hat peeks out of the coat front.
            // When they cast they swap (the argument is about who gets to be the top).
            for y in 0..<40 { for x in 0..<32 { c.erase(x, y) } }
            let coat = C8(0x4A3A8A), coatD = C8(0x34285E), coatL = C8(0x6A58B0), trim = C8(0xE0B848)
            let skin = L.skin, skinD = skin.shade(0.82), nose = C8(0xD8645A)
            let beard = C8(0xF2EEE6), beardD = C8(0xC8C2B8)
            let red = C8(0xC83A34), blue = C8(0x3A62C8)
            let topHat = cast ? blue : red, peekHat = cast ? red : blue
            let sway = frame == 1 ? -1 : (frame == 2 ? 1 : 0)        // the top gnome wobbles: nobody's steering
            let step = frame
            // two pairs of tiny boots under the hem (only the bottom gnome's show)
            if dir != 1 || true {
                let lx = side ? 13 : 11, rx = side ? 17 : 18
                if step != 1 { c.rect(lx, 38, 4, 2, L.shoes); c.set(lx - (side ? 0 : 1), 39, L.shoes) }
                else { c.rect(lx, 37, 4, 2, L.shoes) }
                if step != 2 { c.rect(rx, 38, 4, 2, L.shoes); c.set(rx + 4, 39, L.shoes) }
                else { c.rect(rx, 37, 4, 2, L.shoes) }
            }
            // the coat: too long, too wide at the bottom, lumpy where the lower gnome's head is
            if side {
                c.spans(17, 37, coat) { y in let t = y - 17; return (11 - t / 6, 20 + t / 5) }
                c.hline(9, 24, 37, trim); c.hline(10, 23, 36, coatD)
                c.vline(20 + 2, 22, 34, coatD)
                // a sleeve flapping behind
                c.spans(19, 29, coatD) { y in (9 - (y - 19) / 4, 12) }
            } else {
                c.spans(17, 37, coat) { y in let t = y - 17; return (10 - t / 4, 21 + t / 4) }
                c.disc(15.5, 28, 5.5, coat)              // the lump
                c.hline(5, 26, 37, trim); c.hline(6, 25, 36, coatD)
                for (sx, sy) in [(9, 22), (22, 30), (8, 33), (23, 24), (11, 35)] { c.set(sx, sy, trim) }
                // empty, flapping sleeves: far too long for anyone in there
                c.spans(18, 30, coat) { y in (5 + (y - 18) / 5, 10) }
                c.spans(18, 30, coat) { y in (21, 26 - (y - 18) / 5) }
                c.hline(6, 10, 30, trim); c.hline(21, 25, 30, trim)
                c.set(7, 31, skin); c.set(23, 31, skin)  // tiny hands barely reach the cuffs
            }
            // the collar
            if !side { c.rect(11, 16, 10, 2, coatL); c.set(10, 17, coatL); c.set(21, 17, coatL) } else { c.rect(13, 16, 7, 2, coatL) }

            if dir == 1 {
                // from behind: the top hat and a beard edge; the lower gnome's hat pokes out under the hem
                let hx = 15 + sway
                c.spans(0, 11, topHat) { y in (hx + 1 - y / 2, hx + y / 2) }
                c.rect(hx - 5, 10, 12, 2, topHat.shade(0.8))
                c.rect(hx - 4, 11, 9, 6, beard); c.erase(hx - 4, 16); c.erase(hx + 4, 16)
                for y in 12...15 { c.set(hx - 2 + (y % 2), y, beardD); c.set(hx + 2 - (y % 2), y, beardD) }
                c.set(hx - 5, 13, skin); c.set(hx + 5, 13, skin)          // ears
                c.vline(15, 18, 36, coatD); c.vline(16, 18, 36, coatD)
                c.spans(32, 37, peekHat) { y in (24 - (37 - y) / 2, 24 + (37 - y) / 3) }
                break
            }
            // the top gnome: round face, huge beard over the collar, a tall floppy hat
            let hx = (side ? 16 : 15) + sway
            c.rect(hx - 4, 9, 9, 7, skin)
            c.erase(hx - 4, 9); c.erase(hx + 4, 9)
            c.spans(13, 23, beard) { y in let t = y - 13; return (hx - 4 + t / 3, hx + 4 - t / 3) }
            for y in stride(from: 15, through: 22, by: 2) { c.set(hx - 1 + (y % 4 == 1 ? 1 : 0), y, beardD) }
            if side {
                c.set(hx + 2, 11, C8(0x1A1A1E)); c.rect(hx + 4, 12, 2, 2, nose)
            } else {
                // both eyes glaring down at the peeking twin
                c.set(hx - 2, 12, C8(0x1A1A1E)); c.set(hx + 2, 12, C8(0x1A1A1E))
                c.hline(hx - 3, hx - 1, 10, beardD); c.hline(hx + 1, hx + 3, 10, beardD)   // cross brows
                c.rect(hx, 12, 2, 2, nose)
                c.set(hx - 4, 13, skinD); c.set(hx + 4, 13, skinD)
            }
            // tall floppy hat that leans with the wobble
            c.rect(hx - 5, 8, 11, 2, topHat.shade(0.8))
            c.spans(0, 8, topHat) { y in (hx - 4 + (8 - y) / 2 + (y < 3 ? sway + 1 : 0), hx + 4 - (8 - y) / 2 + (y < 3 ? sway + 1 : 0)) }
            c.hline(hx - 4, hx + 4, 7, topHat.shade(1.2))
            if side { break }

            // the lower gnome, peering out between the coat buttons, hat squashed against the top one's back
            let px = 15, py = 25
            c.rect(px - 3, py - 1, 7, 8, coatD.shade(0.6))              // the gap in the coat
            c.spans(py - 3, py, peekHat) { y in (px - 2 + (py - y) / 2, px + 2 - (py - y) / 2) }
            c.rect(px - 2, py, 5, 3, skin)
            c.set(px - 1, py + 1, C8(0x1A1A1E)); c.set(px + 1, py + 1, C8(0x1A1A1E))
            c.set(px, py + 2, nose)
            c.rect(px - 2, py + 3, 5, 3, beard); c.set(px, py + 5, beardD)
            // ...and a fist coming out of the gap, yanking the top gnome's beard
            if frame != 0 || cast {
                c.line(px + 3, py + 1, hx + 2, 21, skin)
                c.rect(hx + 1, 20, 2, 2, skin)
            }
            for by in [19, 22, 33] { c.set(16, by, trim) }
            // the staff they share, held by whoever has a free hand
            let sx = cast ? 26 : 25
            c.vline(sx, 12, 36, C8(0x6A4A2A)); c.vline(sx + 1, 13, 35, C8(0x8A6A3A))
            c.disc(Float(sx) + 0.5, 10.5, 2.2, cast ? C8(0x6A9AF0) : C8(0xF06A5A))
            c.set(sx, 9, C8(0xFFFFFF))
        case 12:
            // Ignatius Vent: a plasma man in an envirosuit. Glass dome, a purple skull behind it, an air tank, and a leak.
            let panel = C8(0x5A2A4A), rim = C8(0x4E4652)
            let bone = L.skin, eye = C8(0xFF70B0)
            let flick = frame % 2
            // suit panels: a violet stripe down the chest and a tank on the back
            if dir != 1 {
                if !side { c.rect(15, 21, 2, 9, panel); c.rect(11, 22, 2, 2, C8(0xE03050)) }   // a little warning light
                else { c.rect(13, 21, 2, 8, panel) }
            } else {
                c.rect(12, 20, 8, 10, C8(0x3E3A44)); c.rect(13, 21, 6, 8, C8(0x5A5460)); c.hline(12, 19, 24, panel)
                c.rect(14, 18, 4, 2, rim)
            }
            if side { c.rect(9, 21, 3, 8, C8(0x3E3A44)); c.vline(9, 21, 28, C8(0x2A262E)) }     // tank, side-on
            // the helmet: a welded iron box, rivets, one small porthole. Not equipment; a sentence.
            for y in 1...20 { for x in 6...25 { c.erase(x, y) } }
            let iron = C8(0x4A4448), ironD = C8(0x2E2A2E), ironL = C8(0x6A6268), rust = C8(0x7A4A30)
            let bx0 = side ? 10 : 9, bx1 = side ? 22 : 22
            c.rect(bx0, 3, bx1 - bx0 + 1, 16, iron)
            c.hline(bx0, bx1, 3, ironL); c.vline(bx0, 3, 18, ironL.shade(0.9)); c.vline(bx1, 3, 18, ironD)
            c.hline(bx0, bx1, 18, ironD)
            c.hline(bx0 - 1, bx1 + 1, 19, ironD); c.hline(bx0 - 1, bx1 + 1, 20, iron)       // the neck flange
            for x in stride(from: bx0 + 1, through: bx1 - 1, by: 3) { c.set(x, 4, ironD); c.set(x, 17, ironD) }   // rivets
            c.vline(bx0 + 2, 6, 15, ironD); c.vline(bx1 - 2, 6, 15, ironD)                    // weld seams
            c.set(bx0 + 1, 9, rust); c.set(bx0 + 1, 10, rust); c.set(bx1 - 1, 13, rust); c.set(bx0 + 4, 16, rust)
            if dir == 1 {
                // a vent grille on the back and the hose down to the tank
                for y in stride(from: 7, through: 13, by: 2) { c.hline(13, 18, y, ironD) }
                c.line(20, 19, 18, 21, C8(0x1E1A1E)); c.line(21, 19, 19, 21, C8(0x1E1A1E))
            } else {
                // the porthole: thick frame, sooty glass, the cursed skull behind it
                let px0 = side ? 16 : 12, px1 = side ? 21 : 19
                c.rect(px0 - 1, 6, px1 - px0 + 3, 10, ironD)
                c.rect(px0, 7, px1 - px0 + 1, 8, C8(0x1C1420))
                let sx = side ? 19 : 15
                c.rect(sx - 2, 8, 5, 5, bone.shade(0.8)); c.rect(sx - 1, 13, 3, 2, bone.shade(0.7))
                if side {
                    c.set(sx + 1, 10, eye); c.set(sx + 2, 10, eye.shade(0.7))
                } else {
                    c.set(sx - 1, 10, eye); c.set(sx + 1, 10, eye)
                    c.set(sx, 12, C8(0x1C1420)); c.hline(sx - 1, sx + 1, 14, C8(0x3A1E3A))
                }
                c.set(px0, 7, C8(0x8A7A90)); c.set(px0 + 1, 7, C8(0x5A4A60))           // a dull glint
                c.line(px0 + 3, 8, px0 + 5, 11, C8(0x8A7A90, a: 140))                   // a crack in the glass
                for (x, y) in [(px0 - 1, 6), (px1 + 1, 6), (px0 - 1, 15), (px1 + 1, 15)] { c.set(x, y, ironL) }   // bolts
                // the hose from the jaw to the tank, held on with tape
                let hx0 = side ? 10 : 9
                c.line(hx0, 16, hx0 - 2, 22, C8(0x1E1A1E)); c.line(hx0 + 1, 16, hx0 - 1, 22, C8(0x2A252A))
                c.set(hx0 - 1, 19, C8(0x8A7A5A)); c.set(hx0, 19, C8(0x8A7A5A))
            }
            // smoke curling up from the seams: it always smells like burning in there
            let smoke = C8(0x6A6070, a: 120)
            c.set(bx1 - 3, 1 + flick, smoke); c.set(bx1 - 2, 0 + flick, smoke); c.set(bx1 - 4, 2, smoke)
            // the leak: a tear at the shoulder with plasma flame licking out of it
            let lx = side ? 12 : 20, ly = 22
            c.set(lx, ly, C8(0x2A1A3A)); c.set(lx + 1, ly + 1, C8(0x2A1A3A))
            let fl = [C8(0xFFD0E0), C8(0xFF5A9A), C8(0xC02A6A)]
            c.vline(lx + 1, ly - 3 - flick, ly - 1, fl[1]); c.vline(lx + 2, ly - 2 + flick, ly, fl[2]); c.set(lx + 1, ly - 1, fl[0])
            if flick == 1 { c.set(lx, ly - 2, fl[1]) }
            if dir != 1 {
                // duct-tape patches and scorch on the suit, and a second leak at the knee
                if !side { c.rect(17, 26, 3, 2, C8(0x8A7A5A)); c.set(18, 25, C8(0x8A7A5A)); c.set(12, 28, C8(0x1A161C)); c.set(13, 27, C8(0x1A161C)) }
                let kx = side ? 15 : 12
                c.set(kx, 33, fl[2]); c.set(kx, 32 - flick, fl[1]); c.set(kx + 1, 31 + flick, fl[0])
            }
        case 13:
            // Mortimer Mulch: a walking tree. Bark face, a crown of leaves and blossoms, toadstools sprouting from him.
            let bark = L.skin, barkD = bark.shade(0.72), barkL = bark.shade(1.2)
            let leaf = L.hair, leafD = leaf.shade(0.7), leafL = leaf.shade(1.3)
            let bloom = C8(0xF0A8C8), bloomC = C8(0xF8E070)
            for y in 0...19 { for x in 6...25 { c.erase(x, y) } }
            // the trunk of a head: knotted bark with grain lines
            c.rect(11, 9, 10, 10, bark)
            c.erase(11, 9); c.erase(20, 9)
            for x in [12, 15, 18] { c.vline(x, 10, 18, barkD) }
            c.vline(13, 12, 17, barkL); c.vline(19, 11, 16, barkL)
            // twig antlers through the canopy
            c.line(12, 8, 8, 2, barkD); c.line(9, 4, 7, 3, barkD)
            c.line(19, 8, 23, 2, barkD); c.line(22, 4, 24, 3, barkD)
            // the leafy crown: lumpy clusters, lighter on top
            let clusters: [(Float, Float, Float)] = [(16, 5.5, 5.2), (11, 7, 3.8), (21, 7, 3.8), (13, 3.5, 3.2), (19, 3.5, 3.2), (8.5, 10, 2.6), (23.5, 10, 2.6)]
            for (x, y, r) in clusters { c.disc(x, y, r, leafD) }
            for (x, y, r) in clusters { c.disc(x - 0.6, y - 0.8, r * 0.72, leaf) }
            for (x, y, _) in clusters { c.set(Int(x) - 1, Int(y) - 2, leafL) }
            // blossoms tucked in the leaves
            for (x, y) in [(10, 6), (17, 2), (22, 8), (14, 8)] { c.set(x, y, bloom); c.set(x + 1, y, bloom); c.set(x, y + 1, bloom); c.set(x + 1, y + 1, bloomC) }
            if dir != 1 {
                // glowing sap-green eyes in hollows, a knothole mouth, mossy beard
                if side {
                    c.rect(18, 12, 2, 2, C8(0x2A1E12)); c.set(19, 12, C8(0xB8F070))
                    c.set(20, 16, C8(0x2A1E12))
                } else {
                    c.rect(12, 12, 3, 3, C8(0x2A1E12)); c.rect(17, 12, 3, 3, C8(0x2A1E12))
                    c.rect(13, 13, 2, 1, C8(0xD0FF80)); c.rect(17, 13, 2, 1, C8(0xD0FF80))
                    c.hline(12, 14, 11, barkL); c.hline(17, 19, 11, barkL)
                    c.rect(15, 16, 2, 1, C8(0x2A1E12))
                }
                for (x, y) in [(12, 18), (14, 19), (17, 19), (19, 18), (13, 20), (18, 20)] { c.set(x, y, L.trim ?? leaf) }
            }
            // little toadstools growing on the shoulders (he's still Mulch)
            let cap = C8(0xC8402E)
            for (mx, my) in (side ? [(11, 21)] : [(9, 21), (22, 22)]) {
                c.vline(mx, my, my + 1, C8(0xE8E2C8)); c.hline(mx - 1, mx + 1, my - 1, cap); c.set(mx, my - 2, cap); c.set(mx, my - 1, C8(0xF4F0E0))
            }
            // leaves on the robe hem
            for (x, y) in [(9, 36), (14, 37), (20, 36), (23, 33), (8, 30)] { c.set(x, y, leaf); c.set(x + 1, y - 1, leafL) }
        case 11:
            // a beard of spaghetti down to the floor, with a meatball in it
            if dir == 1 { break }
            let pasta = L.hair, sh = pasta.shade(0.8)
            let x0 = side ? 16 : 11, x1 = side ? 20 : 20
            for x in x0...x1 {
                let len = 38 - abs(x - (x0 + x1) / 2) % 3
                var xx = x
                for y in 17...len {
                    if (y + x) % 5 == 0 { xx += (y / 5 + x) % 2 == 0 ? 1 : -1 }
                    c.set(min(x1 + 1, max(x0 - 1, xx)), y, (x + y) % 3 == 0 ? sh : pasta)
                }
            }
            c.disc(side ? 18 : 17, 27, 1.8, C8(0x7A3A22)); c.set(side ? 17 : 16, 26, C8(0xA85A3A))
            if dir == 0 { c.rect(12, 13, 2, 2, C8(0x2A2020)); c.rect(18, 13, 2, 2, C8(0x2A2020)) }
        case 14:
            // Lampwing: dusty wings behind, a fluffy collar, big black eyes, feathery antennae
            let wing = C8(0xD8CCB0), wingD = C8(0xA89878), spot = C8(0x5A4A3A)
            for sx in (side ? [-1] : [-1, 1]) {
                let x0 = sx < 0 ? (side ? 6 : 2) : 23, x1 = sx < 0 ? (side ? 11 : 8) : 29
                for y in 19...33 {
                    let t = Float(y - 19) / 14, w = Int(Float(x1 - x0) * (t < 0.5 ? 0.6 + t : 1.6 - t))
                    if sx < 0 { c.hline(max(x0, x1 - w), x1, y, y > 29 ? wingD : wing) } else { c.hline(x0, min(x1, x0 + w), y, y > 29 ? wingD : wing) }
                }
                let cx = sx < 0 ? x0 + 3 : x1 - 3
                c.disc(Float(cx), 25, 1.4, spot); c.set(cx, 25, C8(0xF0E0B0))
            }
            let fluff = C8(0xF4ECDA)
            for x in 10...21 { c.vline(x, 18, 20 + (x % 2), fluff) }
            c.hline(11, 20, 21, fluff.shade(0.9))
            if dir == 0 {
                c.rect(11, 12, 4, 4, C8(0x141018)); c.rect(17, 12, 4, 4, C8(0x141018))
                c.set(12, 12, C8(0xFFFFFF)); c.set(18, 12, C8(0xFFFFFF))
            } else if side {
                c.rect(18, 12, 4, 4, C8(0x141018)); c.set(19, 12, C8(0xFFFFFF))
            }
            // antennae, plumed, sticking out from under the hat
            let ant = C8(0x6A5A44)
            for (ax, dx) in (side ? [(19, 1)] : [(12, -1), (19, 1)]) {
                for s in 0..<6 {
                    let x = ax + dx * (2 + s), y = 10 - s
                    c.set(x, y, ant); c.set(x - dx, y - 1, wing); c.set(x + dx, y + 1, wing)
                }
            }
            // moth-eaten robe: nibbled holes
            for (x, y) in [(10, 30), (19, 33), (14, 36), (21, 27)] { c.set(x, y, C8(0x2A2418)); c.set(x + 1, y, C8(0x4A4030)) }
        case 15:
            // Eightfold: four extra legs, a carapace face with four red eyes and fangs
            let leg = C8(0x7A5A6E), legL = C8(0xB08AA0)
            do {
                for (k, y0) in [22, 25, 28, 31].enumerated() {
                    let bend = k % 2 == 0 ? 0 : 1
                    if !side {
                        c.line(9, y0, 4, y0 - 3 + bend, leg); c.line(4, y0 - 3 + bend, 2, y0 + 4, leg); c.set(4, y0 - 3 + bend, legL)
                        c.line(22, y0, 27, y0 - 3 + bend, leg); c.line(27, y0 - 3 + bend, 29, y0 + 4, leg); c.set(27, y0 - 3 + bend, legL)
                    } else {
                        c.line(11, y0, 6, y0 - 3 + bend, leg); c.line(6, y0 - 3 + bend, 4, y0 + 4, leg)
                    }
                }
            }
            c.hline(11, 20, 10, L.skin.shade(1.25))
            let eye = C8(0xF03040)
            if dir == 0 {
                c.rect(12, 12, 2, 2, eye); c.rect(18, 12, 2, 2, eye); c.set(14, 15, eye); c.set(17, 15, eye)
                c.set(12, 12, C8(0xFFB0B0)); c.set(18, 12, C8(0xFFB0B0))
                c.vline(14, 17, 19, C8(0xE8E0D0)); c.vline(17, 17, 19, C8(0xE8E0D0))
            } else if side {
                c.rect(18, 12, 2, 2, eye); c.set(20, 15, eye); c.vline(20, 17, 19, C8(0xE8E0D0))
            }
            // knitting needles and a little ball of yarn in the off hand
            if dir == 0 { c.disc(8, 30, 2.2, C8(0xE8A8C8)); c.line(6, 27, 10, 31, C8(0xC8C8D0)); c.line(7, 26, 11, 30, C8(0xC8C8D0)) }
        case 16:
            // Skreeki: quills, a hooked beak, the nitrogen tank on his back and its mask
            let quill = C8(0x3E6A3A), quillL = C8(0xA8C86A)
            for (k, y) in [11, 13, 15].enumerated() {
                if side { c.line(11, y, 6 - k, y - 2, quill); c.set(6 - k, y - 2, quillL) }
                else { c.line(10, y, 6 - k, y - 3, quill); c.line(21, y, 25 + k, y - 3, quill); c.set(6 - k, y - 3, quillL); c.set(25 + k, y - 3, quillL) }
            }
            let beak = C8(0xE8B030), beakD = C8(0xA87818)
            if dir == 0 {
                c.rect(14, 14, 4, 3, beak); c.rect(15, 17, 2, 2, beak); c.set(15, 19, beakD); c.hline(14, 17, 16, beakD)
                c.set(13, 12, C8(0x101010)); c.set(18, 12, C8(0x101010)); c.set(12, 12, C8(0xF0E060)); c.set(19, 12, C8(0xF0E060))
                c.line(17, 18, 21, 22, C8(0x4A5058))     // the breathing tube
            } else if side {
                c.rect(20, 13, 4, 3, beak); c.set(24, 14, beak); c.set(24, 15, beakD); c.set(23, 16, beakD); c.hline(20, 23, 15, beakD)
                c.set(18, 12, C8(0x101010))
            }
            // nitrogen tank
            if dir == 1 { c.rect(13, 21, 6, 11, C8(0xC83A30)); c.hline(13, 18, 21, C8(0xE87060)); c.rect(14, 19, 4, 2, C8(0x8A9098)) }
            else if side { c.rect(7, 21, 4, 10, C8(0xC83A30)); c.set(8, 21, C8(0xE87060)) }
        case 17:
            // W1-Z4RD: a boxy steel head, red visor, an antenna and a bolted-on little wizard hat
            let steel = C8(0x9AA0A8), dark = C8(0x50565E), hi = C8(0xD0D6DC)
            c.rect(10, 8, 12, 11, steel); c.hline(10, 21, 8, hi); c.hline(10, 21, 18, dark); c.vline(10, 8, 18, dark.shade(1.2)); c.vline(21, 8, 18, dark.shade(1.2))
            if dir == 0 {
                c.rect(11, 12, 10, 3, C8(0x1A0E10)); c.hline(12, 19, 13, C8(0xFF4030)); c.set(13, 13, C8(0xFFC0A0))
                c.hline(13, 18, 16, dark); for x in stride(from: 13, through: 18, by: 2) { c.set(x, 16, hi) }
            } else if side {
                c.rect(17, 12, 5, 3, C8(0x1A0E10)); c.hline(18, 21, 13, C8(0xFF4030))
            } else {
                c.rect(13, 11, 6, 5, dark); c.set(14, 12, C8(0x70E070)); c.set(16, 12, C8(0xFF4030))
            }
            c.set(10, 14, C8(0xD8B040)); c.set(21, 14, C8(0xD8B040))
            c.vline(19, 4, 7, dark); c.set(19, 3, C8(0xFF4030))
            // the hat, bolted on at a jaunty angle
            let hat = C8(0x3A3A8A), band = C8(0xD8B040)
            for y in 0...6 { let h = Int(Float(y) * 0.8); c.hline(13 - h + 1, 14 + h, y + 1, hat) }
            c.hline(10, 18, 8, band); c.set(14, 0, band)
            // chest panel and a lawset plaque
            if dir == 0 { c.rect(13, 22, 6, 4, dark); c.set(14, 23, C8(0x70E070)); c.set(16, 23, C8(0xFF4030)); c.set(17, 24, C8(0x60A0FF)) }
        case 18:
            // Smoulderby: leathery wings, a tail, horns, a snout with yellow slit eyes
            let scale = L.skin, belly = C8(0xF0C070), membrane = C8(0x8A2A2A)
            for sx in (side ? [-1] : [-1, 1]) {
                let root = sx < 0 ? 9 : 22
                let tip = root + sx * 7
                c.line(root, 21, tip, 15, scale.shade(0.8)); c.line(tip, 15, tip - sx, 28, scale.shade(0.8))
                for y in 17...27 { let x = tip - sx * max(0, (y - 17) / 5); let a = min(root, x), b = max(root, x); c.hline(a, b, y, membrane) }
                c.line(root, 21, tip, 15, scale.shade(0.7)); c.set(tip, 15, C8(0xE8E0D0))
            }
            // tail
            if dir == 0 { c.line(21, 36, 26, 38, scale); c.line(22, 37, 27, 39, scale); c.set(28, 38, C8(0xF0B040)) }
            else if side { c.line(10, 34, 4, 37, scale); c.line(10, 35, 4, 38, scale); c.set(3, 37, C8(0xF0B040)) }
            else { c.rect(15, 34, 3, 5, scale); c.set(16, 39, C8(0xF0B040)) }
            // horns poking out under the hat brim
            c.line(11, 11, 8, 7, C8(0xE8E0C8)); c.line(20, 11, 23, 7, C8(0xE8E0C8))
            if dir == 0 {
                c.rect(13, 15, 6, 4, scale.shade(1.15)); c.rect(14, 17, 4, 2, belly); c.set(14, 15, C8(0x2A1010)); c.set(17, 15, C8(0x2A1010))
                c.rect(11, 12, 3, 2, C8(0xF8D030)); c.rect(18, 12, 3, 2, C8(0xF8D030)); c.set(12, 12, C8(0x101010)); c.set(19, 12, C8(0x101010))
                c.set(12, 13, C8(0x101010)); c.set(19, 13, C8(0x101010))
                c.rect(13, 21, 6, 8, belly.shade(0.95)); for y in [22, 24, 26] { c.hline(13, 18, y, belly.shade(0.8)) }
            } else if side {
                c.rect(19, 14, 5, 4, scale.shade(1.15)); c.set(23, 14, C8(0x2A1010)); c.rect(18, 12, 2, 2, C8(0xF8D030)); c.set(19, 12, C8(0x101010))
            }
            // a wisp of smoke from the nostrils
            if frame == 1 && dir == 0 { c.set(15, 13, C8(0xC0C0C0, a: 150)); c.set(16, 12, C8(0xC0C0C0, a: 110)) }
        default:
            break
        }
    }
}
