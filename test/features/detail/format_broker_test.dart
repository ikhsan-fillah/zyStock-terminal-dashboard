import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/keadaan_broker.dart';
import 'package:zystock/data/models/broker_models.dart';
import 'package:zystock/features/detail/broker/format_broker.dart';
import 'package:zystock/features/detail/broker/panel_broker_net10.dart';
import 'package:zystock/ui/komponen/zy_change_text.dart';

BrokerRow _r(String kode, {double? lot = 100, bool? asing}) => BrokerRow(
      kodeBroker: kode,
      sisi: SisiBroker.beli,
      tanggal: DateTime.utc(2026, 11, 17),
      lot: lot,
      asing: asing,
    );

void main() {
  group('lot dan net lot: "-" bukan 0, ▲ ▼ dengan tanda', () {
    test('teksLot', () {
      expect(teksLot(1234), '1.234');
      expect(teksLot(0), '0');
      expect(teksLot(null), '-');
    });

    test('teksRingkas: huruf K/M/B/T ala Stockbit, koma desimal, "-" bukan 0', () {
      expect(teksRingkas(null), '-');
      expect(teksRingkas(0), '0');
      expect(teksRingkas(360), '360');
      expect(teksRingkas(5000), '5K');
      expect(teksRingkas(164400), '164,4K');
      expect(teksRingkas(246500000), '246,5M');
      expect(teksRingkas(1300000000), '1,3B');
      expect(teksRingkas(6000000000), '6B');
      expect(teksRingkas(2919600000000), '2,9T');
      // Membulat ke 1.000 naik satuan, bukan "1.000M".
      expect(teksRingkas(999960000), '1B');
      expect(teksRingkas(-1300000000), '−1,3B');
    });

    test('teksNetLot: ▲ + untuk beli, ▼ − (U+2212) untuk jual, ◆ untuk 0', () {
      expect(teksNetLot(1234), '▲ +1.234');
      expect(teksNetLot(-1234), '▼ −1.234');
      expect(teksNetLot(0), '◆ 0');
      expect(teksNetLot(null), '-');
    });

    test('net yang membulat ke 0 tampil ◆, bukan ▲/▼', () {
      expect(teksNetLot(0.2), '◆ 0');
      expect(teksNetLot(-0.4), '◆ 0');
      expect(arahNet(0.2), ZyArah.nol);
      expect(arahNet(null), ZyArah.kosong);
    });
  });

  group('tag kualitas (tiga cek, USULAN)', () {
    test('kelengkapan', () {
      expect(
        tagKelengkapan(const KualitasBroker(brokerTerbaca: 10, brokerTotal: 10)),
        '10/10 broker terbaca',
      );
      expect(
        tagKelengkapan(const KualitasBroker(brokerTerbaca: 7, brokerTotal: 10)),
        '7/10 broker terbaca',
      );
      expect(tagKelengkapan(const KualitasBroker()), 'Kelengkapan broker: -');
    });

    test('rekonsiliasi: sama, selisih, atau belum bisa dicek', () {
      expect(
        tagRekonsiliasi(const KualitasBroker(selisihBeliJualPersen: 0)),
        'Total beli = total jual ✓',
      );
      expect(
        tagRekonsiliasi(const KualitasBroker(selisihBeliJualPersen: 2.1)),
        'Selisih beli–jual 2,1%',
      );
      expect(
        tagRekonsiliasi(const KualitasBroker()),
        'Total beli = total jual: belum bisa dicek',
      );
    });

    test('net asing terbaca atau belum ada', () {
      expect(tagAsing(const KualitasBroker(netAsingTerbaca: true)), 'Net asing terbaca');
      expect(tagAsing(const KualitasBroker()), 'Net asing belum ada');
      expect(
        tagAsing(const KualitasBroker(netAsingTerbaca: false)),
        'Net asing belum ada',
      );
    });
  });

  group('barisUntukMode: Semua vs Asing', () {
    final baris = [
      _r('YP', asing: false),
      _r('KZ', asing: true),
      _r('XX'), // penanda tidak diketahui
    ];

    test('semua: semua baris', () {
      expect(barisUntukMode(baris, ModeBroker.semua), hasLength(3));
    });

    test('asing: hanya yang asing == true (null tidak dianggap asing)', () {
      expect(
        barisUntukMode(baris, ModeBroker.asing).map((b) => b.kodeBroker),
        ['KZ'],
      );
    });

    test('punyaPenandaAsing', () {
      BrokerRingkasan buat(List<BrokerRow> beli) => BrokerRingkasan(
            ticker: 'BBCA',
            tanggal: DateTime.utc(2026, 11, 17),
            beli: beli,
            jual: const [],
          );
      expect(punyaPenandaAsing(buat([_r('A')])), isFalse);
      expect(punyaPenandaAsing(buat([_r('A', asing: false)])), isTrue);
    });
  });

  group('keteranganBroker per keadaan', () {
    test('kosong: koleksi dimulai ulang 18 Nov 2026', () {
      final t = keteranganBroker(KeadaanBroker.kosong, kode: 'BBCA', brokerCollect: true);
      expect(t, contains('Koleksi dimulai ulang 18 Nov 2026'));
      expect(t, isNot(contains('broker_collect')));
    });

    test('kosong tanpa penanda broker_collect: menyebut keterbatasannya', () {
      final t = keteranganBroker(KeadaanBroker.kosong, kode: 'BBCA');
      expect(t, contains('broker_collect'));
      expect(t, contains('B5'));
    });

    test('bukan watchlist: saham dan indeks berbeda', () {
      expect(
        keteranganBroker(KeadaanBroker.bukanWatchlist, kode: 'BBRI'),
        contains('tidak ada di watchlist broker'),
      );
      expect(
        keteranganBroker(KeadaanBroker.bukanWatchlist, kode: '^JKSE'),
        contains('indeks'),
      );
    });

    test('basi menyebut jumlah hari bursa dan tanggal data', () {
      final t = keteranganBroker(
        KeadaanBroker.basi,
        kode: 'BBCA',
        hariTertinggal: 3,
        tanggalData: DateTime.utc(2026, 11, 12),
      );
      expect(t, contains('3 hari bursa'));
      expect(t, contains('12 Nov 2026'));
    });

    test('lengkap: menegaskan net adalah hasil fungsi Python, bukan hitungan app',
        () {
      expect(
        keteranganBroker(KeadaanBroker.lengkap, kode: 'BBCA', tanggalData: DateTime.utc(2026, 11, 17)),
        contains('tidak menghitung ulang'),
      );
    });
  });

  group('susunTitikNet: hari hilang bukan net 0', () {
    final tanggal = [
      for (var i = 0; i < 12; i++) DateTime.utc(2026, 11, 2 + i),
    ];

    test('hanya 10 hari terakhir dipakai', () {
      expect(susunTitikNet(tanggal, const [], asing: false), hasLength(10));
      expect(susunTitikNet(tanggal, const [], asing: false).first.tanggal,
          tanggal[2]);
    });

    test('tanpa data: semua hilang dengan nilai null', () {
      final t = susunTitikNet(tanggal, const [], asing: false);
      expect(t.every((e) => e.jenis == JenisBatang.hilang), isTrue);
      expect(t.every((e) => e.nilai == null), isTrue);
    });

    test('hari lengkap terisi; tidak lengkap atau nilai null: kosong (outline); '
        'tanpa entri: hilang', () {
      final net = [
        NetHarianBroker(tanggal: tanggal[11], netSemuaLot: 500, netAsingLot: -20),
        NetHarianBroker(
            tanggal: tanggal[10], netSemuaLot: 300, netAsingLot: 10, lengkap: false),
        NetHarianBroker(tanggal: tanggal[9], netSemuaLot: 100),
      ];
      final semua = susunTitikNet(tanggal, net, asing: false);
      expect(semua.last.jenis, JenisBatang.terisi);
      expect(semua.last.nilai, 500);
      expect(semua[8].jenis, JenisBatang.kosong);
      expect(semua[8].nilai, 300, reason: 'nilai sementara tetap ada untuk outline');
      expect(semua[7].jenis, JenisBatang.terisi);
      expect(semua[6].jenis, JenisBatang.hilang);

      final asing = susunTitikNet(tanggal, net, asing: true);
      expect(asing.last.nilai, -20);
      // Hari ke-9 punya net semua tetapi net asing null: outline, bukan 0.
      expect(asing[7].jenis, JenisBatang.kosong);
      expect(asing[7].nilai, isNull);
    });

    test('jam pada tanggal diabaikan saat mencocokkan', () {
      final t = susunTitikNet(
        [DateTime.utc(2026, 11, 17)],
        [NetHarianBroker(tanggal: DateTime.utc(2026, 11, 17, 13), netSemuaLot: 5)],
        asing: false,
      );
      expect(t.single.jenis, JenisBatang.terisi);
    });
  });

  group('teksTitikNet (tooltip dan pembaca layar)', () {
    final tgl = DateTime.utc(2026, 11, 5);

    test('terisi memuat ▲ atau ▼', () {
      expect(teksTitikNet(TitikNet(tgl, 120, JenisBatang.terisi)), '5/11: net ▲ +120 lot');
      expect(teksTitikNet(TitikNet(tgl, -120, JenisBatang.terisi)),
          '5/11: net ▼ −120 lot');
    });

    test('hilang: "tidak ada data, bukan net 0"', () {
      expect(teksTitikNet(TitikNet(tgl, null, JenisBatang.hilang)),
          '5/11: tidak ada data, bukan net 0');
    });

    test('tidak lengkap: belum lengkap, tidak dinyatakan sebagai net 0', () {
      expect(teksTitikNet(TitikNet(tgl, 40, JenisBatang.kosong)),
          '5/11: belum lengkap, sementara ▲ +40 lot');
      expect(teksTitikNet(TitikNet(tgl, null, JenisBatang.kosong)),
          '5/11: belum lengkap, nilai -');
    });
  });
}
