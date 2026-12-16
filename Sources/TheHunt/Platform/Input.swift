#if os(macOS)
import AppKit
#endif
#if canImport(GameController)
import GameController
#endif

/// One gamepad's state, whatever the platform reads it from.
struct PadState {
    var stick = V2.zero, dpad = V2.zero
    var a = false, b = false, x = false, y = false, lb = false, rb = false, rt = false, menu = false

    #if canImport(GameController)
    static func current() -> PadState? {
        guard let pad = (GCController.current ?? GCController.controllers().first)?.extendedGamepad else { return nil }
        return PadState(stick: V2(pad.leftThumbstick.xAxis.value, pad.leftThumbstick.yAxis.value),
                        dpad: V2(pad.dpad.xAxis.value, pad.dpad.yAxis.value),
                        a: pad.buttonA.isPressed, b: pad.buttonB.isPressed, x: pad.buttonX.isPressed, y: pad.buttonY.isPressed,
                        lb: pad.leftShoulder.isPressed, rb: pad.rightShoulder.isPressed, rt: pad.rightTrigger.isPressed,
                        menu: pad.buttonMenu.isPressed)
    }
    #elseif os(Windows)
    static func current() -> PadState? { XInputPad.read() }
    #else
    static func current() -> PadState? { nil }
    #endif
}

/// Keyboard state fed by an NSEvent local monitor (Mac only; on iOS it stays empty).
final class Keyboard {
    static let shared = Keyboard()
    private(set) var down = Set<UInt16>()
    private var pressed: [UInt16] = []

    #if os(macOS)
    func handle(_ e: NSEvent) {
        switch e.type {
        case .keyDown:
            if !e.isARepeat { pressed.append(e.keyCode) }
            down.insert(e.keyCode)
        case .keyUp:
            down.remove(e.keyCode)
        default: break
        }
    }

    /// Shift arrives as a modifier change, not a key press.
    func handleFlags(_ e: NSEvent) {
        let shift = e.modifierFlags.contains(.shift)
        if shift && !down.contains(Key.shiftL) { pressed.append(Key.shiftL); down.insert(Key.shiftL) }
        if !shift { down.remove(Key.shiftL) }
    }
    #endif

    /// Platform-neutral entry (Windows feeds Mac key codes through these).
    func press(_ code: UInt16, isRepeat: Bool = false) {
        if !isRepeat { pressed.append(code) }
        down.insert(code)
    }
    func release(_ code: UInt16) { down.remove(code) }

    func reset() { down.removeAll(); pressed.removeAll() }

    func drainPressed() -> [UInt16] {
        defer { pressed.removeAll() }
        return pressed
    }
}

enum Key {
    static let a: UInt16 = 0, s: UInt16 = 1, d: UInt16 = 2, w: UInt16 = 13
    static let p: UInt16 = 35, r: UInt16 = 15, b: UInt16 = 11, x: UInt16 = 7
    static let one: UInt16 = 18, two: UInt16 = 19, three: UInt16 = 20, four: UInt16 = 21, five: UInt16 = 23
    static let enter: UInt16 = 36, keypadEnter: UInt16 = 76, space: UInt16 = 49, escape: UInt16 = 53
    static let shiftL: UInt16 = 56, shiftR: UInt16 = 60, backspace: UInt16 = 51
    static let left: UInt16 = 123, right: UInt16 = 124, down: UInt16 = 125, up: UInt16 = 126
}

/// Merges keyboard + gamepad into one FrameInput per frame, with edge detection for menus.
final class InputCollector {
    private var prevA = false, prevMenu = false, prevB = false, prevX = false, prevY = false, prevLB = false, prevRB = false
    private var prevNav = V2.zero

    func collect() -> FrameInput {
        var f = FrameInput()
        let kb = Keyboard.shared
        var mv = V2.zero
        if kb.down.contains(Key.w) || kb.down.contains(Key.up) { mv.y += 1 }
        if kb.down.contains(Key.s) || kb.down.contains(Key.down) { mv.y -= 1 }
        if kb.down.contains(Key.a) || kb.down.contains(Key.left) { mv.x -= 1 }
        if kb.down.contains(Key.d) || kb.down.contains(Key.right) { mv.x += 1 }

        for code in kb.drainPressed() {
            switch code {
            case Key.enter, Key.keypadEnter: f.confirm = true
            case Key.space: f.confirm = true; f.blink = true
            case Key.shiftL, Key.shiftR: f.blink = true
            case Key.escape: f.pause = true; f.back = true
            case Key.p: f.pause = true
            case Key.backspace: f.back = true
            case Key.left, Key.a: f.left = true
            case Key.right, Key.d: f.right = true
            case Key.up, Key.w: f.up = true
            case Key.down, Key.s: f.down = true
            case Key.one: f.pick = 0
            case Key.two: f.pick = 1
            case Key.three: f.pick = 2
            case Key.four: f.pick = 3
            case Key.five: f.pick = 4
            case Key.r: f.reroll = true
            case Key.b: f.ban = true
            case Key.x: f.skip = true
            default: break
            }
        }

        let padNow = PadState.current()
        if let pad = padNow {
            let stick = pad.stick
            let dpad = pad.dpad
            let nav = (stick.length > 0.2 ? stick : .zero) + dpad
            mv += nav
            if nav.x < -0.5 && prevNav.x >= -0.5 { f.left = true }
            if nav.x > 0.5 && prevNav.x <= 0.5 { f.right = true }
            if nav.y > 0.5 && prevNav.y <= 0.5 { f.up = true }
            if nav.y < -0.5 && prevNav.y >= -0.5 { f.down = true }
            prevNav = nav
            let a = pad.a
            if a && !prevA { f.confirm = true; f.blink = true }
            let xb = pad.x || pad.rt
            if xb && !prevX { f.blink = true }
            prevX = xb
            prevA = a
            let menu = pad.menu
            if menu && !prevMenu { f.pause = true }
            prevMenu = menu
            let y = pad.y, lb = pad.lb, rb = pad.rb
            if y && !prevY { f.reroll = true }
            if lb && !prevLB { f.ban = true }
            if rb && !prevRB { f.skip = true }
            prevY = y; prevLB = lb; prevRB = rb
            let b = pad.b
            if b && !prevB { f.back = true }
            prevB = b
        }

        if mv.lengthSq > 1 { mv = mv.normalized }
        f.move = mv
        if kb.down.contains(Key.space) || kb.down.contains(Key.enter) { f.hold = true }
        if let pad = padNow, pad.a { f.hold = true }
        // on-screen touch controls (iOS): the floating stick and blink taps
        f.move += TouchInput.move
        if f.move.lengthSq > 1 { f.move = f.move.normalized }
        if TouchInput.blink { f.blink = true; TouchInput.blink = false }
        if TouchInput.confirm { f.confirm = true; TouchInput.confirm = false }
        if TouchInput.left { f.left = true; TouchInput.left = false }
        if TouchInput.right { f.right = true; TouchInput.right = false }
        if TouchInput.up { f.up = true; TouchInput.up = false }
        if TouchInput.down { f.down = true; TouchInput.down = false }
        if TouchInput.hold { f.hold = true }
        MainActor.assumeIsolated { Pointer.shared.drain(into: &f) }
        if f.mouseDown { f.hold = true }
        return f
    }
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

    /// A finger lands: jump there without counting it as a drag.
    func press(_ p: V2) { pos = p }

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

/// Touch controls (iOS). The floating stick lives in virtual pixels so the UI can draw it.
enum TouchInput {
    #if os(iOS)
    nonisolated(unsafe) static var enabled = true
    #else
    nonisolated(unsafe) static var enabled = false
    #endif
    static let stickRadius: Float = 34
    nonisolated(unsafe) static var origin: V2? = nil     // where the thumb first touched
    nonisolated(unsafe) static var thumb: V2? = nil      // where it is now
    nonisolated(unsafe) static var blink = false
    nonisolated(unsafe) static var confirm = false
    nonisolated(unsafe) static var left = false
    nonisolated(unsafe) static var right = false
    nonisolated(unsafe) static var up = false
    nonisolated(unsafe) static var down = false
    /// A finger is down on a microgame (HOLD, for the treadmill).
    nonisolated(unsafe) static var hold = false

    /// Stick direction, game axes (y up), length 0...1.
    static var move: V2 {
        guard let o = origin, let t = thumb else { return .zero }
        var d = t - o
        d.y = -d.y
        let l = d.length
        if l < 4 { return .zero }
        return d / max(l, stickRadius)
    }
}
