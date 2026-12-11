import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';
import 'package:zystock/bersama/data_status.dart' show waktuSekarangProvider;
import 'package:zystock/bersama/pembaru_live.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/repositories/auth_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/seluler/cache_json.dart';
import 'package:zystock/data/seluler/pengaturan_seluler.dart';
import 'package:zystock/data/seluler/providers_seluler.dart';
import 'package:zystock/features/seluler/data_ihsg_seluler.dart';
import 'package:zystock/features/seluler/dock_seluler.dart';
import 'package:zystock/features/seluler/layar_masuk.dart';
import 'package:zystock/features/seluler/panel_ihsg.dart';
import 'package:zystock/features/seluler/spanduk_offline.dart';

import '../shell/fake_auth.dart';
import 'pasang_seluler.dart';
import 'tiruan_seluler.dart';

const AppConfig _live = AppConfig(
  supabaseUrl: 'https://contoh.invalid',
  supabasePublishableKey: 'kunci-uji-tidak-boleh-tersimpan',
  modeMentah: 'live',
);

const _putus = SocketException('tidak ada jaringan');

AuthTiruan _masuk() =>
    AuthTiruan(sesi: const SesiPengguna(userId: 'pengguna-uji'));

/// Membuka app HP seperti proses baru: ProviderScope baru, cache yang sama.
Future<void> _buka(
  WidgetTester tester, {
  required CacheJson cache,
  required HargaTiruan harga,
  AuthTiruan? auth,
  PengaturanSeluler? pengaturan,
  DateTime? sekarang,
  Size ukuran = const Size(360, 800),
  double skalaTeks = 1,
  List<Override> tambahan = const [],
  List<String>? pembaru,
}) async {
  await tester.pumpWidget(const SizedBox());
  await pasangSeluler(
    tester,
    config: _live,
    ukuran: ukuran,
    skalaTeks: skalaTeks,
    overrides: [
      ...overridePenyimpanan(cache: cache, pengaturan: pengaturan),
      authRepositoryProvider.overrideWithValue(auth ?? _masuk()),
      hargaAsalProvider.overrideWithValue(harga),
      waktuSekarangProvider.overrideWith((ref) => sekarang ?? jumatMalam),
      pembaruLiveProvider.overrideWith((ref) {
        pembaru?.add('nyala');
        ref.onDispose(() => pembaru?.add('mati'));
      }),
      ...tambahan,
    ],
  );
}

void main() {
  testWidgets('online: angka, status Segar, "diperbarui", tanpa spanduk', (
    tester,
  ) async {
    final cache = cacheSementara(addTearDown);
    await _buka(tester, cache: cache, harga: HargaTiruan());

    expect(find.text('7.412,35'), findsOneWidget);
    expect(find.text('+62,10 (+0,84%)'), findsOneWidget);
    expect(find.text('Segar'), findsOneWidget);
    expect(find.text('Jumat, 4 Des 2026'), findsOneWidget);
    expect(find.text('Pasar sudah tutup'), findsOneWidget);
    expect(find.textContaining('diperbarui '), findsOneWidget);
    expect(find.byType(SpandukOffline), findsNothing);
    expect(isiSemuaCache(cache), contains('7412.35'));
  });

  testWidgets(
    'dibuka lagi tanpa jaringan: data terakhir dengan tag OFFLINE dan tanggal',
    (tester) async {
      final cache = cacheSementara(addTearDown);
      await _buka(tester, cache: cache, harga: HargaTiruan());

      // Dua hari bursa kemudian, mode pesawat.
      await _buka(
        tester,
        cache: cache,
        harga: HargaTiruan(galat: _putus),
        sekarang: DateTime.utc(2026, 12, 8, 14),
      );

      expect(find.text('7.412,35'), findsOneWidget);
      expect(
        find.textContaining(RegExp(r'^OFFLINE · diambil ')),
        findsOneWidget,
      );
      expect(find.text('Menampilkan data tersimpan.'), findsOneWidget);
      // Status dari tanggal data, bukan status baru.
      expect(find.text('Basi, data 4 Des'), findsOneWidget);
      expect(find.text('Data tertinggal 2 hari bursa'), findsOneWidget);
      expect(find.text('Segar'), findsNothing);
    },
  );

  testWidgets('"Coba lagi" setelah jaringan kembali: spanduk hilang', (
    tester,
  ) async {
    final cache = cacheSementara(addTearDown);
    await _buka(tester, cache: cache, harga: HargaTiruan());
    final harga = HargaTiruan(galat: _putus);
    await _buka(tester, cache: cache, harga: harga);
    expect(find.byType(SpandukOffline), findsOneWidget);

    harga
      ..galat = null
      ..daftar = barIhsg(tutup: 7500);
    await tester.tap(
      find.descendant(
        of: find.byType(SpandukOffline),
        matching: find.bySemanticsLabel('Coba lagi'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('7.500,00'), findsOneWidget);
    expect(find.byType(SpandukOffline), findsNothing);
  });

  testWidgets('offline tanpa data tersimpan: "-" dan "Coba lagi" (R12)', (
    tester,
  ) async {
    final cache = cacheSementara(addTearDown);
    final harga = HargaTiruan(galat: _putus);
    await _buka(tester, cache: cache, harga: harga);

    // Dua kartu: IHSG dan bagian peta panas, dua-duanya gagal saat offline.
    expect(find.byType(KartuGagalMuat), findsNWidgets(2));
    expect(find.byType(KartuIhsg), findsNothing);
    // Kalimat yang sama muncul di kartu IHSG dan kartu peta panas.
    expect(
      find.text('Tidak ada koneksi, dan belum ada data tersimpan.'),
      findsNWidgets(2),
    );
    expect(find.textContaining(RegExp(r'\d[.,]\d')), findsNothing);

    harga.galat = null;
    final coba = find.descendant(
      of: find.byType(KartuGagalMuat).first,
      matching: find.bySemanticsLabel('Coba lagi'),
    );
    // Ke tengah layar: di tepi atas, spanduk yang berubah bisa menggesernya.
    await Scrollable.ensureVisible(tester.element(coba), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(coba);
    await tester.pumpAndSettle();
    expect(find.text('7.412,35'), findsOneWidget);
  });

  testWidgets(
    'tidak ada token, kunci, atau kata sandi di cache dan preferensi',
    (tester) async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final cache = cacheSementara(addTearDown);
      final pengaturan = await PengaturanSeluler.buka();
      final auth = AuthTiruan(
        hasilMasuk: const LoginBerhasil(SesiPengguna(userId: 'pengguna-uji')),
      );
      await _buka(
        tester,
        cache: cache,
        harga: HargaTiruan(),
        auth: auth,
        pengaturan: pengaturan,
      );
      await tester.enterText(find.byType(TextField).first, 'a@contoh.invalid');
      await tester.enterText(find.byType(TextField).last, 'sandi-rahasia-uji');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      final wadah = ProviderScope.containerOf(
        tester.element(find.byType(KartuIhsg)),
      );
      wadah.read(sahamTerpilihProvider.notifier).pilih('BBCA');
      await tester.pumpAndSettle();
      await tungguCache(tester);

      final isiPreferensi =
          (await SharedPreferencesAsyncPlatform.instance!.getPreferences(
            const GetPreferencesParameters(filter: PreferencesFilters()),
            const SharedPreferencesOptions(),
          )).toString();
      final semua = '${isiSemuaCache(cache)}\n$isiPreferensi';
      expect(
        semua,
        contains('7412.35'),
        reason: 'pemeriksaan harus ada isinya',
      );
      expect(isiPreferensi, contains('BBCA'));
      for (final rahasia in [
        'sandi-rahasia-uji',
        'a@contoh.invalid',
        'kunci-uji-tidak-boleh-tersimpan',
        'access_token',
        'refresh_token',
      ]) {
        expect(semua, isNot(contains(rahasia)), reason: rahasia);
      }
    },
  );

  testWidgets('saham terpilih diingat setelah app dibuka lagi', (tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final cache = cacheSementara(addTearDown);
    await _buka(
      tester,
      cache: cache,
      harga: HargaTiruan(),
      pengaturan: await PengaturanSeluler.buka(),
    );
    ProviderScope.containerOf(tester.element(find.byType(KartuIhsg)))
        .read(sahamTerpilihProvider.notifier)
        .pilih('TLKM');
    await tester.pumpAndSettle();

    await _buka(
      tester,
      cache: cache,
      harga: HargaTiruan(),
      pengaturan: await PengaturanSeluler.buka(),
    );
    // App selalu dibuka di IHSG; kodenya muncul di tab Detail.
    expect(find.byType(KartuIhsg), findsOneWidget);
    await tester.tap(tombolTab('Detail'));
    await tester.pumpAndSettle();
    expect(find.text('TLKM'), findsOneWidget);
  });

  testWidgets('keluar akun: konfirmasi, cache dihapus, ke layar masuk', (
    tester,
  ) async {
    final cache = cacheSementara(addTearDown);
    final auth = _masuk();
    await _buka(tester, cache: cache, harga: HargaTiruan(), auth: auth);
    expect(isiSemuaCache(cache), isNotEmpty);

    // Sejak A3 tombol Keluar ada di Pengaturan, bukan di bar atas.
    expect(find.bySemanticsLabel('Keluar'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Pengaturan'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.bySemanticsLabel('Keluar'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Keluar'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Batal'));
    await tester.pumpAndSettle();
    expect(auth.panggilanKeluar, 0);
    expect(isiSemuaCache(cache), isNotEmpty);

    await tester.tap(find.bySemanticsLabel('Keluar'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Keluar').last);
    await tester.pumpAndSettle();

    expect(auth.panggilanKeluar, 1);
    expect(isiSemuaCache(cache), isEmpty);
    expect(find.byType(LayarMasuk), findsOneWidget);
  });

  testWidgets(
    'latar belakang: pembaruan dihentikan, dibuka lagi disambung dan disegarkan',
    (tester) async {
      final catatan = <String>[];
      final harga = HargaTiruan();
      await tester.pumpWidget(const SizedBox());
      await pasangSeluler(
        tester,
        config: _live,
        overrides: [
          ...overridePenyimpanan(
            cache: cacheSementara(addTearDown),
            pengaturan: null,
          ),
          authRepositoryProvider.overrideWithValue(_masuk()),
          hargaAsalProvider.overrideWithValue(harga),
          waktuSekarangProvider.overrideWith((ref) => jumatMalam),
          pembaruLiveProvider.overrideWith((ref) {
            catatan.add('nyala');
            ref.onDispose(() => catatan.add('mati'));
          }),
        ],
      );
      expect(catatan, ['nyala']);
      final sebelum = harga.panggilanBar;

      // Panel notifikasi ditarik: tidak ada yang dihentikan.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      expect(catatan, ['nyala']);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      // Berhenti seketika, tanpa menunggu frame.
      expect(catatan, ['nyala', 'mati']);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(minutes: 5));
      expect(catatan, ['nyala', 'mati'], reason: 'tidak menyala sendiri');

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(catatan, ['nyala', 'mati', 'nyala']);
      expect(harga.panggilanBar, greaterThan(sebelum));
    },
  );

  testWidgets('"Coba lagi" menampilkan memuat selagi mencoba', (tester) async {
    final cache = cacheSementara(addTearDown);
    final harga = HargaTiruan(galat: _putus);
    await _buka(tester, cache: cache, harga: harga);
    // Dua kartu: IHSG dan bagian peta panas, dua-duanya gagal saat offline.
    expect(find.byType(KartuGagalMuat), findsNWidgets(2));

    final tahan = Completer<void>();
    harga
      ..galat = null
      ..tahan = tahan;
    final coba = find.descendant(
      of: find.byType(KartuGagalMuat).first,
      matching: find.bySemanticsLabel('Coba lagi'),
    );
    await tester.ensureVisible(coba);
    await tester.pumpAndSettle();
    await tester.tap(coba);
    await tester.pump();
    await tester.pump();
    expect(find.byType(KartuMemuat), findsOneWidget);
    // Kartu peta panas tetap gagal: sumber angka hariannya di fixture masih
    // putus. Yang diuji di sini hanya kartu IHSG yang kembali memuat.
    expect(find.byType(KartuGagalMuat), findsOneWidget);

    tahan.complete();
    await tester.pumpAndSettle();
    expect(find.text('7.412,35'), findsOneWidget);
  });

  testWidgets('sesi berakhir (keluar atau kedaluwarsa): pembaruan berhenti, '
      'masuk lagi membaca ulang', (tester) async {
    final catatan = <String>[];
    final harga = HargaTiruan();
    final auth = _masuk();
    await _buka(
      tester,
      cache: cacheSementara(addTearDown),
      harga: harga,
      auth: auth,
      pembaru: catatan,
    );
    expect(catatan, ['nyala']);

    auth.pancarkan(null);
    await tester.pumpAndSettle();
    expect(find.byType(LayarMasuk), findsOneWidget);
    expect(catatan, ['nyala', 'mati']);

    harga.daftar = barIhsg(tutup: 7600);
    final sebelum = harga.panggilanBar;
    auth.pancarkan(const SesiPengguna(userId: 'pengguna-uji'));
    await tester.pumpAndSettle();
    expect(harga.panggilanBar, greaterThan(sebelum));
    expect(find.text('7.600,00'), findsOneWidget);
    expect(catatan, ['nyala', 'mati', 'nyala']);
  });

  testWidgets('dock mengikuti bilah sistem atau poni di sisi', (tester) async {
    tester.view.padding = const FakeViewPadding(left: 40, right: 24);
    tester.view.viewPadding = const FakeViewPadding(left: 40, right: 24);
    await _buka(
      tester,
      cache: cacheSementara(addTearDown),
      harga: HargaTiruan(),
      ukuran: const Size(800, 400),
    );

    final kotak = tester.getRect(find.byType(DockSeluler));
    expect(kotak.left, 16 + 40);
    expect(kotak.right, 800 - 16 - 24);
  });

  group('kartu IHSG', () {
    for (final status in FreshnessStatus.values) {
      testWidgets('punya tampilan untuk status ${status.name} (aturan e)', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: KartuIhsg(
                RingkasanIhsg(
                  status: status,
                  tanggal: jumat,
                  tutup: 7412.35,
                  selisih: 62.1,
                  persen: 0.84,
                ),
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        final adaAngka =
            status != FreshnessStatus.kosong &&
            status != FreshnessStatus.dimatikan;
        expect(find.text('7.412,35'), adaAngka ? findsOneWidget : findsNothing);
        expect(find.text('-'), adaAngka ? findsNothing : findsOneWidget);
        final nama = status.name[0].toUpperCase() + status.name.substring(1);
        expect(find.textContaining(nama), findsWidgets);
      });
    }

    test('cache lama tidak pernah Segar, walau view menandainya makro', () {
      final hasil = ringkasIhsg(
        barIhsg(),
        segarIhsg(),
        DateTime.utc(2026, 12, 8, 14),
      );
      expect(hasil.status, FreshnessStatus.basi);
      expect(hasil.tertinggal, 2);
    });

    test('tanpa bar: kosong; tanpa baris kesegaran: sebagian', () {
      expect(
        ringkasIhsg(const [], null, jumatMalam).status,
        FreshnessStatus.kosong,
      );
      expect(
        ringkasIhsg(barIhsg(), null, jumatMalam).status,
        FreshnessStatus.sebagian,
      );
    });

    test('akhir pekan: data Jumat masih Segar', () {
      final hasil = ringkasIhsg(
        barIhsg(),
        segarIhsg(),
        DateTime.utc(2026, 12, 6, 3),
      );
      expect(hasil.status, FreshnessStatus.segar);
      expect(hasil.tertinggal, 0);
    });
  });

  for (final skala in const [1.0, 1.3, 2.0]) {
    for (final ukuran in const [Size(360, 800), Size(412, 915)]) {
      testWidgets('spanduk dan kartu tanpa overflow ${ukuran.width.toInt()}x'
          '${ukuran.height.toInt()} teks ${skala}x', (tester) async {
        final cache = cacheSementara(addTearDown);
        await _buka(tester, cache: cache, harga: HargaTiruan());
        await _buka(
          tester,
          cache: cache,
          harga: HargaTiruan(galat: _putus),
          sekarang: DateTime.utc(2026, 12, 8, 14),
          ukuran: ukuran,
          skalaTeks: skala,
        );
        expect(find.byType(SpandukOffline), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
