import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/data_contoh/bar_contoh.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/json_helper.dart';
import 'package:zystock/data/repositories/harga_repository_contoh.dart';
import 'package:zystock/data/repositories/harga_repository_live.dart';
import 'package:zystock/data/repositories/repositori_belum_dibuat.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/data/repositories/watchlist_repository_live.dart';

/// Server tiruan untuk `price_history`: [total] bar harian berurutan, dibaca
/// MENURUN (terbaru dulu) seperti query live, dengan batas baris per
/// permintaan [batasServer].
class _ServerHarga {
  _ServerHarga(this.total, {this.batasServer = 1000});

  final int total;
  final int batasServer;
  final permintaan = <(int, int)>[];

  DateTime _tanggal(int indeksNaik) =>
      DateTime.utc(2021, 1, 1).add(Duration(days: indeksNaik));

  Future<List<Map<String, dynamic>>> ambil(int dari, int sampai) async {
    permintaan.add((dari, sampai));
    final akhir = [sampai + 1, dari + batasServer, total]
        .reduce((a, b) => a < b ? a : b);
    return [
      for (var i = dari; i < akhir; i++)
        () {
          final naik = total - 1 - i; // i=0 adalah bar terbaru
          return <String, dynamic>{
            'ticker': 'BBCA',
            'trade_date': _tanggal(naik).toIso8601String().substring(0, 10),
            'close_price': 1000 + naik,
            'volume': (naik + 1) * 100,
          };
        }(),
    ];
  }
}

void main() {
  group('HargaRepositoryLive.muatBar (server tiruan)', () {
    test('1.210 bar (lebih dari satu halaman): lengkap, urut NAIK, tidak '
        'terpotong di 1.000', () async {
      final server = _ServerHarga(1210);
      final bar = await HargaRepositoryLive.muatBar(server.ambil, jumlah: 1300);
      expect(bar.length, 1210);
      expect(bar.first.tradeDate, DateTime.utc(2021, 1, 1));
      expect(bar.last.tradeDate,
          DateTime.utc(2021, 1, 1).add(const Duration(days: 1209)));
      for (var i = 1; i < bar.length; i++) {
        expect(bar[i].tradeDate.isAfter(bar[i - 1].tradeDate), isTrue);
      }
      expect(bar.first.close, 1000.0);
      expect(bar.last.close, 2209.0);
      // Halaman pertama 0..999, kedua 1000..1299 (diperkecil oleh maksBaris
      // tidak berlaku karena 1300 > 1210), lalu halaman kosong.
      expect(server.permintaan.first, (0, 999));
      expect(server.permintaan.length, greaterThanOrEqualTo(2));
    });

    test('jumlah membatasi ke bar TERBARU, tetap urut naik', () async {
      final server = _ServerHarga(2425);
      final bar = await HargaRepositoryLive.muatBar(server.ambil, jumlah: 1300);
      expect(bar.length, 1300);
      expect(bar.last.close, 1000.0 + 2424, reason: 'bar terbaru ikut');
      expect(bar.first.close, 1000.0 + (2424 - 1299));
      // 1.000 + 300; tidak ada permintaan tambahan setelah batas tercapai.
      expect(server.permintaan, [(0, 999), (1000, 1299)]);
    });

    test('batas server 500 tidak memotong data', () async {
      final server = _ServerHarga(1210, batasServer: 500);
      final bar = await HargaRepositoryLive.muatBar(server.ambil, jumlah: 1300);
      expect(bar.length, 1210);
    });

    test('kode tanpa data: daftar kosong', () async {
      final bar =
          await HargaRepositoryLive.muatBar(_ServerHarga(0).ambil, jumlah: 1300);
      expect(bar, isEmpty);
    });

    test('baris tanpa trade_date melempar ParsingGalat yang jelas', () async {
      await expectLater(
        HargaRepositoryLive.muatBar(
          (dari, sampai) async => dari == 0
              ? [
                  {'ticker': 'BBCA', 'close_price': 1}
                ]
              : [],
          jumlah: 10,
        ),
        throwsA(isA<ParsingGalat>()
            .having((e) => e.kolom, 'kolom', 'trade_date')),
      );
    });
  });

  group('WatchlistRepositoryLive.muat', () {
    test('memetakan baris', () async {
      final item = await WatchlistRepositoryLive.muat((dari, sampai) async =>
          dari == 0
              ? [
                  {'id': 1, 'ticker': 'BBCA', 'is_active': true},
                  {'id': 2, 'ticker': 'CUAN', 'is_active': true},
                ]
              : []);
      expect(item.map((e) => e.ticker), ['BBCA', 'CUAN']);
    });
  });

  group('HargaRepositoryContoh', () {
    const repo = HargaRepositoryContoh();

    test('jumlah dibatasi ke bar terbaru, urut naik, volume dalam lembar',
        () async {
      final bar = await repo.bar('BBCA', jumlah: 50);
      expect(bar.length, 50);
      expect(bar.last.tradeDate, tanggalAkhirContoh);
      for (var i = 1; i < bar.length; i++) {
        expect(bar[i].tradeDate.isAfter(bar[i - 1].tradeDate), isTrue);
      }
      expect(bar.every((b) => b.lengkap && b.volume! % 100 == 0), isTrue);
    });

    test('1.300 bar bawaan melewati satu halaman; kode sama hasil sama',
        () async {
      final a = await repo.bar('BBCA');
      final b = await repo.bar('BBCA');
      expect(a.length, 1300);
      expect(a.last.close, b.last.close);
    });

    test('kesegaran contoh: segar dan n_bars cocok', () async {
      final r = (await repo.kesegaran('BBCA'))!;
      expect(r.statusPanel, FreshnessStatus.segar);
      expect(r.nBars, 1300);
      expect(r.lagDays, 0);
    });
  });

  group('WatchlistRepositoryContoh', () {
    test('empat saham aktif dari kontrak data', () async {
      final item = await const WatchlistRepositoryContoh().baca();
      expect(item.map((e) => e.ticker), ['BBCA', 'CUAN', 'DOOH', 'MMIX']);
      expect(item.every((e) => e.aktif), isTrue);
    });

    test('IHSG tidak masuk watchlist', () async {
      final item = await const WatchlistRepositoryContoh().baca(hanyaAktif: false);
      expect(item.any((e) => e.ticker.startsWith('^')), isFalse);
    });
  });

  group('kerangka yang belum dibuat melempar UnimplementedError yang jelas',
      () {
    Matcher belum(String tahap) => throwsA(isA<UnimplementedError>().having(
        (e) => e.message, 'pesan', allOf(contains('belum dibuat'), contains(tahap))));

    test('ML live dan contoh (P10)', () {
      expect(() => const MlRepositoryLive().prediksi('BBCA'), belum('P10'));
      expect(() => const MlRepositoryLive().modelAktif(), belum('P10'));
      expect(() => const MlRepositoryLive().sinyalPasar(), belum('P10'));
      expect(() => const MlRepositoryContoh().siklus('BBCA'), belum('P10'));
    });

    test('ml_cycle live menyebut kolom saham PERLU DICEK', () {
      expect(
        () => const MlRepositoryLive().siklus('BBCA'),
        throwsA(isA<UnimplementedError>()
            .having((e) => e.message, 'pesan', contains('PERLU DICEK'))),
      );
    });

    test('broker (P11), swing (P12), berita (P13)', () {
      expect(() => const BrokerRepositoryLive().ringkasan('BBCA'), belum('P11'));
      expect(() => const BrokerRepositoryContoh().ringkasan('BBCA'), belum('P11'));
      expect(() => const SwingRepositoryLive().riwayat('BBCA'), belum('P12'));
      expect(() => const SwingRepositoryContoh().riwayat('BBCA'), belum('P12'));
      expect(() => const BeritaRepositoryLive().berita(), belum('P13'));
      expect(() => const BeritaRepositoryContoh().berita(), belum('P13'));
    });
  });
}
