// G11: jam ringkasan dan ambang mendekati level (JR1 sampai JR9).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/seluler/ambang_mendekati.dart';
import 'package:zystock/core/seluler/jadwal_ringkasan.dart';
import 'package:zystock/core/seluler/ringkasan_malam.dart';
import 'package:zystock/core/swing/status_sentuh.dart';

/// Waktu WIB Desember 2026 sebagai instan UTC.
DateTime _wib(int hari, int jam, int menit) =>
    DateTime.utc(2026, 12, hari, jam - 7, menit);

void main() {
  group('jam ringkasan', () {
    test('pilihan 21.45 sampai 23.30 tiap 15 menit (JR1)', () {
      expect(pilihanJamRingkasan.map(teksJam), [
        '21.45',
        '22.00',
        '22.15',
        '22.30',
        '22.45',
        '23.00',
        '23.15',
        '23.30',
      ]);
    });

    test('nilai tersimpan yang tidak sah dibaca 21.45', () {
      for (final buruk in [null, '', '21.30', '23.45', '22.07', 'abc', 22]) {
        expect(menitDariTeks(buruk), menitMulaiPeriksa, reason: '$buruk');
      }
      expect(menitDariTeks('23.15'), 23 * 60 + 15);
    });

    test('batas tunggu sama dengan contoh/gerak.json (JR2)', () {
      final contoh =
          (jsonDecode(
                    File('docs/2026-12-25/hp-gerak-chat/contoh/gerak.json')
                        .readAsStringSync(),
                  )['roda_batas']
                  as List)
              .cast<Map<String, Object?>>();
      for (final c in contoh) {
        expect(
          teksJam(menitBatas(menitDariTeks(c['jam']))),
          c['batas'],
          reason: '${c['jam']}',
        );
      }
    });

    test('bawaan: 21.44, 21.45, 22.14, 22.15', () {
      // Kamis 17 Desember.
      expect(
        periksaJadwal(_wib(17, 21, 44)).lewati,
        AlasanLewati.belumWaktunya,
      );
      final a = periksaJadwal(_wib(17, 21, 45));
      expect((a.jalan, a.lewatBatasTunggu), (true, false));
      expect(periksaJadwal(_wib(17, 22, 14)).lewatBatasTunggu, isFalse);
      expect(periksaJadwal(_wib(17, 22, 15)).lewatBatasTunggu, isTrue);
    });

    test('jam pilihan menggeser mulai dan batas', () {
      const jam = 22 * 60 + 30;
      expect(
        periksaJadwal(_wib(17, 22, 29), menitMulai: jam).lewati,
        AlasanLewati.belumWaktunya,
      );
      expect(
        periksaJadwal(_wib(17, 22, 59), menitMulai: jam).lewatBatasTunggu,
        isFalse,
      );
      expect(
        periksaJadwal(_wib(17, 23, 0), menitMulai: jam).lewatBatasTunggu,
        isTrue,
      );
    });

    test('23.30 diperiksa lewat tengah malam (JR3)', () {
      const jam = 23 * 60 + 30;
      final malam = periksaJadwal(_wib(17, 23, 59), menitMulai: jam);
      expect((malam.jalan, malam.tanggal.day), (true, 17));
      expect(malam.lewatBatasTunggu, isTrue);

      for (final (j, m) in [(0, 5), (2, 59)]) {
        final a = periksaJadwal(_wib(18, j, m), menitMulai: jam);
        expect((a.jalan, a.tanggal.day), (true, 17), reason: '$j.$m');
        expect(a.lewatBatasTunggu, isTrue);
      }
      final pagi = periksaJadwal(_wib(18, 3, 0), menitMulai: jam);
      expect((pagi.lewati, pagi.tanggal.day), (AlasanLewati.belumWaktunya, 18));
      // Sudah dikirim: tidak diulang.
      expect(
        periksaJadwal(
          _wib(18, 0, 5),
          menitMulai: jam,
          terakhirDikirim: DateTime.utc(2026, 12, 17),
        ).jalan,
        isFalse,
      );
    });

    test('malam Sabtu dan Minggu (JR3)', () {
      const jam = 23 * 60;
      // Sabtu 19 Des 00.05: ringkasan Jumat 18.
      final sabtu = periksaJadwal(_wib(19, 0, 5), menitMulai: jam);
      expect((sabtu.jalan, sabtu.tanggal.day), (true, 18));
      // Minggu 00.05: kemarin Sabtu.
      expect(
        periksaJadwal(_wib(20, 0, 5), menitMulai: jam).lewati,
        AlasanLewati.bukanHariBursa,
      );
    });

    test('jam sebelum 23.00: tidak menyusul lewat tengah malam', () {
      expect(
        periksaJadwal(_wib(18, 0, 5), menitMulai: 22 * 60 + 45).lewati,
        AlasanLewati.belumWaktunya,
      );
    });
  });

  group('ambang mendekati', () {
    test('1 sampai 5 langkah 0,5; selain itu bawaan 2 (JR7)', () {
      expect(ambangDari(null), 2);
      expect(ambangDari(0.5), 2);
      expect(ambangDari(5.5), 2);
      expect(ambangDari(2.3), 2);
      expect(ambangDari('3'), 2);
      expect(ambangDari(1.0), 1);
      expect(ambangDari(3.5), 3.5);
      expect(ambangDari(5), 5);
      expect(teksAmbang(2), '2%');
      expect(teksAmbang(2.5), '2,5%');
    });

    // Aturan server (sql/012): jarak ke level / tutup <= 0,02.
    bool server(double tutup, List<double> level) =>
        level.map((l) => (tutup - l).abs()).reduce((a, b) => a < b ? a : b) /
            tutup <=
        0.02;

    test('pada 2% jarak app sama dengan penanda server (JR8)', () {
      for (var tutup = 4800.0; tutup <= 5400; tutup += 5) {
        final menunggu = AnalisaPantau(
          id: 'a',
          kode: 'AAAA',
          status: StatusSentuh.menungguEntry,
          tutup: tutup,
          zonaBawah: 5000,
          zonaAtas: 5100,
        );
        final masuk = AnalisaPantau(
          id: 'b',
          kode: 'BBBB',
          status: StatusSentuh.tp1Tersentuh,
          tutup: tutup,
          sl: 4900,
          tp1: 5050,
          tp2: 5300,
          tp1SudahTersentuh: true,
        );
        for (final (a, level) in [
          (menunggu, [5100.0, 5000.0]),
          (masuk, [5300.0, 4900.0]),
        ]) {
          expect(
            dalamAmbang(levelTerdekat(a)?.persen, 2),
            server(tutup, level),
            reason: '${a.id} $tutup',
          );
        }
      }
    });

    test(
      'penanda server tetap acuan di 2%; ambang lain menambah/mengurang',
      () {
        bool m(bool penanda, double? persen, double ambang) =>
            mendekatiAmbang(penanda: penanda, persen: persen, ambang: ambang);
        // Bawaan: persis penanda server.
        expect(m(true, null, 2), isTrue);
        expect(m(false, 0.1, 2), isFalse);
        // Lebih longgar: penanda server ditambah yang jaraknya masuk.
        expect(m(true, null, 3), isTrue);
        expect(m(false, 2.8, 3), isTrue);
        expect(m(false, 3.2, 3), isFalse);
        expect(m(false, null, 5), isFalse);
        // Lebih ketat: hanya penanda server yang jaraknya masuk.
        expect(m(true, 0.8, 1), isTrue);
        expect(m(true, 1.4, 1), isFalse);
        expect(m(true, null, 1), isFalse);
        expect(m(false, 0.5, 1), isFalse);
      },
    );
  });
}
