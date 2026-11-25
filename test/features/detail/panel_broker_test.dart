import 'package:flutter/material.dart';
import 'package:zystock/core/broker/flow/seri_flow.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/keadaan_broker.dart';
import 'package:zystock/data/models/broker_models.dart';
import 'package:zystock/data/repositories/broker_repository.dart';
import 'package:zystock/data/repositories/broker_repository_contoh.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/features/detail/broker/format_broker.dart';
import 'package:zystock/features/detail/broker/panel_broker_net10.dart';
import 'package:zystock/features/detail/broker/panel_broker_summary.dart';
import 'package:zystock/features/shell/saham_terpilih.dart';
import 'package:zystock/ui/komponen/zy_toggle_group.dart';
import 'package:zystock/ui/tema/zy_colors.dart';

import '../shell/fake_harga.dart';

class _Terpilih extends SahamTerpilihNotifier {
  _Terpilih(this._awal);
  final String _awal;
  @override
  String build() => _awal;
}

/// Latest dari data contoh; rentang lain dan investor Foreign dari data
/// buatan yang meniru batch tangkapan terminal.
class _RepoRentang implements BrokerRepository {
  const _RepoRentang();

  @override
  Future<List<HariFlow>?> seriFlow(String ticker, {int jumlahHari = 15}) =>
      const BrokerRepositoryContoh().seriFlow(ticker, jumlahHari: jumlahHari);

  @override
  Future<BrokerRingkasan?> ringkasan(
    String ticker, {
    DateTime? tanggal,
    String rentang = 'Latest',
    String investor = 'all',
  }) async {
    if (rentang == 'Latest' && investor == 'all') {
      return const BrokerRepositoryContoh().ringkasan(ticker);
    }
    final akhir = DateTime.utc(2026, 11, 23);
    if (investor == 'foreign') {
      // Terminal melaporkan nol transaksi asing: batch ada, tanpa baris.
      return BrokerRingkasan(
        ticker: ticker,
        tanggal: akhir,
        tanggalMulai: DateTime.utc(2026, 11, 17),
        beli: const [],
        jual: const [],
        netAsingLot: 0,
      );
    }
    BrokerRow r(String kode, SisiBroker sisi, double lot, double nilai) =>
        BrokerRow(
          kodeBroker: kode,
          sisi: sisi,
          tanggal: akhir,
          lot: lot,
          nilaiIdr: nilai,
          rataRataHarga: 351,
        );
    return BrokerRingkasan(
      ticker: ticker,
      tanggal: akhir,
      tanggalMulai: DateTime.utc(2026, 11, 17),
      beli: [r('YP', SisiBroker.beli, 372921, 13090000000)],
      jual: [r('XL', SisiBroker.jual, 391184, 725800000)],
      netSemuaLot: -18263,
    );
  }
}

class _RepoGalat implements BrokerRepository {
  @override
  Future<List<HariFlow>?> seriFlow(String ticker, {int jumlahHari = 15}) =>
      Future.error(StateError('putus'));

  @override
  Future<BrokerRingkasan?> ringkasan(
    String ticker, {
    DateTime? tanggal,
    String rentang = 'Latest',
    String investor = 'all',
  }) => Future.error(StateError('putus'));
}

Future<void> _pasang(
  WidgetTester tester, {
  required Widget panel,
  KeadaanBroker keadaan = KeadaanBroker.lengkap,
  String kode = 'BBCA',
  BrokerRepository? repo,
}) async {
  tester.view.physicalSize = const Size(900, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      brokerRepositoryProvider
          .overrideWithValue(repo ?? BrokerRepositoryContoh(keadaan: keadaan)),
      hargaRepositoryProvider.overrideWithValue(const HargaTiruan()),
      watchlistRepositoryProvider.overrideWithValue(WatchlistRepositoryContoh()),
      sahamTerpilihProvider.overrideWith(() => _Terpilih(kode)),
    ],
    child: MaterialApp(
      home: Scaffold(
        body: SizedBox(width: 396, height: 600, child: panel),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

Finder _t(String s) => find.textContaining(s);

void main() {
  group('Broker summary: lima keadaan', () {
    testWidgets('lengkap: 10/10 broker, tag LENGKAP, tabel terisi, net semua',
        (tester) async {
      await _pasang(tester, panel: const PanelBrokerSummary());
      expect(find.text('BROKER SUMMARY'), findsOneWidget);
      expect(_t('LENGKAP'), findsOneWidget);
      expect(find.text('10/10 broker terbaca'), findsOneWidget);
      expect(find.text('Total beli = total jual ✓'), findsOneWidget);
      expect(find.text('Net asing terbaca'), findsOneWidget);
      expect(_t('DATA 17 Nov 2026'), findsOneWidget);
      expect(find.text('Net semua (beli − jual)'), findsOneWidget);
      expect(find.text('YP'), findsNWidgets(2)); // beli dan jual
      expect(find.text('-'), findsNothing);
    });

    testWidgets('sebagian: 7/10 terbaca, baris tak terbaca "-" (bukan 0)',
        (tester) async {
      await _pasang(
        tester,
        panel: const PanelBrokerSummary(),
        keadaan: KeadaanBroker.sebagian,
      );
      expect(_t('SEBAGIAN'), findsOneWidget);
      expect(find.text('7/10 broker terbaca'), findsOneWidget);
      // 3 baris x 3 kolom (nilai, lot, rata²) x 2 sisi tak terbaca.
      expect(find.text('-'), findsNWidgets(18));
      expect(_t('belum terbaca'), findsNothing); // keterangan dihapus
    });

    testWidgets('basi: tag tertinggal N hari bursa dan isi diredupkan',
        (tester) async {
      await _pasang(
        tester,
        panel: const PanelBrokerSummary(),
        keadaan: KeadaanBroker.basi,
      );
      expect(find.text('tertinggal 3 hari bursa'), findsOneWidget);
      expect(_t('BASI'), findsWidgets);
      expect(find.text('Selisih beli–jual 2,1%'), findsOneWidget);
      final redup = tester.widget<Opacity>(find.ancestor(
        of: find.text('YP').first,
        matching: find.byType(Opacity),
      ));
      expect(redup.opacity, lessThan(1));
    });

    testWidgets('kosong: BELUM ADA DATA, kolom "-", koleksi dimulai ulang',
        (tester) async {
      await _pasang(
        tester,
        panel: const PanelBrokerSummary(),
        keadaan: KeadaanBroker.kosong,
      );
      expect(_t('BELUM ADA DATA'), findsOneWidget);
      expect(_t('Koleksi dimulai ulang 18 Nov 2026'), findsOneWidget);
      // 10 baris x (kode, nilai, lot, rata²) x 2 sisi.
      expect(find.text('-'), findsNWidgets(80 + 1));
      expect(find.text('YP'), findsNothing);
    });

    testWidgets('bukan watchlist broker: tampilan SAMA, kolom "-", keterangan',
        (tester) async {
      // BBRI tidak ada di watchlist, jadi bukan watchlist broker.
      await _pasang(tester, panel: const PanelBrokerSummary(), kode: 'BBRI');
      expect(_t('BUKAN WATCHLIST BROKER'), findsOneWidget);
      expect(_t('tidak ada di watchlist broker'), findsOneWidget);
      expect(find.text('Net semua (beli − jual)'), findsOneWidget);
      expect(find.text('Semua broker'), findsOneWidget);
      expect(find.text('-'), findsNWidgets(80 + 1));
      expect(find.text('YP'), findsNothing);
    });

    testWidgets('IHSG: bukan watchlist broker (indeks tidak punya broker)',
        (tester) async {
      await _pasang(tester, panel: const PanelBrokerSummary(), kode: '^JKSE');
      expect(_t('BUKAN WATCHLIST BROKER'), findsOneWidget);
      expect(_t('adalah indeks'), findsOneWidget);
    });

    testWidgets('galat membaca: pesan dan tag GAGAL DIBACA', (tester) async {
      await _pasang(tester, panel: const PanelBrokerSummary(), repo: _RepoGalat());
      expect(find.text('Data broker gagal dibaca'), findsOneWidget);
      expect(find.text('GAGAL DIBACA'), findsOneWidget);
    });
  });

  group('Toggle Semua broker / Asing', () {
    testWidgets('dua tombol dengan keadaan terpilih (setara aria-pressed)',
        (tester) async {
      await _pasang(tester, panel: const PanelBrokerSummary());
      expect(find.text('Semua broker'), findsOneWidget);
      expect(find.text('Asing'), findsOneWidget);
      final grup = tester.widget<ZyToggleGroup<ModeBroker>>(
        find.byType(ZyToggleGroup<ModeBroker>),
      );
      expect(grup.items, hasLength(2));
    });

    testWidgets('mode Asing: hanya broker asing, baris penutup "Net asing"',
        (tester) async {
      await _pasang(tester, panel: const PanelBrokerSummary());
      // Mode Semua: 20 baris (10 per sisi); YP bukan asing.
      expect(find.text('YP'), findsNWidgets(2)); // beli dan jual
      expect(find.text('Net semua (beli − jual)'), findsOneWidget);

      await tester.tap(find.text('Asing'));
      await tester.pumpAndSettle();
      expect(find.text('YP'), findsNothing, reason: 'YP bukan broker asing');
      expect(find.text('KZ'), findsNWidgets(2)); // beli dan jual
      expect(find.text('Net asing'), findsOneWidget);
      expect(find.text('Net semua (beli − jual)'), findsNothing);

      await tester.tap(find.text('Semua broker'));
      await tester.pumpAndSettle();
      expect(find.text('YP'), findsNWidgets(2)); // beli dan jual
      expect(find.text('Net semua (beli − jual)'), findsOneWidget);
    });

    testWidgets('broker asing: kode ungu DAN huruf penanda "A"', (tester) async {
      await _pasang(tester, panel: const PanelBrokerSummary());
      // Lima broker asing di tiap sisi, masing-masing bertanda "A".
      expect(find.text('A'), findsNWidgets(10));
      final kz = tester.widget<Text>(find.text('KZ').first);
      expect(kz.style?.color, ZyColors.ml);
      final yp = tester.widget<Text>(find.text('YP').first);
      expect(yp.style?.color, isNot(ZyColors.ml));
    });

    testWidgets('net ditampilkan dengan ▲ atau ▼ dan tanda', (tester) async {
      await _pasang(tester, panel: const PanelBrokerSummary());
      final teks = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data ?? '')
          .where((s) => s.startsWith('▲ +') || s.startsWith('▼ −') || s.startsWith('◆ '));
      expect(teks, isNotEmpty);
    });
  });

  group('Broker · net 10 hari', () {
    testWidgets('dua grafik: net semua (atas) dan net asing (bawah)',
        (tester) async {
      await _pasang(tester, panel: const PanelBrokerNet10());
      expect(find.text('BROKER · NET 10 HARI'), findsOneWidget);
      expect(find.text('Net semua broker · lot'), findsOneWidget);
      expect(find.text('Net broker asing · lot'), findsOneWidget);
      final atas = tester.getTopLeft(find.text('Net semua broker · lot')).dy;
      final bawah = tester.getTopLeft(find.text('Net broker asing · lot')).dy;
      expect(atas, lessThan(bawah));
      expect(tester.widget<Text>(find.text('Net broker asing · lot')).style?.color,
          ZyColors.ml);
    });

    testWidgets('tanpa tombol (bukan toggle)', (tester) async {
      await _pasang(tester, panel: const PanelBrokerNet10());
      expect(find.byType(ZyToggleGroup<ModeBroker>), findsNothing);
      expect(find.text('Semua broker'), findsNothing);
    });

    testWidgets('lengkap: 10 batang per grafik, tanpa hari hilang',
        (tester) async {
      await _pasang(tester, panel: const PanelBrokerNet10());
      expect(find.byType(Tooltip), findsNWidgets(20));
      final pesan = tester.widgetList<Tooltip>(find.byType(Tooltip)).map((t) => t.message!);
      expect(pesan.any((m) => m.contains('tidak ada data')), isFalse);
      expect(pesan.every((m) => m.contains('▲') || m.contains('▼') || m.contains('◆')),
          isTrue);
    });

    testWidgets('sebagian: satu hari hilang ("bukan net 0"), dua hari belum lengkap',
        (tester) async {
      await _pasang(
        tester,
        panel: const PanelBrokerNet10(),
        keadaan: KeadaanBroker.sebagian,
      );
      final pesan = tester.widgetList<Tooltip>(find.byType(Tooltip)).map((t) => t.message!).toList();
      // Satu hari hilang pada tiap grafik (2 grafik).
      expect(pesan.where((m) => m.contains('tidak ada data, bukan net 0')), hasLength(2));
      expect(pesan.where((m) => m.contains('belum lengkap')), hasLength(4));
    });

    testWidgets('kosong: semua hari "tidak ada data, bukan net 0"', (tester) async {
      await _pasang(
        tester,
        panel: const PanelBrokerNet10(),
        keadaan: KeadaanBroker.kosong,
      );
      final pesan = tester.widgetList<Tooltip>(find.byType(Tooltip)).map((t) => t.message!);
      expect(pesan.length, 20);
      expect(pesan.every((m) => m.contains('tidak ada data, bukan net 0')), isTrue);
      expect(_t('BELUM ADA DATA'), findsOneWidget);
    });

    testWidgets('basi: hari-hari terbaru yang tidak ada datanya digambar hilang',
        (tester) async {
      await _pasang(
        tester,
        panel: const PanelBrokerNet10(),
        keadaan: KeadaanBroker.basi,
      );
      final pesan = tester.widgetList<Tooltip>(find.byType(Tooltip)).map((t) => t.message!).toList();
      expect(pesan.where((m) => m.contains('tidak ada data, bukan net 0')), hasLength(6));
      final redup = tester.widget<Opacity>(find.ancestor(
        of: find.text('Net semua broker · lot'),
        matching: find.byType(Opacity),
      ));
      expect(redup.opacity, lessThan(1));
    });

    testWidgets('bukan watchlist broker: grafik tanpa data dan keterangan',
        (tester) async {
      await _pasang(tester, panel: const PanelBrokerNet10(), kode: 'BBRI');
      expect(_t('BUKAN WATCHLIST BROKER'), findsOneWidget);
      final pesan = tester.widgetList<Tooltip>(find.byType(Tooltip)).map((t) => t.message!);
      expect(pesan.every((m) => m.contains('bukan net 0')), isTrue);
    });

    testWidgets('keterangan batang kosong, garis datar abu, dan ▲ ▼',
        (tester) async {
      await _pasang(tester, panel: const PanelBrokerNet10());
      expect(_t('Batang kosong = hari belum lengkap'), findsOneWidget);
      expect(_t('bukan net 0'), findsWidgets);
    });

    testWidgets('galat membaca: pesan', (tester) async {
      await _pasang(tester, panel: const PanelBrokerNet10(), repo: _RepoGalat());
      expect(find.text('Data broker gagal dibaca'), findsOneWidget);
    });
  });

  group('Broker summary: rentang dan investor dari batch tangkapan', () {
    testWidgets('7D: tabel terisi, nilai Rp tampil, keterangan rentang tanggal',
        (tester) async {
      await _pasang(
        tester,
        panel: const PanelBrokerSummary(),
        repo: const _RepoRentang(),
      );
      await tester.tap(find.text('7D'));
      await tester.pumpAndSettle();
      expect(find.text('YP'), findsOneWidget);
      expect(find.text('XL'), findsOneWidget);
      expect(find.text('13,1B'), findsOneWidget);
      expect(find.text('725,8M'), findsOneWidget);
      expect(find.text('7D · 17 Nov 2026 – 23 Nov 2026'), findsOneWidget);
    });

    testWidgets('Asing tanpa transaksi: tertulis 0, bukan "-"', (tester) async {
      await _pasang(
        tester,
        panel: const PanelBrokerSummary(),
        repo: const _RepoRentang(),
      );
      await tester.tap(find.text('Asing'));
      await tester.pumpAndSettle();
      expect(_t('tidak ada transaksi broker'), findsOneWidget);
      expect(find.text('Net asing'), findsOneWidget);
    });
  });
}
