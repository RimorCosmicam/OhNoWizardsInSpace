import Foundation
#if os(Windows)
import WinSDK
#endif
struct S: Codable { var a: Int; var b: [String] }
let d = try! JSONEncoder().encode(S(a: 1, b: ["x"]))
print(String(data: d, encoding: .utf8)!)
print(String(format: "%.2f", 3.14159))
print(sin(Float(1)))
print(FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask))
#if os(Windows)
print(WAVE_FORMAT_PCM, WS_OVERLAPPEDWINDOW, PFD_SUPPORT_OPENGL)
let f: (HDC?) -> HGLRC? = wglCreateContext
let g = waveOutGetNumDevs()
print(g, f as Any)
#endif
