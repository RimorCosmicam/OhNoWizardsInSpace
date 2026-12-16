#if canImport(AVFoundation)
import AVFoundation
import os
#elseif os(Windows)
import WinSDK
import Foundation
#endif

/// A tiny lock the audio thread can try without blocking (os_unfair_lock on Apple, an SRW lock on Windows).
final class TinyLock {
    #if canImport(os)
    private let p: UnsafeMutablePointer<os_unfair_lock>
    init() { p = .allocate(capacity: 1); p.initialize(to: os_unfair_lock()) }
    func lock() { os_unfair_lock_lock(p) }
    func tryLock() -> Bool { os_unfair_lock_trylock(p) }
    func unlock() { os_unfair_lock_unlock(p) }
    #elseif os(Windows)
    private let p: UnsafeMutablePointer<SRWLOCK>
    init() { p = .allocate(capacity: 1); p.initialize(to: SRWLOCK()); InitializeSRWLock(p) }
    func lock() { AcquireSRWLockExclusive(p) }
    func tryLock() -> Bool { TryAcquireSRWLockExclusive(p) != 0 }
    func unlock() { ReleaseSRWLockExclusive(p) }
    #endif
    deinit { p.deallocate() }
}

/// A tiny procedural synthesizer: station ambience (hum, vents, sirens) and one-shot spell/impact sounds.
/// No audio files: everything is oscillators, noise and envelopes.
final class SynthAudio {
    fileprivate struct Voice {
        var active = false
        var delay: Double = 0
        var t: Double = 0
        var dur: Double = 0.1
        var f0: Double = 440
        var f1: Double = 440
        var wave: Int = 0           // 0 sine, 1 square, 2 saw, 3 triangle
        var noise: Double = 0       // 0..1 noise mix
        var vol: Double = 0.1
        var attack: Double = 0.005
        var lp: Double = 1          // one-pole lowpass coefficient (1 = open)
        var lpState: Double = 0
        var vibrato: Double = 0
        var flat = false            // hold full volume and cut off at the end (buzzers), instead of decaying
        var vibDepth: Double = 0.03
        var glideT: Double = 0      // >0: slide from f0 to f1 over this long, then hold (scoops, squeals)
        var phase: Double = 0
    }

    fileprivate final class State {
        var voices = [Voice](repeating: Voice(), count: 48)
        var pending: [Voice] = []
        var rngState: UInt32 = 0x1234_5678
        var time: Double = 0
        var humPhase: Double = 0, hum2Phase: Double = 0, sirenPhase: Double = 0
        var ventLP: Double = 0, ventLP2: Double = 0
        var siren: Double = 0, sirenTarget: Double = 0
        var meltdown: Double = 0, meltdownTarget: Double = 0
        var master: Double = 0.8
        var sfx: Double = 1
        var ambience: Double = 0.6
        var music: Double = 0.6
        var band: Band!
        var nextSpec: MusicSpec?
        var specDirty = false
        var bandCalls: [Int] = []      // 0 lick, 1 choir call, 2 choir answer
        var outVolume: Double = 0.2    // master, where there is no system mixer to apply it
    }

    #if canImport(AVFoundation)
    private let engine = AVAudioEngine()
    private var node: AVAudioSourceNode?
    #elseif os(Windows)
    private var out: WaveOut?
    #endif
    private let state = State()
    private let lock = TinyLock()
    private var rng = RNG(seed: 99)

    /// Mixes `frames` mono samples into `out`. Runs on the audio thread.
    fileprivate static func render(_ st: State, _ lk: TinyLock, _ out: UnsafeMutablePointer<Float>, _ frames: Int, _ sr: Double) {
        if lk.tryLock() {
            for v in st.pending {
                if let slot = st.voices.firstIndex(where: { !$0.active }) { st.voices[slot] = v }
            }
            st.pending.removeAll(keepingCapacity: true)
            if st.specDirty {
                st.specDirty = false
                if st.nextSpec?.id != st.band.spec?.id { st.band.start(st.nextSpec) }
                else if let ns = st.nextSpec { st.band.setIntensity(ns.intensity) }
            }
            for c in st.bandCalls { if c == 0 { st.band.lick() } else if c == 1 { st.band.choirCall() } else { st.band.choirAnswer() } }
            st.bandCalls.removeAll(keepingCapacity: true)
            lk.unlock()
        }
        let dt = 1.0 / sr
        for n in 0..<frames {
            st.time += dt
            st.siren += (st.sirenTarget - st.siren) * 0.0005
            st.meltdown += (st.meltdownTarget - st.meltdown) * 0.0005
            st.rngState ^= st.rngState << 13; st.rngState ^= st.rngState >> 17; st.rngState ^= st.rngState << 5
            let white = Double(st.rngState) / Double(UInt32.max) * 2 - 1

            // Ambience: reactor hum + air vents
            st.humPhase += 55 * dt
            st.hum2Phase += 110.4 * dt
            var amb = sin(2 * .pi * st.humPhase) * 0.035 + sin(2 * .pi * st.hum2Phase) * 0.018
            st.ventLP += 0.015 * (white - st.ventLP)
            st.ventLP2 += 0.05 * (st.ventLP - st.ventLP2)
            amb += st.ventLP2 * (0.22 + 0.08 * sin(st.time * 0.37))
            // Siren: sweeping two-tone
            if st.siren > 0.001 {
                let f = 520 + 260 * sin(2 * .pi * 0.7 * st.time)
                st.sirenPhase += f * dt
                let tri = abs(st.sirenPhase.truncatingRemainder(dividingBy: 1) * 4 - 2) - 1
                amb += tri * 0.05 * st.siren
            }
            // Meltdown klaxon
            if st.meltdown > 0.001 {
                let on = st.time.truncatingRemainder(dividingBy: 1.0) < 0.5
                let f: Double = on ? 330 : 247
                let sq: Double = sin(2 * .pi * f * st.time) > 0 ? 1 : -1
                amb += sq * 0.035 * st.meltdown
            }

            var s = 0.0
            // One-shot voices
            for i in st.voices.indices where st.voices[i].active { s += SynthAudio.render(&st.voices[i], white: white, dt: dt) }
            // The band
            let band = st.band!
            band.gain += ((band.spec != nil ? 1.0 : 0.0) - band.gain) * 0.00006
            let m = band.render(white: white)
            s += m * band.gain * st.music * SynthAudio.musicTrim
            out[n] = Float(tanh((s * st.sfx + amb * st.ambience) * st.master))
        }
    }

    init?() {
        #if canImport(AVFoundation)
        let out = engine.outputNode.inputFormat(forBus: 0)
        let sr = out.sampleRate > 0 ? out.sampleRate : 48_000
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sr, channels: 1) else { return nil }
        state.band = Band(sampleRate: sr)
        let st = state, lk = lock
        let node = AVAudioSourceNode(format: format) { _, _, frameCount, abl -> OSStatus in
            let buffers = UnsafeMutableAudioBufferListPointer(abl)
            guard let out = buffers[0].mData?.assumingMemoryBound(to: Float.self) else { return noErr }
            SynthAudio.render(st, lk, out, Int(frameCount), sr)
            for b in 1..<buffers.count {
                if let d = buffers[b].mData { memcpy(d, out, Int(frameCount) * MemoryLayout<Float>.size) }
            }
            return noErr
        }
        self.node = node
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
        engine.mainMixerNode.outputVolume = 0.2
        do { try engine.start() } catch { return nil }
        #elseif os(Windows)
        let sr = 48_000.0
        state.band = Band(sampleRate: sr)
        let st = state, lk = lock
        // the Mac's mixer applies the master volume after the synth; here it scales the samples
        guard let wo = WaveOut(sampleRate: Int(sr), fill: { buf, n in
            SynthAudio.render(st, lk, buf, n, sr)
            let m = Float(st.outVolume)
            for i in 0..<n { buf[i] *= m }
        }) else { return nil }
        out = wo
        #endif
    }

    /// Volumes are 0...1. Master drives the mixer output; sfx/ambience scale their buses.
    func setVolumes(master: Float, sfx: Float, ambience: Float, music: Float) {
        #if canImport(AVFoundation)
        engine.mainMixerNode.outputVolume = master
        #else
        state.outVolume = Double(master)
        #endif
        state.music = Double(music)
        state.sfx = Double(sfx)
        state.ambience = Double(ambience)
    }

    func setAmbience(siren: Bool, meltdown: Bool) {
        state.sirenTarget = siren ? 1 : 0
        state.meltdownTarget = meltdown ? 1 : 0
    }

    @inline(__always) fileprivate static func render(_ v: inout Voice, white: Double, dt: Double) -> Double {
        if v.delay > 0 { v.delay -= dt; return 0 }
        v.t += dt
        if v.t >= v.dur { v.active = false; return 0 }
        let k = v.glideT > 0 ? min(1, v.t / v.glideT) : v.t / v.dur
        var f = v.f0 > 0 && v.f1 > 0 ? v.f0 * pow(v.f1 / v.f0, k) : 0
        if v.vibrato > 0 { f *= 1 + v.vibDepth * sin(2 * .pi * v.vibrato * v.t) }
        v.phase += f * dt
        let ph = v.phase - floor(v.phase)
        var o: Double
        switch v.wave {
        case 1: o = ph < 0.5 ? 1 : -1
        case 2: o = ph * 2 - 1
        case 3: o = abs(ph * 4 - 2) - 1
        default: o = sin(2 * .pi * ph)
        }
        o = o * (1 - v.noise) + white * v.noise
        v.lpState += v.lp * (o - v.lpState)
        let env = v.t < v.attack ? v.t / v.attack : (v.flat ? min(1, (v.dur - v.t) / 0.012) : pow(1 - (v.t - v.attack) / max(v.dur - v.attack, 1e-4), 2))
        return v.lpState * env * v.vol
    }

    static let musicTrim = 0.28
    /// Renders the band offline (for previews and level checks), mono floats.
    static func renderMusic(_ spec: MusicSpec, seconds: Double, sampleRate sr: Double = 44_100, music: Double = 0.6) -> [Float] {
        let band = Band(sampleRate: sr)
        band.start(spec)
        var out = [Float](repeating: 0, count: Int(seconds * sr))
        var r: UInt32 = 0x1234_5678
        for n in out.indices {
            r ^= r << 13; r ^= r >> 17; r ^= r << 5
            let white = Double(r) / Double(UInt32.max) * 2 - 1
            band.gain += (1 - band.gain) * 0.00006
            out[n] = Float(tanh(band.render(white: white) * band.gain * music * musicTrim * 0.8))
        }
        return out
    }

    /// What the band should be playing (nil: fade out). Same id: only the intensity follows.
    func setMusic(_ spec: MusicSpec?) {
        lock.lock()
        if spec != state.nextSpec || (spec?.id != state.band.spec?.id) { state.nextSpec = spec; state.specDirty = true }
        lock.unlock()
    }

    private func pushBand(_ c: Int) {
        lock.lock()
        state.bandCalls.append(c)
        lock.unlock()
    }

    private func push(_ vs: [Voice]) {
        lock.lock()
        state.pending.append(contentsOf: vs)
        lock.unlock()
    }

    private func v(_ wave: Int, _ f0: Double, _ f1: Double, _ dur: Double, vol: Double, noise: Double = 0, lp: Double = 1,
                   attack: Double = 0.004, delay: Double = 0, vibrato: Double = 0) -> Voice {
        var x = Voice()
        x.active = true; x.wave = wave; x.f0 = f0; x.f1 = f1; x.dur = dur; x.vol = vol; x.noise = noise
        x.lp = lp; x.attack = attack; x.delay = delay; x.vibrato = vibrato
        return x
    }

    func play(_ s: SFX) {
        let p = Double(rng.range(0.92, 1.08))
        switch s {
        case .missile: push([v(1, 1500 * p, 320, 0.12, vol: 0.05, lp: 0.25), v(0, 900 * p, 200, 0.1, vol: 0.05)])
        case .beam: push([v(2, 180, 900, 0.65, vol: 0.06, noise: 0.25, lp: 0.12, attack: 0.05), v(0, 90, 120, 0.6, vol: 0.08, vibrato: 30)])
        case .nova: push([v(0, 170 * p, 38, 0.55, vol: 0.28), v(0, 0, 0, 0.35, vol: 0.12, noise: 1, lp: 0.05)])
        case .arc: push([v(0, 0, 0, 0.18, vol: 0.12, noise: 1, lp: 0.7), v(1, 2400 * p, 700, 0.15, vol: 0.03, lp: 0.4)])
        case .rift: push([v(0, 95 * p, 50, 0.9, vol: 0.14, attack: 0.08, vibrato: 7), v(3, 190, 100, 0.9, vol: 0.04, attack: 0.1)])
        case .hit: push([v(1, 320 * p, 140, 0.045, vol: 0.025, lp: 0.3)])
        case .kill: push([v(0, 520 * p, 80, 0.1, vol: 0.06), v(0, 0, 0, 0.06, vol: 0.03, noise: 1, lp: 0.3)])
        case .shatter:
            var vs = [v(0, 0, 0, 0.45, vol: 0.14, noise: 1, lp: 0.85)]
            for k in 0..<4 { vs.append(v(0, Double(rng.range(2400, 4200)), Double(rng.range(2000, 3800)), 0.25, vol: 0.025, delay: Double(k) * 0.04)) }
            push(vs)
        case .explosion: push([v(0, 0, 0, 0.8, vol: 0.38, noise: 1, lp: 0.06), v(0, 90 * p, 28, 0.6, vol: 0.32)])
        case .bigExplosion: push([v(0, 0, 0, 2.0, vol: 0.55, noise: 1, lp: 0.035), v(0, 65, 18, 1.8, vol: 0.5), v(0, 0, 0, 0.4, vol: 0.2, noise: 1, lp: 0.4)])
        case .gem: push([v(0, 1050 * p, 1500 * p, 0.06, vol: 0.035)])
        case .levelUp:
            push([523, 659, 784, 1047].enumerated().map { k, f in v(3, f, f, 0.35, vol: 0.06, delay: Double(k) * 0.07) })
        case .hurt: push([v(2, 130, 80, 0.16, vol: 0.09, lp: 0.15)])
        case .blink: push([v(0, 300, 2200, 0.2, vol: 0.08), v(0, 0, 0, 0.18, vol: 0.05, noise: 1, lp: 0.3, attack: 0.05)])
        case .door: push([v(0, 0, 0, 0.28, vol: 0.06, noise: 1, lp: 0.12, attack: 0.04), v(0, 140, 110, 0.12, vol: 0.03)])
        case .shutter: push([v(1, 72, 48, 0.4, vol: 0.12, lp: 0.08), v(0, 0, 0, 0.3, vol: 0.1, noise: 1, lp: 0.2)])
        case .turretShot: push([v(1, 950 * p, 420, 0.1, vol: 0.035, lp: 0.35)])
        case .chime: push([v(0, 880, 880, 0.6, vol: 0.07, attack: 0.01), v(0, 660, 660, 0.8, vol: 0.07, attack: 0.01, delay: 0.28)])
        case .breach: push([v(0, 0, 0, 1.8, vol: 0.22, noise: 1, lp: 0.5, attack: 0.02)])
        case .machineBreak: push([v(0, 0, 0, 0.3, vol: 0.12, noise: 1, lp: 0.3), v(1, 220, 55, 0.25, vol: 0.06, lp: 0.2)])
        case .coreHit: push([v(3, 140 * p, 120, 0.2, vol: 0.06, vibrato: 12)])
        case .ding:
            // lift chime: two soft bells
            push([v(3, 1175, 1175, 0.7, vol: 0.06, attack: 0.005), v(3, 880, 880, 0.9, vol: 0.06, attack: 0.005, delay: 0.22)])
        case .splat: push([v(0, 0, 0, 0.16, vol: 0.09, noise: 1, lp: 0.15), v(0, 240 * p, 70, 0.14, vol: 0.06)])
        case .cheer:
            // a little room-tone "hey!": a few voices and clinking glass
            var vs = [v(0, 0, 0, 0.5, vol: 0.05, noise: 1, lp: 0.08, attack: 0.08)]
            for k in 0..<3 { vs.append(v(2, Double(rng.range(220, 330)), Double(rng.range(260, 380)), 0.22, vol: 0.025, lp: 0.12, delay: Double(k) * 0.07)) }
            vs.append(v(0, 2600, 2600, 0.15, vol: 0.02, delay: 0.25)); vs.append(v(0, 3100, 3100, 0.12, vol: 0.018, delay: 0.32))
            push(vs)
        case .saxLick: pushBand(0)
        case .choirCall: pushBand(1)
        case .choirAnswer: pushBand(2)
        case .denied:
            // the airlock's access-denied buzzer: three deep flat buzzes, a 140 Hz square (its 420 Hz harmonic
            // keeps the bite), throbbing at 60 Hz (the 80/200 sidebands), a 70 Hz sub under it; 0.135 s each, 0.165 s apart
            push((0..<3).flatMap { k -> [Voice] in
                let d = Double(k) * 0.165
                var vs = [v(1, 140, 140, 0.135, vol: 0.055, lp: 0.45, attack: 0.004, delay: d),
                          v(0, 80, 80, 0.135, vol: 0.028, attack: 0.004, delay: d),
                          v(0, 200, 200, 0.135, vol: 0.028, attack: 0.004, delay: d),
                          v(0, 70, 70, 0.135, vol: 0.03, attack: 0.004, delay: d),
                          v(1, 420, 420, 0.135, vol: 0.012, lp: 0.3, attack: 0.004, delay: d)]
                for j in vs.indices { vs[j].flat = true }
                return vs
            })
        }
    }
}
