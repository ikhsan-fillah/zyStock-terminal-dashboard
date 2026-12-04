/// Pembantu uji widget Jurnal.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/keadaan_broker.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/repositories/broker_repository_contoh.dart';
import 'package:zystock/data/repositories/ml_repository_contoh.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/features/shell/data_status.dart';
import 'package:zystock/features/swing/layar_swing.dart';

import '../../shell/fake_harga.dart';

/// Konfigurasi mode sample.
const configSample = AppConfig(
  supabaseUrl: '',
  supabasePublishableKey: '',
  modeMentah: 'sample',
);

/// Konfigurasi mode live (repositori swing ditimpa uji; tanpa jaringan).
const configLive = AppConfig(
  supabaseUrl: 'https://contoh.invalid',
  supabasePublishableKey: 'uji',
  modeMentah: 'live',
);

/// "Jam sekarang" tetap: Jumat 4 Des 2026 pagi WIB.
final jamUji = DateTime.utc(2026, 12, 4, 3);

/// Override dasar untuk memasang halaman swing.
List<Override> overrideDasar(AppConfig config) => [
  appConfigProvider.overrideWithValue(config),
  waktuSekarangProvider.overrideWithValue(jamUji),
  hargaRepositoryProvider.overrideWithValue(const HargaTiruan()),
  mlRepositoryProvider.overrideWithValue(const MlRepositoryContoh()),
  watchlistRepositoryProvider.overrideWithValue(WatchlistRepositoryContoh()),
  brokerRepositoryProvider.overrideWithValue(
    const BrokerRepositoryContoh(keadaan: KeadaanBroker.kosong),
  ),
];

/// Memasang halaman Analisa swing dan membuka sub tab Jurnal.
Future<void> pasangJurnal(
  WidgetTester tester, {
  AppConfig config = configSample,
  List<Override> tambahan = const [],
  Size ukuran = const Size(1440, 900),
}) async {
  tester.view.physicalSize = ukuran;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [...overrideDasar(config), ...tambahan],
      child: const MaterialApp(home: Scaffold(body: LayarSwing())),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Jurnal dan evaluasi'));
  await tester.pumpAndSettle();
}
