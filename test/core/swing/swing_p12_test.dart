import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/format/urai_angka.dart';
import 'package:zystock/core/swing/evaluasi_hasil.dart';
import 'package:zystock/core/swing/hitung_rr.dart';
import 'package:zystock/core/swing/istilah_swing.dart';
import 'package:zystock/core/swing/permintaan.dart';
import 'package:zystock/core/swing/rencana_level.dart';
import 'package:zystock/core/swing/ringkasan_hasil.dart';
import 'package:zystock/core/swing/umur_analisa.dart';

void main() {
  group('uraiAngka', () {
    test('bulat, ribuan Indonesia, dan desimal koma', () {
      expect(uraiAngka('9450'), 9450);
      expect(uraiAngka('9.450'), 9450);
      expect(uraiAngka('1.234.567'), 1234567);
      expect(uraiAngka('9450,5'), 9450.5);
      expect(uraiAngka('9.450,5'), 9450.5);
      expect(uraiAngka('  9.450  '), 9450);
    });

    test('titik tunggal bukan kelompok tiga digit dibaca desimal', () {
      expect(uraiAngka('945.5'), 945.5);
      expect(uraiAngka('1.5'), 1.5);
    });

    test('bukan angka, nol, negatif, atau ganda menjadi null', () {
      for (final x in ['', '  ', 'abc', '9a', '0', '-5', '−5', ',5', '9,', '9,4,5', '1.2.3', '12.34.567', '9.45,5', null]) {
        expect(uraiAngka(x), isNull, reason: 'masukan: $x');
      }
    });
  });

  group('RencanaLevel', () {
    const saran = RencanaLevel(zonaBawah: 100, zonaAtas: 110, sl: 95, tp1: 120, tp2: 130);

    test('rr memakai hitungRR', () {
      expect(saran.rr, isA<RRValid>());
      expect((saran.rr as RRValid).teks, '1:1,5 / 1:2,5');
    });

    test('SL di atas entry: galat "SL harus di bawah entry"', () {
      final r = saran.salin(sl: 120).rr;
      expect(r, isA<RRGalat>());
      expect((r as RRGalat).pesan, pesanSlHarusDiBawahEntry);
    });

    test('sama dan berbeda; disesuaikan hanya bila berbeda dari saran', () {
      expect(saran, const RencanaLevel(zonaBawah: 100, zonaAtas: 110, sl: 95, tp1: 120, tp2: 130));
      expect(saran == saran.salin(tp2: 131), isFalse);
      expect(disesuaikan(saran, saran), isFalse);
      expect(disesuaikan(saran, saran.salin(sl: 96)), isTrue);
      expect(disesuaikan(null, saran), isFalse, reason: 'tanpa saran tidak ada yang disesuaikan');
      expect(disesuaikan(saran, null), isFalse);
    });
  });

  group('ringkasan hasil (donat)', () {
    test('analisa berjalan dan tanpa hasil TIDAK dihitung sebagai selesai', () {
      final r = hitungRingkasanHasil([
        HasilSwing.tp1,
        HasilSwing.tp2,
        HasilSwing.sideways,
        HasilSwing.cutLoss,
        HasilSwing.cutLoss,
        HasilSwing.berjalan,
        null,
      ]);
      expect(r.selesai, 5);
      expect(r.berjalan, 2);
      expect(r.total, 7);
      expect(r.cutLoss, 2);
      expect(r.persen(HasilSwing.cutLoss), 40);
      expect(r.persen(HasilSwing.berjalan), isNull);
    });

    test('kosong: persen null (bukan 0) dan n kecil', () {
      final r = hitungRingkasanHasil(const []);
      expect(r.selesai, 0);
      expect(r.persen(HasilSwing.tp1), isNull);
      expect(r.nKecil, isTrue);
    });

    test('ambang n kecil 30', () {
      final tiga = hitungRingkasanHasil(List.filled(29, HasilSwing.tp1));
      final tigaPuluh = hitungRingkasanHasil(List.filled(30, HasilSwing.tp1));
      expect(tiga.nKecil, isTrue);
      expect(tigaPuluh.nKecil, isFalse);
    });
  });

  group('evaluasiHasil (USULAN)', () {
    BarSwing b(double high, double low) => (high: high, low: low);
    List<BarSwing> datar(int n) => List.filled(n, b(101, 99));

    test('SL tersentuh lebih dulu: cut loss', () {
      expect(
        evaluasiHasil(sl: 95, tp1: 110, tp2: 120, barSesudah: [b(102, 98), b(103, 94)]),
        HasilSwing.cutLoss,
      );
    });

    test('bar yang menyentuh SL dan TP1 sekaligus dianggap kena SL', () {
      expect(
        evaluasiHasil(sl: 95, tp1: 110, tp2: 120, barSesudah: [b(112, 94)]),
        HasilSwing.cutLoss,
      );
    });

    test('TP2 tersentuh: tp2; TP1 saja sampai jendela habis: tp1', () {
      expect(
        evaluasiHasil(sl: 95, tp1: 110, tp2: 120, barSesudah: [b(121, 100)]),
        HasilSwing.tp2,
      );
      expect(
        evaluasiHasil(
            sl: 95, tp1: 110, tp2: 120, barSesudah: [b(111, 100), ...datar(9)]),
        HasilSwing.tp1,
      );
    });

    test('setelah TP1 tersentuh, SL tidak lagi dihitung', () {
      expect(
        evaluasiHasil(
            sl: 95, tp1: 110, tp2: 120, barSesudah: [b(111, 100), b(105, 90), ...datar(8)]),
        HasilSwing.tp1,
      );
    });

    test('jendela 10 hari habis tanpa sentuhan: sideways; belum habis: berjalan', () {
      expect(evaluasiHasil(sl: 95, tp1: 110, tp2: 120, barSesudah: datar(10)),
          HasilSwing.sideways);
      expect(evaluasiHasil(sl: 95, tp1: 110, tp2: 120, barSesudah: datar(9)),
          HasilSwing.berjalan);
      expect(evaluasiHasil(sl: 95, tp1: 110, tp2: 120, barSesudah: const []),
          HasilSwing.berjalan);
    });

    test('hanya 10 bar pertama dihitung', () {
      expect(
        evaluasiHasil(sl: 95, tp1: 110, tp2: 120, barSesudah: [...datar(10), b(125, 90)]),
        HasilSwing.sideways,
      );
    });
  });

  group('umur analisa', () {
    final bar = <TutupHarian>[
      (tanggal: DateTime.utc(2026, 11, 12), close: 100),
      (tanggal: DateTime.utc(2026, 11, 13), close: 100),
      (tanggal: DateTime.utc(2026, 11, 16), close: 102),
      (tanggal: DateTime.utc(2026, 11, 17), close: 105),
    ];

    test('hari bursa dari bar harga (Sabtu-Minggu tidak dihitung)', () {
      final u = hitungUmurAnalisa(
        tanggalAnalisa: DateTime.utc(2026, 11, 13),
        bar: bar,
      )!;
      expect(u.hariBursa, 2);
      expect(u.persenGerak, closeTo(5, 1e-9));
    });

    test('analisa pada bar terakhir: 0 hari, tanpa peringatan', () {
      final u = hitungUmurAnalisa(
        tanggalAnalisa: DateTime.utc(2026, 11, 17),
        bar: bar,
      )!;
      expect(u.hariBursa, 0);
      expect(pesanUmurAnalisa(u), isNull);
    });

    test('tidak ada bar pada atau sebelum tanggal analisa: null (tidak menebak)', () {
      expect(
        hitungUmurAnalisa(tanggalAnalisa: DateTime.utc(2026, 11, 1), bar: bar),
        isNull,
      );
      expect(pesanUmurAnalisa(null), isNull);
    });

    test('pesan memuat angka nyata dengan tanda +/−', () {
      expect(
        pesanUmurAnalisa(const UmurAnalisa(hariBursa: 3, persenGerak: 2.34)),
        'Harga bergerak +2,3% sejak analisa (3 hari bursa). Cek ulang level '
        'sebelum memakainya.',
      );
      expect(
        pesanUmurAnalisa(const UmurAnalisa(hariBursa: 1, persenGerak: -1.5)),
        contains('−1,5%'),
      );
    });
  });

  group('permintaan', () {
    test('masih menunggu sampai ada analisa bertanggal sama atau lebih baru', () {
      final acuan = DateTime.utc(2026, 11, 17);
      expect(permintaanMasihMenunggu(tanggalAcuan: acuan), isTrue);
      expect(
        permintaanMasihMenunggu(
            tanggalAcuan: acuan, tanggalAnalisaTerbaru: DateTime.utc(2026, 11, 16)),
        isTrue,
        reason: 'analisa lama tidak menjawab permintaan ini',
      );
      expect(
        permintaanMasihMenunggu(tanggalAcuan: acuan, tanggalAnalisaTerbaru: acuan),
        isFalse,
      );
      expect(
        permintaanMasihMenunggu(
            tanggalAcuan: acuan, tanggalAnalisaTerbaru: DateTime.utc(2026, 11, 18)),
        isFalse,
      );
    });

    test('pesan tolak sesuai panduan', () {
      expect(
        pesanBelumBisaDianalisa('ZZZZ'),
        'ZZZZ belum ada datanya di zyStock, jadi belum bisa dianalisa. '
        'Tambahkan dulu ke watchlist di tab Detail saham; data Yahoo akan diambil.',
      );
    });
  });

  group('istilah', () {
    test('label keyakinan lima tingkat dan di luar rentang "-"', () {
      expect([for (var i = 1; i <= 5; i++) labelKeyakinan(i)],
          ['Rendah', 'Rendah–sedang', 'Sedang', 'Sedang–tinggi', 'Tinggi']);
      expect(labelKeyakinan(0), '-');
      expect(labelKeyakinan(6), '-');
      expect(labelKeyakinan(null), '-');
    });

    test('hanya berjalan yang bukan selesai', () {
      expect(HasilSwing.values.where((h) => !h.selesai), [HasilSwing.berjalan]);
    });
  });
}
