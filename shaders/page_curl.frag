// A page turning: the sheet (uFront) wraps around a cylinder over the page
// beneath (uUnder). See lib/features/reader/presentation/page_curl/
// curl_geometry.dart for the model:
//
//   s < 0          flat, face up, in place
//   0 <= s <= PI R on the cylinder (front half, then the back half)
//   s > PI R       past the top: flat again, face down, at d = -(s - PI R)
//
// where s is a point's unrolled distance from the fold line and d its
// distance on screen. Light: the front darkens as it turns away, the back
// is the page's own ink seen through thin paper (mirrored, faint), a
// specular band runs along the crest, and the lifted sheet casts a soft
// shadow on the page beneath that fades as it lands (uShadow).
//
// Two pages (an open book): the canvas is the whole spread and the sheet
// its right half, bound at the spine (uSpine, the sheet's left edge). The
// back of the sheet is the next spread's left page (uBack), and left of the
// spine lies the left page under it (uUnderLeft), until the sheet covers it.
// With one page, uSpine is 0 and nothing is drawn left of it.
//
// Mirrored (two pages, a turn back): the left page peels off from its
// outer edge and lands on the right, the forward turn seen in a mirror.
// The canvas is drawn mirrored over the spine, and every page sampled
// mirrored too, so the pages read the right way round: uFront is then the
// left page, uUnder the left page beneath it (none: uHasUnder is 0, the
// desk beside the cover), uBack the right page it lands as, and
// uUnderLeft the right page it lands on.
#version 460 core
#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uSize;       // the sheet, in pixels
uniform vec2 uPoint;      // a point on the fold line (sheet coordinates)
uniform vec2 uDir;        // unit vector toward the lifted edge
uniform float uRadius;    // cylinder radius
uniform float uShadow;    // 0..1: how strong the shadows are
uniform float uBackInk;   // 0..1: how much ink shows through the back
uniform vec4 uPaper;      // paper colour (the back, the empty page beneath)
uniform float uSpine;     // x of the sheet's bound edge on the canvas
uniform float uTwoPages;  // 1: the back is uBack, uUnderLeft lies left
uniform float uHasLeft;   // 1: there is a page left of the spine
uniform float uMirror;    // 1: drawn mirrored over the spine (see above)
uniform float uHasUnder;  // 1: there is a page beneath the sheet
uniform sampler2D uFront; // the sheet being turned
uniform sampler2D uUnder; // the page beneath it
uniform sampler2D uBack;  // two pages: the page on the sheet's back
uniform sampler2D uUnderLeft; // two pages: the left page beneath

out vec4 fragColor;

const float PI = 3.14159265359;

bool inSheet(vec2 p) {
  return p.x >= 0.0 && p.y >= 0.0 && p.x <= uSize.x && p.y <= uSize.y;
}

// Where pixel `q` of a page (as it lies unmirrored) is in its image.
vec2 uv(vec2 q) {
  return (uMirror > 0.5 ? vec2(uSize.x - q.x, q.y) : q) / uSize;
}

vec3 sampleFront(vec2 p) { return texture(uFront, uv(p)).rgb; }
vec3 sampleUnder(vec2 p) { return texture(uUnder, uv(p)).rgb; }

// The back of the sheet at source point `src`, at angle `theta` on the
// cylinder (PI when lying flat on top).
vec3 backOfSheet(vec2 src, float theta) {
  // Two pages: the next left page, which lands where the sheet's point
  // `src` lands, mirrored over the spine. One page: the page's own ink
  // through the paper.
  vec3 ink = uTwoPages > 0.5
      ? texture(uBack, uv(vec2(uSize.x - src.x, src.y))).rgb
      : mix(uPaper.rgb, sampleFront(src), uBackInk);
  // Facing up (theta = PI) it is fully lit; edge on (PI/2), darker.
  float facing = -cos(theta);
  float light = 0.72 + 0.28 * facing;
  // A soft highlight on the crest of the curve.
  float crest = exp(-pow((theta - 0.68 * PI) / 0.09, 2.0));
  // On dark paper (the dark theme) a full-strength glint would glare.
  float sheen = 0.18 * max(uPaper.r, max(uPaper.g, uPaper.b));
  return ink * light + vec3(sheen * crest * uShadow);
}

// One exit, at the end: Windows' shader compiler can fail on a main() that
// samples textures and returns early (flutter/flutter#190809). Each layer
// draws only where none above it did.
void main() {
  // Sheet coordinates: the spine at x = 0.
  vec2 p = FlutterFragCoord().xy - vec2(uSpine, 0.0);
  if (uMirror > 0.5) p.x = -p.x;
  float r = max(uRadius, 0.0001);
  float d = dot(p - uPoint, uDir);
  vec2 foot = p - uDir * d;
  vec4 color = vec4(0.0);
  bool drawn = false;

  // 1. The back of the sheet, on top of everything where it is.
  if (d <= r) {
    float theta;
    float s;
    if (d < 0.0) {
      theta = PI;
      s = PI * r - d;
    } else {
      theta = PI - asin(clamp(d / r, 0.0, 1.0));
      s = theta * r;
    }
    vec2 src = foot + uDir * s;
    if (inSheet(src)) {
      color = vec4(backOfSheet(src, theta), 1.0);
      drawn = true;
    }
  }

  // 2. The front of the sheet, rising up the cylinder.
  if (!drawn && d >= 0.0 && d <= r) {
    float theta = asin(clamp(d / r, 0.0, 1.0));
    vec2 src = foot + uDir * (theta * r);
    if (inSheet(src)) {
      // Turning away from the light, and into the shade of the fold.
      float light = 0.62 + 0.38 * cos(theta);
      color = vec4(sampleFront(src) * light, 1.0);
      drawn = true;
    }
  }

  if (!drawn) {
    if (p.x < 0.0) {
      // 3. Left of the spine (two pages): the left page beneath, or the
      //    desk (nothing drawn) beside the cover.
      if (uHasLeft > 0.5) {
        color = vec4(texture(uUnderLeft, uv(vec2(p.x + uSize.x, p.y))).rgb, 1.0);
      }
    } else if (d < 0.0) {
      // 4. The sheet still lying flat, face up. Near the fold it is shaded
      //    by the curl above it.
      float shade = 1.0 - 0.22 * uShadow * exp(d / (0.7 * r + 2.0));
      color = vec4(sampleFront(p) * shade, 1.0);
    } else if (uHasUnder > 0.5) {
      // 5. The page beneath, under the shadow of the lifted sheet: dark and
      //    sharp close to the curl, soft further away. None: the desk.
      float spread = 0.9 * r + 6.0;
      float shadow = 0.5 * uShadow * exp(-(d - r) / spread);
      color = vec4(sampleUnder(p) * (1.0 - shadow), 1.0);
    }
  }

  fragColor = color;
}
