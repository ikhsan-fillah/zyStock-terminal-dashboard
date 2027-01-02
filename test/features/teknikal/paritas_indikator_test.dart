import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/features/teknikal/logika_teknikal.dart';
import 'package:zystock/features/teknikal/model_contoh.dart';

/// Grafik indikator di tab Teknikal adalah hasil rumus app sendiri
/// (`stochRsi`, `macd`) dan sama dengan nilai acuan Python di aset, sehingga
/// sama dengan desain. Persilangan yang dilingkari juga dihitung ulang.
HalamanContoh _urai(SubTabTeknikal s) => uraiHalamanContoh(
  File(s.jalurAset).readAsStringSync(),
  berkas: s.berkas,
  harapan: s,
);

const double _toleransi = 0.001;

void main() {
  final halaman = {
    SubTabTeknikal.stochRsi: _urai(SubTabTeknikal.stochRsi),
    SubTabTeknikal.macd: _urai(SubTabTeknikal.macd),
  };

  Map<String, List<double?>> deretApp(KartuContoh k) =>
      switch (hitungDeret(k)) {
        DeretStoch(:final hasil) => {'k': hasil.k, 'd': hasil.d},
        DeretMacd(:final hasil) => {
          'garis': hasil.garis,
          'sinyal': hasil.sinyal,
          'histogram': hasil.histogram,
        },
        null => fail('${k.id}: tidak punya deret'),
      };

  group('paritas indikator dengan acuan', () {
    for (final MapEntry(key: sub, value: h) in halaman.entries) {
      for (final k in h.kartu) {
        test('${sub.kode} ${k.id}', () {
          final app = deretApp(k);
          final acuan = k.acuan!.deret;
          expect(app.keys, acuan.keys);
          for (final nama in acuan.keys) {
            final a = acuan[nama]!;
            final b = app[nama]!;
            expect(b, hasLength(a.length), reason: nama);
            var nonNull = 0;
            for (var i = 0; i < a.length; i++) {
              expect(b[i] == null, a[i] == null, reason: '$nama[$i] null');
              if (a[i] != null) {
                nonNull++;
                expect(b[i]!, closeTo(a[i]!, _toleransi), reason: '$nama[$i]');
              }
            }
            // Pemanasan cukup: sebagian besar bar yang tampil punya nilai.
            expect(nonNull, greaterThan(a.length * 0.8), reason: nama);
          }
        });
      }
    }
  });

  group('persilangan sama dengan lingkaran di aset', () {
    for (final h in halaman.values) {
      for (final k in h.kartu.where((k) => k.arahLingkaran != null)) {
        test(k.id, () {
          final hasil = persilanganKartu(k, hitungDeret(k));
          expect(hasil, k.lingkaran);
          expect(hasil, isNotEmpty);
        });
      }
    }

    test('ada 5 kartu berlingkaran (2 Stoch RSI, 3 MACD)', () {
      final n = halaman.values
          .expand((h) => h.kartu)
          .where((k) => k.arahLingkaran != null)
          .length;
      expect(n, 5);
    });
  });
}
