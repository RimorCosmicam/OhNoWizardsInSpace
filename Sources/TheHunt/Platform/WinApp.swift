#if os(Windows)
import WinSDK
import Foundation

typealias Renderer = GLRenderer

// MARK: - App

/// The Windows host: a plain Win32 window with an OpenGL 3.3 context, a PeekMessage loop that draws every
/// vsync, keyboard (by scancode, so WASD stays where it is on any layout), mouse, XInput pads and waveOut audio.
@MainActor
enum WinApp {
    static let title = "Oh No! Wizards in Space"
    nonisolated(unsafe) static var hwnd: HWND? = nil
    nonisolated(unsafe) static var hdc: HDC? = nil
    static var game: Game!
    static var renderer: GLRenderer!
    static var audio: SynthAudio?
    static let input = InputCollector()
    static var clientW = 0, clientH = 0
    static var fullscreen = false
    static var savedPlacement = WINDOWPLACEMENT()
    static var savedStyle: LONG_PTR = 0
    static var freq: Int64 = 1
    static var sizing = false
    static var swapInterval: (@convention(c) (Int32) -> WindowsBool)? = nil

    static func now() -> Double {
        var c = LARGE_INTEGER()
        QueryPerformanceCounter(&c)
        return Double(c.QuadPart) / Double(freq)
    }

    static func fail(_ msg: String) -> Never {
        msg.withCString(encodedAs: UTF16.self) { m in
            title.withCString(encodedAs: UTF16.self) { t in _ = MessageBoxW(nil, m, t, UINT(MB_OK | MB_ICONERROR)) }
        }
        exit(1)
    }

    /// CI check: `--selftest out` simulates a few runs headless, renders frames through GL into out_*.bmp
    /// (a hidden window: Mesa's software GL on a server works), renders some music, and exits 0.
    static func selftest(_ base: String) {
        print("selftest: building art and station"); fflush(stdout)
        var f = LARGE_INTEGER()
        QueryPerformanceFrequency(&f)
        freq = max(1, f.QuadPart)
        let t0 = now()
        let game = Game(persist: false)
        game.rng = RNG(seed: 42)
        print("selftest: art in \(Int((now() - t0) * 1000)) ms"); fflush(stdout)
        let pcm = SynthAudio.renderMusic(MusicSpec.title, seconds: 2)
        let peak = pcm.map { abs($0) }.max() ?? 0
        print("selftest: music peak \(peak)"); fflush(stdout)

        let hInst = GetModuleHandleW(nil)
        "OhNoWizardsTest".withCString(encodedAs: UTF16.self) { cls in
            var wc = WNDCLASSEXW()
            wc.cbSize = UINT(MemoryLayout<WNDCLASSEXW>.size)
            wc.style = UINT(CS_OWNDC)
            wc.lpfnWndProc = DefWindowProcW
            wc.hInstance = hInst
            wc.lpszClassName = cls
            RegisterClassExW(&wc)
            hwnd = CreateWindowExW(0, cls, cls, DWORD(WS_OVERLAPPEDWINDOW), 0, 0, 640, 480, nil, nil, hInst, nil)
        }
        hdc = GetDC(hwnd)
        setupGL()
        let r: GLRenderer
        do { r = try GLRenderer(gl: try GLFuncs.load(), game: game) } catch { print("selftest: GL failed \(error)"); exit(2) }
        print("selftest: GL", String(cString: r.gl.GetString(GLC.VERSION)!), String(cString: r.gl.GetString(GLC.RENDERER)!)); fflush(stdout)
        let w = 1280, h = 800
        func shot(_ name: String) {
            let px = r.renderOffscreen(width: w, height: h)
            writeBMP(px, w, h, "\(base)_\(name).bmp")
            print("selftest: wrote \(name), glError \(r.gl.GetError())"); fflush(stdout)
        }
        let dt: Float = 1.0 / 60.0
        for _ in 0..<30 { game.update(dt: dt, input: FrameInput()) }
        shot("title")
        for (si, secs) in [(0, 6), (5, 9), (9, 8)] {
            game.debugStart(station: si, wizard: si % 4)
            game.grantAllWeapons(level: 5, set: 0)
            for _ in 0..<(secs * 60) { game.update(dt: dt, input: game.autopilotInput()) }
            shot("play_s\(si)")
        }
        // the save path works
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        print("selftest: saves go to \(dir.path)")
        print("selftest: OK"); fflush(stdout)
        exit(0)
    }

    /// RGBA rows, top first → a 24-bit BMP.
    static func writeBMP(_ rgba: [UInt8], _ w: Int, _ h: Int, _ path: String) {
        let rowBytes = (w * 3 + 3) & ~3
        var d = [UInt8]()
        func u32(_ v: Int) { for i in 0..<4 { d.append(UInt8((v >> (i * 8)) & 0xFF)) } }
        func u16(_ v: Int) { d.append(UInt8(v & 0xFF)); d.append(UInt8(v >> 8)) }
        d += [0x42, 0x4D]; u32(54 + rowBytes * h); u32(0); u32(54)
        u32(40); u32(w); u32(h); u16(1); u16(24); u32(0); u32(rowBytes * h); u32(2835); u32(2835); u32(0); u32(0)
        for y in stride(from: h - 1, through: 0, by: -1) {
            for x in 0..<w { let i = (y * w + x) * 4; d += [rgba[i + 2], rgba[i + 1], rgba[i]] }
            for _ in 0..<(rowBytes - w * 3) { d.append(0) }
        }
        FileManager.default.createFile(atPath: path, contents: Data(d))
    }

    static func run() {
        // crisp pixels on scaled displays: we size everything in real pixels
        _ = SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT(bitPattern: -4))
        var f = LARGE_INTEGER()
        QueryPerformanceFrequency(&f)
        freq = max(1, f.QuadPart)
        timeBeginPeriod(1)

        let hInst = GetModuleHandleW(nil)
        let className = "OhNoWizardsInSpace"
        className.withCString(encodedAs: UTF16.self) { cls in
            var wc = WNDCLASSEXW()
            wc.cbSize = UINT(MemoryLayout<WNDCLASSEXW>.size)
            wc.style = UINT(CS_OWNDC | CS_HREDRAW | CS_VREDRAW)
            wc.lpfnWndProc = wndProc
            wc.hInstance = hInst
            wc.hIcon = LoadIconW(hInst, UnsafePointer<WCHAR>(bitPattern: 1))
            wc.hIconSm = wc.hIcon
            wc.hCursor = LoadCursorW(nil, UnsafePointer<WCHAR>(bitPattern: 32512))   // IDC_ARROW
            wc.hbrBackground = GetStockObject(BLACK_BRUSH)?.assumingMemoryBound(to: HBRUSH__.self)
            wc.lpszClassName = cls
            RegisterClassExW(&wc)

            // 1440x900 at 100%, scaled with the monitor, never bigger than the work area
            var work = RECT()
            SystemParametersInfoW(UINT(SPI_GETWORKAREA), 0, &work, 0)
            let dpi = Int(GetDpiForSystem())
            let ww = Int(work.right - work.left), wh = Int(work.bottom - work.top)
            var w = 1440 * dpi / 96, h = 900 * dpi / 96
            if w > ww * 9 / 10 || h > wh * 9 / 10 {
                let k = min(Double(ww) * 0.9 / Double(w), Double(wh) * 0.9 / Double(h))
                w = Int(Double(w) * k); h = Int(Double(h) * k)
            }
            var r = RECT(left: 0, top: 0, right: LONG(w), bottom: LONG(h))
            let style = DWORD(WS_OVERLAPPEDWINDOW)
            AdjustWindowRectEx(&r, style, false, 0)
            let fw = Int(r.right - r.left), fh = Int(r.bottom - r.top)
            let x = Int(work.left) + max(0, (ww - fw) / 2), y = Int(work.top) + max(0, (wh - fh) / 2)
            hwnd = title.withCString(encodedAs: UTF16.self) { t in
                CreateWindowExW(0, cls, t, style, Int32(x), Int32(y), Int32(fw), Int32(fh), nil, nil, hInst, nil)
            }
        }
        guard let win = hwnd else { fail("Could not create the window.") }
        // dark title bar (Windows 10 20H1+ / 11), to match the game
        var dark: WindowsBool = true
        _ = DwmSetWindowAttribute(win, DWORD(20), &dark, DWORD(MemoryLayout<WindowsBool>.size))

        hdc = GetDC(win)
        setupGL()

        game = Game()
        do {
            renderer = try GLRenderer(gl: try GLFuncs.load(), game: game)
        } catch {
            fail("This game needs OpenGL 3.3. Please update your graphics driver.\n\n\(error)")
        }
        audio = SynthAudio()
        renderer.inputProvider = { input.collect() }
        renderer.afterFrame = { afterFrame() }

        ShowWindow(win, SW_SHOW)
        UpdateWindow(win)
        updateClientSize()

        var msg = MSG()
        while true {
            while PeekMessageW(&msg, nil, 0, 0, UINT(PM_REMOVE)) {
                if msg.message == UINT(WM_QUIT) { shutdown(); return }
                TranslateMessage(&msg)
                DispatchMessageW(&msg)
            }
            let start = now()
            frame()
            if IsIconic(win) { Sleep(16) }
            // some drivers ignore vsync: never spin faster than 240 fps
            else if now() - start < 1.0 / 240 { Sleep(DWORD(max(0, Int((1.0 / 240 - (now() - start)) * 1000)))) }
        }
    }

    static func shutdown() {
        audio = nil
        timeEndPeriod(1)
    }

    static func frame() {
        guard let r = renderer, let dc = hdc else { return }
        r.frame(now: now(), width: clientW, height: clientH)
        SwapBuffers(dc)
    }

    static func afterFrame() {
        let events = game.drainSFX()
        if let audio {
            for e in events { audio.play(e) }
            audio.setAmbience(siren: game.phase == .playing && game.sirenActive, meltdown: game.phase == .playing && game.meltdown)
            let st = game.settings
            audio.setVolumes(master: st.master, sfx: st.sfx, ambience: st.ambience, music: st.music)
            audio.setMusic(game.music)
        }
        if game.quitRequested, let w = hwnd { game.quitRequested = false; DestroyWindow(w) }
        if game.settings.fullscreen != fullscreen { setFullscreen(game.settings.fullscreen) }
    }

    static func updateClientSize() {
        guard let w = hwnd else { return }
        var rc = RECT()
        GetClientRect(w, &rc)
        clientW = Int(rc.right - rc.left); clientH = Int(rc.bottom - rc.top)
    }

    // MARK: OpenGL context

    static func setupGL() {
        guard let dc = hdc else { return }
        var pfd = PIXELFORMATDESCRIPTOR()
        pfd.nSize = WORD(MemoryLayout<PIXELFORMATDESCRIPTOR>.size)
        pfd.nVersion = 1
        pfd.dwFlags = DWORD(PFD_DRAW_TO_WINDOW | PFD_SUPPORT_OPENGL | PFD_DOUBLEBUFFER)
        pfd.iPixelType = BYTE(PFD_TYPE_RGBA)
        pfd.cColorBits = 32
        pfd.cAlphaBits = 8
        pfd.iLayerType = BYTE(PFD_MAIN_PLANE)
        let fmt = ChoosePixelFormat(dc, &pfd)
        guard fmt != 0, SetPixelFormat(dc, fmt, &pfd) else { fail("No usable pixel format for OpenGL.") }
        // a legacy context first, only to fetch wglCreateContextAttribsARB
        guard let legacy = wglCreateContext(dc), wglMakeCurrent(dc, legacy) else { fail("OpenGL is not available.") }
        typealias CreateAttribs = @convention(c) (HDC?, HGLRC?, UnsafePointer<Int32>?) -> HGLRC?
        guard let p = wglGetProcAddress("wglCreateContextAttribsARB") else { fail("This game needs OpenGL 3.3. Please update your graphics driver.") }
        let create = unsafeBitCast(p, to: CreateAttribs.self)
        // 3.3 core; 0x2091/0x2092 major/minor, 0x9126 profile mask (1 = core)
        let attrs: [Int32] = [0x2091, 3, 0x2092, 3, 0x9126, 1, 0]
        guard let ctx = create(dc, nil, attrs) else { fail("This game needs OpenGL 3.3. Please update your graphics driver.") }
        wglMakeCurrent(dc, ctx)
        wglDeleteContext(legacy)
        if let sp = wglGetProcAddress("wglSwapIntervalEXT") {
            swapInterval = unsafeBitCast(sp, to: (@convention(c) (Int32) -> WindowsBool).self)
            _ = swapInterval?(1)
        }
    }

    // MARK: Fullscreen (borderless, on the window's monitor)

    static func setFullscreen(_ on: Bool) {
        guard let w = hwnd, on != fullscreen else { return }
        fullscreen = on
        if on {
            savedStyle = GetWindowLongPtrW(w, GWL_STYLE)
            savedPlacement.length = UINT(MemoryLayout<WINDOWPLACEMENT>.size)
            GetWindowPlacement(w, &savedPlacement)
            var mi = MONITORINFO()
            mi.cbSize = DWORD(MemoryLayout<MONITORINFO>.size)
            GetMonitorInfoW(MonitorFromWindow(w, DWORD(MONITOR_DEFAULTTONEAREST)), &mi)
            SetWindowLongPtrW(w, GWL_STYLE, LONG_PTR(Int(WS_POPUP) | Int(WS_VISIBLE)))
            let r = mi.rcMonitor
            SetWindowPos(w, nil, r.left, r.top, r.right - r.left, r.bottom - r.top,
                         UINT(SWP_FRAMECHANGED | SWP_NOOWNERZORDER))
        } else {
            SetWindowLongPtrW(w, GWL_STYLE, savedStyle)
            SetWindowPlacement(w, &savedPlacement)
            SetWindowPos(w, nil, 0, 0, 0, 0, UINT(SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_NOOWNERZORDER | SWP_FRAMECHANGED))
        }
        updateClientSize()
    }

    // MARK: Input

    /// Set-1 scancodes → the Mac key codes the game already understands.
    static func macKey(scan: Int, extended: Bool) -> UInt16? {
        switch scan {
        case 0x11: return Key.w
        case 0x1E: return Key.a
        case 0x1F: return Key.s
        case 0x20: return Key.d
        case 0x19: return Key.p
        case 0x13: return Key.r
        case 0x30: return Key.b
        case 0x2D: return Key.x
        case 0x02: return Key.one
        case 0x03: return Key.two
        case 0x04: return Key.three
        case 0x05: return Key.four
        case 0x06: return Key.five
        case 0x1C: return extended ? Key.keypadEnter : Key.enter
        case 0x39: return Key.space
        case 0x01: return Key.escape
        case 0x2A, 0x36: return Key.shiftL
        case 0x0E: return Key.backspace
        case 0x48: return Key.up          // arrows (and the number pad's 8 4 6 2 with Num Lock off)
        case 0x4B: return Key.left
        case 0x4D: return Key.right
        case 0x50: return Key.down
        default: return nil
        }
    }

    static func mouse(_ lParam: LPARAM, moved: Bool, clicked: Bool) {
        let x = Int16(truncatingIfNeeded: lParam & 0xFFFF), y = Int16(truncatingIfNeeded: (lParam >> 16) & 0xFFFF)
        guard let r = renderer else { return }
        Pointer.shared.update(r.toVirtual(V2(Float(x), Float(y))), moved: moved, clicked: clicked)
    }

    static func handle(_ w: HWND?, _ msg: UINT, _ wParam: WPARAM, _ lParam: LPARAM) -> LRESULT? {
        switch Int32(msg) {
        case WM_CLOSE:
            DestroyWindow(w)
            return 0
        case WM_DESTROY:
            PostQuitMessage(0)
            return 0
        case WM_SIZE:
            updateClientSize()
            return 0
        case WM_ENTERSIZEMOVE:
            // Windows runs its own loop while a window is dragged or resized: keep drawing from a timer
            sizing = true
            SetTimer(w, 1, 8, nil)
            return 0
        case WM_EXITSIZEMOVE:
            sizing = false
            KillTimer(w, 1)
            return 0
        case WM_TIMER:
            if sizing { updateClientSize(); frame() }
            return 0
        case WM_ERASEBKGND:
            return 1
        case 0x02E0:                                                   // WM_DPICHANGED: take the size Windows suggests
            if !fullscreen, let r = UnsafePointer<RECT>(bitPattern: Int(lParam))?.pointee {
                SetWindowPos(w, nil, r.left, r.top, r.right - r.left, r.bottom - r.top, UINT(SWP_NOZORDER | SWP_NOACTIVATE))
            }
            return 0
        case WM_KILLFOCUS:
            Keyboard.shared.reset()
            Pointer.down = false
            return 0
        case WM_KEYDOWN, WM_SYSKEYDOWN:
            let vk = Int32(wParam)
            let alt = (lParam >> 29) & 1 == 1
            let isRepeat = (lParam >> 30) & 1 == 1
            if vk == VK_F4 && alt { return nil }                      // Alt+F4 closes
            if (vk == VK_RETURN && alt) || vk == VK_F11 {             // Alt+Enter / F11: fullscreen
                if !isRepeat { game?.settings.fullscreen.toggle(); game?.settings.save() }
                return 0
            }
            let scan = Int((lParam >> 16) & 0xFF), ext = (lParam >> 24) & 1 == 1
            if let k = macKey(scan: scan, extended: ext) { Keyboard.shared.press(k, isRepeat: isRepeat) }
            return 0
        case WM_KEYUP, WM_SYSKEYUP:
            let scan = Int((lParam >> 16) & 0xFF), ext = (lParam >> 24) & 1 == 1
            if let k = macKey(scan: scan, extended: ext) { Keyboard.shared.release(k) }
            return 0
        case WM_SYSCHAR:
            return 0                                                   // no menu beep on Alt+key
        case WM_MOUSEMOVE:
            mouse(lParam, moved: true, clicked: false)
            return 0
        case WM_LBUTTONDOWN:
            SetCapture(w)
            Pointer.down = true
            mouse(lParam, moved: true, clicked: true)
            return 0
        case WM_LBUTTONUP:
            ReleaseCapture()
            Pointer.down = false
            return 0
        case WM_MOUSEWHEEL:
            let delta = Int16(truncatingIfNeeded: (Int(wParam) >> 16) & 0xFFFF)
            Pointer.shared.scroll += -Float(delta) / 120
            return 0
        case WM_SETCURSOR:
            if (lParam & 0xFFFF) == 1 {                                // HTCLIENT
                SetCursor(LoadCursorW(nil, UnsafePointer<WCHAR>(bitPattern: 32512)))
                return 1
            }
            return nil
        default:
            return nil
        }
    }
}

private let wndProc: WNDPROC = { hwnd, msg, wParam, lParam in
    let r: LRESULT? = MainActor.assumeIsolated { WinApp.handle(hwnd, msg, wParam, lParam) }
    return r ?? DefWindowProcW(hwnd, msg, wParam, lParam)
}

// MARK: - XInput

enum XInputPad {
    private struct Gamepad { var buttons: UInt16 = 0; var lt: UInt8 = 0; var rt: UInt8 = 0; var lx: Int16 = 0, ly: Int16 = 0, rx: Int16 = 0, ry: Int16 = 0 }
    private struct State { var packet: UInt32 = 0; var pad = Gamepad() }
    private typealias GetState = @convention(c) (UInt32, UnsafeMutableRawPointer) -> UInt32

    nonisolated(unsafe) private static var getState: GetState? = {
        for dll in ["xinput1_4.dll", "xinput1_3.dll", "xinput9_1_0.dll"] {
            let m = dll.withCString(encodedAs: UTF16.self) { LoadLibraryW($0) }
            if let m, let p = GetProcAddress(m, "XInputGetState") { return unsafeBitCast(p, to: GetState.self) }
        }
        return nil
    }()
    nonisolated(unsafe) private static var slot: Int? = nil
    nonisolated(unsafe) private static var nextScan: UInt64 = 0

    static func read() -> PadState? {
        guard let get = getState else { return nil }
        var st = State()
        if let s = slot {
            if get(UInt32(s), &st) != 0 { slot = nil; return nil }
        } else {
            // looking for a pad that isn't there is slow: check at most every two seconds
            let t = GetTickCount64()
            if t < nextScan { return nil }
            nextScan = t + 2000
            guard let s = (0..<4).first(where: { get(UInt32($0), &st) == 0 }) else { return nil }
            slot = s
        }
        let g = st.pad, b = Int(g.buttons)
        func axis(_ v: Int16) -> Float { max(-1, Float(v) / 32767) }
        var p = PadState()
        p.stick = V2(axis(g.lx), axis(g.ly))
        p.dpad = V2((b & 0x8 != 0 ? 1 : 0) - (b & 0x4 != 0 ? 1 : 0), (b & 0x1 != 0 ? 1 : 0) - (b & 0x2 != 0 ? 1 : 0))
        p.a = b & 0x1000 != 0; p.b = b & 0x2000 != 0; p.x = b & 0x4000 != 0; p.y = b & 0x8000 != 0
        p.lb = b & 0x100 != 0; p.rb = b & 0x200 != 0; p.rt = g.rt > 40
        p.menu = b & 0x10 != 0
        return p
    }
}

// MARK: - waveOut audio

/// A pull-model mono output on waveOut: a thread keeps a ring of short buffers full.
final class WaveOut {
    private var handle: HWAVEOUT? = nil
    private let event: HANDLE
    private let count = 5, frames = 480            // 5 × 10 ms
    private var headers: [UnsafeMutablePointer<WAVEHDR>] = []
    private var pcm: [UnsafeMutablePointer<Int16>] = []
    private let scratch: UnsafeMutablePointer<Float>
    private let fill: (UnsafeMutablePointer<Float>, Int) -> Void
    private var thread: Thread?

    init?(sampleRate: Int, fill: @escaping (UnsafeMutablePointer<Float>, Int) -> Void) {
        self.fill = fill
        guard let ev = CreateEventW(nil, false, false, nil) else { return nil }
        event = ev
        scratch = .allocate(capacity: frames)
        var fmt = WAVEFORMATEX()
        fmt.wFormatTag = WORD(WAVE_FORMAT_PCM)
        fmt.nChannels = 1
        fmt.nSamplesPerSec = DWORD(sampleRate)
        fmt.wBitsPerSample = 16
        fmt.nBlockAlign = 2
        fmt.nAvgBytesPerSec = DWORD(sampleRate * 2)
        let rc = waveOutOpen(&handle, UINT(bitPattern: -1), &fmt, DWORD_PTR(UInt(bitPattern: Int(bitPattern: UnsafeRawPointer(ev)))), 0, DWORD(CALLBACK_EVENT))
        guard rc == 0, let h = handle else { CloseHandle(ev); scratch.deallocate(); return nil }
        for _ in 0..<count {
            let buf = UnsafeMutablePointer<Int16>.allocate(capacity: frames)
            buf.initialize(repeating: 0, count: frames)
            let hdr = UnsafeMutablePointer<WAVEHDR>.allocate(capacity: 1)
            hdr.initialize(to: WAVEHDR())
            hdr.pointee.lpData = UnsafeMutableRawPointer(buf).assumingMemoryBound(to: CHAR.self)
            hdr.pointee.dwBufferLength = DWORD(frames * 2)
            waveOutPrepareHeader(h, hdr, UINT(MemoryLayout<WAVEHDR>.size))
            hdr.pointee.dwFlags |= DWORD(WHDR_DONE)
            headers.append(hdr); pcm.append(buf)
        }
        let t = Thread { self.loop() }     // lives as long as the app
        t.qualityOfService = .userInteractive
        thread = t
        t.start()
    }

    private func loop() {
        SetThreadPriority(GetCurrentThread(), THREAD_PRIORITY_TIME_CRITICAL)
        while true {
            guard let h = handle else { return }
            for i in 0..<count where headers[i].pointee.dwFlags & DWORD(WHDR_DONE) != 0 {
                fill(scratch, frames)
                let out = pcm[i]
                for n in 0..<frames { out[n] = Int16(max(-1, min(1, scratch[n])) * 32767) }
                headers[i].pointee.dwFlags &= ~DWORD(WHDR_DONE)
                waveOutWrite(h, headers[i], UINT(MemoryLayout<WAVEHDR>.size))
            }
            WaitForSingleObject(event, 20)
        }
    }

}
#endif
