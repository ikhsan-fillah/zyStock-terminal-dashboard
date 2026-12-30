/// G14 (TG2): keping permintaan yang terbang ke tab Analisa.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/seluler/keping_terbang.dart';

const _contoh = 'docs/2026-12-25/hp-gerak-chat/contoh/gerak.json';

void main() {
  test('sama dengan contoh/gerak.json', () {
    final d =
        (jsonDecode(File(_contoh).readAsStringSync())
                as Map<String, dynamic>)['terbang']
            as Map<String, dynamic>;
    KotakKeping kotak(String n) {
      final k = d[n] as Map<String, dynamic>;
      num a(String f) => k[f] as num;
      return (
        x: a('x').toDouble(),
        y: a('y').toDouble(),
        w: a('w').toDouble(),
        h: a('h').toDouble(),
      );
    }

    for (final l in (d['langkah'] as List).cast<Map<String, dynamic>>()) {
      final t = (l['t'] as num).toDouble();
      final k = kepingTerbang(kotak('tombol'), kotak('tab'), t);
      Matcher dekat(String f) => closeTo((l[f] as num).toDouble(), 0.01);
      expect(k.lebar, dekat('lebar'), reason: 't=$t');
      expect(k.tinggi, dekat('tinggi'), reason: 't=$t');
      expect(k.x, dekat('pusat_x'), reason: 't=$t');
      expect(k.y, dekat('pusat_y'), reason: 't=$t');
      expect(k.teks, l['teks_tampak'], reason: 't=$t');
    }
  });
}
