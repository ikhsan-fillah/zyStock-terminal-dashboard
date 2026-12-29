// Jurnal dan keadaan analisa laptop (DD80 sampai DD84) terhadap kanvas 07b
// sampai 07g. Claude tidak pernah dijalankan: keadaan alur diisi tiruan.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:zystock/app.dart';
import 'package:zystock/bersama/jam.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/swing/analisa_b/penyebab_gagal.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/arti_label/data_arti_label.dart';
import 'package:zystock/features/shell/rute.dart';
import 'package:zystock/features/shell/tab_halaman.dart';
import 'package:zystock/features/swing/analisa_b/analisa_b_notifier.dart';
import 'package:zystock/features/swing/analisa_b/keadaan_analisa_b.dart';
import 'package:zystock/features/swing/analisa_b/panel_permintaan_hari_ini.dart';
import 'package:zystock/features/swing/analisa_b/panel_yang_terjadi.dart';
import 'package:zystock/features/swing/daftar_saham_swing.dart';
import 'package:zystock/features/swing/jurnal/bar_sub_tab_swing.dart';
import 'package:zystock/features/swing/jurnal/panel_catatan_jurnal.dart';
import 'package:zystock/features/swing/jurnal/panel_kelompok_jurnal.dart';
import 'package:zystock/features/swing/jurnal/panel_ringkasan_jurnal.dart';
import 'package:zystock/features/swing/jurnal/panel_riwayat_jurnal.dart';
import 'package:zystock/features/swing/panel_hasil_analisa.dart';

import '../features/shell/fake_harga.dart';
import 'gambar_desain.dart';
import 'kotak_uji.dart';

const String _folderHasil = 'docs/2026-12-28/desain-desktop/hasil';

/// Rabu 23 Des 2026 22.00 WIB.
final DateTime _sekarang = DateTime.utc(2026, 12, 23, 15);

class _Terpilih extends SahamTerpilihNotifier {
  _Terpilih(this.kode);

  final String kode;

  @override
  String build() => kode;
}

/// Alur analisa yang diam di keadaan [awal].
class _Alur extends AnalisaBNotifier {
  _Alur(this.awal);

  final KeadaanAnalisaB awal;

  @override
  KeadaanAnalisaB build() => awal;
}

Future<ProviderContainer> _buka(
  WidgetTester tester, {
  double lebar = 1440,
  double tinggi = 900,
  Key? kunciGambar,
  String kode = 'BBCA',
  KeadaanAnalisaB? keadaan,
  bool jurnal = false,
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
        sahamTerpilihProvider.overrideWith(() => _Terpilih(kode)),
        sumberJamProvider.overrideWithValue(() => _sekarang),
        if (keadaan != null)
          analisaBProvider.overrideWith(() => _Alur(keadaan)),
      ],
      child: RepaintBoundary(key: kunciGambar, child: const ZyStockApp()),
    ),
  );
  final wadah = ProviderScope.containerOf(
    tester.element(find.byType(ZyStockApp)),
  );
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(TabHalaman))).go(rutSwing);
  await tester.pumpAndSettle();
  if (jurnal) {
    wadah.read(mintaSubTabSwingProvider.notifier).minta(SubTabSwing.jurnal);
    await tester.pumpAndSettle();
  }
  return wadah;
}

const Map<String, KeadaanAnalisaB?> _keadaanLaptop = {
  '07c-swing-laptop-siap': null,
  '07d-swing-laptop-konfirmasi': AnalisaBKonfirmasi(
    'BBCA',
    terpakaiHariIni: 2,
  ),
  '07e-swing-laptop-berjalan': AnalisaBBerjalan(
    ticker: 'BBCA',
    tahap: TahapAnalisaB.analisa,
    detik: 14,
  ),
  '07g-swing-laptop-gagal': AnalisaBGagal(
    ticker: 'BBCA',
    penyebab: PenyebabGagal.waktu,
    rincian: 'uji',
  ),
};

void main() {
  testWidgets('DD83 letak Jurnal di 1440 px', (tester) async {
    await _buka(tester, jurnal: true, tinggi: 1800);
    Finder panel(String nama) => switch (nama) {
      'Jurnal dan evaluasi' => find.byType(BarSubTabSwing),
      '(tanpa judul)' => find.byType(TileRingkasanJurnal),
      'Per arah' => find.byType(PanelPerArah),
      'Per keyakinan Claude' => find.byType(PanelPerKeyakinan),
      'Riwayat analisa' => find.byType(PanelRiwayatJurnal),
      'Yang perlu diingat saat membaca angka ini' => find.byType(
        PanelCatatanJurnal,
      ),
      _ => find.byWidgetPredicate((w) => false),
    };
    // Banner sampel contoh berbeda dari kanvas, jadi y dihitung dari atas
    // baris ringkasan.
    final atas = tester.getRect(panel('(tanpa judul)')).top;
    for (final k in bacaKotak('07b-swing-jurnal')) {
      final f = panel(k.panel);
      if (f.evaluate().isEmpty) continue;
      final r = tester.getRect(f);
      expect(r.left, closeTo(k.kotak.left, 1), reason: '${k.panel} x');
      expect(r.width, closeTo(k.kotak.width, 1), reason: '${k.panel} lebar');
      if (k.panel == 'Per arah' || k.panel == 'Per keyakinan Claude') {
        expect(r.top - atas, closeTo(k.kotak.top - 218, 2), reason: k.panel);
        expect(r.height, closeTo(k.kotak.height, 1), reason: '${k.panel} t');
      }
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('DD47 "Buka penjelasan angka" membuka tab Angka', (tester) async {
    final wadah = await _buka(tester, jurnal: true, tinggi: 1600);
    await tester.tap(find.text('Buka penjelasan angka'));
    await tester.pumpAndSettle();
    expect(wadah.read(artiLabelProvider)?.tab.name, 'angka');
  });

  for (final (lebar, tinggi) in [(1080.0, 700.0), (1920.0, 1080.0)]) {
    testWidgets('DD101 Jurnal tanpa overflow di ${lebar.toInt()}', (
      tester,
    ) async {
      await _buka(tester, jurnal: true, lebar: lebar, tinggi: tinggi);
      expect(tester.takeException(), isNull);
    });
  }

  for (final e in _keadaanLaptop.entries) {
    // Saham tanpa analisa untuk 07c, BBCA untuk keadaan alur.
    final kode = e.value == null ? 'ADRO' : 'BBCA';
    testWidgets('DD81 ${e.key}: kolom laptop', (tester) async {
      await _buka(tester, kode: kode, keadaan: e.value, tinggi: 1800);
      final kanan = tester.getRect(find.byType(PanelPermintaanHariIni));
      final kotak = bacaKotak(
        e.key,
      ).firstWhere((k) => k.panel == 'Permintaan hari ini').kotak;
      expect(kanan.left, closeTo(kotak.left, 1));
      expect(kanan.top, closeTo(kotak.top, 1));
      expect(kanan.width, closeTo(kotak.width, 1));
      expect(find.byType(PanelYangTerjadi), findsOneWidget);
      expect(tester.getRect(find.byType(DaftarSahamSwing)).width, 280);
      expect(tester.getRect(find.byType(PanelAnalisa)).width, closeTo(796, 1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('DD81 ${e.key}: tanpa overflow di 1080', (tester) async {
      await _buka(
        tester,
        kode: kode,
        keadaan: e.value,
        lebar: 1080,
        tinggi: 700,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('gambar Jurnal dan keadaan laptop', (tester) async {
    if (Platform.environment['ZY_GAMBAR_DESAIN'] != 'D10') return;
    var kunci = GlobalKey();
    await _buka(tester, jurnal: true, tinggi: 1300, kunciGambar: kunci);
    await simpanGambar(
      tester,
      kunci,
      '$_folderHasil/D10/07b-swing-jurnal.png',
    );
    for (final e in _keadaanLaptop.entries) {
      await tester.pumpWidget(const SizedBox());
      kunci = GlobalKey();
      await _buka(
        tester,
        kode: e.value == null ? 'ADRO' : 'BBCA',
        keadaan: e.value,
        kunciGambar: kunci,
      );
      await simpanGambar(tester, kunci, '$_folderHasil/D10/${e.key}.png');
    }
  });
}
