import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:zystock/data/seluler/pengaturan_seluler.dart';
import 'package:zystock/data/seluler/providers_seluler.dart';
import 'package:zystock/features/seluler/gerak_getar.dart';
import 'package:zystock/ui/tema_seluler/gerak_seluler.dart';
import 'package:zystock/ui/tema_seluler/warna_seluler.dart';

import 'pasang_seluler.dart';

Future<PengaturanSeluler> _pengaturan() {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  return PengaturanSeluler.buka();
}

/// Argumen setiap panggilan getar ke platform.
List<Object?> _rekamGetar(WidgetTester tester) {
  final panggilan = <Object?>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (c) async {
      if (c.method == 'HapticFeedback.vibrate') panggilan.add(c.arguments);
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return panggilan;
}

ProviderContainer _wadah(PengaturanSeluler? p) {
  final wadah = ProviderContainer(
    overrides: [pengaturanSelulerProvider.overrideWithValue(p)],
  );
  addTearDown(wadah.dispose);
  return wadah;
}

void main() {
  testWidgets('tiap jenis getar memanggil fungsi Flutter-nya (GD5)', (
    tester,
  ) async {
    final panggilan = _rekamGetar(tester);
    final getar = _wadah(await _pengaturan()).read(getarProvider);

    JenisGetar.values.forEach(getar);
    await tester.pump();

    expect(panggilan, [
      'HapticFeedbackType.selectionClick',
      'HapticFeedbackType.lightImpact',
      'HapticFeedbackType.mediumImpact',
      'HapticFeedbackType.successNotification',
    ]);
  });

  testWidgets('sakelar Getar mati: nol panggilan platform', (tester) async {
    final panggilan = _rekamGetar(tester);
    final wadah = _wadah(await _pengaturan());
    wadah.read(sakelarGetarProvider.notifier).atur(false);

    JenisGetar.values.forEach(wadah.read(getarProvider));
    await tester.pump();

    expect(panggilan, isEmpty);
  });

  testWidgets('gerakPenuh salah bila sakelar mati atau sistem mengurangi '
      'gerak (GD6)', (tester) async {
    final wadah = _wadah(await _pengaturan());

    Future<bool> baca({required bool dikurangi}) async {
      late bool hasil;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: wadah,
          child: MediaQuery(
            data: MediaQueryData(disableAnimations: dikurangi),
            child: Consumer(
              builder: (context, ref, _) {
                hasil = gerakPenuh(context, ref);
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      return hasil;
    }

    expect(await baca(dikurangi: false), isTrue);
    expect(await baca(dikurangi: true), isFalse);
    wadah.read(sakelarGerakPenuhProvider.notifier).atur(false);
    expect(await baca(dikurangi: false), isFalse);
    expect(await baca(dikurangi: true), isFalse);
  });

  test('kedua kunci lolos allowList, bawaan menyala, dan bertahan setelah '
      'dibuka ulang (GD8)', () async {
    final p = await _pengaturan();
    expect(KunciPengaturan.semua, contains('seluler.gerak_penuh'));
    expect(KunciPengaturan.semua, contains('seluler.getar'));
    expect(p.gerakPenuh, isTrue);
    expect(p.getar, isTrue);

    await p.aturGerakPenuh(false);
    await p.aturGetar(false);
    final lagi = await PengaturanSeluler.buka();

    expect(lagi.gerakPenuh, isFalse);
    expect(lagi.getar, isFalse);
  });

  testWidgets('Pengaturan: dua sakelar Gerak dan getar tersimpan', (
    tester,
  ) async {
    final p = await _pengaturan();
    await pasangSeluler(
      tester,
      ukuran: const Size(360, 740),
      skalaTeks: 2,
      overrides: overridePenyimpanan(cache: null, pengaturan: p),
    );
    await tester.tap(find.bySemanticsLabel('Pengaturan'));
    await tester.pumpAndSettle();

    Future<Finder> saklar(String judul) async {
      await tester.scrollUntilVisible(
        find.text(judul),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      final s = find.descendant(
        of: find
            .ancestor(
              of: find.text(judul),
              matching: find.byType(MergeSemantics),
            )
            .first,
        matching: find.byType(Switch),
      );
      await tester.ensureVisible(s);
      await tester.pumpAndSettle();
      return s;
    }

    final gerak = await saklar('Gerak penuh');
    expect(
      find.text('Mati berarti hasil akhir langsung tampil'),
      findsOneWidget,
    );
    expect(tester.widget<Switch>(gerak).value, isTrue);
    await tester.tap(gerak);
    await tester.pumpAndSettle();
    expect(p.gerakPenuh, isFalse);
    expect(tester.widget<Switch>(gerak).value, isFalse);

    final getar = await saklar('Getar');
    expect(find.text('Satu kejadian, satu getar'), findsOneWidget);
    await tester.tap(getar);
    await tester.pumpAndSettle();
    expect(p.getar, isFalse);
    expect(tester.takeException(), isNull);
  });

  test('tabel pegas sesuai GD1', () {
    void cek(dynamic pegas, double detik, double pantul) {
      expect(pegas.duration.inMicroseconds / 1e6, closeTo(detik, 1e-9));
      expect(pegas.bounce, pantul);
    }

    cek(PegasSeluler.halaman, 0.46, 0);
    cek(PegasSeluler.lembar, 0.42, 0.08);
    cek(PegasSeluler.kembali, 0.34, 0.12);
    cek(PegasSeluler.lentur, 0.42, 0.30);
    cek(PegasSeluler.angka, 0.50, 0);
    cek(PegasSeluler.terbang, 0.78, 0);
    cek(PegasSeluler.isiTahap, 0.60, 0);
    cek(PegasSeluler.pantulTab, 0.45, 0.50);
    cek(PegasSeluler.gedung(0), 0.5, 0.18);
    cek(PegasSeluler.gedung(3), 0.566, 0.18);
    cek(PegasSeluler.butir(0), 0.36, 0.24);
    cek(PegasSeluler.butir(2), 0.46, 0.24);
    expect(PegasSeluler.kecepatanAwalPantulTab, 5);
  });

  test('warna baru TT2 sesuai nilai rgba-nya', () {
    int argb(Color c) => c.toARGB32();
    expect(argb(WarnaSeluler.ungu), 0xFFC27BFF);
    expect(argb(WarnaSeluler.unguGelap), 0xFF46287A);
    expect(argb(WarnaSeluler.unguIsi), 0xFF2E2458);
    expect(argb(WarnaSeluler.unguTeks), 0xFFDCCBFF);
    expect(argb(WarnaSeluler.unguTerang), 0xFFF0A6FF);
    expect(argb(WarnaSeluler.unguSedang), 0xFFC26BFF);
    expect(argb(WarnaSeluler.unguTua), 0xFF9A7BFF);
    expect(argb(WarnaSeluler.latarPeringatan), 0xFF2B2618);
    expect(
      argb(WarnaSeluler.kaca),
      argb(const Color.fromRGBO(32, 39, 63, 0.72)),
    );
    expect(
      argb(WarnaSeluler.tepiKaca),
      argb(const Color.fromRGBO(255, 255, 255, 0.09)),
    );
    expect(
      argb(WarnaSeluler.bayanganKaca),
      argb(const Color.fromRGBO(4, 6, 13, 0.32)),
    );
  });
}
