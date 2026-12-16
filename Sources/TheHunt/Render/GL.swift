// A minimal OpenGL 3.3 core binding: just the calls the renderer makes, looked up at runtime
// (wglGetProcAddress / opengl32.dll on Windows, the OpenGL framework on the Mac for the cross-check),
// so no GL headers or import libraries are needed.
#if os(Windows) || GLTEST
#if os(Windows)
import WinSDK
#else
import Darwin
#endif

typealias GLenum = UInt32
typealias GLuint = UInt32
typealias GLint = Int32
typealias GLsizei = Int32
typealias GLfloat = Float
typealias GLboolean = UInt8
typealias GLbitfield = UInt32
typealias GLsizeiptr = Int
typealias GLintptr = Int

enum GLC {
    static let TRIANGLES: GLenum = 0x0004, TRIANGLE_STRIP: GLenum = 0x0005
    static let BLEND: GLenum = 0x0BE2, DEPTH_TEST: GLenum = 0x0B71, CULL_FACE: GLenum = 0x0B44, SCISSOR_TEST: GLenum = 0x0C11
    static let SRC_ALPHA: GLenum = 0x0302, ONE_MINUS_SRC_ALPHA: GLenum = 0x0303, DST_COLOR: GLenum = 0x0306
    static let ZERO: GLenum = 0, ONE: GLenum = 1
    static let TEXTURE_2D: GLenum = 0x0DE1, TEXTURE0: GLenum = 0x84C0
    static let TEXTURE_MIN_FILTER: GLenum = 0x2801, TEXTURE_MAG_FILTER: GLenum = 0x2800
    static let TEXTURE_WRAP_S: GLenum = 0x2802, TEXTURE_WRAP_T: GLenum = 0x2803
    static let NEAREST: GLint = 0x2600, LINEAR: GLint = 0x2601, CLAMP_TO_EDGE: GLint = 0x812F
    static let RGBA: GLenum = 0x1908, RGBA8: GLint = 0x8058, UNSIGNED_BYTE: GLenum = 0x1401, FLOAT: GLenum = 0x1406
    static let UNPACK_ALIGNMENT: GLenum = 0x0CF5, PACK_ALIGNMENT: GLenum = 0x0D05
    static let FRAMEBUFFER: GLenum = 0x8D40, COLOR_ATTACHMENT0: GLenum = 0x8CE0, FRAMEBUFFER_COMPLETE: GLenum = 0x8CD5
    static let COLOR_BUFFER_BIT: GLbitfield = 0x4000
    static let VERTEX_SHADER: GLenum = 0x8B31, FRAGMENT_SHADER: GLenum = 0x8B30
    static let COMPILE_STATUS: GLenum = 0x8B81, LINK_STATUS: GLenum = 0x8B82
    static let ARRAY_BUFFER: GLenum = 0x8892, STREAM_DRAW: GLenum = 0x88E0
    static let VERSION: GLenum = 0x1F02, RENDERER: GLenum = 0x1F01
}

/// The function table. Fill it once a context is current.
struct GLFuncs {
    var GetString: @convention(c) (GLenum) -> UnsafePointer<UInt8>?
    var GetError: @convention(c) () -> GLenum
    var Viewport: @convention(c) (GLint, GLint, GLsizei, GLsizei) -> Void
    var ClearColor: @convention(c) (GLfloat, GLfloat, GLfloat, GLfloat) -> Void
    var Clear: @convention(c) (GLbitfield) -> Void
    var Enable: @convention(c) (GLenum) -> Void
    var Disable: @convention(c) (GLenum) -> Void
    var BlendFuncSeparate: @convention(c) (GLenum, GLenum, GLenum, GLenum) -> Void
    var GenTextures: @convention(c) (GLsizei, UnsafeMutablePointer<GLuint>) -> Void
    var DeleteTextures: @convention(c) (GLsizei, UnsafePointer<GLuint>) -> Void
    var BindTexture: @convention(c) (GLenum, GLuint) -> Void
    var ActiveTexture: @convention(c) (GLenum) -> Void
    var TexImage2D: @convention(c) (GLenum, GLint, GLint, GLsizei, GLsizei, GLint, GLenum, GLenum, UnsafeRawPointer?) -> Void
    var TexSubImage2D: @convention(c) (GLenum, GLint, GLint, GLint, GLsizei, GLsizei, GLenum, GLenum, UnsafeRawPointer?) -> Void
    var TexParameteri: @convention(c) (GLenum, GLenum, GLint) -> Void
    var PixelStorei: @convention(c) (GLenum, GLint) -> Void
    var ReadPixels: @convention(c) (GLint, GLint, GLsizei, GLsizei, GLenum, GLenum, UnsafeMutableRawPointer?) -> Void
    var Finish: @convention(c) () -> Void
    var GenFramebuffers: @convention(c) (GLsizei, UnsafeMutablePointer<GLuint>) -> Void
    var BindFramebuffer: @convention(c) (GLenum, GLuint) -> Void
    var FramebufferTexture2D: @convention(c) (GLenum, GLenum, GLenum, GLuint, GLint) -> Void
    var CheckFramebufferStatus: @convention(c) (GLenum) -> GLenum
    var CreateShader: @convention(c) (GLenum) -> GLuint
    var DeleteShader: @convention(c) (GLuint) -> Void
    var ShaderSource: @convention(c) (GLuint, GLsizei, UnsafePointer<UnsafePointer<CChar>?>?, UnsafePointer<GLint>?) -> Void
    var CompileShader: @convention(c) (GLuint) -> Void
    var GetShaderiv: @convention(c) (GLuint, GLenum, UnsafeMutablePointer<GLint>) -> Void
    var GetShaderInfoLog: @convention(c) (GLuint, GLsizei, UnsafeMutablePointer<GLsizei>?, UnsafeMutablePointer<CChar>) -> Void
    var CreateProgram: @convention(c) () -> GLuint
    var AttachShader: @convention(c) (GLuint, GLuint) -> Void
    var LinkProgram: @convention(c) (GLuint) -> Void
    var GetProgramiv: @convention(c) (GLuint, GLenum, UnsafeMutablePointer<GLint>) -> Void
    var GetProgramInfoLog: @convention(c) (GLuint, GLsizei, UnsafeMutablePointer<GLsizei>?, UnsafeMutablePointer<CChar>) -> Void
    var UseProgram: @convention(c) (GLuint) -> Void
    var GetUniformLocation: @convention(c) (GLuint, UnsafePointer<CChar>) -> GLint
    var Uniform4f: @convention(c) (GLint, GLfloat, GLfloat, GLfloat, GLfloat) -> Void
    var Uniform1i: @convention(c) (GLint, GLint) -> Void
    var GenVertexArrays: @convention(c) (GLsizei, UnsafeMutablePointer<GLuint>) -> Void
    var BindVertexArray: @convention(c) (GLuint) -> Void
    var GenBuffers: @convention(c) (GLsizei, UnsafeMutablePointer<GLuint>) -> Void
    var BindBuffer: @convention(c) (GLenum, GLuint) -> Void
    var BufferData: @convention(c) (GLenum, GLsizeiptr, UnsafeRawPointer?, GLenum) -> Void
    var BufferSubData: @convention(c) (GLenum, GLintptr, GLsizeiptr, UnsafeRawPointer?) -> Void
    var VertexAttribPointer: @convention(c) (GLuint, GLint, GLenum, GLboolean, GLsizei, UnsafeRawPointer?) -> Void
    var EnableVertexAttribArray: @convention(c) (GLuint) -> Void
    var VertexAttribDivisor: @convention(c) (GLuint, GLuint) -> Void
    var DrawArrays: @convention(c) (GLenum, GLint, GLsizei) -> Void
    var DrawArraysInstanced: @convention(c) (GLenum, GLint, GLsizei, GLsizei) -> Void

    struct Missing: Error { let name: String }

    /// Looks every function up; throws naming the first one the driver lacks.
    static func load() throws -> GLFuncs {
        func f<T>(_ name: String, _: T.Type) throws -> T {
            guard let p = GLFuncs.lookup(name) else { throw Missing(name: name) }
            return unsafeBitCast(p, to: T.self)
        }
        return GLFuncs(
            GetString: try f("glGetString", (@convention(c) (GLenum) -> UnsafePointer<UInt8>?).self),
            GetError: try f("glGetError", (@convention(c) () -> GLenum).self),
            Viewport: try f("glViewport", (@convention(c) (GLint, GLint, GLsizei, GLsizei) -> Void).self),
            ClearColor: try f("glClearColor", (@convention(c) (GLfloat, GLfloat, GLfloat, GLfloat) -> Void).self),
            Clear: try f("glClear", (@convention(c) (GLbitfield) -> Void).self),
            Enable: try f("glEnable", (@convention(c) (GLenum) -> Void).self),
            Disable: try f("glDisable", (@convention(c) (GLenum) -> Void).self),
            BlendFuncSeparate: try f("glBlendFuncSeparate", (@convention(c) (GLenum, GLenum, GLenum, GLenum) -> Void).self),
            GenTextures: try f("glGenTextures", (@convention(c) (GLsizei, UnsafeMutablePointer<GLuint>) -> Void).self),
            DeleteTextures: try f("glDeleteTextures", (@convention(c) (GLsizei, UnsafePointer<GLuint>) -> Void).self),
            BindTexture: try f("glBindTexture", (@convention(c) (GLenum, GLuint) -> Void).self),
            ActiveTexture: try f("glActiveTexture", (@convention(c) (GLenum) -> Void).self),
            TexImage2D: try f("glTexImage2D", (@convention(c) (GLenum, GLint, GLint, GLsizei, GLsizei, GLint, GLenum, GLenum, UnsafeRawPointer?) -> Void).self),
            TexSubImage2D: try f("glTexSubImage2D", (@convention(c) (GLenum, GLint, GLint, GLint, GLsizei, GLsizei, GLenum, GLenum, UnsafeRawPointer?) -> Void).self),
            TexParameteri: try f("glTexParameteri", (@convention(c) (GLenum, GLenum, GLint) -> Void).self),
            PixelStorei: try f("glPixelStorei", (@convention(c) (GLenum, GLint) -> Void).self),
            ReadPixels: try f("glReadPixels", (@convention(c) (GLint, GLint, GLsizei, GLsizei, GLenum, GLenum, UnsafeMutableRawPointer?) -> Void).self),
            Finish: try f("glFinish", (@convention(c) () -> Void).self),
            GenFramebuffers: try f("glGenFramebuffers", (@convention(c) (GLsizei, UnsafeMutablePointer<GLuint>) -> Void).self),
            BindFramebuffer: try f("glBindFramebuffer", (@convention(c) (GLenum, GLuint) -> Void).self),
            FramebufferTexture2D: try f("glFramebufferTexture2D", (@convention(c) (GLenum, GLenum, GLenum, GLuint, GLint) -> Void).self),
            CheckFramebufferStatus: try f("glCheckFramebufferStatus", (@convention(c) (GLenum) -> GLenum).self),
            CreateShader: try f("glCreateShader", (@convention(c) (GLenum) -> GLuint).self),
            DeleteShader: try f("glDeleteShader", (@convention(c) (GLuint) -> Void).self),
            ShaderSource: try f("glShaderSource", (@convention(c) (GLuint, GLsizei, UnsafePointer<UnsafePointer<CChar>?>?, UnsafePointer<GLint>?) -> Void).self),
            CompileShader: try f("glCompileShader", (@convention(c) (GLuint) -> Void).self),
            GetShaderiv: try f("glGetShaderiv", (@convention(c) (GLuint, GLenum, UnsafeMutablePointer<GLint>) -> Void).self),
            GetShaderInfoLog: try f("glGetShaderInfoLog", (@convention(c) (GLuint, GLsizei, UnsafeMutablePointer<GLsizei>?, UnsafeMutablePointer<CChar>) -> Void).self),
            CreateProgram: try f("glCreateProgram", (@convention(c) () -> GLuint).self),
            AttachShader: try f("glAttachShader", (@convention(c) (GLuint, GLuint) -> Void).self),
            LinkProgram: try f("glLinkProgram", (@convention(c) (GLuint) -> Void).self),
            GetProgramiv: try f("glGetProgramiv", (@convention(c) (GLuint, GLenum, UnsafeMutablePointer<GLint>) -> Void).self),
            GetProgramInfoLog: try f("glGetProgramInfoLog", (@convention(c) (GLuint, GLsizei, UnsafeMutablePointer<GLsizei>?, UnsafeMutablePointer<CChar>) -> Void).self),
            UseProgram: try f("glUseProgram", (@convention(c) (GLuint) -> Void).self),
            GetUniformLocation: try f("glGetUniformLocation", (@convention(c) (GLuint, UnsafePointer<CChar>) -> GLint).self),
            Uniform4f: try f("glUniform4f", (@convention(c) (GLint, GLfloat, GLfloat, GLfloat, GLfloat) -> Void).self),
            Uniform1i: try f("glUniform1i", (@convention(c) (GLint, GLint) -> Void).self),
            GenVertexArrays: try f("glGenVertexArrays", (@convention(c) (GLsizei, UnsafeMutablePointer<GLuint>) -> Void).self),
            BindVertexArray: try f("glBindVertexArray", (@convention(c) (GLuint) -> Void).self),
            GenBuffers: try f("glGenBuffers", (@convention(c) (GLsizei, UnsafeMutablePointer<GLuint>) -> Void).self),
            BindBuffer: try f("glBindBuffer", (@convention(c) (GLenum, GLuint) -> Void).self),
            BufferData: try f("glBufferData", (@convention(c) (GLenum, GLsizeiptr, UnsafeRawPointer?, GLenum) -> Void).self),
            BufferSubData: try f("glBufferSubData", (@convention(c) (GLenum, GLintptr, GLsizeiptr, UnsafeRawPointer?) -> Void).self),
            VertexAttribPointer: try f("glVertexAttribPointer", (@convention(c) (GLuint, GLint, GLenum, GLboolean, GLsizei, UnsafeRawPointer?) -> Void).self),
            EnableVertexAttribArray: try f("glEnableVertexAttribArray", (@convention(c) (GLuint) -> Void).self),
            VertexAttribDivisor: try f("glVertexAttribDivisor", (@convention(c) (GLuint, GLuint) -> Void).self),
            DrawArrays: try f("glDrawArrays", (@convention(c) (GLenum, GLint, GLsizei) -> Void).self),
            DrawArraysInstanced: try f("glDrawArraysInstanced", (@convention(c) (GLenum, GLint, GLsizei, GLsizei) -> Void).self))
    }

    #if os(Windows)
    nonisolated(unsafe) private static var opengl32: HMODULE? = nil
    static func lookup(_ name: String) -> UnsafeRawPointer? {
        // wglGetProcAddress serves 1.2+ only (and some drivers answer 1, 2, 3 or -1 for "no"); GL 1.1 lives in opengl32.dll
        if let p = wglGetProcAddress(name) {
            let v = Int(bitPattern: unsafeBitCast(p, to: UnsafeRawPointer.self))
            if v > 3 && v != -1 { return unsafeBitCast(p, to: UnsafeRawPointer.self) }
        }
        if opengl32 == nil { opengl32 = LoadLibraryA("opengl32.dll") }
        if let m = opengl32, let p = GetProcAddress(m, name) { return unsafeBitCast(p, to: UnsafeRawPointer.self) }
        return nil
    }
    #else
    nonisolated(unsafe) private static var lib: UnsafeMutableRawPointer? = nil
    static func lookup(_ name: String) -> UnsafeRawPointer? {
        if lib == nil { lib = dlopen("/System/Library/Frameworks/OpenGL.framework/OpenGL", RTLD_NOW) }
        return dlsym(lib, name).map { UnsafeRawPointer($0) }
    }
    #endif
}
#endif
