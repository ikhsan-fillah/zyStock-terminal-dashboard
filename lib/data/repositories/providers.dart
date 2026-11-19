/// Composition root repositori: satu-satunya tempat yang memilih implementasi
/// live atau contoh berdasarkan [AppConfig].
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../supabase/supabase_client_provider.dart';
import 'repositori_auth.dart';
import 'repositori_auth_contoh.dart';
import 'repositori_auth_live.dart';
import 'repositori_cek_koneksi.dart';
import 'repositori_cek_koneksi_contoh.dart';
import 'repositori_cek_koneksi_live.dart';
import 'repositori_sumber_data.dart';
import 'repositori_sumber_data_contoh.dart';
import 'repositori_sumber_data_live.dart';

/// Konfigurasi aplikasi. Uji menimpanya dengan `overrideWithValue`.
final appConfigProvider = Provider<AppConfig>(
  (ref) => AppConfig.dariLingkungan(),
);

/// Repositori sumber data sesuai mode. Mode tak dikenal jatuh ke live karena
/// layar galat env sudah mencegah aplikasi sampai ke sini.
final repositoriSumberDataProvider = Provider<RepositoriSumberData>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return switch (mode) {
    ModeData.sample => const RepositoriSumberDataContoh(),
    ModeData.live || null => const RepositoriSumberDataLive(),
  };
});

/// Repositori autentikasi sesuai mode. Mode sample tidak memakai Supabase dan
/// tidak butuh login.
final repositoriAuthProvider = Provider<RepositoriAuth>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return switch (mode) {
    ModeData.sample => const RepositoriAuthContoh(),
    ModeData.live || null =>
      RepositoriAuthLive(ref.watch(supabaseClientProvider)),
  };
});

/// Repositori smoke test koneksi (rute debug /cek).
final repositoriCekKoneksiProvider = Provider<RepositoriCekKoneksi>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return switch (mode) {
    ModeData.sample => const RepositoriCekKoneksiContoh(),
    ModeData.live || null =>
      RepositoriCekKoneksiLive(ref.watch(supabaseClientProvider)),
  };
});

/// Galat saat menyiapkan koneksi di main() (null = baik). Dipasang lewat
/// override; pesannya tidak memuat detail yang bisa membocorkan kunci.
final galatBootstrapProvider = Provider<String?>((ref) => null);
