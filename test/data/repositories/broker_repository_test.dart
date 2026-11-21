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

  group('BrokerRepositoryLive.susun', () {
    test('tanpa baris (tabel kosong): null', () {
      expect(BrokerRepositoryLive.susun('BBCA', const []), isNull);
    });

    test('memisah beli dan jual; net TIDAK dihitung di klien', () {
      final r = BrokerRepositoryLive.susun('BBCA', [
        _baris('YP', 'buy', lot: 300),
        _baris('PD', 'buy', lot: 200),
        _baris('CC', 'sell', lot: 100),
      ])!;
      expect(r.beli.map((b) => b.kodeBroker), ['YP', 'PD']);
      expect(r.jual.map((b) => b.kodeBroker), ['CC']);
      expect(r.netSemuaLot, isNull, reason: 'rumus milik fungsi Python Ikhsan');
      expect(r.netAsingLot, isNull);
      expect(r.net10, isEmpty);
      expect(r.kualitas.brokerTerbaca, isNull);
      expect(r.tanggal, DateTime.utc(2026, 11, 17));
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
