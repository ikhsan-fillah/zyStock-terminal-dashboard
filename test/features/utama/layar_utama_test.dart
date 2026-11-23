import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/features/shell/router.dart';
import 'package:zystock/features/shell/rute.dart';
import 'package:zystock/app.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/berita/layar_berita.dart';
import 'package:zystock/features/detail/layar_detail.dart';
import 'package:zystock/features/swing/layar_swing.dart';
import 'package:zystock/features/shell/bar_status.dart';
import 'package:zystock/features/utama/chart/chart_harga.dart';
import 'package:zystock/features/utama/layar_utama.dart';
import 'package:zystock/features/utama/panel_chart.dart';
import 'package:zystock/features/utama/panel_watchlist.dart';
import 'package:zystock/features/utama/tabel_pemindai.dart';
import 'package:zystock/features/utama/teknikal/panel_teknikal.dart';
import 'package:zystock/ui/komponen/zy_panel.dart';

import '../shell/fake_harga.dart';

Future<void> _buka(WidgetTester tester, {Size ukuran = const Size(1440, 900)}) async {
  tester.view.physicalSize = ukuran;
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
    ],
    child: const ZyStockApp(),
  ));
  await tester.pumpAndSettle();
}

Size _ukuranPanel(WidgetTester tester, String judulKapital) => tester.getSize(
      find.ancestor(
        of: find.text(judulKapital),
        matching: find.byType(ZyPanel),
      ),
    );

Future<void> _ketik(WidgetTester tester, String teks) async {
  await tester.enterText(find.byType(TextField).first, teks);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
}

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
  group('dibuka pada IHSG', () {
    testWidgets('judul harga IHSG: kode, harga 2 desimal, ▲▼ perubahan, EOD',
        (tester) async {
      await _buka(tester);
      expect(find.text('CHART · IHSG'), findsOneWidget);
      expect(find.byType(JudulHarga), findsOneWidget);
      // Harga IHSG memakai 2 desimal (koma desimal Indonesia).
      final judul = find.byType(JudulHarga);
      final teks = tester
          .widgetList<Text>(find.descendant(of: judul, matching: find.byType(Text)))
          .map((t) => t.data ?? '')
          .toList();
      expect(teks.any((t) => RegExp(r'^\d{1,2}\.\d{3},\d{2}$').hasMatch(t)),
          isTrue,
          reason: 'harga tutup IHSG 2 desimal: $teks');
      expect(teks.any((t) => t.startsWith('▲') || t.startsWith('▼') || t.startsWith('◆')),
          isTrue,
          reason: 'arah perubahan: $teks');
      expect(teks.any((t) => t.contains('EOD') && t.contains('17 Nov 2026')),
          isTrue);
      expect(teks.any((t) => t.contains('HARGA SEGAR')), isTrue,
          reason: 'tag kesegaran harga: $teks');
    });

    testWidgets('chart IHSG tampil di panel: toolbar rentang, legenda, bukan placeholder',
        (tester) async {
      await _buka(tester);
      expect(find.byType(ChartHarga), findsOneWidget);
      expect(find.byType(IsiChart), findsOneWidget);
      expect(find.textContaining('belum dibuat'), findsNothing);
      for (final t in ['60H', '90H', '120H', '1Y']) {
        expect(find.descendant(of: find.byType(PanelChart), matching: find.text(t)),
            findsOneWidget,
            reason: t);
      }
      expect(
        find.descendant(
            of: find.byType(PanelChart), matching: find.textContaining('Stoch RSI 14')),
        findsOneWidget,
      );
    });

    testWidgets('memilih saham lain memuat chart saham itu', (tester) async {
      await _buka(tester);
      await tester.tap(find.byType(BarisSaham).at(2));
      await tester.pumpAndSettle();
      expect(find.text('CHART · CUAN'), findsOneWidget);
      expect(find.byType(IsiChart), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('volume IHSG ditulis lot, bukan lembar', (tester) async {
      await _buka(tester);
      final teks = tester
          .widgetList<Text>(find.descendant(
              of: find.byType(JudulHarga), matching: find.byType(Text)))
          .map((t) => t.data ?? '');
      expect(teks.any((t) => t.contains('Vol ') && t.contains(' lot')), isTrue);
    });
  });

  group('watchlist: IHSG selalu baris pertama dan bukan bagian watchlist', () {
    testWidgets('urutan: IHSG lalu empat saham', (tester) async {
      await _buka(tester);
      final kode = tester
          .widgetList<BarisSaham>(find.byType(BarisSaham))
          .map((b) => b.kode)
          .toList();
      expect(kode, ['^JKSE', 'BBCA', 'CUAN', 'DOOH', 'MMIX']);
    });

    testWidgets('header menghitung 4 saham + IHSG (IHSG tidak dihitung)',
        (tester) async {
      await _buka(tester);
      expect(find.text('WATCHLIST · 4 SAHAM + IHSG'), findsOneWidget);
    });

    testWidgets('tabel pemindai hanya memuat saham watchlist, tanpa IHSG',
        (tester) async {
      await _buka(tester);
      final kode = tester
          .widgetList<BarisPemindai>(find.byType(BarisPemindai))
          .map((b) => b.kode)
          .toList();
      expect(kode, ['BBCA', 'CUAN', 'DOOH', 'MMIX']);
      expect(kode, isNot(contains('^JKSE')));
    });

    testWidgets('kolom header watchlist: Kode, 20 hari, Tutup, Ubah, B',
        (tester) async {
      await _buka(tester);
      for (final h in ['Kode', '20 hari', 'Tutup', 'Ubah']) {
        expect(find.descendant(of: find.byType(PanelWatchlist), matching: find.text(h)),
            findsOneWidget,
            reason: h);
      }
      // "B": satu di header + satu penanda nonaktif di tiap dari empat saham.
      expect(
          find.descendant(of: find.byType(PanelWatchlist), matching: find.text('B')),
          findsNWidgets(5));
    });

    testWidgets('penanda B nonaktif ("Broker -/7") dan tombol Tambah hidup (P7)',
        (tester) async {
      await _buka(tester);
      expect(find.text('Broker -/7'), findsOneWidget);
      expect(find.text('+ Tambah'), findsOneWidget);
      await tester.tap(find.text('+ Tambah'));
      await tester.pumpAndSettle();
      expect(find.text('Kode saham (4 huruf)'), findsOneWidget);
    });
  });

  group('memilih saham mengubah semua panel', () {
    testWidgets('mengetuk BBCA di watchlist', (tester) async {
      await _buka(tester);
      await tester.tap(find.byType(BarisSaham).at(1));
      await tester.pumpAndSettle();

      expect(find.text('CHART · BBCA'), findsOneWidget);
      expect(find.text('CHART · IHSG'), findsNothing);
      // Panel swing ringkas: judul tetap, kode ada di header (P12). BBCA
      // punya analisa contoh; saham tanpa analisa ditulis "Belum ada analisa".
      expect(find.text('ANALISA SWING · CLAUDE'), findsOneWidget);
      expect(find.textContaining('Analisa per '), findsOneWidget);
      expect(find.text('ML · BBCA'.toUpperCase()), findsOneWidget);
      expect(find.textContaining('vs base'), findsOneWidget);
      // Harga BBCA bilangan bulat (bukan 2 desimal).
      final teks = tester
          .widgetList<Text>(find.descendant(
              of: find.byType(JudulHarga), matching: find.byType(Text)))
          .map((t) => t.data ?? '')
          .toList();
      expect(teks.first, 'BBCA');
      expect(teks.any((t) => RegExp(r'^\d{1,3}(\.\d{3})*$').hasMatch(t)), isTrue,
          reason: '$teks');
    });

    testWidgets('mengetuk baris pemindai juga mengganti saham terpilih',
        (tester) async {
      await _buka(tester);
      await tester.ensureVisible(find.byType(BarisPemindai).at(1));
      await tester.tap(find.byType(BarisPemindai).at(1));
      await tester.pumpAndSettle();
      expect(find.text('CHART · CUAN'), findsOneWidget);
    });

    testWidgets('mengetuk IHSG kembali ke IHSG', (tester) async {
      await _buka(tester);
      await tester.tap(find.byType(BarisSaham).at(2));
      await tester.pumpAndSettle();
      expect(find.text('CHART · CUAN'), findsOneWidget);
      await tester.tap(find.byType(BarisSaham).first);
      await tester.pumpAndSettle();
      expect(find.text('CHART · IHSG'), findsOneWidget);
    });
  });

  group('panel yang belum diisi jujur: status kosong dengan alasan', () {
    testWidgets('berita: mode sample berisi berita contoh, bukan placeholder',
        (tester) async {
      await _buka(tester);
      expect(find.text('FASE BERIKUTNYA'), findsNothing);
      expect(find.text('JUDUL CONTOH'), findsOneWidget);
      expect(find.text('Lihat semua →'), findsOneWidget);
    });

    testWidgets('panel ML IHSG jujur "-"; panel teknikal sudah berisi angka nyata',
        (tester) async {
      await _buka(tester);
      expect(find.text('Belum ada model IHSG yang lolos gate'), findsOneWidget);
      expect(find.text('Ringkasan teknikal IHSG belum tersedia'), findsNothing);
      expect(find.byType(BarisTeknikal), findsNWidgets(7));
    });
  });

  group('tata letak PUTUSAN (1440x900)', () {
    testWidgets('baris 1 tinggi 580: watchlist 290 | chart fleksibel | swing 370',
        (tester) async {
      await _buka(tester);
      final wl = tester.getSize(find.byType(PanelWatchlist));
      expect(wl, const Size(290, 580));
      final swing = _ukuranPanel(tester, 'ANALISA SWING · CLAUDE');
      expect(swing, const Size(370, 580));
      final chart = _ukuranPanel(tester, 'CHART · IHSG');
      expect(chart.height, 580);
      // 1440 - 12 (padding) - 290 - 370 - 12 (jarak) = 756
      expect(chart.width, 756);
    });

    testWidgets('baris 2 tinggi 340: teknikal 290 | ML 560 | berita fleksibel',
        (tester) async {
      await _buka(tester);
      final teknikal = _ukuranPanel(tester, 'RINGKASAN TEKNIKAL · IHSG');
      final ml = _ukuranPanel(tester, 'ML · IHSG');
      final berita = _ukuranPanel(tester, 'BERITA · IHSG');
      expect(teknikal, const Size(290, 340));
      expect(ml, const Size(560, 340));
      expect(berita.height, 340);
      expect(berita.width, 1440 - 12 - 290 - 560 - 12);
    });
  });

  group('tanpa overflow', () {
    for (final ukuran in const [Size(1440, 900), Size(1100, 700), Size(1280, 720)]) {
      testWidgets('Utama di ${ukuran.width.toInt()}x${ukuran.height.toInt()}',
          (tester) async {
        await _buka(tester, ukuran: ukuran);
        expect(tester.takeException(), isNull);
        // Gulir ke dasar supaya baris 3 ikut diukur.
        await tester.drag(find.byType(LayarUtama), const Offset(0, -2000));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(TabelPemindai), findsOneWidget);
      });
    }

    testWidgets('jendela minimum 1100x700 (area klien ~1084x661): muat tanpa gulir',
        (tester) async {
      await _buka(tester, ukuran: const Size(1084, 661));
      expect(tester.takeException(), isNull);
      expect(
        find.byWidgetPredicate((w) =>
            w is SingleChildScrollView && w.scrollDirection == Axis.horizontal),
        findsNothing,
      );
      await tester.drag(find.byType(LayarUtama), const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('lebar di bawah batas minimum: area digulir horizontal, bukan overflow',
        (tester) async {
      await _buka(tester, ukuran: const Size(900, 700));
      expect(tester.takeException(), isNull);
      expect(
        find.byWidgetPredicate((w) =>
            w is SingleChildScrollView && w.scrollDirection == Axis.horizontal),
        findsOneWidget,
      );
    });
  });

  group('scrollbar tersembunyi, area tetap bisa digulir', () {
    testWidgets('Utama punya konten lebih tinggi dari layar', (tester) async {
      await _buka(tester, ukuran: const Size(1440, 900));
      expect(find.byType(Scrollbar), findsNothing);
      final gulir = tester.state<ScrollableState>(find.descendant(
              of: find.byType(LayarUtama), matching: find.byType(Scrollable))
          .first);
      expect(gulir.position.maxScrollExtent, greaterThan(0));
    });
  });

  group('bar perintah', () {
    testWidgets('KODE valid dengan data: memilih saham', (tester) async {
      await _buka(tester);
      await _ketik(tester, 'cuan');
      expect(find.text('CHART · CUAN'), findsOneWidget);
    });

    testWidgets('DETAIL KODE: membuka Detail saham dengan saham itu',
        (tester) async {
      await _buka(tester);
      await _ketik(tester, 'DETAIL BBCA');
      expect(find.byType(LayarDetail), findsOneWidget);
      expect(find.text('CHART · BBCA'), findsOneWidget);
      expect(find.text('TEKNIKAL · BBCA'), findsOneWidget);
    });

    testWidgets('SWING KODE dan NEWS KODE', (tester) async {
      await _buka(tester);
      await _ketik(tester, 'SWING TLKM');
      expect(find.byType(LayarSwing), findsOneWidget);
      expect(find.text('MINTA ANALISA · TLKM'), findsOneWidget);
      expect(find.text('HASIL ANALISA · TLKM'), findsOneWidget);
      await _ketik(tester, 'NEWS ASII');
      expect(find.byType(LayarBerita), findsOneWidget);
      expect(find.text('FEED BERITA'), findsOneWidget);
    });

    testWidgets('kode tidak valid: pesan "Kode IDX harus 4 huruf."', (tester) async {
      await _buka(tester);
      await _ketik(tester, 'abc');
      expect(find.textContaining('Kode IDX harus 4 huruf.'), findsOneWidget);
      expect(find.textContaining('GALAT'), findsOneWidget);
      expect(find.text('CHART · IHSG'), findsOneWidget);
    });

    testWidgets('kode valid tanpa data: pesanTidakAdaData', (tester) async {
      await _buka(tester);
      await _ketik(tester, 'zzzz');
      expect(
        find.textContaining('ZZZZ belum ada datanya di zyStock (harus ada dari Yahoo).'),
        findsOneWidget,
      );
      expect(find.text('CHART · IHSG'), findsOneWidget);
    });

    testWidgets('pesan galat hilang saat mulai mengetik lagi', (tester) async {
      await _buka(tester);
      await _ketik(tester, 'abc');
      expect(find.textContaining('GALAT'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'b');
      await tester.pump();
      expect(find.textContaining('GALAT'), findsNothing);
    });

    testWidgets('berhasil mengosongkan kolom', (tester) async {
      await _buka(tester);
      await _ketik(tester, 'BBCA');
      final kolom = tester.widget<TextField>(find.byType(TextField).first);
      expect(kolom.controller!.text, isEmpty);
    });

    testWidgets('tombol "/" memfokuskan bar perintah', (tester) async {
      await _buka(tester);
      expect(
          FocusManager.instance.primaryFocus?.context
              ?.findAncestorWidgetOfExactType<EditableText>(),
          isNull);
      await tester.sendKeyEvent(LogicalKeyboardKey.slash);
      await tester.pump();
      expect(
          FocusManager.instance.primaryFocus?.context
              ?.findAncestorWidgetOfExactType<EditableText>(),
          isNotNull);
    });

    testWidgets('tanggal penutupan dari ref_date, bukan jam komputer',
        (tester) async {
      await _buka(tester);
      expect(find.text('Penutupan Sel 17 Nov 2026'), findsOneWidget);
      expect(find.text('DATA AKHIR HARI'), findsOneWidget);
    });
  });

  group('tab halaman', () {
    testWidgets('empat tab plus Fundamental nonaktif DITUNDA', (tester) async {
      await _buka(tester);
      for (final t in ['Orbit', 'Detail saham', 'Analisa swing', 'Berita']) {
        expect(find.text(t), findsWidgets, reason: t);
      }
      expect(find.text('Fundamental'), findsOneWidget);
      expect(find.text('DITUNDA'), findsOneWidget);
      expect(find.text('Sistem desain'), findsNothing);
    });

    testWidgets('berpindah tab, saham terpilih ikut terbawa', (tester) async {
      await _buka(tester);
      await tester.tap(find.byType(BarisSaham).at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Detail saham'));
      await tester.pumpAndSettle();
      expect(find.byType(LayarDetail), findsOneWidget);
      expect(find.text('CHART · BBCA'), findsOneWidget);
      await tester.tap(find.text('Orbit'));
      await tester.pumpAndSettle();
      expect(find.text('CHART · BBCA'), findsOneWidget);
    });

    testWidgets('tab Fundamental tidak bisa dibuka', (tester) async {
      await _buka(tester);
      await tester.tap(find.text('Fundamental'));
      await tester.pumpAndSettle();
      expect(find.text('CHART · IHSG'), findsOneWidget);
    });
  });

  group('bar status', () {
    testWidgets('lima sumber, masing-masing dengan ikon bentuk dan kata',
        (tester) async {
      await _buka(tester);
      expect(find.text('KESEGARAN DATA'), findsOneWidget);
      for (final s in ['Harga', 'ML', 'Broker', 'Berita', 'Analisa Claude']) {
        expect(find.text(s), findsWidgets, reason: s);
      }
      final bar = find.byType(BarStatus);
      // Harga segar (contoh) dengan sumber dan tanggal.
      expect(find.descendant(of: bar, matching: find.text('● SEGAR')),
          findsWidgets);
      expect(find.descendant(of: bar, matching: find.textContaining('· 17 Nov')),
          findsWidgets);
      // IHSG bukan saham: broker tidak berlaku, bukan 0 dan bukan kosong.
      expect(find.descendant(of: bar, matching: find.text('○ DIMATIKAN')),
          findsWidgets);
      expect(find.descendant(of: bar, matching: find.text('tidak berlaku')),
          findsOneWidget);
      expect(find.textContaining('zyStock v0.1.0'), findsOneWidget);
    });
  });

  group('ZyEmptyState lain tetap lolos tanpa overflow di panel sempit', () {
    testWidgets('panel berita pada 1100 px (kolom fleksibel menyusut)',
        (tester) async {
      await _buka(tester, ukuran: const Size(1100, 700));
      final berita = _ukuranPanel(tester, 'BERITA · IHSG');
      expect(berita.width, 1100 - 12 - 290 - 560 - 12);
      expect(tester.takeException(), isNull);
    });
  });
}
