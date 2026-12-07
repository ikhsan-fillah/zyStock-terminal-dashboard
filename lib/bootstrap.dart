/// Composition root bersama untuk desktop (`main.dart`) dan HP
/// (`main_android.dart`): siapkan binding, konfigurasi, dan Supabase, lalu
/// jalankan aplikasi di dalam `ProviderScope`.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/app_config.dart';
import 'data/repositories/providers.dart';
import 'data/supabase/supabase_client_provider.dart';

/// Menjalankan [app]. Di mode live, Supabase disiapkan sebelum aplikasi tampil
/// dan kliennya dipasang lewat override; mode sample tidak menyentuh Supabase.
///
/// [overridePlatform] memasang hal yang berbeda antar platform (zoom di
/// desktop, cache di HP). Dipanggil setelah binding siap dan Supabase
/// disiapkan, sebelum `runApp`, supaya frame pertama sudah benar.
Future<void> jalankanZyStock({
  required Widget app,
  Future<List<Override>> Function()? overridePlatform,
}) async {
  WidgetsFlutterBinding.ensureInitialized();

  final config = AppConfig.dariLingkungan();
  SupabaseClient? klien;
  String? galat;

  if (config.siap && config.mode == ModeData.live) {
    try {
      klien = await inisialisasiSupabase(config);
    } catch (_) {
      // Detail galat sengaja tidak dicatat atau ditampilkan: bisa memuat nilai
      // konfigurasi. Pengguna diarahkan memeriksa env/app.json.
      galat = 'Gagal menyiapkan koneksi ke Supabase';
    }
  }

  final tambahan = await overridePlatform?.call() ?? const <Override>[];

  runApp(
    ProviderScope(
      overrides: [
        ...tambahan,
        if (klien != null) supabaseClientProvider.overrideWithValue(klien),
        if (galat != null) galatBootstrapProvider.overrideWithValue(galat),
      ],
      child: app,
    ),
  );
}
