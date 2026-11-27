import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'data/repositories/providers.dart';
import 'data/supabase/supabase_client_provider.dart';
import 'ui/tema/zy_zoom.dart';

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

  // Hanya pilihan zoom (bukan rahasia). Gagal dibaca: pakai bawaan.
  const kunciZoom = 'zoom_tampilan';
  SharedPreferences? preferensi;
  try {
    preferensi = await SharedPreferences.getInstance();
  } catch (_) {
    preferensi = null;
  }

  runApp(ProviderScope(
    overrides: [
      zoomAwalProvider.overrideWithValue(
        preferensi?.getDouble(kunciZoom) ?? zoomBawaan,
      ),
      simpanZoomProvider.overrideWithValue(
        (z) => preferensi?.setDouble(kunciZoom, z),
      ),
      if (klien != null) supabaseClientProvider.overrideWithValue(klien),
      if (galat != null) galatBootstrapProvider.overrideWithValue(galat),
    ],
    child: const ZyStockApp(),
  ));
}
