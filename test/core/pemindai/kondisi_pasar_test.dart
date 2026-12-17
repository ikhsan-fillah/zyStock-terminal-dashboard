import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/pemindai/kondisi_pasar.dart';
import 'package:zystock/core/pemindai/pasar_global.dart';
import 'package:zystock/core/pemindai/pemindai.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/features/ihsg/data_pasar.dart';
import 'package:zystock/features/ihsg/panel_kondisi_global.dart'
    show teksTanggalKondisi;

PriceBar _bar(String t, DateTime d, double? c) =>
    PriceBar(ticker: t, tradeDate: d, close: c);

void main() {
  group('hitungKondisiPasar', () {
    final data = [
      const BarisPemindai(
        kode: 'AAAA',
        ubahPct: 3,
        vsMa20Pct: 1,
        vsMa50Pct: 2,
        stochK: 90,
      ),
      const BarisPemindai(
        kode: 'BBBB',
        ubahPct: -2,
        vsMa20Pct: -1,
        vsMa50Pct: 1,
        stochK: 10,
      ),
      const BarisPemindai(kode: 'CCCC', ubahPct: 0, vsMa20Pct: 0),
      const BarisPemindai(kode: 'DDDD'),
      const BarisPemindai(kode: 'EEEE', ubahPct: 3, stochK: 80),
    ];

    test('menghitung naik, tetap, turun dan mengabaikan null', () {
      final k = hitungKondisiPasar(data);
      expect(k.total, 5);
      expect((k.naik, k.tetap, k.turun, k.terisiUbah), (2, 1, 1, 4));
    });

    test('di atas MA hanya dari yang terisi; nol tidak di atas', () {
      final k = hitungKondisiPasar(data);
      expect((k.diAtasMa20, k.terisiMa20), (1, 3));
      expect((k.diAtasMa50, k.terisiMa50), (2, 2));
    });

    test('Stoch: lebih dari 80 dan kurang dari 20 (batas tidak dihitung)', () {
      final k = hitungKondisiPasar(data);
      expect((k.stochAtas, k.stochBawah, k.terisiStoch), (1, 1, 3));
    });

    test('tiga terbesar: urut dan seri dipecah dengan kode', () {
      final k = hitungKondisiPasar(data);
      expect([for (final b in k.naikTerbesar) b.kode], ['AAAA', 'EEEE']);
      expect([for (final b in k.turunTerbesar) b.kode], ['BBBB']);
    });

    test('daftar kosong: semua nol dan tidak ada yang terisi', () {
      final k = hitungKondisiPasar(const []);
      expect((k.total, k.terisiUbah), (0, 0));
      expect(k.naikTerbesar, isEmpty);
      expect(statusKondisiPasar(k), FreshnessStatus.kosong);
    });

    test('status: sebagian bila ubah belum terisi semua, segar bila penuh', () {
      expect(
        statusKondisiPasar(hitungKondisiPasar(data)),
        FreshnessStatus.sebagian,
      );
      expect(
        statusKondisiPasar(
          hitungKondisiPasar(const [BarisPemindai(kode: 'AAAA', ubahPct: 1)]),
        ),
        FreshnessStatus.segar,
      );
    });
  });

  group('status Kondisi pasar dan tanggal data (lima keadaan)', () {
    final acuan = DateTime.utc(2026, 11, 20); // Jumat
    BarisPemindai b(String kode, DateTime? t, {double? ubah = 1}) =>
        BarisPemindai(kode: kode, tanggal: t, ubahPct: ubah);
    FreshnessStatus status(List<BarisPemindai> d, [DateTime? a]) =>
        statusKondisiPasar(hitungKondisiPasar(d), acuan: a);

    test('tanggal terbaru dan jumlah saham pada tanggal itu', () {
      final k = hitungKondisiPasar([
        b('AAAA', acuan),
        b('BBBB', DateTime.utc(2026, 11, 19)),
        b('CCCC', acuan),
        b('DDDD', null),
      ]);
      expect(k.tanggalTerbaru, acuan);
      expect(k.terisiTanggal, 2);
    });

    test('tanpa tanggal sama sekali: tanggal terbaru null, bukan nol', () {
      final k = hitungKondisiPasar([b('AAAA', null)]);
      expect(k.tanggalTerbaru, isNull);
      expect(k.terisiTanggal, 0);
    });

    test('segar: semua pada tanggal acuan', () {
      expect(
        status([b('A', acuan), b('B', acuan)], acuan),
        FreshnessStatus.segar,
      );
    });

    test('sebagian: ada saham yang tanggalnya lebih lama', () {
      expect(
        status([b('A', acuan), b('B', DateTime.utc(2026, 11, 19))], acuan),
        FreshnessStatus.sebagian,
      );
    });

    test('sebagian: ubah harian belum terisi', () {
      expect(
        status([b('A', acuan), b('B', acuan, ubah: null)], acuan),
        FreshnessStatus.sebagian,
      );
    });

    test(
      'basi: data tertinggal dari acuan IHSG; akhir pekan tidak dihitung',
      () {
        final kamis = DateTime.utc(2026, 11, 19);
        expect(status([b('A', kamis)], acuan), FreshnessStatus.basi);
        // Acuan Senin, data Jumat: Senin satu hari bursa setelah Jumat.
        expect(
          status([
            b('A', DateTime.utc(2026, 11, 20)),
          ], DateTime.utc(2026, 11, 23)),
          FreshnessStatus.basi,
        );
        // Acuan Sabtu, data Jumat: sama-sama hari bursa Jumat, segar.
        expect(
          status([
            b('A', DateTime.utc(2026, 11, 20)),
          ], DateTime.utc(2026, 11, 21)),
          FreshnessStatus.segar,
        );
      },
    );

    test('kosong: daftar kosong, apa pun acuannya', () {
      expect(status(const [], acuan), FreshnessStatus.kosong);
    });

    test('dimatikan tidak pernah muncul (panel tanpa saklar)', () {
      for (final d in [
        const <BarisPemindai>[],
        [b('A', acuan)],
        [b('A', DateTime.utc(2026, 11, 10))],
        [b('A', null)],
      ]) {
        expect(status(d, acuan), isNot(FreshnessStatus.dimatikan));
      }
    });

    test('tanpa tanggal: basi tidak bisa dinilai, jadi tidak dilaporkan', () {
      expect(status([b('A', null)], acuan), FreshnessStatus.segar);
    });

    test('tanpa acuan IHSG: basi tidak dilaporkan', () {
      expect(
        status([b('A', DateTime.utc(2026, 11, 1))]),
        FreshnessStatus.segar,
      );
    });

    test('teks tanggal: tanggal, tertinggal, dan sebagian', () {
      final k = hitungKondisiPasar([
        b('A', DateTime.utc(2026, 11, 18)),
        b('B', DateTime.utc(2026, 11, 17)),
      ]);
      expect(
        teksTanggalKondisi(k, acuan),
        'Data per 18 Nov · tertinggal 2 hari bursa · 1 dari 2 saham pada tanggal itu',
      );
      expect(
        teksTanggalKondisi(hitungKondisiPasar([b('A', null)]), acuan),
        isNull,
      );
    });
  });

  group('statusAngkaHarian (baris Status data)', () {
    final acuan = DateTime.utc(2026, 11, 20);

    test('kosong: menunggu data harian', () {
      final s = statusAngkaHarian(const [], acuan);
      expect(s.status, FreshnessStatus.kosong);
      expect(s.keterangan, contains('menunggu'));
      expect(statusAngkaHarian(null, acuan).status, FreshnessStatus.kosong);
    });

    test('segar memuat jumlah saham dan tanggal', () {
      final s = statusAngkaHarian([
        BarisPemindai(kode: 'A', tanggal: acuan, ubahPct: 1),
      ], acuan);
      expect(s.status, FreshnessStatus.segar);
      expect(s.keterangan, '1 saham · 20 Nov');
    });

    test('basi memuat tertinggal berapa hari bursa', () {
      final s = statusAngkaHarian([
        BarisPemindai(
          kode: 'A',
          tanggal: DateTime.utc(2026, 11, 18),
          ubahPct: 1,
        ),
      ], acuan);
      expect(s.status, FreshnessStatus.basi);
      expect(s.keterangan, '1 saham · 18 Nov · tertinggal 2 hari bursa');
    });
  });

  group('pasar global', () {
    final s = daftarPasarGlobal.first;
    final t = DateTime.utc(2026, 11, 20);

    test('ubah dari dua bar terakhir', () {
      final b = barisGlobalDariBar(s, [
        _bar('x', DateTime.utc(2026, 11, 19), 100),
        _bar('x', t, 102),
      ]);
      expect(b.tutup, 102);
      expect(b.ubahPct, closeTo(2, 1e-9));
    });

    test('satu bar atau bar sebelumnya nol: ubah "-" (null), bukan 0', () {
      expect(barisGlobalDariBar(s, [_bar('x', t, 5)]).ubahPct, isNull);
      expect(
        barisGlobalDariBar(s, [_bar('x', t, 0), _bar('x', t, 5)]).ubahPct,
        isNull,
      );
    });

    test(
      'close di luar low-high (Yahoo salah) tidak dipakai: "-", bukan angka',
      () {
        final salah = PriceBar(
          ticker: 'IDR=X',
          tradeDate: t,
          open: 16000,
          high: 16100,
          low: 15900,
          close: 1600,
        );
        final b = barisGlobalDariBar(s, [
          _bar('x', DateTime.utc(2026, 11, 19), 16000),
          salah,
        ]);
        expect(b.tutup, isNull);
        expect(b.ubahPct, isNull);
        expect(b.tanggal, t);
        // Bar sebelumnya salah: ubah tidak dihitung dari angka itu.
        final c = barisGlobalDariBar(s, [
          PriceBar(
            ticker: 'x',
            tradeDate: DateTime.utc(2026, 11, 19),
            high: 10,
            low: 9,
            close: 99,
          ),
          _bar('x', t, 16000),
        ]);
        expect(c.tutup, 16000);
        expect(c.ubahPct, isNull);
        // Tanpa high/low pemeriksaan tidak bisa dilakukan: close dipakai.
        expect(closeWajar(_bar('x', t, 5)), 5);
      },
    );

    test('deret sparkline: close wajar, paling banyak 30, terlama dulu', () {
      final bar = [
        for (var i = 0; i < 40; i++)
          _bar('x', DateTime.utc(2026, 10, 1).add(Duration(days: i)), 100.0 + i),
      ];
      final b = barisGlobalDariBar(s, bar);
      expect(b.deret, hasLength(jumlahBarSparkline));
      expect(b.deret.first, 110);
      expect(b.deret.last, 139);
    });

    test('deret membuang close salah (di luar low-high) dan bar tanpa close', () {
      final bar = [
        _bar('x', DateTime.utc(2026, 11, 17), 10),
        PriceBar(
          ticker: 'x',
          tradeDate: DateTime.utc(2026, 11, 18),
          high: 12,
          low: 11,
          close: 99,
        ),
        _bar('x', DateTime.utc(2026, 11, 19), null),
        _bar('x', DateTime.utc(2026, 11, 20), 12),
      ];
      expect(barisGlobalDariBar(s, bar).deret, [10, 12]);
    });

    test('satu bar atau tanpa bar: deret kosong ("-"), bukan 0', () {
      expect(barisGlobalDariBar(s, [_bar('x', t, 5)]).deret, [5]);
      expect(barisGlobalDariBar(s, const []).deret, isEmpty);
    });

    test('tanpa bar: baris kosong', () {
      final b = barisGlobalDariBar(s, const []);
      expect((b.tutup, b.ubahPct, b.tanggal), (null, null, null));
    });

    test(
      'memuat simbol makro baru (^IXIC, ^N225, ^STI, CL=F), tanpa ^JKSE',
      () {
        final kode = [for (final x in daftarPasarGlobal) x.simbol];
        expect(kode, containsAll(['^IXIC', '^N225', '^STI', 'CL=F', 'BZ=F']));
        expect(kode, isNot(contains('^JKSE')));
        expect(kode.toSet(), hasLength(kode.length)); // tanpa simbol ganda
      },
    );

    test('status lima keadaan yang relevan', () {
      final acuan = DateTime.utc(2026, 11, 20);
      BarisGlobal b(DateTime? d) => BarisGlobal(simbol: s, tanggal: d);
      expect(statusPasarGlobal([b(null)], acuan), FreshnessStatus.kosong);
      expect(
        statusPasarGlobal([b(acuan), b(null)], acuan),
        FreshnessStatus.sebagian,
      );
      expect(statusPasarGlobal([b(acuan)], acuan), FreshnessStatus.segar);
      expect(
        statusPasarGlobal([b(DateTime.utc(2026, 11, 17))], acuan),
        FreshnessStatus.basi,
      );
    });
  });
}
