import 'dart:math' as math;

// Where the sun, moon and bright stars are, offline. Sun: NOAA/Meeus low
// precision. Moon: Astronomical Almanac low precision. Checked against PyEphem
// (docs/design/your-day.md): sun within 0.01 degrees, moon within 0.17.
const _d2r = math.pi / 180, _r2d = 180 / math.pi;
double _s(double d) => math.sin(d * _d2r);
double _c(double d) => math.cos(d * _d2r);
double _t(double d) => math.tan(d * _d2r);
double _mod360(double x) => ((x % 360) + 360) % 360;
double _wrap180(double x) {
  final m = _mod360(x);
  return m > 180 ? m - 360 : m;
}

double _julian(double ms) => ms / 86400000 + 2440587.5;
double _gmst(double jd) {
  final d = jd - 2451545, t = d / 36525;
  return _mod360(280.46061837 + 360.98564736629 * d + 0.000387933 * t * t);
}

({double ra, double dec}) _eq(double lambda, double beta, double eps) {
  final x = _c(beta) * _c(lambda);
  final y = _c(eps) * _c(beta) * _s(lambda) - _s(eps) * _s(beta);
  final z = _s(eps) * _c(beta) * _s(lambda) + _c(eps) * _s(beta);
  return (ra: _mod360(math.atan2(y, x) * _r2d), dec: math.asin(z) * _r2d);
}

({double ra, double dec, double lambda}) _sunPos(double jd) {
  final t = (jd - 2451545) / 36525;
  final l0 = _mod360(280.46646 + 36000.76983 * t + 0.0003032 * t * t);
  final m = _mod360(357.52911 + 35999.05029 * t - 0.0001537 * t * t);
  final c = (1.914602 - 0.004817 * t) * _s(m) + (0.019993 - 0.000101 * t) * _s(2 * m) + 0.000289 * _s(3 * m);
  final om = 125.04 - 1934.136 * t;
  final lambda = l0 + c - 0.00569 - 0.00478 * _s(om);
  final eps = 23.439291 - 0.0130042 * t + 0.00256 * _c(om);
  final e = _eq(lambda, 0, eps);
  return (ra: e.ra, dec: e.dec, lambda: lambda);
}

({double ra, double dec, double lambda, double par}) _moonPos(double jd) {
  final t = (jd - 2451545) / 36525;
  final lambda = 218.32 + 481267.881 * t + 6.29 * _s(135.0 + 477198.87 * t) - 1.27 * _s(259.3 - 413335.36 * t) + 0.66 * _s(235.7 + 890534.22 * t) + 0.21 * _s(269.9 + 954397.74 * t) - 0.19 * _s(357.5 + 35999.05 * t) - 0.11 * _s(186.5 + 966404.03 * t);
  final beta = 5.13 * _s(93.3 + 483202.02 * t) + 0.28 * _s(228.2 + 960400.89 * t) - 0.28 * _s(318.3 + 6003.15 * t) - 0.17 * _s(217.6 - 407332.21 * t);
  final par = 0.9508 + 0.0518 * _c(135.0 + 477198.87 * t) + 0.0095 * _c(259.3 - 413335.36 * t) + 0.0078 * _c(235.7 + 890534.22 * t) + 0.0028 * _c(269.9 + 954397.74 * t);
  final e = _eq(lambda, beta, 23.439291 - 0.0130042 * t);
  return (ra: e.ra, dec: e.dec, lambda: _mod360(lambda), par: par);
}

({double h, double alt}) _horizontal(double ra, double dec, double jd, double lat, double lon) {
  final h = _wrap180(_gmst(jd) + lon - ra);
  return (h: h, alt: math.asin(_s(lat) * _s(dec) + _c(lat) * _c(dec) * _c(h)) * _r2d);
}

class SunNow {
  const SunNow(this.h, this.alt);
  final double h, alt;
}

class MoonNow {
  const MoonNow(this.h, this.alt, this.i, this.illum, this.age, this.limbTilt, this.northTilt);
  final double h, alt, i, illum, age, limbTilt, northTilt;
}

SunNow sunAt(double ms, double lat, double lon) {
  final jd = _julian(ms), e = _sunPos(jd), h = _horizontal(e.ra, e.dec, jd, lat, lon);
  return SunNow(h.h, h.alt + 0.833);
}

MoonNow moonAt(double ms, double lat, double lon) {
  final jd = _julian(ms), e = _moonPos(jd), h = _horizontal(e.ra, e.dec, jd, lat, lon), s = _sunPos(jd);
  final topo = h.alt - e.par * _c(h.alt), dRa = s.ra - e.ra;
  final psi = math.acos(_s(s.dec) * _s(e.dec) + _c(s.dec) * _c(e.dec) * _c(dRa)) * _r2d;
  final earthMoon = 6378.14 / _s(e.par);
  const earthSun = 149597870.0;
  final i = math.atan2(earthSun * _s(psi), earthMoon - earthSun * _c(psi)) * _r2d;
  final chi = math.atan2(_c(s.dec) * _s(dRa), _s(s.dec) * _c(e.dec) - _c(s.dec) * _s(e.dec) * _c(dRa)) * _r2d;
  final q = math.atan2(_s(h.h), _t(lat) * _c(e.dec) - _s(e.dec) * _c(h.h)) * _r2d;
  return MoonNow(h.h, topo + 0.57, i, (1 + _c(i)) / 2, _mod360(e.lambda - s.lambda), chi - q, -q);
}

({double h, double alt}) starAt(double ms, double ra, double dec, double lat, double lon) => _horizontal(ra, dec, _julian(ms), lat, lon);

class SkyCrossing {
  const SkyCrossing(this.ms, this.rising);
  final double ms;
  final bool rising;
}

List<SkyCrossing> skyCrossings(double Function(double) fn, double from, double to) {
  const step = 4 * 60000.0;
  final out = <SkyCrossing>[];
  var t0 = from, a0 = fn(t0);
  for (var t = from + step; t <= to; t += step) {
    final a1 = fn(t);
    if (a0 < 0 != a1 < 0) {
      var lo = t0, hi = t, alo = a0;
      for (var k = 0; k < 18; k++) {
        final m = (lo + hi) / 2, am = fn(m);
        if (alo < 0 == am < 0) {
          lo = m;
          alo = am;
        } else {
          hi = m;
        }
      }
      out.add(SkyCrossing((lo + hi) / 2, a1 > 0));
    }
    t0 = t;
    a0 = a1;
  }
  return out;
}

/// The moon's phase from its age in degrees past new.
String moonPhaseName(double a) {
  if (a < 6 || a >= 354) return 'New moon';
  if (a < 84) return 'Waxing crescent';
  if (a < 96) return 'First quarter';
  if (a < 174) return 'Waxing gibbous';
  if (a < 186) return 'Full moon';
  if (a < 264) return 'Waning gibbous';
  if (a < 276) return 'Last quarter';
  return 'Waning crescent';
}

/// Bright stars: right ascension in hours, declination, magnitude.
const skyStars = <List<double>>[[6.752,-16.72,-1.46],[6.399,-52.7,-.74],[14.261,19.18,-.05],[14.66,-60.83,-.27],[18.616,38.78,.03],[5.278,46,.08],[5.242,-8.2,.13],[7.655,5.22,.34],[5.919,7.41,.5],[1.629,-57.24,.46],[14.064,-60.37,.61],[19.846,8.87,.76],[12.443,-63.1,.77],[4.599,16.51,.85],[16.49,-26.43,.96],[13.42,-11.16,.97],[7.755,28.03,1.14],[22.961,-29.62,1.16],[20.69,45.28,1.25],[12.795,-59.69,1.25],[10.14,11.97,1.35],[6.977,-28.97,1.5],[7.577,31.89,1.58],[17.56,-37.1,1.62],[12.519,-57.11,1.63],[5.419,6.35,1.64],[5.438,28.61,1.65],[5.604,-1.2,1.69],[5.679,-1.94,1.74],[5.533,-.3,2.2],[5.796,-9.67,2.06],[11.062,61.75,1.79],[11.031,56.38,2.37],[11.897,53.69,2.44],[12.257,57.03,3.3],[12.9,55.96,1.76],[13.399,54.93,2.23],[13.792,49.31,1.85],[2.53,89.26,1.98],[6.629,16.4,1.93],[3.405,49.86,1.79],[3.136,40.96,2.1],[.14,29.09,2.06],[18.921,-26.3,2.05],[18.403,-34.38,1.85],[20.427,-56.74,1.94],[9.46,-8.66,1.98],[2.12,23.46,2],[.727,-17.99,2.04],[20.37,40.26,2.2],[19.512,27.96,3.1],[11.818,14.57,2.14],[3.79,24.1,2.8],[23.08,15.21,2.5]];
