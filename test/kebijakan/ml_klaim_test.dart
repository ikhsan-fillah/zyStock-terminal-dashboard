import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Kebijakan P10: kanvas menulis "skala 0-1 · 0,50 = netral" dan tag
/// "CONDONG NAIK/TURUN", tetapi kontrak data berbeda: `prob_up` adalah
/// peluang menyentuh batas ATAS lebih dulu dan pembandingnya `base_rate`
/// (sekitar 0,27), bukan 0,5. Kode aplikasi tidak boleh membawa klaim kanvas
/// itu, dan tidak boleh menyebut model "akurat".
final List<RegExp> _terlarang = [
  RegExp(r'0[,.]50\s*=\s*netral', caseSensitive: false),
  RegExp(r'skala\s*0\s*[–—-]\s*1', caseSensitive: false),
  RegExp(r'condong\s+(naik|turun)', caseSensitive: false),
  RegExp(r'model\s+(ini\s+)?(akurat|andal)', caseSensitive: false),
  RegExp(r'peluang\s+(harga\s+)?naik\s*[:=]', caseSensitive: false),
];

void main() {
  test('kode lib/ tidak membawa klaim kanvas tentang skor ML', () {
    final pelanggaran = <String>[];
    for (final f in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      final sumber = f.readAsStringSync();
      for (final r in _terlarang) {
        if (r.hasMatch(sumber)) {
          pelanggaran.add('${f.path}: ${r.pattern}');
        }
      }
    }
    expect(pelanggaran, isEmpty, reason: pelanggaran.join('\n'));
  });

  test('pemindai bekerja: pola terlarang memang terdeteksi pada contoh', () {
    expect(_terlarang.first.hasMatch('skor 0,50 = netral'), isTrue);
    expect(_terlarang[2].hasMatch('CONDONG NAIK'), isTrue);
    expect(_terlarang[3].hasMatch('model akurat'), isTrue);
    expect(_terlarang.first.hasMatch('0,27 base rate'), isFalse);
  });
}
