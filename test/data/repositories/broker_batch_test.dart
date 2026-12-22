import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/broker_models.dart';
import 'package:zystock/data/models/json_helper.dart';
import 'package:zystock/data/repositories/broker_repository_live.dart';
import 'package:zystock/features/ihsg/data_pasar.dart';

Map<String, dynamic> _batch({
  Object? rangeEnd = '2026-11-20',
  Object? nBuy = 25,
  Object? nSell = 18,
  Object? summary = const {'buyer': 55, 'seller': 18, 'net_volume': 566687},
}) => {
  'id': 'b1',
  'range_end': rangeEnd,
  'n_buy': nBuy,
  'n_sell': nSell,
  'summary': summary,
};

Map<String, dynamic> _baris(String kode, String side, {Object? lot = 5500}) => {
  'broker_code': kode,
  'side': side,
  'rank_in_side': 1,
  'lot': lot,
  'value_idr': 191400000,
  'avg_price': '351',
};

void main() {
  group('BrokerRow.fromSummaryRow', () {
    test('mengurai baris dengan tanggal dari batch', () {
      final r = BrokerRow.fromSummaryRow(
        _baris('PD', 'buy'),
        tanggal: DateTime.utc(2026, 11, 20),
      );
      expect(r.kodeBroker, 'PD');
      expect(r.sisi, SisiBroker.beli);
      expect(r.tanggal, DateTime.utc(2026, 11, 20));
      expect((r.lot, r.nilaiIdr, r.rataRataHarga), (5500, 191400000, 351));
      expect(r.asing, isNull);
    });

    test('lot kosong menjadi null, bukan 0; side asing melempar', () {
      final t = DateTime.utc(2026, 11, 20);
      expect(
        BrokerRow.fromSummaryRow(
          _baris('PD', 'buy', lot: null),
          tanggal: t,
        ).lot,
        isNull,
      );
      expect(
        () => BrokerRow.fromSummaryRow(_baris('PD', 'x'), tanggal: t),
        throwsA(isA<ParsingGalat>()),
      );
    });

    test('kolom select tanpa bintang', () {
      expect(BrokerRow.kolomSelectSummaryRow, isNot(contains('*')));
    });
  });

  group('BrokerRepositoryLive.susunBatch', () {
    test('memisah beli dan jual, kualitas dari n dan ringkasan', () {
      final r = BrokerRepositoryLive.susunBatch('BBCA', _batch(), [
        _baris('PD', 'buy'),
        _baris('XL', 'sell'),
        _baris('IN', 'buy'),
      ])!;
      expect(r.tanggal, DateTime.utc(2026, 11, 20));
      expect([for (final b in r.beli) b.kodeBroker], ['PD', 'IN']);
      expect([for (final b in r.jual) b.kodeBroker], ['XL']);
      expect(r.kualitas.brokerTerbaca, 43);
      expect(r.kualitas.brokerTotal, 73);
    });

    test('net semua = lot beli dikurangi jual (K2); net asing tidak diisi', () {
      final r = BrokerRepositoryLive.susunBatch('BBCA', _batch(), [
        _baris('PD', 'buy', lot: 5500),
        _baris('YP', 'buy', lot: 500),
        _baris('KZ', 'sell', lot: 4000),
      ])!;
      expect(r.netSemuaLot, 2000);
      expect(r.netAsingLot, isNull);
    });

    test('lot yang tidak terbaca: net semua null ("-"), bukan 0', () {
      final r = BrokerRepositoryLive.susunBatch('BBCA', _batch(), [
        _baris('PD', 'buy', lot: null),
        _baris('KZ', 'sell'),
      ])!;
      expect(r.netSemuaLot, isNull);
    });

    test('ringkasan atau jumlah hilang: kualitas null, bukan 0', () {
      final r = BrokerRepositoryLive.susunBatch(
        'BBCA',
        _batch(summary: null, nBuy: null),
        [_baris('PD', 'buy')],
      )!;
      expect(r.kualitas.brokerTerbaca, isNull);
      expect(r.kualitas.brokerTotal, isNull);
    });

    test(
      'batch Foreign: baris bertanda asing, lot beli-jual jadi NET ASING',
      () {
        final r = BrokerRepositoryLive.susunBatch('BBCA', _batch(), [
          _baris('KZ', 'buy', lot: 6000),
          _baris('YP', 'sell', lot: 2500),
        ], investor: 'foreign')!;
        expect(r.beli.single.asing, isTrue);
        expect(r.jual.single.asing, isTrue);
        expect(r.netAsingLot, 3500);
        expect(r.netSemuaLot, isNull);
        expect(r.kualitas.netAsingTerbaca, isTrue);
      },
    );

    test('batch All: net semua terisi, net asing tidak', () {
      final r = BrokerRepositoryLive.susunBatch('BBCA', _batch(), [
        _baris('PD', 'buy', lot: 100),
      ])!;
      expect(r.beli.single.asing, isNull);
      expect(r.netAsingLot, isNull);
      expect(r.kualitas.netAsingTerbaca, isNull);
    });

    test('awal rentang dibaca dari range_start; nilai rupiah ikut', () {
      final r = BrokerRepositoryLive.susunBatch(
        'BBCA',
        {..._batch(rangeEnd: '2026-11-23'), 'range_start': '2026-11-17'},
        [_baris('PD', 'buy')],
      )!;
      expect(r.tanggalMulai, DateTime.utc(2026, 11, 17));
      expect(r.tanggal, DateTime.utc(2026, 11, 23));
      expect(r.beli.single.nilaiIdr, 191400000);
    });

    test(
      'batch tanpa baris yang sah: ringkasan kosong dengan net 0, bukan null',
      () {
        final r = BrokerRepositoryLive.susunBatch(
          'CBRE',
          _batch(nBuy: 0, nSell: 0, summary: const {'buyer': 0, 'seller': 0}),
          const [],
          investor: 'foreign',
          izinkanKosong: true,
        )!;
        expect(r.beli, isEmpty);
        expect(r.jual, isEmpty);
        expect(r.netAsingLot, 0);
        expect(r.kualitas.brokerTerbaca, 0);
      },
    );

    test('tanpa baris atau tanpa range_end: null', () {
      expect(
        BrokerRepositoryLive.susunBatch('BBCA', _batch(), const []),
        isNull,
      );
      expect(
        BrokerRepositoryLive.susunBatch('BBCA', _batch(rangeEnd: null), [
          _baris('PD', 'buy'),
        ]),
        isNull,
      );
    });
  });

  group('BrokerRepositoryLive.susunFlow', () {
    Map<String, dynamic> batch(
      String id,
      String tanggal, {
      String mutu = 'ok',
      Object? summary = const {'buyer': 1, 'seller': 1},
    }) => {'id': id, 'range_end': tanggal, 'quality': mutu, 'summary': summary};
    Map<String, dynamic> baris(
      String id,
      String kode,
      String side, [
      Object? lot = 100,
    ]) => {'batch_id': id, 'broker_code': kode, 'side': side, 'lot': lot};
    List<Map<String, dynamic>> dua(String id) => [
      baris(id, 'AA', 'buy'),
      baris(id, 'BB', 'sell', '40'),
    ];

    test('beli positif, jual negatif, urut tanggal naik', () {
      final h = BrokerRepositoryLive.susunFlow(
        [batch('b2', '2026-11-20'), batch('b1', '2026-11-19')],
        [...dua('b1'), ...dua('b2')],
      );
      expect([for (final x in h) x.tanggal.day], [19, 20]);
      expect(h.last.net, {'AA': 100.0, 'BB': -40.0});
      expect(h.every((x) => x.lengkap), isTrue);
    });

    test('perlu_cek dengan baris lengkap tetap lengkap', () {
      final h = BrokerRepositoryLive.susunFlow([
        batch('b1', '2026-11-20', mutu: 'perlu_cek'),
      ], dua('b1'));
      expect(h.single.lengkap, isTrue);
    });

    test('baris kurang: tidak lengkap, yang terbaca tetap dipakai', () {
      final h = BrokerRepositoryLive.susunFlow([
        batch('b1', '2026-11-20', summary: {'buyer': 5, 'seller': 1}),
      ], dua('b1'));
      expect(h.single.lengkap, isFalse);
      expect(h.single.net, {'AA': 100.0, 'BB': -40.0});
    });

    test('janggal dianggap tidak tertangkap', () {
      final h = BrokerRepositoryLive.susunFlow([
        batch('b1', '2026-11-20', mutu: 'janggal'),
      ], dua('b1'));
      expect((h.single.lengkap, h.single.net.isEmpty), (false, true));
    });

    test('tanpa angka ringkasan: hanya mutu ok yang lengkap', () {
      final h = BrokerRepositoryLive.susunFlow(
        [
          batch('b1', '2026-11-19', summary: null),
          batch('b2', '2026-11-20', mutu: 'perlu_cek', summary: null),
        ],
        [...dua('b1'), ...dua('b2')],
      );
      expect([for (final x in h) x.lengkap], [true, false]);
    });

    test(
      'lot tidak terbaca: hari tidak lengkap, broker itu tidak dikarang',
      () {
        final h = BrokerRepositoryLive.susunFlow(
          [batch('b1', '2026-11-20')],
          [baris('b1', 'AA', 'buy', null), baris('b1', 'BB', 'sell')],
        );
        expect(h.single.lengkap, isFalse);
        expect(h.single.net.containsKey('AA'), isFalse);
      },
    );

    test('satu batch per hari, dipotong ke jumlah hari', () {
      final hasil = BrokerRepositoryLive.batchPerHari([
        batch('baru', '2026-11-20'),
        batch('lama', '2026-11-20'),
        batch('b19', '2026-11-19'),
        batch('b18', '2026-11-18'),
      ], 2);
      expect([for (final b in hasil) b['id']], ['baru', 'b19']);
    });
  });

  group('statusBrokerB', () {
    BrokerRingkasan data(DateTime t) => BrokerRingkasan(
      ticker: 'X',
      tanggal: t,
      beli: const [],
      jual: const [],
    );
    final acuan = DateTime.utc(2026, 11, 20);

    test('kosong tanpa saham ber-B atau tanpa data', () {
      expect(statusBrokerB(const [], acuan).status, FreshnessStatus.kosong);
      expect(
        statusBrokerB([(kode: 'A', data: null)], acuan).status,
        FreshnessStatus.kosong,
      );
    });

    test('sebagian, basi, segar', () {
      expect(
        statusBrokerB([
          (kode: 'A', data: data(acuan)),
          (kode: 'B', data: null),
        ], acuan).status,
        FreshnessStatus.sebagian,
      );
      expect(
        statusBrokerB([
          (kode: 'A', data: data(DateTime.utc(2026, 11, 18))),
        ], acuan).status,
        FreshnessStatus.basi,
      );
      final s = statusBrokerB([(kode: 'A', data: data(acuan))], acuan);
      expect(s.status, FreshnessStatus.segar);
      expect(s.keterangan, startsWith('1 dari 1 saham ber-B'));
      expect(s.keterangan, isNot(contains('perlu cek')));
    });

    test('jumlah perlu cek ikut di keterangan; 0 sungguhan ditulis 0', () {
      final dua = statusBrokerB(
        [(kode: 'A', data: data(acuan))],
        acuan,
        perluCek: 4,
      );
      expect(dua.keterangan, endsWith('· 4 perlu cek'));
      final nol = statusBrokerB(
        [(kode: 'A', data: data(acuan))],
        acuan,
        perluCek: 0,
      );
      expect(nol.keterangan, endsWith('· 0 perlu cek'));
    });
  });

  group('totalPerluCek', () {
    test('menjumlahkan yang terbaca dan melewati yang null', () {
      expect(totalPerluCek([1, null, 2, 0]), 3);
    });

    test('null bila tak satu pun terbaca, bukan 0', () {
      expect(totalPerluCek(const []), isNull);
      expect(totalPerluCek([null, null]), isNull);
    });

    test('semua terbaca nol memberi 0', () {
      expect(totalPerluCek([0, 0]), 0);
    });
  });
}
