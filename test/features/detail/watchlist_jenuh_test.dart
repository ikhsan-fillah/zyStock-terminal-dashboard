// JB16. Simbol kondisi jenuh bawah di watchlist Detail.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/pemindai/jenuh_bawah.dart';
import 'package:zystock/core/pemindai/pemindai.dart';
import 'package:zystock/data/models/kondisi_jenuh_harian.dart';
import 'package:zystock/data/repositories/harian_saham_repository.dart';
import 'package:zystock/data/repositories/kondisi_jenuh_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/detail/panel_watchlist_detail.dart';
import 'package:zystock/ui/komponen/penanda_jenuh.dart';
import 'package:zystock/ui/tema/zy_theme.dart';

import '../shell/fake_harga.dart';

final _hari = DateTime.utc(2026, 12, 23);

class _Harian implements HarianSahamRepository {
  const _Harian();

  @override
  Future<List<BarisPemindai>> semua() async => [
    for (final k in ['BBCA', 'BBRI', 'BMRI', 'GOTO'])
      BarisPemindai(kode: k, tanggal: _hari, tutup: 1000),
  ];
}

class _Kondisi implements KondisiJenuhRepository {
  const _Kondisi(this.baris);

  final List<KondisiJenuhHarian> baris;

  @override
  Future<List<KondisiJenuhHarian>> semua() async => baris;
}

KondisiJenuhHarian _j(String kode, KondisiJenuh? k, {DateTime? tanggal}) =>
    KondisiJenuhHarian(
      kode: kode,
      tanggal: tanggal ?? _hari,
      terhitung: true,
      kondisi: k,
      umurBar: k == null ? null : 0,
      support: k == null ? null : 900,
    );

final _isi = [
  _j('BBCA', KondisiJenuh.pantau),
  _j('BMRI', KondisiJenuh.berbalik),
  _j('GOTO', KondisiJenuh.batal),
  _j('BBRI', null),
];

Future<void> _pasang(
  WidgetTester tester,
  List<KondisiJenuhHarian> kondisi,
) async {
  tester.view.physicalSize = const Size(1440, 900);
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
        harianSahamRepositoryProvider.overrideWithValue(const _Harian()),
        kondisiJenuhRepositoryProvider.overrideWithValue(_Kondisi(kondisi)),
      ],
      child: MaterialApp(
        theme: buatTemaZy(),
        home: const Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: lebarWatchlistDetail,
              child: PanelWatchlistDetail(),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _baris(String kode) => find.byWidgetPredicate(
  (w) => w is BarisWatchlistDetail && w.baris.kode == kode,
);

Finder _diBaris(String kode, Finder f) =>
    find.descendant(of: _baris(kode), matching: f);

double _kiriTutup(WidgetTester tester, String kode) =>
    tester.getRect(_diBaris(kode, find.byKey(ValueKey('tutup-$kode')))).left;

void main() {
  testWidgets('simbol di samping kode, dengan tooltip dan label kata', (
    tester,
  ) async {
    await _pasang(tester, _isi);
    for (final (kode, simbol, kata) in [
      ('BBCA', '◇', 'Pantau'),
      ('BMRI', '◆', 'Berbalik'),
      ('GOTO', '✕', 'Batal'),
    ]) {
      final penanda = _diBaris(kode, find.byType(PenandaJenuh));
      expect(penanda, findsOneWidget, reason: kode);
      expect(
        find.descendant(of: penanda, matching: find.text(simbol)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: penanda, matching: find.byTooltip(kata)),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp('^$kode, .*jenuh bawah $kata')),
        findsOneWidget,
        reason: kode,
      );
      expect(
        tester.getRect(penanda).left,
        greaterThanOrEqualTo(
          tester.getRect(_diBaris(kode, find.text(kode))).right,
        ),
      );
    }
    expect(_diBaris('BBRI', find.byType(PenandaJenuh)), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'kode empat huruf tidak terpotong dan kolom lain tidak bergeser',
    (tester) async {
      await _pasang(tester, _isi);
      for (final kode in ['BBCA', 'BMRI', 'GOTO']) {
        final teks = tester.renderObject<RenderParagraph>(
          _diBaris(kode, find.text(kode)),
        );
        expect(teks.didExceedMaxLines, isFalse, reason: kode);
        expect(
          teks.size.width,
          greaterThanOrEqualTo(teks.getMaxIntrinsicWidth(double.infinity)),
          reason: kode,
        );
        // Kolom Tutup sama letaknya dengan baris tanpa simbol.
        expect(_kiriTutup(tester, kode), _kiriTutup(tester, 'BBRI'));
      }
    },
  );

  testWidgets('kolom kode 42 px dan grafik mini 30 px', (tester) async {
    await _pasang(tester, _isi);
    final baris = tester.getRect(_baris('BBRI'));
    final kode = tester.getRect(
      _diBaris('BBRI', find.byKey(const ValueKey('kode-BBRI'))),
    );
    final grafik = tester.getRect(
      _diBaris('BBRI', find.byKey(const ValueKey('grafik-BBRI'))),
    );
    expect(kode.width, 42);
    expect(grafik.width, 30);
    expect(grafik.right - baris.left, 72); // sama dengan 34 + 38 sebelumnya
  });

  testWidgets('tanpa data atau tanggal beda: tanpa simbol', (tester) async {
    await _pasang(tester, const []);
    expect(find.byType(PenandaJenuh), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await _pasang(tester, [
      _j('BBCA', KondisiJenuh.pantau, tanggal: DateTime.utc(2026, 12, 22)),
    ]);
    expect(find.byType(PenandaJenuh), findsNothing);
  });
}
