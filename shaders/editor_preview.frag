#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uSize;
uniform sampler2D uTexture;

uniform float uExposure;    // -1 .. 1
uniform float uContrast;    // -1 .. 1
uniform float uBrightness;  // -1 .. 1
uniform float uHighlights;  // -1 .. 1
uniform float uShadows;     // -1 .. 1
uniform float uSaturation;  // -1 .. 1
uniform float uVibrance;    // -1 .. 1
uniform float uTemperature; // -1 .. 1 (cool .. warm)
uniform float uTint;        // -1 .. 1 (green .. magenta)
uniform float uFade;        // 0 .. 1
uniform float uVignette;    // 0 .. 1
uniform float uGrain;       // 0 .. 1
uniform float uBlur;        // 0 .. 1
uniform float uSharpen;     // 0 .. 1
uniform float uClarity;     // 0 .. 1
uniform float uSeed;

out vec4 fragColor;

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

vec3 sampleAt(vec2 uv) {
  return texture(uTexture, clamp(uv, vec2(0.0), vec2(1.0))).rgb;
}

vec3 blur5(vec2 uv, vec2 px) {
  vec3 sum = sampleAt(uv) * 2.0;
  sum += sampleAt(uv + vec2(px.x, 0.0));
  sum += sampleAt(uv - vec2(px.x, 0.0));
  sum += sampleAt(uv + vec2(0.0, px.y));
  sum += sampleAt(uv - vec2(0.0, px.y));
  return sum / 6.0;
}

float hash12(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;
  #ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
  #endif

  vec2 px = 1.0 / uSize;
  vec3 c = sampleAt(uv);

  // Exposure in stops (compressed) and brightness offset.
  c *= exp2(uExposure * 1.35);
  c += vec3(uBrightness * 0.22);

  // Highlight recovery and shadow lift.
  float lum = dot(c, LUMA);
  float hiMask = smoothstep(0.52, 1.0, lum);
  float shMask = 1.0 - smoothstep(0.0, 0.55, lum);
  c *= 1.0 + uHighlights * 0.55 * hiMask;
  c += vec3(uShadows * 0.20 * shMask);

  // White balance.
  c.r += uTemperature * 0.075;
  c.b -= uTemperature * 0.075;
  c.g += uTint * 0.06;
  c.r -= uTint * 0.03;
  c.b -= uTint * 0.03;

  // Tone.
  c = (c - 0.5) * (1.0 + uContrast * 0.9) + 0.5;

  // Saturation and vibrance.
  lum = dot(c, LUMA);
  c = mix(vec3(lum), c, 1.0 + uSaturation);
  float mx = max(max(c.r, c.g), c.b);
  float mn = min(min(c.r, c.g), c.b);
  float sat = mx - mn;
  c = mix(vec3(lum), c, 1.0 + uVibrance * 0.55 * (1.0 - sat));

  // Sharpen and clarity (unsharp masks at two radii).
  vec3 c2 = c;
  if (uSharpen > 0.001) {
    vec3 soft = (sampleAt(uv + vec2(px.x, 0.0)) +
                 sampleAt(uv - vec2(px.x, 0.0)) +
                 sampleAt(uv + vec2(0.0, px.y)) +
                 sampleAt(uv - vec2(0.0, px.y))) * 0.25;
    c2 += (c2 - soft) * uSharpen * 1.7;
  }
  if (uClarity > 0.001) {
    vec2 p3 = px * 3.0;
    vec3 softWide = (sampleAt(uv + vec2(p3.x, 0.0)) +
                     sampleAt(uv - vec2(p3.x, 0.0)) +
                     sampleAt(uv + vec2(0.0, p3.y)) +
                     sampleAt(uv - vec2(0.0, p3.y))) * 0.25;
    c2 += (c2 - softWide) * uClarity * 0.9;
  }
  c = c2;

  // Soft blur.
  if (uBlur > 0.001) {
    vec2 bp = px * (1.0 + uBlur * 5.0);
    vec3 soft = blur5(uv, bp);
    vec3 wider = (sampleAt(uv + vec2(bp.x * 2.0, bp.y * 2.0)) +
                  sampleAt(uv - vec2(bp.x * 2.0, bp.y * 2.0)) +
                  sampleAt(uv + vec2(bp.x * 2.0, -bp.y * 2.0)) +
                  sampleAt(uv - vec2(bp.x * 2.0, -bp.y * 2.0))) * 0.25;
    c = mix(c, (soft + wider) * 0.5, clamp(uBlur * 1.15, 0.0, 1.0));
  }

  // Fade lifts blacks and compresses highlights.
  c = mix(c, c * 0.80 + vec3(0.13), uFade);

  // Vignette.
  vec2 q = (uv - 0.5) * vec2(1.0, 0.92);
  float vig = 1.0 - uVignette * smoothstep(0.22, 0.78, length(q) * 1.35);
  c *= vig;

  // Film grain (luminance-weighted so shadows feel organic).
  if (uGrain > 0.001) {
    float n = hash12(uv * uSize + uSeed * 17.0) - 0.5;
    c += n * uGrain * 0.11 * (1.0 - 0.35 * smoothstep(0.3, 1.0, lum));
  }

  // Gentle highlight roll-off.
  c = clamp(c, 0.0, 2.0);
  c = c / (1.0 + max(c - 1.0, 0.0) * 0.6);
  fragColor = vec4(clamp(c, 0.0, 1.0), 1.0);
}
