import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/models/backfill_saham.dart';
import 'package:zystock/data/models/freshness_row.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/repositories/backfill_repository.dart';
import 'package:zystock/data/repositories/harga_repository.dart';
import 'package:zystock/data/repositories/harga_repository_contoh.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/utama/chart/chart_harga.dart';
import 'package:zystock/features/utama/panel_chart.dart';
import 'package:zystock/features/watchlist/belum_ada_riwayat.dart';

/// Harga tiruan: kode di [berisi] punya data contoh, sisanya belum punya apa
/// pun. Panggilan `kesegaran` dicatat untuk menghitung muat ulang.
class _Harga implements HargaRepository {
  final berisi = <String>{};
  final panggilan = <String, int>{};

  static const _contoh = HargaRepositoryContoh();

  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) async =>
      berisi.contains(ticker) ? _contoh.bar(ticker, jumlah: jumlah) : [];

  @override
  Future<FreshnessRow?> kesegaran(String ticker) async {
    panggilan.update(ticker, (n) => n + 1, ifAbsent: () => 1);
    return berisi.contains(ticker) ? _contoh.kesegaran(ticker) : null;
  }
}

class _Backfill implements BackfillRepository {
  _Backfill({this.percobaan, this.galat = false});

  final int? percobaan;
  final bool galat;

  @override
  Future<BackfillSaham?> status(String kode) async {
    if (galat) throw StateError('jaringan putus');
    return percobaan == null
        ? null
        : BackfillSaham(ticker: kode, percobaan: percobaan!);
  }
}

class _Terpilih extends SahamTerpilihNotifier {
  _Terpilih(this.kode);

  final String kode;

  @override
  String build() => kode;
}

Future<void> _pasang(
  WidgetTester tester,
  Widget isi, {
  required _Harga harga,
  _Backfill? backfill,
  String terpilih = 'BBRI',
}) async {
  tester.view.physicalSize = const Size(1440, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      appConfigProvider.overrideWithValue(const AppConfig(
        supabaseUrl: '',
        supabasePublishableKey: '',
        modeMentah: 'sample',
      )),
      hargaRepositoryProvider.overrideWithValue(harga),
      backfillRepositoryProvider.overrideWithValue(backfill ?? _Backfill()),
      sahamTerpilihProvider.overrideWith(() => _Terpilih(terpilih)),
    ],
    child: MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(child: SizedBox(width: 756, child: isi)),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

Future<void> _lewat(WidgetTester tester, int detik) async {
  await tester.pump(Duration(seconds: detik));
  await tester.pumpAndSettle();
}

const _salin = 'Salin permintaan backfill';

void main() {
  group('keadaan', () {
    for (final percobaan in [null, 1, 2]) {
      testWidgets('MENUNGGU DATA saat percobaan $percobaan', (tester) async {
        await _pasang(
          tester,
          const BelumAdaRiwayat(kode: 'BBRI'),
          harga: _Harga(),
          backfill: _Backfill(percobaan: percobaan),
        );
        expect(find.text('MENUNGGU DATA'), findsOneWidget);
        expect(
          find.text(
            'Riwayat sedang diambil otomatis, biasanya beberapa menit.',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('KOSONG'), findsOneWidget);
        expect(find.text(_salin), findsNothing);
      });
    }

    testWidgets('TIDAK ADA DATA DI YAHOO: percobaan habis, 0 bar',
        (tester) async {
      await _pasang(
        tester,
        const BelumAdaRiwayat(kode: 'ZZZZ'),
        harga: _Harga(),
        backfill: _Backfill(percobaan: 3),
      );
      expect(find.text('TIDAK ADA DATA DI YAHOO'), findsOneWidget);
      expect(
        find.text('Periksa kodenya. Keluarkan dari watchlist bila salah.'),
        findsOneWidget,
      );
      expect(find.textContaining('KOSONG'), findsOneWidget);
      expect(find.text(_salin), findsOneWidget);
    });

    testWidgets('RIWAYAT PENDEK: percobaan habis, 12 bar', (tester) async {
      await _pasang(
        tester,
        const BelumAdaRiwayat(kode: kodeBaruContoh),
        harga: _Harga()..berisi.add(kodeBaruContoh),
        backfill: _Backfill(percobaan: 3),
      );
      expect(find.text('RIWAYAT PENDEK'), findsOneWidget);
      expect(
        find.text('Saham ini baru punya 12 bar (misalnya IPO baru).'),
        findsOneWidget,
      );
      expect(find.textContaining('SEBAGIAN'), findsOneWidget);
      expect(find.text(_salin), findsOneWidget);
    });

    testWidgets('status backfill gagal dibaca: tidak menebak keadaan',
        (tester) async {
      await _pasang(
        tester,
        const BelumAdaRiwayat(kode: 'BBRI'),
        harga: _Harga(),
        backfill: _Backfill(galat: true),
      );
      expect(find.text('STATUS BACKFILL GAGAL DIBACA'), findsOneWidget);
      expect(find.text('MENUNGGU DATA'), findsNothing);
      expect(find.text(_salin), findsOneWidget);
    });
  });

  group('muat ulang tiap 30 detik', () {
    testWidgets('muat ulang pada detik ke-30, bukan sebelumnya',
        (tester) async {
      final harga = _Harga();
      await _pasang(tester, const BelumAdaRiwayat(kode: 'BBRI'), harga: harga);
      expect(harga.panggilan['BBRI'], 1);
      await _lewat(tester, 25);
      expect(harga.panggilan['BBRI'], 1);
      await _lewat(tester, 5);
      expect(harga.panggilan['BBRI'], 2);
      await _lewat(tester, 30);
      expect(harga.panggilan['BBRI'], 3);
    });

    testWidgets('berhenti saat data masuk', (tester) async {
      final harga = _Harga();
      await _pasang(tester, const BelumAdaRiwayat(kode: 'BBRI'), harga: harga);
      harga.berisi.add('BBRI');
      await _lewat(tester, 30);
      expect(find.text('MENUNGGU DATA'), findsNothing);
      final setelah = harga.panggilan['BBRI'];
      await _lewat(tester, 30);
      await _lewat(tester, 90);
      expect(harga.panggilan['BBRI'], setelah);
    });

    testWidgets('berhenti untuk saham lama saat saham diganti', (tester) async {
      final harga = _Harga();
      await _pasang(tester, const _Berganti(), harga: harga);
      await tester.tap(find.text('ganti'));
      await tester.pumpAndSettle();
      final lama = harga.panggilan['BBRI'];
      await _lewat(tester, 30);
      await _lewat(tester, 30);
      expect(harga.panggilan['BBRI'], lama);
      expect(harga.panggilan['TLKM'], 3);
    });

    testWidgets('berhenti setelah 10 menit', (tester) async {
      final harga = _Harga();
      await _pasang(tester, const BelumAdaRiwayat(kode: 'BBRI'), harga: harga);
      for (var i = 0; i < 20; i++) {
        await _lewat(tester, 30);
      }
      expect(harga.panggilan['BBRI'], 21);
      for (var i = 0; i < 4; i++) {
        await _lewat(tester, 30);
      }
      expect(harga.panggilan['BBRI'], 21);
    });

    testWidgets('timer dibatalkan saat widget dibuang', (tester) async {
      final harga = _Harga();
      await _pasang(tester, const _Berganti(), harga: harga);
      await tester.tap(find.text('buang'));
      await tester.pumpAndSettle();
      final lama = harga.panggilan['BBRI'];
      await _lewat(tester, 90);
      expect(harga.panggilan['BBRI'], lama);
    });

    testWidgets('TIDAK ADA DATA tidak memuat ulang', (tester) async {
      final harga = _Harga();
      await _pasang(
        tester,
        const BelumAdaRiwayat(kode: 'BBRI'),
        harga: harga,
        backfill: _Backfill(percobaan: 3),
      );
      await _lewat(tester, 90);
      expect(harga.panggilan['BBRI'], 1);
    });

    testWidgets('panel chart berpindah ke chart setelah data masuk',
        (tester) async {
      final harga = _Harga();
      await _pasang(tester, const PanelChart(), harga: harga);
      expect(find.text('MENUNGGU DATA'), findsOneWidget);
      harga.berisi.add('BBRI');
      await _lewat(tester, 30);
      expect(find.text('MENUNGGU DATA'), findsNothing);
      expect(find.byType(IsiChart), findsOneWidget);
    });
  });
}

/// Mengganti saham (BBRI ke TLKM) atau membuang widget keadaan.
class _Berganti extends StatefulWidget {
  const _Berganti();

  @override
  State<_Berganti> createState() => _BergantiState();
}

class _BergantiState extends State<_Berganti> {
  String? _kode = 'BBRI';

  @override
  Widget build(BuildContext context) => Column(
        children: [
          TextButton(
            onPressed: () => setState(() => _kode = 'TLKM'),
            child: const Text('ganti'),
          ),
          TextButton(
            onPressed: () => setState(() => _kode = null),
            child: const Text('buang'),
          ),
          if (_kode != null) BelumAdaRiwayat(kode: _kode!),
        ],
      );
}
