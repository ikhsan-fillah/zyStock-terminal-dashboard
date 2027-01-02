import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/seluler/lencana_tab.dart';

void main() {
  test('teks badge: tanpa badge untuk null dan 0, angka, lalu 9+', () {
    expect(teksLencana(null), isNull);
    expect(teksLencana(0), isNull);
    expect(teksLencana(-1), isNull);
    expect(teksLencana(1), '1');
    expect(teksLencana(9), '9');
    expect(teksLencana(10), '9+');
    expect(teksLencana(120), '9+');
  });

  test('label tab: jumlah sebenarnya dibacakan, bukan 9+', () {
    expect(labelTab('Analisa', null), 'Analisa');
    expect(labelTab('Analisa', 0), 'Analisa');
    expect(labelTab('Analisa', 1), 'Analisa, 1 perlu keputusan');
    expect(labelTab('Analisa', 10), 'Analisa, 10 perlu keputusan');
  });
}
