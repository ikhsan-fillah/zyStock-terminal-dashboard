import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/indikator/indikator.dart';
import 'package:zystock/core/indikator/sr_fibo.dart';
import 'package:zystock/features/teknikal/logika_teknikal.dart';
import 'package:zystock/features/teknikal/model_contoh.dart';
import 'package:zystock/features/teknikal/model_contoh_v2.dart';

/// Kontrak sub tab versi 2: indikator, level S/R, level Fibonacci, dan bar
/// mingguan hasil rumus app sama dengan yang ada di aset (dibuat generator
/// Python). Bila gagal: jangan ubah rumus app dan jangan sunting JSON.
HalamanContohV2 _urai(SubTabV2 s) => uraiHalamanContohV2(
  File(s.jalurAset).readAsStringSync(),
  berkas: s.berkas,
  harapan: s,
);

/// Satu deret yang punya nama indikator: nilai acuan dan hitungan app.
typedef _Deret = ({
  String lokasi,
  String nama,
  List<double?> acuan,
  List<double?> app,
});

Iterable<_Deret> _deretGrafik(String lokasi, GrafikContoh g) sync* {
  _Deret deret(NamaIndikator n, List<double?> acuan) => (
    lokasi: lokasi,
    nama: n.name,
    acuan: acuan,
    app: hitungIndikatorV2(n, g),
  );

  for (final garis in g.garis) {
    if (garis.indikator case final n?) yield deret(n, garis.acuan);
  }
  final pita = g.pita;
  if (pita != null && pita.indikator != null) {
    final app = hitungPitaV2(g);
    yield (
      lokasi: lokasi,
      nama: 'bollinger atas',
      acuan: pita.atas,
      app: app.atas,
    );
    yield (
      lokasi: lokasi,
      nama: 'bollinger bawah',
      acuan: pita.bawah,
      app: app.bawah,
    );
  }
  if (g.garisVolume case final gv?) {
    if (gv.indikator case final n?) yield deret(n, gv.acuan);
  }
  final panel = g.panelBawah;
  for (final d in panel?.deret ?? const <DeretPanel>[]) {
    if (d.indikator case final n?) yield deret(n, d.acuan);
  }
  if (panel?.batang case final b?) {
    if (b.indikator case final n?) yield deret(n, b.acuan);
  }
}

/// Beda pertama antara app dan acuan; null bila sama.
String? _bedaPertama(_Deret d) {
  if (d.app.length != d.acuan.length) {
    return '${d.lokasi} ${d.nama}: panjang ${d.app.length} vs '
        '${d.acuan.length}';
  }
  for (var i = 0; i < d.acuan.length; i++) {
    final a = d.app[i], r = d.acuan[i];
    final sama = a == null || r == null
        ? a == null && r == null
        : (a - r).abs() <= 0.001 * math.max(1, r.abs());
    if (!sama) return '${d.lokasi} ${d.nama} indeks $i: app $a, acuan $r';
  }
  return null;
}

List<double> _high(GrafikContoh g) => [for (final b in g.bar) b.h];
List<double> _low(GrafikContoh g) => [for (final b in g.bar) b.l];

/// Dua daftar harga sama sebagai himpunan terurut.
void _hargaSama(Iterable<double> app, Iterable<double> aset, String alasan) {
  final a = [...app]..sort();
  final b = [...aset]..sort();
  expect(a, hasLength(b.length), reason: '$alasan: app $a, aset $b');
  for (var i = 0; i < a.length; i++) {
    expect(a[i], closeTo(b[i], 0.001), reason: '$alasan: app $a, aset $b');
  }
}

void main() {
  final halaman = {for (final s in SubTabV2.values) s: _urai(s)};

  KartuContohV2 kartu(SubTabV2 s, String id) =>
      halaman[s]!.kartu.firstWhere((k) => k.id == id);

  group('paritas deret indikator dengan acuan', () {
    for (final s in SubTabV2.values) {
      test(s.kode, () {
        final beda = [
          for (final k in halaman[s]!.kartu)
            for (final (i, g) in k.grafik.indexed)
              for (final d in _deretGrafik('${k.id} grafik[$i]', g))
                ?_bedaPertama(d),
        ];
        expect(beda, isEmpty);
      });
    }

    test('44 deret dicek dan semuanya punya nilai', () {
      final semua = [
        for (final h in halaman.values)
          for (final k in h.kartu)
            for (final g in k.grafik) ..._deretGrafik(k.id, g),
      ];
      expect(semua, hasLength(44));
      for (final d in semua) {
        expect(
          d.acuan.where((v) => v != null),
          isNotEmpty,
          reason: '${d.lokasi} ${d.nama}',
        );
      }
    });
  });

  group('S/R pivot sama dengan sr_fibo.dart', () {
    for (final id in ['support-dan-resist-terdekat', 'tidak-ada-resist']) {
      test('level $id', () {
        final g = kartu(SubTabV2.srPivot, id).grafik.single;
        final sr = hitungSupportResist(_high(g), _low(g), g.bar.last.c);
        _hargaSama(
          [...sr.support, ...sr.resist].map((l) => l.harga),
          g.garisLevel.map((l) => l.harga),
          id,
        );
        if (id == 'tidak-ada-resist') expect(sr.resist, isEmpty);
      });
    }

    for (final id in [
      'pivot-swing-high-dan-low',
      'pivot-terlambat-3-bar',
      'penggabungan-dalam-1',
      'level-ditembus',
      'area-bukan-garis',
    ]) {
      test('label PT/PR $id berada di bar pivot', () {
        final g = kartu(SubTabV2.srPivot, id).grafik.single;
        final pivot = cariPivot(_high(g), _low(g));
        final label = g.label
            .where((l) => l.teks == 'PT' || l.teks == 'PR')
            .toList();
        expect(label, isNotEmpty);
        for (final l in label) {
          expect(
            pivot.any((p) => p.indeks == l.i && p.tinggi == (l.teks == 'PT')),
            isTrue,
            reason: '${l.teks} di bar ${l.i}',
          );
        }
      });
    }
  });

  group('level Fibonacci sama dengan hitungFibo', () {
    // Kartu "jendela" bersifat ilustrasi (bagian 2.2).
    const ilustrasi = 'level-ikut-jendela';
    test('sembilan kartu dicek', () {
      final dicek = halaman[SubTabV2.fibo]!.kartu.where(
        (k) => k.id != ilustrasi,
      );
      expect(dicek, hasLength(9));
      for (final k in dicek) {
        final g = k.grafik.single;
        final fibo = hitungFibo(_high(g), _low(g));
        expect(fibo, isNotNull, reason: k.id);
        expect(g.garisLevel, hasLength(7), reason: k.id);
        _hargaSama(
          fibo!.level.map((l) => l.harga),
          g.garisLevel.map((l) => l.harga),
          k.id,
        );
      }
    });
  });

  group('gabung mingguan', () {
    test('grafik mingguan = gabungan grafik harian di delapan kartu', () {
      for (final k in halaman[SubTabV2.multiTimeframe]!.kartu) {
        final [harian, mingguan] = k.grafik;
        final app = gabungMingguan(harian.barLengkap, [
          ...mingguan.hariPerMingguPemanasan,
          ...mingguan.hariPerMinggu,
        ]);
        final aset = mingguan.barLengkap;
        expect(app, hasLength(aset.length), reason: k.id);
        for (var i = 0; i < aset.length; i++) {
          final a = app[i], r = aset[i];
          final alasan = '${k.id} minggu $i';
          expect(a.o, closeTo(r.o, 0.0001), reason: alasan);
          expect(a.h, closeTo(r.h, 0.0001), reason: alasan);
          expect(a.l, closeTo(r.l, 0.0001), reason: alasan);
          expect(a.c, closeTo(r.c, 0.0001), reason: alasan);
          expect(a.v, closeTo(r.v, 0.005), reason: alasan);
        }
      }
    });

    test('buka, tertinggi, terendah, tutup, dan jumlah volume', () {
      const bar = [
        BarContoh(10, 12, 9, 11, 1),
        BarContoh(11, 15, 10, 14, 2),
        BarContoh(14, 14, 8, 9, 3),
      ];
      final [a, b] = gabungMingguan(bar, [2, 1]);
      expect([a.o, a.h, a.l, a.c, a.v], [10, 15, 9, 14, 3]);
      expect([b.o, b.h, b.l, b.c, b.v], [14, 14, 8, 9, 3]);
    });

    test('jumlah hari tidak cocok atau nol ditolak', () {
      const bar = [BarContoh(1, 1, 1, 1, 1)];
      expect(() => gabungMingguan(bar, [2]), throwsArgumentError);
      expect(() => gabungMingguan(bar, [1, 0]), throwsArgumentError);
    });
  });

  group('bandWidth, persenB, dan hitungIndikatorV2', () {
    test('rumus dan null saat pita belum ada atau lebarnya 0', () {
      const pita = BollingerHasil(
        tengah: [null, 100, 100],
        atas: [null, 110, 100],
        bawah: [null, 90, 100],
      );
      expect(bandWidth(pita), [null, 20, 0]);
      expect(persenB([95, 105, 100], pita), [null, 0.75, null]);
      expect(() => persenB([1], pita), throwsArgumentError);
    });

    test('pita tidak dihitung sebagai satu deret', () {
      final g = halaman[SubTabV2.bollingerAtrVolume]!.kartu.first.grafik.single;
      expect(
        () => hitungIndikatorV2(NamaIndikator.bollinger, g),
        throwsArgumentError,
      );
    });
  });

  test('skala: high dan low tiap bar di dalam area candle', () {
    for (final h in halaman.values) {
      for (final k in h.kartu) {
        for (final (i, g) in k.grafik.indexed) {
          final skala = SkalaHargaLog(
            skalaLog: g.skalaLog,
            tengahLog: g.tengahLog,
            atas: 0,
            tinggi: g.tinggiHarga,
          );
          for (final (j, b) in g.bar.indexed) {
            final alasan = '${k.id} grafik[$i] bar $j';
            expect(skala.y(b.h), greaterThanOrEqualTo(0), reason: alasan);
            expect(
              skala.y(b.l),
              lessThanOrEqualTo(g.tinggiHarga),
              reason: alasan,
            );
          }
        }
      }
    }
  });
}
