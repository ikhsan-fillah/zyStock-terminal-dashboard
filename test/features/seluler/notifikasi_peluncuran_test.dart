// Ketukan notifikasi "ringkasan": peluncuran dingin dan app di latar. Memakai
// PengirimNotifikasiAndroid yang asli; hanya plugin-nya yang ditiru, jadi
// jalur baca detail peluncuran dan callback ketukan ikut diuji.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/repositories/auth_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/seluler/pengaturan_seluler.dart';
import 'package:zystock/data/seluler/pengirim_notifikasi.dart';
import 'package:zystock/data/seluler/providers_seluler.dart';
import 'package:zystock/data/seluler/ringkasan_contoh.dart';
import 'package:zystock/features/seluler/layar_masuk.dart';
import 'package:zystock/features/seluler/layar_ringkasan.dart';
import 'package:zystock/features/seluler/rute_seluler.dart';

import '../shell/fake_auth.dart';
import 'pasang_seluler.dart';
import 'tiruan_seluler.dart';

const AppConfig _live = AppConfig(
  supabaseUrl: 'https://contoh.invalid',
  supabasePublishableKey: 'kunci-uji',
  modeMentah: 'live',
);

const _sesi = SesiPengguna(userId: 'pengguna-uji');

typedef _Kiriman = ({
  String? judul,
  String? isi,
  NotificationDetails? rincian,
  String? muatan,
});

class _PluginTiruan extends Fake implements FlutterLocalNotificationsPlugin {
  _PluginTiruan({this.awal});

  /// Detail peluncuran yang dilaporkan Android.
  final NotificationAppLaunchDetails? awal;

  DidReceiveNotificationResponseCallback? saatDitekan;
  final terkirim = <_Kiriman>[];

  @override
  Future<bool?> initialize({
    required InitializationSettings settings,
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
    DidReceiveBackgroundNotificationResponseCallback?
    onDidReceiveBackgroundNotificationResponse,
  }) async {
    saatDitekan = onDidReceiveNotificationResponse;
    return true;
  }

  @override
  T? resolvePlatformSpecificImplementation<
    T extends FlutterLocalNotificationsPlatform
  >() => null;

  @override
  Future<NotificationAppLaunchDetails?>
  getNotificationAppLaunchDetails() async => awal;

  @override
  Future<void> show({
    required int id,
    String? title,
    String? body,
    NotificationDetails? notificationDetails,
    String? payload,
  }) async {
    terkirim.add((
      judul: title,
      isi: body,
      rincian: notificationDetails,
      muatan: payload,
    ));
  }
}

NotificationResponse _ketukan({String? muatan = 'ringkasan', String? aksi}) =>
    NotificationResponse(
      notificationResponseType: aksi == null
          ? NotificationResponseType.selectedNotification
          : NotificationResponseType.selectedNotificationAction,
      payload: muatan,
      actionId: aksi,
    );

NotificationAppLaunchDetails _dariNotifikasi({String? aksi}) =>
    NotificationAppLaunchDetails(
      true,
      notificationResponse: _ketukan(aksi: aksi),
    );

/// App mode live dengan [auth]; bacaan data ditiru.
Future<PengirimNotifikasiAndroid> _pasang(
  WidgetTester tester,
  _PluginTiruan plugin, {
  required AuthTiruan auth,
}) async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final pengaturan = await PengaturanSeluler.buka();
  final pengirim = PengirimNotifikasiAndroid(plugin);
  await pasangSeluler(
    tester,
    config: _live,
    overrides: [
      ...overridePenyimpanan(
        cache: cacheSementara(addTearDown),
        pengaturan: pengaturan,
      ),
      authRepositoryProvider.overrideWithValue(auth),
      hargaAsalProvider.overrideWithValue(HargaTiruan()),
      pengirimNotifikasiProvider.overrideWithValue(pengirim),
    ],
  );
  return pengirim;
}

String _lokasi(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Scaffold).first))
        .routerDelegate
        .currentConfiguration
        .uri
        .path;

Future<void> _keLatarLaluKetuk(
  WidgetTester tester,
  _PluginTiruan plugin,
  NotificationResponse ketukan,
) async {
  for (final s in const [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
  plugin.saatDitekan!(ketukan);
  for (final s in const [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
  await tester.pumpAndSettle();
}

void main() {
  for (final (nama, aksi) in const [
    ('badan notifikasi', null),
    ('tombol "Buka ringkasan"', 'buka'),
  ]) {
    testWidgets('peluncuran dingin dari $nama membuka Ringkasan', (
      tester,
    ) async {
      final plugin = _PluginTiruan(awal: _dariNotifikasi(aksi: aksi));
      await _pasang(tester, plugin, auth: AuthTiruan(sesi: _sesi));

      expect(find.byType(LayarRingkasan), findsOneWidget);
      expect(_lokasi(tester), rutRingkasanSeluler);
    });
  }

  testWidgets('dibuka biasa (bukan dari notifikasi): tetap di IHSG', (
    tester,
  ) async {
    final plugin = _PluginTiruan(
      awal: const NotificationAppLaunchDetails(false),
    );
    await _pasang(tester, plugin, auth: AuthTiruan(sesi: _sesi));

    expect(find.byType(LayarRingkasan), findsNothing);
    expect(_lokasi(tester), rutIhsgSeluler);
  });

  testWidgets('peluncuran dingin tanpa sesi: sesudah masuk ke Ringkasan', (
    tester,
  ) async {
    final auth = AuthTiruan(hasilMasuk: const LoginBerhasil(_sesi));
    await _pasang(tester, _PluginTiruan(awal: _dariNotifikasi()), auth: auth);
    expect(find.byType(LayarMasuk), findsOneWidget);
    expect(find.byType(LayarRingkasan), findsNothing);

    auth.pancarkan(_sesi);
    await tester.pumpAndSettle();

    expect(find.byType(LayarRingkasan), findsOneWidget);
    expect(_lokasi(tester), rutRingkasanSeluler);
  });

  testWidgets('detail peluncuran dipakai sekali saja', (tester) async {
    final plugin = _PluginTiruan(awal: _dariNotifikasi());
    final pengirim = await _pasang(
      tester,
      plugin,
      auth: AuthTiruan(sesi: _sesi),
    );
    expect(_lokasi(tester), rutRingkasanSeluler);

    // Masuk lagi memanggil dengarkan lagi; ketukan lama tidak boleh terulang.
    expect(await pengirim.dengarkan((_) {}), isNull);
  });

  for (final (dari, rute) in const [
    ('tab Detail', rutDetailSeluler),
    ('tab Analisa', rutAnalisaSeluler),
    ('Pengaturan', rutPengaturanSeluler),
  ]) {
    testWidgets('app di latar di $dari: ketukan membuka Ringkasan', (
      tester,
    ) async {
      final plugin = _PluginTiruan();
      await _pasang(tester, plugin, auth: AuthTiruan(sesi: _sesi));
      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
      if (rute == rutPengaturanSeluler) {
        unawaited(router.push<void>(rute));
      } else {
        router.go(rute);
      }
      await tester.pumpAndSettle();
      expect(find.byType(LayarRingkasan), findsNothing);

      await _keLatarLaluKetuk(tester, plugin, _ketukan());

      expect(find.byType(LayarRingkasan), findsOneWidget);
      expect(_lokasi(tester), rutRingkasanSeluler);
    });
  }

  testWidgets('notifikasi asli: muatan ringkasan dan kanal 21.45-22.15', (
    tester,
  ) async {
    final plugin = _PluginTiruan();
    final pengirim = PengirimNotifikasiAndroid(plugin);

    await pengirim.ringkasan(ringkasanContoh.first);

    final kiriman = plugin.terkirim.single;
    expect(kiriman.muatan, 'ringkasan');
    expect(
      kiriman.rincian!.android!.channelDescription,
      'Satu notifikasi per hari bursa, sekitar 21.45-22.15 WIB.',
    );
  });
}
