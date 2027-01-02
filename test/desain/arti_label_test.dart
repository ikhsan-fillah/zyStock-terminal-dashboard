// Panel Arti label (DD35, DD44 sampai DD48) terhadap kanvas 04, 04b, 04c.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:zystock/app.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/saham/arti_label.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/arti_label/data_arti_label.dart';
import 'package:zystock/features/detail/panel_teknikal_detail.dart';
import 'package:zystock/features/detail/tab_detail.dart';
import 'package:zystock/features/ihsg/panel_pemindai.dart';
import 'package:zystock/features/shell/rute.dart';
import 'package:zystock/features/shell/tab_halaman.dart';
import 'package:zystock/features/swing/jurnal/layar_jurnal.dart';
import 'package:zystock/features/teknikal/data_teknikal.dart';
import 'package:zystock/features/teknikal/model_contoh.dart';
import 'package:zystock/ui/tema/zy_colors.dart';

import '../features/shell/fake_harga.dart';
import 'gambar_desain.dart';
import 'kotak_uji.dart';

class _Terpilih extends SahamTerpilihNotifier {
  @override
  String build() => 'BBCA';
}

Future<ProviderContainer> _buka(
  WidgetTester tester, {
  double lebar = 1440,
  double tinggi = 900,
  String rute = rutDetail,
  Key? kunciGambar,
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
      ],
      child: RepaintBoundary(key: kunciGambar, child: const ZyStockApp()),
    ),
  );
  final wadah = ProviderScope.containerOf(
    tester.element(find.byType(ZyStockApp)),
  );
  await tester.pumpAndSettle();
  await _ke(tester, rute);
  return wadah;
}

Future<void> _tenang(WidgetTester tester) async {
  // Orbit dan Belajar teknikal tidak pernah diam: beberapa frame saja.
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _ke(WidgetTester tester, String rute) async {
  GoRouter.of(tester.element(find.byType(TabHalaman))).go(rute);
  await _tenang(tester);
}

String _rute(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(TabHalaman)))
        .routeInformationProvider
        .value
        .uri
        .path;

Finder get _panel => find.byKey(const Key('dd-arti-panel'));
Finder get _tombol => find.byKey(const Key('dd-tombol-arti'));
Finder _entri(String id) => find.byKey(Key('dd-arti-$id'));
Finder _sel(String id) => find.byKey(Key('dd-saham-$id'));

Future<void> _tekan(WidgetTester tester, Finder f) async {
  await tester.tap(f);
  await _tenang(tester);
}

bool _menyala(WidgetTester tester, String id) => tester
    .widgetList<Container>(
      find.descendant(of: _sel(id), matching: find.byType(Container)),
    )
    .any((c) => (c.decoration as BoxDecoration?)?.color == ZyColors.rowSel);

/// Entri [id] terlihat di dalam panel (tidak di luar area gulirnya).
void _terlihat(WidgetTester tester, String id) {
  final p = tester.getRect(_panel);
  final e = tester.getRect(_entri(id));
  expect(e.top, greaterThanOrEqualTo(p.top), reason: id);
  expect(e.top, lessThan(p.bottom), reason: id);
}

/// Kotak entri dari `docs/2026-12-29/buy-sell/ukuran/[artboard].md`, urutannya
/// sama dengan daftar entri di app (LB11).
List<KotakPanel> _entriBuySell(String artboard, TabArti tab) {
  final pola = RegExp(r'^    - x1 y([\d.]+) 438×([\d.]+) ·');
  final kotak = [
    for (final baris in File(
      'docs/2026-12-29/buy-sell/ukuran/$artboard.md',
    ).readAsLinesSync())
      if (pola.firstMatch(baris) case final m?)
        // Baris tab (y44) bukan entri.
        if (m.group(1) != '44')
          Rect.fromLTWH(
            1,
            double.parse(m.group(1)!),
            438,
            double.parse(m.group(2)!),
          ),
  ];
  final entri = entriArti[tab]!;
  expect(kotak.length, entri.length, reason: artboard);
  return [
    for (final (i, e) in entri.indexed)
      (panel: 'Entri ${e.id}', kotak: kotak[i], tinggiJudul: null),
  ];
}

void main() {
  group('DD44 buka dan tutup', () {
    testWidgets('tombol di baris tab membuka dan menutup', (tester) async {
      await _buka(tester, rute: rutIhsg);
      expect(_panel, findsNothing);
      await _tekan(tester, _tombol);
      expect(_panel, findsOneWidget);
      // Menempel di kanan, tepat di bawah kepala.
      expect(tester.getTopRight(_panel), const Offset(1440, 76));
      expect(tester.getSize(_panel).width, 440);
      await _tekan(tester, _tombol);
      expect(_panel, findsNothing);
      // Di halaman saham mulai di bawah bar saham, supaya selnya bisa
      // ditekan lagi.
      await _ke(tester, rutBerita);
      await _tekan(tester, _tombol);
      expect(tester.getTopRight(_panel), const Offset(1440, 132));
    });

    testWidgets('× dan Esc menutup', (tester) async {
      await _buka(tester);
      await _tekan(tester, _tombol);
      await _tekan(tester, find.byKey(const Key('dd-arti-tutup')));
      expect(_panel, findsNothing);
      await _tekan(tester, _tombol);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await _tenang(tester);
      expect(_panel, findsNothing);
    });

    testWidgets('halaman di belakang tetap bisa dipakai', (tester) async {
      await _buka(tester);
      await _tekan(tester, _tombol);
      await _tekan(tester, find.byKey(const ValueKey('tab-IHSG')));
      expect(_rute(tester), rutIhsg);
      expect(_panel, findsOneWidget);
    });

    testWidgets('tiga tab', (tester) async {
      await _buka(tester);
      await _tekan(tester, _tombol);
      expect(_entri('sinyal'), findsOneWidget);
      await _tekan(tester, find.byKey(const Key('dd-arti-tab-status')));
      expect(_entri('segar'), findsOneWidget);
      expect(_entri('sinyal'), findsNothing);
      await _tekan(tester, find.byKey(const Key('dd-arti-tab-angka')));
      expect(_entri('stochrsi'), findsOneWidget);
      await _tekan(tester, find.byKey(const Key('dd-arti-tab-label')));
      expect(_entri('sinyal'), findsOneWidget);
    });

    testWidgets('setinggi isinya paling banyak sampai bar status', (
      tester,
    ) async {
      await _buka(tester, tinggi: 640);
      await _tekan(tester, _tombol);
      expect(tester.takeException(), isNull);
      expect(tester.getRect(_panel).bottom, 640 - 28);
      // Tab Angka lebih pendek dari layar tinggi: panel ikut pendek.
      tester.view.physicalSize = const Size(1440, 1400);
      await _tenang(tester);
      await _tekan(tester, find.byKey(const Key('dd-arti-tab-angka')));
      expect(tester.getRect(_panel).bottom, lessThan(1400 - 28));
    });

    for (final lebar in [1080.0, 1280.0, 1440.0, 1920.0]) {
      testWidgets('$lebar: tanpa overflow di ketiga tab', (tester) async {
        await _buka(tester, lebar: lebar);
        await _tekan(tester, _tombol);
        for (final t in TabArti.values) {
          await _tekan(tester, find.byKey(Key('dd-arti-tab-${t.name}')));
          expect(tester.takeException(), isNull, reason: t.name);
        }
        expect(tester.getRect(_panel).right, lebar);
      });
    }
  });

  group('DD35 sel bar saham', () {
    testWidgets('Detail: Perhatian membuka entrinya, sel lain tidak', (
      tester,
    ) async {
      final wadah = await _buka(tester);
      await _tekan(tester, _sel('perhatian'));
      _terlihat(tester, 'perhatian');
      expect(_menyala(tester, 'perhatian'), isTrue);
      await _tekan(tester, _sel('perhatian'));
      expect(_panel, findsNothing);
      expect(_menyala(tester, 'perhatian'), isFalse);
      for (final id in ['sinyal', 'big', 'ritel', 'jenuh', 'swing']) {
        await _tekan(tester, _sel(id));
        expect(_panel, findsNothing, reason: id);
      }
      expect(wadah.read(tabDetailProvider), TabDetail.analisa);
    });

    for (final rute in [rutSwing, rutBerita, rutFundamental]) {
      testWidgets('$rute: semua sel membuka entrinya, sel sama menutup', (
        tester,
      ) async {
        await _buka(tester, rute: rute);
        for (final id in [
          'sinyal',
          'big',
          'ritel',
          'jenuh',
          'perhatian',
          'swing',
        ]) {
          await _tekan(tester, _sel(id));
          _terlihat(tester, id);
          expect(_menyala(tester, id), isTrue, reason: id);
          await _tekan(tester, _sel(id));
          expect(_panel, findsNothing, reason: id);
        }
        expect(_rute(tester), rute);
      });
    }

    testWidgets('pindah sel: entri ikut pindah', (tester) async {
      final wadah = await _buka(tester, rute: rutBerita);
      await _tekan(tester, _sel('big'));
      await _tekan(tester, _sel('swing'));
      expect(wadah.read(artiLabelProvider)?.entri, 'swing');
      _terlihat(tester, 'swing');
      expect(_menyala(tester, 'big'), isFalse);
    });
  });

  group('DD47 Lihat di', () {
    Future<ProviderContainer> lihat(
      WidgetTester tester,
      String id, {
      TabArti tab = TabArti.label,
    }) async {
      final wadah = await _buka(tester, rute: rutBerita);
      await _tekan(tester, _tombol);
      await _tekan(tester, find.byKey(Key('dd-arti-tab-${tab.name}')));
      final tautan = find.byKey(Key('dd-arti-lihat-$id'));
      await tester.ensureVisible(tautan);
      await _tekan(tester, tautan);
      expect(tester.takeException(), isNull);
      // USULAN: panel ditutup supaya tempat tujuannya terlihat.
      expect(_panel, findsNothing);
      return wadah;
    }

    testWidgets('Sinyal: Detail, panel Teknikal', (tester) async {
      await lihat(tester, 'sinyal');
      expect(_rute(tester), rutDetail);
      expect(
        tester.getRect(find.byType(PanelTeknikalDetail)).top,
        lessThan(900),
      );
    });

    for (final (id, tabDetail) in const [
      ('big', TabDetail.broker),
      ('ritel', TabDetail.broker),
      ('jenuh', TabDetail.jenuhBawah),
    ]) {
      testWidgets('$id: Detail, sub tab', (tester) async {
        final wadah = await lihat(tester, id);
        expect(_rute(tester), rutDetail);
        expect(wadah.read(tabDetailProvider), tabDetail);
      });
    }

    testWidgets('Perhatian: IHSG, Pemindai digulirkan ke layar', (
      tester,
    ) async {
      await lihat(tester, 'perhatian');
      expect(_rute(tester), rutIhsg);
      expect(tester.getRect(find.byType(PanelPemindai)).top, lessThan(400));
    });

    testWidgets('Analisa swing: sub tab Analisa', (tester) async {
      await lihat(tester, 'swing');
      expect(_rute(tester), rutSwing);
      expect(find.byType(LayarJurnal), findsNothing);
    });

    testWidgets('Stoch RSI: Belajar teknikal, sub tab Stoch RSI', (
      tester,
    ) async {
      final wadah = await lihat(tester, 'stochrsi', tab: TabArti.angka);
      expect(_rute(tester), rutTeknikal);
      expect(wadah.read(subTabTeknikalProvider), SubTabTeknikal.stochRsi);
    });

    testWidgets('prob_up: Detail, sub tab Analisa', (tester) async {
      final wadah = await lihat(tester, 'probup', tab: TabArti.angka);
      expect(_rute(tester), rutDetail);
      expect(wadah.read(tabDetailProvider), TabDetail.analisa);
    });

    testWidgets('R : R: Analisa swing', (tester) async {
      await lihat(tester, 'rr', tab: TabArti.angka);
      expect(_rute(tester), rutSwing);
    });

    testWidgets('Wilson: Jurnal dan evaluasi', (tester) async {
      await lihat(tester, 'wilson', tab: TabArti.angka);
      expect(_rute(tester), rutSwing);
      expect(find.byType(LayarJurnal), findsOneWidget);
    });

    testWidgets('dari dalam Analisa swing, pindah ke Jurnal', (tester) async {
      await _buka(tester, rute: rutSwing);
      await _tekan(tester, _tombol);
      await _tekan(tester, find.byKey(const Key('dd-arti-tab-angka')));
      final tautan = find.byKey(const Key('dd-arti-lihat-wilson'));
      await tester.ensureVisible(tautan);
      await _tekan(tester, tautan);
      expect(find.byType(LayarJurnal), findsOneWidget);
    });
  });

  group('letak 1440 terhadap kanvas', () {
    for (final (artboard, tab) in const [
      ('04-arti-label', TabArti.label),
      ('04b-arti-status-data', TabArti.status),
      ('04c-arti-angka', TabArti.angka),
    ]) {
      testWidgets(artboard, (tester) async {
        await _buka(tester);
        await _tekan(tester, _tombol);
        await _tekan(tester, find.byKey(Key('dd-arti-tab-${tab.name}')));
        final asal = tester.getTopLeft(_panel);
        final selisih = <String>[];
        // LB11: 04 dan 04b diganti paket BUY SELL; Angka tetap.
        final daftar = tab == TabArti.angka
            ? bacaKotak(artboard)
            : [
                for (final p in bacaKotak(artboard))
                  if (!p.panel.startsWith('Entri ')) p,
                ..._entriBuySell(artboard, tab),
              ];
        for (final p in daftar) {
          final cari = switch (p.panel) {
            'Judul' => find.descendant(
              of: _panel,
              matching: find.text(judulArtiLabel),
            ),
            'Tombol tutup' => find.byKey(const Key('dd-arti-tutup')),
            'Baris tab' => find.byKey(const Key('dd-arti-baris-tab')),
            _ => _entri(p.panel.substring('Entri '.length)),
          };
          var r = tester.getRect(cari).shift(-asal);
          // Tombol × 22 px mengelilingi gambar 14 px di kanvas.
          if (p.panel == 'Tombol tutup') r = r.deflate(4);
          final k = p.kotak;
          if ((r.left - k.left).abs() > 1 ||
              (r.top - k.top).abs() > 1 ||
              (r.width - k.width).abs() > 1 ||
              (r.height - k.height).abs() > 1) {
            selisih.add('${p.panel}: app $r, kanvas $k');
          }
        }
        expect(selisih, isEmpty);
      });
    }

    testWidgets('tombol Arti label di baris tab', (tester) async {
      await _buka(tester, rute: rutIhsg);
      final r = tester.getRect(_tombol);
      // Kanvas 01: x1331,3 y41 96,7×34.
      expect(r.right, closeTo(1428, 1));
      expect(r.top, closeTo(41, 1));
      expect(r.width, closeTo(96.7, 1.5));
      expect(r.height, closeTo(34, 1));
    });
  });

  test('DD46: penjelasan sel memakai satu berkas', () {
    final kode = File('lib/features/bar_saham/bar_saham.dart')
        .readAsStringSync();
    expect(kode, contains('keteranganSel'));
    for (final t in keteranganSel.values) {
      expect(kode, isNot(contains("'$t'")), reason: t);
    }
  });

  const folderHasil = 'docs/2026-12-28/desain-desktop/hasil';
  final tahap = Platform.environment['ZY_GAMBAR_DESAIN'];
  for (final (nama, tab) in const [
    ('04-arti-label', TabArti.label),
    ('04b-arti-status-data', TabArti.status),
    ('04c-arti-angka', TabArti.angka),
  ]) {
    testWidgets('gambar $nama', (tester) async {
      final kunci = GlobalKey();
      await _buka(tester, tinggi: 76 + 760 + 28, kunciGambar: kunci);
      await _tekan(tester, _tombol);
      await _tekan(tester, find.byKey(Key('dd-arti-tab-${tab.name}')));
      await simpanGambar(tester, kunci, '$folderHasil/$tahap/$nama.png');
    }, skip: tahap == null);
  }

  testWidgets('gambar halaman dengan panel terbuka', (tester) async {
    final kunci = GlobalKey();
    await _buka(tester, rute: rutBerita, kunciGambar: kunci);
    await _tekan(tester, _sel('perhatian'));
    await simpanGambar(
      tester,
      kunci,
      '$folderHasil/$tahap/berita-arti-perhatian.png',
    );
  }, skip: tahap == null);
}
