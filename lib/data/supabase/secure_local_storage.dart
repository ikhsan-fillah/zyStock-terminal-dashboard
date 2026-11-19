/// Penyimpanan sesi login di penyimpanan aman sistem (bukan teks biasa).
///
/// Bawaan supabase_flutter memakai SharedPreferences, yang di Windows berupa
/// berkas JSON teks biasa. Di sini sesi disimpan lewat flutter_secure_storage
/// (Windows: dienkripsi). Nilai sesi (token) TIDAK PERNAH dicetak ke log.
library;

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// [LocalStorage] milik paket Supabase yang menyimpan sesi di
/// [FlutterSecureStorage].
class SecureLocalStorage extends LocalStorage {
  /// Membuat penyimpanan sesi dengan kunci [kunciSesi].
  const SecureLocalStorage({
    required this.kunciSesi,
    this.penyimpanan = const FlutterSecureStorage(),
  });

  /// Kunci tempat sesi disimpan.
  final String kunciSesi;

  /// Penyimpanan aman yang dipakai.
  final FlutterSecureStorage penyimpanan;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasAccessToken() => penyimpanan.containsKey(key: kunciSesi);

  @override
  Future<String?> accessToken() => penyimpanan.read(key: kunciSesi);

  @override
  Future<void> removePersistedSession() =>
      penyimpanan.delete(key: kunciSesi);

  @override
  Future<void> persistSession(String persistSessionString) =>
      penyimpanan.write(key: kunciSesi, value: persistSessionString);
}

/// Penyimpanan aman untuk verifier PKCE milik paket auth. Email dan kata
/// sandi tidak memakai PKCE, tetapi bawaannya SharedPreferences (teks biasa),
/// jadi diganti agar tidak ada jalur yang menulis rahasia sebagai teks biasa.
class SecureGotrueAsyncStorage extends GotrueAsyncStorage {
  /// Membuat penyimpanan PKCE aman.
  const SecureGotrueAsyncStorage({
    this.penyimpanan = const FlutterSecureStorage(),
  });

  /// Penyimpanan aman yang dipakai.
  final FlutterSecureStorage penyimpanan;

  @override
  Future<String?> getItem({required String key}) =>
      penyimpanan.read(key: key);

  @override
  Future<void> setItem({required String key, required String value}) =>
      penyimpanan.write(key: key, value: value);

  @override
  Future<void> removeItem({required String key}) =>
      penyimpanan.delete(key: key);
}
