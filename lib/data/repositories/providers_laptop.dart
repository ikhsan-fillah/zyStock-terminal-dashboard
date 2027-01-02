/// Provider repositori antrean "ke laptop" (PUTUSAN Ikhsan 18 Des 2026),
/// dipakai bersama: HP mengantrekan, desktop mengerjakan. Berkas terpisah dari
/// `providers.dart` supaya tidak bentrok dengan tahap lain.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../supabase/supabase_client_provider.dart';
import 'permintaan_laptop_repository.dart';
import 'providers.dart' show appConfigProvider;

/// Null = fitur tidak tersedia (mode contoh, atau belum dipasang). Dipasang di
/// `main.dart` dan `main_android.dart` lewat [permintaanLaptopUntukMode]; tes
/// menimpanya dengan tiruan.
final permintaanLaptopRepositoryProvider =
    Provider<PermintaanLaptopRepository?>((ref) => null);

/// Repositori live untuk mode live, null untuk mode lain (mode contoh tidak
/// punya antrean).
PermintaanLaptopRepository? permintaanLaptopUntukMode(Ref ref) {
  if (ref.watch(appConfigProvider).mode != ModeData.live) return null;
  try {
    return PermintaanLaptopRepositoryLive(ref.watch(supabaseClientProvider));
  } on StateError {
    // Klien Supabase tidak terpasang (env tidak lengkap): tanpa antrean.
    return null;
  }
}
