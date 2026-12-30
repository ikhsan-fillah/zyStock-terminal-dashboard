// Menulis gambar halaman ke folder hasil. Hanya berjalan bila diminta:
//   ZY_GAMBAR_DESAIN=D1 flutter test test/desain/gambar_desain_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/app.dart';
import 'package:zystock/bersama/data_status.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/core/status/sumber_status.dart';
import 'package:zystock/data/analisa_b/deteksi_claude.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/shell/bar_perintah.dart';
import 'package:zystock/features/shell/bar_status.dart';
import 'package:zystock/features/shell/rute.dart';
import 'package:zystock/features/shell/tab_halaman.dart';
import 'package:zystock/features/utama/data_utama.dart';
import 'package:zystock/ui/tema/zy_theme.dart';

import '../features/shell/fake_harga.dart';
import 'gambar_desain.dart';

class _Terpilih extends SahamTerpilihNotifier {
  @override
  String build() => 'BBCA';
}

void main() {
  final tahap = Platform.environment['ZY_GAMBAR_DESAIN'];

  // Tinggi mengikuti artboard di berkas ukuran.
  for (final (nama, tab, tinggi) in [
    ('ihsg', null, 1882.0),
    ('detail', 'Detail saham', 1774.0),
  ]) {
    testWidgets('gambar $nama', (tester) async {
      await muatFontAsli(tester);
      tester.view.physicalSize = Size(1440, tinggi);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final kunci = GlobalKey();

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
            waktuSekarangProvider.overrideWithValue(
              DateTime.utc(2026, 11, 25, 3),
            ),
            sahamTerpilihProvider.overrideWith(_Terpilih.new),
          ],
          child: RepaintBoundary(key: kunci, child: const ZyStockApp()),
        ),
      );
      await tester.pumpAndSettle();
      if (tab != null) {
        await tester.tap(
          find.descendant(
            of: find.byType(TabHalaman),
            matching: find.text(tab),
          ),
        );
        await tester.pumpAndSettle();
      }

      await simpanGambar(
        tester,
        kunci,
        'docs/2026-12-28/desain-desktop/hasil/$tahap/$nama.png',
      );
    }, skip: tahap == null);
  }

  // Bagian tetap (01-kepala, 03-bar-status) digambar sendiri dengan data yang
  // mirip kanvas.
  final status = <Provider<StatusSumberAsync>, (FreshnessStatus, String)>{
    statusHargaProvider: (FreshnessStatus.segar, '23 Des'),
    statusMlProvider: (FreshnessStatus.segar, '23 Des'),
    statusBrokerProvider: (FreshnessStatus.sebagian, '3 dari 4'),
    statusSumberBeritaProvider: (FreshnessStatus.segar, '23 Des'),
    statusAnalisaProvider: (FreshnessStatus.basi, '27 Nov'),
    statusSwingProvider: (FreshnessStatus.segar, '23 Des'),
  };
  for (final nama in ['kepala', 'bar-status']) {
    testWidgets('gambar $nama', (tester) async {
      await muatFontAsli(tester);
      final kepala = nama == 'kepala';
      tester.view.physicalSize = Size(1440, kepala ? 76 : 28);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final kunci = GlobalKey();
      final fokus = FocusNode();
      addTearDown(fokus.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appConfigProvider.overrideWithValue(
              const AppConfig(
                supabaseUrl: '',
                supabasePublishableKey: '',
                modeMentah: 'live',
              ),
            ),
            tanggalAcuanProvider.overrideWithValue(DateTime.utc(2026, 12, 23)),
            sahamTerpilihProvider.overrideWith(_Terpilih.new),
            deteksiClaudeProvider.overrideWithValue(_Deteksi()),
            for (final MapEntry(key: p, value: (st, ket)) in status.entries)
              p.overrideWithValue(
                AsyncData(SumberStatus(status: st, keterangan: ket)),
              ),
          ],
          child: RepaintBoundary(
            key: kunci,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: buatTemaZy(),
              home: Scaffold(
                body: kepala
                    ? Column(
                        children: [
                          BarPerintah(fokus: fokus),
                          const TabHalaman(lokasi: rutIhsg),
                        ],
                      )
                    : const BarStatus(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await simpanGambar(
        tester,
        kunci,
        'docs/2026-12-28/desain-desktop/hasil/$tahap/$nama.png',
      );
    }, skip: tahap == null);
  }
}

class _Deteksi implements DeteksiClaude {
  @override
  Future<InfoClaude> deteksi({String? pathPengaturan}) async =>
      const InfoClaude(path: r'C:\alat\claude.exe', versi: '2.1.347');
}
