import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/top5_kelompok.dart' show KelompokBroker;
import 'package:zystock/core/swing/analisa_b/penyusun_prompt.dart';
import 'package:zystock/data/models/broker_models.dart';
import 'package:zystock/data/models/ml_prediction.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/features/swing/analisa_b/pemetaan_data_analisa_b.dart';

void main() {
  final acuan = DateTime.utc(2026, 12, 14);

  group('petaBarKeBarB', () {
    test('bar tanpa salah satu harga disingkirkan; volume null tetap null', () {
      final hasil = petaBarKeBarB([
        PriceBar(
          ticker: 'BBCA',
          tradeDate: DateTime.utc(2026, 12, 10),
          open: 1,
          high: 2,
          low: 1,
          close: null,
          volume: 100,
        ),
        PriceBar(
          ticker: 'BBCA',
          tradeDate: DateTime.utc(2026, 12, 11),
          open: 5800,
          high: 5900,
          low: 5700,
          close: 5850,
          volume: null,
        ),
        PriceBar(
          ticker: 'BBCA',
          tradeDate: DateTime.utc(2026, 12, 14),
          open: 5800,
          high: 5900,
          low: 5700,
          close: 5850,
          volume: 0,
        ),
      ]);
      expect(hasil, hasLength(2));
      expect(hasil[0].volumeLembar, isNull, reason: 'null bukan 0');
      expect(hasil[1].volumeLembar, 0, reason: '0 adalah nol sungguhan');
      expect(hasil[1].tutup, 5850);
    });
  });

  group('petaMlKePrediksiB', () {
    MlPrediction p(DateTime t, double prob) => MlPrediction(
      ticker: 'BBCA',
      tradeDate: t,
      modelVersion: 'ml-logit-ta-tb10-2026-11-01',
      horizonDays: 10,
      probUp: prob,
      baseRate: 0.2722,
      signal: SinyalMl.netral,
      upperPct: 0.0727,
      lowerPct: 0.0678,
    );

    test('mengambil baris pada tanggal acuan', () {
      final r = petaMlKePrediksiB([
        p(DateTime.utc(2026, 12, 15), 0.9),
        p(acuan, 0.2721),
        p(DateTime.utc(2026, 12, 11), 0.5),
      ], acuan);
      expect(r, isNotNull);
      expect(r!.probUp, 0.2721);
      expect(r.sinyal, 'netral');
      expect(r.horizonHariBursa, 10);
      expect(r.jarakAtas, 0.0727);
    });

    test('tidak ada untuk tanggal acuan: null ("-")', () {
      expect(
        petaMlKePrediksiB([p(DateTime.utc(2026, 12, 11), 0.5)], acuan),
        isNull,
      );
      expect(petaMlKePrediksiB(const [], acuan), isNull);
    });
  });

  group('petaBrokerKeRingkasanB', () {
    BrokerRow baris(String kode, SisiBroker sisi, double? lot) =>
        BrokerRow(kodeBroker: kode, sisi: sisi, tanggal: acuan, lot: lot);

    BrokerRingkasan ringkasan({
      DateTime? tanggal,
      List<BrokerRow> beli = const [],
      List<BrokerRow> jual = const [],
      KualitasBroker kualitas = const KualitasBroker(),
    }) => BrokerRingkasan(
      ticker: 'BBCA',
      tanggal: tanggal ?? acuan,
      tanggalMulai: DateTime.utc(2026, 12, 8),
      beli: beli,
      jual: jual,
      kualitas: kualitas,
    );

    const kelompok = {'CC': KelompokBroker.big, 'YP': KelompokBroker.ritel};

    test(
      'agregasi per kelompok; broker tak dikenal masuk belum diklasifikasi',
      () {
        final r = petaBrokerKeRingkasanB(
          semua: ringkasan(
            beli: [
              baris('CC', SisiBroker.beli, 1000),
              baris('CC', SisiBroker.beli, 500),
              baris('ZZ', SisiBroker.beli, 70),
            ],
            jual: [baris('YP', SisiBroker.jual, 300)],
          ),
          asing: null,
          kelompok: kelompok,
          tanggalAcuan: acuan,
        );
        expect(r, isNotNull);
        expect(r!.semuaInvestor[KelompokBrokerB.bigPlayer]!.netBeliLot, 1500);
        expect(r.semuaInvestor[KelompokBrokerB.bigPlayer]!.netJualLot, 0);
        expect(r.semuaInvestor[KelompokBrokerB.ritel]!.netJualLot, 300);
        expect(
          r.semuaInvestor[KelompokBrokerB.belumDiklasifikasi]!.netBeliLot,
          70,
        );
        expect(r.tanggalMulai, DateTime.utc(2026, 12, 8));
        // Tanpa batch asing: semua angka asing null ("-"), bukan 0.
        for (final n in r.asing.values) {
          expect(n.netBeliLot, isNull);
          expect(n.netJualLot, isNull);
        }
      },
    );

    test('baris asing dihitung terpisah, tidak dobel di total semua', () {
      final r = petaBrokerKeRingkasanB(
        semua: ringkasan(beli: [baris('CC', SisiBroker.beli, 1000)]),
        asing: ringkasan(beli: [baris('CC', SisiBroker.beli, 400)]),
        kelompok: kelompok,
        tanggalAcuan: acuan,
      )!;
      expect(r.semuaInvestor[KelompokBrokerB.bigPlayer]!.netBeliLot, 1000);
      expect(r.asing[KelompokBrokerB.bigPlayer]!.netBeliLot, 400);
      expect(r.asing[KelompokBrokerB.ritel]!.netBeliLot, 0);
    });

    test('batch asing ada tetapi tanpa baris: nol sungguhan', () {
      final r = petaBrokerKeRingkasanB(
        semua: ringkasan(beli: [baris('CC', SisiBroker.beli, 1)]),
        asing: ringkasan(),
        kelompok: kelompok,
        tanggalAcuan: acuan,
      )!;
      expect(r.asing[KelompokBrokerB.bigPlayer]!.netBeliLot, 0);
      expect(r.asing[KelompokBrokerB.bigPlayer]!.netJualLot, 0);
    });

    test('lot null membuat total sisi itu null', () {
      final r = petaBrokerKeRingkasanB(
        semua: ringkasan(
          beli: [
            baris('CC', SisiBroker.beli, null),
            baris('CC', SisiBroker.beli, 10),
          ],
        ),
        asing: null,
        kelompok: kelompok,
        tanggalAcuan: acuan,
      )!;
      expect(r.semuaInvestor[KelompokBrokerB.bigPlayer]!.netBeliLot, isNull);
    });

    test('batch tidak berakhir di tanggal acuan atau tidak ada: null', () {
      expect(
        petaBrokerKeRingkasanB(
          semua: ringkasan(tanggal: DateTime.utc(2026, 12, 11)),
          asing: null,
          kelompok: kelompok,
          tanggalAcuan: acuan,
        ),
        isNull,
      );
      expect(
        petaBrokerKeRingkasanB(
          semua: null,
          asing: ringkasan(),
          kelompok: kelompok,
          tanggalAcuan: acuan,
        ),
        isNull,
      );
    });

    test(
      'batch asing yang tidak berakhir di tanggal acuan dianggap tidak ada',
      () {
        final r = petaBrokerKeRingkasanB(
          semua: ringkasan(beli: [baris('CC', SisiBroker.beli, 5)]),
          asing: ringkasan(tanggal: DateTime.utc(2026, 12, 11)),
          kelompok: kelompok,
          tanggalAcuan: acuan,
        )!;
        expect(r.asing[KelompokBrokerB.bigPlayer]!.netBeliLot, isNull);
      },
    );

    test('kualitas perlu_cek hanya bila broker terbaca kurang dari total', () {
      expect(
        teksKualitasBroker(
          const KualitasBroker(brokerTerbaca: 7, brokerTotal: 10),
        ),
        'perlu_cek',
      );
      expect(
        teksKualitasBroker(
          const KualitasBroker(brokerTerbaca: 10, brokerTotal: 10),
        ),
        isNull,
      );
      expect(teksKualitasBroker(const KualitasBroker()), isNull);
    });
  });
}
