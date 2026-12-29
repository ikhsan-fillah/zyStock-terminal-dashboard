// Halaman Analisa swing, sub tab Analisa (DD74 sampai DD79) terhadap kanvas 07.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:zystock/app.dart';
import 'package:zystock/bersama/jam.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/models/swing_analisa.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/shell/rute.dart';
import 'package:zystock/features/shell/tab_halaman.dart';
import 'package:zystock/features/swing/daftar_saham_swing.dart';
import 'package:zystock/features/swing/data_swing.dart';
import 'package:zystock/features/swing/jurnal/bar_sub_tab_swing.dart';
import 'package:zystock/features/swing/panel_donat_riwayat.dart';
import 'package:zystock/features/swing/panel_hasil_analisa.dart';
import 'package:zystock/features/swing/panel_minta_analisa.dart';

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

Future<void> _buka(
  WidgetTester tester, {
  double lebar = 1440,
  double tinggi = 1170,
  Key? kunciGambar,
  bool panjang = false,
}) async {
  await muatFontAsli(tester);
  tester.view.physicalSize = Size(lebar, tinggi);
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
        sumberJamProvider.overrideWithValue(() => _sekarang),
        if (panjang)
          swingTerbaruProvider('BBCA').overrideWithValue(AsyncData(_panjang())),
      ],
      child: RepaintBoundary(key: kunciGambar, child: const ZyStockApp()),
    ),
  );
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(TabHalaman))).go(rutSwing);
  await tester.pumpAndSettle();
}

/// Analisa dengan argumen dan syarat batal yang sangat panjang.
SwingAnalisa _panjang() {
  final teks = List.filled(60, 'alasan panjang').join(' ');
  return SwingAnalisa(
    id: 'uji-panjang',
    ticker: 'BBCA',
    tanggal: DateTime.utc(2026, 11, 13),
    keyakinan: 3,
    zonaBawah: 2060,
    zonaAtas: 2090,
    sl: 1965,
    tp1: 2200,
    tp2: 2310,
    syaratBatal: teks,
    argumen: [
      for (final s in SumberArgumen.values) ArgumenSwing(s, teks),
    ],
  );
}

/// Panel menurut nama di kotak-uji.json.
Finder _panel(String nama) => switch (nama) {
  'Analisa' => find.byType(BarSubTabSwing),
  'Pilih saham' => find.byType(DaftarSahamSwing),
  'Analisa dengan Claude' => find.byType(PanelAnalisa),
  'Data yang dipakai' => find.byType(PemeriksaanData),
  'Hasil analisa selesai' => find.byType(PanelDonatHasil),
  'Riwayat' => find.byType(PanelRiwayatSwing),
  _ => throw ArgumentError(nama),
};

void main() {
  testWidgets('DD74 letak bilah dan tiga kolom di 1440×1170', (tester) async {
    await _buka(tester);
    var diperiksa = 0;
    for (final k in bacaKotak('07-swing-analisa')) {
      final r = tester.getRect(_panel(k.panel));
      expect(r.left, closeTo(k.kotak.left, 1), reason: '${k.panel} x');
      expect(r.width, closeTo(k.kotak.width, 1), reason: '${k.panel} lebar');
      // Tinggi Data dan Hasil mengikuti isi: app menulis satu baris sumber
      // lebih banyak (Teknikal saham) dan peringatan n kecil.
      if (k.panel == 'Analisa' || k.panel == 'Pilih saham') {
        expect(r.top, closeTo(k.kotak.top, 1), reason: '${k.panel} y');
        expect(r.height, closeTo(k.kotak.height, 1), reason: '${k.panel} t');
      }
      if (k.panel == 'Data yang dipakai') {
        expect(r.top, closeTo(k.kotak.top, 1), reason: 'Data y');
      }
      if (k.panel == 'Riwayat') {
        expect(r.bottom, closeTo(k.kotak.bottom, 1), reason: 'Riwayat bawah');
      }
      diperiksa++;
    }
    expect(diperiksa, 6);
    // Panel tengah mulai di y kanvas dan setidaknya setinggi kolomnya.
    final tengah = tester.getRect(_panel('Analisa dengan Claude'));
    expect(tengah.top, closeTo(182, 1));
    expect(tengah.height, greaterThanOrEqualTo(953));
    expect(tester.takeException(), isNull);
  });

  for (final (lebar, tinggi) in [
    (1080.0, 700.0),
    (1280.0, 768.0),
    (1440.0, 900.0),
    (1920.0, 1080.0),
  ]) {
    testWidgets('DD101 tanpa overflow di ${lebar.toInt()}×${tinggi.toInt()}', (
      tester,
    ) async {
      await _buka(tester, lebar: lebar, tinggi: tinggi);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('DD78 alasan sangat panjang tidak meluap', (tester) async {
    await _buka(tester, lebar: 1080, tinggi: 700, panjang: true);
    expect(find.textContaining('alasan panjang alasan'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('gambar halaman untuk dibandingkan dengan acuan', (tester) async {
    if (Platform.environment['ZY_GAMBAR_DESAIN'] != 'D9') return;
    final kunci = GlobalKey();
    await _buka(tester, kunciGambar: kunci);
    await simpanGambar(
      tester,
      kunci,
      '$_folderHasil/D9/07-swing-analisa.png',
    );
  });
}
