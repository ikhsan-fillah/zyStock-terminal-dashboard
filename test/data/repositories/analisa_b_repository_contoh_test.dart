import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/swing/analisa_b/konstanta_analisa_b.dart';
import 'package:zystock/core/swing/istilah_swing.dart';
import 'package:zystock/data/repositories/analisa_b_repository.dart';
import 'package:zystock/data/repositories/analisa_b_repository_contoh.dart';
import 'package:zystock/data/repositories/swing_repository_contoh.dart';

AnalisaBUntukSimpan _baru(String ticker, DateTime tanggal) =>
    AnalisaBUntukSimpan(
      ticker: ticker,
      tanggalAcuan: tanggal,
      bias: BiasSwing.naik,
      arah: ArahSwing.naik,
      zonaBawah: 100,
      zonaAtas: 102,
      sl: 95,
      tp1: 110,
      tp2: 120,
      keyakinan: 3,
      argumen: const [ArgumenSwing(SumberArgumen.teknikal, 'x')],
      syaratBatal: 'x',
    );

void main() {
  // 15 Des 2026 10.00 WIB = 03.00 UTC.
  final siang = DateTime.utc(2026, 12, 15, 3);
  final acuan = DateTime.utc(2026, 12, 14);

  group('AnalisaBRepositoryContoh', () {
    test('adaAnalisaB: salah dulu, benar setelah simpan', () async {
      final r = AnalisaBRepositoryContoh(sekarang: () => siang);
      expect(await r.adaAnalisaB('BBRI', acuan), isFalse);
      await r.simpanAnalisaB(_baru('BBRI', acuan));
      expect(await r.adaAnalisaB('BBRI', acuan), isTrue);
      // Tanggal lain dan saham lain tidak terpengaruh.
      expect(await r.adaAnalisaB('BBRI', DateTime.utc(2026, 12, 11)), isFalse);
      expect(await r.adaAnalisaB('BMRI', acuan), isFalse);
    });

    test('baris versi lain tidak dihitung sebagai analisa B (G3)', () async {
      final r = AnalisaBRepositoryContoh(
        sekarang: () => siang,
        awal: [
          BarisAnalisaContoh(
            id: 'a',
            ticker: 'BBRI',
            tanggal: acuan,
            ruleVersion: ruleVersionLainContoh,
            dibuat: siang,
          ),
        ],
      );
      expect(await r.adaAnalisaB('BBRI', acuan), isFalse);
      expect(await r.jumlahAnalisaBHariIni(), 0);
    });

    test('dibatalkan sebelum insert: tidak ada yang tersimpan (G12)', () async {
      final r = AnalisaBRepositoryContoh(sekarang: () => siang);
      await expectLater(
        r.simpanAnalisaB(_baru('BBRI', acuan), dibatalkan: () => true),
        throwsA(isA<SimpanAnalisaBDibatalkan>()),
      );
      expect(await r.adaAnalisaB('BBRI', acuan), isFalse);
      expect(await r.jumlahAnalisaBHariIni(), 0);
    });

    test('simpan dua kali untuk kunci sama: SudahAdaAnalisaB', () async {
      final r = AnalisaBRepositoryContoh(sekarang: () => siang);
      await r.simpanAnalisaB(_baru('BBRI', acuan));
      await expectLater(
        r.simpanAnalisaB(_baru('BBRI', acuan)),
        throwsA(isA<SudahAdaAnalisaB>()),
      );
      expect(await r.jumlahAnalisaBHariIni(), 1);
    });

    test(
      'analisaTerakhir: null tanpa riwayat, versi apa pun bila ada',
      () async {
        final r = AnalisaBRepositoryContoh(sekarang: () => siang);
        expect(await r.analisaTerakhir('BBRI'), isNull);
        // BBCA punya analisa contoh versi lain; yang terbaru yang dikembalikan.
        final terbaru = SwingRepositoryContoh.buat('BBCA').first;
        expect(await r.analisaTerakhir('BBCA'), terbaru.id);
      },
    );

    test('simpan mengisi menggantikanId dari analisa terakhir', () async {
      final r = AnalisaBRepositoryContoh(sekarang: () => siang);
      final pertama = await r.simpanAnalisaB(_baru('BBRI', acuan));
      expect(pertama.menggantikanId, isNull);
      final kedua = await r.simpanAnalisaB(
        _baru('BBRI', DateTime.utc(2026, 12, 15)),
      );
      expect(kedua.menggantikanId, 'contoh-b-BBRI-1');
      expect(await r.analisaTerakhir('BBRI'), 'contoh-b-BBRI-2');
    });

    test(
      'analisaTerakhir: tanggal terbaru menang walau dibuat lebih dulu',
      () async {
        final r = AnalisaBRepositoryContoh(
          sekarang: () => siang,
          awal: [
            BarisAnalisaContoh(
              id: 'baru-tanggal',
              ticker: 'BBRI',
              tanggal: DateTime.utc(2026, 12, 11),
              ruleVersion: ruleVersionLainContoh,
              dibuat: DateTime.utc(2026, 12, 1),
            ),
            BarisAnalisaContoh(
              id: 'lama-tanggal',
              ticker: 'BBRI',
              tanggal: DateTime.utc(2026, 12, 10),
              ruleVersion: ruleVersionLainContoh,
              dibuat: DateTime.utc(2026, 12, 12),
            ),
          ],
        );
        expect(await r.analisaTerakhir('BBRI'), 'baru-tanggal');
      },
    );
  });

  test('G3 dan G5 ikut menghitung analisa v1', () async {
    final acuan = DateTime.utc(2026, 12, 14);
    final r = AnalisaBRepositoryContoh(
      sekarang: () => DateTime.utc(2026, 12, 15, 3),
      awal: [
        BarisAnalisaContoh(
          id: 'lama-v1',
          ticker: 'BBRI',
          tanggal: acuan,
          ruleVersion: 'swing-claude-cli-v1',
          dibuat: DateTime.utc(2026, 12, 15, 2),
        ),
      ],
    );
    expect(await r.adaAnalisaB('BBRI', acuan), isTrue);
    expect(await r.jumlahAnalisaBHariIni(), 1);
  });

  test(
    'UNIQUE memuat rule_version: baris v1 tidak membentrok simpan v2',
    () async {
      final r = AnalisaBRepositoryContoh(
        sekarang: () => DateTime.utc(2026, 12, 15, 3),
        awal: [
          BarisAnalisaContoh(
            id: 'lama-v1',
            ticker: 'BBRI',
            tanggal: acuan,
            ruleVersion: 'swing-claude-cli-v1',
            dibuat: DateTime.utc(2026, 12, 15, 2),
          ),
        ],
      );
      final hasil = await r.simpanAnalisaB(_baru('BBRI', acuan));
      expect(hasil.menggantikanId, 'lama-v1');
    },
  );

  group('jumlahAnalisaBHariIni (G5, hari WIB)', () {
    BarisAnalisaContoh b(String id, DateTime dibuat) => BarisAnalisaContoh(
      id: id,
      ticker: 'T$id',
      tanggal: acuan,
      ruleVersion: ruleVersionAnalisaB,
      dibuat: dibuat,
    );

    test('hanya baris pada hari WIB yang sama', () async {
      // Sekarang 15 Des 2026 10.00 WIB. Hari WIB = 14 Des 17.00 UTC sampai
      // 15 Des 17.00 UTC (eksklusif).
      final r = AnalisaBRepositoryContoh(
        sekarang: () => siang,
        awal: [
          b('1', DateTime.utc(2026, 12, 14, 16, 59, 59)), // 23.59 WIB 14 Des
          b('2', DateTime.utc(2026, 12, 14, 17)), // 00.00 WIB 15 Des
          b('3', DateTime.utc(2026, 12, 15, 2)),
          b('4', DateTime.utc(2026, 12, 15, 16, 59, 59)), // 23.59 WIB 15 Des
          b('5', DateTime.utc(2026, 12, 15, 17)), // 00.00 WIB 16 Des
        ],
      );
      expect(await r.jumlahAnalisaBHariIni(), 3);
    });

    test(
      'sekitar tengah malam WIB: sebelum dan sesudah pergantian hari',
      () async {
        final baris = [
          b('1', DateTime.utc(2026, 12, 15, 16, 59, 59)),
          b('2', DateTime.utc(2026, 12, 15, 17)),
        ];
        // 23.59.59 WIB 15 Des: baris 1 terhitung, baris 2 belum ada (masa depan
        // tidak dihitung karena di luar hari yang sama).
        final sebelum = AnalisaBRepositoryContoh(
          sekarang: () => DateTime.utc(2026, 12, 15, 16, 59, 59),
          awal: baris,
        );
        expect(await sebelum.jumlahAnalisaBHariIni(), 1);
        // 00.00.00 WIB 16 Des: hitungan hari lalu direset.
        final sesudah = AnalisaBRepositoryContoh(
          sekarang: () => DateTime.utc(2026, 12, 15, 17),
          awal: baris,
        );
        expect(await sesudah.jumlahAnalisaBHariIni(), 1);
        final sesudahLagi = AnalisaBRepositoryContoh(
          sekarang: () => DateTime.utc(2026, 12, 15, 17),
          awal: [baris.first],
        );
        expect(await sesudahLagi.jumlahAnalisaBHariIni(), 0);
      },
    );

    test('00.00 sampai 07.00 WIB tidak jatuh ke hari UTC sebelumnya', () async {
      // 02.00 WIB 16 Des = 19.00 UTC 15 Des. Baris dibuat 01.00 WIB 16 Des
      // (18.00 UTC 15 Des) terhitung; baris 23.00 WIB 15 Des tidak.
      final r = AnalisaBRepositoryContoh(
        sekarang: () => DateTime.utc(2026, 12, 15, 19),
        awal: [
          b('1', DateTime.utc(2026, 12, 15, 18)),
          b('2', DateTime.utc(2026, 12, 15, 16)),
        ],
      );
      expect(await r.jumlahAnalisaBHariIni(), 1);
    });

    test('simpan menaikkan hitungan', () async {
      final r = AnalisaBRepositoryContoh(sekarang: () => siang);
      expect(await r.jumlahAnalisaBHariIni(), 0);
      await r.simpanAnalisaB(_baru('BBRI', acuan));
      await r.simpanAnalisaB(_baru('BMRI', acuan));
      expect(await r.jumlahAnalisaBHariIni(), 2);
    });
  });
}
