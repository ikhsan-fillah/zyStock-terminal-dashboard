// Pembaca kotak-uji.json dipakai tes letak tahap tampilan (DD3).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kotak_uji.dart';

void main() {
  test('kotak panel dibaca dari ukuran kanvas', () {
    final kondisi = bacaKotak('05-ihsg')
        .singleWhere((k) => k.panel == 'Kondisi pasar');

    expect(kondisi.kotak, const Rect.fromLTWH(834, 138, 302, 304));
    expect(kondisi.tinggiJudul, 31);
  });

  test('artboard tanpa data kotak menghasilkan daftar kosong', () {
    expect(bacaKotak('10-orbit'), isEmpty);
  });

  test('nama artboard yang tidak ada ditolak', () {
    expect(() => bacaKotak('99-tidak-ada'), throwsArgumentError);
  });
}
