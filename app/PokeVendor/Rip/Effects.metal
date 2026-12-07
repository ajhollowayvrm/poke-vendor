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

static float3 rainbow(float h) {
    return 0.5 + 0.5 * cos(6.28318 * (h + float3(0.0, 0.33, 0.67)));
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

/// The finish of a hit card. It follows the tilt of the phone.
/// `kind`: 1 a rim (ex, V, and the other double rares), 2 a prism texture (illustration, special illustration, and secret
/// rares), 3 a gold foil, 4 a gold foil with dense glitter (hyper rares), 5 a silver glitter (shiny rares).
[[ stitchable ]] half4 holo(float2 position, half4 color, float2 size, float2 tilt, float time, float kind, float strength) {
    if (color.a < 0.01h) {
        return color;
    }
    float3 c = float3(color.rgb) / float(color.a);
    float2 uv = position / max(size, float2(1.0));
    float lum = dot(c, float3(0.299, 0.587, 0.114));
    float band = uv.x * 0.8 + uv.y * 0.6 + tilt.x * 0.9 + tilt.y * 0.5 + time * 0.04;
    // A soft glare line that crosses the card as the phone tilts.
    float along = uv.x * 0.7 + uv.y * 0.7 - 0.7 - tilt.x * 0.8 + tilt.y * 0.4;
    float glare = exp(-pow(along * 4.5, 2.0));
    float3 out = c;
    int k = int(kind + 0.5);

    if (k == 1) {
        float edge = min(min(uv.x, 1.0 - uv.x) * size.x, min(uv.y, 1.0 - uv.y) * size.y);
        float rim = 1.0 - smoothstep(0.0, size.x * 0.07, edge);
        float3 gold = mix(float3(1.0, 0.78, 0.30), float3(1.0, 0.97, 0.78), 0.5 + 0.5 * sin(band * 14.0));
        float3 foil = rainbow(band * 1.2 + lum * 0.2);
        out = c + (foil - 0.5) * 0.16 * smoothstep(0.2, 0.8, lum);
        out = mix(out, out * 0.4 + gold * 0.9, rim * 0.75);
        out += glare * 0.22;
    } else if (k == 2) {
        // Fine etched lines and a coarse wave pattern, under a rainbow that slides with the tilt.
        float lines = 0.5 + 0.5 * sin((position.x + position.y) * 0.9);
        float waves = valueNoise(position / 26.0 + tilt * 1.5);
        float texture = 0.55 + 0.25 * lines + 0.35 * waves;
        float3 foil = rainbow(band * 1.6 + lum * 0.35 + waves * 0.3);
        float mask = (0.35 + 0.65 * smoothstep(0.1, 0.85, lum)) * texture;
        out = c + (foil - 0.45) * 0.34 * mask;
        out += glare * 0.28 * (0.6 + 0.4 * waves);
        out += glitter(position, 5.0, 0.05, tilt, time) * 0.35;
    } else if (k == 3 || k == 4) {
        float3 tint = float3(1.12, 0.98, 0.62);
        float sweep = 0.5 + 0.5 * sin(band * 9.0);
        out = mix(c, c * tint, 0.35);
        out += float3(1.0, 0.86, 0.45) * glare * 0.45;
        out += float3(1.0, 0.92, 0.6) * sweep * 0.08 * smoothstep(0.3, 0.9, lum);
        float rate = k == 4 ? 0.16 : 0.05;
        out += float3(1.0, 0.95, 0.75) * glitter(position, k == 4 ? 4.0 : 6.0, rate, tilt, time) * (k == 4 ? 0.9 : 0.5);
    } else if (k == 5) {
        float3 foil = rainbow(band * 1.3 + lum * 0.3);
        out = c + (foil - 0.5) * 0.12;
        out += glare * 0.2;
        out += float3(0.92, 0.96, 1.0) * glitter(position, 4.5, 0.12, tilt, time) * 0.8;
    }

    out = clamp(mix(c, out, strength), 0.0, 1.0);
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
