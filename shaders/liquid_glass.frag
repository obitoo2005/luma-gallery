#include <flutter/runtime_effect.glsl>

precision highp float;

// Set automatically by the engine when used with ImageFilter.shader:
// uSize = size of the filtered backdrop texture.
uniform vec2 uSize;
uniform sampler2D uTexture;

// Set by Luma's glass widget.
uniform vec2 uResolution;   // logical size of the glass surface
uniform float uRadius;      // corner radius in logical pixels
uniform float uThickness;   // optical thickness / edge band
uniform float uBlur;        // backdrop blur radius in logical pixels
uniform float uRefraction;  // edge refraction strength
uniform float uDispersion;  // chromatic dispersion near the rim
uniform float uFresnel;     // rim highlight strength
uniform vec2 uPointer;      // local pointer position, -1 when idle
uniform float uPointerStrength;
uniform float uTime;
uniform float uQuality;     // 0 low, 1 balanced, 2 high
uniform float uTint;        // -0.12 .. 0.12 luminance offset
uniform vec4 uTintColor;    // adaptive tint (rgb + opacity)

out vec4 fragColor;

const float GOLDEN_ANGLE = 2.39996323;

float sdRoundRect(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + r;
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

vec3 sampleBackdrop(vec2 uv) {
  return texture(uTexture, clamp(uv, vec2(0.0), vec2(1.0))).rgb;
}

vec3 blurredBackdrop(vec2 uv, int taps, float radius) {
  vec3 sum = vec3(0.0);
  for (int i = 0; i < 16; i++) {
    if (i >= taps) break;
    float fi = float(i);
    float r = sqrt((fi + 0.5) / float(taps)) * radius;
    float a = fi * GOLDEN_ANGLE;
    vec2 offset = vec2(cos(a), sin(a)) * r / max(uResolution, vec2(1.0));
    sum += sampleBackdrop(uv + offset);
  }
  return sum / float(taps);
}

void main() {
  // FlutterFragCoord is in filtered-texture pixels; normalize it.
  vec2 uv = FlutterFragCoord().xy / max(uSize, vec2(1.0));

  // Impeller's GLES backend renders image filters with a flipped Y axis.
  #ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
  #endif

  vec2 p = (uv - 0.5) * uResolution;
  vec2 halfSize = uResolution * 0.5;
  float sd = sdRoundRect(p, halfSize, uRadius);

  // Analytic-ish normal from the rounded-rect SDF.
  vec2 grad = vec2(
    sdRoundRect(p + vec2(1.0, 0.0), halfSize, uRadius) - sd,
    sdRoundRect(p + vec2(0.0, 1.0), halfSize, uRadius) - sd
  );
  vec2 normal = length(grad) > 0.0001 ? normalize(grad) : vec2(0.0);

  // 1 at the rim, 0 in the interior.
  float edge = 1.0 - clamp(-sd / max(uThickness, 1.0), 0.0, 1.0);
  float edgePow = pow(edge, 2.2);

  // Refract the backdrop toward the rim like a thick glass slab.
  vec2 refraction = normal * edgePow * uRefraction * uThickness /
      max(uResolution, vec2(1.0));

  // Interactive lens deformation under the finger.
  vec2 pointerPx = uPointer - halfSize;
  vec2 delta = p - pointerPx;
  float dist2 = dot(delta, delta);
  float sigma = min(uResolution.x, uResolution.y) * 0.24;
  float influence = exp(-dist2 / (2.0 * sigma * sigma)) * uPointerStrength;
  refraction += normalize(delta + vec2(0.0001)) * influence * 14.0 /
      max(uResolution, vec2(1.0));

  vec2 baseUv = uv + refraction;

  int taps = 4;
  if (uQuality > 1.5) {
    taps = 16;
  } else if (uQuality > 0.5) {
    taps = 10;
  }

  vec3 color = blurredBackdrop(baseUv, taps, uBlur);

  // Subtle chromatic dispersion: bend red and blue slightly differently.
  if (uQuality > 1.5 && uDispersion > 0.0) {
    vec2 fringe = refraction * (1.0 + uDispersion * 2.0);
    color.r = mix(color.r, sampleBackdrop(uv + fringe).r, 0.35);
    vec2 fringeB = refraction * (1.0 - uDispersion * 2.0);
    color.b = mix(color.b, sampleBackdrop(uv + fringeB).b, 0.35);
  }

  // Adaptive tint keeps foreground text readable over any photograph.
  color = mix(color, uTintColor.rgb, clamp(uTintColor.a, 0.0, 0.9));
  color *= (1.0 + uTint);

  // Fresnel-style rim light and specular glint.
  float rimWidth = max(uThickness * 1.25, 1.2);
  float rim = 1.0 - smoothstep(0.0, rimWidth, abs(sd));
  vec3 lightDir = normalize(vec3(-0.55, -0.78, 0.42));
  float ndl = max(dot(normal, normalize(lightDir.xy)), 0.0);
  float specular = pow(ndl, 7.0) * rim;
  color += vec3(1.0) * specular * uFresnel * 0.55;

  float topRim = max(0.0, -normal.y) * rim;
  color += vec3(1.0) * topRim * 0.10;

  // A whisper of animated shimmer, kept far below distraction level.
  float shimmer = sin(uTime * 0.7 + uv.x * 3.0) * 0.0025;
  color += vec3(shimmer);

  // Interior thickness shading.
  color *= 1.0 - rim * 0.05 * (1.0 - ndl);
  color += uTintColor.rgb * rim * 0.05;

  // Pointer glint.
  float glint = exp(-dist2 / (2.0 * pow(sigma * 0.32, 2.0))) * uPointerStrength;
  color += vec3(1.0) * glint * 0.07;

  fragColor = vec4(color, 1.0);
}
