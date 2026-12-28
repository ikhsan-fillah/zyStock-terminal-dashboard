// Sub tab halaman Detail saham (DD67 sampai DD73) terhadap kanvas 06, 06d,
// 06e, 06f, dan 06g.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:zystock/app.dart';
import 'package:zystock/bersama/jam.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/features/detail/layar_detail.dart';
import 'package:zystock/features/detail/tab_detail.dart';
import 'package:zystock/features/shell/rute.dart';
import 'package:zystock/features/shell/tab_halaman.dart';
import 'package:zystock/features/teknikal_saham/tampilan/kartu_kategori.dart';
import 'package:zystock/features/teknikal_saham/tampilan/kartu_ringkas_teknikal.dart';
import 'package:zystock/ui/komponen/zy_panel.dart';

import '../features/shell/fake_harga.dart';
import 'gambar_desain.dart';
import 'kotak_uji.dart';

const String _folderHasil = 'docs/2026-12-28/desain-desktop/hasil';

/// Rabu 23 Des 2026 22.00 WIB.
final DateTime _sekarang = DateTime.utc(2026, 12, 23, 15);

class _Terpilih extends SahamTerpilihNotifier {
  @override
  String build() => 'BBCA';
}

Future<ProviderContainer> _buka(
  WidgetTester tester, {
  double lebar = 1440,
  double tinggi = 2600,
  Key? kunciGambar,
}) async {
  await muatFontAsli(tester);
  tester.view.physicalSize = Size(lebar, tinggi);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final watchlist = WatchlistRepositoryContoh();
  await watchlist.ubahBroker('BBCA', nilai: true);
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
        watchlistRepositoryProvider.overrideWithValue(watchlist),
        sahamTerpilihProvider.overrideWith(_Terpilih.new),
        sumberJamProvider.overrideWithValue(() => _sekarang),
      ],
      child: RepaintBoundary(key: kunciGambar, child: const ZyStockApp()),
    ),
  );
  final wadah = ProviderScope.containerOf(
    tester.element(find.byType(ZyStockApp)),
  );
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(TabHalaman))).go(rutDetail);
  await tester.pumpAndSettle();
  return wadah;
}

/// Panel ZyPanel yang judulnya diawali [judul].
Finder _panel(String judul) => find.byWidgetPredicate(
  (w) => w is ZyPanel && w.judul.startsWith(judul),
);

/// Sama dengan kanvas dikurangi baris "Tanda" milik paket BUY SELL (DD60).
void _sama(WidgetTester tester, Finder f, Rect kanvas, String alasan) {
  final r = tester.getRect(f);
  final acuan = kanvas.translate(0, -tinggiBarisTanda);
  expect(r.left, closeTo(acuan.left, 1), reason: '$alasan x');
  expect(r.top, closeTo(acuan.top, 1), reason: '$alasan y');
  expect(r.width, closeTo(acuan.width, 1), reason: '$alasan lebar');
  expect(r.height, closeTo(acuan.height, 1), reason: '$alasan tinggi');
}

void main() {
  const artboard = {
    TabDetail.broker: ('06-detail-broker', 'Broker'),
    TabDetail.analisa: ('06d-detail-analisa', 'Analisa'),
    TabDetail.fundamental: ('06e-detail-fundamental', 'Fundamental'),
    TabDetail.jenuhBawah: ('06g-detail-jenuh-bawah', '◆ Jenuh bawah'),
  };
  const judul = {
    'Big player vs ritel': 'Big player vs ritel',
    'Broker flow · net kumulatif': 'Broker flow',
    'Broker · net per hari': 'Broker · net per hari',
    'Analisa swing': 'Analisa swing',
    'ML · riwayat prediksi': 'ML · riwayat prediksi',
    'Berita': 'Berita',
    'Fundamental · ringkas': 'Fundamental · ringkas',
    'Profil · ringkas': 'Profil · ringkas',
    'Kondisi sekarang': 'Kondisi sekarang',
    'Syarat': 'Syarat',
    'Riwayat 60 hari bursa': 'Riwayat 60 hari bursa',
  };

  for (final e in artboard.entries) {
    testWidgets('DD67-DD73 letak ${e.value.$1} di 1440', (tester) async {
      final wadah = await _buka(tester);
      wadah.read(tabDetailProvider.notifier).pilih(e.key);
      await tester.pumpAndSettle();
      var diperiksa = 0;
      for (final k in bacaKotak(e.value.$1)) {
        if (k.panel == e.value.$2) {
          _sama(tester, find.byType(BilahTabDetail), k.kotak, 'bilah');
          diperiksa++;
        } else if (judul[k.panel] case final j?) {
          _sama(tester, _panel(j), k.kotak, k.panel);
          diperiksa++;
        }
      }
      expect(diperiksa, greaterThanOrEqualTo(3));
      // Isi muat: panel ringkas Fundamental tidak bergulir.
      if (e.key == TabDetail.fundamental) {
        for (final j in ['Fundamental · ringkas', 'Profil · ringkas']) {
          final gulir = find.descendant(
            of: _panel(j),
            matching: find.byType(SingleChildScrollView),
          );
          final posisi = tester
              .state<ScrollableState>(
                find
                    .descendant(
                      of: gulir.first,
                      matching: find.byType(Scrollable),
                    )
                    .first,
              )
              .position;
          expect(posisi.maxScrollExtent, 0, reason: j);
        }
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('DD72 Teknikal saham: ringkasan 46, kartu 3 kolom 272', (
    tester,
  ) async {
    final wadah = await _buka(tester);
    wadah.read(tabDetailProvider.notifier).pilih(TabDetail.teknikalSaham);
    await tester.pumpAndSettle();
    _sama(
      tester,
      find.byKey(const ValueKey('baris-ringkasan-teknikal')),
      const Rect.fromLTWH(6, 780, 1428, 46),
      'ringkasan',
    );
    final kartu = find.byType(KartuRingkasTeknikal);
    expect(kartu, findsNWidgets(9));
    for (var i = 0; i < 9; i++) {
      _sama(
        tester,
        kartu.at(i),
        Rect.fromLTWH(6 + 478.0 * (i % 3), 832 + 278.0 * (i ~/ 3), 472, 272),
        'kartu $i',
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('DD72 Rincian kartu membuka isi lengkap', (tester) async {
    final wadah = await _buka(tester);
    wadah.read(tabDetailProvider.notifier).pilih(TabDetail.teknikalSaham);
    await tester.pumpAndSettle();
    expect(find.byType(KartuKategori), findsNothing);
    await tester.ensureVisible(find.text('Rincian').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rincian').first);
    await tester.pumpAndSettle();
    expect(find.byType(KartuKategori), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Tutup'));
    await tester.pumpAndSettle();
    expect(find.byType(KartuKategori), findsNothing);
  });

  for (final lebar in [1080.0, 1280.0, 1440.0, 1920.0]) {
    testWidgets('DD101 semua sub tab di ${lebar.toInt()} tanpa overflow', (
      tester,
    ) async {
      final wadah = await _buka(tester, lebar: lebar, tinggi: 900);
      for (final t in TabDetail.values) {
        wadah.read(tabDetailProvider.notifier).pilih(t);
        final asli = FlutterError.onError;
        final galat = <String>[];
        FlutterError.onError = (d) => galat.add(d.toString());
        await tester.pumpAndSettle();
        FlutterError.onError = asli;
        expect(galat, isEmpty, reason: '$t');
      }
    });
  }

  testWidgets('gambar tiap sub tab untuk dibandingkan dengan acuan', (
    tester,
  ) async {
    final minta = Platform.environment['ZY_GAMBAR_DESAIN'];
    if (minta != 'D8') return;
    final kunci = GlobalKey();
    final wadah = await _buka(tester, kunciGambar: kunci, tinggi: 1800);
    const nama = {
      TabDetail.broker: '06-detail-broker',
      TabDetail.analisa: '06d-detail-analisa',
      TabDetail.fundamental: '06e-detail-fundamental',
      TabDetail.teknikalSaham: '06f-detail-teknikal-saham',
      TabDetail.jenuhBawah: '06g-detail-jenuh-bawah',
    };
    for (final e in nama.entries) {
      wadah.read(tabDetailProvider.notifier).pilih(e.key);
      await tester.pumpAndSettle();
      await simpanGambar(tester, kunci, '$_folderHasil/D8/${e.value}.png');
    }
  });
}
