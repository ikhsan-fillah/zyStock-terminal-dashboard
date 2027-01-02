// H2: Net per hari empat grafik (HB5 sampai HB9).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/berita/hari_bursa.dart';
import 'package:zystock/core/seluler/broker_hp.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/broker_models.dart';
import 'package:zystock/data/repositories/broker_lanjutan_repository_contoh.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/seluler/grafik_net_hp.dart';
import 'package:zystock/features/seluler/panel_net_harian_hp.dart';
import 'package:zystock/features/utama/data_utama.dart';
import 'package:zystock/ui/tema_seluler/komponen_seluler.dart';

import 'pasang_seluler.dart';

/// Rabu, 23 Des 2026.
final DateTime _acuan = DateTime.utc(2026, 12, 23);

DateTime _des(int d) => DateTime.utc(2026, 12, d);

/// 30 hari bursa sampai acuan, dengan hari khusus: 10 Des bolong, 11 Des
/// janggal, 18 Des perlu cek, 22 Des nol sungguhan.
List<NetHarianBroker> _data({int hari = 30, bool asing = true}) => [
  for (final t in hariBursaTerakhir(_acuan, hari))
    if (t != _des(10))
      t == _des(23)
          ? NetHarianBroker(
              tanggal: t,
              netSemuaLot: -831,
              netAsingLot: asing ? -1158 : null,
              netBigPct: -13.6,
              netRitelPct: 1.6,
            )
          : t == _des(22)
          ? NetHarianBroker(
              tanggal: t,
              netSemuaLot: 0,
              netAsingLot: asing ? 0 : null,
              netBigPct: 0,
              netRitelPct: 0,
            )
          : NetHarianBroker(
              tanggal: t,
              netSemuaLot: t == _des(11) ? null : 12000,
              netAsingLot: asing ? 4000 : null,
              netBigPct: 8,
              netRitelPct: -4,
              lengkap: t != _des(18),
              janggal: t == _des(11),
            ),
];

class _Lanjutan extends BrokerLanjutanRepositoryContoh {
  _Lanjutan(this.isi);

  final Map<String, List<NetHarianBroker>> isi;

  @override
  Future<List<NetHarianBroker>> netHarian(
    String ticker, {
    int hari = 30,
  }) async => isi[ticker] ?? const [];
}

Future<void> _buka(
  WidgetTester tester, {
  Map<String, List<NetHarianBroker>>? isi,
  double lebar = 412,
  double skala = 1,
}) async {
  tester.view.physicalSize = Size(lebar, 4000);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = skala;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(konfigContoh),
        brokerLanjutanRepositoryProvider.overrideWithValue(
          _Lanjutan(isi ?? {'BBCA': _data()}),
        ),
        tanggalAcuanProvider.overrideWithValue(_acuan),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Consumer(
              builder: (_, ref, _) =>
                  NetHarianHp(kode: ref.watch(sahamTerpilihProvider)),
            ),
          ),
        ),
      ),
    ),
  );
  _pilihSaham(tester, 'BBCA');
  await tester.pumpAndSettle();
}

void _pilihSaham(WidgetTester tester, String kode) =>
    ProviderScope.containerOf(tester.element(find.byType(NetHarianHp)))
        .read(sahamTerpilihProvider.notifier)
        .pilih(kode);

Finder _seri(SeriNetHp g) => find.byKey(ValueKey('net-seri-${g.name}'));

Finder _nilai(SeriNetHp g, String teks) =>
    find.descendant(of: _seri(g), matching: find.text(teks));

PainterNetHp _painter(WidgetTester tester, SeriNetHp g) =>
    tester
            .widget<CustomPaint>(find.byKey(ValueKey('net-grafik-${g.name}')))
            .painter!
        as PainterNetHp;

Future<void> _tekan(WidgetTester tester, String label) async {
  await tester.tap(find.bySemanticsLabel(label));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('bawaan 15 hari, hari terakhir, empat grafik', (tester) async {
    await _buka(tester);
    expect(find.text('Net per hari'), findsOneWidget);
    expect(find.text('13 dari 15 hari terisi'), findsOneWidget);
    expect(
      tester.widget<TagStatus>(find.byType(TagStatus)).status,
      FreshnessStatus.sebagian,
    );
    expect(find.text('Rabu, 23 Des 2026'), findsOneWidget);
    expect(_nilai(SeriNetHp.semua, '−831'), findsOneWidget);
    expect(_nilai(SeriNetHp.asing, '−1.158'), findsOneWidget);
    expect(_nilai(SeriNetHp.big, '−13,6%'), findsOneWidget);
    expect(_nilai(SeriNetHp.ritel, '+1,6%'), findsOneWidget);
    expect(find.text('3 Des'), findsOneWidget);
    expect(find.text('23 Des'), findsOneWidget);
    expect(find.text(teksSkalaNetHp(20000, 20)), findsOneWidget);
    expect(find.text('perlu cek, tetap dihitung'), findsOneWidget);
    expect(find.text('hari bolong'), findsOneWidget);
    expect(find.text('janggal, tidak dihitung'), findsOneWidget);
  });

  testWidgets('dua grafik lot satu skala, dua grafik persen satu skala', (
    tester,
  ) async {
    await _buka(tester);
    expect(_painter(tester, SeriNetHp.semua).skala, 20000);
    expect(_painter(tester, SeriNetHp.asing).skala, 20000);
    expect(_painter(tester, SeriNetHp.big).skala, 20);
    expect(_painter(tester, SeriNetHp.ritel).skala, 20);
  });

  testWidgets('penanda hari sampai ke grafik', (tester) async {
    await _buka(tester);
    final p = _painter(tester, SeriNetHp.semua);
    expect(p.tanda.where((t) => t == TandaNetHp.bolong), hasLength(1));
    expect(p.tanda.where((t) => t == TandaNetHp.janggal), hasLength(1));
    expect(p.tanda.where((t) => t == TandaNetHp.perluCek), hasLength(1));
    // Bolong dan janggal tidak punya batang, bukan 0.
    expect(p.nilai.where((v) => v == null), hasLength(2));
  });

  testWidgets('pilihan 5 dan 30 hari', (tester) async {
    await _buka(tester);
    await _tekan(tester, 'Net per hari 5 hari');
    expect(find.text('5 dari 5 hari terisi'), findsOneWidget);
    expect(find.text('17 Des'), findsOneWidget);
    expect(_painter(tester, SeriNetHp.semua).nilai, hasLength(5));
    await _tekan(tester, 'Net per hari 30 hari');
    expect(find.text('28 dari 30 hari terisi'), findsOneWidget);
    expect(find.text('12 Nov'), findsOneWidget);
    expect(_painter(tester, SeriNetHp.semua).nilai, hasLength(30));
  });

  testWidgets('panah menggeser keempat grafik dan berhenti di ujung', (
    tester,
  ) async {
    await _buka(tester);
    await _tekan(tester, 'Net per hari 5 hari');
    await _tekan(tester, 'Hari berikutnya');
    expect(find.text('Rabu, 23 Des 2026'), findsOneWidget);
    await _tekan(tester, 'Hari sebelumnya');
    expect(find.text('Selasa, 22 Des 2026'), findsOneWidget);
    // Nol sungguhan ditulis 0 di keempatnya.
    expect(_nilai(SeriNetHp.semua, '0'), findsOneWidget);
    expect(_nilai(SeriNetHp.asing, '0'), findsOneWidget);
    expect(_nilai(SeriNetHp.big, '0%'), findsOneWidget);
    expect(_nilai(SeriNetHp.ritel, '0%'), findsOneWidget);
    for (var i = 0; i < 6; i++) {
      await _tekan(tester, 'Hari sebelumnya');
    }
    expect(find.text('Kamis, 17 Des 2026'), findsOneWidget);
    for (final g in SeriNetHp.values) {
      expect(_painter(tester, g).sorot, 0, reason: g.name);
    }
  });

  testWidgets('ketuk kolom memilih hari itu di empat grafik', (tester) async {
    await _buka(tester);
    final kotak = tester.getRect(find.byKey(const ValueKey('net-grafik-big')));
    await tester.tapAt(
      Offset(kotak.left + kotak.width / 15 * 0.5, kotak.center.dy),
    );
    await tester.pumpAndSettle();
    expect(find.text('Kamis, 3 Des 2026'), findsOneWidget);
    for (final g in SeriNetHp.values) {
      expect(_painter(tester, g).sorot, 0, reason: g.name);
    }
    // Ganti rentang: kembali ke hari terakhir.
    await _tekan(tester, 'Net per hari 30 hari');
    expect(find.text('Rabu, 23 Des 2026'), findsOneWidget);
  });

  testWidgets('hari bolong dan janggal ditulis, bukan 0', (tester) async {
    await _buka(tester);
    final kotak = tester.getRect(
      find.byKey(const ValueKey('net-grafik-semua')),
    );
    Future<void> ketuk(int kolom) async {
      await tester.tapAt(
        Offset(kotak.left + kotak.width / 15 * (kolom + 0.5), kotak.center.dy),
      );
      await tester.pumpAndSettle();
    }

    await ketuk(5);
    expect(find.text('Kamis, 10 Des 2026'), findsOneWidget);
    for (final g in SeriNetHp.values) {
      expect(_nilai(g, 'bolong'), findsOneWidget, reason: g.name);
    }
    await ketuk(6);
    expect(_nilai(SeriNetHp.semua, 'janggal'), findsOneWidget);
    expect(_nilai(SeriNetHp.asing, '+4.000'), findsOneWidget);
    await ketuk(11);
    expect(find.text('Jumat, 18 Des 2026'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'Grafik Semua broker, Jumat, 18 Des 2026: +12.000 lot, perlu cek',
      ),
      findsOneWidget,
    );
  });

  testWidgets('ganti saham: kembali ke hari terakhir', (tester) async {
    await _buka(tester, isi: {'BBCA': _data(), 'BBRI': _data()});
    await _tekan(tester, 'Hari sebelumnya');
    expect(find.text('Selasa, 22 Des 2026'), findsOneWidget);
    _pilihSaham(tester, 'BBRI');
    await tester.pumpAndSettle();
    _pilihSaham(tester, 'BBCA');
    await tester.pumpAndSettle();
    expect(find.text('Rabu, 23 Des 2026'), findsOneWidget);
  });

  testWidgets('net asing kosong: alasan ditulis, tiga grafik', (tester) async {
    await _buka(tester, isi: {'BBCA': _data(asing: false)});
    expect(
      find.text('Net asing: - (butuh tangkapan filter Foreign).'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('net-grafik-asing')), findsNothing);
    expect(find.byKey(const ValueKey('net-grafik-big')), findsOneWidget);
  });

  testWidgets('data lebih sedikit dari rentang', (tester) async {
    await _buka(tester, isi: {'BBCA': _data(hari: 4)});
    expect(find.text('4 dari 15 hari terisi'), findsOneWidget);
    expect(_painter(tester, SeriNetHp.semua).nilai, hasLength(4));
    expect(find.text('18 Des'), findsOneWidget);
  });

  testWidgets('belum ada data: kosong, tanpa angka 0', (tester) async {
    await _buka(tester, isi: {'BBCA': const []});
    expect(
      find.text('Belum ada ringkasan broker harian untuk saham ini.'),
      findsOneWidget,
    );
    expect(
      tester.widget<TagStatus>(find.byType(TagStatus)).status,
      FreshnessStatus.kosong,
    );
    expect(find.text('0'), findsNothing);
    expect(
      find.byType(CustomPaint).evaluate().where((e) {
        return (e.widget as CustomPaint).painter is PainterNetHp;
      }),
      isEmpty,
    );
  });

  for (final skala in const [1.0, 1.3, 2.0]) {
    testWidgets('360 px teks ${skala}x tanpa overflow', (tester) async {
      await _buka(tester, lebar: 360, skala: skala);
      await _tekan(tester, 'Net per hari 30 hari');
      expect(tester.takeException(), isNull);
      expect(find.text('Rabu, 23 Des 2026'), findsOneWidget);
    });
  }
}
