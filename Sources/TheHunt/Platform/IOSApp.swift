#if os(iOS)
import AVFoundation
import MetalKit
import SwiftUI
import UIKit

/// The iPhone / iPad shell: the same Game and Renderer as the Mac, with touch controls.
@MainActor
final class AppState: ObservableObject {
    let game = Game()
    let renderer: Renderer
    private let input = InputCollector()
    private let audio: SynthAudio?

    init() {
        // game audio mixes with the user's own music and respects the silent switch
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
        // big chunky pixels on a phone held at arm's length; a tablet gets more room
        Renderer.shortSide = UIDevice.current.userInterfaceIdiom == .pad ? 460 : 300
        guard let device = MTLCreateSystemDefaultDevice() else { fatalError("Metal is not available on this device.") }
        do {
            renderer = try Renderer(device: device, game: game)
        } catch {
            fatalError("Renderer failed: \(error)")
        }
        audio = SynthAudio()
        let input = self.input
        renderer.inputProvider = { input.collect() }
        let game = self.game
        let audio = self.audio
        renderer.afterFrame = {
            let events = game.drainSFX()
            if let audio {
                for e in events { audio.play(e) }
                audio.setAmbience(siren: game.phase == .playing && game.sirenActive, meltdown: game.phase == .playing && game.meltdown)
            }
            let st = game.settings
            audio?.setVolumes(master: st.master, sfx: st.sfx, ambience: st.ambience, music: st.music)
            audio?.setMusic(game.music)
            // the stick only steers during play
            let steering = game.phase == .minigame && game.minigame?.game.touchScheme == .stick
            if (game.phase != .playing && !steering) || game.settingsOpen { TouchInput.origin = nil; TouchInput.thumb = nil }
        }
    }
}

/// MTKView that turns touches into the stick, blink taps, and pointer taps / drags.
final class TouchGameView: MTKView {
    weak var renderer: Renderer?
    weak var game: Game?
    private var stickTouch: UITouch?
    private var pointerTouch: UITouch?
    private var pointerStart = V2.zero, pointerDragged = false
    /// Fingers playing a microgame (not the menu pointer): held down = HOLD, and in point games they steer.
    private var gameTouches: [UITouch] = []

    override init(frame: CGRect, device: MTLDevice?) {
        super.init(frame: frame, device: device)
        isMultipleTouchEnabled = true
        // if anything still scales the frame, keep hard pixel edges instead of blending
        layer.magnificationFilter = .nearest
        layer.minificationFilter = .nearest
    }

    /// Draw at the panel's real pixel density. The default (UIScreen.scale, e.g. 3) is shrunk by the system on
    /// phones whose panel is denser or sparser than that (minis, Display Zoom): the shrink drops whole pixel
    /// rows and columns, which eats strokes out of the letters.
    override func didMoveToWindow() {
        super.didMoveToWindow()
        if let screen = window?.windowScene?.screen {
            contentScaleFactor = screen.nativeScale
        }
    }
    required init(coder: NSCoder) { fatalError("init(coder:) is not used") }

    /// Touch → virtual pixel (y down).
    private func virt(_ t: UITouch) -> V2 {
        let p = t.location(in: self)
        let s = Float(contentScaleFactor)
        let px = V2(Float(p.x) * s, Float(p.y) * s)
        return renderer?.toVirtual(px) ?? px
    }

    private func pointerDown(_ t: UITouch, _ v: V2) {
        guard pointerTouch == nil else { return }
        pointerTouch = t
        pointerStart = v
        pointerDragged = false
        Pointer.shared.press(v)
        Pointer.down = true
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let game, let renderer else { return }
        for t in touches {
            let v = virt(t)
            if game.phase == .playing && !game.settingsOpen {
                // on-screen buttons first (pause), then the stick on the left half, blink anywhere else
                if renderer.uiHit(v) != nil { pointerDown(t, v); continue }
                if stickTouch == nil && v.x < renderer.virtualSize.x * 0.5 {
                    stickTouch = t
                    TouchInput.origin = v
                    TouchInput.thumb = v
                } else {
                    TouchInput.blink = true
                }
            } else {
                if game.phase == .minigame, let mg = game.minigame, mg.stage == 1 {
                    // a microgame in play: each tap counts once, as that game wants it
                    gameTouches.append(t)
                    TouchInput.hold = true
                    let size = renderer.virtualSize
                    switch mg.game.touchScheme {
                    case .tap: TouchInput.confirm = true
                    case .upDown: if v.y < size.y * 0.5 { TouchInput.up = true } else { TouchInput.down = true }
                    case .leftRight: if v.x < size.x * 0.5 { TouchInput.left = true } else { TouchInput.right = true }
                    case .point: Pointer.shared.update(v, moved: true, clicked: true)
                    case .stick:
                        // the same floating stick as walking: the finger never hides what it steers
                        if stickTouch == nil {
                            gameTouches.removeLast()
                            TouchInput.hold = !gameTouches.isEmpty
                            stickTouch = t; TouchInput.origin = v; TouchInput.thumb = v
                        }
                    }
                    continue
                }
                pointerDown(t, v)
            }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches {
            let v = virt(t)
            if t === stickTouch {
                // a floating stick: drag past the rim and the base follows the thumb
                if let o = TouchInput.origin {
                    let d = v - o, l = d.length, maxL = TouchInput.stickRadius * 1.4
                    if l > maxL { TouchInput.origin = v - d / l * maxL }
                } else {
                    TouchInput.origin = v
                }
                TouchInput.thumb = v
            } else if gameTouches.contains(where: { $0 === t }) {
                if game?.minigame?.game.touchScheme == .point { Pointer.shared.update(v, moved: true, clicked: false) }
            } else if t === pointerTouch {
                if (v - pointerStart).length > 8 { pointerDragged = true }
                Pointer.shared.update(v, moved: false, clicked: false)
            }
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches {
            if t === stickTouch { stickTouch = nil; TouchInput.origin = nil; TouchInput.thumb = nil }
            if let i = gameTouches.firstIndex(where: { $0 === t }) {
                gameTouches.remove(at: i)
                TouchInput.hold = !gameTouches.isEmpty
            }
            if t === pointerTouch {
                // a tap counts when the finger lifts, and only if it didn't drag a list
                pointerTouch = nil
                Pointer.down = false
                if !pointerDragged { Pointer.shared.update(virt(t), moved: false, clicked: true) }
            }
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { touchesEnded(touches, with: event) }
}

struct MetalView: UIViewRepresentable {
    let renderer: Renderer
    let game: Game

    func makeUIView(context: Context) -> TouchGameView {
        let v = TouchGameView(frame: .zero, device: renderer.device)
        v.colorPixelFormat = .bgra8Unorm
        v.framebufferOnly = true
        v.preferredFramesPerSecond = 120
        v.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)
        v.renderer = renderer
        v.game = game
        v.delegate = renderer
        return v
    }

    func updateUIView(_ uiView: TouchGameView, context: Context) {}
}

struct TheHuntApp: App {
    @StateObject private var state = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView(state: state)
        }
    }
}

struct ContentView: View {
    @ObservedObject var state: AppState

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            // the game stays inside the safe area: nothing under the notch or the home bar
            MetalView(renderer: state.renderer, game: state.game)
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
    }
}
#endif
