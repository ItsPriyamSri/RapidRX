import 'package:flutter_test/flutter_test.dart';
import 'package:rapidrx/features/visit/visit.dart';

void main() {
  test('a visit round-trips through JSON', () {
    final v = Visit(id: 'v1', consent: true, doctorWords: 'telma subah')
      ..photos.add(
        VisitPhoto(path: '/a.jpg', label: PhotoLabel.bill, ocrText: 'TELMA'),
      );
    final back = Visit.fromJson(v.toJson());
    expect(back.id, 'v1');
    expect(back.doctorWords, 'telma subah');
    expect(back.photos.single.label, PhotoLabel.bill);
    expect(back.photos.single.ocrText, 'TELMA');
    expect(back.has(CaptureKind.doctorVoice), isTrue);
  });
}
