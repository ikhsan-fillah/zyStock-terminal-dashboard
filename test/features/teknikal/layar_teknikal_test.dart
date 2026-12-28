import 'dart:convert';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/ui/tema/zy_scroll_behavior.dart';
import 'package:zystock/app.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/format/format_angka.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/shell/tab_halaman.dart';
import 'package:zystock/features/teknikal/bar_sub_tab.dart';
import 'package:zystock/features/teknikal/data_teknikal.dart';
import 'package:zystock/features/teknikal/layar_teknikal.dart';
import 'package:zystock/features/teknikal/model_contoh.dart';

import '../shell/fake_harga.dart';

final _kartu = find.byWidgetPredicate(
  (w) =>
      w.key is ValueKey<String> &&
      (w.key! as ValueKey<String>).value.startsWith('kartu-teknikal-'),
);

/// Membuka app (mode sample) lalu tab Teknikal lewat tab atas.
Future<void> _buka(WidgetTester tester, Size ukuran) async {
  tester.view.physicalSize = ukuran;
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
        // Aset dibaca dari disk: rootBundle memakai isolate untuk teks
        // besar, yang tidak selesai di dalam testWidgets.
        pemuatAsetTeknikalProvider.overrideWithValue(
          (jalur) => Future.value(File(jalur).readAsStringSync()),
        ),
      ],
      child: const ZyStockApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(
      of: find.byType(TabHalaman),
      matching: find.text('Belajar teknikal'),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _pilihSub(WidgetTester tester, String kode) async {
  final tombol = find.byKey(ValueKey('sub-tab-teknikal-$kode'));
  await tester.ensureVisible(tombol);
  await tester.pumpAndSettle();
  await tester.tap(tombol);
  await tester.pumpAndSettle();
}

const _jumlahV2 = {
  SubTabTeknikal.candlestick: 14,
  SubTabTeknikal.ma: 10,
  SubTabTeknikal.bollingerAtrVolume: 10,
  SubTabTeknikal.srPivot: 10,
  SubTabTeknikal.fibo: 10,
  SubTabTeknikal.multiTimeframe: 8,
};

Map<String, dynamic> _json(SubTabTeknikal s) =>
    jsonDecode(File(s.jalurAset).readAsStringSync()) as Map<String, dynamic>;

final _petunjuk = find.byKey(const ValueKey('petunjuk-sub-tab-teknikal'));

/// Posisi gulir mendatar bilah sub tab.
ScrollPosition _gulirBar(WidgetTester tester) => tester
    .state<ScrollableState>(
      find.descendant(
        of: find.byKey(const ValueKey('gulir-bar-sub-tab-teknikal')),
        matching: find.byType(Scrollable),
      ),
    )
    .position;

void main() {
  for (final ukuran in const [Size(1440, 900), Size(1100, 800)]) {
    testWidgets(
      'tab Teknikal ${ukuran.width.toInt()}: Chart 21, Stoch RSI 14, MACD 11',
      (tester) async {
        await _buka(tester, ukuran);
        expect(find.byType(LayarTeknikal), findsOneWidget);

        // Sub tab bawaan: Chart.
        expect(_kartu, findsNWidgets(21));
        expect(find.text('UPTREND'), findsOneWidget);
        expect(find.text('21 bentuk chart dan volume'), findsOneWidget);
        expect(find.text('DATA CONTOH'), findsOneWidget);

        await _pilihSub(tester, 'stochRsi');
        expect(_kartu, findsNWidgets(14));
        expect(find.text('BOLAK-BALIK PENUH'), findsOneWidget);
        expect(find.text('DATA CONTOH'), findsOneWidget);

        await _pilihSub(tester, 'macd');
        expect(_kartu, findsNWidgets(11));
        expect(find.text('GARIS DI ATAS NOL'), findsOneWidget);
        expect(find.text('DATA CONTOH'), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final ukuran in const [
    Size(1920, 1000),
    Size(1440, 900),
    Size(1280, 700),
    Size(1100, 800),
  ]) {
    testWidgets('enam sub tab baru di ${ukuran.width.toInt()} tanpa overflow', (
      tester,
    ) async {
      await _buka(tester, ukuran);
      for (final MapEntry(key: s, value: jumlah) in _jumlahV2.entries) {
        await _pilihSub(tester, s.kode);
        expect(_kartu, findsNWidgets(jumlah), reason: s.kode);
        final judul =
            ((_json(s)['kartu'] as List).first as Map)['judul'] as String;
        expect(find.text(judul).hitTestable(), findsOneWidget, reason: judul);
        expect(find.text('DATA CONTOH'), findsOneWidget);
        expect(tester.takeException(), isNull, reason: s.kode);
      }
    });
  }

  testWidgets('layar lebar: grid kartu mengisi sampai tepi kanan', (
    tester,
  ) async {
    await _buka(tester, const Size(1920, 1000));
    for (final s in SubTabTeknikal.values) {
      await _pilihSub(tester, s.kode);
      final kanan = tester
          .elementList(_kartu)
          .map((e) {
            final kotak = e.renderObject! as RenderBox;
            return kotak.localToGlobal(Offset(kotak.size.width, 0)).dx;
          })
          .reduce((a, b) => a > b ? a : b);
      final tepi = tester
          .getRect(find.byKey(ValueKey('gulir-teknikal-${s.kode}')))
          .right;
      // Halaman yang cukup panjang untuk digulir juga menyisihkan ruang bilah.
      expect(
        tepi - kanan,
        anyOf(closeTo(24, 1), closeTo(24 + ZyScrollBehavior.ruang, 1)),
        reason: s.label,
      );
    }
    expect(tester.takeException(), isNull);
  });

  test('sub tab versi 2 sejalan dengan SubTabV2', () {
    expect(
      SubTabTeknikal.values.where((s) => s.v2 != null),
      orderedEquals(_jumlahV2.keys),
    );
    for (final s in _jumlahV2.keys) {
      expect(s.kode, s.v2!.kode);
      expect(s.jalurAset, s.v2!.jalurAset);
    }
  });

  for (final lebar in [1440.0, 1280.0, 1100.0]) {
    testWidgets('bilah sembilan tab muat di ${lebar.toInt()}', (tester) async {
      await _buka(tester, Size(lebar, 800));
      for (final s in SubTabTeknikal.values) {
        expect(
          find.byKey(ValueKey('sub-tab-teknikal-${s.kode}')).hitTestable(),
          findsOneWidget,
          reason: s.label,
        );
      }
      expect(_gulirBar(tester).maxScrollExtent, 0);
      final lebarTab = _gulirBar(tester).viewportDimension;
      var tampil = 0;
      for (final s in SubTabTeknikal.values) {
        await _pilihSub(tester, s.kode);
        if (_petunjuk.evaluate().isNotEmpty) tampil++;
      }
      debugPrint(
        'bilah ${lebar.toInt()}: sembilan tab ${lebarTab.round()} px, '
        'petunjuk tampil di $tampil dari ${SubTabTeknikal.values.length}',
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('bilah lebih sempit dari deret tab: digulir, bukan dipotong', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(width: 600, child: BarSubTab()),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final pos = _gulirBar(tester);
    expect(pos.maxScrollExtent, greaterThan(0));
    expect(_petunjuk, findsNothing);

    // Panah kiri dari Chart berputar ke tab terakhir, yang digulir ke layar.
    await _pilihSub(tester, 'chart');
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(pos.pixels, greaterThan(0));
    expect(
      find
          .byKey(const ValueKey('sub-tab-teknikal-multiTimeframe'))
          .hitTestable(),
      findsOneWidget,
    );
  });

  testWidgets('hover grafik v2: baris info sesuai JSON, keluar mengosongkan', (
    tester,
  ) async {
    await _buka(tester, const Size(1440, 900));
    await _pilihSub(tester, 'multiTimeframe');
    final kartu =
        (_json(SubTabTeknikal.multiTimeframe)['kartu'] as List).first
            as Map<String, dynamic>;
    final info = find.byKey(const ValueKey('info-crosshair-kartu'));
    final gerak = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gerak.addPointer(location: Offset.zero);
    addTearDown(gerak.removePointer);
    for (final (i, kata) in const ['Hari', 'Minggu'].indexed) {
      final grafik = find.byKey(ValueKey('grafik-teknikal-${kartu['id']}-$i'));
      await tester.ensureVisible(grafik);
      await tester.pumpAndSettle();
      // Tepi kiri grafik = bar pertama.
      await gerak.moveTo(tester.getTopLeft(grafik) + const Offset(5, 60));
      await tester.pump();
      final bar =
          (((kartu['grafik'] as List)[i] as Map)['bar'] as List).first as List;
      String f(int k) => formatDesimal((bar[k] as num).toDouble(), 2);
      final teks = tester.widget<Text>(
        find.descendant(of: info, matching: find.byType(Text), matchRoot: true),
      );
      expect(teks.data, '$kata 1  B ${f(0)}  T ${f(1)}  R ${f(2)}  P ${f(3)}');
    }
    await gerak.moveTo(Offset.zero);
    await tester.pump();
    expect(info, findsNothing);
  });

  testWidgets('Belajar teknikal setelah kelompok saham, sebelum Orbit', (
    tester,
  ) async {
    await _buka(tester, const Size(1440, 900));
    double x(String t) => tester
        .getTopLeft(
          find
              .descendant(of: find.byType(TabHalaman), matching: find.text(t))
              .first,
        )
        .dx;
    for (final t in [
      'IHSG',
      'Detail saham',
      'Analisa swing',
      'Berita',
      'Fundamental',
    ]) {
      expect(x(t), lessThan(x('Belajar teknikal')), reason: t);
    }
    expect(x('Belajar teknikal'), lessThan(x('Orbit')));
  });

  testWidgets('panah kanan/kiri memindah sub tab, sub tab diingat', (
    tester,
  ) async {
    await _buka(tester, const Size(1440, 900));
    Future<void> tekan(LogicalKeyboardKey tombol, int kartu) async {
      await tester.sendKeyEvent(tombol);
      await tester.pumpAndSettle();
      expect(_kartu, findsNWidgets(kartu));
    }

    await _pilihSub(tester, 'stochRsi');
    await tekan(LogicalKeyboardKey.arrowRight, 11); // MACD
    await tekan(LogicalKeyboardKey.arrowRight, 14); // Candlestick
    await tekan(LogicalKeyboardKey.arrowLeft, 11);
    // Berputar di ujung: Chart ke kiri = sub tab terakhir.
    await _pilihSub(tester, 'chart');
    await tekan(LogicalKeyboardKey.arrowLeft, 8); // Harian · Mingguan
    await tekan(LogicalKeyboardKey.arrowRight, 21);
    await _pilihSub(tester, 'macd');

    // Pindah ke tab lain lalu kembali: sub tab MACD tetap terpilih.
    await tester.tap(
      find
          .descendant(of: find.byType(TabHalaman), matching: find.text('IHSG'))
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(TabHalaman),
        matching: find.text('Belajar teknikal'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('GARIS DI ATAS NOL'), findsOneWidget);
  });
}
