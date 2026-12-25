import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/indikator/indikator.dart';
import 'package:zystock/core/pemindai/jenuh_bawah.dart';
import 'package:zystock/data/models/price_bar.dart';

/// Acuan bersama dengan sql/025 (JB9): salinan `contoh/*.json` paket dokumen.
const _kodeContoh = ['ADRO', 'BBRI', 'BMRI', 'BTPS', 'GOTO'];

Map<String, dynamic> _muat(String kode) =>
    jsonDecode(File('test/fixtures/jenuh_bawah/$kode.json').readAsStringSync())
        as Map<String, dynamic>;

List<PriceBar> _bar(String kode) => [
  for (final b in (_muat(kode)['bar'] as List).cast<List<dynamic>>())
    PriceBar(
      ticker: kode,
      tradeDate: DateTime.parse('${b[0]}T00:00:00Z'),
      open: (b[1] as num?)?.toDouble(),
      high: (b[2] as num?)?.toDouble(),
      low: (b[3] as num?)?.toDouble(),
      close: (b[4] as num?)?.toDouble(),
      volume: (b[5] as num?)?.toInt(),
    ),
];

PriceBar _ubah(
  PriceBar b, {
  double? close,
  bool tanpaClose = false,
  bool tanpaVolume = false,
  DateTime? tanggal,
}) => PriceBar(
  ticker: b.ticker,
  tradeDate: tanggal ?? b.tradeDate,
  open: b.open,
  high: b.high,
  low: b.low,
  close: tanpaClose ? null : (close ?? b.close),
  volume: tanpaVolume ? null : b.volume,
);

/// Deret sepanjang [n] dari bar ADRO yang diulang, bertanggal harian.
List<PriceBar> _panjang(int n) {
  final dasar = _bar('ADRO');
  return [
    for (var i = 0; i < n; i++)
      _ubah(
        dasar[i % dasar.length],
        tanggal: DateTime.utc(2020).add(Duration(days: i)),
      ),
  ];
}

/// Satu bar masukan urutan JB6.
MasukanUrutan _m({
  double tutup = 110,
  bool pantau = false,
  bool berbalik = false,
  double support = 100,
}) => (tutup: tutup, pantau: pantau, berbalik: berbalik, support: support);

List<String?> _kondisi(List<LangkahUrutan> l) => [
  for (final x in l) x.kondisi?.name,
];

void main() {
  group('JB9: sama dengan acuan untuk setiap baris contoh', () {
    for (final kode in _kodeContoh) {
      test(kode, () {
        final acuan = (_muat(kode)['hasil'] as List)
            .cast<Map<String, dynamic>>();
        final hasil = hitungJenuhBawah(_bar(kode));
        expect(hasil.alasan, isNull);
        expect(hasil.hari, hasLength(acuan.length));
        final beda = <String>[];
        for (var i = 0; i < acuan.length; i++) {
          final a = acuan[i];
          final h = hasil.hari[i];
          final tgl = h.tanggal.toIso8601String().substring(0, 10);
          void cek(String apa, Object? dapat, Object? harap) {
            if (dapat != harap) beda.add('$tgl $apa: $dapat, harap $harap');
          }

          void dekat(String apa, double? dapat, num? harap, double toleransi) {
            if (dapat == null || harap == null) {
              cek(apa, dapat, harap);
            } else if ((dapat - harap).abs() > toleransi) {
              beda.add('$tgl $apa: $dapat, harap $harap');
            }
          }

          final syarat = a['syarat'] as Map<String, dynamic>;
          cek('tanggal', tgl, a['tanggal']);
          cek('kondisi', h.kondisi?.name, a['kondisi']);
          cek('umur_bar', h.umurBar, a['umur_bar']);
          dekat('support', h.support, a['support'] as num?, 1e-9);
          cek('momentum', h.syaratBerbalik.momentum, syarat['momentum']);
          cek('harga', h.syaratBerbalik.harga, syarat['harga']);
          cek('volume', h.syaratBerbalik.volume, syarat['volume']);
          dekat('stoch_k', h.nilai.stochK, a['stoch_k'] as num?, 0.001);
          dekat('nilai_rata20', h.nilaiRata20, a['nilai_rata20'] as num?, 1);
        }
        expect(beda, isEmpty);
      });
    }
  });

  group('JB2: belum dihitung', () {
    final adro = _bar('ADRO');
    final n = adro.length;

    test('285 bar belum, 286 bar dihitung', () {
      final kurang = hitungJenuhBawah(adro.sublist(0, 285));
      expect(kurang.alasan, AlasanBelumDihitung.kurangData);
      expect(kurang.jumlahBar, 285);
      expect(kurang.hari, isEmpty);
      expect(kurang.terakhir, isNull);
      final cukup = hitungJenuhBawah(adro.sublist(0, 286));
      expect(cukup.alasan, isNull);
      expect(cukup.hari, hasLength(1));
    });

    List<PriceBar> lonjak(int i, double kali) =>
        [...adro]..[i] = _ubah(adro[i], close: adro[i].close! * kali);

    test('lonjakan lebih dari 36% di dalam 25 bar terakhir', () {
      for (final (i, kali) in [(n - 25, 1.4), (n - 1, 1.4), (n - 1, 0.6)]) {
        expect(
          hitungJenuhBawah(lonjak(i, kali)).alasan,
          AlasanBelumDihitung.lonjakanHarga,
          reason: 'bar ${n - i} dari belakang x$kali',
        );
      }
    });

    test('lonjakan di luar 25 bar terakhir tidak membatalkan', () {
      expect(hitungJenuhBawah(lonjak(n - 27, 1.4)).alasan, isNull);
    });

    test('tutup 0 atau kurang di jendela, termasuk pembanding pertama', () {
      for (final i in [n - 26, n - 10, n - 1]) {
        expect(
          hitungJenuhBawah(lonjak(i, 0)).alasan,
          AlasanBelumDihitung.lonjakanHarga,
          reason: 'bar ${n - i} dari belakang',
        );
      }
    });
  });

  group('JB1: bar yang dipakai', () {
    test('1.500 bar sama hasilnya dengan 1.300 terakhir', () {
      final semua = _panjang(1500);
      final a = hitungJenuhBawah(semua);
      final b = hitungJenuhBawah(semua.sublist(200));
      expect(a.jumlahBar, 1300);
      expect(a.hari, hasLength(b.hari.length));
      for (var i = 0; i < a.hari.length; i++) {
        expect(a.hari[i].tanggal, b.hari[i].tanggal);
        expect(a.hari[i].kondisi, b.hari[i].kondisi);
        expect(a.hari[i].support, b.hari[i].support);
        expect(a.hari[i].nilai.stochK, b.hari[i].nilai.stochK);
      }
    });

    test('bar OHLC tidak lengkap dibuang sebelum dihitung', () {
      final adro = _bar('ADRO');
      final bolong = [...adro]
        ..insert(100, _ubah(adro[100], tanpaClose: true))
        ..insert(410, _ubah(adro[409], tanpaClose: true));
      final a = hitungJenuhBawah(adro);
      final b = hitungJenuhBawah(bolong);
      expect(b.jumlahBar, a.jumlahBar);
      expect(b.terakhir!.nilai.stochK, a.terakhir!.nilai.stochK);
      expect(b.hari.length, a.hari.length);

      final kurang = [...adro.sublist(0, 286)]
        ..[50] = _ubah(adro[50], tanpaClose: true);
      expect(hitungJenuhBawah(kurang).jumlahBar, 285);
      expect(hitungJenuhBawah(kurang).alasan, AlasanBelumDihitung.kurangData);
    });

    test('dipotong 1.300 dulu, baru bar tak lengkap dibuang', () {
      final semua = _panjang(1500);
      semua[1000] = _ubah(semua[1000], tanpaClose: true);
      expect(hitungJenuhBawah(semua).jumlahBar, 1299);
    });
  });

  test('JB3: volume null membuat syarat volume dan nilai transaksi kosong', () {
    final adro = _bar('ADRO');
    final n = adro.length;
    final data = [...adro]..[n - 5] = _ubah(adro[n - 5], tanpaVolume: true);
    final h = hitungJenuhBawah(data).terakhir!;
    expect(h.nilai.volumeRata, isNull);
    expect(h.syaratBerbalik.volume, isFalse);
    expect(h.nilaiRata20, isNull);
  });

  test('JB3: p10, support, dan volume rata dari bar SEBELUM bar itu', () {
    for (final kode in _kodeContoh) {
      final bar = _bar(kode);
      final tutup = [for (final b in bar) b.close!];
      final hist = macd(tutup).histogram;
      final hari = hitungJenuhBawah(bar).hari;
      for (var t = bar.length - hari.length; t < bar.length; t++) {
        final h = hari[t - (bar.length - hari.length)];
        final sebelum = bar.sublist(t - 20, t);
        expect(
          h.nilai.supportCalon,
          sebelum.map((b) => b.low!).reduce((a, b) => a < b ? a : b),
        );
        expect(
          h.nilai.volumeRata,
          closeTo(sebelum.fold<int>(0, (a, b) => a + b.volume!) / 20, 1e-6),
        );
        // Posisi 0,1 x 251 = 25,1 pada 252 nilai terurut. Penuh mulai bar
        // yang punya 252 histogram sebelumnya.
        if (t - 252 < 33) {
          expect(h.nilai.p10, isNull);
          continue;
        }
        final x = [for (var i = t - 252; i < t; i++) hist[i]! / tutup[i] * 100]
          ..sort();
        expect(
          h.nilai.p10,
          closeTo(x[25] + 0.1 * (x[26] - x[25]), 1e-9),
          reason: '$kode bar $t',
        );
      }
    }
  });

  group('JB6: urutan per bar', () {
    test('Pantau yang diperbarui mengulang hitungan dan mengunci support', () {
      final l = urutanJenuh([
        _m(pantau: true, support: 100),
        _m(),
        _m(),
        _m(pantau: true, support: 95),
        _m(tutup: 96),
        _m(tutup: 96),
        _m(tutup: 96),
        _m(tutup: 96),
        _m(tutup: 96),
        _m(tutup: 96),
      ]);
      expect(l[3].mulai, 3);
      expect(l[3].support, 95);
      // Tutup 96 di bawah support lama 100, tetapi support baru 95: bukan Batal.
      expect(l[4].kondisi, KondisiJenuh.pantau);
      expect(l[8].kondisi, KondisiJenuh.pantau);
      expect(l[9].kondisi, isNull);
    });

    test('Pantau lewat 5 hari', () {
      final l = urutanJenuh([
        _m(pantau: true),
        for (var i = 0; i < 6; i++) _m(),
      ]);
      expect(_kondisi(l), [...List.filled(6, 'pantau'), null]);
      expect(l[5].mulai, 0);
      expect(l[6].support, isNull);
    });

    test('Batal saat Pantau; tutup tepat di support bukan Batal', () {
      final l = urutanJenuh([
        _m(pantau: true),
        _m(tutup: 100),
        _m(tutup: 99),
        _m(tutup: 99),
      ]);
      expect(_kondisi(l), ['pantau', 'pantau', 'batal', null]);
      expect(l[2].mulai, 2);
      expect(l[2].support, 100);
    });

    test('Berbalik tampil 5 bar, lalu Batal bila menembus support', () {
      final l = urutanJenuh([
        _m(pantau: true),
        _m(berbalik: true),
        for (var i = 0; i < 5; i++) _m(),
      ]);
      expect(_kondisi(l), ['pantau', ...List.filled(5, 'berbalik'), null]);
      expect(l[5].mulai, 1);
      expect(l[5].pantau, 0);

      final batal = urutanJenuh([
        _m(pantau: true),
        _m(berbalik: true),
        _m(),
        _m(tutup: 99),
        _m(tutup: 99),
      ]);
      expect(_kondisi(batal), [
        'pantau',
        'berbalik',
        'berbalik',
        'batal',
        null,
      ]);
    });

    test('Pantau tidak muncul di hari Batal', () {
      final l = urutanJenuh([
        _m(pantau: true),
        _m(),
        _m(tutup: 99, pantau: true, support: 99),
        _m(tutup: 99),
      ]);
      expect(_kondisi(l), ['pantau', 'pantau', 'batal', null]);
      expect(l[2].support, 100);
    });

    test('Berbalik hanya dari Pantau yang masih berlaku', () {
      // Dari keadaan kosong: Pantau dan Berbalik di bar sama = Pantau saja.
      expect(_kondisi(urutanJenuh([_m(pantau: true, berbalik: true)])), [
        'pantau',
      ]);
      expect(_kondisi(urutanJenuh([_m(berbalik: true)])), [null]);
      // Hari ke-5 masih bisa berbalik, hari ke-6 sudah lewat.
      List<String?> pada(int k) => _kondisi(
        urutanJenuh([
          _m(pantau: true),
          for (var i = 1; i < k; i++) _m(),
          _m(berbalik: true),
        ]),
      );
      expect(pada(5).last, 'berbalik');
      expect(pada(6).last, isNull);
    });

    test('Pantau baru tidak muncul selama Berbalik tampil', () {
      final l = urutanJenuh([
        _m(pantau: true),
        _m(berbalik: true),
        _m(pantau: true, support: 105),
      ]);
      expect(l[2].kondisi, KondisiJenuh.berbalik);
      expect(l[2].support, 100);
    });
  });

  test('JB5 dan JB7: nilai dan tanggal untuk tab Detail konsisten', () {
    for (final kode in _kodeContoh) {
      final hari = hitungJenuhBawah(_bar(kode)).hari;
      for (var i = 0; i < hari.length; i++) {
        final h = hari[i];
        final v = h.nilai;
        expect(h.syaratPantau.stoch, v.stochK != null && v.stochK! < 20);
        if (h.kondisi == null) {
          expect(h.mulai, isNull);
          expect(h.tanggalPantau, isNull);
          continue;
        }
        expect(h.mulai, hari[i - h.umurBar!].tanggal);
        if (h.kondisi == KondisiJenuh.berbalik) {
          expect(h.syaratBerbalik.semua, isTrue, reason: '$kode ${h.tanggal}');
          final p = hari.firstWhere((x) => x.tanggal == h.tanggalPantau);
          expect(p.syaratPantau.semua, isTrue);
          expect(p.tanggal.isBefore(h.mulai!), isTrue);
        }
        if (h.kondisi == KondisiJenuh.pantau) {
          expect(h.tanggalPantau, h.mulai);
          if (h.umurBar == 0) expect(h.syaratPantau.semua, isTrue);
        }
        if (h.kondisi == KondisiJenuh.batal) expect(h.tanggalPantau, isNull);
      }
    }
  });

  test('JB12: angka pada hari syarat terpenuhi selalu ikut', () {
    for (final kode in _kodeContoh) {
      final hari = hitungJenuhBawah(_bar(kode)).hari;
      for (final h in hari) {
        expect(h.nilai.tutup, h.tutup);
        final berbalik = h.kondisi == KondisiJenuh.berbalik;
        final berlaku = berbalik || h.kondisi == KondisiJenuh.pantau;
        expect(h.nilaiPantau != null, berlaku, reason: '$kode ${h.tanggal}');
        if (!berbalik) expect(h.nilaiBerbalik, same(h.nilai));
        if (!berlaku) continue;
        final p = h.nilaiPantau!;
        // Syarat Pantau benar pada angka hari Pantau itu.
        expect(p.stochK, lessThan(20));
        expect(p.hn, lessThanOrEqualTo(p.p10!));
        expect(p.tutup, greaterThanOrEqualTo(p.supportCalon!));
        expect(p.supportCalon, h.support);
        if (berbalik) {
          final b = h.nilaiBerbalik;
          expect(b.tutup, greaterThan(b.highSebelum!));
          expect(b.volume, greaterThan(1.2 * b.volumeRata!));
        }
      }
    }
  });

  test('JB8: catatan, bukan saringan', () {
    expect(catatanJenuh(99, 1e12), 'Harga di bawah 100');
    expect(catatanJenuh(99, 1), 'Harga di bawah 100');
    expect(catatanJenuh(100, 4.9e9), 'Sepi transaksi');
    expect(catatanJenuh(100, 5e9), isNull);
    expect(catatanJenuh(100, null), isNull);
  });
}
