// G11: roda jam ringkasan dan penggeser ambang di Pengaturan HP.
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:zystock/data/seluler/pengaturan_seluler.dart';
import 'package:zystock/data/seluler/providers_seluler.dart';
import 'package:zystock/features/seluler/gerak_getar.dart';
import 'package:zystock/features/seluler/lembar_jam_ambang.dart';

import 'pasang_seluler.dart';

final _getar = <JenisGetar>[];

Future<PengaturanSeluler> _buka(
  WidgetTester tester, {
  Size ukuran = const Size(390, 844),
  double skala = 1,
}) async {
  _getar.clear();
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final p = await PengaturanSeluler.buka();
  await pasangSeluler(
    tester,
    ukuran: ukuran,
    skalaTeks: skala,
    overrides: [
      ...overridePenyimpanan(cache: null, pengaturan: p),
      getarProvider.overrideWithValue(_getar.add),
    ],
  );
  await tester.tap(find.bySemanticsLabel('Pengaturan'));
  await tester.pumpAndSettle();
  return p;
}

Future<void> _ketuk(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// Geser roda sejauh [butir] butir (positif = jam lebih malam), pelan.
Future<void> _putar(WidgetTester tester, double butir) async {
  await tester.timedDrag(
    find.byType(RodaJam),
    Offset(0, -48 * butir),
    const Duration(seconds: 2),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('roda jam: tutup tanpa Simpan tidak mengubah apa pun', (
    tester,
  ) async {
    final p = await _buka(tester);
    expect(find.text('Tiap hari bursa, 21.45 WIB'), findsOneWidget);
    await _ketuk(tester, find.text('Jam ringkasan'));
    expect(find.text('Jam ringkasan malam'), findsOneWidget);
    expect(find.textContaining('ditunggu sampai 22.15 WIB'), findsOneWidget);

    await _putar(tester, 2);
    expect(find.textContaining('ditunggu sampai 22.45 WIB'), findsOneWidget);
    // Lembar tidak ikut tertutup, getar tiap butir berganti.
    expect(find.byType(RodaJam), findsOneWidget);
    expect(_getar, [JenisGetar.pilih, JenisGetar.pilih]);

    await _ketuk(tester, find.bySemanticsLabel('Tutup'));
    expect(p.jamRingkasan, 21 * 60 + 45);
    // Kartu di atas sudah tergulir keluar layar.
    expect(
      find.text('Tiap hari bursa, 21.45 WIB', skipOffstage: false),
      findsOneWidget,
    );
  });

  testWidgets('roda jam: Simpan memakai jam baru; tidak bisa sebelum 21.45', (
    tester,
  ) async {
    final p = await _buka(tester);
    await _ketuk(tester, find.text('Jam ringkasan'));
    await _putar(tester, -3);
    expect(find.textContaining('ditunggu sampai 22.15 WIB'), findsOneWidget);
    expect(_getar, isEmpty);

    await _putar(tester, 2);
    await _ketuk(tester, find.text('Simpan'));
    expect(p.jamRingkasan, 22 * 60 + 15);
    expect(
      find.text('Tiap hari bursa, 22.15 WIB', skipOffstage: false),
      findsOneWidget,
    );
    expect(find.text('22.15'), findsOneWidget);
  });

  testWidgets('roda jam: pembaca layar menaikkan dan menurunkan', (
    tester,
  ) async {
    final pegangan = tester.ensureSemantics();
    await _buka(tester);
    await _ketuk(tester, find.text('Jam ringkasan'));
    final roda = tester.getSemantics(find.byType(RodaJam));
    expect(roda.value, '21.45 WIB');
    tester.semantics.increase(
      find.semantics.byAction(SemanticsAction.increase),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('ditunggu sampai 22.30 WIB'), findsOneWidget);
    tester.semantics.decrease(
      find.semantics.byAction(SemanticsAction.increase),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('ditunggu sampai 22.15 WIB'), findsOneWidget);
    pegangan.dispose();
  });

  testWidgets('ambang: penggeser, kalimat dampak, dan Simpan', (tester) async {
    final p = await _buka(tester);
    await _ketuk(tester, find.textContaining('Jarak 2% atau kurang'));
    expect(find.text('2,0%'), findsOneWidget);
    expect(
      find.textContaining(RegExp(r'^\d+ dari \d+ saham berjalan masuk\.$')),
      findsOneWidget,
    );

    final rel = find.byType(PenggeserAmbang);
    await tester.timedDrag(
      rel,
      const Offset(600, 0),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(find.text('5,0%'), findsOneWidget);
    expect(_getar, isNotEmpty);
    expect(p.ambangMendekati, 2);

    await _ketuk(tester, find.text('Simpan'));
    expect(p.ambangMendekati, 5);
    expect(find.textContaining('Jarak 5% atau kurang'), findsOneWidget);
  });

  testWidgets('ambang: pembaca layar naik turun langkah 0,5', (tester) async {
    final pegangan = tester.ensureSemantics();
    await _buka(tester);
    await _ketuk(tester, find.textContaining('Jarak 2% atau kurang'));
    tester.semantics.increase(find.semantics.byLabel('Ambang mendekati level'));
    await tester.pumpAndSettle();
    expect(find.text('2,5%'), findsOneWidget);
    pegangan.dispose();
  });

  testWidgets('kedua lembar tidak overflow di 360 dan 390, teks 200%', (
    tester,
  ) async {
    for (final ukuran in const [Size(360, 740), Size(390, 844)]) {
      for (final baris in ['Jam ringkasan', 'Jarak 2% atau kurang']) {
        await _buka(tester, ukuran: ukuran, skala: 2);
        final sasaran = find.textContaining(baris);
        await tester.scrollUntilVisible(
          sasaran,
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await _ketuk(tester, sasaran);
        expect(tester.takeException(), isNull, reason: '$ukuran $baris');
        await tester.pumpWidget(const SizedBox());
      }
    }
  });
}
