/// Geometri bar status dengan font asli IBM Plex: keenam sumber data tidak
/// boleh terpotong oleh item Claude Code. `find.text` juga menemukan widget
/// yang terpotong, jadi di sini yang diperiksa adalah letaknya terhadap area
/// potong dan lebar teksnya.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/data_status.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/core/status/sumber_status.dart';
import 'package:zystock/data/analisa_b/deteksi_claude.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/providers_analisa_b.dart';
import 'package:zystock/features/shell/bar_status.dart';

import '../swing/analisa_b/fake_analisa_b.dart';
import 'fake_harga.dart';

const _namaSumber = [
  'Harga',
  'ML',
  'Broker',
  'Berita',
  'Analisa Claude',
  'Status swing',
];

class _Deteksi implements DeteksiClaude {
  @override
  Future<InfoClaude> deteksi({String? pathPengaturan}) async =>
      const InfoClaude(path: r'C:\alat\claude.exe', versi: '2.1.347');
}

Future<void> _pasang(
  WidgetTester tester,
  double lebar, {
  List<Override> tambahan = const [],
}) async {
  tester.view.physicalSize = Size(lebar, 400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        appConfigProvider.overrideWithValue(
          const AppConfig(
            supabaseUrl: '',
            supabasePublishableKey: '',
            modeMentah: 'sample',
          ),
        ),
        hargaRepositoryProvider.overrideWithValue(const HargaTiruan()),
        deteksiClaudeProvider.overrideWithValue(_Deteksi()),
        ...tambahan,
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: Align(alignment: Alignment.bottomLeft, child: BarStatus()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Area yang tidak terpotong untuk enam sumber.
Finder _areaSumber() => find
    .ancestor(of: find.text('Status swing'), matching: find.byType(ClipRect))
    .first;

/// Tepi kanan area sumber.
double _tepiPotong(WidgetTester tester) => tester.getRect(_areaSumber()).right;

/// Teks tag (diawali bentuk ● ◐ ◔ ○ …) di dalam area sumber.
List<Text> _tagSumber(WidgetTester tester) => [
  for (final t in tester.widgetList<Text>(
    find.descendant(of: _areaSumber(), matching: find.byType(Text)),
  ))
    if (RegExp(r'^[●◐◔○…] ').hasMatch(t.data ?? '')) t,
];

bool _utuh(WidgetTester tester, String teks) {
  final p = tester.renderObject<RenderParagraph>(
    find.descendant(of: find.text(teks), matching: find.byType(RichText)),
  );
  return p.size.width >= p.getMaxIntrinsicWidth(double.infinity) - 0.5 &&
      tester.getRect(find.text(teks)).right <= _tepiPotong(tester) + 0.5;
}

void _periksaNamaDanTag(WidgetTester tester) {
  final tepi = _tepiPotong(tester);
  for (final nama in _namaSumber) {
    expect(
      tester.getRect(find.text(nama)).right,
      lessThanOrEqualTo(tepi),
      reason: 'nama $nama terpotong',
    );
  }
  final tag = _tagSumber(tester);
  expect(tag, hasLength(_namaSumber.length));
  for (final t in tag) {
    expect(
      tester.getRect(find.byWidget(t)).right,
      lessThanOrEqualTo(tepi),
      reason: 'tag ${t.data} terpotong',
    );
  }
}

void main() {
  setUpAll(() async {
    for (final keluarga in ['Sans', 'Mono']) {
      final pemuat = FontLoader('IBMPlex$keluarga');
      for (final tebal in ['Regular', 'Medium', 'SemiBold']) {
        final isi = File('assets/fonts/IBMPlex$keluarga-$tebal.ttf')
            .readAsBytesSync();
        pemuat.addFont(Future.value(ByteData.sublistView(isi)));
      }
      await pemuat.load();
    }
  });

  const keterangan = [
    'Contoh · 17 Nov',
    'tidak berlaku',
    'diambil 17 Nov',
    'terakhir 13 Nov',
    'dievaluasi 17 Nov',
  ];

  // 1424 = area isi jendela awal 1440.
  for (final lebar in <double>[
    1400,
    1424,
    1440,
    1535,
    1536,
    1699,
    1700,
    1920,
  ]) {
    testWidgets('lebar $lebar: enam sumber utuh', (tester) async {
      await _pasang(tester, lebar);
      _periksaNamaDanTag(tester);
      for (final ket in keterangan) {
        expect(_utuh(tester, ket), isTrue, reason: '"$ket" terpotong');
      }
      expect(find.text('● SIAP'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  // 1264 = area isi jendela minimum 1280. Keterangan tidak muat semua: yang
  // paling kanan mengalah, nama dan tag tetap utuh.
  for (final lebar in <double>[1264, 1280, 1366]) {
    testWidgets('lebar $lebar: hanya keterangan kanan yang pendek', (
      tester,
    ) async {
      await _pasang(tester, lebar);
      _periksaNamaDanTag(tester);
      for (final ket in keterangan.take(3)) {
        expect(_utuh(tester, ket), isTrue, reason: '"$ket" terpotong');
      }
      for (final ket in keterangan.skip(3)) {
        expect(
          tester.getRect(find.text(ket)).right,
          lessThanOrEqualTo(_tepiPotong(tester) + 0.5),
          reason: '"$ket" keluar area',
        );
      }
      expect(tester.takeException(), isNull);
    });
  }

  // Tag Claude Code terpanjang.
  for (final lebar in <double>[1424, 1440, 1536]) {
    testWidgets('lebar $lebar, KUOTA HABIS: enam sumber utuh', (tester) async {
      await _pasang(
        tester,
        lebar,
        tambahan: [
          analisaBRepositoryProvider.overrideWithValue(
            TokoAnalisaUji(terpakai: 10),
          ),
        ],
      );
      expect(find.text('○ KUOTA HABIS'), findsOneWidget);
      _periksaNamaDanTag(tester);
      expect(_utuh(tester, 'dievaluasi 17 Nov'), isTrue);
    });
  }

  testWidgets('keterangan panjang: hanya keterangan yang dipendekkan', (
    tester,
  ) async {
    const panjang = 'dievaluasi 17 Nov · tertinggal 12 hari bursa';
    final status = AsyncData(
      SumberStatus(
        status: FreshnessStatus.basi,
        tanggalData: DateTime.utc(2026, 11, 17),
        keterangan: panjang,
      ),
    );
    await _pasang(
      tester,
      1264,
      tambahan: [
        for (final p in [
          statusHargaProvider,
          statusMlProvider,
          statusBrokerProvider,
          statusSumberBeritaProvider,
          statusAnalisaProvider,
          statusSwingProvider,
        ])
          p.overrideWithValue(status),
      ],
    );
    _periksaNamaDanTag(tester);
    final tepi = _tepiPotong(tester);
    for (var i = 0; i < _namaSumber.length; i++) {
      expect(
        tester.getRect(find.text(panjang).at(i)).right,
        lessThanOrEqualTo(tepi + 0.5),
      );
    }
    // Teks utuh tetap bisa dibaca lewat tooltip.
    expect(
      find.byWidgetPredicate((w) => w is Tooltip && w.message == panjang),
      findsWidgets,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('versi yang disembunyikan ada di tooltip Claude Code', (
    tester,
  ) async {
    await _pasang(tester, 1424);
    expect(find.textContaining('zyStock v'), findsNothing);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Tooltip &&
            (w.message ?? '').contains('zyStock v') &&
            (w.message ?? '').contains('Flutter '),
      ),
      findsOneWidget,
    );
  });
}
