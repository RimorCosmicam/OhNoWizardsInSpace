/// Metal source, compiled at runtime. Everything renders into a low-resolution "virtual pixel"
/// target and is upscaled with nearest filtering, so procedural effects come out pixelated too.
enum ShaderSource {
    static let code = #"""
#include <metal_stdlib>
using namespace metal;

struct Uniforms {
    float4 cam;     // camera x, y (snapped), virtual w, h
    float4 misc;    // clock, scale, offsetX, offsetY
    float4 misc2;   // hurt, alarm, dim, unused
    float4 info;    // station w, h, tileSize, unused
};

struct Inst {
    float2 pos;     // centre (world, y up) or top-left (screen, y down)
    float2 size;
    float4 uv;      // atlas rect u0 v0 u1 v1 (v0 = top) / procedural params
    float4 color;
    float4 fx;      // flash, rotation, mode, space
};

struct VOut {
    float4 position [[position]];
    float2 uv;
    float2 local;
    float4 color;
    float4 params;
    float4 fx;
    float2 size;
};

static float hash21(float2 p) {
    p = fract(p * float2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

static float bayer4(float2 p) {
    int x = int(p.x) & 3, y = int(p.y) & 3;
    const float m[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5};
    return (m[y * 4 + x] + 0.5) / 16.0;
}

static float vnoise(float2 p) {
    float2 i = floor(p), f = fract(p);
    float a = hash21(i), b = hash21(i + float2(1, 0)), c = hash21(i + float2(0, 1)), d = hash21(i + float2(1, 1));
    float2 u = f * f * (3 - 2 * f);
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// MARK: Fullscreen helpers

struct FOut { float4 position [[position]]; float2 uv; };

vertex FOut fullscreenVertex(uint vid [[vertex_id]]) {
    float2 p = float2((vid << 1) & 2, vid & 2);
    FOut o;
    o.position = float4(p * 2 - 1, 0, 1);
    o.uv = float2(p.x, 1 - p.y);
    return o;
}

// MARK: Sprites

vertex VOut spriteVertex(uint vid [[vertex_id]], uint iid [[instance_id]],
                         const device Inst* insts [[buffer(0)]],
                         constant Uniforms& u [[buffer(1)]]) {
    Inst s = insts[iid];
    float2 corner = float2(vid & 1, (vid >> 1) & 1);
    float2 vsize = u.cam.zw;
    VOut o;
    float2 v;
    if (s.fx.w > 0.5) {
        // screen space, y down, top-left anchored
        float2 tl = floor(s.pos + 0.5);
        v = tl + corner * s.size;
        o.position = float4(v.x / vsize.x * 2 - 1, 1 - v.y / vsize.y * 2, 0, 1);
        o.uv = float2(mix(s.uv.x, s.uv.z, corner.x), mix(s.uv.y, s.uv.w, corner.y));
    } else {
        float rot = s.fx.y;
        float2 rel;
        if (rot == 0) {
            float2 bl = floor(s.pos - s.size * 0.5 - u.cam.xy + vsize * 0.5 + 0.5);
            v = bl + corner * s.size;
        } else {
            float2 l = (corner - 0.5) * s.size;
            float c = cos(rot), sn = sin(rot);
            rel = float2(l.x * c - l.y * sn, l.x * sn + l.y * c);
            v = floor(s.pos - u.cam.xy + vsize * 0.5 + 0.5) + rel;
        }
        o.position = float4(v.x / vsize.x * 2 - 1, v.y / vsize.y * 2 - 1, 0, 1);
        o.uv = float2(mix(s.uv.x, s.uv.z, corner.x), mix(s.uv.w, s.uv.y, corner.y));
    }
    o.local = corner * 2 - 1;
    o.color = s.color;
    o.params = s.uv;
    o.fx = s.fx;
    o.size = s.size;
    return o;
}

static float4 fxShape(VOut in, float t, float2 pix) {
    int mode = int(in.fx.z + 0.5);
    float2 l = in.local;
    float3 col = in.color.rgb;
    float a = 0;
    float3 rgb = col;
    float seed = in.params.w;
    switch (mode) {
    case 2: { // magic missile: head + tapering trail (l.x along motion)
        float2 hp = float2(l.x - 0.55, l.y * 2.2);
        float head = 1 - smoothstep(0.2, 0.45, length(hp));
        float trail = (1 - smoothstep(0.0, 0.5, abs(l.y) * 2.2 / max(0.05, (l.x + 1) * 0.6))) * smoothstep(-1.0, 0.4, l.x) * 0.7;
        float k = max(head, trail);
        a = k > 0.7 ? 1 : (k > 0.35 ? 0.6 : (k > 0.12 ? 0.3 : 0));
        rgb = mix(col, float3(1), step(0.9, head));
        break;
    }
    case 3: { // orb
        float r = length(l);
        a = r < 0.45 ? 1 : (r < 0.75 ? 0.55 : (r < 1 ? 0.2 : 0));
        rgb = mix(col, float3(1), step(r, 0.3));
        break;
    }
    case 4: { // disintegrate beam
        float ay = abs(l.y);
        float flick = vnoise(float2(l.x * 18 - t * 30, seed * 10));
        float core = ay < 0.18 ? 1 : 0;
        float body = ay < 0.45 + flick * 0.3 ? 1 : 0;
        float halo = ay < 0.9 * (0.6 + flick * 0.4) ? 1 : 0;
        float fade = smoothstep(1.0, 0.85, l.x);
        a = max(core, max(body * 0.65, halo * 0.25)) * fade;
        rgb = mix(col, float3(1), core);
        break;
    }
    case 5: { // ring (repulse / teleport wave)
        float r = length(l);
        float th = in.params.x;
        float d = abs(r - (1 - th));
        float n = vnoise(float2(atan2(l.y, l.x) * 6, t * 6 + seed * 9));
        a = d < th * (0.6 + 0.5 * n) ? (d < th * 0.3 ? 1 : 0.5) : 0;
        a *= in.params.y;
        rgb = mix(col, float3(1), step(d, th * 0.25));
        break;
    }
    case 6: { // lightning arc: jagged path along l.x
        float hw = in.size.y * 0.5;
        float x01 = l.x * 0.5 + 0.5;
        float seg = floor(x01 * 9);
        float fr = fract(x01 * 9);
        float n0 = hash21(float2(seg, seed * 37 + floor(t * 20))) - 0.5;
        float n1 = hash21(float2(seg + 1, seed * 37 + floor(t * 20))) - 0.5;
        float env = sin(x01 * 3.14159);
        float path = mix(n0, n1, fr) * hw * 1.4 * env;
        float d = abs(l.y * hw - path);
        a = d < 0.8 ? 1 : (d < 2.2 ? 0.45 : 0);
        rgb = mix(col, float3(1), step(d, 0.8));
        break;
    }
    case 8: { // soft glow, banded
        float r = length(l);
        float k = max(0.0, 1 - r);   // clamp: squaring a negative made every glow fill its square
        k = k * k;
        a = k > 0.5 ? 0.55 : (k > 0.2 ? 0.3 : (k > 0.04 ? 0.12 : 0));
        break;
    }
    case 9: { // fireball: flaming head with trail
        float2 hp = float2(l.x - 0.45, l.y * 1.6);
        float r = length(hp);
        float n = vnoise(pix * 0.6 + float2(-t * 20, seed * 50));
        float head = 1 - smoothstep(0.2, 0.55 + n * 0.15, r);
        float trail = (1 - smoothstep(0.0, 0.55, abs(l.y) * 1.6 / max(0.05, (l.x + 1) * 0.55))) * smoothstep(-1.0, 0.3, l.x) * (0.5 + n * 0.6);
        float k = max(head, trail);
        a = k > 0.15 ? 1 : 0;
        rgb = k > 0.8 ? float3(1, 0.95, 0.7) : (k > 0.5 ? float3(1, 0.75, 0.2) : (k > 0.3 ? float3(1, 0.45, 0.1) : float3(0.75, 0.18, 0.05)));
        break;
    }
    case 10: { // enemy laser bolt
        float2 q = float2(l.x, l.y * 2.5);
        float d = length(float2(max(abs(q.x) - 0.5, 0.0), q.y));
        a = d < 0.35 ? 1 : (d < 0.7 ? 0.5 : 0);
        rgb = mix(col, float3(1), step(d, 0.3));
        break;
    }
    case 11: { // explosion
        float p = in.params.x;
        float r = length(l);
        float n = vnoise(pix * 0.35 + seed * 40);
        float edge = mix(0.35, 1.0, sqrt(p)) * (0.85 + 0.25 * n);
        float k = r < edge ? 1 - r / edge : 0;
        float fade = 1 - p;
        k *= fade;
        a = k > 0.05 ? 1 : 0;
        rgb = k > 0.6 ? float3(1, 1, 0.85) : (k > 0.35 ? float3(1, 0.8, 0.3) : (k > 0.15 ? float3(1, 0.45, 0.12) : float3(0.6, 0.2, 0.08)));
        break;
    }
    case 14: { // cone flash (params.x = half angle, l.x along the cone)
        float r = length(l);
        float ang = abs(atan2(l.y, l.x));
        float hang = in.params.x;
        if (r > 1 || ang > hang) break;
        float edge = 1 - ang / hang;
        float k = 1 - r * 0.7;
        a = (edge < 0.1 || r > 0.93) ? 0.95 : (k > 0.7 ? 0.7 : (k > 0.5 ? 0.45 : 0.25));
        if (hash21(floor(pix) + floor(t * 12)) > 0.96) { rgb = float3(1); a = 1; }
        break;
    }
    case 15: { // round enemy bullet: hot core, coloured body, dark rim
        float r = length(l);
        if (r > 1) break;
        a = 1;
        rgb = r < 0.42 ? float3(1, 0.97, 0.9) : (r < 0.76 ? col : col * 0.3);
        break;
    }
    case 12: { // teleporter shimmer
        float r = length(l);
        float ang = atan2(l.y, l.x);
        float ring = abs(r - 0.92) < 0.04 ? 1 : 0;
        float runes = step(0.6, fract(ang * 2.546 + t * 0.4)) * (abs(r - 0.84) < 0.035 ? 1 : 0);
        float inner = abs(r - 0.45) < 0.03 ? 1 : 0;
        float sparkle = hash21(floor(pix) + floor(t * 8)) > 0.985 && r < 0.95 ? 1 : 0;
        a = max(max(ring, runes) * (0.5 + 0.5 * sin(t * 3)), max(inner * 0.6, sparkle)) * in.color.a;
        break;
    }
    case 16: { // hex sigil: rune rings + a turning hexagram, a shockwave on each tick (params: pulse, spin, improved)
        float R = in.size.x * 0.5;                       // pixels per unit
        float2 q = floor(l * R) / R;                     // pixel-snapped
        float r = length(q);
        if (r > 1.0) break;
        float px = 1.0 / R;
        float pulse = in.params.x, spin = in.params.y;
        float ang = atan2(q.y, q.x);
        float k = 0.07;                                  // faint floor tint
        // outer double ring
        if (abs(r - 0.97) < px * 0.9) k = 0.75;
        if (abs(r - 0.86) < px * 0.7) k = 0.5;
        // rune band between the rings, turning slowly
        if (r > 0.875 && r < 0.955) {
            float s = (ang + spin * 0.25) / 6.28318 * 72.0;
            float ci = floor(s), sub = fract(s);
            float rr = floor((r - 0.875) / 0.027);
            if (sub > 0.2 && sub < 0.8 && hash21(float2(ci, rr + 3.0)) > 0.45) k = 0.42;
            if (fmod(ci, 9.0) < 1.0) k = (sub > 0.3 && sub < 0.7) ? 0.6 : k;  // cardinal marks
        }
        // hexagram inscribed at 0.78: six lines, each clipped by the circle
        if (r < 0.78) {
            for (int i = 0; i < 6; i++) {
                float th = spin * 0.3 + float(i) * 1.0472;
                float d = abs(dot(q, float2(cos(th), sin(th))) - 0.39);
                if (d < px * 0.8) k = max(k, 0.45);
            }
        }
        if (abs(r - 0.39) < px * 0.7) k = max(k, 0.4);
        float gold = 0;
        if (in.params.z > 0.5) {
            // Improved: a second, smaller star turning the other way, a third ring, gold runes
            if (r < 0.39) {
                for (int i = 0; i < 6; i++) {
                    float th = -spin * 0.6 + float(i) * 1.0472 + 0.5236;
                    float d = abs(dot(q, float2(cos(th), sin(th))) - 0.195);
                    if (d < px * 0.8) { k = max(k, 0.6); gold = 1; }
                }
            }
            if (abs(r - 0.915) < px * 0.7) { k = max(k, 0.55); gold = 1; }
            if (r > 0.875 && r < 0.955 && k >= 0.42) gold = 1;
            if (r < 0.12) { k = max(k, 0.35 + 0.25 * sin(t * 4)); gold = 1; }
        }
        // tick shockwave: rides out from the centre as the pulse fades
        float wave = (1.0 - pulse) * 0.97;
        if (pulse > 0.02 && abs(r - wave) < px * 1.6) k = max(k, 0.9 * pulse + 0.2);
        k *= 0.55 + 0.6 * pulse;
        a = k * in.color.a;
        rgb = mix(col, float3(1.0, 0.92, 1.0), step(0.5, k) * 0.45);
        rgb = mix(rgb, float3(1.0, 0.8, 0.4), gold * 0.75);
        if (in.params.z > 0.5 && hash21(floor(pix * 0.5) + floor(t * 6)) > 0.992 && r < 0.95) { a = 0.8; rgb = float3(1, 0.7, 1); }
        break;
    }
    default: break;
    }
    return float4(rgb, a);
}

fragment float4 spriteFragment(VOut in [[stage_in]],
                               texture2d<float> atlas [[texture(0)]],
                               constant Uniforms& u [[buffer(1)]]) {
    constexpr sampler nearest(filter::nearest, address::clamp_to_edge);
    int mode = int(in.fx.z + 0.5);
    float4 c;
    if (mode == 0) {
        c = atlas.sample(nearest, in.uv) * in.color;
        c.rgb = mix(c.rgb, float3(1), in.fx.x);
    } else if (mode == 1) {
        c = in.color;
    } else if (mode == 7) {
        // void rift (alpha): dark swirl with stars
        float2 l = in.local;
        float r = length(l);
        if (r > 1) discard_fragment();
        float ang = atan2(l.y, l.x);
        float sw = sin(ang * 3 + r * 9 - u.misc.x * 4 + in.params.w * 6);
        float3 deep = float3(0.05, 0.02, 0.1);
        float3 arm = in.color.rgb;
        float k = sw > 0.55 ? 1 : (sw > 0.1 ? 0.5 : 0);
        float3 rgb = mix(deep, arm * 0.7, k * (1 - r));
        if (r > 0.86) rgb = arm;
        if (hash21(floor(in.position.xy) + floor(u.misc.x * 4)) > 0.97) rgb = float3(1);
        c = float4(rgb, in.color.a * (r > 0.86 ? 1 : 0.85));
    } else if (mode == 13) {
        // floor puddle: wobbly blob with a darker rim and a glint
        float2 l = in.local;
        float r = length(l);
        float n = vnoise(l * 2.5 + in.params.w * 7.0);
        float edge = 0.72 + 0.28 * n;
        if (r > edge) discard_fragment();
        c = in.color;
        if (r > edge - 0.14) c.rgb *= 0.72;
        if (l.y < -0.15 && l.y > -0.3 && l.x > -0.35 && l.x < 0.05) c.rgb = mix(c.rgb, float3(1), 0.45);
        if (hash21(floor(in.position.xy) + floor(u.misc.x * 2)) > 0.985) c.rgb = mix(c.rgb, float3(1), 0.6);
    } else if (mode == 21) {
        // slime ribbon: a capsule along local x with a wobbly edge; noise is in screen space so
        // the overlapping segments of one trail share their edges and read as a single smear
        float2 p = in.local * in.size * 0.5;
        float hw = max(1.0, in.size.y * 0.5), hl = max(0.0, in.size.x * 0.5 - hw);
        float dx = max(abs(p.x) - hl, 0.0);
        float d = length(float2(dx, p.y)) / hw;
        float2 sp = floor(in.position.xy);
        float edge = 0.78 + 0.22 * vnoise(sp * 0.09 + in.params.w * 3.0);
        if (d > edge) discard_fragment();
        c = in.color;
        float n = vnoise(sp * 0.2);
        if (n > 0.68) c.rgb *= 0.82;                                  // thicker gobs
        if (d > edge - 0.12) c.rgb *= 0.78;                           // a darker lip
        if (abs(p.y) < hw * 0.22 && n < 0.55) c.rgb = mix(c.rgb, float3(0.92, 1.0, 0.85), 0.35);   // the wet sheen
        if (hash21(sp + floor(u.misc.x * 2)) > 0.988) c.rgb = mix(c.rgb, float3(1), 0.7);         // glints
    } else {
        c = fxShape(in, u.misc.x, in.position.xy);
        c.a *= in.color.a;
    }
    if (c.a < 0.01) discard_fragment();
    return c;
}

/// Additive variant: premultiply so blending is (src.rgb * a) + dst.
fragment float4 additiveFragment(VOut in [[stage_in]],
                                 texture2d<float> atlas [[texture(0)]],
                                 constant Uniforms& u [[buffer(1)]]) {
    constexpr sampler nearest(filter::nearest, address::clamp_to_edge);
    int mode = int(in.fx.z + 0.5);
    float4 c;
    if (mode == 0) {
        c = atlas.sample(nearest, in.uv) * in.color;
    } else if (mode == 1) {
        c = in.color;
    } else {
        c = fxShape(in, u.misc.x, in.position.xy);
        c.a *= in.color.a;
    }
    if (c.a < 0.01) discard_fragment();
    return float4(c.rgb * c.a, 0);
}

// MARK: Space background

fragment float4 spaceFragment(FOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 vsize = u.cam.zw;
    float2 pix = floor(in.uv * vsize);
    pix.y = vsize.y - 1 - pix.y;   // y up
    int theme = int(u.info.w + 0.5);
    float3 col = theme == 7 ? float3(0.012, 0.004, 0.006) : float3(0.012, 0.012, 0.03);
    // nebula, tinted per station: rust dust, teal anomaly, deep navy ... ice, circus, Syndicate red, embers, CentComm green
    float3 nebA = theme == 0 ? float3(0.06, 0.03, 0.015) : (theme == 1 ? float3(0.015, 0.05, 0.055) : float3(0.01, 0.02, 0.06));
    float3 nebB = theme == 0 ? float3(0.03, 0.02, 0.012) : (theme == 1 ? float3(0.04, 0.015, 0.05) : float3(0.03, 0.02, 0.045));
    if (theme == 5) { nebA = float3(0.02, 0.045, 0.06); nebB = float3(0.03, 0.04, 0.05); }
    if (theme == 6) { nebA = float3(0.05, 0.02, 0.04); nebB = float3(0.045, 0.03, 0.015); }
    if (theme == 7) { nebA = float3(0.075, 0.006, 0.01); nebB = float3(0.035, 0.0, 0.008); }
    if (theme == 8) { nebA = float3(0.065, 0.025, 0.006); nebB = float3(0.04, 0.012, 0.0); }
    if (theme == 9) { nebA = float3(0.015, 0.045, 0.03); nebB = float3(0.04, 0.035, 0.01); }
    float2 np = (pix + u.cam.xy * 0.05) * 0.006;
    float n = vnoise(np) * 0.6 + vnoise(np * 2.3) * 0.4;
    float neb = smoothstep(0.5, 0.85, n);
    float d = bayer4(pix);
    if (neb * 0.6 > d) col += nebA;
    if (neb * 0.3 > d) col += nebB;
    if (theme == 0) {
        // drifting asteroid silhouettes (parallax), lit from the top-left
        float2 ap = (pix + u.cam.xy * 0.22) * 0.02;
        float rock = vnoise(ap) * 0.65 + vnoise(ap * 2.7) * 0.35;
        if (rock > 0.7) {
            float edge = vnoise((ap + float2(-0.05, 0.05)));
            col = mix(float3(0.07, 0.05, 0.04), float3(0.14, 0.09, 0.06), step(edge, vnoise(ap)));
            if (rock < 0.72) col = float3(0.04, 0.03, 0.025);
        }
    } else if (theme == 2) {
        // the planet Meridian orbits: a huge curved limb in the lower-right
        float2 pc = float2(vsize.x * 1.05, -vsize.y * 0.9) + u.cam.xy * -0.02;
        float r = length(pix - pc);
        float R = vsize.y * 1.25;
        if (r < R) {
            float band = vnoise(float2(pix.x * 0.01, pix.y * 0.04) + u.cam.xy * 0.0003);
            float3 pl = mix(float3(0.05, 0.08, 0.16), float3(0.09, 0.13, 0.24), band);
            if (R - r < 3) pl = float3(0.3, 0.45, 0.8);
            else if ((R - r) * 0.05 < d * 0.6) pl += float3(0.05, 0.08, 0.15);
            col = pl;
        }
    } else if (theme == 5) {
        // a comet streaking across, its tail fanning out behind
        float2 hc = float2(vsize.x * 0.78, vsize.y * 0.8) + u.cam.xy * -0.03;
        float2 dir = normalize(float2(0.9, 0.42));
        float2 q = pix - hc;
        float along = dot(q, dir), perp = abs(dot(q, float2(-dir.y, dir.x)));
        float len = vsize.x * 0.55, wid = 2.0 + along * 0.09;
        if (along > 0 && along < len && perp < wid) {
            float k = (1 - along / len) * (1 - perp / wid);
            if (k * 0.9 > d) col += float3(0.07, 0.11, 0.13);
            if (k * 0.5 > d) col += float3(0.05, 0.07, 0.08);
        }
        float hr = length(q);
        if (hr < 3.5) col = float3(0.72, 0.86, 0.92);
        else if (hr < 6 && (6 - hr) * 0.25 > d) col += float3(0.12, 0.18, 0.2);
    } else if (theme == 6) {
        // a striped gas giant, sugared like a candy, high in the corner
        float2 pc = float2(vsize.x * 0.12, vsize.y * 0.86) + u.cam.xy * -0.02;
        float R = vsize.y * 0.22;
        float r = length(pix - pc);
        if (r < R) {
            float band = fmod(floor((pix.y - pc.y + R) / (R * 0.18)), 2.0);
            float3 pl = band < 1 ? float3(0.2, 0.09, 0.08) : float3(0.23, 0.17, 0.11);
            if (dot(normalize(pix - pc), float2(-0.6, 0.8)) < -0.2 && (r / R) > d * 0.5 + 0.55) pl *= 0.45;
            col = pl;
        }
    } else if (theme == 7) {
        // a dead red world below the bastion: dark bands, a blood-red rim
        float2 pc = float2(-vsize.x * 0.1, -vsize.y * 1.0) + u.cam.xy * -0.02;
        float r = length(pix - pc);
        float R = vsize.y * 1.3;
        if (r < R) {
            float band = vnoise(float2(pix.x * 0.008, pix.y * 0.05) + u.cam.xy * 0.0003);
            float3 pl = mix(float3(0.07, 0.012, 0.014), float3(0.14, 0.02, 0.022), band);
            if (R - r < 3) pl = float3(0.5, 0.07, 0.05);
            else if ((R - r) * 0.05 < d * 0.6) pl += float3(0.1, 0.012, 0.01);
            col = pl;
        }
    } else if (theme == 8) {
        // the lava moon: black crust, glowing seams
        float2 pc = float2(vsize.x * 0.55, -vsize.y * 1.15) + u.cam.xy * -0.02;
        float r = length(pix - pc);
        float R = vsize.y * 1.4;
        if (r < R) {
            float2 lp = (pix + u.cam.xy * -0.02) * 0.02;
            float n2 = vnoise(lp) * 0.6 + vnoise(lp * 2.1) * 0.4;
            float3 pl = mix(float3(0.06, 0.035, 0.03), float3(0.1, 0.055, 0.04), step(0.5, vnoise(lp * 3.0)));
            float seam = abs(n2 - 0.5);
            if (seam < 0.025) pl = float3(0.55, 0.2, 0.05);
            else if (seam < 0.05 && seam * 14 < d) pl = float3(0.3, 0.09, 0.02);
            if (R - r < 3) pl = float3(0.6, 0.26, 0.08);
            col = pl;
        }
    } else if (theme == 9) {
        // the fleet at anchor: hulls with running lights, far off
        float2 p = pix + floor(u.cam.xy * 0.08);
        float2 cid = floor(p / 72.0);
        float h = hash21(cid + 51.0);
        if (h > 0.72) {
            float2 o = cid * 72.0 + floor(float2(hash21(cid + 2.3), hash21(cid + 5.9)) * 50.0);
            float2 q = p - o;
            float L = 8 + floor(h * 10);
            if (q.x >= 0 && q.x < L && q.y >= 0 && q.y < 2) col = float3(0.09, 0.11, 0.1);
            if (q.x >= 2 && q.x < L - 3 && q.y == 2) col = float3(0.07, 0.085, 0.08);
            if (q.x == L - 1 && q.y == 0 && sin(u.misc.x * 2.0 + h * 30.0) > 0.3) col = float3(0.5, 0.75, 0.45);
        }
    }
    // star layers
    for (int layer = 0; layer < 3; layer++) {
        float par = 0.1 + 0.15 * float(layer);
        float2 p = pix + floor(u.cam.xy * par);
        float cell = 6.0 + float(layer) * 4.0;
        float2 cid = floor(p / cell);
        float h = hash21(cid + float(layer) * 17.0);
        if (h > 0.86) {
            float2 sp = cid * cell + floor(float2(hash21(cid + 3.1), hash21(cid + 7.7)) * cell);
            if (all(p == sp)) {
                float tw = 0.6 + 0.4 * sin(u.misc.x * (1.0 + h * 3.0) + h * 40.0);
                float3 sc = h > 0.97 ? float3(1.0, 0.85, 0.6) : (h > 0.93 ? float3(0.7, 0.8, 1.0) : float3(0.85));
                col += sc * tw * (0.35 + 0.25 * float(layer));
            }
        }
    }
    return float4(col, 1);
}

// MARK: Lighting (multiply)

fragment float4 lightFragment(FOut in [[stage_in]],
                              texture2d<float> lightTex [[texture(0)]],
                              constant Uniforms& u [[buffer(0)]]) {
    constexpr sampler lin(filter::linear, address::clamp_to_edge);
    float2 vsize = u.cam.zw;
    float2 pix = floor(in.uv * vsize) + 0.5;
    float2 world = u.cam.xy + float2(pix.x - vsize.x * 0.5, (vsize.y - pix.y) - vsize.y * 0.5);
    float2 tuv = world / (u.info.z * u.info.xy);
    tuv.y = tuv.y;
    float3 l = lightTex.sample(lin, float2(tuv.x, tuv.y)).rgb * 2.0;
    // dithered banding for a pixel-art falloff
    float b = bayer4(pix);
    float3 q = floor(l * 10.0 + b) / 10.0;
    return float4(min(q, float3(1.6)), 1);
}

// MARK: Upscale to the drawable

fragment float4 upscaleFragment(FOut in [[stage_in]],
                                texture2d<float> scene [[texture(0)]],
                                constant Uniforms& u [[buffer(0)]]) {
    constexpr sampler nearest(filter::nearest, address::clamp_to_edge);
    float2 vsize = u.cam.zw;
    float4 c = scene.sample(nearest, in.uv);
    float2 q = in.uv - 0.5;
    float vig = 1 - dot(q, q) * 0.55;
    float3 rgb = c.rgb * vig;
    float hurt = u.misc2.x;
    if (hurt > 0) {
        float edge = smoothstep(0.15, 0.5, length(q));
        rgb = mix(rgb, float3(0.7, 0.05, 0.05), edge * hurt * 0.6);
    }
    return float4(rgb, 1);
}
"""#
}
