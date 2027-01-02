import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/features/seluler/dock_seluler.dart';
import 'package:zystock/features/seluler/layar_analisa_seluler.dart';
import 'package:zystock/features/seluler/layar_peta_panas.dart';
import 'package:zystock/features/seluler/router_seluler.dart';
import 'package:zystock/features/seluler/rute_seluler.dart';

import 'pasang_seluler.dart';

/// Pintasan tekan lama ikon app (UX1e): tautan di shortcuts.xml harus jatuh di
/// rute yang ada, dan rute "cari" membuka lembar Cari.
String _baca(String jalur) => File(jalur).readAsStringSync();

void main() {
  group('shortcuts.xml', () {
    final xml = _baca('android/app/src/main/res/xml/shortcuts.xml');
    final data = RegExp(r'android:data="([^"]+)"')
        .allMatches(xml)
        .map((m) => Uri.parse(m.group(1)!))
        .toList();

    test('tiga pintasan: Analisa swing, Cari saham, Peta panas', () {
      expect(RegExp('<shortcut\\b').allMatches(xml).length, 3);
      expect(xml, contains('android:shortcutId="peta_panas"'));
      expect(xml, contains('android:shortcutId="analisa_swing"'));
      expect(xml, contains('android:shortcutId="cari_saham"'));
    });

    test('tautan memakai skema zystock dan jatuh di rute yang ada', () {
      expect(
        data.every((u) => u.scheme == 'zystock' && u.host == 'app'),
        isTrue,
      );
      final rute = {for (final u in data) u.path};
      expect(rute, {rutAnalisaSeluler, rutDetailSeluler, rutPetaPanasSeluler});
      expect(data.any((u) => u.queryParameters['cari'] == '1'), isTrue);
    });

    test('intent eksplisit ke MainActivity, tanpa intent-filter data baru', () {
      expect(
        RegExp(r'android:targetClass="id\.zystock\.zystock\.MainActivity"')
            .allMatches(xml)
            .length,
        3,
      );
      final manifest = _baca('android/app/src/main/AndroidManifest.xml');
      final activity = RegExp(r'<activity\b[\s\S]*?</activity>')
          .firstMatch(manifest)!
          .group(0)!;
      expect(activity, isNot(contains('<data ')));
      expect(manifest, contains('android:resource="@xml/shortcuts"'));
      expect(manifest, contains('flutter_deeplinking_enabled'));
    });

    test('label pintasan ada di strings.xml', () {
      final strings = _baca('android/app/src/main/res/values/strings.xml');
      for (final m in RegExp(r'@string/(\w+)').allMatches(xml)) {
        expect(strings, contains('name="${m.group(1)}"'));
      }
    });
  });

  test('kanal notifikasi tidak mematikan badge ikon app', () {
    final kode = _baca('lib/data/seluler/pengirim_notifikasi.dart');
    expect(
      RegExp('showBadge: true').allMatches(kode).length,
      4,
    ); // MN: kanal jam_bursa
    expect(kode, isNot(contains('showBadge: false')));
  });

  group('rute pintasan', () {
    testWidgets('/detail?cari=1 membuka lembar Cari, bisa berulang', (
      tester,
    ) async {
      await pasangSeluler(tester);
      final wadah = ProviderScope.containerOf(
        tester.element(find.byType(DockSeluler)),
      );
      final router = wadah.read(routerSelulerProvider);
      expect(find.text('Pilih saham'), findsNothing);

      router.go('$rutDetailSeluler?cari=1');
      await tester.pumpAndSettle();
      expect(find.text('Pilih saham'), findsOneWidget);
      // Parameter dibersihkan dari alamat supaya pemakaian berikutnya bekerja.
      expect(
        router.routeInformationProvider.value.uri.toString(),
        rutDetailSeluler,
      );

      await tester.tap(find.bySemanticsLabel('Tutup'));
      await tester.pumpAndSettle();
      expect(find.text('Pilih saham'), findsNothing);

      router.go('$rutDetailSeluler?cari=1');
      await tester.pumpAndSettle();
      expect(find.text('Pilih saham'), findsOneWidget);
    });

    testWidgets('/detail tanpa parameter tidak membuka lembar', (tester) async {
      await pasangSeluler(tester);
      final wadah = ProviderScope.containerOf(
        tester.element(find.byType(DockSeluler)),
      );
      wadah.read(routerSelulerProvider).go(rutDetailSeluler);
      await tester.pumpAndSettle();
      expect(find.text('Pilih saham'), findsNothing);
    });

    testWidgets('/ihsg/peta membuka Peta panas layar lengkap', (tester) async {
      await pasangSeluler(tester);
      final wadah = ProviderScope.containerOf(
        tester.element(find.byType(DockSeluler)),
      );
      wadah.read(routerSelulerProvider).go(rutPetaPanasSeluler);
      await tester.pumpAndSettle();
      expect(find.byType(LayarPetaPanas), findsOneWidget);
    });

    testWidgets('/analisa membuka tab Analisa', (tester) async {
      await pasangSeluler(tester);
      final wadah = ProviderScope.containerOf(
        tester.element(find.byType(DockSeluler)),
      );
      wadah.read(routerSelulerProvider).go(rutAnalisaSeluler);
      await tester.pumpAndSettle();
      expect(find.byType(LayarAnalisaSeluler), findsOneWidget);
    });
  });
}
