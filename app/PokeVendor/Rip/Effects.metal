#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

static bool insideRect(float2 p, float4 r) {
    return p.x >= r.x && p.y >= r.y && p.x <= r.x + r.z && p.y <= r.y + r.w;
}

/// The back of the page: the back color, with a little of the front print showing through.
static half4 pageBack(half4 c, half4 back, half light) {
    half3 front = c.rgb / max(c.a, 0.001h);
    half3 rgb = mix(back.rgb, front, 0.10h) * light;
    return half4(rgb * c.a, c.a);
}

/// A page that peels back from one corner, like the card of a blister pack.
/// The corner follows the finger, and the lifted part wraps around a cylinder of the given radius.
/// The shader draws the flat part and the cylinder. A shader can only sample near each point, so the
/// flap that lies flipped over on top is drawn by PeelEffect as a mirrored copy of the page.
/// `page` is the rect of the page in the layer: x, y, width, height.
[[ stitchable ]] half4 peel(float2 position, SwiftUI::Layer layer, float4 page, float2 corner, float2 finger,
                           float radius, half4 back) {
    float2 toCorner = corner - finger;
    float distance = length(toCorner);
    if (distance < 1.0) {
        return layer.sample(position);
    }
    float2 dir = toCorner / distance;
    float r = radius;
    // The fold line sits so that the flipped corner lands under the finger.
    float2 fold = finger + dir * ((distance - M_PI_F * r) * 0.5);
    float d = dot(position - fold, dir);

    if (d < 0.0) {
        // The flat part. The flap that is flipped all the way over is a separate view (PeelEffect).
        // The lifted page throws a soft shadow near the fold.
        half4 c = layer.sample(position);
        half shade = half(1.0 - 0.30 * exp(d / (r * 0.7)));
        return half4(c.rgb * shade, c.a);
    }

    if (d <= r) {
        // The top of the cylinder shows the back of the page.
        float upper = r * (M_PI_F - asin(d / r));
        float2 p2 = position + dir * (upper - d);
        if (insideRect(p2, page)) {
            half4 c = layer.sample(p2);
            if (c.a > 0.02h) {
                return pageBack(c, back, half(0.70 + 0.30 * (d / r)));
            }
        }
        // The bottom of the cylinder shows the front, darker as it turns away, with a thin highlight.
        float lower = r * asin(d / r);
        float2 p1 = position + dir * (lower - d);
        if (insideRect(p1, page)) {
            half4 c = layer.sample(p1);
            if (c.a > 0.02h) {
                float k = d / r;
                half light = half(1.0 - 0.50 * k * k);
                half spec = half(0.30 * exp(-pow((k - 0.30) * 5.0, 2.0)));
                return half4(c.rgb * light + spec * c.a, c.a);
            }
        }
    }

    // The page lifted off from here. The curl throws a shadow on what is under it.
    if (insideRect(position, page)) {
        float t = (d - r) / (r * 1.8);
        if (t < 1.0) {
            return half4(0.0h, 0.0h, 0.0h, half(0.40 * (1.0 - max(t, 0.0))));
        }
    }
    return half4(0.0h);
}

// MARK: - Holo finishes

static float hash21(float2 p) {
    p = fract(p * float2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

static float valueNoise(float2 p) {
    float2 i = floor(p);
    float2 f = fract(p);
    float2 u = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + float2(1.0, 0.0));
    float c = hash21(i + float2(0.0, 1.0));
    float d = hash21(i + float2(1.0, 1.0));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

/// Points of light that turn on and off with the tilt. `cell` is the size of one cell in points, and `rate` is the
/// part of the cells that hold a point.
static float glitter(float2 position, float cell, float rate, float2 tilt, float time) {
    float2 id = floor(position / cell);
    float n = hash21(id);
    if (n < 1.0 - rate) {
        return 0.0;
    }
    float2 local = fract(position / cell) - 0.5;
    float point = smoothstep(0.5, 0.0, length(local));
    float twinkle = 0.5 + 0.5 * sin(n * 91.0 + tilt.x * 9.0 - tilt.y * 7.0 + time * 2.2);
    return point * pow(twinkle, 3.0);
}

// MARK: - Card foils
//
// One finish for each kind of real foil (docs/18-ripping.md, Finishes). Research notes: the era holo patterns
// (Starlight, Cosmos, Tinsel, Sheen, Water Web, Line, Mirage), the reverse styles, the etched full-art texture (fine
// contour lines, about 210 across the card), and the special rarities. All textures are procedural.
// CardFinish.Kind in Rip/CardFinish.swift gives the numbers.

constant float3 SUNPILLAR[6] = {
    float3(1.00, 0.47, 0.46), float3(1.00, 0.93, 0.38), float3(0.62, 1.00, 0.38),
    float3(0.52, 1.00, 0.96), float3(0.48, 0.58, 1.00), float3(0.85, 0.46, 1.00)
};
constant float3 MUTED[6] = {
    float3(0.93, 0.62, 0.66), float3(0.95, 0.88, 0.62), float3(0.70, 0.92, 0.70),
    float3(0.62, 0.86, 0.92), float3(0.68, 0.70, 0.95), float3(0.86, 0.66, 0.93)
};

/// The six-color loop of the foil rainbow.
static float3 sunpillar(float t) {
    float x = fract(t) * 6.0;
    int i = int(x) % 6;
    return mix(SUNPILLAR[i], SUNPILLAR[(i + 1) % 6], fract(x));
}

static float3 mutedLoop(float t) {
    float x = fract(t) * 6.0;
    int i = int(x) % 6;
    return mix(MUTED[i], MUTED[(i + 1) % 6], fract(x));
}

static float3 colorDodge(float3 b, float3 s) {
    return min(float3(1.0), b / max(float3(1.0) - s, float3(0.001)));
}

static float3 screenBlend(float3 b, float3 s) { return b + s - b * s; }

static float3 overlayBlend(float3 b, float3 s) {
    return select(1.0 - 2.0 * (1.0 - b) * (1.0 - s), 2.0 * b * s, b < 0.5);
}

static float3 softLightBlend(float3 b, float3 s) {
    float3 d = select(sqrt(b), ((16.0 * b - 12.0) * b + 4.0) * b, b <= 0.25);
    return select(b + (2.0 * s - 1.0) * (d - b), b - (1.0 - 2.0 * s) * b * (1.0 - b), s <= 0.5);
}

static float lum(float3 c) { return dot(c, float3(0.2126, 0.7152, 0.0722)); }

/// Keeps the foil light from washing out the print. The brightness that a finish adds has a soft limit: a part of the
/// room between the print and white. Thus dark art takes the full shine, and pale art and text boxes stay readable.
static float3 limitGlare(float3 c, float3 out) {
    float gain = lum(out) - lum(c);
    if (gain <= 0.0) { return out; }
    float limit = max(min(0.28, 0.45 * (1.0 - lum(c))), 0.02);
    float kept = limit * (1.0 - exp(-gain / limit));
    return c + (out - c) * (kept / gain);
}

/// 1 inside the rectangle (x0, y0, x1, y1), with a soft edge of about one point.
static float rectMask(float2 uv, float4 r, float2 soft) {
    float2 a = smoothstep(r.xy - soft, r.xy + soft, uv);
    float2 b = 1.0 - smoothstep(r.zw - soft, r.zw + soft, uv);
    return a.x * a.y * b.x * b.y;
}

static float2 hash22(float2 p) {
    return float2(hash21(p), hash21(p + 17.31));
}

/// Starlight: soft stars with a cross of light, each in its own color (Base Set, Jungle, Fossil, XY Evolutions).
static float starField(float2 q, float cell, float density) {
    float2 id = floor(q / cell);
    float best = 0.0;
    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            float2 c = id + float2(x, y);
            if (hash21(c) > density) { continue; }
            float2 at = (c + hash22(c * 3.1)) * cell;
            float2 d = (q - at) / cell;
            float size = 0.4 + hash21(c + 9.0);
            d /= size;
            float core = exp(-dot(d, d) / 0.02);
            float cross = exp(-abs(d.x) / 0.05) * exp(-abs(d.y) / 0.3) + exp(-abs(d.y) / 0.05) * exp(-abs(d.x) / 0.3);
            best = max(best, core + 0.6 * cross);
        }
    }
    return saturate(best);
}

/// Cosmos: orbs of foil with a brighter rim, in three sizes.
static float orbLayer(float2 q, float cell, float density, float seed) {
    float2 id = floor(q / cell);
    float2 f = fract(q / cell) - 0.5;
    if (hash21(id + seed) > density) { return 0.0; }
    float r = 0.15 + 0.3 * hash21(id * 1.7 + seed);
    float2 o = (hash22(id + seed * 3.0) - 0.5) * (0.5 - r);
    float d = length(f - o);
    return smoothstep(r, r - 0.06, d) * (0.55 + 0.45 * smoothstep(r - 0.12, r, d));
}

/// Contour lines of a smooth field: the etched texture of full arts. `ridge` is the light on the lines that face the
/// tilt, so the texture shimmers as the phone moves.
static float etchLines(float2 uv, float L, float seed, float k, float2 tilt, thread float &ridge) {
    float2 p = uv * 2.5 + seed;
    float f = valueNoise(p) + 0.5 * valueNoise(uv * 6.0 + 3.0) + 0.12 * L;
    float e = 0.02;
    float fx = valueNoise(p + float2(e, 0.0)) - valueNoise(p);
    float fy = valueNoise(p + float2(0.0, e)) - valueNoise(p);
    float2 n = normalize(float2(fx, fy) + 1e-5);
    float lines = 0.5 + 0.5 * sin(6.28318 * f * k);
    float2 light = normalize(tilt + float2(0.35, -0.25));
    ridge = pow(saturate(abs(dot(n, light))), 6.0) * smoothstep(0.6, 1.0, lines);
    return lines;
}

/// The Voronoi shards of cracked ice: each shard is a flat facet that lights up at its own angle.
static float3 crackedIce(float2 q, float2 tilt, thread float &edge) {
    float2 id = floor(q);
    float2 f = fract(q);
    float f1 = 8.0, f2 = 8.0;
    float2 best = id;
    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            float2 c = float2(x, y);
            float2 pt = c + hash22(id + c);
            float d = length(pt - f);
            if (d < f1) { f2 = f1; f1 = d; best = id + c; } else if (d < f2) { f2 = d; }
        }
    }
    float3 n = normalize(float3(hash22(best) * 2.0 - 1.0, 1.5));
    float light = pow(saturate(dot(n, normalize(float3(tilt, 1.0)))), 12.0);
    edge = 1.0 - smoothstep(0.0, 0.06, f2 - f1);
    return sunpillar(hash21(best) + tilt.x) * light;
}

/// A Poké Ball outline: the ring, the center band, and the button. `kind` adds the mark on the cap.
static float ballShape(float2 p, float r, int kind) {
    float d = length(p);
    float ring = 1.0 - smoothstep(0.0, 0.12 * r, abs(d - r));
    float band = (1.0 - smoothstep(0.0, 0.1 * r, abs(p.y))) * step(d, r);
    float button = 1.0 - smoothstep(0.0, 0.08 * r, abs(d - 0.32 * r));
    float shape = max(ring, max(band * step(0.32 * r, d), button));
    if (p.y < -0.1 * r && d < r) {
        float2 c = p / r;
        if (kind == 1) {
            // Master Ball: two round marks and an M on the cap.
            float ears = max(1.0 - smoothstep(0.0, 0.05, abs(length(c - float2(-0.5, -0.45)) - 0.14)),
                             1.0 - smoothstep(0.0, 0.05, abs(length(c - float2(0.5, -0.45)) - 0.14)));
            float m = (1.0 - smoothstep(0.0, 0.06, abs(abs(c.x) - 0.18 + (c.y + 0.6) * 0.3))) * step(-0.8, c.y) * step(c.y, -0.35);
            shape = max(shape, max(ears, m));
        } else if (kind == 2) {
            // Dusk Ball: lines across the cap.
            shape = max(shape, (1.0 - smoothstep(0.0, 0.05, abs(fract(c.y * 5.0) - 0.5))) * 0.7);
        } else if (kind == 3) {
            // Love Ball: a heart.
            float2 h = c - float2(0.0, -0.55);
            float heart = length(float2(h.x, h.y * 1.2 - abs(h.x) * 0.7)) - 0.2;
            shape = max(shape, 1.0 - smoothstep(0.0, 0.05, abs(heart)));
        } else if (kind == 4) {
            // Friend Ball: a leaf.
            float leaf = length(float2((c.x) * 1.8, c.y + 0.55)) - 0.25;
            shape = max(shape, 1.0 - smoothstep(0.0, 0.05, abs(leaf)));
        } else if (kind == 5) {
            // Quick Ball: curved bolts.
            float a = atan2(c.y, c.x);
            shape = max(shape, (1.0 - smoothstep(0.0, 0.08, abs(fract(a * 0.95 + length(c) * 1.5) - 0.5))) * 0.6);
        } else if (kind == 6) {
            // Team Rocket: a bold R.
            float stem = (1.0 - smoothstep(0.0, 0.05, abs(c.x + 0.15))) * step(-0.8, c.y) * step(c.y, -0.2);
            float bowl = (1.0 - smoothstep(0.0, 0.05, abs(length(c - float2(-0.02, -0.63)) - 0.15))) * step(-0.15, c.x);
            float leg = (1.0 - smoothstep(0.0, 0.05, abs((c.x + 0.05) - (c.y + 0.5) * 0.6))) * step(-0.5, c.y) * step(c.y, -0.2);
            shape = max(shape, max(stem, max(bowl, leg)));
        }
    }
    return shape;
}

/// A tile of two large and two small balls, like the special reverse holo patterns.
static float ballTile(float2 q, int kind) {
    float2 t = fract(q / 0.30) * 0.30;
    float s = ballShape(t - float2(0.08, 0.08), 0.06, kind);
    s = max(s, ballShape(t - float2(0.23, 0.22), 0.06, kind));
    s = max(s, ballShape(t - float2(0.22, 0.07), 0.035, kind));
    s = max(s, ballShape(t - float2(0.07, 0.23), 0.035, kind));
    return s;
}

/// The finish of one card. It follows the tilt of the phone.
/// - kind: CardFinish.Kind. cover: 0 the art window, 1 outside it (reverse), 2 the whole card, 3 the border and the art.
/// - art: the art window as card fractions (x0, y0, x1, y1). seed: 0...1, a different cut of the foil sheet for each
///   card. param: a ball pattern (0 Poké Ball, 1 Master Ball, 2 Dusk, 3 Love, 4 Friend, 5 Quick, 6 Team Rocket), plus
///   10 for an etched card.
[[ stitchable ]] half4 holo(float2 position, half4 color, float2 size, float2 tilt, float time, float kind, float strength,
                           float4 art, float cover, float seed, float param) {
    if (color.a < 0.01h) {
        return color;
    }
    float3 c = float3(color.rgb) / float(color.a);
    float2 uv = position / max(size, float2(1.0));
    // Card-width units, so the patterns keep their shape on any card size.
    float2 q = position / max(size.x, 1.0);
    float L = lum(c);
    float2 ptr = 0.5 + 0.5 * tilt;
    float pfc = saturate(length(ptr - 0.5) * 2.0);
    float glare = 1.0 - smoothstep(0.0, 0.9, distance(uv, ptr) / 1.2);
    int k = int(kind + 0.5);
    int etched = param >= 10.0 ? 1 : 0;
    int ball = int(fmod(param, 10.0) + 0.5);
    // Fine textures fade on a small card, where the lines would alias.
    float fine = smoothstep(110.0, 240.0, size.x);
    float2 soft = 1.0 / max(size, float2(1.0));

    // Where the foil is.
    float A = rectMask(uv, art, soft);
    int cv = int(cover + 0.5);
    float inner = rectMask(uv, float4(0.05, 0.035, 0.95, 0.965), soft);
    float M = cv == 0 ? A : cv == 1 ? 1.0 - A : cv == 3 ? max(A, 1.0 - inner) : 1.0;

    float3 out = c;
    float ridge = 0.0;

    if (k == 1) {
        // Starlight.
        float stars = starField(q + seed, 0.06, 0.45);
        float3 foil = stars * sunpillar(hash21(floor((q + seed) / 0.06)) + dot(uv, float2(0.7)) + 0.8 * tilt.x);
        out = colorDodge(c, foil * 0.5);
        out = mix(out, overlayBlend(out, float3(glare)), 0.35);
    } else if (k == 2) {
        // Cosmos: three layers of orbs, each orb in its own color.
        float o1 = orbLayer(q + seed, 0.025, 0.6, 1.0);
        float o2 = orbLayer(q + seed * 2.0, 0.05, 0.35, 2.0);
        float o3 = orbLayer(q + seed * 3.0, 0.10, 0.15, 3.0);
        float3 rb = sunpillar(dot(uv, float2(0.6, 0.4)) + 0.5 * tilt.x + 0.3 * tilt.y);
        out = colorDodge(c, (0.5 * o1 + 0.45 * o2) * rb);
        out = mix(out, overlayBlend(out, rb * o3), 0.6);
        out = mix(out, overlayBlend(out, float3(0.7, 0.85, 1.0) * glare), 0.25 + 0.3 * pfc);
    } else if (k == 3) {
        // Tinsel: fine horizontal stripes, lit by a band that moves with the vertical tilt.
        float st = smoothstep(0.35, 0.5, fract(uv.y * 90.0)) * smoothstep(0.65, 0.5, fract(uv.y * 90.0));
        float band = exp(-pow((uv.y - 0.5 - 0.6 * tilt.y) * 3.0, 2.0));
        out = colorDodge(c, 0.45 * (0.3 + 0.7 * st * fine + (1.0 - fine) * 0.4) * band * sunpillar(uv.y * 2.0 + tilt.y));
    } else if (k == 4) {
        // Sheen: one broad, smooth band along the diagonal.
        float a = dot(uv - 0.5, normalize(float2(-1.0, -1.0)));
        float band = exp(-pow((a - 0.7 * tilt.x + 0.4 * tilt.y) * 3.5, 2.0));
        out = screenBlend(c, 0.4 * band * sunpillar(a * 1.2 + tilt.x));
    } else if (k == 5) {
        // Water web: wavy crossing threads.
        float w1 = sin(70.0 * (uv.y + 0.035 * sin(13.0 * uv.x + 5.0 * uv.y + seed * 6.0)));
        float w2 = sin(55.0 * (uv.x * 0.6 + uv.y * 0.8 + 0.03 * sin(11.0 * uv.y - 4.0 * uv.x)));
        float web = max(smoothstep(0.85, 1.0, abs(w1)), smoothstep(0.9, 1.0, abs(w2)));
        float band = exp(-pow((dot(uv, float2(0.6, 0.8)) - 0.7 - 0.6 * tilt.x - 0.4 * tilt.y) * 2.5, 2.0));
        out = colorDodge(c, 0.45 * web * band * sunpillar(uv.x + uv.y + tilt.x));
        out = screenBlend(out, 0.12 * band);
    } else if (k == 6) {
        // Line: fine vertical bars, lit by a band that moves from top to bottom.
        float bars = mix(0.5, step(0.5, fract(uv.x * 60.0)), fine);
        float band = exp(-pow((uv.y - 0.5 - 0.7 * tilt.y) * 3.0, 2.0));
        out = colorDodge(c, 0.5 * bars * band * sunpillar(uv.y * 1.5 + 0.8 * tilt.y));
    } else if (k == 7) {
        // Mirage: smooth, one soft band that sweeps across with the tilt. param 1: the brighter 30th Celebration rainbow.
        float band = exp(-pow((uv.x - 0.5 - 0.7 * tilt.x) * 3.0, 2.0));
        float3 rb = sunpillar(uv.x * 1.2 + tilt.x + 0.3 * tilt.y);
        out = screenBlend(c, (ball == 1 ? 0.45 : 0.32) * band * rb);
        out = mix(out, overlayBlend(out, float3(glare)), 0.2);
    } else if (k == 8 || k == 9 || k == 10) {
        // Reverse holo: a silver foil with a diagonal light band and a soft ring around the light.
        float diag = saturate(1.0 - abs(dot(uv - ptr, float2(0.707, 0.707))) * 2.5);
        float ring = exp(-pow((distance(uv, ptr) - 0.35) * 5.0, 2.0));
        float3 silver = float3(0.86, 0.9, 1.0);
        float shine = 0.25 + 0.55 * max(diag, ring * 0.7);
        if (k == 9) {
            // Tiles: a grid of small diamonds, as on Sword & Shield and Scarlet & Violet reverses.
            float2 t = abs(fract((q + seed) / 0.08) - 0.5);
            float tile = 1.0 - smoothstep(0.32, 0.36, t.x + t.y);
            shine *= 0.6 + 0.4 * mix(0.5, tile, fine);
        }
        float3 foil = silver * shine + 0.25 * sunpillar(dot(uv, float2(0.6, 0.8)) + tilt.x) * diag;
        out = colorDodge(c, 0.5 * foil);
        if (k == 10 && etched == 1) {
            // Prismatic Evolutions Poké Ball and Master Ball: the card photo already shows the real pattern, so no balls
            // are drawn. A color dodge cannot lift white ink, so a rainbow tint shows the foil on light areas, and the
            // dodge above shows it on dark areas. Etched glitter on top.
            float band = max(diag, ring * 0.7);
            float3 rb = sunpillar(dot(uv, float2(0.6, 0.8)) * 1.4 + tilt.x - 0.6 * tilt.y + seed);
            float lightInk = smoothstep(0.55, 0.92, L);
            // Softer in the art window, so the art still reads.
            float3 tint = c * mix(float3(1.0), rb, (0.25 + 0.4 * band) * mix(1.0, 0.6, A));
            out = mix(out, tint, lightInk);
            out = mix(out, overlayBlend(out, float3(0.5 + 0.5 * band)), 0.35);
            if (ball == 1) { out = mix(out, out * float3(0.92, 0.82, 1.08), 0.3); }
            out += float3(1.0, 0.97, 0.9) * glitter(position, 3.0, ball == 1 ? 0.14 : 0.09, tilt, time) * (0.35 + 0.4 * band);
        } else if (k == 10) {
            // Poké Ball family: rainbow outlines that glint, and glitter on the caps. The Master Ball is brighter.
            float balls = ballTile(q + seed * 0.3, ball) * fine;
            float3 rb = sunpillar(dot(uv, float2(0.5, 0.9)) * 1.5 + tilt.x - tilt.y);
            float cut = smoothstep(0.05, 0.4, distance(uv, ptr));
            out = min(float3(1.0), out + balls * rb * (ball == 1 ? 0.6 : 0.45) * (0.5 + 0.5 * cut));
            if (ball == 1) { out = mix(out, out * float3(0.92, 0.82, 1.08), 0.35); }
            out += float3(1.0, 0.97, 0.9) * glitter(position, 3.0, ball == 1 ? 0.14 : 0.07, tilt, time) * 0.5;
        }
    } else if (k == 11) {
        // Cracked ice: flat shards that each catch the light at their own angle, with dark crack lines.
        float edge = 0.0;
        float3 shard = crackedIce((q + seed) / 0.10, tilt, edge);
        out = colorDodge(c, shard * 0.6 + 0.08);
        out = mix(out, out * 0.7, edge * fine);
    } else if (k == 12 || k == 13 || k == 14 || k == 22) {
        // The whole-card foil of ex, V, and full-art cards: a slow vertical rainbow that scrolls with the tilt, under soft
        // diagonal bars. 13: etched, 14: special illustration rare (etched and glitter), 22: a shiny full art (silver).
        float2 d133 = float2(sin(2.32), -cos(2.32));
        float bars = 0.5 + 0.5 * sin((dot(q, d133) + 1.46 * (0.13 * tilt.x)) / 0.378 * 6.28318 + 1.5);
        float3 rb = sunpillar((1.0 - (uv.y + 6.0 * (0.17 * tilt.y))) / 0.6 + 0.3 * tilt.x);
        float3 layer = rb * (0.35 + 0.65 * pow(bars, 2.0));
        if (k == 22) { layer = mix(float3(lum(layer)), layer, 0.35); }
        float amount = k == 12 ? 0.3 : 0.36;
        if (k >= 13) {
            float lines = etchLines(uv, L, seed, 175.0, tilt, ridge);
            layer *= mix(1.0, 0.45 + 0.75 * lines, fine);
        }
        out = colorDodge(c, layer * amount * (0.65 + 0.35 * pfc));
        out = screenBlend(out, float3(ridge * 0.55 * fine));
        if (k == 14) {
            float g = glitter(position, 2.6, 0.1, tilt, time) + glitter(position + 3.0 * tilt, 3.4, 0.06, -tilt, time);
            out += sunpillar(hash21(floor(position / 3.0))) * g * 0.35;
        }
        if (k == 22) { out += float3(0.92, 0.96, 1.0) * glitter(position, 3.0, 0.12, tilt, time) * 0.6; }
        out = mix(out, overlayBlend(out, float3(glare)), 0.2);
    } else if (k == 15) {
        // Rainbow rare: a pale, silvery pastel rainbow at a slant, with glitter and the etched texture.
        float3 base = mix(c, float3(0.85), 0.1);
        float3 rb = mutedLoop(dot(uv, float2(0.5, -0.866)) * 1.2 + 0.6 * tilt.x + 0.4 * tilt.y);
        out = mix(base, softLightBlend(base, rb), 0.7);
        out = colorDodge(out, rb * (0.1 + 0.1 * pfc));
        float lines = etchLines(uv, L, seed, 175.0, tilt, ridge);
        out = mix(out, out * (0.82 + 0.25 * lines), 0.6 * fine);
        out = screenBlend(out, float3(ridge * 0.4 * fine));
        out += glitter(position, 3.0, 0.08, tilt, time) * 0.35;
    } else if (k == 16 || k == 17 || k == 18 || k == 28) {
        // Gold: a gold tint, a warm sweep, glitter, and a geometric etch. 17: the Scarlet & Violet hyper rare, with a
        // wavy moiré etch. 18: the Mega hyper rare, gold with a rainbow sheen and a round ornate etch. 28: BREAK, a gold
        // smooth sheen.
        float3 gold = float3(1.0, 0.84, 0.46);
        out = mix(c, c * gold * 1.1, k == 28 ? 0.3 : 0.3);
        float a = dot(uv - 0.5, normalize(float2(-1.0, -1.0)));
        float band = exp(-pow((a - 0.7 * tilt.x + 0.4 * tilt.y) * 3.0, 2.0));
        out = screenBlend(out, float3(1.0, 0.86, 0.5) * band * (k == 28 ? 0.28 : 0.22) * (1.0 - 0.5 * L));
        if (k != 28) {
            float lines = 0.0;
            if (k == 17) {
                float f = uv.y + 0.08 * sin(6.0 * uv.x + 3.0 * uv.y);
                lines = 0.5 + 0.5 * sin(6.28318 * f * 175.0);
                ridge = pow(saturate(abs(tilt.y) + 0.2 * abs(tilt.x)), 2.0) * smoothstep(0.6, 1.0, lines);
            } else if (k == 18) {
                float2 d = uv - float2(0.5, 0.4);
                float r = length(d * float2(1.0, 1.3));
                lines = max(0.5 + 0.5 * sin(6.28318 * r / 0.0065), 0.5 + 0.5 * sin(24.0 * atan2(d.y, d.x)));
                ridge = smoothstep(0.7, 1.0, lines) * (0.4 + 0.6 * pfc);
                out = mix(out, softLightBlend(out, sunpillar(r * 2.0 + tilt.x)), 0.25);
            } else {
                lines = floor(etchLines(uv, L, seed, 120.0, tilt, ridge) * 4.0) / 3.0;
            }
            out = mix(out, out * (0.9 + 0.2 * lines), 0.8 * fine);
            out = screenBlend(out, float3(1.0, 0.92, 0.7) * ridge * 0.5 * fine);
            float3 conic = sunpillar(atan2(uv.y - 0.5, uv.x - 0.5) / 6.28318 + tilt.x * 0.3);
            out = colorDodge(out, conic * glitter(position, 2.8, 0.12, tilt, time) * 0.4);
            out += float3(1.0, 0.95, 0.75) * glitter(position, k == 17 ? 4.0 : 6.0, k == 16 ? 0.05 : 0.14, tilt, time) * 0.7;
            float sparkle = starField(q + seed, 0.08, 0.25) * (0.5 + 0.5 * sin(hash21(floor((q + seed) / 0.08)) * 90.0 + tilt.x * 9.0 - tilt.y * 7.0));
            out += float3(1.0, 0.95, 0.8) * sparkle * 0.25 * fine;
        }
    } else if (k == 19) {
        // Radiant: a diagonal lattice of stepped bands that slides with the tilt, and a pastel sheen.
        float2 r1 = float2(q.x + q.y, q.y - q.x) * 0.707;
        float u1 = fract((r1.x + 0.08 * tilt.x) / 0.06);
        float u2 = fract((r1.y - 0.08 * tilt.y) / 0.06);
        float s1 = 0.5 - abs(u1 - 0.5);
        float s2 = 0.5 - abs(u2 - 0.5);
        float lattice = max(s1, s2) * 2.0 * fine + (1.0 - fine) * 0.5;
        float3 pastel = mutedLoop(dot(uv, float2(0.57, 0.82)) * 1.4 + tilt.x);
        out = colorDodge(c, pastel * lattice * 0.55);
        out += glitter(position, 3.0, 0.05, tilt, time) * 0.25;
    } else if (k == 20) {
        // Amazing rare: a splash of rainbow glitter over the art, darker away from the light.
        float g = glitter(position, 2.6, 0.12, tilt, time) + glitter(position + 2.0, 3.6, 0.08, tilt.yx, time);
        float3 rb = sunpillar(dot(uv, float2(-0.73, 0.68)) * 3.0 - 2.0 * tilt.x);
        out = mix(c, mix(float3(lum(c)), rb, 0.8) * (0.6 + lum(c) * 0.6), 0.4 * (0.75 - 0.5 * pfc) + 0.2);
        out += rb * g * 0.5;
    } else if (k == 21) {
        // Shiny: silver glitter and four-point sparkles in the art. param + 10: the Scarlet & Violet etched kind.
        out = mix(c, float3(0.9), 0.12);
        out += float3(0.92, 0.96, 1.0) * glitter(position, 3.0, 0.16, tilt, time) * 0.7;
        float sparkle = starField(q + seed, 0.08, 0.25) * (0.5 + 0.5 * sin(hash21(floor((q + seed) / 0.08)) * 90.0 + tilt.x * 9.0 - tilt.y * 7.0));
        out += float3(0.95, 0.98, 1.0) * sparkle * 0.45 * fine;
        if (etched == 1) {
            etchLines(uv, L, seed, 175.0, tilt, ridge);
            out = screenBlend(out, float3(ridge * 0.4 * fine));
        }
    } else if (k == 23) {
        // ACE SPEC: rainbow diagonal lines on the side bands and in the art.
        float sides = max(1.0 - smoothstep(0.06, 0.075, uv.x), smoothstep(0.925, 0.94, uv.x));
        float lines = 0.5 + 0.5 * sin((uv.x + uv.y) * 6.28318 * 60.0);
        float area = max(sides, A);
        float3 rb = sunpillar((uv.x + uv.y) * 1.5 + tilt.x);
        out = colorDodge(c, rb * mix(0.6, lines, fine) * 0.5 * area);
    } else if (k == 24) {
        // Trainer Gallery: a fine slanted rainbow over the whole card.
        float t = dot(uv, float2(cos(-0.38), sin(-0.38))) * 3.0 + tilt.x * 0.8 + tilt.y * 0.4;
        out = colorDodge(c, sunpillar(t) * (0.3 + 0.25 * pfc));
    } else if (k == 25) {
        // Confetti: small square flakes, each at its own angle and color (Classic Collection, McDonald's).
        float2 id = floor((q + seed) / 0.014);
        float on = step(0.5, hash21(id));
        float angle = hash21(id + 4.0) * 6.28318;
        float light = pow(saturate(cos(angle - atan2(tilt.y + 0.001, tilt.x))), 8.0);
        float flakes = mix(0.4, on * light, fine);
        out = colorDodge(c, sunpillar(hash21(id + 2.0)) * flakes * 0.6);
    } else if (k == 26) {
        // Black White rare: a gray card with fine slanted stripes and rainbow edges where the light falls.
        float gray = lum(c);
        float stripes = 0.5 + 0.5 * sin((uv.x + uv.y) * 6.28318 * 85.0);
        out = float3(gray) * mix(1.0, 0.85 + 0.25 * stripes, fine);
        out = colorDodge(out, sunpillar(uv.x * 1.5 + tilt.x) * 0.3 * (0.4 + 0.6 * glare));
    } else if (k == 27) {
        // Futuristic: an opal shimmer that follows the art and the tilt, with the etched texture.
        float h = 0.5 * L + 0.8 * dot(uv, float2(0.6, 0.8)) + 1.2 * tilt.x - 0.6 * tilt.y;
        float3 opal = mix(float3(0.85), sunpillar(h), 0.55);
        out = softLightBlend(c, opal);
        out = screenBlend(out, opal * 0.25);
        float lines = etchLines(uv, L, seed, 175.0, tilt, ridge);
        out = mix(out, out * (0.85 + 0.3 * lines), 0.5 * fine * step(0.15, L));
        out = screenBlend(out, float3(ridge * 0.4 * fine));
    }

    out = limitGlare(c, clamp(out, 0.0, 1.0));
    out = clamp(mix(c, out, saturate(M * strength)), 0.0, 1.0);
    return half4(half3(out) * color.a, color.a);
}

// MARK: - Crumple

/// The empty wrapper as it crumples: the picture bends in creases, and the creases shade it.
/// `amount` goes from 0 (flat) to 1 (crumpled).
[[ stitchable ]] half4 crumple(float2 position, SwiftUI::Layer layer, float2 size, float amount) {
    if (amount <= 0.001) {
        return layer.sample(position);
    }
    float2 p = position / 18.0;
    float n1 = valueNoise(p);
    float n2 = valueNoise(p + float2(5.2, 1.3));
    float2 shift = (float2(n1, n2) - 0.5) * 2.0 * 12.0 * amount;
    half4 c = layer.sample(position + shift);
    // The creases: the slope of the noise lights one side of each fold and darkens the other.
    float e = 0.5;
    float dx = valueNoise(p + float2(e, 0.0)) - n1;
    float dy = valueNoise(p + float2(0.0, e)) - n1;
    float light = 1.0 + (dx - dy) * 1.6 * amount;
    float dark = 1.0 - 0.25 * amount * abs(n1 - 0.5) * 2.0;
    return half4(c.rgb * half(clamp(light * dark, 0.4, 1.4)), c.a);
}
