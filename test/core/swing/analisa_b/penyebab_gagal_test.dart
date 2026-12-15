import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/swing/analisa_b/konstanta_analisa_b.dart';
import 'package:zystock/core/swing/analisa_b/penyebab_gagal.dart';

void main() {
  test('tepat tujuh penyebab dengan nama sesuai artboard 3d', () {
    expect(PenyebabGagal.values.map((e) => e.name).toList(), [
      'tidakada',
      'login',
      'kunci',
      'langganan',
      'waktu',
      'periksa',
      'basi',
    ]);
  });

  test('tiap penyebab punya judul dan rincian tidak kosong', () {
    for (final p in PenyebabGagal.values) {
      expect(p.judul.trim(), isNotEmpty, reason: p.name);
      expect(p.rincian.trim(), isNotEmpty, reason: p.name);
    }
  });

  test('rincian waktu memakai batas dari konstanta', () {
    expect(
      PenyebabGagal.waktu.rincian,
      contains('${batasWaktuAnalisaB.inMinutes} menit'),
    );
  });

  test('teks tidak menyebut nama variabel kunci', () {
    for (final p in PenyebabGagal.values) {
      expect('${p.judul} ${p.rincian}', isNot(contains('ANTHROPIC')));
    }
  });
}
