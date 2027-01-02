import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/features/seluler/dock_seluler.dart';
import 'package:zystock/features/seluler/gerak_getar.dart';
import 'package:zystock/features/seluler/gulir_tab.dart';
import 'package:zystock/features/seluler/layar_detail_seluler.dart';
import 'package:zystock/features/seluler/layar_ihsg_seluler.dart';
import 'package:zystock/features/seluler/layar_peta_panas.dart';
import 'package:zystock/features/seluler/layar_saring.dart';
import 'package:zystock/features/seluler/mekar_seluler.dart';
import 'package:zystock/features/seluler/navigasi_detail.dart';
import 'package:zystock/features/seluler/panel_watchlist_ihsg.dart';
import 'package:zystock/features/seluler/rute_seluler.dart';

import 'package:zystock/bersama/data_status.dart' show waktuSekarangProvider;

import 'pasang_seluler.dart';
import 'tiruan_seluler.dart';

ProviderContainer _wadah(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(DockSeluler)));

/// Kartu watchlist [kode] yang asli (bukan bayangan yang ikut mekar).
Finder _kartu(String kode) => find.descendant(
  of: find.byType(LayarIhsgSeluler),
  matching: find.byWidgetPredicate(
    (w) => w is KartuSahamView && w.kode == kode,
  ),
);

Finder get _detail => find.byType(LayarDetailSeluler);
Finder get _ihsg => find.byType(LayarIhsgSeluler);
Finder get _kembali => find.bySemanticsLabel('Kembali');
Finder get _bayangan => find.byKey(kunciBayanganKartu);

Future<void> _pasang(WidgetTester tester) async {
  await pasangSeluler(
    tester,
    ukuran: const Size(390, 844),
    overrides: [
      daftarWatchlist, // MD1
      // MI1: kartu (bukan baris siang) hanya di mode malam.
      waktuSekarangProvider.overrideWith((ref) => jumatMalam),
    ],
  );
  // Daftar saham kini di bawah petak sinyal (MI4) dan dibangun malas.
  await tester.scrollUntilVisible(
    _kartu('BBCA'),
    200,
    scrollable: find
        .descendant(of: _ihsg, matching: find.byType(Scrollable))
        .first,
  );
  await tester.ensureVisible(_kartu('BBCA'));
  await tester.pumpAndSettle();
}

/// Terlihat menurut layar: tidak di-[Visibility] sembunyi.
bool _kartuTampak(WidgetTester tester, String kode) => tester
    .widgetList<Visibility>(
      find.ancestor(
        of: find.descendant(
          of: find.byWidgetPredicate(
            (w) => w is KartuSahamView && w.kode == kode,
            skipOffstage: false,
          ),
          matching: find.byType(Material, skipOffstage: false),
          skipOffstage: false,
        ),
        matching: find.byType(Visibility, skipOffstage: false),
      ),
    )
    .every((v) => v.visible);

void main() {
  _tesKembali();

  testWidgets('ketuk kartu: Detail mekar di atas IHSG, kartu asal '
      'disembunyikan, lalu IHSG berhenti digambar (KM1, KM2)', (tester) async {
    await _pasang(tester);

    await tester.tap(_kartu('BBCA'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));

    expect(_detail, findsOneWidget);
    expect(_ihsg, findsOneWidget, reason: 'halaman belakang masih digambar');
    expect(_bayangan, findsOneWidget);
    expect(_kartuTampak(tester, 'BBCA'), isFalse);
    expect(_wadah(tester).read(sahamTerpilihProvider), 'BBCA');

    await tester.pumpAndSettle();

    expect(_detail, findsOneWidget);
    expect(_ihsg, findsNothing);
    expect(_bayangan, findsNothing);
    expect(_kembali, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tombol Kembali: mundur ke IHSG dan kartu asal muncul lagi '
      '(KM4)', (tester) async {
    await _pasang(tester);
    await tester.tap(_kartu('BBCA'));
    await tester.pumpAndSettle();

    await tester.tap(_kembali);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(_ihsg, findsOneWidget);
    expect(_detail, findsOneWidget, reason: 'masih di tengah mundur');

    await tester.pumpAndSettle();

    expect(_detail, findsNothing);
    expect(_kartuTampak(tester, 'BBCA'), isTrue);
    expect(_wadah(tester).read(mekarProvider), isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Kembali di kepala kecil sesudah digulir juga mundur', (
    tester,
  ) async {
    await _pasang(tester);
    await tester.tap(_kartu('BBCA'));
    await tester.pumpAndSettle();
    _wadah(tester).read(pengendaliGulirTabProvider(tabDetail)).jumpTo(600);
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(of: find.byType(BilahDetailMenempel), matching: _kembali),
    );
    await tester.pumpAndSettle();

    expect(_ihsg, findsOneWidget);
    expect(_kartuTampak(tester, 'BBCA'), isTrue);
  });

  testWidgets('tombol kembali Android menjalankan mundur yang sama', (
    tester,
  ) async {
    await _pasang(tester);
    await tester.tap(_kartu('BBCA'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(_ihsg, findsOneWidget);
    expect(_detail, findsNothing);
    expect(_kartuTampak(tester, 'BBCA'), isTrue);
  });

  testWidgets('kembali lewat dock: kartu asal terlihat', (tester) async {
    await _pasang(tester);
    await tester.tap(_kartu('BBCA'));
    await tester.pumpAndSettle();

    await tester.tap(tombolTab('IHSG'));
    await tester.pumpAndSettle();

    expect(_kartuTampak(tester, 'BBCA'), isTrue);
    expect(_wadah(tester).read(mekarProvider), isNull);
  });

  testWidgets('dock di tengah mekar: tidak ada yang tertinggal', (
    tester,
  ) async {
    await _pasang(tester);
    await tester.tap(_kartu('BBCA'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));

    await tester.tap(tombolTab('IHSG'));
    await tester.pumpAndSettle();

    expect(_ihsg, findsOneWidget);
    expect(_detail, findsNothing);
    expect(_bayangan, findsNothing);
    expect(_kartuTampak(tester, 'BBCA'), isTrue);
  });

  testWidgets('ketuk dua kartu cepat hanya membuka yang pertama (KM7)', (
    tester,
  ) async {
    await _pasang(tester);
    final lain = find
        .descendant(
          of: _ihsg,
          matching: find.byWidgetPredicate(
            (w) => w is KartuSahamView && w.kode != 'BBCA',
          ),
        )
        .first;
    final kedua = tester.getCenter(lain);

    await tester.tap(_kartu('BBCA'));
    await tester.tapAt(kedua);
    await tester.pumpAndSettle();

    expect(_wadah(tester).read(sahamTerpilihProvider), 'BBCA');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Detail dibuka dari dock tidak punya mundur (KM5)', (
    tester,
  ) async {
    await _pasang(tester);
    await tester.tap(tombolTab('Detail'));
    await tester.pumpAndSettle();

    expect(_kembali, findsNothing);
    expect(_wadah(tester).read(mekarProvider), isNull);
  });

  for (final (nama, rute, halaman) in [
    ('Saring saham', rutSaringSeluler, LayarSaring),
    ('Peta panas', rutPetaPanasSeluler, LayarPetaPanas),
  ]) {
    testWidgets('mekar dari $nama, mundur kembali ke halaman itu (KM1)', (
      tester,
    ) async {
      await _pasang(tester);
      GoRouter.of(tester.element(_ihsg)).go(rute);
      await tester.pumpAndSettle();
      final sumber = find.descendant(
        of: find.byType(halaman),
        matching: find.byType(SumberMekar),
      );
      final kode = tester.widget<SumberMekar>(sumber.first).kode;

      await tester.tap(sumber.first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      expect(_bayangan, findsOneWidget);
      await tester.pumpAndSettle();
      expect(_detail, findsOneWidget);
      expect(_wadah(tester).read(sahamTerpilihProvider), kode);

      await tester.tap(_kembali);
      await tester.pumpAndSettle();
      expect(find.byType(halaman), findsOneWidget);
      expect(_wadah(tester).read(mekarProvider), isNull);
    });
  }

  testWidgets('mekar dari Intip; kartunya sudah hilang, jadi mundur ke tengah '
      'bawah (KM1, KM4)', (tester) async {
    await _pasang(tester);
    await tester.longPress(_kartu('BBCA'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Buka Detail'));
    await tester.pumpAndSettle();
    expect(_detail, findsOneWidget);
    expect(_kembali, findsOneWidget);

    await tester.tap(_kembali);
    await tester.pumpAndSettle();
    expect(_ihsg, findsOneWidget);
    expect(_kartuTampak(tester, 'BBCA'), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('versi diam: langsung pindah tanpa bayangan (GD6)', (
    tester,
  ) async {
    await _pasang(tester);
    _wadah(tester).read(sakelarGerakPenuhProvider.notifier).atur(false);
    await tester.pumpAndSettle();

    await tester.tap(_kartu('BBCA'));
    await tester.pump();
    await tester.pump();

    expect(_detail, findsOneWidget);
    expect(_ihsg, findsNothing);
    expect(_bayangan, findsNothing);

    await tester.tap(_kembali);
    await tester.pumpAndSettle();
    expect(_ihsg, findsOneWidget);
    expect(_kartuTampak(tester, 'BBCA'), isTrue);
  });
}

/// Pesan isyarat kembali dari Android (KM6).
Future<void> _isyarat(
  WidgetTester tester,
  String metode, {
  double kemajuan = 0,
  bool tombol = false,
}) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/backgesture',
    const StandardMethodCodec().encodeMethodCall(
      MethodCall(
        metode,
        metode.startsWith('commit') || metode.startsWith('cancel')
            ? null
            : <String, dynamic>{
                'touchOffset': tombol ? null : <double>[5, 400],
                'progress': kemajuan,
                'swipeEdge': 0,
              },
      ),
    ),
    (_) {},
  );
  await tester.pump();
}

Future<void> _bukaBbca(WidgetTester tester) async {
  await _pasang(tester);
  await tester.tap(_kartu('BBCA'));
  await tester.pumpAndSettle();
}

/// Seret pelan dari tepi kiri sejauh [bagian] lebar layar.
Future<void> _seretTepi(WidgetTester tester, double bagian) async {
  await tester.timedDragFrom(
    const Offset(8, 500),
    Offset(390 * bagian, 0),
    const Duration(seconds: 1),
  );
  await tester.pumpAndSettle();
}

void _tesKembali() {
  testWidgets(
    'isyarat Android: Detail ikut bergeser, batal kembali utuh (KM6)',
    (tester) async {
      await _bukaBbca(tester);
      final utuh = tester.getRect(_detail);

      await _isyarat(tester, 'startBackGesture');
      await _isyarat(tester, 'updateBackGestureProgress', kemajuan: 0.5);

      expect(tester.getRect(_detail).left, greaterThan(utuh.left + 40));
      expect(_ihsg, findsOneWidget, reason: 'halaman belakang terlihat');

      await _isyarat(tester, 'cancelBackGesture');
      await tester.pumpAndSettle();

      expect(tester.getRect(_detail), utuh);
      expect(_ihsg, findsNothing);
      expect(_wadah(tester).read(mekarProvider), isNotNull);
    },
  );

  testWidgets('isyarat Android selesai: mundur ke IHSG (KM6)', (tester) async {
    await _bukaBbca(tester);

    await _isyarat(tester, 'startBackGesture');
    await _isyarat(tester, 'updateBackGestureProgress', kemajuan: 0.2);
    await _isyarat(tester, 'commitBackGesture');
    await tester.pumpAndSettle();

    expect(_ihsg, findsOneWidget);
    expect(_detail, findsNothing);
    expect(_kartuTampak(tester, 'BBCA'), isTrue);
  });

  testWidgets('isyarat dari tombol navigasi: mundur biasa (KM6)', (
    tester,
  ) async {
    await _bukaBbca(tester);

    await _isyarat(tester, 'startBackGesture', tombol: true);
    await _isyarat(tester, 'commitBackGesture');
    await tester.pumpAndSettle();

    expect(_ihsg, findsOneWidget);
    expect(_wadah(tester).read(mekarProvider), isNull);
  });

  testWidgets('tepi kiri: batal di 32%, jadi di 34% (KM5)', (tester) async {
    await _bukaBbca(tester);

    await _seretTepi(tester, 0.32);
    expect(_detail, findsOneWidget);
    expect(_ihsg, findsNothing);

    await _seretTepi(tester, 0.34);
    expect(_ihsg, findsOneWidget);
    expect(_detail, findsNothing);
    expect(_kartuTampak(tester, 'BBCA'), isTrue);
  });

  testWidgets('seret tepi yang dibatalkan sistem tidak mundur', (tester) async {
    await _bukaBbca(tester);
    final jari = await tester.startGesture(const Offset(8, 500));
    await jari.moveBy(const Offset(30, 0));
    await jari.moveBy(const Offset(200, 0));
    await tester.pump();

    await jari.cancel();
    await tester.pumpAndSettle();

    expect(_detail, findsOneWidget);
    expect(_ihsg, findsNothing);
  });

  testWidgets('tepi kiri tidak aktif bila Detail dibuka dari dock (KM5)', (
    tester,
  ) async {
    await _pasang(tester);
    await tester.tap(tombolTab('Detail'));
    await tester.pumpAndSettle();

    await _seretTepi(tester, 0.6);

    expect(_detail, findsOneWidget);
    expect(_ihsg, findsNothing);
  });
}
