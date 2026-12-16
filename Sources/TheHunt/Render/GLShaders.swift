/// GLSL 3.30 versions of the Metal shaders in PixelShaders.swift (the Windows renderer, and the Mac
/// cross-check). Kept line for line with the Metal source: change one, change the other.
/// Every number in a float context is written as a float, so strict drivers accept it.
enum GLShaderSource {
    static let common = #"""
#version 330 core
uniform vec4 cam;     // camera x, y (snapped), virtual w, h
uniform vec4 misc;    // clock, scale, offsetX, offsetY
uniform vec4 misc2;   // hurt, alarm, dim, unused
uniform vec4 info;    // station w, h, tileSize, theme

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float bayer4(vec2 p) {
    int x = int(p.x) & 3, y = int(p.y) & 3;
    const float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
    return (m[y * 4 + x] + 0.5) / 16.0;
}

float vnoise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    float a = hash21(i), b = hash21(i + vec2(1.0, 0.0)), c = hash21(i + vec2(0.0, 1.0)), d = hash21(i + vec2(1.0, 1.0));
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fmodC(float a, float b) { return a - b * trunc(a / b); }

"""#

    static let fullscreenVertex = #"""
#version 330 core
out vec2 vUV;
void main() {
    vec2 p = vec2(float((gl_VertexID << 1) & 2), float(gl_VertexID & 2));
    gl_Position = vec4(p * 2.0 - 1.0, 0.0, 1.0);
    vUV = vec2(p.x, 1.0 - p.y);
}
"""#

    static let spriteVertex = #"""
#version 330 core
layout(location = 0) in vec4 iPosSize;
layout(location = 1) in vec4 iUV;
layout(location = 2) in vec4 iColor;
layout(location = 3) in vec4 iFx;
uniform vec4 cam;
out vec2 vUV;
out vec2 vLocal;
out vec4 vColor;
flat out vec4 vParams;
flat out vec4 vFx;
flat out vec2 vSize;
void main() {
    vec2 spos = iPosSize.xy, ssize = iPosSize.zw;
    vec2 corner = vec2(float(gl_VertexID & 1), float((gl_VertexID >> 1) & 1));
    vec2 vsize = cam.zw;
    vec2 v;
    if (iFx.w > 0.5) {
        vec2 tl = floor(spos + 0.5);
        v = tl + corner * ssize;
        gl_Position = vec4(v.x / vsize.x * 2.0 - 1.0, 1.0 - v.y / vsize.y * 2.0, 0.0, 1.0);
        vUV = vec2(mix(iUV.x, iUV.z, corner.x), mix(iUV.y, iUV.w, corner.y));
    } else {
        float rot = iFx.y;
        if (rot == 0.0) {
            vec2 bl = floor(spos - ssize * 0.5 - cam.xy + vsize * 0.5 + 0.5);
            v = bl + corner * ssize;
        } else {
            vec2 l = (corner - 0.5) * ssize;
            float c = cos(rot), sn = sin(rot);
            vec2 rel = vec2(l.x * c - l.y * sn, l.x * sn + l.y * c);
            v = floor(spos - cam.xy + vsize * 0.5 + 0.5) + rel;
        }
        gl_Position = vec4(v.x / vsize.x * 2.0 - 1.0, v.y / vsize.y * 2.0 - 1.0, 0.0, 1.0);
        vUV = vec2(mix(iUV.x, iUV.z, corner.x), mix(iUV.w, iUV.y, corner.y));
    }
    vLocal = corner * 2.0 - 1.0;
    vColor = iColor;
    vParams = iUV;
    vFx = iFx;
    vSize = ssize;
}
"""#

    /// Sprite fragment inputs plus fxShape (shared by the alpha and additive programs).
    static let spriteCommon = common + #"""
in vec2 vUV;
in vec2 vLocal;
in vec4 vColor;
flat in vec4 vParams;
flat in vec4 vFx;
flat in vec2 vSize;
uniform sampler2D atlas;
out vec4 fragColor;

// Metal's [[position]]: pixel centres, origin top-left
vec2 fragPos() { return vec2(gl_FragCoord.x, cam.w - gl_FragCoord.y); }

vec4 fxShape(float t, vec2 pix) {
    int mode = int(vFx.z + 0.5);
    vec2 l = vLocal;
    vec3 col = vColor.rgb;
    float a = 0.0;
    vec3 rgb = col;
    float seed = vParams.w;
    switch (mode) {
    case 2: { // magic missile: head + tapering trail (l.x along motion)
        vec2 hp = vec2(l.x - 0.55, l.y * 2.2);
        float head = 1.0 - smoothstep(0.2, 0.45, length(hp));
        float trail = (1.0 - smoothstep(0.0, 0.5, abs(l.y) * 2.2 / max(0.05, (l.x + 1.0) * 0.6))) * smoothstep(-1.0, 0.4, l.x) * 0.7;
        float k = max(head, trail);
        a = k > 0.7 ? 1.0 : (k > 0.35 ? 0.6 : (k > 0.12 ? 0.3 : 0.0));
        rgb = mix(col, vec3(1.0), step(0.9, head));
        break;
    }
    case 3: { // orb
        float r = length(l);
        a = r < 0.45 ? 1.0 : (r < 0.75 ? 0.55 : (r < 1.0 ? 0.2 : 0.0));
        rgb = mix(col, vec3(1.0), step(r, 0.3));
        break;
    }
    case 4: { // disintegrate beam
        float ay = abs(l.y);
        float flick = vnoise(vec2(l.x * 18.0 - t * 30.0, seed * 10.0));
        float core = ay < 0.18 ? 1.0 : 0.0;
        float body = ay < 0.45 + flick * 0.3 ? 1.0 : 0.0;
        float halo = ay < 0.9 * (0.6 + flick * 0.4) ? 1.0 : 0.0;
        float fade = smoothstep(1.0, 0.85, l.x);
        a = max(core, max(body * 0.65, halo * 0.25)) * fade;
        rgb = mix(col, vec3(1.0), core);
        break;
    }
    case 5: { // ring (repulse / teleport wave)
        float r = length(l);
        float th = vParams.x;
        float d = abs(r - (1.0 - th));
        float n = vnoise(vec2(atan(l.y, l.x) * 6.0, t * 6.0 + seed * 9.0));
        a = d < th * (0.6 + 0.5 * n) ? (d < th * 0.3 ? 1.0 : 0.5) : 0.0;
        a *= vParams.y;
        rgb = mix(col, vec3(1.0), step(d, th * 0.25));
        break;
    }
    case 6: { // lightning arc: jagged path along l.x
        float hw = vSize.y * 0.5;
        float x01 = l.x * 0.5 + 0.5;
        float seg = floor(x01 * 9.0);
        float fr = fract(x01 * 9.0);
        float n0 = hash21(vec2(seg, seed * 37.0 + floor(t * 20.0))) - 0.5;
        float n1 = hash21(vec2(seg + 1.0, seed * 37.0 + floor(t * 20.0))) - 0.5;
        float env = sin(x01 * 3.14159);
        float path = mix(n0, n1, fr) * hw * 1.4 * env;
        float d = abs(l.y * hw - path);
        a = d < 0.8 ? 1.0 : (d < 2.2 ? 0.45 : 0.0);
        rgb = mix(col, vec3(1.0), step(d, 0.8));
        break;
    }
    case 8: { // soft glow, banded
        float r = length(l);
        float k = max(0.0, 1.0 - r);
        k = k * k;
        a = k > 0.5 ? 0.55 : (k > 0.2 ? 0.3 : (k > 0.04 ? 0.12 : 0.0));
        break;
    }
    case 9: { // fireball: flaming head with trail
        vec2 hp = vec2(l.x - 0.45, l.y * 1.6);
        float r = length(hp);
        float n = vnoise(pix * 0.6 + vec2(-t * 20.0, seed * 50.0));
        float head = 1.0 - smoothstep(0.2, 0.55 + n * 0.15, r);
        float trail = (1.0 - smoothstep(0.0, 0.55, abs(l.y) * 1.6 / max(0.05, (l.x + 1.0) * 0.55))) * smoothstep(-1.0, 0.3, l.x) * (0.5 + n * 0.6);
        float k = max(head, trail);
        a = k > 0.15 ? 1.0 : 0.0;
        rgb = k > 0.8 ? vec3(1.0, 0.95, 0.7) : (k > 0.5 ? vec3(1.0, 0.75, 0.2) : (k > 0.3 ? vec3(1.0, 0.45, 0.1) : vec3(0.75, 0.18, 0.05)));
        break;
    }
    case 10: { // enemy laser bolt
        vec2 q = vec2(l.x, l.y * 2.5);
        float d = length(vec2(max(abs(q.x) - 0.5, 0.0), q.y));
        a = d < 0.35 ? 1.0 : (d < 0.7 ? 0.5 : 0.0);
        rgb = mix(col, vec3(1.0), step(d, 0.3));
        break;
    }
    case 11: { // explosion
        float p = vParams.x;
        float r = length(l);
        float n = vnoise(pix * 0.35 + seed * 40.0);
        float edge = mix(0.35, 1.0, sqrt(p)) * (0.85 + 0.25 * n);
        float k = r < edge ? 1.0 - r / edge : 0.0;
        float fade = 1.0 - p;
        k *= fade;
        a = k > 0.05 ? 1.0 : 0.0;
        rgb = k > 0.6 ? vec3(1.0, 1.0, 0.85) : (k > 0.35 ? vec3(1.0, 0.8, 0.3) : (k > 0.15 ? vec3(1.0, 0.45, 0.12) : vec3(0.6, 0.2, 0.08)));
        break;
    }
    case 14: { // cone flash (params.x = half angle, l.x along the cone)
        float r = length(l);
        float ang = abs(atan(l.y, l.x));
        float hang = vParams.x;
        if (r > 1.0 || ang > hang) break;
        float edge = 1.0 - ang / hang;
        float k = 1.0 - r * 0.7;
        a = (edge < 0.1 || r > 0.93) ? 0.95 : (k > 0.7 ? 0.7 : (k > 0.5 ? 0.45 : 0.25));
        if (hash21(floor(pix) + floor(t * 12.0)) > 0.96) { rgb = vec3(1.0); a = 1.0; }
        break;
    }
    case 15: { // round enemy bullet: hot core, coloured body, dark rim
        float r = length(l);
        if (r > 1.0) break;
        a = 1.0;
        rgb = r < 0.42 ? vec3(1.0, 0.97, 0.9) : (r < 0.76 ? col : col * 0.3);
        break;
    }
    case 12: { // teleporter shimmer
        float r = length(l);
        float ang = atan(l.y, l.x);
        float ring = abs(r - 0.92) < 0.04 ? 1.0 : 0.0;
        float runes = step(0.6, fract(ang * 2.546 + t * 0.4)) * (abs(r - 0.84) < 0.035 ? 1.0 : 0.0);
        float inner = abs(r - 0.45) < 0.03 ? 1.0 : 0.0;
        float sparkle = (hash21(floor(pix) + floor(t * 8.0)) > 0.985 && r < 0.95) ? 1.0 : 0.0;
        a = max(max(ring, runes) * (0.5 + 0.5 * sin(t * 3.0)), max(inner * 0.6, sparkle)) * vColor.a;
        break;
    }
    case 16: { // hex sigil (params: pulse, spin, improved)
        float R = vSize.x * 0.5;
        vec2 q = floor(l * R) / R;
        float r = length(q);
        if (r > 1.0) break;
        float px = 1.0 / R;
        float pulse = vParams.x, spin = vParams.y;
        float ang = atan(q.y, q.x);
        float k = 0.07;
        if (abs(r - 0.97) < px * 0.9) k = 0.75;
        if (abs(r - 0.86) < px * 0.7) k = 0.5;
        if (r > 0.875 && r < 0.955) {
            float s = (ang + spin * 0.25) / 6.28318 * 72.0;
            float ci = floor(s), sub = fract(s);
            float rr = floor((r - 0.875) / 0.027);
            if (sub > 0.2 && sub < 0.8 && hash21(vec2(ci, rr + 3.0)) > 0.45) k = 0.42;
            if (fmodC(ci, 9.0) < 1.0) k = (sub > 0.3 && sub < 0.7) ? 0.6 : k;
        }
        if (r < 0.78) {
            for (int i = 0; i < 6; i++) {
                float th = spin * 0.3 + float(i) * 1.0472;
                float d = abs(dot(q, vec2(cos(th), sin(th))) - 0.39);
                if (d < px * 0.8) k = max(k, 0.45);
            }
        }
        if (abs(r - 0.39) < px * 0.7) k = max(k, 0.4);
        float gold = 0.0;
        if (vParams.z > 0.5) {
            if (r < 0.39) {
                for (int i = 0; i < 6; i++) {
                    float th = -spin * 0.6 + float(i) * 1.0472 + 0.5236;
                    float d = abs(dot(q, vec2(cos(th), sin(th))) - 0.195);
                    if (d < px * 0.8) { k = max(k, 0.6); gold = 1.0; }
                }
            }
            if (abs(r - 0.915) < px * 0.7) { k = max(k, 0.55); gold = 1.0; }
            if (r > 0.875 && r < 0.955 && k >= 0.42) gold = 1.0;
            if (r < 0.12) { k = max(k, 0.35 + 0.25 * sin(t * 4.0)); gold = 1.0; }
        }
        float wave = (1.0 - pulse) * 0.97;
        if (pulse > 0.02 && abs(r - wave) < px * 1.6) k = max(k, 0.9 * pulse + 0.2);
        k *= 0.55 + 0.6 * pulse;
        a = k * vColor.a;
        rgb = mix(col, vec3(1.0, 0.92, 1.0), step(0.5, k) * 0.45);
        rgb = mix(rgb, vec3(1.0, 0.8, 0.4), gold * 0.75);
        if (vParams.z > 0.5 && hash21(floor(pix * 0.5) + floor(t * 6.0)) > 0.992 && r < 0.95) { a = 0.8; rgb = vec3(1.0, 0.7, 1.0); }
        break;
    }
    default: break;
    }
    return vec4(rgb, a);
}

"""#

    static let spriteFragment = spriteCommon + #"""
void main() {
    int mode = int(vFx.z + 0.5);
    vec2 fpos = fragPos();
    vec4 c;
    if (mode == 0) {
        c = texture(atlas, vUV) * vColor;
        c.rgb = mix(c.rgb, vec3(1.0), vFx.x);
    } else if (mode == 1) {
        c = vColor;
    } else if (mode == 7) {
        vec2 l = vLocal;
        float r = length(l);
        if (r > 1.0) discard;
        float ang = atan(l.y, l.x);
        float sw = sin(ang * 3.0 + r * 9.0 - misc.x * 4.0 + vParams.w * 6.0);
        vec3 deep = vec3(0.05, 0.02, 0.1);
        vec3 arm = vColor.rgb;
        float k = sw > 0.55 ? 1.0 : (sw > 0.1 ? 0.5 : 0.0);
        vec3 rgb = mix(deep, arm * 0.7, k * (1.0 - r));
        if (r > 0.86) rgb = arm;
        if (hash21(floor(fpos) + floor(misc.x * 4.0)) > 0.97) rgb = vec3(1.0);
        c = vec4(rgb, vColor.a * (r > 0.86 ? 1.0 : 0.85));
    } else if (mode == 13) {
        vec2 l = vLocal;
        float r = length(l);
        float n = vnoise(l * 2.5 + vParams.w * 7.0);
        float edge = 0.72 + 0.28 * n;
        if (r > edge) discard;
        c = vColor;
        if (r > edge - 0.14) c.rgb *= 0.72;
        if (l.y < -0.15 && l.y > -0.3 && l.x > -0.35 && l.x < 0.05) c.rgb = mix(c.rgb, vec3(1.0), 0.45);
        if (hash21(floor(fpos) + floor(misc.x * 2.0)) > 0.985) c.rgb = mix(c.rgb, vec3(1.0), 0.6);
    } else if (mode == 21) {
        vec2 p = vLocal * vSize * 0.5;
        float hw = max(1.0, vSize.y * 0.5), hl = max(0.0, vSize.x * 0.5 - hw);
        float dx = max(abs(p.x) - hl, 0.0);
        float d = length(vec2(dx, p.y)) / hw;
        vec2 sp = floor(fpos);
        float edge = 0.78 + 0.22 * vnoise(sp * 0.09 + vParams.w * 3.0);
        if (d > edge) discard;
        c = vColor;
        float n = vnoise(sp * 0.2);
        if (n > 0.68) c.rgb *= 0.82;
        if (d > edge - 0.12) c.rgb *= 0.78;
        if (abs(p.y) < hw * 0.22 && n < 0.55) c.rgb = mix(c.rgb, vec3(0.92, 1.0, 0.85), 0.35);
        if (hash21(sp + floor(misc.x * 2.0)) > 0.988) c.rgb = mix(c.rgb, vec3(1.0), 0.7);
    } else {
        c = fxShape(misc.x, fpos);
        c.a *= vColor.a;
    }
    if (c.a < 0.01) discard;
    fragColor = c;
}
"""#

    static let additiveFragment = spriteCommon + #"""
void main() {
    int mode = int(vFx.z + 0.5);
    vec4 c;
    if (mode == 0) {
        c = texture(atlas, vUV) * vColor;
    } else if (mode == 1) {
        c = vColor;
    } else {
        c = fxShape(misc.x, fragPos());
        c.a *= vColor.a;
    }
    if (c.a < 0.01) discard;
    fragColor = vec4(c.rgb * c.a, 0.0);
}
"""#

    static let spaceFragment = common + #"""
in vec2 vUV;
out vec4 fragColor;
void main() {
    vec2 vsize = cam.zw;
    vec2 pix = floor(vUV * vsize);
    pix.y = vsize.y - 1.0 - pix.y;
    int theme = int(info.w + 0.5);
    vec3 col = theme == 7 ? vec3(0.012, 0.004, 0.006) : vec3(0.012, 0.012, 0.03);
    vec3 nebA = theme == 0 ? vec3(0.06, 0.03, 0.015) : (theme == 1 ? vec3(0.015, 0.05, 0.055) : vec3(0.01, 0.02, 0.06));
    vec3 nebB = theme == 0 ? vec3(0.03, 0.02, 0.012) : (theme == 1 ? vec3(0.04, 0.015, 0.05) : vec3(0.03, 0.02, 0.045));
    if (theme == 5) { nebA = vec3(0.02, 0.045, 0.06); nebB = vec3(0.03, 0.04, 0.05); }
    if (theme == 6) { nebA = vec3(0.05, 0.02, 0.04); nebB = vec3(0.045, 0.03, 0.015); }
    if (theme == 7) { nebA = vec3(0.075, 0.006, 0.01); nebB = vec3(0.035, 0.0, 0.008); }
    if (theme == 8) { nebA = vec3(0.065, 0.025, 0.006); nebB = vec3(0.04, 0.012, 0.0); }
    if (theme == 9) { nebA = vec3(0.015, 0.045, 0.03); nebB = vec3(0.04, 0.035, 0.01); }
    vec2 np = (pix + cam.xy * 0.05) * 0.006;
    float n = vnoise(np) * 0.6 + vnoise(np * 2.3) * 0.4;
    float neb = smoothstep(0.5, 0.85, n);
    float d = bayer4(pix);
    if (neb * 0.6 > d) col += nebA;
    if (neb * 0.3 > d) col += nebB;
    if (theme == 0) {
        vec2 ap = (pix + cam.xy * 0.22) * 0.02;
        float rock = vnoise(ap) * 0.65 + vnoise(ap * 2.7) * 0.35;
        if (rock > 0.7) {
            float edge = vnoise((ap + vec2(-0.05, 0.05)));
            col = mix(vec3(0.07, 0.05, 0.04), vec3(0.14, 0.09, 0.06), step(edge, vnoise(ap)));
            if (rock < 0.72) col = vec3(0.04, 0.03, 0.025);
        }
    } else if (theme == 2) {
        vec2 pc = vec2(vsize.x * 1.05, -vsize.y * 0.9) + cam.xy * -0.02;
        float r = length(pix - pc);
        float R = vsize.y * 1.25;
        if (r < R) {
            float band = vnoise(vec2(pix.x * 0.01, pix.y * 0.04) + cam.xy * 0.0003);
            vec3 pl = mix(vec3(0.05, 0.08, 0.16), vec3(0.09, 0.13, 0.24), band);
            if (R - r < 3.0) pl = vec3(0.3, 0.45, 0.8);
            else if ((R - r) * 0.05 < d * 0.6) pl += vec3(0.05, 0.08, 0.15);
            col = pl;
        }
    } else if (theme == 5) {
        vec2 hc = vec2(vsize.x * 0.78, vsize.y * 0.8) + cam.xy * -0.03;
        vec2 dir = normalize(vec2(0.9, 0.42));
        vec2 q = pix - hc;
        float along = dot(q, dir), perp = abs(dot(q, vec2(-dir.y, dir.x)));
        float len = vsize.x * 0.55, wid = 2.0 + along * 0.09;
        if (along > 0.0 && along < len && perp < wid) {
            float k = (1.0 - along / len) * (1.0 - perp / wid);
            if (k * 0.9 > d) col += vec3(0.07, 0.11, 0.13);
            if (k * 0.5 > d) col += vec3(0.05, 0.07, 0.08);
        }
        float hr = length(q);
        if (hr < 3.5) col = vec3(0.72, 0.86, 0.92);
        else if (hr < 6.0 && (6.0 - hr) * 0.25 > d) col += vec3(0.12, 0.18, 0.2);
    } else if (theme == 6) {
        vec2 pc = vec2(vsize.x * 0.12, vsize.y * 0.86) + cam.xy * -0.02;
        float R = vsize.y * 0.22;
        float r = length(pix - pc);
        if (r < R) {
            float band = fmodC(floor((pix.y - pc.y + R) / (R * 0.18)), 2.0);
            vec3 pl = band < 1.0 ? vec3(0.2, 0.09, 0.08) : vec3(0.23, 0.17, 0.11);
            if (dot(normalize(pix - pc), vec2(-0.6, 0.8)) < -0.2 && (r / R) > d * 0.5 + 0.55) pl *= 0.45;
            col = pl;
        }
    } else if (theme == 7) {
        vec2 pc = vec2(-vsize.x * 0.1, -vsize.y * 1.0) + cam.xy * -0.02;
        float r = length(pix - pc);
        float R = vsize.y * 1.3;
        if (r < R) {
            float band = vnoise(vec2(pix.x * 0.008, pix.y * 0.05) + cam.xy * 0.0003);
            vec3 pl = mix(vec3(0.07, 0.012, 0.014), vec3(0.14, 0.02, 0.022), band);
            if (R - r < 3.0) pl = vec3(0.5, 0.07, 0.05);
            else if ((R - r) * 0.05 < d * 0.6) pl += vec3(0.1, 0.012, 0.01);
            col = pl;
        }
    } else if (theme == 8) {
        vec2 pc = vec2(vsize.x * 0.55, -vsize.y * 1.15) + cam.xy * -0.02;
        float r = length(pix - pc);
        float R = vsize.y * 1.4;
        if (r < R) {
            vec2 lp = (pix + cam.xy * -0.02) * 0.02;
            float n2 = vnoise(lp) * 0.6 + vnoise(lp * 2.1) * 0.4;
            vec3 pl = mix(vec3(0.06, 0.035, 0.03), vec3(0.1, 0.055, 0.04), step(0.5, vnoise(lp * 3.0)));
            float seam = abs(n2 - 0.5);
            if (seam < 0.025) pl = vec3(0.55, 0.2, 0.05);
            else if (seam < 0.05 && seam * 14.0 < d) pl = vec3(0.3, 0.09, 0.02);
            if (R - r < 3.0) pl = vec3(0.6, 0.26, 0.08);
            col = pl;
        }
    } else if (theme == 9) {
        vec2 p = pix + floor(cam.xy * 0.08);
        vec2 cid = floor(p / 72.0);
        float h = hash21(cid + 51.0);
        if (h > 0.72) {
            vec2 o = cid * 72.0 + floor(vec2(hash21(cid + 2.3), hash21(cid + 5.9)) * 50.0);
            vec2 q = p - o;
            float L = 8.0 + floor(h * 10.0);
            if (q.x >= 0.0 && q.x < L && q.y >= 0.0 && q.y < 2.0) col = vec3(0.09, 0.11, 0.1);
            if (q.x >= 2.0 && q.x < L - 3.0 && q.y == 2.0) col = vec3(0.07, 0.085, 0.08);
            if (q.x == L - 1.0 && q.y == 0.0 && sin(misc.x * 2.0 + h * 30.0) > 0.3) col = vec3(0.5, 0.75, 0.45);
        }
    }
    for (int layer = 0; layer < 3; layer++) {
        float par = 0.1 + 0.15 * float(layer);
        vec2 p = pix + floor(cam.xy * par);
        float cell = 6.0 + float(layer) * 4.0;
        vec2 cid = floor(p / cell);
        float h = hash21(cid + float(layer) * 17.0);
        if (h > 0.86) {
            vec2 sp = cid * cell + floor(vec2(hash21(cid + 3.1), hash21(cid + 7.7)) * cell);
            if (all(equal(p, sp))) {
                float tw = 0.6 + 0.4 * sin(misc.x * (1.0 + h * 3.0) + h * 40.0);
                vec3 sc = h > 0.97 ? vec3(1.0, 0.85, 0.6) : (h > 0.93 ? vec3(0.7, 0.8, 1.0) : vec3(0.85));
                col += sc * tw * (0.35 + 0.25 * float(layer));
            }
        }
    }
    fragColor = vec4(col, 1.0);
}
"""#

    static let lightFragment = common + #"""
in vec2 vUV;
uniform sampler2D lightTex;
out vec4 fragColor;
void main() {
    vec2 vsize = cam.zw;
    vec2 pix = floor(vUV * vsize) + 0.5;
    vec2 world = cam.xy + vec2(pix.x - vsize.x * 0.5, (vsize.y - pix.y) - vsize.y * 0.5);
    vec2 tuv = world / (info.z * info.xy);
    vec3 l = texture(lightTex, tuv).rgb * 2.0;
    float b = bayer4(pix);
    vec3 q = floor(l * 10.0 + b) / 10.0;
    fragColor = vec4(min(q, vec3(1.6)), 1.0);
}
"""#

    /// The scene target is stored bottom-up in GL, so the lookup flips v (the vignette maths keeps Metal's uv).
    static let upscaleFragment = common + #"""
in vec2 vUV;
uniform sampler2D scene;
out vec4 fragColor;
void main() {
    vec4 c = texture(scene, vec2(vUV.x, 1.0 - vUV.y));
    vec2 q = vUV - 0.5;
    float vig = 1.0 - dot(q, q) * 0.55;
    vec3 rgb = c.rgb * vig;
    float hurt = misc2.x;
    if (hurt > 0.0) {
        float edge = smoothstep(0.15, 0.5, length(q));
        rgb = mix(rgb, vec3(0.7, 0.05, 0.05), edge * hurt * 0.6);
    }
    fragColor = vec4(rgb, 1.0);
}
"""#
}
