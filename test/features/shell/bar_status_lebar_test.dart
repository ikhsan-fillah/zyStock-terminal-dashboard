/// Geometri bar status dengan font asli IBM Plex (DD28, DD29): bila tidak muat,
/// keterangan disembunyikan dulu, lalu nama dipendekkan; simbol dan kata status
/// tidak pernah disembunyikan. `find.text` juga menemukan widget yang
/// terpotong, jadi di sini yang diperiksa adalah letak dan lebarnya.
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
import 'package:zystock/ui/tema/zy_colors.dart';
import 'package:zystock/ui/tema/zy_theme.dart';

import '../../desain/kotak_uji.dart';

import '../swing/analisa_b/fake_analisa_b.dart';
import 'fake_harga.dart';

const _namaSumber = [
  'Harga siang',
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
      child: MaterialApp(
        theme: buatTemaZy(), // jarak huruf sama dengan app
        home: const Scaffold(
          body: Align(alignment: Alignment.bottomLeft, child: BarStatus()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _nama(String nama) => find.byKey(ValueKey('sumber-$nama'));
Finder _kata(String nama) => find.byKey(ValueKey('status-$nama'));
Finder _ket(String nama) => find.byKey(ValueKey('ket-$nama'));

/// Area yang tidak terpotong untuk enam sumber.
Finder _areaSumber() => find
    .ancestor(of: _nama('Status swing'), matching: find.byType(ClipRect))
    .first;

/// Tepi kanan area sumber.
double _tepiPotong(WidgetTester tester) => tester.getRect(_areaSumber()).right;

bool _utuh(WidgetTester tester, Finder teks) {
  final p = tester.renderObject<RenderParagraph>(
    find.descendant(of: teks, matching: find.byType(RichText)),
  );
  return p.size.width >= p.getMaxIntrinsicWidth(double.infinity) - 0.5 &&
      tester.getRect(teks).right <= _tepiPotong(tester) + 0.5;
}

/// Simbol dan kata status tidak pernah terpotong atau hilang (DD29).
void _periksaStatus(WidgetTester tester) {
  final tepi = _tepiPotong(tester);
  for (final nama in _namaSumber) {
    final teks = find.descendant(of: _kata(nama), matching: find.byType(Text));
    expect(teks, findsNWidgets(2), reason: '$nama: simbol dan kata');
    expect(
      tester.getRect(_kata(nama)).right,
      lessThanOrEqualTo(tepi + 0.5),
      reason: 'status $nama terpotong',
    );
  }
}

/// Keterangan sumber: utuh, atau disembunyikan seluruhnya.
List<bool> _ketTampil(WidgetTester tester) => [
  for (final nama in _namaSumber)
    if (_ket(nama).evaluate().isNotEmpty) tester.getSize(_ket(nama)).width > 0,
];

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

  testWidgets('1440: tinggi 28, letak kiri dan versi sesuai kanvas', (
    tester,
  ) async {
    await _pasang(tester, 1440);
    final kotak = {
      for (final k in bacaKotak('03-bar-status')) k.panel: k.kotak,
    };
    expect(
      tester.getSize(find.byType(BarStatus)).height,
      kotak['Bar status']!.height,
    );
    // LB1: "Harga siang" paling kiri.
    expect(
      tester.getRect(_nama('Harga siang')).left,
      closeTo(kotak['Sumber pertama']!.left, 1),
    );
    final versi = tester.getRect(find.textContaining('zyStock v'));
    expect(versi.right, closeTo(kotak['Versi']!.right, 1));
    // Jarak antar sumber 20 px.
    expect(
      tester.getRect(_nama('ML')).left - tester.getRect(_ket('Harga')).right,
      closeTo(20, 1),
    );
    expect(find.text('KESEGARAN DATA'), findsNothing);
    expect(
      find.byWidgetPredicate(
        (w) => w is Tooltip && (w.message ?? '').startsWith('Flutter '),
      ),
      findsOneWidget,
    );
  });

  testWidgets('1440: letak tiap sumber sesuai kanvas 03-bar-status', (
    tester,
  ) async {
    // Status dan keterangan sama dengan contoh di kanvas.
    final contoh = <Provider<StatusSumberAsync>, (FreshnessStatus, String)>{
      statusSiangBarProvider: (FreshnessStatus.segar, '13.38'),
      statusHargaProvider: (FreshnessStatus.segar, '23 Des'),
      statusMlProvider: (FreshnessStatus.segar, '23 Des'),
      statusBrokerProvider: (FreshnessStatus.sebagian, '3 dari 4'),
      statusSumberBeritaProvider: (FreshnessStatus.segar, '23 Des'),
      statusAnalisaProvider: (FreshnessStatus.basi, '27 Nov'),
      statusSwingProvider: (FreshnessStatus.segar, '23 Des'),
    };
    await _pasang(
      tester,
      1440,
      tambahan: [
        for (final MapEntry(key: p, value: (st, ket)) in contoh.entries)
          p.overrideWithValue(
            AsyncData(SumberStatus(status: st, keterangan: ket)),
          ),
      ],
    );
    // x dari ukuran/03-bar-status-lima-status.md paket BUY SELL.
    const kiri = {
      'Harga siang': 12.0,
      'Harga': 180.7,
      'ML': 326.0,
      'Broker': 456.1,
      'Berita': 636.8,
      'Analisa Claude': 782.8,
      'Status swing': 967.1,
    };
    for (final nama in _namaSumber) {
      expect(
        tester.getRect(_nama(nama)).left,
        closeTo(kiri[nama]!, 1),
        reason: nama,
      );
    }
  });

  testWidgets('tiap sumber: nama, simbol, kata kecil, keterangan', (
    tester,
  ) async {
    await _pasang(tester, 1920);
    for (final nama in _namaSumber) {
      expect(tester.widget<Text>(_nama(nama)).data, nama);
      final teks = [
        for (final t in tester.widgetList<Text>(
          find.descendant(of: _kata(nama), matching: find.byType(Text)),
        ))
          t.data!,
      ];
      expect(teks[0], anyOf('●', '◐', '◔', '○'));
      expect(teks[1], teks[1].toLowerCase());
    }
    expect(_ketTampil(tester), everyElement(isTrue));
  });

  // 1424 = area isi jendela awal 1440.
  for (final lebar in <double>[1424, 1440, 1700, 1920]) {
    testWidgets('lebar $lebar: nama dan status utuh, keterangan utuh atau '
        'hilang dari kanan', (tester) async {
      await _pasang(tester, lebar);
      _periksaStatus(tester);
      for (final nama in _namaSumber) {
        expect(_utuh(tester, _nama(nama)), isTrue, reason: nama);
        if (_ket(nama).evaluate().isNotEmpty &&
            tester.getSize(_ket(nama)).width > 0) {
          expect(_utuh(tester, _ket(nama)), isTrue, reason: 'ket $nama');
        }
      }
      final tampil = _ketTampil(tester);
      // Yang hilang selalu yang paling kanan.
      expect(tampil, [...tampil]..sort((a, b) => a == b ? 0 : (a ? -1 : 1)));
      expect(find.text('● SIAP'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('sempit: semua keterangan hilang sebelum nama dipendekkan', (
    tester,
  ) async {
    await _pasang(tester, 1080);
    _periksaStatus(tester);
    for (final nama in _namaSumber) {
      expect(_utuh(tester, _nama(nama)), isTrue, reason: nama);
    }
    expect(_ketTampil(tester), contains(isFalse));

    await _pasang(tester, 920);
    _periksaStatus(tester);
    expect(_ketTampil(tester), everyElement(isFalse));
    expect(
      _namaSumber.where((n) => !_utuh(tester, _nama(n))),
      isNotEmpty,
      reason: 'nama dipendekkan setelah keterangan habis',
    );
    expect(tester.takeException(), isNull);
  });

  // Tag Claude Code terpanjang.
  for (final lebar in <double>[1424, 1440, 1536]) {
    testWidgets('lebar $lebar, KUOTA HABIS: nama dan status utuh', (
      tester,
    ) async {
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
      _periksaStatus(tester);
      for (final nama in _namaSumber) {
        expect(_utuh(tester, _nama(nama)), isTrue, reason: nama);
      }
    });
  }

  testWidgets('keterangan yang hilang tetap terbaca lewat tooltip nama', (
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
    _periksaStatus(tester);
    expect(_ketTampil(tester), contains(isFalse));
    expect(find.byTooltip('Status swing: basi · $panjang'), findsOneWidget);
    expect(
      tester
          .widget<Text>(
            find.descendant(of: _kata('Harga'), matching: find.text('basi')),
          )
          .style!
          .color,
      ZyColors.tagNegFg,
    );
    expect(tester.takeException(), isNull);
  });
}
