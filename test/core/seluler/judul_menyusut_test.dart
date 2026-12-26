import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/seluler/judul_menyusut.dart';

void main() {
  final acuan =
      (jsonDecode(
            File('docs/2026-12-25/hp-gerak-chat/contoh/gerak.json')
                .readAsStringSync(),
          ) as Map<String, dynamic>)['judul_menyusut']
          as List<dynamic>;

  test('sama dengan contoh/gerak.json (JS1, JS2)', () {
    for (final a in acuan.cast<Map<String, dynamic>>()) {
      final k = judulMenyusut(
        (a['gulir'] as num).toDouble(),
        diam: a['diam'] as bool,
      );
      final alasan = 'gulir ${a['gulir']} diam ${a['diam']}';
      expect(k.t, closeTo(a['t'] as num, 0.01), reason: alasan);
      expect(k.x, closeTo(a['x'] as num, 0.01), reason: alasan);
      expect(k.y, closeTo(a['y'] as num, 0.01), reason: alasan);
      expect(k.skala, closeTo(a['skala'] as num, 0.01), reason: alasan);
      expect(
        k.opasitasKepala,
        closeTo(a['opasitas_harga_kecil'] as num, 0.01),
        reason: alasan,
      );
    }
  });

  test('titik awal mengikuti tata letak; akhirnya tetap', () {
    expect(judulMenyusut(0, y0: 140).y, 140);
    expect(judulMenyusut(150, y0: 140).y, 24);
  });
}
