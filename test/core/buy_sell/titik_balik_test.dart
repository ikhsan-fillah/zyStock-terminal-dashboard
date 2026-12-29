// Tahap T1: hitungan Titik balik (BT1, BT3, BS1 sampai BS4b, BS6a, BS7
// sampai BS9). Contoh dan hasil yang diharapkan ada di
// test/fixtures/buy_sell/ (salinan docs/2026-12-29/buy-sell/contoh/penutupan).
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/buy_sell/tabel_peluang.dart';
import 'package:zystock/core/buy_sell/titik_balik.dart';
import 'package:zystock/data/models/price_bar.dart';

const _folder = 'test/fixtures/buy_sell';

Map<String, dynamic> _baca(String nama) =>
    jsonDecode(File('$_folder/$nama').readAsStringSync())
        as Map<String, dynamic>;

/// Baris contoh: [tanggal, buka, tinggi, rendah, tutup, volume].
List<PriceBar> _bar(Map<String, dynamic> contoh) => [
  for (final b in contoh['bar'] as List)
    PriceBar(
      ticker: contoh['kode'] as String,
      tradeDate: DateTime.parse((b as List)[0] as String),
      open: (b[1] as num).toDouble(),
      high: (b[2] as num).toDouble(),
      low: (b[3] as num).toDouble(),
      close: (b[4] as num).toDouble(),
      volume: (b[5] as num).toInt(),
    ),
];

/// Bar buatan dari deret tutup. high = tutup + [atas], low = tutup - [bawah].
List<PriceBar> _deret(
  List<num> tutup, {
  double atas = 1,
  double bawah = 1,
  int volume = 200000000,
  DateTime? mulai,
}) {
  final awal = mulai ?? DateTime.utc(2025, 1, 1);
  return [
    for (var i = 0; i < tutup.length; i++)
      PriceBar(
        ticker: 'UJI',
        tradeDate: awal.add(Duration(days: i)),
        open: tutup[i].toDouble(),
        high: tutup[i] + atas,
        low: tutup[i] - bawah,
        close: tutup[i].toDouble(),
        volume: volume,
      ),
  ];
}

Map<String, Object?> _nilai(NilaiPeluang? n) => {
  'persen': n?.persen,
  'sumber': n?.sumber?.name,
  'rentang': n?.rentang == null ? null : [n!.rentang!.$1, n.rentang!.$2],
  'gabungan': n?.gabungan,
};

/// Bentuk yang sama dengan `titik_balik` di berkas contoh.
Map<String, Object?> _titik(TitikBalik t) => {
  'i': t.indeks,
  'sisi': t.sisi == SisiTitik.buy ? 1 : 0,
  'pasti': t.pasti,
  'umur': t.umur,
  'sel': t.sel,
  'kelompok': t.kelompok.label,
  ..._nilai(t.sekarang),
  if (!t.pasti) 'titik_saham': t.sekarang!.titikSaham,
  if (!t.pasti) 'titik_bertahan': t.sekarang!.titikBertahan,
  'harian': [
    for (final h in t.harian)
      {
        'umur': h.umur,
        ..._nilai(h.nilai),
        'titik_saham': h.nilai.titikSaham,
        'titik_bertahan': h.nilai.titikBertahan,
      },
  ],
  if (t.cek != null)
    'cek': {
      'stoch': t.cek!.stoch,
      if (t.cek!.candle != null) 'candle': t.cek!.candle,
      'macd': t.cek!.macd,
    },
};

List<int> _ya(List<bool> x) => [
  for (var i = 0; i < x.length; i++)
    if (x[i]) i,
];

void main() {
  group('contoh penutupan sama dengan acuan', () {
    final berkas = [
      for (final f in Directory(_folder).listSync())
        if (f.path.endsWith('.json') && !f.path.endsWith('tabel_peluang.json'))
          f.uri.pathSegments.last,
    ]..sort();

    test('ada sebelas berkas contoh', () => expect(berkas, hasLength(11)));

    for (final nama in berkas) {
      test(nama, () {
        final contoh = _baca(nama);
        final hasil = hitungTitikBalik(_bar(contoh));
        expect(hasil.dibuang, contoh['dibuang'], reason: 'dibuang');
        final harapan = contoh['titik_balik'] as List?;
        if (harapan == null) {
          expect(hasil.titik, isNull);
        } else {
          final dapat = hasil.titik!;
          // Satu per satu supaya pesan gagalnya menunjuk titiknya.
          for (var n = 0; n < math.min(harapan.length, dapat.length); n++) {
            expect(_titik(dapat[n]), harapan[n], reason: 'titik ke-$n');
          }
          expect(dapat.length, harapan.length);
        }
        expect(hasil.macd, contoh['macd_status'], reason: 'macd_status');
        expect(_ya(hasil.dimainkan), contoh['dimainkan'], reason: 'dimainkan');
      });
    }
  });

  test('konstanta sama dengan tabel_peluang.json', () {
    final t = _baca('tabel_peluang.json');
    final peluang = t['peluang'] as Map<String, dynamic>;
    final rentang = t['rentang'] as Map<String, dynamic>;
    expect(tabelPeluang[SisiTitik.buy], peluang['1']);
    expect(tabelPeluang[SisiTitik.sell], peluang['0']);
    for (final (sisi, kunci) in [(SisiTitik.buy, '1'), (SisiTitik.sell, '0')]) {
      expect([
        for (final baris in tabelRentang[sisi]!)
          [
            for (final r in baris) [r.$1, r.$2],
          ],
      ], rentang[kunci]);
    }
  });

  test('tidak mengintip: persen malam e sama walau bar sesudahnya dihapus', () {
    final bar = _bar(_baca('WIFI.json'));
    final penuh = hitungTitikBalik(bar);
    var dibandingkan = 0;
    for (final t in penuh.titik!.where((t) => t.indeks > 600)) {
      for (final h in t.harian) {
        final sampai = hitungTitikBalik(
          bar.sublist(0, penuh.dibuang + t.indeks + h.umur + 1),
        );
        final sama = sampai.titik!.where(
          (x) => x.indeks == t.indeks && x.sisi == t.sisi,
        );
        if (sama.isEmpty) continue;
        dibandingkan++;
        expect(
          _nilai(sama.single.sekarang),
          _nilai(h.nilai),
          reason: 'titik ${t.indeks} umur ${h.umur}',
        );
      }
    }
    expect(dibandingkan, greaterThan(50));
  });

  group('persen saham itu (BS4a)', () {
    const sedikit = RekamSaham(titik: 19, bertahan: 10, selisih: 3, ragam: 4);
    const cukup = RekamSaham(titik: 20, bertahan: 10, selisih: 3, ragam: 4);

    test('19 titik memakai gabungan', () {
      final n = persenSaham(SisiTitik.buy, 1, 0, sedikit, 1000);
      expect((n.persen, n.sumber), (26, SumberPersen.gabungan));
    });

    test('20 titik memakai angka saham itu', () {
      final n = persenSaham(SisiTitik.buy, 1, 0, cukup, 1000);
      expect(n.sumber, SumberPersen.saham);
      expect(n.persen, greaterThan(26));
      expect(n.rentang!.$1, lessThanOrEqualTo(n.persen!));
      expect(n.rentang!.$2, greaterThanOrEqualTo(n.persen!));
    });

    test('ATR 0 atau null tanpa persen', () {
      expect(selJarak(110, 100, 0), isNull);
      expect(selJarak(110, 100, null), isNull);
      final n = persenSaham(SisiTitik.buy, 1, null, cukup, 1000);
      expect((n.persen, n.sumber, n.rentang), (null, null, null));
    });
  });

  group('kelompok harga titik (BS4b)', () {
    test('batas 24, 25, 49, 50, 99, 100', () {
      expect(
        [
          for (final h in <double>[24, 25, 49, 50, 99, 100]) kelompokHarga(h),
        ],
        [
          KelompokHarga.sangatMurah,
          KelompokHarga.murahSekali,
          KelompokHarga.murahSekali,
          KelompokHarga.murah,
          KelompokHarga.murah,
          KelompokHarga.biasa,
        ],
      );
    });

    test('di bawah Rp50 tanpa persen, rentang, dan gabungan', () {
      const r = RekamSaham(titik: 40, bertahan: 20, selisih: 0, ragam: 5);
      final n = persenSaham(SisiTitik.buy, 1, 0, r, 49);
      expect((n.persen, n.rentang, n.gabungan), (null, null, null));
      expect(persenSaham(SisiTitik.buy, 1, 0, r, 50).persen, isNotNull);
    });

    test('titik <= Rp60 sebelum 28 Sep 2026 tidak dipakai sebagai contoh', () {
      // Turun ke dasar di bar 30, lalu naik; low dasar = tutup dasar.
      List<int> contoh(int dasar, DateTime mulai) => contohTitik(
        _deret(
          [
            for (var i = 30; i > 0; i--) dasar + i,
            dasar,
            for (var i = 1; i <= 30; i++) dasar + i,
          ],
          bawah: 0,
          mulai: mulai,
        ),
        SisiTitik.buy,
      );
      final sebelum = DateTime.utc(2025, 1, 1);
      final sesudah = DateTime.utc(2026, 9, 28);
      expect(contoh(50, sebelum), isNot(contains(30)));
      expect(contoh(60, sebelum), isNot(contains(30)));
      expect(contoh(61, sebelum), contains(30));
      // Bar 30 jatuh sesudah 28 Sep 2026.
      expect(contoh(50, sesudah), contains(30));
    });
  });

  group('menentukan tanda (BS1, BS2)', () {
    test('harga datar tidak menghasilkan tanda', () {
      final h = hitungTitikBalik(
        _deret(List.filled(60, 100), atas: 0, bawah: 0),
      );
      expect(h.titik, isEmpty);
    });

    test('59 bar belum cukup, 60 bar cukup', () {
      final tutup = [for (var i = 0; i < 60; i++) 100 + (i % 7)];
      expect(hitungTitikBalik(_deret(tutup.sublist(1))).titik, isNull);
      expect(hitungTitikBalik(_deret(tutup)).titik, isNotNull);
    });

    test('bar terakhir yang membuat low baru menghapus calon sebelumnya', () {
      final tutup = <int>[
        for (var i = 0; i < 55; i++) 200 - i,
        for (var i = 1; i <= 5; i++) 146 + i,
      ];
      final sebelum = hitungTitikBalik(_deret(tutup)).titik!;
      expect((sebelum.last.indeks, sebelum.last.pasti), (54, false));
      final sesudah = hitungTitikBalik(_deret([...tutup, 120])).titik!;
      expect([for (final t in sesudah) t.indeks], isNot(contains(54)));
      expect([for (final t in sesudah) t.indeks], isNot(contains(60)));
    });

    test('dua BUY berurutan dengan dasar yang lebih rendah', () {
      final tutup = <int>[
        for (var i = 0; i < 25; i++) 200 - 4 * i,
        100,
        102,
        104,
        106,
        108,
        110,
        109,
        108,
        107,
        106,
        105,
        104,
        103,
        102,
        101,
        98,
        94,
        90,
        86,
        82,
        80,
        for (var i = 1; i <= 20; i++) 80 + 2 * i,
      ];
      final titik = hitungTitikBalik(_deret(tutup)).titik!;
      expect(
        [for (final t in titik) (t.indeks, t.sisi)],
        [(25, SisiTitik.buy), (45, SisiTitik.buy)],
      );
    });
  });

  test('1.500 bar sama dengan 1.300 bar terakhirnya', () {
    final acak = math.Random(7);
    var harga = 1000.0;
    final tutup = [
      for (var i = 0; i < 1500; i++)
        (harga = math.max(200, harga + acak.nextInt(81) - 40)).round(),
    ];
    final semua = _deret(tutup, atas: 10, bawah: 10);
    final a = hitungTitikBalik(semua);
    final b = hitungTitikBalik(semua.sublist(200));
    expect(a.bar, hasLength(1300));
    expect(
      [for (final t in a.titik!) _titik(t)],
      [for (final t in b.titik!) _titik(t)],
    );
    expect(a.macd, b.macd);
  });
}
