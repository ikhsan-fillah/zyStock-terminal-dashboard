/// H1: panel Big player vs ritel (HB2 sampai HB4) dan urutan bagian Broker
/// (HB1).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/broker/top5_kelompok.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/broker_models.dart';
import 'package:zystock/data/models/watchlist_item.dart';
import 'package:zystock/data/repositories/broker_repository_contoh.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_repository.dart';
import 'package:zystock/features/detail/broker/data_broker.dart';
import 'package:zystock/features/seluler/layar_detail_seluler.dart';
import 'package:zystock/features/seluler/panel_big_ritel_hp.dart';
import 'package:zystock/features/seluler/panel_broker_summary_hp.dart';
import 'package:zystock/features/seluler/panel_flow_hp.dart';
import 'package:zystock/features/seluler/panel_net_harian_hp.dart';
import 'package:zystock/ui/tema_seluler/komponen_seluler.dart';

import 'pasang_seluler.dart';

/// Ringkasan berbeda per rentang dan saham. 3M tidak punya tangkapan.
class _BrokerPerRentang extends BrokerRepositoryContoh {
  const _BrokerPerRentang({this.terbaca, this.gagal});

  /// Rentang yang pembacaannya gagal; null = tidak ada.
  final String? gagal;

  /// Broker terbaca dari 10; null = semua.
  final int? terbaca;

  /// Lot beli BK (big) per rentang untuk BBCA.
  static const lotBig = {'Latest': 1000.0, '7D': 2000.0, '1M': 3000.0};

  @override
  Future<BrokerRingkasan?> ringkasan(
    String ticker, {
    DateTime? tanggal,
    String rentang = 'Latest',
    String investor = 'all',
  }) async {
    if (rentang == gagal) throw Exception('putus');
    final lot = lotBig[rentang];
    if (lot == null) return null;
    final hari = DateTime.utc(2026, 11, 13);
    BrokerRow baris(String kode, double lot, SisiBroker sisi) =>
        BrokerRow(kodeBroker: kode, sisi: sisi, tanggal: hari, lot: lot);
    return BrokerRingkasan(
      ticker: ticker,
      tanggal: hari,
      beli: [baris('BK', ticker == 'BBCA' ? lot : 77, SisiBroker.beli)],
      jual: [baris('YP', 400, SisiBroker.jual)],
      kualitas: KualitasBroker(brokerTerbaca: terbaca ?? 10, brokerTotal: 10),
    );
  }
}

class _WatchlistB implements WatchlistRepository {
  @override
  Future<List<WatchlistItem>> baca({bool hanyaAktif = true}) async => [
    for (final (i, k) in ['BBCA', 'BBRI'].indexed)
      WatchlistItem(id: '$i', ticker: k, isActive: true, brokerCollect: true),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('HP hanya membaca watchlist');

  @override
  Future<void> ubahPilihan(String kode, {required bool nilai}) =>
      throw UnimplementedError();
}

Future<ProviderContainer> _buka(
  WidgetTester tester, {
  Size ukuran = const Size(412, 915),
  double skala = 1,
  int? terbaca,
  String? gagal,
}) async {
  await pasangSeluler(
    tester,
    ukuran: ukuran,
    skalaTeks: skala,
    overrides: [
      watchlistRepositoryProvider.overrideWithValue(_WatchlistB()),
      brokerRepositoryProvider.overrideWithValue(
        _BrokerPerRentang(terbaca: terbaca, gagal: gagal),
      ),
      kelompokBrokerProvider.overrideWith(
        (ref) async => const {
          'BK': KelompokBroker.big,
          'YP': KelompokBroker.ritel,
        },
      ),
    ],
  );
  await tester.tap(tombolTab('Detail'));
  await tester.pumpAndSettle();
  final wadah = ProviderScope.containerOf(
    tester.element(find.byType(LayarDetailSeluler)),
  );
  wadah.read(sahamTerpilihProvider.notifier).pilih('BBCA');
  await tester.pumpAndSettle();
  return wadah;
}

Future<void> _tampilkan(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(
    f,
    200,
    scrollable: find.byType(Scrollable).first,
    // Layar Detail lebih panjang (MT1, MF1).
    maxScrolls: 200,
  );
  await Scrollable.ensureVisible(tester.element(f), alignment: 0.1);
  await tester.pumpAndSettle();
}

final Finder _panel = find.byType(BigVsRitelHp);

Finder _diPanel(Finder f) => find.descendant(of: _panel, matching: f);

Finder _status(FreshnessStatus s) =>
    _diPanel(find.byWidgetPredicate((w) => w is TagStatus && w.status == s));

Future<void> _pilih(WidgetTester tester, String rentang) async {
  final chip = find.bySemanticsLabel('Big vs ritel rentang $rentang');
  // Di tengah layar: bilah ringkas yang menempel menutupi bagian atas.
  await Scrollable.ensureVisible(tester.element(chip), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(chip);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('HB1: Broker flow sebelum Net per hari', (tester) async {
    await _buka(
      tester, // MT1, MF1: panel baru di atasnya, layar uji ditinggikan.
      ukuran: const Size(412, 9000),
    );
    double atas(Type t) => tester.getTopLeft(find.byType(t)).dy;
    final urutan = [
      atas(BrokerSummaryHp),
      atas(KategoriBigRitelHp),
      atas(BigVsRitelHp),
      atas(BrokerFlowHp),
      atas(NetHarianHp),
    ];
    expect(urutan, [...urutan]..sort());
  });

  testWidgets('HB2, HB3: bawaan 1M, tiap rentang punya angkanya sendiri', (
    tester,
  ) async {
    await _buka(tester);
    await _tampilkan(tester, _panel);
    expect(_diPanel(find.text('+3 rb')), findsOneWidget);
    expect(_diPanel(find.text('−400')), findsOneWidget);
    expect(
      _diPanel(find.text('Big player net beli, ritel net jual.')),
      findsOneWidget,
    );
    for (final (rentang, angka) in [('Latest', '+1 rb'), ('7D', '+2 rb')]) {
      await _pilih(tester, rentang);
      expect(_diPanel(find.text(angka)), findsOneWidget, reason: rentang);
      expect(_diPanel(find.text('+3 rb')), findsNothing, reason: rentang);
    }
  });

  testWidgets('HB3: rentang tanpa tangkapan "-", bukan angka rentang lain', (
    tester,
  ) async {
    await _buka(tester);
    await _tampilkan(tester, _panel);
    await _pilih(tester, '3M');
    expect(_diPanel(find.text('Belum ada data 3M.')), findsOneWidget);
    expect(_status(FreshnessStatus.kosong), findsOneWidget);
    // Tiga balok "-" dan enam sel tabel "-".
    expect(_diPanel(find.text('-')), findsNWidgets(9));
    expect(_diPanel(find.text('0')), findsNothing);
    expect(_diPanel(find.textContaining('rb')), findsNothing);
  });

  testWidgets('HB3: tabel menyebut broker penyumbang tiap sisi', (
    tester,
  ) async {
    await _buka(tester);
    await _tampilkan(tester, _panel);
    expect(_diPanel(find.text('Beli')), findsOneWidget);
    expect(_diPanel(find.text('Jual')), findsOneWidget);
    expect(_diPanel(find.text('BK')), findsOneWidget);
    expect(_diPanel(find.text('YP')), findsOneWidget);
    // Belum diklasifikasi tidak punya broker: dua sel "-" dan balok "-".
    expect(_diPanel(find.text('-')), findsNWidgets(5));
    // Angka lot hanya sekali, di balok.
    expect(_diPanel(find.textContaining('3 rb')), findsOneWidget);
  });

  testWidgets('HB4: sebagian memberi tag dan jumlah broker terbaca', (
    tester,
  ) async {
    await _buka(tester, terbaca: 7);
    await _tampilkan(tester, _panel);
    expect(_status(FreshnessStatus.sebagian), findsOneWidget);
    expect(
      _diPanel(
        find.text('Baru 7 dari 10 broker terbaca, angkanya bisa berubah.'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('HB4: lengkap tanpa peringatan', (tester) async {
    await _buka(tester);
    await _tampilkan(tester, _panel);
    expect(_status(FreshnessStatus.segar), findsOneWidget);
    expect(_diPanel(find.textContaining('broker terbaca')), findsNothing);
  });

  testWidgets('HB2: rentang panel ini tidak mengubah Broker summary', (
    tester,
  ) async {
    await _buka(
      tester, // MT1, MF1: panel baru di atasnya, layar uji ditinggikan.
      ukuran: const Size(412, 9000),
    );
    Finder summary(String t) => find.descendant(
      of: find.byType(BrokerSummaryHp),
      matching: find.textContaining(t),
    );
    expect(summary('Latest, data '), findsOneWidget);
    await _pilih(tester, '7D');
    expect(summary('Latest, data '), findsOneWidget);

    // Sebaliknya juga: rentang summary tidak menggeser panel ini.
    await tester.tap(find.bySemanticsLabel('Rentang 3M'));
    await tester.pumpAndSettle();
    expect(_diPanel(find.text('+2 rb')), findsOneWidget);
  });

  testWidgets('ganti saham memakai angka saham itu, rentang tetap', (
    tester,
  ) async {
    final wadah = await _buka(
      tester, // MT1, MF1: panel baru di atasnya, layar uji ditinggikan.
      ukuran: const Size(412, 9000),
    );
    await _pilih(tester, '7D');
    wadah.read(sahamTerpilihProvider.notifier).pilih('BBRI');
    await tester.pumpAndSettle();
    expect(_diPanel(find.text('+77')), findsOneWidget);
    expect(_diPanel(find.text('+2 rb')), findsNothing);
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Big vs ritel rentang 7D'))
          .flagsCollection
          .isSelected
          .toBoolOrNull(),
      isTrue,
    );
  });

  testWidgets('gagal baca: pesan dan Coba lagi, rentang lain tetap bisa', (
    tester,
  ) async {
    await _buka(tester, gagal: '7D');
    await _tampilkan(tester, _panel);
    await _pilih(tester, '7D');
    expect(_diPanel(find.textContaining('Tidak ada koneksi')), findsOneWidget);
    expect(_diPanel(find.text('Coba lagi')), findsOneWidget);
    expect(_diPanel(find.byType(TagStatus)), findsNothing);
    // Angka rentang sebelumnya tidak boleh tertinggal.
    expect(_diPanel(find.textContaining('rb')), findsNothing);
    await _pilih(tester, '1M');
    expect(_diPanel(find.text('+3 rb')), findsOneWidget);
  });

  testWidgets('pembaca layar menyebut arah tiap kelompok', (tester) async {
    await _buka(tester);
    await _tampilkan(tester, _panel);
    expect(
      find.bySemanticsLabel(
        'Big player net beli +3 rb lot. Ritel net jual −400 lot. '
        'Belum diklasifikasi tidak ada data.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('360 px dan teks 200% tanpa overflow, angka tetap utuh', (
    tester,
  ) async {
    for (final skala in const [1.0, 1.3, 2.0]) {
      await _buka(
        tester,
        ukuran: const Size(360, 740),
        skala: skala,
        terbaca: 7,
      );
      await _tampilkan(tester, _panel);
      for (final r in ['1M', '3M']) {
        await _pilih(tester, r);
        expect(tester.takeException(), isNull, reason: '$skala $r');
      }
      await _pilih(tester, '1M');
      expect(_diPanel(find.textContaining('+3 rb')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
