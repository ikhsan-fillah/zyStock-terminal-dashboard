/// Composition root repositori: satu-satunya tempat yang memilih implementasi
/// live atau contoh berdasarkan [AppConfig].
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../supabase/supabase_client_provider.dart';
import 'berita_repository.dart';
import 'broker_repository.dart';
import 'harga_repository.dart';
import 'harga_repository_contoh.dart';
import 'harga_repository_live.dart';
import 'ml_repository.dart';
import 'repositori_auth.dart';
import 'repositori_auth_contoh.dart';
import 'repositori_auth_live.dart';
import 'repositori_cek_koneksi.dart';
import 'repositori_cek_koneksi_contoh.dart';
import 'repositori_cek_koneksi_live.dart';
import 'repositori_belum_dibuat.dart';
import 'repositori_sumber_data.dart';
import 'repositori_sumber_data_contoh.dart';
import 'repositori_sumber_data_live.dart';
import 'swing_repository.dart';
import 'watchlist_repository.dart';
import 'watchlist_repository_contoh.dart';
import 'watchlist_repository_live.dart';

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

/// Repositori harga sesuai mode.
final hargaRepositoryProvider = Provider<HargaRepository>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return switch (mode) {
    ModeData.sample => const HargaRepositoryContoh(),
    ModeData.live || null =>
      HargaRepositoryLive(ref.watch(supabaseClientProvider)),
  };
});

/// Repositori watchlist sesuai mode.
final watchlistRepositoryProvider = Provider<WatchlistRepository>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return switch (mode) {
    ModeData.sample => const WatchlistRepositoryContoh(),
    ModeData.live || null =>
      WatchlistRepositoryLive(ref.watch(supabaseClientProvider)),
  };
});

/// Repositori ML (kerangka; dibuat di P10).
final mlRepositoryProvider = Provider<MlRepository>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return mode == ModeData.sample
      ? const MlRepositoryContoh()
      : const MlRepositoryLive();
});

/// Repositori broker (kerangka; dibuat di P11).
final brokerRepositoryProvider = Provider<BrokerRepository>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return mode == ModeData.sample
      ? const BrokerRepositoryContoh()
      : const BrokerRepositoryLive();
});

/// Repositori swing (kerangka; dibuat di P12).
final swingRepositoryProvider = Provider<SwingRepository>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return mode == ModeData.sample
      ? const SwingRepositoryContoh()
      : const SwingRepositoryLive();
});

/// Repositori berita (kerangka; dibuat di P13).
final beritaRepositoryProvider = Provider<BeritaRepository>((ref) {
  final mode = ref.watch(appConfigProvider).mode;
  return mode == ModeData.sample
      ? const BeritaRepositoryContoh()
      : const BeritaRepositoryLive();
});
