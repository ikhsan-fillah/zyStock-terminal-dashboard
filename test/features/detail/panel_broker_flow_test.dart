import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/flow/seri_flow.dart';
import 'package:zystock/core/broker/keadaan_broker.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/models/broker_models.dart';
import 'package:zystock/data/repositories/broker_repository.dart';
import 'package:zystock/data/repositories/broker_repository_contoh.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/detail/broker_flow/chart_broker_flow.dart';
import 'package:zystock/features/detail/broker_flow/data_broker_flow.dart';
import 'package:zystock/features/detail/broker_flow/panel_broker_flow.dart';
import 'package:zystock/features/detail/broker_flow/popup_pilih_broker.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/ui/tema/zy_colors.dart';

import '../shell/fake_harga.dart';

class _Terpilih extends SahamTerpilihNotifier {
  @override
  String build() => 'BBCA';
}

class _Repo implements BrokerRepository {
  const _Repo(this.hasil);

  final Future<List<HariFlow>?> Function() hasil;

  @override
  Future<BrokerRingkasan?> ringkasan(
    String ticker, {
    DateTime? tanggal,
    String rentang = 'Latest',
    String investor = 'all',
  }) async => null;

  @override
  Future<List<HariFlow>?> seriFlow(String ticker, {int jumlahHari = 15}) =>
      hasil();
}

Future<ProviderContainer> _pasang(
  WidgetTester tester, {
  BrokerRepository? repo,
  bool aktif = true,
}) async {
  tester.view.physicalSize = const Size(900, 700);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(
          const AppConfig(
            supabaseUrl: '',
            supabasePublishableKey: '',
            modeMentah: 'sample',
          ),
        ),
        hargaRepositoryProvider.overrideWithValue(const HargaTiruan()),
        sahamTerpilihProvider.overrideWith(_Terpilih.new),
        brokerFlowAktifProvider.overrideWithValue(aktif),
        if (repo != null) brokerRepositoryProvider.overrideWithValue(repo),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: 600, height: 420, child: PanelBrokerFlow()),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(
    tester.element(find.byType(PanelBrokerFlow)),
  );
}

/// Kunci chip yang tampil, urut kiri ke kanan.
List<String> _chip(WidgetTester tester) => [
  for (final w in tester.allWidgets)
    if (w.key case ValueKey<String>(:final value)
        when value.startsWith('chip-'))
      value.substring(5),
];

SceneFlow _scene(WidgetTester tester) =>
    tester.widget<ChartBrokerFlow>(find.byType(ChartBrokerFlow)).scene;

Future<void> _ketuk(WidgetTester tester, Finder f) async {
  await tester.tap(f);
  await tester.pumpAndSettle();
}

final Finder _tambah = find.byKey(const ValueKey('tambah-broker-flow'));

/// Broker contoh yang belum menjadi garis.
List<String> _brokerBelumDipilih(WidgetTester tester) {
  final terpilih = _chip(tester).toSet();
  return [
    for (final k in kodeBrokerContoh)
      if (!terpilih.contains('B:$k')) k,
  ];
}

/// Mencari [kode] di popup lalu mengeklik barisnya.
Future<void> _pilihLewatCari(WidgetTester tester, String kode) async {
  await tester.enterText(find.byType(TextField), kode);
  await tester.pumpAndSettle();
  await _ketuk(tester, find.byKey(ValueKey('baris-B:$kode')));
}

void main() {
  group('panel Broker flow', () {
    testWidgets('bawaan: Big, Ritel, 5 broker, chart 576 x 292', (
      tester,
    ) async {
      await _pasang(tester);
      expect(find.text('Broker flow · net kumulatif'), findsOneWidget);
      expect(find.text('15 hari · 28 Okt – 17 Nov'), findsOneWidget);
      expect(find.textContaining('SEGAR'), findsWidgets);
      final chip = _chip(tester);
      expect(chip, hasLength(7));
      expect(chip.take(2), ['G:big', 'G:rit']);
      expect(
        tester.getSize(find.byType(ChartBrokerFlow)),
        const Size(576, 292),
      );
      final s = _scene(tester);
      expect(s.tanggal, hasLength(15));
      expect(s.kanan, isNotNull);
      expect(s.kanan!.selang, s.kiri.selang);
      expect(s.kiri.tanda, contains(0));
      expect(tester.takeException(), isNull);
    });

    testWidgets('DD15: chip broker bersudut 3', (tester) async {
      await _pasang(tester);
      final chip = tester.widget<Container>(
        find.byKey(ValueKey('chip-${_chip(tester).first}')),
      );
      expect(
        (chip.decoration! as BoxDecoration).borderRadius,
        BorderRadius.circular(3),
      );
    });

    testWidgets('× menghapus garis; semua dihapus: ajakan memilih', (
      tester,
    ) async {
      await _pasang(tester);
      await _ketuk(
        tester,
        find.bySemanticsLabel('Hapus Big dari grafik').first,
      );
      expect(_chip(tester), isNot(contains('G:big')));
      expect(_scene(tester).garis.map((g) => g.nama), isNot(contains('Big')));
      while (_chip(tester).isNotEmpty) {
        await _ketuk(
          tester,
          find.descendant(
            of: find.byKey(ValueKey('chip-${_chip(tester).first}')),
            matching: find.text('×'),
          ),
        );
      }
      expect(find.text('Pilih broker lewat +'), findsOneWidget);
      expect(find.byType(ChartBrokerFlow), findsNothing);
    });

    testWidgets('popup menambah dan menghapus, tetap terbuka; Batal menutup', (
      tester,
    ) async {
      await _pasang(tester);
      await _ketuk(tester, _tambah);
      expect(find.byType(PopupPilihBroker), findsOneWidget);
      final awal = _chip(tester).length;
      // Baris Big player sudah terpilih: klik menghapus, klik lagi menambah.
      await _ketuk(tester, find.byKey(const ValueKey('baris-G:big')));
      expect(_chip(tester), hasLength(awal - 1));
      await _ketuk(tester, find.byKey(const ValueKey('baris-G:big')));
      expect(_chip(tester), hasLength(awal));
      expect(_chip(tester).last, 'G:big');
      expect(find.byType(PopupPilihBroker), findsOneWidget);
      await _ketuk(tester, find.text('Batal'));
      expect(find.byType(PopupPilihBroker), findsNothing);
    });

    testWidgets('Esc menutup popup', (tester) async {
      await _pasang(tester);
      await _ketuk(tester, _tambah);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(PopupPilihBroker), findsNothing);
    });

    testWidgets('penuh di 8: pesan, tidak menambah, warna tidak ganda', (
      tester,
    ) async {
      await _pasang(tester);
      await _ketuk(tester, _tambah);
      await _pilihLewatCari(tester, _brokerBelumDipilih(tester).first);
      expect(_chip(tester), hasLength(8));
      expect(find.byKey(const ValueKey('pesan-flow')), findsNothing);
      await _pilihLewatCari(tester, _brokerBelumDipilih(tester).first);
      expect(_chip(tester), hasLength(8));
      expect(find.text('Maksimal 8 garis. Hapus satu dulu.'), findsOneWidget);
      final warna = _scene(tester).garis.map((g) => g.warna).toList();
      expect(warna.toSet(), hasLength(8));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Atur ulang dan ganti rentang kembali ke bawaan', (
      tester,
    ) async {
      await _pasang(tester);
      final bawaan = _chip(tester);
      await _ketuk(tester, find.bySemanticsLabel('Hapus Big dari grafik'));
      await _ketuk(tester, find.text('Atur ulang'));
      expect(_chip(tester), bawaan);

      await _ketuk(tester, find.bySemanticsLabel('Hapus Big dari grafik'));
      await _ketuk(tester, find.text('7H'));
      expect(_chip(tester), contains('G:big'));
      expect(_scene(tester).tanggal, hasLength(7));
      expect(find.text('7 hari · 9 Nov – 17 Nov'), findsOneWidget);
    });

    testWidgets('mengganti saham mengatur ulang pilihan', (tester) async {
      final wadah = await _pasang(tester);
      await _ketuk(tester, find.bySemanticsLabel('Hapus Big dari grafik'));
      wadah.read(sahamTerpilihProvider.notifier).pilih('CUAN');
      await tester.pumpAndSettle();
      expect(_chip(tester), contains('G:big'));
      wadah.read(sahamTerpilihProvider.notifier).pilih('BBCA');
      await tester.pumpAndSettle();
      expect(_chip(tester), contains('G:big'));
    });

    testWidgets('tombol Harga mematikan candle dan sumbu kanan', (
      tester,
    ) async {
      await _pasang(tester);
      expect(_scene(tester).candle.nonNulls, isNotEmpty);
      await _ketuk(tester, find.text('Harga'));
      expect(_scene(tester).kanan, isNull);
      expect(_scene(tester).candle.nonNulls, isEmpty);
    });

    testWidgets('popup: cari, filter, Asing nonaktif, tanpa hasil', (
      tester,
    ) async {
      await _pasang(tester);
      await _ketuk(tester, _tambah);
      expect(find.text('Kelompok'), findsOneWidget);
      expect(
        find.text('Asing nonaktif: definisi broker asing belum ada.'),
        findsOneWidget,
      );
      await _ketuk(tester, find.text('Asing'));
      expect(find.byKey(const ValueKey('baris-G:big')), findsOneWidget);
      await _ketuk(tester, find.text('Big').last);
      expect(find.byKey(const ValueKey('baris-G:big')), findsNothing);
      await _ketuk(tester, find.text('Semua'));
      await tester.enterText(find.byType(TextField), 'qqq');
      await tester.pumpAndSettle();
      expect(
        find.text('Tidak ada broker yang cocok dengan pencarian.'),
        findsOneWidget,
      );
      expect(find.text('0 broker'), findsOneWidget);
    });

    testWidgets('daftar popup bisa digulir', (tester) async {
      await _pasang(tester);
      await _ketuk(tester, _tambah);
      final daftar = find.byKey(const ValueKey('daftar-broker-flow'));
      final posisi = tester.state<ScrollableState>(
        find.descendant(of: daftar, matching: find.byType(Scrollable)),
      );
      expect(posisi.position.maxScrollExtent, greaterThan(0));
    });
  });

  group('data baru beberapa hari', () {
    testWidgets('chart mulai dari hari berdata pertama', (tester) async {
      final contoh = (await const BrokerRepositoryContoh().seriFlow(
        'BBCA',
        jumlahHari: 15,
      ))!;
      final empat = contoh.sublist(contoh.length - 4);
      await _pasang(tester, repo: _Repo(() async => empat));
      expect(_scene(tester).tanggal, [for (final h in empat) h.tanggal]);
      expect(_scene(tester).garis.first.kumulatif, everyElement(isNotNull));
      // Keterangan tetap menghitung seluruh rentang.
      expect(find.text('4 dari 15 hari terambil'), findsOneWidget);
    });
  });

  group('keadaan panel Broker flow', () {
    Future<void> paksa(WidgetTester tester, KeadaanBroker k) async {
      final wadah = await _pasang(tester);
      wadah.read(keadaanBrokerContohProvider.notifier).paksa(k);
      await tester.pumpAndSettle();
    }

    testWidgets('sebagian: garis putus pada hari yang hilang', (tester) async {
      await paksa(tester, KeadaanBroker.sebagian);
      expect(find.textContaining('SEBAGIAN'), findsWidgets);
      expect(find.text('14 dari 15 hari · 1 tak penuh'), findsOneWidget);
      expect(find.text(catatanBarisTertangkap), findsOneWidget);
      final big = _scene(tester).garis.first;
      expect(big.kumulatif[9], isNull);
      expect(big.kumulatif[12], isNotNull);
      expect(big.kumulatif[13], isNotNull);
      // Hanya hari tanpa data yang diredupkan, bukan hari tak penuh.
      expect(_scene(tester).adaData.where((a) => !a), hasLength(1));
    });

    testWidgets('basi: garis berhenti, candle berlanjut', (tester) async {
      await paksa(tester, KeadaanBroker.basi);
      expect(find.textContaining('BASI'), findsWidgets);
      expect(find.text('terakhir 12 Nov · 12 dari 15 hari'), findsOneWidget);
      expect(_scene(tester).garis.first.kumulatif.last, isNull);
      expect(_scene(tester).candle.last, isNotNull);
    });

    testWidgets('kosong: tanpa kontrol, tanpa chart, tanpa angka', (
      tester,
    ) async {
      await paksa(tester, KeadaanBroker.kosong);
      expect(find.textContaining('KOSONG'), findsWidgets);
      expect(find.byType(ChartBrokerFlow), findsNothing);
      expect(find.text('Atur ulang'), findsNothing);
      expect(
        find.bySemanticsLabel(RegExp('Belum ada data broker untuk BBCA')),
        findsOneWidget,
      );
    });

    testWidgets('bukan watchlist broker', (tester) async {
      await paksa(tester, KeadaanBroker.bukanWatchlist);
      expect(find.textContaining('BUKAN WATCHLIST'), findsWidgets);
      expect(find.byType(ChartBrokerFlow), findsNothing);
    });

    testWidgets('saham di luar watchlist juga bukan watchlist', (tester) async {
      final wadah = await _pasang(tester);
      wadah.read(sahamTerpilihProvider.notifier).pilih('TLKM');
      await tester.pumpAndSettle();
      expect(find.textContaining('BUKAN WATCHLIST'), findsWidgets);
    });

    testWidgets('dimatikan', (tester) async {
      await _pasang(tester, aktif: false);
      expect(find.textContaining('DIMATIKAN'), findsWidgets);
      expect(find.byType(ChartBrokerFlow), findsNothing);
    });

    testWidgets('repositori mengembalikan null: kosong', (tester) async {
      await _pasang(tester, repo: _Repo(() async => null));
      expect(find.textContaining('KOSONG'), findsWidgets);
    });

    testWidgets('galat baca', (tester) async {
      await _pasang(
        tester,
        repo: _Repo(() => Future.error(StateError('putus'))),
      );
      expect(find.textContaining('GAGAL DIBACA'), findsWidgets);
    });
  });

  group('warna Broker flow', () {
    test('palet 8 warna unik, tidak sama dengan naik, turun, Big, Ritel', () {
      expect(ZyColors.flowPalet.toSet(), hasLength(8));
      for (final w in [
        ZyColors.up,
        ZyColors.down,
        ZyColors.flowBig,
        ZyColors.flowRitel,
      ]) {
        expect(ZyColors.flowPalet, isNot(contains(w)));
      }
    });

    test('kontras garis terhadap latar panel minimal 3:1', () {
      final latar = ZyColors.panel.computeLuminance();
      for (final w in [
        ZyColors.flowBig,
        ZyColors.flowRitel,
        ...ZyColors.flowPalet,
      ]) {
        final rasio = (w.computeLuminance() + 0.05) / (latar + 0.05);
        expect(rasio, greaterThanOrEqualTo(3), reason: '$w');
      }
    });
  });
}
