import AppKit
import MetalKit
import SwiftUI

@MainActor
final class AppState: ObservableObject {
    let game = Game()
    let renderer: Renderer
    private let input = InputCollector()
    private let audio = SynthAudio()
    private var monitor: Any?

    init() {
        guard let device = MTLCreateSystemDefaultDevice() else { fatalError("Metal is not available on this Mac.") }
        do {
            renderer = try Renderer(device: device, game: game)
        } catch {
            fatalError("Renderer failed: \(error)")
        }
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
            if game.quitRequested { NSApp.terminate(nil) }
            let st = game.settings
            audio?.setVolumes(master: st.master, sfx: st.sfx, ambience: st.ambience, music: st.music)
            audio?.setMusic(game.music)
            if FullscreenGate.last != st.fullscreen, let win = NSApp.keyWindow ?? NSApp.windows.first {
                FullscreenGate.last = st.fullscreen
                if win.styleMask.contains(.fullScreen) != st.fullscreen { win.toggleFullScreen(nil) }
            }
        }

        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp, .flagsChanged]) { e in
            if e.type == .flagsChanged {
                Keyboard.shared.handleFlags(e)
                return e
            }
            if e.modifierFlags.contains(.command) { return e } // keep Cmd-Q, Cmd-F, etc.
            Keyboard.shared.handle(e)
            return nil
        }
        NotificationCenter.default.addObserver(forName: NSApplication.didResignActiveNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { Keyboard.shared.reset() }
        }
    }
}

/// Avoids re-toggling while the fullscreen animation is still running.
enum FullscreenGate { nonisolated(unsafe) static var last: Bool? = nil }

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        // run straight from .build (not the .app): show the icon in the Dock anyway
        if Bundle.main.url(forResource: "AppIcon", withExtension: "icns") == nil {
            let exe = URL(fileURLWithPath: CommandLine.arguments[0]).resolvingSymlinksInPath()
            let png = exe.deletingLastPathComponent().appendingPathComponent("../../Icon/AppIcon.png").standardized
            if let img = NSImage(contentsOf: png) { NSApp.applicationIconImage = img }
        }
        NSApp.activate(ignoringOtherApps: true)
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

struct TheHuntApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var state = AppState()

    var body: some Scene {
        WindowGroup("Oh No! Wizards in Space") {
            ContentView(state: state)
                .frame(minWidth: 960, minHeight: 600)
        }
        .defaultSize(width: 1440, height: 900)
        .windowStyle(.hiddenTitleBar)
    }
}

struct ContentView: View {
    @ObservedObject var state: AppState

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            MetalView(renderer: state.renderer).ignoresSafeArea()
        }
    }
}

/// MTKView that reports the mouse in drawable pixels (y down).
final class GameView: MTKView {
    var onMouse: ((V2, Bool, Bool) -> Void)?   // position, moved, clicked
    private var tracking: NSTrackingArea?

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let t = tracking { removeTrackingArea(t) }
        let t = NSTrackingArea(rect: bounds, options: [.mouseMoved, .activeInKeyWindow, .inVisibleRect], owner: self, userInfo: nil)
        addTrackingArea(t)
        tracking = t
    }

    private func pixel(_ e: NSEvent) -> V2 {
        let p = convert(e.locationInWindow, from: nil)
        let s = Float(window?.backingScaleFactor ?? 2)
        return V2(Float(p.x) * s, Float(bounds.height - p.y) * s)
    }

    override func mouseMoved(with event: NSEvent) { onMouse?(pixel(event), true, false) }
    override func mouseDragged(with event: NSEvent) { onMouse?(pixel(event), true, false) }
    override func mouseDown(with event: NSEvent) { Pointer.down = true; onMouse?(pixel(event), true, true) }
    override func mouseUp(with event: NSEvent) { Pointer.down = false }
    override func scrollWheel(with event: NSEvent) {
        // trackpads report pixels, wheels report lines; both become list rows (+ = down the list)
        let rows = -Float(event.scrollingDeltaY) / (event.hasPreciseScrollingDeltas ? 14 : 1)
        MainActor.assumeIsolated { Pointer.shared.scroll += rows }
    }
    override var acceptsFirstResponder: Bool { true }
}

struct MetalView: NSViewRepresentable {
    let renderer: Renderer

    func makeNSView(context: Context) -> MTKView {
        let v = GameView(frame: .zero, device: renderer.device)
        v.colorPixelFormat = .bgra8Unorm
        v.framebufferOnly = true
        v.preferredFramesPerSecond = 120
        v.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)
        v.delegate = renderer
        let r = renderer
        v.onMouse = { p, moved, clicked in
            MainActor.assumeIsolated { Pointer.shared.update(r.toVirtual(p), moved: moved, clicked: clicked) }
        }
        return v
    }

    func updateNSView(_ nsView: MTKView, context: Context) {}
}

/// Latest mouse state, drained once per frame by the input collector.
@MainActor
final class Pointer {
    static let shared = Pointer()
    nonisolated(unsafe) static var down = false
    private(set) var pos: V2? = nil
    private var moved = false
    private var clicked = false
    var scroll: Float = 0
    private var dragY: Float = 0

    func update(_ p: V2, moved m: Bool, clicked c: Bool) {
        // dragging with the button held (or a finger down) scrolls lists like a phone
        if Pointer.down && !c, let old = pos { dragY += p.y - old.y }
        pos = p
        moved = moved || m
        clicked = clicked || c
    }

    func drain(into f: inout FrameInput) {
        f.mouse = pos
        f.mouseMoved = moved
        f.click = clicked
        f.mouseDown = Pointer.down
        f.scroll = scroll; scroll = 0
        f.dragY = dragY; dragY = 0
        moved = false
        clicked = false
    }
}
