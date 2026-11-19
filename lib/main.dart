import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'data/repositories/providers.dart';
import 'data/supabase/supabase_client_provider.dart';

/// Composition root: di mode live, siapkan Supabase sebelum aplikasi tampil
/// dan pasang kliennya lewat override. Mode sample tidak menyentuh Supabase.
Future<void> main() async {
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

  runApp(ProviderScope(
    overrides: [
      if (klien != null) supabaseClientProvider.overrideWithValue(klien),
      if (galat != null) galatBootstrapProvider.overrideWithValue(galat),
    ],
    child: const ZyStockApp(),
  ));
}
