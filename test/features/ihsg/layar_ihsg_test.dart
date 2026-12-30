import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/ui/tema/zy_text.dart';
import 'package:zystock/ui/komponen/zy_panel.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/pemindai/pemindai.dart';
import 'package:zystock/core/pemindai/sinyal.dart';
import 'package:zystock/data/repositories/harian_saham_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/ihsg/layar_ihsg.dart';
import 'package:zystock/features/ihsg/panel_pemindai.dart';
import 'package:zystock/features/ihsg/panel_status_berita_swing.dart';
import 'package:zystock/features/ihsg/panel_teknikal_ihsg.dart';

import '../shell/fake_harga.dart';

Future<void> _buka(
  WidgetTester tester, {
  String mode = 'sample',
  List<Override> tambahan = const [],
}) async {
  tester.view.physicalSize = const Size(1440, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(
          AppConfig(
            supabaseUrl: '',
            supabasePublishableKey: '',
            modeMentah: mode,
          ),
        ),
        ...tambahan,
        hargaRepositoryProvider.overrideWithValue(const HargaTiruan()),
      ],
      child: const MaterialApp(home: Scaffold(body: LayarIhsg())),
    ),
  );
  await tester.pumpAndSettle();
}

class _HarianTetap implements HarianSahamRepository {
  const _HarianTetap(this.baris);

  final List<BarisPemindai> baris;

  @override
  Future<List<BarisPemindai>> semua() async => baris;
}

class _HarianGagal implements HarianSahamRepository {
  const _HarianGagal();

  @override
  Future<List<BarisPemindai>> semua() async => throw StateError('gagal');
}

void main() {
  testWidgets('DD14: judul panel IHSG 31, Pemindai 37 dan 14 px', (
    tester,
  ) async {
    await _buka(tester);
    final panel = tester.widgetList<ZyPanel>(find.byType(ZyPanel)).toList();
    expect(panel.length, greaterThanOrEqualTo(8));
    for (final p in panel) {
      final pemindai = p.judul == 'Pemindai saham';
      expect(p.tinggiJudul, pemindai ? 37 : 31, reason: p.judul);
      expect(
        p.gayaJudul,
        pemindai ? ZyText.judulPanelBesar : ZyText.judulPanel,
        reason: p.judul,
      );
    }
  });

  testWidgets('hero IHSG: chip 1B 3B 6B 1T, 3B terpilih, tanpa S/R dan MACD', (
    tester,
  ) async {
    await _buka(tester);
    for (final c in ['1B', '3B', '6B', '1T']) {
      expect(find.text(c), findsOneWidget, reason: c);
    }
    expect(find.text('S/R'), findsNothing);
    expect(find.text('Fibo'), findsNothing);
    expect(find.text('MACD'), findsNothing);
    for (final t in ['MA20', 'MA50', 'Stoch RSI', 'Vol']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('teks-hari-terlihat')))
          .data,
      '63 hari bursa',
    );
  });

  testWidgets('klik 1T melebarkan ke 250 hari bursa', (tester) async {
    await _buka(tester);
    await tester.tap(find.text('1T'));
    await tester.pumpAndSettle();
    final teks = tester
        .widget<Text>(find.byKey(const ValueKey('teks-hari-terlihat')))
        .data!;
    final n = int.parse(teks.split(' ').first);
    expect(n, greaterThan(126));
  });

  testWidgets('strip: tren, naik tetap turun dari angka harian', (
    tester,
  ) async {
    await _buka(tester);
    expect(find.text('Tren IHSG'), findsOneWidget);
    expect(find.textContaining(RegExp(r'NAIK|TURUN|CAMPURAN')), findsWidgets);
    expect(
      find.textContaining(RegExp(r'jenuh beli|jenuh jual|netral')),
      findsWidgets,
    );
    // DD50. Stoch RSI %K pindah ke panel Teknikal IHSG.
    expect(find.textContaining(RegExp(r'^▲ \d+ naik$')), findsOneWidget);
    expect(find.textContaining(RegExp(r'^\d+ tetap$')), findsOneWidget);
    expect(find.textContaining(RegExp(r'^▼ \d+ turun$')), findsOneWidget);
    expect(find.textContaining('MENUNGGU DATA HARIAN'), findsNothing);
    expect(find.textContaining('▲ '), findsWidgets);
  });

  testWidgets('panel Teknikal IHSG: baris sesuai revisi', (tester) async {
    await _buka(tester);
    // Nama yang sama juga jadi baris di panel Status data.
    expect(
      find.descendant(
        of: find.byType(PanelTeknikalIhsg),
        matching: find.text('Teknikal IHSG'),
      ),
      findsOneWidget,
    );
    for (final l in [
      'Tutup vs MA20',
      'MA20 / MA50',
      'Stoch RSI %K / %D',
      'MACD histogram',
      'ATR 14',
      'Support terdekat (pivot)',
      'Resist terdekat (pivot)',
      'ML IHSG',
    ]) {
      expect(find.text(l), findsOneWidget, reason: l);
    }
  });

  group('N9: Pemindai dan Peta panas', () {
    testWidgets('n dari N di kedua panel; cari dibagi bersama', (tester) async {
      await _buka(tester);
      expect(find.text('13 dari 13'), findsNWidgets(2));
      final kolom = find.byType(TextField).first;
      await tester.enterText(kolom, 'bb');
      await tester.pumpAndSettle();
      // BBCA, BBRI.
      expect(find.text('2 dari 13'), findsNWidgets(2));
      // Peta panas; Kondisi pasar menulis "N saham di zyStock" (DD53).
      expect(find.text('BUKAN SELURUH BEI · 13 SAHAM'), findsOneWidget);
      expect(find.text('13 saham di zyStock'), findsOneWidget);
    });

    testWidgets('klik judul kolom mengurutkan dan klik lagi membalik', (
      tester,
    ) async {
      await _buka(tester);
      double y(String kode) => tester
          .getTopLeft(
            find.descendant(
              of: find.byType(PanelPemindai),
              matching: find.text(kode),
            ),
          )
          .dy;
      final judul = find.bySemanticsLabel(RegExp('Urutkan menurut Kode'));
      await tester.ensureVisible(judul);
      await tester.pumpAndSettle();
      await tester.tap(judul);
      await tester.pumpAndSettle();
      expect(y('AALI'), lessThan(y('ADRO')));
      await tester.tap(judul);
      await tester.pumpAndSettle();
      expect(y('UNVR'), lessThan(y('TLKM')));
    });

    testWidgets('klik ubin menampilkan ringkasan dan tautan ke Detail', (
      tester,
    ) async {
      await _buka(tester);
      final ubin = find.bySemanticsLabel(RegExp('^TLKM, ubah'));
      await tester.ensureVisible(ubin);
      await tester.pumpAndSettle();
      await tester.tap(ubin);
      await tester.pumpAndSettle();
      // DD58. Kartu saham di bawah peta.
      expect(find.text('Buka Detail saham'), findsOneWidget);
      expect(find.textContaining(RegExp('di (atas|bawah) MA20')), findsWidgets);
    });

    testWidgets(
      'kolom Sinyal: judul bisa diurutkan, sel berisi arah, kata, skor',
      (tester) async {
        await _buka(tester);
        final judul = find.bySemanticsLabel(RegExp('Urutkan menurut Sinyal'));
        await tester.ensureVisible(judul);
        await tester.pumpAndSettle();
        expect(judul, findsOneWidget);
        final sel = find.descendant(
          of: find.byType(PanelPemindai),
          matching: find.bySemanticsLabel(RegExp(r'^Sinyal [↗→↘] ')),
        );
        expect(sel, findsWidgets);
        await tester.tap(judul);
        await tester.pumpAndSettle();
        // Klik pertama: menurun, jadi sinyal tertinggi paling atas.
        expect(
          find.bySemanticsLabel(RegExp('Urutkan menurut Sinyal, menurun')),
          findsOneWidget,
        );
      },
    );

    testWidgets('Sinyal belum ada ditulis "-", bukan 0/0', (tester) async {
      await _buka(
        tester,
        tambahan: [
          harianSahamRepositoryProvider.overrideWithValue(
            const _HarianTetap([
              BarisPemindai(kode: 'AAAA', ubahPct: 1),
              BarisPemindai(
                kode: 'BBBB',
                ubahPct: 2,
                sinyal: SinyalSaham(
                  label: LabelSinyal.turun,
                  skor: -4,
                  maks: 7,
                ),
              ),
            ]),
          ),
        ],
      );
      await tester.ensureVisible(
        find.bySemanticsLabel(RegExp('Urutkan menurut Sinyal')),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(PanelPemindai),
          matching: find.bySemanticsLabel(RegExp(r'^Sinyal ↘ TURUN −4/7')),
        ),
        findsOneWidget,
      );
      expect(find.text('0/0'), findsNothing);
    });

    testWidgets('daftar harian gagal dibaca: panel gagal, tidak crash', (
      tester,
    ) async {
      await _buka(
        tester,
        mode: 'live',
        tambahan: [
          harianSahamRepositoryProvider.overrideWithValue(const _HarianGagal()),
        ],
      );
      expect(find.text('Pemindai gagal dibaca'), findsOneWidget);
      expect(find.text('Peta panas gagal dibaca'), findsOneWidget);
    });

    testWidgets('live tanpa angka harian server: keadaan kosong, bukan 0', (
      tester,
    ) async {
      await _buka(
        tester,
        mode: 'live',
        // View v_orbit_harian belum ada: repositori live membacanya sebagai
        // daftar kosong (lihat harian_saham_live_test.dart).
        tambahan: [
          harianSahamRepositoryProvider.overrideWithValue(
            const _HarianTetap([]),
          ),
        ],
      );
      expect(find.text('Belum ada angka harian'), findsNWidgets(2));
      expect(find.text(pesanBelumAdaAngkaHarian), findsNWidgets(2));
    });
  });

  group('N10: kondisi pasar, global, status, berita, swing', () {
    testWidgets('sample: semua panel baru tampil', (tester) async {
      await _buka(tester);
      for (final j in [
        'Kondisi pasar',
        'Pasar global dan kurs',
        'Status data',
        'Berita pasar',
      ]) {
        expect(find.text(j), findsOneWidget, reason: j);
      }
      // Status data juga punya baris bernama sama.
      expect(
        find.descendant(
          of: find.byType(PanelSwingMlIhsg),
          matching: find.text('Analisa swing'),
        ),
        findsOneWidget,
      );
      expect(find.text('Naik terbesar'), findsOneWidget);
      expect(find.text('Di atas MA20'), findsOneWidget);
      expect(find.text('belum ada model aktif'), findsWidgets);
    });

    testWidgets('live: kondisi pasar kosong, bukan 0', (tester) async {
      await _buka(
        tester,
        mode: 'live',
        // View v_orbit_harian belum ada: repositori live membacanya sebagai
        // daftar kosong (lihat harian_saham_live_test.dart).
        tambahan: [
          harianSahamRepositoryProvider.overrideWithValue(
            const _HarianTetap([]),
          ),
        ],
      );
      expect(find.text('Kondisi pasar menunggu data harian'), findsOneWidget);
      expect(find.text('Naik terbesar'), findsNothing);
      expect(find.text('Broker summary'), findsOneWidget);
      // Status data, dan baris ML IHSG di Teknikal IHSG (DD54).
      expect(
        find.descendant(
          of: find.byType(PanelTeknikalIhsg),
          matching: find.text('gagal dibaca'),
        ),
        findsOneWidget,
      );
      expect(find.text('gagal dibaca'), findsNWidgets(2));
    });
  });
}
