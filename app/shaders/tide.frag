// Your day, the beach window behind the top of Today (docs/design/your-day-tide.md,
// "one quiet window"). Sky by the sun's altitude, a perspective sea with sets of
// waves, foam at the edge, and sand. Reserve is the tide line (uShore).
// Coordinates are logical points; q.y = 0 is the top of the screen.
#version 460 core
#include <flutter/runtime_effect.glsl>
precision highp float;

// Packed in vec4s: the iOS Simulator binds at most 14 uniform buffers.
uniform vec4 uA;  // width, height, dpr, points above the screen's top (pull to sync shows sky)
uniform vec4 uB;  // seconds (waves), width, twilight, daylight
uniform vec4 uC;  // horizon, tide line, fade start, fade end
uniform vec4 uD;  // mist, exposure, swash, wave energy
uniform vec4 uE;  // lit, night, saturation, -
uniform vec4 uTop4;
uniform vec4 uHor4;
uniform vec4 uSea4;
uniform vec4 uSand4;
uniform vec4 uSunC4;
uniform vec4 uPage4;
uniform vec4 uSun4;   // x, y, strength
uniform vec4 uMoon4;  // x, y, strength
#define uDpr uA.z
#define uOff uA.w
#define uT uB.x
#define uW uB.y
#define uTwi uB.z
#define uDay uB.w
#define uHz uC.x
#define uShore uC.y
#define uFade0 uC.z
#define uFade1 uC.w
#define uMist uD.x
#define uExpo uD.y
#define uSwash uD.z
#define uWave uD.w
#define uLit uE.x
#define uNight uE.y
#define uSat uE.z
#define uTop uTop4.rgb
#define uHor uHor4.rgb
#define uSea uSea4.rgb
#define uSand uSand4.rgb
#define uSunC uSunC4.rgb
#define uPage uPage4.rgb
#define uSun uSun4.xyz
#define uMoon uMoon4.xyz

out vec4 fragColor;

float h21(vec2 p) { p = fract(p * vec2(233.34, 851.73)); p += dot(p, p + 23.45); return fract(p.x * p.y); }
float n2(vec2 p) {
  vec2 i = floor(p), f = fract(p);
  f = f * f * (3. - 2. * f);
  return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

vec3 skyCol(vec2 q, float k) {
  float v = clamp((uHz - q.y) / uHz, 0., 1.);
  vec3 c = mix(uHor, uTop, pow(v, .6));
  c = mix(c, uHor * 1.05 + .015, exp(-max(uHz - q.y, 0.) / 9.) * .5);
  vec2 d = q - uSun.xy; d.y *= 1.25; float r = length(d);
  c += uSunC * uSun.z * (.15 * exp(-r / 22.) + .10 * exp(-r / 110.) + .06 * exp(-r / 340.)) * k;
  float tx = (q.x - uSun.x) / 170.;
  c += vec3(1., .56, .36) * uTwi * .42 * exp(-tx * tx) * exp(-max(uHz - q.y, 0.) / 48.) * k;
  float rm = length(q - uMoon.xy);
  c += vec3(.78, .84, 1.) * uMoon.z * (.15 * exp(-rm / 26.) + .06 * exp(-rm / 130.)) * k;
  return c;
}

void main() {
  vec2 fc = FlutterFragCoord().xy;
  vec2 q = vec2(fc.x, fc.y - uOff);
  float dy = q.y - uHz, t = uT;
  float cyc = fract(t / 11.);
  float run = smoothstep(0., .38, cyc) * (1. - smoothstep(.38, 1., cyc));
  float rag = (n2(vec2(q.x * .018, t * .12)) - .5) * 5. + (n2(vec2(q.x * .07, t * .3)) - .5) * 1.6;
  float sw = uSwash * (.15 + .85 * run) * (.75 + .5 * n2(vec2(q.x * .008, floor(t / 11.)))) + rag;
  float shore = uShore + sw;
  vec3 col;
  if (dy < 0.) {
    col = skyCol(q, 1.);
    if (uNight > 0.) {
      vec2 g = floor(q / 7.);
      float h = h21(g);
      if (h > .976) {
        vec2 c = (g + .5 + (vec2(h21(g + 3.1), h21(g + 7.7)) - .5) * .7) * 7.;
        float b = smoothstep(1., 0., length(q - c)) * (h - .976) * 42. * uNight * smoothstep(0., 70., -dy);
        col += vec3(b * .85);
      }
    }
    col *= 1. - .13 * smoothstep(300., 60., q.y) * (1. - uNight);
    if (uSun.z > 0.) {
      float rr = length(q - uSun.xy);
      float l = rr / 8.5;
      vec3 sc = mix(uSunC, vec3(1.), .7 - .25 * l * l) * 1.35;
      col = mix(col, sc, smoothstep(10.5, 6.5, rr) * smoothstep(0., 1.2, -dy) * clamp(uSun.z * 1.8, 0., 1.) * uSun4.w);
      col += mix(uSunC, vec3(1.), .5) * uSun.z * .10 * uSun4.w * exp(-rr / 16.);
    }
  } else if (q.y < shore) {
    float d = max(dy, .6), near = clamp(d / 260., 0., 1.);
    vec2 P = vec2((q.x - uW * .5) / d, 240. / d);
    float fp = 240. / (d * d);
    vec2 g = vec2(0.);
    vec2 D0 = normalize(vec2(.18, 1.)), D1 = normalize(vec2(-.42, 1.)), D2 = normalize(vec2(.7, 1.)), D3 = normalize(vec2(-.15, 1.)), D4 = normalize(vec2(.35, 1.));
    g += .5 * D0 * cos(dot(D0, P) * 21. + t * 1.1) * (1. - smoothstep(.04, .12, fp * 21.));
    g += .45 * D1 * cos(dot(D1, P) * 34. + t * 1.45) * (1. - smoothstep(.04, .12, fp * 34.));
    g += .4 * D2 * cos(dot(D2, P) * 55. + t * 1.8) * (1. - smoothstep(.04, .12, fp * 55.));
    g += .35 * D3 * cos(dot(D3, P) * 89. + t * 2.3) * (1. - smoothstep(.04, .12, fp * 89.));
    g += .3 * D4 * cos(dot(D4, P) * 144. + t * 2.9) * (1. - smoothstep(.04, .12, fp * 144.));
    g *= uWave * .5;
    vec2 qr = vec2(q.x + g.x * (2. + 14. * near), uHz - d + g.y * d * .55);
    qr.y = min(qr.y, uHz - .5);
    vec3 refl = skyCol(qr, 1.12);
    // A soft column of light under the sun; low-frequency shimmer, no sparkle.
    float shim = .2 + .8 * smoothstep(.3, .8, n2(vec2(P.x * 5., P.y * 12.) + vec2(t * .08, -t * .12)));
    float ws = (5. + 60. * near) * (.55 + .45 * smoothstep(0., 120., uHz - uSun.y));
    float gx = (q.x - uSun.x) / ws;
    refl += mix(uSunC, vec3(1.), .45) * uSun.z * exp(-gx * gx) * (.16 + .18 * shim) * (1. - near * .35) * smoothstep(-2., 6., d);
    float gm = (q.x - uMoon.x) / (4. + 40. * near);
    refl += vec3(.86, .9, 1.) * uMoon.z * uLit * (1. - uDay) * exp(-gm * gm) * (.08 + .2 * shim) * (1. - near * .4);
    float fres = mix(.28, 1., pow(1. - near, 3.));
    float e = shore - q.y, shal = smoothstep(46., 0., e);
    vec3 turq = mix(uSea, vec3(.26, .69, .80), .6 * uDay);
    vec3 body = mix(uSea, turq, smoothstep(80., 10., e));
    body = mix(body, mix(uSand * .82, turq, .35), smoothstep(14., 0., e) * .7);
    col = mix(body, refl, fres * (1. - shal * .55));
    col += mix(uHor, vec3(1.), .3) * .09 * clamp(g.y * 1.6, 0., 1.) * (1. - near * .3);
    col *= 1. - .07 * clamp(-g.y * 1.6, 0., 1.);
    col = mix(col, uHor * 1.02, exp(-d / 4.5) * .85);
    col = mix(col, mix(uHor, vec3(1.), .18), uMist * (.55 + .3 * n2(vec2(P.x * .12 + t * .04, P.y * .07))));
    float live = smoothstep(0., .08, cyc) * (1. - smoothstep(.3, .38, cyc));
    float ce = 46. * (1. - smoothstep(0., .36, cyc)) + 3.;
    float crest = smoothstep(2.2, 0., abs(e - ce - rag * .4)) * live * (.55 + .45 * n2(vec2(q.x * .09, t * .4)));
    col *= 1. - .1 * smoothstep(8., 0., e - ce) * step(ce, e) * live;
    float fw = 2. + 3.5 * n2(vec2(q.x * .06, t * .25));
    float edge = smoothstep(fw, 0., e) * (.6 + .4 * n2(vec2(q.x * .35, q.y * .6 + t * .5)));
    vec3 foam = mix(vec3(1.), uHor, .15) * (.3 + .7 * uLit);
    col = mix(col, foam, clamp(edge * .7 + crest * .25, 0., 1.) * .75);
  } else {
    float d = max(dy, .6);
    vec2 P = vec2((q.x - uW * .5) / d, 240. / d);
    // Dry sand becomes the page as it climbs the beach, so the window ends
    // in the page's own material in either theme, never through grey.
    vec3 s = mix(uSand, uPage / max(uExpo, .01), smoothstep(uShore + 4., uFade1, q.y));
    s *= .965 + .07 * n2(P * vec2(2.2, 5.));
    float rip = sin(P.y * 34. + P.x * 6. + n2(vec2(P.x * 3., P.y * 6.)) * 5.) * .5 + .5;
    s *= 1. - .022 * rip;
    s *= 1. + (h21(floor(fc * uDpr)) - .5) * .06;
    float gs = (q.x - uSun.x) / 150.;
    s += uSunC * .05 * uDay * uSun.z * exp(-gs * gs);
    vec3 mir = skyCol(vec2(q.x, uHz - d), .75);
    float reach = uShore + uSwash + 6.;
    float wet = 1. - smoothstep(shore, reach + 8., q.y);
    float gw = (q.x - uSun.x) / (30. + .2 * (q.y - uHz));
    vec3 wetc = mix(s * .62, mir, .34) + mix(uSunC, vec3(1.), .4) * uSun.z * exp(-gw * gw) * .35;
    s = mix(s, wetc, wet);
    s = mix(s, mir, smoothstep(4., 0., q.y - shore) * .3);
    col = s;
  }
  col *= uExpo;
  col = mix(vec3(dot(col, vec3(.2126, .7152, .0722))), col, uSat);
  float fk = smoothstep(uFade0, uFade1, q.y);
  col = mix(col, uPage, fk * fk * (3. - 2. * fk));
  col += (h21(fc * uDpr + fract(t)) - .5) / 255.;
  fragColor = vec4(col, 1.);
}
