/// Inisialisasi klien Supabase (kunci publishable + sesi login pengguna).
///
/// HANYA MEMBACA (CLAUDE.md aturan b): satu-satunya penulisan yang diizinkan
/// adalah tabel `watchlist` (P7). Tidak ada `service_role`, kunci AI, kata
/// sandi, atau token di kode ini.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_config.dart';
import 'secure_local_storage.dart';

/// Klien Supabase. Nilainya dipasang lewat `overrideWithValue` di main()
/// setelah [inisialisasiSupabase] (composition root). Mode sample tidak
/// memasangnya sehingga membacanya di mode itu adalah galat pemrograman.
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  throw StateError(
    'supabaseClientProvider belum dipasang. Mode live harus memanggil '
    'inisialisasiSupabase() di main() lebih dulu.',
  );
});

/// Kunci penyimpanan sesi, mengikuti pola bawaan paket (`sb-<ref>-auth-token`).
String kunciSesiDariUrl(String url) =>
    'sb-${Uri.parse(url).host.split('.').first}-auth-token';

/// Menyiapkan Supabase dan mengembalikan kliennya.
///
/// - Kunci: parameter `publishableKey` (di supabase_flutter 2.18.3 parameter
///   `anonKey` sudah deprecated).
/// - Sesi disimpan di penyimpanan aman ([SecureLocalStorage]) dan dipulihkan
///   otomatis saat aplikasi dibuka lagi.
/// - `debug: false` supaya paket tidak menulis log auth.
/// - `detectSessionInUri: false`: tidak ada OAuth/tautan masuk, jadi
///   pengamat tautan dalam (deep link) tidak perlu dijalankan.
Future<SupabaseClient> inisialisasiSupabase(AppConfig config) async {
  await Supabase.initialize(
    url: config.supabaseUrl,
    publishableKey: config.supabasePublishableKey,
    debug: false,
    authOptions: FlutterAuthClientOptions(
      localStorage: SecureLocalStorage(
        kunciSesi: kunciSesiDariUrl(config.supabaseUrl),
      ),
      pkceAsyncStorage: const SecureGotrueAsyncStorage(),
      detectSessionInUri: false,
    ),
  );
  return Supabase.instance.client;
}
