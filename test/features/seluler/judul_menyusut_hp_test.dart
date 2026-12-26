import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/features/seluler/dock_seluler.dart';
import 'package:zystock/features/seluler/gerak_getar.dart';
import 'package:zystock/features/seluler/gulir_tab.dart';
import 'package:zystock/features/seluler/judul_menyusut_hp.dart';
import 'package:zystock/features/seluler/kontrol_cache.dart';
import 'package:zystock/features/seluler/layar_ihsg_seluler.dart';
import 'package:zystock/features/seluler/navigasi_detail.dart';
import 'package:zystock/features/seluler/spanduk_offline.dart';
import 'package:zystock/ui/tema_seluler/komponen_seluler.dart';

import 'pasang_seluler.dart';

final _judul = find.byKey(kunciJudulMenyusut);

ProviderContainer _wadah(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(DockSeluler)));

ScrollController _gulir(WidgetTester tester) =>
    _wadah(tester).read(pengendaliGulirTabProvider(tabDetail));

Future<void> _detail(
  WidgetTester tester, {
  String kode = 'BBCA',
  Size ukuran = const Size(390, 844),
  double skala = 1,
  List<Override> overrides = const [],
}) async {
  await pasangSeluler(
    tester,
    ukuran: ukuran,
    skalaTeks: skala,
    overrides: overrides,
  );
  await tester.tap(tombolTab('Detail'));
  await tester.pumpAndSettle();
  _wadah(tester).read(sahamTerpilihProvider.notifier).pilih(kode);
  await tester.pumpAndSettle();
}

Future<void> _ke(WidgetTester tester, double px) async {
  _gulir(tester).jumpTo(px);
  await tester.pumpAndSettle();
}

/// Offline baru ketahuan sesudah layar tampil.
class _Belakangan extends KeadaanCacheNotifier {
  @override
  KeadaanCache build() =>
      (offline: false, galatServer: false, diambilTertinggal: null);

  void putus() =>
      state = (offline: true, galatServer: false, diambilTertinggal: null);
}

class _Offline extends KeadaanCacheNotifier {
  @override
  KeadaanCache build() =>
      (offline: true, galatServer: false, diambilTertinggal: null);
}

void main() {
  testWidgets('di puncak besar, sesudah 150 px kecil di kepala (JS1)', (
    tester,
  ) async {
    await _detail(tester);
    final awal = tester.getRect(_judul);
    expect(awal.left, closeTo(14, 0.01));
    expect(awal.height, closeTo(92, 1));
    expect(find.byType(BilahDetailMenempel), findsNothing);

    await _ke(tester, 150);

    final kecil = tester.getRect(_judul);
    expect(kecil.left, closeTo(74, 0.01));
    expect(kecil.top, closeTo(24, 0.01));
    expect(kecil.height, closeTo(awal.height * 0.28, 0.5));
    expect(find.byType(BilahDetailMenempel), findsOneWidget);
    expect(_judul, findsOneWidget);
  });

  testWidgets('gulir naik turun cepat: kembali persis (JS2)', (tester) async {
    await _detail(tester);
    final awal = tester.getRect(_judul);

    for (var i = 0; i < 3; i++) {
      await tester.flingFrom(
        const Offset(200, 600),
        const Offset(0, -500),
        3000,
      );
      await tester.pump(const Duration(milliseconds: 40));
      await tester.flingFrom(
        const Offset(200, 300),
        const Offset(0, 500),
        3000,
      );
      await tester.pump(const Duration(milliseconds: 40));
    }
    await tester.pumpAndSettle();
    await _ke(tester, 0);

    expect(tester.getRect(_judul), awal);
    expect(find.byType(BilahDetailMenempel), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('satu judul untuk pembaca layar (JS6)', (tester) async {
    final pegang = tester.ensureSemantics();
    await _detail(tester);
    for (final px in [0.0, 600.0]) {
      await _ke(tester, px);
      final kepala = find.semantics.byPredicate(
        (n) =>
            n.getSemanticsData().flagsCollection.isHeader &&
            n.label.contains('BBCA'),
      );
      expect(kepala, findsOne, reason: 'gulir $px');
    }
    pegang.dispose();
  });

  testWidgets('ganti saham saat kecil: judul tetap kecil dan satu', (
    tester,
  ) async {
    await _detail(tester);
    await _ke(tester, 150);

    _wadah(tester).read(sahamTerpilihProvider.notifier).pilih('BMRI');
    await tester.pumpAndSettle();
    await _ke(tester, 200);

    expect(tester.widget<Text>(_judul).data, 'BMRI');
    expect(tester.getRect(_judul).top, closeTo(24, 0.01));
    expect(tester.takeException(), isNull);
  });

  testWidgets('tombol Kembali di kepala kecil ke IHSG', (tester) async {
    await _detail(tester);
    await _ke(tester, 150);

    await tester.tap(find.bySemanticsLabel('Kembali'));
    await tester.pumpAndSettle();

    expect(find.byType(LayarIhsgSeluler), findsOneWidget);
  });

  for (final kode in ['BBCA', '^JKSE']) {
    testWidgets('$kode muat di lebar 320 px, teks 200% (JS4)', (tester) async {
      await _detail(tester, kode: kode, ukuran: const Size(320, 640), skala: 2);
      expect(tester.takeException(), isNull);
      expect(tester.getRect(_judul).right, lessThanOrEqualTo(320 - 16 + 0.5));

      await _ke(tester, 150);
      expect(tester.takeException(), isNull);
      expect(tester.getRect(_judul).right, lessThan(320));
    });
  }

  for (final (lebar, skala) in [(320.0, 2.0), (320.0, 1.0), (390.0, 1.0)]) {
    testWidgets('kepala kecil ${lebar}x$skala: harga tidak menabrak judul', (
      tester,
    ) async {
      await _detail(tester, ukuran: Size(lebar, 700), skala: skala);
      await _ke(tester, 600);

      final judul = tester.getRect(_judul);
      final bilah = find.byType(BilahDetailMenempel);
      for (final f in [
        find.descendant(of: bilah, matching: find.textContaining('2.060')),
        find.descendant(of: bilah, matching: find.textContaining('%')),
        find.descendant(of: bilah, matching: find.text('1/4')),
        find.descendant(of: bilah, matching: find.byType(TombolBulat)).first,
        find.descendant(of: bilah, matching: find.byType(TombolBulat)).last,
      ]) {
        final r = tester.getRect(f.first);
        expect(r.overlaps(judul), isFalse, reason: '$f $r menimpa $judul');
      }
      expect(tester.takeException(), isNull);
    });
  }

  // BBNI di luar watchlist contoh: tanpa baris titik, judul paling dekat atas.
  testWidgets('judul tidak menimpa harga selama menyusut', (tester) async {
    for (final kode in ['BBCA', 'BBNI']) {
      await _detail(tester, kode: kode);
      // Data asli tanpa tag "Data contoh": judul tetap minimal 100 px di bawah
      // area konten, supaya tidak menimpa harga di tengah gulir.
      final tag = tester.getSize(
        find.widgetWithText(TagSeluler, 'Data contoh'),
      );
      expect(
        tester.getRect(_judul).top - (tag.height + 6),
        greaterThanOrEqualTo(100),
        reason: kode,
      );
      for (var px = 0.0; px <= 150; px += 15) {
        await _ke(tester, px);
        final harga = find.byKey(const Key('harga-detail'));
        expect(
          tester.getRect(_judul).bottom,
          lessThanOrEqualTo(tester.getRect(harga).top + 0.5),
          reason: '$kode gulir $px',
        );
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('offline: judul di bawah spanduk', (tester) async {
    await _detail(
      tester,
      overrides: [keadaanCacheProvider.overrideWith(_Offline.new)],
    );

    expect(
      tester.getRect(_judul).top,
      greaterThanOrEqualTo(tester.getRect(find.byType(SpandukOffline)).bottom),
    );
  });

  testWidgets('spanduk offline muncul belakangan: judul ikut turun', (
    tester,
  ) async {
    await _detail(
      tester,
      overrides: [keadaanCacheProvider.overrideWith(_Belakangan.new)],
    );
    final awal = tester.getRect(_judul).top;

    (_wadah(tester).read(keadaanCacheProvider.notifier) as _Belakangan).putus();
    await tester.pumpAndSettle();

    expect(tester.getRect(_judul).top, greaterThan(awal));
    expect(
      tester.getRect(_judul).top,
      greaterThanOrEqualTo(tester.getRect(find.byType(SpandukOffline)).bottom),
    );
  });

  testWidgets('versi diam: berganti sekali di t > 0,55 (GD6)', (tester) async {
    await _detail(tester);
    _wadah(tester).read(sakelarGerakPenuhProvider.notifier).atur(false);
    await tester.pumpAndSettle();
    final awal = tester.getRect(_judul);

    await _ke(tester, 80);
    expect(tester.getRect(_judul), awal);

    await _ke(tester, 83);
    expect(tester.getRect(_judul).top, closeTo(24, 0.01));
    expect(tester.getRect(_judul).left, closeTo(74, 0.01));
  });
}
