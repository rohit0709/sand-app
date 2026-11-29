import 'dart:typed_data';

import 'package:store/store.dart';
import 'package:test/test.dart';

DayFile sample() => DayFile(
      device: '00000000-0000-4000-8000-000000000001',
      day: '2026-10-19',
      dayStart: 1792348200,
      dayEnd: 1792434600,
      utcOffsetMin: 330,
      writtenAt: DateTime.utc(2026, 10, 20, 1),
      parts: [
        DayPart(kind: 'seconds', hour: 1792350000, format: 1, count: 3600, bytes: Uint8List.fromList([1, 2, 3])),
        DayPart(kind: 'raw', hour: 1792350000, format: 1, count: 3601, bytes: Uint8List.fromList(List.filled(500, 7))),
      ],
    );

void main() {
  test('a day file reads back exactly', () {
    final back = DayFile.parse(sample().toBytes());
    expect(back.fileName, '2026-10-19-00000000.sandday');
    expect((back.device, back.day, back.dayStart, back.dayEnd, back.utcOffsetMin), ('00000000-0000-4000-8000-000000000001', '2026-10-19', 1792348200, 1792434600, 330));
    expect(back.writtenAt, DateTime.utc(2026, 10, 20, 1));
    expect(back.parts.map((p) => (p.kind, p.hour, p.count, p.bytes.length)), [('seconds', 1792350000, 3600, 3), ('raw', 1792350000, 3601, 500)]);
    expect(back.parts.first.bytes, [1, 2, 3]);
  });

  test('a damaged, cut or foreign file is refused', () {
    final good = sample().toBytes();
    final flipped = Uint8List.fromList(good)..[good.length - 10] ^= 1;
    expect(() => DayFile.parse(flipped), throwsA(isA<FormatException>().having((e) => e.message, 'message', contains('damaged'))));
    expect(() => DayFile.parse(Uint8List.sublistView(good, 0, good.length - 1)), throwsFormatException);
    expect(() => DayFile.parse(Uint8List.fromList([...good, 0])), throwsFormatException);
    expect(() => DayFile.parse(Uint8List.fromList('hello world!'.codeUnits)), throwsFormatException);
  });
}
