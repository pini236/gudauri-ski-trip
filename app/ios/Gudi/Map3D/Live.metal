// The live stage's shaders: the designer's reference shaders as Android's LiveRenderer.kt (GLSL ES 3.00) has them, in Metal, line by
// line. Slice 1: the mountain (light per pixel from the relief texture) and the sky with the far horizon. Not yet here: the drape,
// the chosen run's ground layer, the seam band, the ring (later slices). Names start with `live` so they never meet Map3D.metal's.
#include <metal_stdlib>
using namespace metal;

/// One frame's values; the same layout as `LiveFrameU` in LiveStage.swift (only float4 and float4x4, so no padding).
struct LiveFrame {
    float4x4 mvp;
    float4x4 inv;
    float4 eye;     // xyz
    float4 sun;     // xyz: towards the light
    float4 lit, shade, rock, rockS, hor, zen, band;   // xyz; band.w = bandOn
    float4 k;       // x: direct, y: glow, z: stars, w: sunUp
    float4 box;     // x0, z0, 1/width, 1/depth of the textures' world box
    float4 haze;    // x: start, y: length (metres), z: max, w: valley
    float4 air2;    // x: where the slow air starts, y: its length (0: the haze of before), z: height of thinning, w: its density
    float4 dim;     // rgb, a
    float4 strip;   // x: low deg, y: high deg, z: far metres, w: unused
    float4 far;     // x: far air at 9 km, y: more, z: sky top deg, w: ripple
    float4 seam;    // x: the front seam on (the band is there), y: metres inside the edge where the model reads the band, z: the band's margin, w: the ring's half side
    float4 rbox;    // the ring's relief map: x0, z0, 1/width, 1/depth
    float4 mbox;    // the model's box: x0, z0, x1, z1
    float4 bbox;    // the band's box: x0, z0, 1/width, 1/depth
    float4 rtex;    // x: the ring's relief map is there
};

constexpr sampler liveClamp(filter::linear, mip_filter::linear, address::clamp_to_edge, max_anisotropy(8));
constexpr sampler liveRepeat(filter::linear, mip_filter::linear, address::repeat, max_anisotropy(8));
constexpr sampler liveWrapS(filter::linear, mip_filter::linear, s_address::repeat, t_address::clamp_to_edge);   // the sky: round the compass, clamped up and down

static float liveDeg(float r) { return r * 57.29577951308232; }   // GLSL degrees(); Metal has none

// the air of height: up to 1.5 times the camera's distance the haze of before, then a slow one (25 km), thinner over 2,800 m
static float liveAir(constant LiveFrame &f, float d, float y) {
    float3 hz = f.haze.xyz;
    if (f.air2.y <= 0.0) return hz.z * (1.0 - exp(-max(d - hz.x, 0.0) / hz.y));
    float dens = mix(1.0, f.air2.w, smoothstep(f.air2.z, f.air2.z + 1800.0, y));
    float od = (clamp(d, hz.x, f.air2.x) - hz.x) / hz.y + max(d - f.air2.x, 0.0) / f.air2.y;
    return hz.z * (1.0 - exp(-od * dens));
}

struct LiveTerrainIn {
    float3 pos [[attribute(0)]];
    float shadow [[attribute(1)]];
};
struct LiveTerrainOut {
    float4 position [[position]];
    float3 pos;
    float shadow;
};

vertex LiveTerrainOut live_terrain_vs(LiveTerrainIn in [[stage_in]], constant LiveFrame &f [[buffer(2)]]) {
    LiveTerrainOut o;
    o.pos = in.pos; o.shadow = in.shadow;
    o.position = f.mvp * float4(in.pos, 1.0);
    return o;
}

fragment float4 live_terrain_fs(LiveTerrainOut in [[stage_in]], constant LiveFrame &f [[buffer(0)]],
                                texture2d<float> uRelief [[texture(0)]], texture2d<float> uCover [[texture(1)]], texture2d<float> uTile [[texture(2)]],
                                texture2d<float> uBand [[texture(3)]]) {
    float3 vPos = in.pos; float vShadow = in.shadow;
    float2 uv = (vPos.xz - f.box.xy) * f.box.zw;
    float3 rl = uRelief.sample(liveClamp, uv).rgb;
    float3 cv = uCover.sample(liveClamp, uv).rgb;
    float3 tl = uTile.sample(liveRepeat, vPos.xz / 640.0).rgb;
    // the front seam (step 4): over its last metres the model reads the band, the maps the ring reads past the edge
    float wE = 0.0; float4 rr = uBand.sample(liveClamp, clamp((vPos.xz - f.bbox.xy) * f.bbox.zw, 0.0, 1.0));
    if (f.seam.x > 0.0) { float2 qd = min(uv, 1.0 - uv) / f.box.zw; float te = 1.0 - clamp(min(qd.x, qd.y) / f.seam.y, 0.0, 1.0); wE = te * te * (3.0 - 2.0 * te); cv.r = mix(cv.r, rr.a, wE); }
    float2 s = mix((rl.rg - 0.5) * 3.2, (rr.rg - 0.5) * 3.2, wE);
    float deg = liveDeg(atan(length(s)));
    float amp = (1.0 - 0.85 * cv.g) * (1.0 - smoothstep(30.0, 40.0, deg));
    s += (tl.rg - 0.5) * 0.5 * amp * f.far.w;
    float3 n = normalize(float3(-s.x, 1.0, -s.y));
    float lam = max(dot(n, f.sun.xyz), 0.0);
    float direct = lam * (1.0 - 0.94 * vShadow) * f.k.x + (1.0 - f.k.x) * 0.55 * n.y;
    float t = pow(direct, 0.85);
    t *= mix(1.0, 0.35 + 0.65 * smoothstep(2350.0, 3000.0, vPos.y), f.k.y);
    float3 col = f.shade.xyz * (0.86 + 0.14 * n.y) + (f.lit.xyz - f.shade.xyz * 0.86) * t;
    float3 v = normalize(f.eye.xyz - vPos); float3 h = normalize(f.sun.xyz + v);
    col += pow(max(dot(n, h), 0.0), 38.0) * (1.0 - vShadow) * f.k.x * 0.20 * f.lit.xyz;
    col *= 0.94 + 0.06 * smoothstep(2000.0, 3100.0, vPos.y);
    col *= 1.0 + 0.05 * cv.g * (1.0 - 0.5 * t);
    float2 fall = s * s / (dot(s, s) + 1e-4);
    float stk = uTile.sample(liveRepeat, vPos.xz / 160.0).b * fall.y + uTile.sample(liveRepeat, vPos.zx / 160.0).b * fall.x;
    float rk = smoothstep(28.5, 38.0, 18.0 + 30.0 * cv.r + (stk - 0.5) * 12.0) * 0.9;
    col = mix(col, mix(f.rockS.xyz, f.rock.xyz, t) * (2.0 * cv.b) * (0.7 + 0.6 * stk), rk);
    col *= 0.7 + 0.6 * mix(rl.b, rr.b, wE);
    // (slice 2: the drape, the seam band) a chosen run's ground layer comes with the selection moment
    col = mix(col, f.dim.rgb, f.dim.a);
    float d = length(vPos - f.eye.xyz);
    float farK = liveAir(f, d, vPos.y);
    float low = smoothstep(2300.0, 1750.0, vPos.y) * f.haze.w;
    col = mix(col, f.hor.xyz, clamp(farK + low * (1.0 - farK), 0.0, 0.97));
    col = clamp(col, 0.0, 1.0); col = col * col * (3.0 - 2.0 * col) * 0.55 + col * 0.45;
    return float4(col, 1.0);
}

// The far ground past the height model (Android's RING_VS / RING_FS, the designer's ring handoff of 25.11.2026): the inner ring
// shaded by its relief map like the mountain, the model's rock grain read large, the cast shadow, the air of height; one draw.
struct LiveRingIn { float3 pos [[attribute(0)]]; float3 nor [[attribute(1)]]; float shadow [[attribute(2)]]; };
struct LiveRingOut { float4 position [[position]]; float3 pos; float3 nor; float shadow; };

vertex LiveRingOut live_ring_vs(LiveRingIn in [[stage_in]], constant LiveFrame &f [[buffer(2)]]) {
    LiveRingOut o; o.pos = in.pos; o.nor = in.nor; o.shadow = in.shadow;
    o.position = f.mvp * float4(in.pos, 1.0);
    return o;
}

fragment float4 live_ring_fs(LiveRingOut in [[stage_in]], constant LiveFrame &f [[buffer(0)]],
                             texture2d<float> uTile [[texture(0)]], texture2d<float> uRRel [[texture(1)]], texture2d<float> uBand [[texture(2)]]) {
    float3 vPos = in.pos; float vShadow = in.shadow;
    bool seam = f.seam.x > 0.0;
    float3 n0 = normalize(in.nor); float2 s = -n0.xz / max(n0.y, 0.2); float occ = 1.0;
    float2 ruv = (vPos.xz - f.rbox.xy) * f.rbox.zw; float3 rr = uRRel.sample(liveClamp, clamp(ruv, 0.0, 1.0)).rgb;
    float om = max(max(f.mbox.x - vPos.x, vPos.x - f.mbox.z), max(f.mbox.y - vPos.z, vPos.z - f.mbox.w));
    if (f.rtex.x > 0.0 && ruv.x > 0.0 && ruv.y > 0.0 && ruv.x < 1.0 && ruv.y < 1.0) {
        float w = smoothstep(0.0, 0.04, min(min(ruv.x, ruv.y), min(1.0 - ruv.x, 1.0 - ruv.y))) * (seam ? 1.0 : smoothstep(0.0, 500.0, om));
        s = mix(s, (rr.rg - 0.5) * 3.2, w); occ = mix(1.0, 0.7 + 0.6 * rr.b, w);
    }
    float wb = 0.0; float2 buv = (vPos.xz - f.bbox.xy) * f.bbox.zw; float4 bb = uBand.sample(liveClamp, clamp(buv, 0.0, 1.0));
    if (seam) {
        wb = 1.0 - smoothstep(f.seam.z - 1200.0, f.seam.z - 100.0, om);
        s = mix(s, (bb.rg - 0.5) * 3.2, wb); occ = mix(occ, 0.7 + 0.6 * bb.b, wb);
    }
    float deg = liveDeg(atan(length(s)));
    s += (uTile.sample(liveRepeat, vPos.xz / 640.0).rg - 0.5) * 0.5 * (seam ? f.far.w : 1.6) * (1.0 - smoothstep(30.0, 40.0, deg));
    float3 n = normalize(float3(-s.x, 1.0, -s.y));
    float lam = max(dot(n, f.sun.xyz), 0.0);
    float direct = lam * (1.0 - 0.94 * vShadow) * f.k.x + (1.0 - f.k.x) * 0.55 * n.y;
    float t = pow(direct, 0.85);
    t *= mix(1.0, 0.35 + 0.65 * smoothstep(2350.0, 3000.0, vPos.y), f.k.y);
    float3 col = f.shade.xyz * (0.86 + 0.14 * n.y) + (f.lit.xyz - f.shade.xyz * 0.86) * t;
    if (seam) {   // the model's glaze of a low sun, and its height tone
        float3 v = normalize(f.eye.xyz - vPos); float3 hh = normalize(f.sun.xyz + v);
        col += pow(max(dot(n, hh), 0.0), 38.0) * (1.0 - vShadow) * f.k.x * 0.20 * f.lit.xyz; col *= 0.94 + 0.06 * smoothstep(2000.0, 3100.0, vPos.y);
    }
    float stk = uTile.sample(liveRepeat, vPos.xz / 160.0).b;
    float rk = smoothstep(27.0, 36.0, deg + (stk - 0.5) * 6.0) * 0.8;
    float2 fall = s * s / (dot(s, s) + 1e-4);
    float stk2 = uTile.sample(liveRepeat, vPos.xz / 160.0).b * fall.y + uTile.sample(liveRepeat, vPos.zx / 160.0).b * fall.x;
    float tone = 0.75 + 0.5 * stk;
    if (f.rtex.x > 0.0) {
        float m1 = uTile.sample(liveRepeat, vPos.xz / 2400.0).b, m2 = uTile.sample(liveRepeat, vPos.zx / 900.0).b, m3 = uTile.sample(liveRepeat, vPos.xz / 5200.0 + 0.37).r;
        float m4 = uTile.sample(liveRepeat, vPos.xz / 420.0 + 0.61).r;
        stk = mix(m2, stk2, 0.35);
        float pot = deg + (stk2 - 0.5) * 7.0 + (m2 - 0.5) * 11.0 + (m4 - 0.5) * 7.0 + (m1 - 0.5) * 8.0 + (m3 - 0.5) * 6.0;
        rk = smoothstep(27.0, 36.0, pot) * 0.92;
        tone = (0.82 + 0.36 * m1) * (0.7 + 0.6 * stk);
    }
    float3 colS = col;
    col = mix(col, mix(f.rockS.xyz, f.rock.xyz, t) * tone, rk);
    if (wb > 0.0) {   // the model's rock, from the band's rock potential (the same lines as the model)
        float stM = uTile.sample(liveRepeat, vPos.xz / 160.0).b * fall.y + uTile.sample(liveRepeat, vPos.zx / 160.0).b * fall.x;
        float rkM = smoothstep(28.5, 38.0, 18.0 + 30.0 * bb.a + (stM - 0.5) * 12.0) * 0.9;
        float3 rockM = mix(f.rockS.xyz, f.rock.xyz, t) * (0.82 + 0.36 * uTile.sample(liveRepeat, vPos.xz / 2400.0).b) * (0.7 + 0.6 * stM);
        col = mix(col, mix(colS, rockM, rkM), wb);
    }
    col *= occ;
    col = mix(col, f.dim.rgb, f.dim.a);
    float d = length(vPos - f.eye.xyz);
    float farK = liveAir(f, d, vPos.y);
    float low = smoothstep(2300.0, 1750.0, vPos.y) * f.haze.w;
    col = mix(col, f.hor.xyz, clamp(farK + low * (1.0 - farK), 0.0, 0.97));
    // its last 5 km go into the air, where the far horizon takes over
    col = mix(col, f.hor.xyz, smoothstep(f.seam.w - 5000.0, f.seam.w - 500.0, max(abs(vPos.x), abs(vPos.z))));
    col = clamp(col, 0.0, 1.0); col = col * col * (3.0 - 2.0 * col) * 0.55 + col * 0.45;
    return float4(col, 1.0);
}

struct LiveSkyOut { float4 position [[position]]; float2 ndc; };

vertex LiveSkyOut live_sky_vs(uint vid [[vertex_id]]) {
    float2 p = float2(vid == 1 ? 3.0 : -1.0, vid == 2 ? 3.0 : -1.0);
    LiveSkyOut o; o.ndc = p; o.position = float4(p, 0.9999, 1.0);
    return o;
}

static float liveHash(float3 p) { return fract(sin(dot(p, float3(127.1, 311.7, 74.7))) * 43758.5453); }

fragment float4 live_sky_fs(LiveSkyOut in [[stage_in]], constant LiveFrame &f [[buffer(0)]],
                            texture2d<float> uHorizon [[texture(0)]], texture2d<float> uCirrus [[texture(1)]]) {
    float4 w = f.inv * float4(in.ndc, 1.0, 1.0);
    float3 d = normalize(w.xyz / w.w - f.eye.xyz);
    float el = liveDeg(asin(clamp(d.y, -1.0, 1.0)));
    float az = atan2(d.x, -d.z); if (az < 0.0) az += 6.2831853;
    float k = clamp(el / f.far.z, 0.0, 1.0);
    float3 c = mix(f.zen.xyz, f.hor.xyz, pow(1.0 - k, 1.25));
    float away = 0.6 + 0.4 * (0.5 - 0.5 * dot(normalize(d.xz + 1e-5), normalize(f.sun.xz + 1e-5)));
    c = mix(c, f.band.xyz, exp(-pow((el - 4.5) / 3.2, 2.0)) * 0.75 * f.band.w * away);
    float ci = uCirrus.sample(liveWrapS, float2(az / 6.2831853, 1.0 - clamp(el / 24.0, 0.0, 1.0))).r * smoothstep(0.0, 5.0, el);
    float3 cc = f.k.z < 1.0 ? f.hor.xyz * 0.4 + 0.6 * f.lit.xyz : f.hor.xyz * 1.6;
    float cm = ci * (f.k.z < 1.0 ? 0.34 : 0.08);
    c = mix(c, cc, cm);
    if (f.k.z > 0.0 && el > 1.0) {
        float3 cell = floor(d * 420.0); float hh = liveHash(cell);
        if (hh > 0.9965) c += float3(0.95, 0.97, 1.0) * (hh - 0.9965) / 0.0035 * f.k.z * (1.0 - cm) * smoothstep(1.0, 8.0, el);
    }
    float sd = max(dot(d, f.sun.xyz), 0.0);
    c += f.lit.xyz * (pow(sd, 48.0) * 0.35 + pow(sd, 900.0) * 1.2) * f.k.w;
    // under the far strip the eye sees the ground past the model's edge: flat snow lit by the hour and in the far air
    if (el < f.strip.x + 1.5) {
        float tf = pow(max(f.sun.y, 0.0) * f.k.x + (1.0 - f.k.x) * 0.55, 0.85);
        float3 gf = mix(f.shade.xyz + (f.lit.xyz - f.shade.xyz * 0.86) * tf, f.hor.xyz, clamp(f.far.x + f.far.y * 0.2, 0.0, 0.9));
        c = mix(c, gf, smoothstep(f.strip.x + 1.5, f.strip.x, el));
    }
    if (el > f.strip.x && el < f.strip.y) {
        float3 hz = uHorizon.sample(liveWrapS, float2(az / 6.2831853, (f.strip.y - el) / (f.strip.y - f.strip.x)), level(0)).rgb;
        float land = 1.0 - smoothstep(0.90, 0.99, hz.b);
        float2 s = (hz.rg - 0.5) * 3.2; float3 n = normalize(float3(-s.x, 1.0, -s.y));
        float dist = hz.b * f.strip.z / 0.98;
        float t = pow(max(dot(n, f.sun.xyz), 0.0) * f.k.x + (1.0 - f.k.x) * 0.55 * n.y, 0.85);
        t *= mix(1.0, 0.5, f.k.y * (1.0 - smoothstep(0.0, 2.5, el + 3.0)));
        float3 g = f.shade.xyz * (0.86 + 0.14 * n.y) + (f.lit.xyz - f.shade.xyz * 0.86) * t;
        float dg = liveDeg(atan(length(s)));
        g = mix(g, mix(f.shade.xyz * 0.55, f.lit.xyz * 0.5, t), smoothstep(24.0, 34.0, dg) * 0.7);
        float air = f.far.x + f.far.y * (1.0 - exp(-max(dist - 9000.0, 0.0) / 26000.0));
        g = mix(g, f.hor.xyz, air);
        c = mix(c, g, land * smoothstep(f.strip.x, f.strip.x + 1.5, el));
    }
    c = clamp(c, 0.0, 1.0); c = c * c * (3.0 - 2.0 * c) * 0.55 + c * 0.45;
    return float4(c, 1.0);
}
