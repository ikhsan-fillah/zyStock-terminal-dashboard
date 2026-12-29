// Kepala desktop: bar perintah, baris tab, dan letaknya terhadap kanvas
// 01-kepala (DD22 sampai DD27).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:window_manager/window_manager.dart' show DragToMoveArea;
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/shell/bar_perintah.dart';
import 'package:zystock/features/shell/bingkai_jendela.dart';
import 'package:zystock/features/shell/kontrol_zoom.dart';
import 'package:zystock/features/shell/rute.dart';
import 'package:zystock/features/shell/tab_halaman.dart';
import 'package:zystock/features/shell/tombol_jendela.dart';
import 'package:zystock/features/utama/data_utama.dart';
import 'package:zystock/ui/komponen/zy_focusable.dart';
import 'package:zystock/ui/tema/zy_text.dart';
import 'package:zystock/ui/tema/zy_theme.dart';

import 'kotak_uji.dart';

/// Lebar tab BUY SELL di kanvas; tanpa tab itu, yang di kanannya bergeser
/// sebesar ini ke kiri (DD25).
const double _geserTanpaBuySell = 91;

Future<ProviderContainer> _pasang(
  WidgetTester tester, {
  double lebar = 1440,
  String lokasi = rutIhsg,
  String? saham,
  DateTime? penutupan,
  String mode = 'live',
  List<Override> tambahan = const [],
}) async {
  tester.view.physicalSize = Size(lebar, 400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final wadah = ProviderContainer(
    overrides: [
      appConfigProvider.overrideWithValue(
        AppConfig(
          supabaseUrl: '',
          supabasePublishableKey: '',
          modeMentah: mode,
        ),
      ),
      tanggalAcuanProvider.overrideWithValue(penutupan),
      ...tambahan,
    ],
  );
  addTearDown(wadah.dispose);
  if (saham != null) wadah.read(sahamTerpilihProvider.notifier).pilih(saham);
  final fokus = FocusNode();
  addTearDown(fokus.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: wadah,
      child: MaterialApp(
        theme: buatTemaZy(),
        home: Scaffold(
          body: Column(
            children: [
              BarPerintah(fokus: fokus),
              TabHalaman(lokasi: lokasi),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return wadah;
}

final _rabu = DateTime.utc(2026, 12, 23);

Finder _diTab(String teks) =>
    find.descendant(of: find.byType(TabHalaman), matching: find.text(teks));

void _cocok(Rect ada, Rect kanvas, String nama) {
  expect(ada.left, closeTo(kanvas.left, 1), reason: '$nama: x');
  expect(ada.top, closeTo(kanvas.top, 1), reason: '$nama: y');
  expect(ada.width, closeTo(kanvas.width, 1), reason: '$nama: lebar');
  expect(ada.height, closeTo(kanvas.height, 1), reason: '$nama: tinggi');
}

bool _turunanDari(Object sasaran, RenderObject leluhur) {
  for (Object? o = sasaran; o is RenderObject; o = o.parent) {
    if (o == leluhur) return true;
  }
  return false;
}

void main() {
  testWidgets('letak sesuai kanvas 01-kepala pada 1440 px', (tester) async {
    await _pasang(tester, saham: 'BBCA', penutupan: _rabu);
    final kotak = {for (final k in bacaKotak('01-kepala')) k.panel: k.kotak};

    final ada = <String, Finder>{
      'Bar perintah': find.byType(BarPerintah),
      'Kolom perintah': find.byKey(const ValueKey('kolom-perintah')),
      'Penutupan': find.byKey(const ValueKey('penutupan')),
      'Tombol perkecil': find.byKey(const ValueKey('zoom-perkecil')),
      'Tombol perbesar': find.byKey(const ValueKey('zoom-perbesar')),
      'Tombol Keluar': find.byKey(const ValueKey('tombol-keluar')),
      'Baris tab': find.byType(TabHalaman),
      'Tab IHSG': find.byKey(const ValueKey('tab-IHSG')),
    };
    for (final MapEntry(key: nama, value: cari) in ada.entries) {
      // LB1: "Label dari penutupan" (ukuran 01-kepala-lima-status).
      final k = kotak[nama]!;
      _cocok(
        tester.getRect(cari),
        nama == 'Penutupan'
            ? Rect.fromLTWH(1020.3, k.top, 224.9, k.height)
            : k,
        nama,
      );
    }
    const geser = Offset(-_geserTanpaBuySell, 0);
    for (final (nama, kunci) in const [
      ('Kelompok Saham', 'kelompok-saham'),
      ('Tab Belajar teknikal', 'tab-Belajar teknikal'),
      ('Tab Orbit', 'tab-Orbit'),
    ]) {
      // Kotak kanvas termasuk garis kanan 1 px.
      _cocok(
        tester.getRect(find.byKey(ValueKey(kunci))),
        kotak[nama]!.shift(geser),
        nama,
      );
    }
  });

  testWidgets('urutan tab, nama baru, tanpa BUY SELL; Arti label di kanan', (
    tester,
  ) async {
    await _pasang(tester);
    const urutan = [
      'IHSG',
      'Detail saham',
      'Analisa swing',
      'Berita',
      'Fundamental',
      'Belajar teknikal',
      'Orbit',
    ];
    final x = [
      // 'IHSG' juga tampil sebagai kode saham di kelompok Saham.
      tester.getRect(find.byKey(const ValueKey('tab-IHSG'))).left,
      for (final nama in urutan.skip(1)) tester.getRect(_diTab(nama)).left,
    ];
    expect(x, [...x]..sort());
    expect(_diTab('Teknikal'), findsNothing);
    expect(_diTab('BUY SELL'), findsNothing);
    expect(
      tester.getRect(_diTab('Arti label')).left,
      greaterThan(tester.getRect(_diTab('Orbit')).right),
    );
  });

  testWidgets('tab aktif bertanda gaya terpilih dan status terpilih', (
    tester,
  ) async {
    await _pasang(tester, lokasi: rutBerita);
    expect(tester.widget<Text>(_diTab('Berita')).style, ZyText.tabTerpilih);
    expect(tester.widget<Text>(_diTab('Orbit')).style, ZyText.tab);
    bool? terpilih(String teks) => tester
        .widget<ZyFocusable>(
          find.ancestor(of: _diTab(teks), matching: find.byType(ZyFocusable)),
        )
        .selected;
    expect(terpilih('Berita'), isTrue);
    expect(terpilih('Orbit'), isFalse);
  });

  testWidgets('kelompok Saham menulis kode yang sedang dipakai', (
    tester,
  ) async {
    final wadah = await _pasang(tester);
    Finder kode(String teks) => find.descendant(
      of: find.byKey(const ValueKey('saham-dipakai')),
      matching: find.text(teks),
    );
    // DD41: di halaman mana pun kelompok Saham tidak menulis IHSG.
    expect(kode('IHSG'), findsNothing);
    wadah.read(sahamTerpilihProvider.notifier).pilih('BBCA');
    await tester.pump();
    expect(kode('BBCA'), findsOneWidget);
    wadah.read(sahamTerpilihProvider.notifier).pilih('^JKSE');
    await tester.pump();
    expect(kode('BBCA'), findsOneWidget);
    expect(kode('IHSG'), findsNothing);
    expect(_diTab('Saham'), findsOneWidget);
  });

  testWidgets('tanggal penutupan ditulis, "-" saat belum ada', (tester) async {
    Finder diPenutupan(String teks) => find.descendant(
      of: find.byKey(const ValueKey('penutupan')),
      matching: find.text(teks),
    );
    await _pasang(tester, penutupan: _rabu);
    // LB1: selama kotak harga siang tampil.
    expect(diPenutupan('Label dari penutupan'), findsOneWidget);
    expect(diPenutupan('Rab 23 Des 2026'), findsOneWidget);
    expect(
      find.byTooltip('Data akhir hari, bukan harga berjalan.'),
      findsOneWidget,
    );
    expect(find.text('DATA AKHIR HARI'), findsNothing);
    expect(find.text('IDX'), findsNothing);

    await _pasang(tester);
    expect(diPenutupan('Label dari penutupan'), findsOneWidget);
    expect(diPenutupan('-'), findsOneWidget);
  });

  testWidgets('zoom ada di bar perintah, tidak di baris tab', (tester) async {
    await _pasang(tester);
    expect(
      find.descendant(
        of: find.byType(BarPerintah),
        matching: find.byType(KontrolZoom),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(TabHalaman),
        matching: find.byType(KontrolZoom),
      ),
      findsNothing,
    );
  });

  testWidgets('mode contoh: tag DATA CONTOH tetap, tanpa Keluar', (
    tester,
  ) async {
    await _pasang(tester, mode: 'sample');
    expect(find.text('DATA CONTOH · MOCKUP'), findsOneWidget);
    expect(find.text('Keluar'), findsNothing);
  });

  testWidgets('urutan Tab keyboard: perintah, zoom, Keluar, lalu tab', (
    tester,
  ) async {
    await _pasang(tester, lokasi: rutSwing);
    final urutan = <Key>[
      const ValueKey('kolom-perintah'),
      const ValueKey('zoom-perkecil'),
      const ValueKey('zoom-perbesar'),
      const ValueKey('tombol-keluar'),
      const ValueKey('tab-IHSG'),
      const ValueKey('tab-Detail saham'),
    ];
    for (final kunci in urutan) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final fokus = FocusManager.instance.primaryFocus!.context! as Element;
      var ketemu = fokus.widget.key == kunci;
      fokus.visitAncestorElements((e) {
        if (e.widget.key == kunci) ketemu = true;
        return !ketemu;
      });
      expect(ketemu, isTrue, reason: 'fokus seharusnya di $kunci');
    }
  });

  testWidgets('dengan tombol jendela: ruang kosong menggeser jendela, tombol '
      'kepala tidak', (tester) async {
    tester.view.physicalSize = const Size(1440, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final fokus = FocusNode();
    addTearDown(fokus.dispose);
    final barShellAda = ValueNotifier<bool>(false);
    addTearDown(barShellAda.dispose);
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
          tanggalAcuanProvider.overrideWithValue(_rabu),
        ],
        child: BingkaiJendelaScope(
          barShellAda: barShellAda,
          child: MaterialApp(
            theme: buatTemaZy(),
            home: Scaffold(body: BarPerintah(fokus: fokus)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(TombolJendelaZy), findsOneWidget);

    final geser = tester.renderObject(find.byType(DragToMoveArea));
    bool menggeser(Offset titik) => tester
        .hitTestOnBinding(titik)
        .path
        .any((e) => _turunanDari(e.target, geser));
    // Di antara kolom perintah dan kotak harga siang.
    expect(menggeser(const Offset(700, 20)), isTrue);
    for (final kunci in const [
      'zoom-perkecil',
      'zoom-perbesar',
      'tombol-keluar',
    ]) {
      expect(
        menggeser(tester.getCenter(find.byKey(ValueKey(kunci)))),
        isFalse,
        reason: kunci,
      );
    }

    // Dengan logo dan tombol jendela, ukuran minimum tetap muat.
    tester.view.physicalSize = const Size(1080, 400);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: '1080 dengan bingkai');
  });

  testWidgets('tanpa overflow di 1080 sampai 1920, saham panjang', (
    tester,
  ) async {
    for (final lebar in <double>[1080, 1280, 1440, 1920]) {
      await _pasang(tester, lebar: lebar, penutupan: _rabu, saham: 'BBCA');
      expect(tester.takeException(), isNull, reason: '$lebar');
    }
  });
}
