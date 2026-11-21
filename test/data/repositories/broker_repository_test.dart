import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/keadaan_broker.dart';
import 'package:zystock/data/models/broker_models.dart';
import 'package:zystock/data/models/json_helper.dart';
import 'package:zystock/data/repositories/broker_repository_contoh.dart';
import 'package:zystock/data/repositories/broker_repository_live.dart';
import 'package:zystock/data/repositories/harga_repository_contoh.dart';

Map<String, dynamic> _baris(String kode, String side, {Object? lot = 100, String tgl = '2026-11-17'}) => {
      'ticker': 'BBCA',
      'trade_date': tgl,
      'broker_code': kode,
      'side': side,
      'rank_in_side': 1,
      'value_idr': 1000000,
      'lot': lot,
      'avg_price': '9875.5',
      'captured_at': '2026-11-17T13:00:00Z',
    };

void main() {
  group('BrokerRow.fromBrokerDaily (hanya kolom Lampiran B.6)', () {
    test('mengurai buy dan sell, lot, nilai, dan harga rata-rata', () {
      final b = BrokerRow.fromBrokerDaily(_baris('YP', 'buy'));
      expect(b.kodeBroker, 'YP');
      expect(b.sisi, SisiBroker.beli);
      expect(b.tanggal, DateTime.utc(2026, 11, 17));
      expect(b.lot, 100);
      expect(b.nilaiIdr, 1000000);
      expect(b.rataRataHarga, 9875.5);
      expect(BrokerRow.fromBrokerDaily(_baris('PD', 'sell')).sisi, SisiBroker.jual);
    });

    test('penanda asing TIDAK ada di broker_daily: null (tidak dikarang)', () {
      expect(BrokerRow.fromBrokerDaily(_baris('YP', 'buy')).asing, isNull);
    });

    test('lot kosong menjadi null, bukan 0', () {
      expect(BrokerRow.fromBrokerDaily(_baris('YP', 'buy', lot: null)).lot, isNull);
    });

    test('side tidak dikenal melempar ParsingGalat', () {
      expect(
        () => BrokerRow.fromBrokerDaily(_baris('YP', 'netral')),
        throwsA(isA<ParsingGalat>()),
      );
    });

    test('kolom wajib hilang melempar ParsingGalat', () {
      expect(
        () => BrokerRow.fromBrokerDaily({'side': 'buy', 'trade_date': '2026-11-17'}),
        throwsA(isA<ParsingGalat>()),
      );
    });

    test('kolom select hanya kolom B.6', () {
      expect(BrokerRow.kolomSelectBrokerDaily, isNot(contains('*')));
      for (final k in BrokerRow.kolomSelectBrokerDaily.split(',')) {
        expect(
          {
            'ticker', 'trade_date', 'broker_code', 'side', 'rank_in_side',
            'value_idr', 'lot', 'avg_price', 'captured_at', //
          }.contains(k.trim()),
          isTrue,
          reason: k,
        );
      }
    });
  });

  group('BrokerRow.fromSummaryRow', () {
    test('mengurai baris batch: lot, nilai, avg per lembar, penanda perkiraan', () {
      final b = BrokerRow.fromSummaryRow({
        'broker_code': 'YP',
        'side': 'buy',
        'lot': 190000,
        'value_idr': 105300000000,
        'avg_price': '5542.1',
        'value_is_approx': true,
      }, DateTime.utc(2026, 11, 20));
      expect(b.sisi, SisiBroker.beli);
      expect(b.lot, 190000);
      expect(b.nilaiIdr, 105300000000);
      expect(b.rataRataHarga, 5542.1);
      expect(b.nilaiPerkiraan, isTrue);
      expect(b.tanggal, DateTime.utc(2026, 11, 20));
    });

    test('side tidak dikenal atau lot hilang melempar ParsingGalat', () {
      expect(
        () => BrokerRow.fromSummaryRow(
            {'broker_code': 'YP', 'side': 'x', 'lot': 1, 'value_idr': 1}, DateTime.utc(2026)),
        throwsA(isA<ParsingGalat>()),
      );
      expect(
        () => BrokerRow.fromSummaryRow(
            {'broker_code': 'YP', 'side': 'buy', 'value_idr': 1}, DateTime.utc(2026)),
        throwsA(isA<ParsingGalat>()),
      );
    });
  });

  group('BrokerRepositoryLive.susun (batch Fase 2)', () {
    Map<String, dynamic> batch(String id, String investor, String tgl,
            {String quality = 'ok', num? net = 100, int nb = 1, int ns = 1, String? note}) =>
        {
          'id': id,
          'investor': investor,
          'range_start': tgl,
          'captured_at': '2026-11-20T13:20:00Z',
          'source': 'stockbit_terminal',
          'quality': quality,
          'quality_note': note,
          'n_buy': nb,
          'n_sell': ns,
          'summary': net == null ? null : {'net_volume': net},
        };
    Map<String, dynamic> baris(String id, String kode, String side, int lot) => {
          'batch_id': id,
          'broker_code': kode,
          'side': side,
          'rank_in_side': 1,
          'lot': lot,
          'value_idr': lot * 100 * 5000,
          'avg_price': 5000,
          'value_is_approx': false,
        };

    test('tanpa batch all: null', () {
      expect(BrokerRepositoryLive.susun('BBCA', const [], const []), isNull);
      expect(
        BrokerRepositoryLive.susun('BBCA', [batch('f1', 'foreign', '2026-11-20')], const []),
        isNull,
      );
    });

    test('memisah beli/jual, Asing dari batch foreign, net dari ringkasan terminal', () {
      final r = BrokerRepositoryLive.susun(
        'BBCA',
        [
          batch('a1', 'all', '2026-11-20', net: 24237),
          batch('f1', 'foreign', '2026-11-20', net: -500),
          batch('a0', 'all', '2026-11-19', net: -10),
        ],
        [
          baris('a1', 'YP', 'buy', 300),
          baris('a1', 'CC', 'sell', 100),
          baris('f1', 'BK', 'sell', 50),
          baris('a0', 'ZZ', 'buy', 9),
        ],
      )!;
      expect(r.tanggal, DateTime.utc(2026, 11, 20));
      expect(r.beli.map((b) => b.kodeBroker), ['YP']);
      expect(r.jual.map((b) => b.kodeBroker), ['CC']);
      expect(r.beliAsing, isEmpty, reason: 'bacaan foreign ada, sisi beli kosong');
      expect(r.jualAsing!.map((b) => b.kodeBroker), ['BK']);
      expect(r.netSemuaLot, 24237);
      expect(r.netAsingLot, -500);
      expect(r.kualitas.brokerTerbaca, 2);
      expect(r.kualitas.brokerTotal, 2);
      expect(r.kualitas.netAsingTerbaca, isTrue);
      expect(r.sumber, 'stockbit_terminal');
    });

    test('tanpa batch foreign: asing null (belum ada), bukan daftar kosong', () {
      final r = BrokerRepositoryLive.susun(
        'BBCA',
        [batch('a1', 'all', '2026-11-20')],
        [baris('a1', 'YP', 'buy', 1)],
      )!;
      expect(r.beliAsing, isNull);
      expect(r.jualAsing, isNull);
      expect(r.netAsingLot, isNull);
      expect(r.kualitas.netAsingTerbaca, isFalse);
    });

    test('seri net: terlama dulu, hanya hari yang ada, perlu_cek = tidak lengkap', () {
      final r = BrokerRepositoryLive.susun(
        'BBCA',
        [
          batch('a3', 'all', '2026-11-20', net: 3),
          batch('a2', 'all', '2026-11-19', net: 2, quality: 'perlu_cek', note: 'x'),
          batch('a1', 'all', '2026-11-17', net: 1),
          batch('f2', 'foreign', '2026-11-19', net: -7),
        ],
        const [],
      )!;
      expect(r.net10.map((n) => n.tanggal.day), [17, 19, 20]);
      expect(r.net10.map((n) => n.netSemuaLot), [1, 2, 3]);
      expect(r.net10.map((n) => n.lengkap), [true, false, true]);
      expect(r.net10[1].netAsingLot, -7);
      expect(r.net10[0].netAsingLot, isNull);
    });

    test('tanggal diminta: hanya hari itu; tidak ada = null', () {
      final b = [batch('a1', 'all', '2026-11-19'), batch('a2', 'all', '2026-11-20')];
      expect(
        BrokerRepositoryLive.susun('BBCA', b, const [], tanggal: DateTime.utc(2026, 11, 19))!.tanggal,
        DateTime.utc(2026, 11, 19),
      );
      expect(BrokerRepositoryLive.susun('BBCA', b, const [], tanggal: DateTime.utc(2026, 11, 18)), isNull);
    });

    test('mutu dan catatan dibawa ke kualitas; ringkasan tanpa net_volume = null', () {
      final r = BrokerRepositoryLive.susun(
        'BBCA',
        [batch('a1', 'all', '2026-11-20', quality: 'perlu_cek', note: 'jumlah baris', net: null)],
        const [],
      )!;
      expect(r.kualitas.mutu, 'perlu_cek');
      expect(r.kualitas.catatanMutu, 'jumlah baris');
      expect(r.netSemuaLot, isNull);
    });
  });

  group('BrokerRepositoryContoh (bukan data pasar)', () {
    Future<BrokerRingkasan?> ambil(KeadaanBroker k, [String kode = 'BBCA']) =>
        BrokerRepositoryContoh(keadaan: k).ringkasan(kode);

    test('lengkap: 10 broker per sisi, semuanya terbaca, tanggal terbaru',
        () async {
      final r = (await ambil(KeadaanBroker.lengkap))!;
      expect(r.beli, hasLength(jumlahBrokerContoh));
      expect(r.jual, hasLength(jumlahBrokerContoh));
      expect([...r.beli, ...r.jual].every((b) => b.lot != null), isTrue);
      expect(r.kualitas.brokerTerbaca, 10);
      expect(r.kualitas.brokerTotal, 10);
      expect(r.kualitas.selisihBeliJualPersen, 0);
      expect(r.net10, hasLength(jumlahHariNetContoh));
      expect(r.net10.every((n) => n.lengkap), isTrue);
      expect(r.tanggal, DateTime.utc(2026, 11, 17));
    });

    test('sebagian: 7 dari 10 terbaca, sisanya null (bukan 0), satu hari '
        'hilang, dua hari tidak lengkap', () async {
      final r = (await ambil(KeadaanBroker.sebagian))!;
      expect(r.kualitas.brokerTerbaca, 7);
      expect(r.beli.where((b) => b.lot == null), hasLength(3));
      expect(r.jual.where((b) => b.lot == null), hasLength(3));
      expect(r.beli.every((b) => b.lot != 0), isTrue);
      expect(r.net10, hasLength(jumlahHariNetContoh - 1));
      expect(r.net10.where((n) => !n.lengkap), hasLength(2));
    });

    test('basi: tertinggal 3 hari bursa dari tanggal terakhir bar', () async {
      final r = (await ambil(KeadaanBroker.basi))!;
      expect(r.tanggal.isBefore(DateTime.utc(2026, 11, 17)), isTrue);
      expect(r.kualitas.selisihBeliJualPersen, 2.1);
    });

    test('kosong dan bukan watchlist: null', () async {
      expect(await ambil(KeadaanBroker.kosong), isNull);
      expect(await ambil(KeadaanBroker.bukanWatchlist), isNull);
    });

    test('IHSG, kode tanpa data, dan kode baru: null', () async {
      expect(await ambil(KeadaanBroker.lengkap, '^JKSE'), isNull);
      expect(await ambil(KeadaanBroker.lengkap, kodeTanpaDataContoh), isNull);
      expect(await ambil(KeadaanBroker.lengkap, kodeBaruContoh), isNull);
    });

    test('broker asing ditandai (contoh) dan net hari terakhir sama dengan ringkasan',
        () async {
      final r = (await ambil(KeadaanBroker.lengkap))!;
      expect(r.beli.where((b) => b.asing == true), isNotEmpty);
      expect(r.beli.where((b) => b.asing == false), isNotEmpty);
      expect(r.net10.last.netSemuaLot, r.netSemuaLot);
      expect(r.net10.last.netAsingLot, r.netAsingLot);
    });

    test('deterministik per kode', () async {
      final a = (await ambil(KeadaanBroker.lengkap, 'CUAN'))!;
      final b = (await ambil(KeadaanBroker.lengkap, 'CUAN'))!;
      expect(a.netSemuaLot, b.netSemuaLot);
      expect([for (final x in a.beli) x.lot], [for (final x in b.beli) x.lot]);
    });
  });
}
