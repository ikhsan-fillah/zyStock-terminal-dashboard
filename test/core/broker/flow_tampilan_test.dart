import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/flow/daftar_popup.dart';
import 'package:zystock/core/broker/flow/seri_flow.dart';
import 'package:zystock/core/broker/flow/status_flow.dart';
import 'package:zystock/core/broker/keadaan_broker.dart';
import 'package:zystock/core/broker/top5_kelompok.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/repositories/broker_repository_contoh.dart';

DateTime _t(int tgl) => DateTime.utc(2026, 11, tgl);

HariFlow _hari(int tgl, [Map<String, double> net = const {}, bool? lengkap]) =>
    HariFlow(tanggal: _t(tgl), lengkap: lengkap ?? net.isNotEmpty, net: net);

const _grup = {'AK': KelompokBroker.big, 'YP': KelompokBroker.ritel};

void main() {
  group('susunSeriFlow', () {
    test('tanggal harga tanpa data broker menjadi hari tidak lengkap', () {
      final s = susunSeriFlow(
        tanggalHarga: [_t(2), _t(3), _t(4)],
        data: [
          _hari(2, {'AK': 5}),
        ],
        grup: _grup,
        jumlah: 15,
      );
      expect(s.hari.map((h) => h.tanggal.day), [2, 3, 4]);
      expect(s.hari.map((h) => h.lengkap), [true, false, false]);
      expect(s.netBroker('AK'), [5, null, null]);
    });

    test('hanya jumlah hari terakhir; jam diabaikan', () {
      final s = susunSeriFlow(
        tanggalHarga: [DateTime(2026, 11, 2, 7), DateTime(2026, 11, 3, 7)],
        data: [
          _hari(3, {'AK': 1}),
        ],
        grup: const {},
        jumlah: 1,
      );
      expect(s.hari.single.tanggal, _t(3));
      expect(s.hari.single.net, {'AK': 1});
    });
  });

  group('status dan keterangan', () {
    SeriBrokerFlow seri(List<HariFlow> h) => SeriBrokerFlow(hari: h);
    const a = {'AK': 1.0};

    test('segar', () {
      final s = seri([_hari(2, a), _hari(3, a)]);
      expect(statusFlow(s), FreshnessStatus.segar);
      expect(keteranganFlow(s), '2 hari · 2 Nov – 3 Nov');
    });

    test('sebagian', () {
      final s = seri([_hari(2, a), _hari(3), _hari(4, a)]);
      expect(statusFlow(s), FreshnessStatus.sebagian);
      expect(keteranganFlow(s), '2 dari 3 hari terambil');
    });

    test('basi: hari terbaru tidak berdata', () {
      final s = seri([_hari(2, a), _hari(3), _hari(4)]);
      expect(statusFlow(s), FreshnessStatus.basi);
      expect(keteranganFlow(s), 'terakhir 2 Nov · 1 dari 3 hari');
    });

    test('hari terbaru tidak lengkap tetapi ada baris: sebagian', () {
      final s = seri([_hari(2, a), _hari(3, a, false)]);
      expect(statusFlow(s), FreshnessStatus.sebagian);
    });

    test('kosong', () {
      final s = seri([_hari(2), _hari(3)]);
      expect(statusFlow(s), FreshnessStatus.kosong);
      expect(keteranganFlow(s), '-');
    });
  });

  group('daftar popup', () {
    final seri = SeriBrokerFlow(
      grup: _grup,
      hari: [
        _hari(2, {'AK': 100, 'YP': -40, 'CC': 10, 'XL': -90, 'ZZ': 0}),
      ],
    );

    test('semua: kelompok, akumulasi, distribusi; net 0 tidak tampil', () {
      final d = daftarPopup(seri);
      expect(d.kelompok.map((b) => b.label), ['Big player', 'Ritel']);
      expect(d.kelompok.map((b) => b.net), [100, -40]);
      expect(d.akumulasi.map((b) => b.label), ['AK', 'CC']);
      expect(d.distribusi.map((b) => b.label), ['XL', 'YP']);
      expect(d.akumulasi.map((b) => b.tag), ['BIG', 'BELUM']);
      expect(d.jumlahBroker, 4);
      expect(d.maksMutlak, 100);
    });

    test('cari kode sebagian tanpa peduli huruf besar', () {
      final d = daftarPopup(seri, cari: 'a');
      expect(d.akumulasi.map((b) => b.label), ['AK']);
      expect(d.kelompok.map((b) => b.label), ['Big player']);
    });

    test('cari nama kelompok hanya mencocokkan baris kelompok', () {
      final d = daftarPopup(seri, cari: 'RITEL');
      expect(d.kelompok.map((b) => b.label), ['Ritel']);
      expect(d.jumlahBroker, 0);
    });

    test('filter Big dan Ritel tanpa bagian Kelompok', () {
      final big = daftarPopup(seri, filter: FilterFlow.big);
      expect(big.kelompok, isEmpty);
      expect(big.akumulasi.map((b) => b.label), ['AK']);
      expect(big.distribusi, isEmpty);
      final ritel = daftarPopup(seri, filter: FilterFlow.ritel);
      expect(ritel.distribusi.map((b) => b.label), ['YP']);
    });

    test('tidak ada yang cocok: kosong', () {
      expect(daftarPopup(seri, cari: 'qq').kosong, isTrue);
    });

    test('Asing belum tersedia', () {
      expect(FilterFlow.asing.tersedia, isFalse);
    });
  });

  group('seriFlow contoh', () {
    Future<List<HariFlow>?> ambil(KeadaanBroker k, [String kode = 'BBCA']) =>
        BrokerRepositoryContoh(keadaan: k).seriFlow(kode);

    test('deterministik per kode dan berbeda antar kode', () async {
      final a = await ambil(KeadaanBroker.lengkap);
      final b = await ambil(KeadaanBroker.lengkap);
      final lain = await ambil(KeadaanBroker.lengkap, 'CUAN');
      expect(a, hasLength(15));
      expect(a!.map((h) => h.net).toList(), b!.map((h) => h.net).toList());
      expect(a.first.net, isNot(lain!.first.net));
    });

    test('sebagian, basi, kosong', () async {
      final sebagian = (await ambil(KeadaanBroker.sebagian))!;
      expect(sebagian, hasLength(14));
      expect(sebagian.where((h) => !h.lengkap), hasLength(1));
      expect(await ambil(KeadaanBroker.basi), hasLength(12));
      expect(await ambil(KeadaanBroker.kosong), isNull);
      expect(await ambil(KeadaanBroker.bukanWatchlist), isNull);
      expect(await ambil(KeadaanBroker.lengkap, 'ZZZZ'), isNull);
    });
  });
}
