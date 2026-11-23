import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/features/utama/layar_utama.dart';
import 'package:zystock/features/shell/router.dart';
import 'package:zystock/features/shell/rute.dart';
import 'package:zystock/app.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/repositories/harga_repository_contoh.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_galat.dart';
import 'package:zystock/data/repositories/watchlist_repository.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/features/utama/panel_watchlist.dart';

import '../shell/fake_harga.dart';

/// Repositori yang menolak penulisan seperti RLS.
class _WatchlistRls extends WatchlistRepositoryContoh {
  @override
  Future<HasilTulisWatchlist> tambah(String kode) =>
      Future.error(const WatchlistGalat('Database menolak penulisan (RLS).'));

  @override
  Future<void> nonaktifkan(String kode) =>
      Future.error(const WatchlistGalat('Database menolak penulisan (RLS).'));
}

Future<void> _buka(WidgetTester tester, {WatchlistRepository? watchlist}) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      appConfigProvider.overrideWithValue(const AppConfig(
        supabaseUrl: '',
        supabasePublishableKey: '',
        modeMentah: 'sample',
      )),
      hargaRepositoryProvider.overrideWithValue(const HargaTiruan()),
      if (watchlist != null)
        watchlistRepositoryProvider.overrideWithValue(watchlist),
    ],
    child: const ZyStockApp(),
  ));
  await tester.pumpAndSettle();
}

Future<void> _bukaForm(WidgetTester tester) async {
  await tester.tap(find.text('+ Tambah'));
  await tester.pumpAndSettle();
}

Future<void> _kirimKode(WidgetTester tester, String kode) async {
  await tester.enterText(_kolom, kode);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
}

Finder get _panel => find.byType(PanelWatchlist);

/// Kolom input kode di panel (bar perintah juga punya TextField).
Finder get _kolom =>
    find.descendant(of: _panel, matching: find.byType(TextField));

void main() {
  // Layar Utama lama tidak lagi dirute di aplikasi (N11); uji ini memasangnya
  // pada `/` lewat kait uji supaya panel-panelnya tetap teruji.
  setUp(() {
    rutAwalUji = rutOrbit;
    layarOrbitUji = () => const LayarUtama();
  });
  tearDown(() {
    rutAwalUji = rutIhsg;
    layarOrbitUji = null;
  });
  group('tambah saham', () {
    testWidgets('tombol + Tambah membuka dan menutup kolom input',
        (tester) async {
      await _buka(tester);
      expect(_kolom, findsNothing);
      await _bukaForm(tester);
      expect(_kolom, findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(_kolom, findsNothing);
    });

    testWidgets('"BCA" ditolak: bukan 4 huruf', (tester) async {
      await _buka(tester);
      await _bukaForm(tester);
      await _kirimKode(tester, 'BCA');
      expect(find.textContaining('Kode IDX harus 4 huruf.'), findsOneWidget);
    });

    testWidgets('kode yang sudah ada ditolak, huruf kecil dinormalkan',
        (tester) async {
      await _buka(tester);
      await _bukaForm(tester);
      await _kirimKode(tester, 'cuan');
      expect(find.textContaining('CUAN sudah ada di watchlist.'),
          findsOneWidget);
    });

    testWidgets('IHSG ditolak: sudah tersemat', (tester) async {
      await _buka(tester);
      await _bukaForm(tester);
      await _kirimKode(tester, 'IHSG');
      expect(find.textContaining('IHSG sudah tersemat'), findsOneWidget);
    });

    testWidgets('"ZZZZ" ditolak: tidak punya data harga', (tester) async {
      await _buka(tester);
      await _bukaForm(tester);
      await _kirimKode(tester, 'ZZZZ');
      expect(
        find.textContaining(
            'ZZZZ belum ada datanya di zyStock (harus ada dari Yahoo).'),
        findsOneWidget,
      );
      // Form tetap terbuka dan daftar tidak berubah.
      expect(_kolom, findsOneWidget);
      expect(find.text('WATCHLIST · 4 SAHAM + IHSG'), findsOneWidget);
    });

    testWidgets('kode valid ber-data: muncul di daftar, dipilih, form menutup',
        (tester) async {
      await _buka(tester);
      await _bukaForm(tester);
      await _kirimKode(tester, 'bbri');
      expect(_kolom, findsNothing);
      expect(find.text('WATCHLIST · 5 SAHAM + IHSG'), findsOneWidget);
      expect(find.descendant(of: _panel, matching: find.text('BBRI')),
          findsOneWidget);
      expect(find.text('CHART · BBRI'), findsOneWidget);
    });

    testWidgets('galat RLS ditampilkan di kolom input, bukan ditelan',
        (tester) async {
      await _buka(tester, watchlist: _WatchlistRls());
      await _bukaForm(tester);
      await _kirimKode(tester, 'BBRI');
      expect(find.textContaining('Database menolak penulisan (RLS).'),
          findsOneWidget);
      expect(find.text('WATCHLIST · 4 SAHAM + IHSG'), findsOneWidget);
    });
  });

  group('nonaktifkan saham', () {
    testWidgets('IHSG terpilih: tidak ada tombol keluarkan', (tester) async {
      await _buka(tester);
      expect(find.textContaining('Keluarkan'), findsNothing);
    });

    testWidgets('konfirmasi satu klik lalu hilang dari daftar', (tester) async {
      await _buka(tester);
      await tester.tap(find.descendant(of: _panel, matching: find.text('CUAN')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keluarkan CUAN'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Keluarkan CUAN dari watchlist?'),
          findsOneWidget);
      await tester.tap(find.text('Ya, keluarkan'));
      await tester.pumpAndSettle();
      expect(find.text('WATCHLIST · 3 SAHAM + IHSG'), findsOneWidget);
      expect(find.descendant(of: _panel, matching: find.text('CUAN')),
          findsNothing);
      // Saham terpilih kembali ke IHSG.
      expect(find.text('CHART · IHSG'), findsOneWidget);
    });

    testWidgets('Batal membatalkan tanpa mengubah daftar', (tester) async {
      await _buka(tester);
      await tester.tap(find.descendant(of: _panel, matching: find.text('CUAN')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keluarkan CUAN'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.text('WATCHLIST · 4 SAHAM + IHSG'), findsOneWidget);
      expect(find.text('Keluarkan CUAN'), findsOneWidget);
    });

    testWidgets('galat RLS ditampilkan dan saham tetap ada', (tester) async {
      await _buka(tester, watchlist: _WatchlistRls());
      await tester.tap(find.descendant(of: _panel, matching: find.text('CUAN')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keluarkan CUAN'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ya, keluarkan'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Database menolak penulisan (RLS).'),
          findsOneWidget);
      expect(find.text('WATCHLIST · 4 SAHAM + IHSG'), findsOneWidget);
    });
  });

  group('saham baru: backfill', () {
    Future<void> tambahBaru(WidgetTester tester) async {
      await _buka(tester);
      await _bukaForm(tester);
      await _kirimKode(tester, kodeBaruContoh);
    }

    testWidgets('baris tampil "backfill" dan "-", bukan angka', (tester) async {
      await tambahBaru(tester);
      expect(find.descendant(of: _panel, matching: find.text('backfill')),
          findsOneWidget);
      // Baris BARU: harga dan ubah "-" (juga bukan 0).
      final baris = find.ancestor(
        of: find.text('backfill'),
        matching: find.byType(Row),
      );
      final teks = tester
          .widgetList<Text>(
              find.descendant(of: baris.first, matching: find.byType(Text)))
          .map((t) => t.data ?? '')
          .toList();
      expect(teks, containsAll(['BARU', 'backfill', '-']));
      expect(teks.any((t) => t.contains('▲') || t.contains('▼')), isFalse);
    });

    testWidgets('chart dan ML menampilkan BELUM ADA RIWAYAT', (tester) async {
      await tambahBaru(tester);
      expect(find.text('BELUM ADA RIWAYAT · BARU'), findsNWidgets(2));
      expect(find.textContaining('BARU baru ditambahkan. Chart dan prediksi ML '
          'belum bisa ditampilkan.'), findsNWidgets(2));
      expect(find.text('Salin permintaan backfill'), findsNWidgets(2));
    });

    testWidgets('tombol menyalin kalimat permintaan ke clipboard',
        (tester) async {
      String? disalin;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            disalin = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));
      await tambahBaru(tester);
      await tester.tap(find.text('Salin permintaan backfill').first);
      await tester.pumpAndSettle();
      expect(
        disalin,
        'Backfill riwayat harga 5 tahun untuk saham BARU di zyStock '
        '(mode ingest, range 5y) lalu pastikan ml_cycle dan prediksi bisa '
        'jalan.',
      );
      expect(find.text('Tersalin ✓'), findsOneWidget);
    });

    testWidgets('saham berriwayat cukup tidak ditandai backfill',
        (tester) async {
      await _buka(tester);
      expect(find.text('backfill'), findsNothing);
      expect(find.textContaining('BELUM ADA RIWAYAT'), findsNothing);
    });
  });

  group('penanda B (Q3)', () {
    testWidgets('kolom belum ada: "Broker -/7", bukan 0/7', (tester) async {
      await _buka(tester);
      expect(find.text('Broker -/7'), findsOneWidget);
      expect(find.text('Broker 0/7'), findsNothing);
    });

    testWidgets('penanda B nonaktif dengan tooltip ke permintaan-skema',
        (tester) async {
      await _buka(tester);
      final tooltip = find.byWidgetPredicate((w) =>
          w is Tooltip &&
          w.message ==
              'Kolom penyimpanan belum ada (lihat docs/permintaan-skema.md)');
      // Empat saham watchlist, tiap baris punya satu penanda nonaktif.
      expect(tooltip, findsNWidgets(4));
    });
  });
}
