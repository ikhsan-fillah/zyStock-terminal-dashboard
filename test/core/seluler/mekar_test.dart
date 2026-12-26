import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/seluler/mekar.dart';

void main() {
  final acuan =
      (jsonDecode(
            File('docs/2026-12-25/hp-gerak-chat/contoh/gerak.json')
                .readAsStringSync(),
          ) as Map<String, dynamic>)['kartu_mekar']
          as Map<String, dynamic>;

  test('kartu_mekar sama dengan contoh/gerak.json (KM3)', () {
    final k = acuan['kartu'] as Map<String, dynamic>;
    final layar = (acuan['layar'] as List<dynamic>).cast<num>();
    double a(Map<String, dynamic> m, String n) => (m[n] as num).toDouble();
    final asal = (x: a(k, 'x'), y: a(k, 'y'), w: a(k, 'w'), h: a(k, 'h'));

    for (final s
        in (acuan['langkah'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      final g = gambarMekar(
        q: a(s, 'q'),
        dx: a(s, 'dx'),
        asal: asal,
        lebar: layar[0].toDouble(),
        tinggi: layar[1].toDouble(),
      );
      final alasan = 'q ${s['q']} dx ${s['dx']}';
      void cek(double nilai, String nama) =>
          expect(nilai, closeTo(s[nama] as num, 0.01), reason: '$alasan $nama');
      cek(g.kiri, 'kiri');
      cek(g.atas, 'atas');
      cek(g.kanan, 'kanan');
      cek(g.bawah, 'bawah');
      cek(g.radius, 'radius');
      cek(g.skalaDetail, 'skala_detail');
      cek(g.opasitasHantu, 'opasitas_hantu');
      cek(g.opasitasIsi, 'opasitas_isi');
      cek(g.skalaBelakang, 'skala_belakang');
      cek(g.radiusBelakang, 'radius_belakang');
      cek(g.redup, 'redup');
    }
  });

  test('pegas yang melewati ujung dan dx negatif ditahan', () {
    const asal = (x: 16.0, y: 300.0, w: 358.0, h: 150.0);
    final lewat = gambarMekar(
      q: 1.02,
      dx: -5,
      asal: asal,
      lebar: 390,
      tinggi: 844,
    );
    expect(lewat.kiri, 0);
    expect(lewat.skalaDetail, 1);
    expect(lewat.redup, 0.6);
  });

  test('kotak cadangan di tengah bawah, diskalakan (KM4)', () {
    expect(kotakCadangan(390, 844), (x: 195, y: 784, w: 1, h: 1));
    final kecil = kotakCadangan(360, 740);
    expect(kecil.x, 180);
    expect(kecil.y, closeTo(784 * 740 / 844, 0.01));
  });

  test('mundur jadi lewat 33% lebar atau 700 px per detik (KM5)', () {
    expect(mundurJadi(jarak: 0.32 * 390, kecepatan: 0, lebar: 390), isFalse);
    expect(mundurJadi(jarak: 0.34 * 390, kecepatan: 0, lebar: 390), isTrue);
    expect(mundurJadi(jarak: 10, kecepatan: 701, lebar: 390), isTrue);
    expect(mundurJadi(jarak: 10, kecepatan: 700, lebar: 390), isFalse);
  });
}
