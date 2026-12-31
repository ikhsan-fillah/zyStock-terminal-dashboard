import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:zystock/core/seluler/peta_panas.dart';
import 'package:zystock/core/seluler/susunan_ihsg.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/seluler/pengaturan_seluler.dart';
import 'package:zystock/data/seluler/providers_seluler.dart';
import 'package:zystock/features/seluler/data_peta_panas.dart';
import 'package:zystock/features/seluler/data_tab_ihsg.dart'
    show kodeWatchlistSayaProvider;
import 'package:zystock/features/seluler/layar_atur_ihsg.dart';
import 'package:zystock/features/seluler/layar_ihsg_seluler.dart';
import 'package:zystock/features/seluler/panel_pasar_ihsg.dart';
import 'package:zystock/features/seluler/panel_watchlist_ihsg.dart';

Future<PengaturanSeluler> _simpanan() async {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  return PengaturanSeluler.buka();
}

/// Saklar di baris kartu [kartu]. Baris digabung jadi satu simpul semantik oleh
/// daftar yang bisa diurut, jadi dicari lewat kunci barisnya.
Finder _saklar(KartuTabIhsg kartu) => find.descendant(
  of: find.byKey(ValueKey(kartu.kunci)),
  matching: find.byType(Switch),
);

Finder _pegangan(KartuTabIhsg kartu) => find.descendant(
  of: find.byKey(ValueKey(kartu.kunci)),
  matching: find.byType(ReorderableDragStartListener),
);

Future<ProviderContainer> _buka(
  WidgetTester tester,
  PengaturanSeluler? p, {
  double skalaTeks = 1,
  List<Override> tambahan = const [],
}) async {
  tester.view.physicalSize = const Size(390, 1500);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = skalaTeks;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final wadah = ProviderContainer(
    overrides: [pengaturanSelulerProvider.overrideWithValue(p), ...tambahan],
  );
  addTearDown(wadah.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: wadah,
      child: const MaterialApp(home: LayarAturIhsg()),
    ),
  );
  await tester.pumpAndSettle();
  return wadah;
}

void main() {
  testWidgets('keterangan hidup: jumlah saham pilihan dan kotak peta', (
    tester,
  ) async {
    await _buka(
      tester,
      await _simpanan(),
      tambahan: [
        kodeWatchlistSayaProvider.overrideWithValue(
          const AsyncData(['BBCA', 'BBRI', 'TLKM']),
        ),
        dataPetaPanasProvider.overrideWithValue(
          AsyncData((
            kotak: [
              for (var i = 0; i < 1234; i++)
                KotakPeta(kode: 'K$i', persen: null),
            ],
            tanggal: DateTime(2026, 12, 10),
            status: FreshnessStatus.segar,
            jam: null,
          )),
        ),
      ],
    );
    expect(find.text('3 saham pilihan'), findsOneWidget);
    expect(find.text('Naik dan turun terbesar, 1.234 saham'), findsOneWidget);
    // Kartu lain tetap memakai keterangan statisnya.
    expect(find.text('Stoch RSI, MA, MACD'), findsOneWidget);
  });

  testWidgets('keterangan hidup: data belum terbaca memakai teks statis', (
    tester,
  ) async {
    await _buka(
      tester,
      await _simpanan(),
      tambahan: [
        kodeWatchlistSayaProvider.overrideWithValue(const AsyncLoading()),
        dataPetaPanasProvider.overrideWithValue(const AsyncLoading()),
      ],
    );
    expect(find.text('Broker, Watchlist, Semua'), findsOneWidget);
    expect(find.text('Naik dan turun terbesar'), findsOneWidget);
  });

  testWidgets('kartu tersembunyi tidak membaca datanya', (tester) async {
    final p = await _simpanan();
    await p.simpanSusunanIhsg(
      SusunanIhsg.bawaan.atur(KartuTabIhsg.petaPanas, tampil: false),
    );
    await _buka(
      tester,
      p,
      tambahan: [
        dataPetaPanasProvider.overrideWithValue(
          const AsyncData((
            kotak: [KotakPeta(kode: 'AAAA', persen: 1)],
            tanggal: null,
            status: FreshnessStatus.segar,
            jam: null,
          )),
        ),
      ],
    );
    expect(find.textContaining('1 saham'), findsNothing);
    expect(find.text('Naik dan turun terbesar'), findsOneWidget);
  });

  testWidgets('menampilkan semua kartu, ringkasan jumlah, IHSG terkunci', (
    tester,
  ) async {
    await _buka(tester, await _simpanan());
    expect(find.text('13 dari 13 kartu tampil'), findsOneWidget);
    expect(find.text('Selalu tampil'), findsOneWidget);
    // IHSG tidak punya saklar dan tidak punya pegangan; kartu lain punya.
    expect(_saklar(KartuTabIhsg.ihsg), findsNothing);
    expect(_pegangan(KartuTabIhsg.ihsg), findsNothing);
    expect(_saklar(KartuTabIhsg.petaPanas), findsOneWidget);
    expect(_pegangan(KartuTabIhsg.petaPanas), findsOneWidget);
    expect(find.byType(Switch), findsNWidgets(12));
  });

  testWidgets('saklar menyembunyikan kartu dan tersimpan di HP', (
    tester,
  ) async {
    final p = await _simpanan();
    final wadah = await _buka(tester, p);
    await tester.tap(_saklar(KartuTabIhsg.ml));
    await tester.pumpAndSettle();
    expect(find.text('12 dari 13 kartu tampil'), findsOneWidget);
    expect(wadah.read(susunanIhsgProvider).tampilkah(KartuTabIhsg.ml), isFalse);
    expect(p.susunanIhsg.tampilkah(KartuTabIhsg.ml), isFalse);
  });

  testWidgets('seret mengubah urutan dan tersimpan', (tester) async {
    final p = await _simpanan();
    final wadah = await _buka(tester, p);
    final pegangan = _pegangan(KartuTabIhsg.petaPanas);
    final gerak = await tester.startGesture(tester.getCenter(pegangan));
    await tester.pump(const Duration(milliseconds: 100));
    // Naik satu baris (64 dp) ke atas Watchlist saya.
    for (var i = 0; i < 8; i++) {
      await gerak.moveBy(const Offset(0, -10));
      await tester.pump(const Duration(milliseconds: 20));
    }
    await gerak.up();
    await tester.pumpAndSettle();
    final urut = wadah.read(susunanIhsgProvider).urut;
    expect(urut[0], KartuTabIhsg.ihsg);
    expect(
      urut.indexOf(KartuTabIhsg.petaPanas),
      lessThan(urut.indexOf(KartuTabIhsg.watchlist)),
    );
    expect(p.susunanIhsg.urut, urut);
  });

  testWidgets('Kembalikan urutan awal mati bila sudah bawaan, lalu mereset', (
    tester,
  ) async {
    final p = await _simpanan();
    final wadah = await _buka(tester, p);
    final tombol = find.text('Kembalikan urutan awal');
    await tester.ensureVisible(tombol);
    await tester.pumpAndSettle();
    wadah
        .read(susunanIhsgProvider.notifier)
        .atur(KartuTabIhsg.berita, tampil: false);
    await tester.pumpAndSettle();
    expect(p.susunanIhsg.sudahBawaan, isFalse);
    await tester.ensureVisible(tombol);
    await tester.tap(tombol);
    await tester.pumpAndSettle();
    expect(wadah.read(susunanIhsgProvider).sudahBawaan, isTrue);
    expect(p.susunanIhsg.sudahBawaan, isTrue);
    expect(find.text('13 dari 13 kartu tampil'), findsOneWidget);
  });

  testWidgets('susunan tersimpan dibaca ulang saat app dibuka', (tester) async {
    final p = await _simpanan();
    await p.simpanSusunanIhsg(
      SusunanIhsg.bawaan
          .atur(KartuTabIhsg.petaPanas, tampil: false)
          .pindah(12, 1),
    );
    final wadah = await _buka(tester, p);
    final s = wadah.read(susunanIhsgProvider);
    expect(s.urut[1], KartuTabIhsg.berita);
    expect(s.tampilkah(KartuTabIhsg.petaPanas), isFalse);
    expect(find.text('12 dari 13 kartu tampil'), findsOneWidget);
  });

  testWidgets('tanpa penyimpanan tetap jalan selama app hidup', (tester) async {
    final wadah = await _buka(tester, null);
    wadah
        .read(susunanIhsgProvider.notifier)
        .atur(KartuTabIhsg.ml, tampil: false);
    await tester.pumpAndSettle();
    expect(find.text('12 dari 13 kartu tampil'), findsOneWidget);
  });

  testWidgets('teks sistem besar: tidak ada overflow', (tester) async {
    await _buka(tester, await _simpanan(), skalaTeks: 2);
    expect(tester.takeException(), isNull);
    expect(find.text('Kartu tab IHSG'), findsOneWidget);
  });

  group('susunKartuTabIhsg', () {
    const hero = SizedBox(key: ValueKey('hero'));

    List<Type> tipe(SusunanIhsg s) => [
      for (final w in susunKartuTabIhsg(s, hero: hero)) w.runtimeType,
    ];

    test('bawaan: semua bagian, hero dulu, swing dan ML sebaris', () {
      final w = susunKartuTabIhsg(SusunanIhsg.bawaan, hero: hero);
      expect(w.first, same(hero));
      expect(w, hasLength(12)); // MI4
      final gabung = w.whereType<BagianSwingMl>().single;
      expect(gabung.swing, isTrue);
      expect(gabung.ml, isTrue);
    });

    test('kartu tersembunyi tidak dibangun', () {
      final s = SusunanIhsg.bawaan.atur(KartuTabIhsg.watchlist, tampil: false);
      expect(tipe(s), isNot(contains(BagianWatchlist)));
      expect(tipe(s), hasLength(11));
    });

    test('hero tetap paling atas walau semua lain disembunyikan', () {
      var s = SusunanIhsg.bawaan;
      for (final k in KartuTabIhsg.values) {
        s = s.atur(k, tampil: false);
      }
      final w = susunKartuTabIhsg(s, hero: hero);
      expect(w, [same(hero)]);
    });

    test('hanya swing atau hanya ML: ubin tunggal penuh lebar', () {
      final tanpaMl = susunKartuTabIhsg(
        SusunanIhsg.bawaan.atur(KartuTabIhsg.ml, tampil: false),
        hero: hero,
      ).whereType<BagianSwingMl>().single;
      expect((tanpaMl.swing, tanpaMl.ml), (true, false));
      final tanpaSwing = susunKartuTabIhsg(
        SusunanIhsg.bawaan.atur(KartuTabIhsg.swing, tampil: false),
        hero: hero,
      ).whereType<BagianSwingMl>().single;
      expect((tanpaSwing.swing, tanpaSwing.ml), (false, true));
    });

    test('swing dan ML yang dipisah kartu lain menjadi dua bagian', () {
      final lebih = SusunanIhsg.dari([
        KartuTabIhsg.ihsg,
        KartuTabIhsg.swing,
        KartuTabIhsg.pasarGlobal,
        KartuTabIhsg.ml,
      ], const []);
      final bagian = susunKartuTabIhsg(
        lebih,
        hero: hero,
      ).whereType<BagianSwingMl>().toList();
      expect(bagian, hasLength(2));
      expect((bagian[0].swing, bagian[0].ml), (true, false));
      expect((bagian[1].swing, bagian[1].ml), (false, true));
    });

    test('urutan pengguna dipakai', () {
      final s = SusunanIhsg.bawaan.pindah(9, 1); // berita ke posisi kedua
      final w = tipe(s);
      expect(w[0], hero.runtimeType);
      expect(w[1], isNot(BagianWatchlist));
    });
  });
}
