import 'package:metrics/metrics.dart';
import 'package:test/test.dart';

// Reference positions from PyEphem: time, lat, lon, sun height, moon height,
// lit share of the moon. PyEphem's heights are geometric; ours fold in
// refraction and the discs' size, so that 0 is rise and set.
const _ref = <(int, double, double, double, double, double)>[
  (1773975600000, 40.71, -74.01, -40.7439, -28.3039, 0.01557),
  (1807380000000, 69.65, 18.96, 1.2281, 33.5785, 0.16669),
  (1773986400000, 51.51, -0.13, -1.3647, -3.296, 0.01935),
  (1782054000000, -33.87, 151.21, -72.7221, -16.8194, 0.47127),
  (1782021600000, 69.65, 18.96, 28.3098, -17.4816, 0.43216),
  (1793502000000, 12.97, 77.59, 30.54, 49.1891, 0.58342),
  (1768500000000, 12.97, 77.59, -73.7495, -64.2138, 0.09012),
  (1782000000000, 69.65, 18.96, 4.035, -7.7251, 0.40603),
  (1782043200000, 40.71, -74.01, 26.4662, -45.7049, 0.45826),
  (1768510800000, 40.71, -74.01, 7.75, -22.1488, 0.08342),
  (1797832800000, 51.51, -0.13, -17.9093, -6.5008, 0.88495),
  (1807358400000, 69.65, 18.96, 27.1508, 43.235, 0.14617),
  (1782032400000, 69.65, 18.96, 41.1838, -6.949, 0.44522),
  (1793523600000, -33.87, 151.21, -8.0358, -67.9021, 0.55523),
  (1782054000000, 51.51, -0.13, 45.9908, 26.2875, 0.47127),
  (1768500000000, 40.71, -74.01, 26.9793, 5.4247, 0.09012),
  (1797843600000, 69.65, 18.96, -4.8798, 2.4914, 0.89413),
  (1788642000000, -33.87, 151.21, 9.8758, 27.4317, 0.32612),
  (1768510800000, 12.97, 77.59, -60.0727, -27.6093, 0.08342),
  (1793491200000, 12.97, 77.59, -11.0761, 79.4717, 0.59746),
  (1788577200000, 51.51, -0.13, -20.0337, 43.5376, 0.40988),
  (1782054000000, 12.97, 77.59, -22.7221, 51.0143, 0.47127),
  (1797832800000, 40.71, -74.01, -67.8569, 36.2317, 0.88495),
  (1774040400000, 12.97, 77.59, -56.8264, -62.796, 0.04436),
];

void main() {
  test('sun and moon stay on PyEphem', () {
    for (final (ms, lat, lon, sun, moon, lit) in _ref) {
      final s = sunAt(ms.toDouble(), lat, lon), m = moonAt(ms.toDouble(), lat, lon);
      expect(s.alt - .833, closeTo(sun, .02), reason: 'sun $ms $lat');
      expect(m.alt - .57, closeTo(moon, .25), reason: 'moon $ms $lat');
      expect(m.illum, closeTo(lit, .003), reason: 'lit $ms $lat');
    }
  });

  test('a rise comes before a set, and Tromsø in January has none', () {
    final d0 = DateTime.utc(2026, 11, 1).millisecondsSinceEpoch - 330 * 60000.0;
    final c = skyCrossings((t) => sunAt(t, 12.97, 77.59).alt, d0, d0 + 864e5);
    expect(c.length, 2);
    expect(c.first.rising, isTrue);
    final t0 = DateTime.utc(2026, 1, 1).millisecondsSinceEpoch.toDouble();
    expect(skyCrossings((t) => sunAt(t, 69.65, 18.96).alt, t0, t0 + 864e5), isEmpty);
  });

  test('phase names', () {
    expect(moonPhaseName(0), 'New moon');
    expect(moonPhaseName(180), 'Full moon');
    expect(moonPhaseName(100), 'Waxing gibbous');
  });
}
