import 'dart:async';
import 'dart:ui' show SemanticsRole, Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/app.dart';
import 'package:zystock/bersama/jam.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/pemindai/jenuh_bawah.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/repositories/harga_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/detail/jenuh_bawah/tab_jenuh_bawah.dart';
import 'package:zystock/features/detail/jenuh_bawah/tag_jenuh_harga.dart';
import 'package:zystock/features/detail/layar_detail.dart';
import 'package:zystock/features/detail/tab_detail.dart';
import 'package:zystock/ui/komponen/penanda_jenuh.dart';
import 'package:zystock/ui/komponen/zy_panel.dart';
import 'package:zystock/ui/tema/zy_scroll_behavior.dart';
import 'package:zystock/ui/tema/zy_theme.dart';

import 'bantu_jenuh.dart';

class _Terpilih extends SahamTerpilihNotifier {
  _Terpilih(this.kode);

  final String kode;

  @override
  String build() => kode;
}

/// Harga yang tidak pernah selesai dibaca (keadaan memuat).
class _HargaMenggantung extends HargaJenuh {
  _HargaMenggantung() : super(const {});

  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) =>
      Completer<List<PriceBar>>().future;
}

/// Rabu 23 Des 2026 21.00 WIB: sama dengan bar terakhir contoh ADRO dan GOTO.
final _kini = DateTime.utc(2026, 12, 23, 14);

const _kodeUji = 'ADRO';

List<Override> _timpa(HargaRepository harga, String kode, DateTime? kini) => [
  appConfigProvider.overrideWithValue(
    const AppConfig(
      supabaseUrl: '',
      supabasePublishableKey: '',
      modeMentah: 'sample',
    ),
  ),
  hargaRepositoryProvider.overrideWithValue(harga),
  sahamTerpilihProvider.overrideWith(() => _Terpilih(kode)),
  waktuSekarangProvider.overrideWithValue(kini ?? _kini),
];

/// Memasang tab saja, selebar isi halaman Detail.
Future<void> _pasang(
  WidgetTester tester,
  List<PriceBar> bar, {
  List<PriceBar>? ihsg,
  HargaRepository? harga,
  String kode = _kodeUji,
  DateTime? kini,
  double lebar = 1268,
  bool dimatikan = false,
  bool tunggu = true,
}) async {
  tester.view.physicalSize = Size(lebar, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ..._timpa(
          harga ?? HargaJenuh({kode: bar, '^JKSE': ihsg ?? barIhsg()}),
          kode,
          kini,
        ),
        if (dimatikan) jenuhBawahDimatikanProvider.overrideWithValue(true),
      ],
      child: MaterialApp(
        theme: buatTemaZy(),
        scrollBehavior: const ZyScrollBehavior(),
        home: const Scaffold(
          body: SingleChildScrollView(child: TabJenuhBawah()),
        ),
      ),
    ),
  );
  if (tunggu) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

/// Membuka Detail di app utuh.
Future<void> _bukaDetail(
  WidgetTester tester,
  List<PriceBar> bar, {
  Size ukuran = const Size(1440, 2000),
}) async {
  tester.view.physicalSize = ukuran;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: _timpa(
        HargaJenuh({'BBCA': bar, '^JKSE': barIhsg()}),
        'BBCA',
        null,
      ),
      child: const ZyStockApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Detail saham'));
  await tester.pumpAndSettle();
}

Finder _tab(String label) => find.descendant(
  of: find.byType(BilahTabDetail),
  matching: find.text(label),
);

TabDetail _tabAktif(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(LayarDetail)))
        .read(tabDetailProvider);

/// Semua teks yang tampil di dalam tab.
List<String> _teks(WidgetTester tester) => [
  for (final t in tester.widgetList<Text>(
    find.descendant(
      of: find.byType(TabJenuhBawah),
      matching: find.byType(Text),
    ),
  ))
    t.data ?? t.textSpan?.toPlainText() ?? '',
];

Finder _panel(String judul) =>
    find.ancestor(of: find.text(judul), matching: find.byType(ZyPanel));

void main() {
  group('JB12: tiap kondisi', () {
    testWidgets('Pantau', (t) async {
      final bar = barBerakhir('GOTO', KondisiJenuh.pantau);
      final h = hitungJenuhBawah(bar).terakhir!;
      await _pasang(t, bar, kode: 'GOTO');
      expect(find.text('Kondisi sekarang · GOTO'), findsOneWidget);
      expect(find.text('◇ Pantau'), findsWidgets);
      expect(find.text('hari ke-${h.umurBar} dari 5'), findsOneWidget);
      expect(
        find.text(
          'Harga jenuh bawah dan dekat support. Belum ada tanda berbalik.',
        ),
        findsOneWidget,
      );
      for (final s in [
        kalimatKondisiJenuh,
        'Support',
        'Tutup',
        'Jarak ke support',
        'Syarat',
        'Pantau',
        'Berbalik',
        'Riwayat 60 hari bursa',
        'Mulai',
        'Kondisi',
        'Lama',
        'dihitung hari ini',
      ]) {
        expect(find.text(s), findsWidgets, reason: s);
      }
      expect(find.textContaining('terpenuhi '), findsOneWidget);
      expect(find.text('✓'), findsAtLeastNWidgets(3));
      expect(find.text('–'), findsWidgets);
      expect(t.takeException(), isNull);
    });

    testWidgets('Berbalik: 3 dari 3 dan dua kelompok terpenuhi', (t) async {
      await _pasang(t, barBerakhir('ADRO', KondisiJenuh.berbalik, umur: 2));
      expect(find.text('◆ Berbalik'), findsWidgets);
      expect(find.text('sejak 2 hari bursa lalu'), findsOneWidget);
      expect(find.textContaining('terpenuhi '), findsNWidgets(2));
      expect(find.text('✓'), findsNWidgets(6));
      expect(find.text('–'), findsNothing);
    });

    testWidgets('Batal', (t) async {
      await _pasang(t, barBerakhir('BMRI', KondisiJenuh.batal), kode: 'BMRI');
      expect(find.text('✕ Batal'), findsWidgets);
      expect(
        find.text(
          'Harga menutup di bawah support. Hitungan mulai lagi dari awal.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('tidak ada kondisi', (t) async {
      await _pasang(
        t,
        barContoh('BBRI'),
        kode: 'BBRI',
        kini: DateTime.utc(2025, 12, 10, 14),
      );
      expect(find.text('Tidak ada kondisi'), findsOneWidget);
      expect(
        find.text(
          'Syarat Pantau belum terpenuhi, atau masa berlakunya sudah lewat.',
        ),
        findsOneWidget,
      );
      // Support dan jarak tidak ada: "-", bukan 0.
      expect(
        find.descendant(
          of: _panel('Kondisi sekarang · BBRI'),
          matching: find.text('-'),
        ),
        findsNWidgets(2),
      );
      expect(find.text('dihitung hari ini'), findsNWidgets(2));
    });

    testWidgets('riwayat digabung: satu baris per kelompok, terbaru dulu', (
      t,
    ) async {
      await _pasang(t, barContoh('ADRO'));
      final r = hitungJenuhBawah(barContoh('ADRO'));
      var kelompok = 0;
      final jendela = r.hari.sublist(r.hari.length - 60);
      for (var i = 0; i < jendela.length; i++) {
        final k = jendela[i].kondisi;
        if (k != null && (i == 0 || jendela[i - 1].kondisi != k)) kelompok++;
      }
      expect(kelompok, greaterThan(1));
      expect(
        find.byWidgetPredicate((w) {
          final k = w.key;
          return k is ValueKey<String> && k.value.startsWith('riwayat-jenuh-');
        }),
        findsNWidgets(kelompok),
      );
    });

    testWidgets('riwayat kosong', (t) async {
      final naik = [
        for (var i = 0; i < 400; i++)
          PriceBar(
            ticker: _kodeUji,
            tradeDate: DateTime.utc(2025).add(Duration(days: i)),
            open: 1000.0 + i,
            high: 1001.0 + i,
            low: 999.0 + i,
            close: 1000.0 + i,
            volume: 1000,
          ),
      ];
      await _pasang(t, naik, kini: DateTime.utc(2026, 2, 4, 14));
      expect(
        find.text('0 kondisi dalam 60 hari bursa terakhir.'),
        findsOneWidget,
      );
    });
  });

  group('JB13: IHSG', () {
    final bar = barContoh('ADRO');

    testWidgets('di atas MA20', (t) async {
      await _pasang(t, bar, ihsg: barIhsg(kini: 7100));
      expect(find.text('IHSG 7.100, di atas MA20 (7.005).'), findsOneWidget);
    });

    testWidgets('di bawah MA20 dan di bawah terendah 20 hari', (t) async {
      await _pasang(t, bar, ihsg: barIhsg(kini: 6900));
      expect(
        find.text('! IHSG 6.900, di bawah MA20 (6.995). Pasar sedang lemah.'),
        findsOneWidget,
      );
      expect(
        find.text('! IHSG 6.900, tutup di bawah terendah 20 hari.'),
        findsOneWidget,
      );
      // Tidak mengubah kondisi saham.
      expect(find.text('◆ Berbalik'), findsWidgets);
    });

    testWidgets('belum terbaca: "-"', (t) async {
      await _pasang(
        t,
        bar,
        harga: HargaJenuh({_kodeUji: bar}, gagal: {'^JKSE'}),
      );
      expect(find.byKey(const ValueKey('ihsg-jenuh')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('ihsg-jenuh')),
          matching: find.text('-'),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('IHSG'), findsNothing);
    });
  });

  group('JB20: lima status', () {
    testWidgets('segar', (t) async {
      await _pasang(t, barContoh('ADRO'));
      expect(find.textContaining('SEGAR'), findsOneWidget);
      expect(find.text('23 Des 2026'), findsWidgets);
    });

    testWidgets('basi: hasil tetap tampil dengan tanggalnya', (t) async {
      await _pasang(t, barContoh('ADRO'), kini: DateTime.utc(2026, 12, 29, 14));
      expect(find.textContaining('BASI · '), findsOneWidget);
      expect(find.text('◆ Berbalik'), findsWidgets);
      expect(find.text('dihitung hari ini'), findsNothing);
    });

    testWidgets('sebagian: riwayat belum 60 hari', (t) async {
      final bar = barContoh('ADRO').sublist(100);
      final n = hitungJenuhBawah(bar).hari.length;
      expect(n, lessThan(60));
      await _pasang(t, bar);
      expect(find.textContaining('SEBAGIAN'), findsOneWidget);
      expect(
        find.text('Baru $n dari 60 hari bursa yang bisa dihitung.'),
        findsOneWidget,
      );
    });

    testWidgets('kosong: saham dengan 120 bar', (t) async {
      await _pasang(t, barContoh('ADRO').sublist(300));
      expect(find.text('Jenuh bawah · ADRO'), findsOneWidget);
      expect(find.text('Jenuh bawah belum dihitung'), findsOneWidget);
      expect(find.text('Butuh 286 hari data, baru ada 120.'), findsOneWidget);
      expect(find.textContaining('KOSONG'), findsOneWidget);
      expect(find.text(kalimatKondisiJenuh), findsOneWidget);
      expect(find.text('Tidak ada kondisi'), findsNothing);
      expect(t.getSize(find.byType(ZyPanel)).height, 420);
    });

    testWidgets('kosong: tanpa data sama sekali', (t) async {
      await _pasang(t, const []);
      expect(find.text('Butuh 286 hari data, baru ada 0.'), findsOneWidget);
    });

    testWidgets('dimatikan', (t) async {
      await _pasang(t, barContoh('ADRO'), dimatikan: true);
      expect(find.textContaining('DIMATIKAN'), findsOneWidget);
      expect(find.text('Jenuh bawah dimatikan'), findsOneWidget);
      expect(find.text(kalimatKondisiJenuh), findsOneWidget);
    });

    testWidgets('memuat', (t) async {
      await _pasang(t, const [], harga: _HargaMenggantung(), tunggu: false);
      expect(find.text('Menghitung…'), findsOneWidget);
    });

    testWidgets('gagal, lalu "Coba lagi" membaca ulang', (t) async {
      final harga = HargaJenuh(
        {_kodeUji: barContoh('ADRO'), '^JKSE': barIhsg()},
        gagal: {_kodeUji},
      );
      await _pasang(t, const [], harga: harga);
      expect(find.text('Jenuh bawah gagal dihitung'), findsOneWidget);
      expect(find.textContaining('GAGAL DIBACA'), findsOneWidget);
      harga.gagal = {};
      await t.tap(find.text('Coba lagi'));
      await t.pumpAndSettle();
      expect(find.text('◆ Berbalik'), findsWidgets);
    });
  });

  testWidgets('JB11: "beli" hanya di kalimat wajib', (t) async {
    await _pasang(t, barContoh('ADRO'));
    final semua = _teks(t);
    expect(semua, contains(kalimatKondisiJenuh));
    expect([
      for (final s in semua)
        if (s != kalimatKondisiJenuh && s.toLowerCase().contains('beli')) s,
    ], isEmpty);
  });

  testWidgets('ukuran: 392, sisa, 480, tinggi terkecil 420', (t) async {
    await _pasang(t, barContoh('ADRO'));
    final kiri = t.getSize(_panel('Kondisi sekarang · ADRO'));
    final tengah = t.getSize(_panel('Syarat'));
    final kanan = t.getSize(_panel('Riwayat 60 hari bursa'));
    expect(kiri.width, 392);
    expect(kanan.width, 480);
    expect(tengah.width, 1268 - 392 - 480 - 12);
    expect(kiri.height, greaterThanOrEqualTo(420));
    expect(tengah.height, kiri.height);
    expect(kanan.height, kiri.height);
  });

  testWidgets('lebar terkecil shell dan 1280 tanpa overflow', (t) async {
    for (final lebar in [1068.0, 1268.0]) {
      await _pasang(
        t,
        barBerakhir('ADRO', KondisiJenuh.berbalik, umur: 2),
        lebar: lebar,
      );
      expect(t.takeException(), isNull, reason: '$lebar');
    }
  });

  group('JB12 dan JB15: di layar Detail', () {
    testWidgets('tab kelima; label memuat simbol dan berkata', (t) async {
      final pegangan = t.ensureSemantics();
      await _bukaDetail(t, barBerakhir('GOTO', KondisiJenuh.pantau));
      expect(TabDetail.values.last, TabDetail.buySell);
      expect(_tab('◇ Jenuh bawah'), findsOneWidget);
      final data = t.getSemantics(_tab('◇ Jenuh bawah')).getSemanticsData();
      expect(data.role, SemanticsRole.tab);
      expect(data.label, 'Jenuh bawah, Pantau');
      expect(data.flagsCollection.isSelected, Tristate.isFalse);
      // Watchlist di layar yang sama juga bertooltip "Pantau" (JB16).
      expect(
        find.descendant(
          of: find.byType(BilahTabDetail),
          matching: find.byTooltip('Pantau'),
        ),
        findsOneWidget,
      );
      pegangan.dispose();
    });

    testWidgets('tanpa kondisi: label polos dan tanpa tag', (t) async {
      await _bukaDetail(t, barContoh('BBRI'));
      expect(_tab('Jenuh bawah'), findsOneWidget);
      expect(find.byType(TombolTagJenuh), findsNothing);
      await t.tap(_tab('Jenuh bawah'));
      await t.pumpAndSettle();
      expect(find.byType(TabJenuhBawah), findsOneWidget);
      expect(
        t.widget<Text>(find.byKey(const ValueKey('petunjuk-tab-detail'))).data,
        // DD68 (desain desktop) menambah kalimat "bukan sinyal beli".
        'StochRSI dan MACD jenuh bawah di dekat support, bukan sinyal beli',
      );
      expect(t.takeException(), isNull);
    });

    testWidgets('tag di samping harga membuka tab', (t) async {
      final pegangan = t.ensureSemantics();
      // 900 tinggi: tab ada di bawah layar sampai tag diklik.
      await _bukaDetail(
        t,
        barBerakhir('ADRO', KondisiJenuh.berbalik, umur: 2),
        ukuran: const Size(1440, 900),
      );
      expect(_tabAktif(t), TabDetail.broker);
      final tag = find.byType(TombolTagJenuh);
      expect(tag, findsOneWidget);
      expect(
        find.descendant(of: tag, matching: find.text('◆ Berbalik')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Berbalik. Buka tab Jenuh bawah'),
        findsOneWidget,
      );
      await t.tap(tag);
      await t.pumpAndSettle();
      expect(_tabAktif(t), TabDetail.jenuhBawah);
      expect(find.byType(TabJenuhBawah), findsOneWidget);
      expect(
        t.getTopLeft(find.byType(BilahTabDetail)).dy,
        lessThan(600),
        reason: 'bilah tab digulirkan ke layar',
      );
      expect(t.takeException(), isNull);
      pegangan.dispose();
    });

    testWidgets('enam tab: panah kiri dan kanan berputar', (t) async {
      await _bukaDetail(t, barContoh('ADRO'));
      await t.tap(_tab('Teknikal saham'));
      await t.pumpAndSettle();
      Future<void> tekan(LogicalKeyboardKey k) async {
        await t.sendKeyEvent(k);
        await t.pumpAndSettle();
      }

      await tekan(LogicalKeyboardKey.arrowRight);
      expect(_tabAktif(t), TabDetail.jenuhBawah);
      await tekan(LogicalKeyboardKey.arrowRight);
      expect(_tabAktif(t), TabDetail.buySell); // LB10
      await tekan(LogicalKeyboardKey.arrowRight);
      expect(_tabAktif(t), TabDetail.broker);
      await tekan(LogicalKeyboardKey.arrowLeft);
      expect(_tabAktif(t), TabDetail.buySell); // LB10
      await tekan(LogicalKeyboardKey.arrowLeft);
      expect(_tabAktif(t), TabDetail.jenuhBawah);
      await tekan(LogicalKeyboardKey.arrowLeft);
      expect(_tabAktif(t), TabDetail.teknikalSaham);
    });

    testWidgets('1280 px tanpa overflow, dengan tag dan tab terbuka', (
      t,
    ) async {
      await _bukaDetail(
        t,
        barBerakhir('ADRO', KondisiJenuh.berbalik, umur: 2),
        ukuran: const Size(1280, 800),
      );
      await t.tap(find.byType(TombolTagJenuh));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  });
}
