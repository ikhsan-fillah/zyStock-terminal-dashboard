import 'dart:async';
import 'dart:io' show SocketException;

import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_repository.dart';

/// Mengelompokkan galat saat login ke [GalatLogin]. Hanya memeriksa jenis dan
/// kode galat, tidak pernah membaca atau mencetak pesan/kredensial.
GalatLogin klasifikasiGalatLogin(Object galat) {
  // `gotrue` mengisi kode status hanya bila server menjawab 500 ke atas.
  if (galat is AuthRetryableFetchException && galat.statusCode != null) {
    return GalatLogin.serverBermasalah;
  }
  if (galat is AuthRetryableFetchException ||
      galat is SocketException ||
      galat is TimeoutException) {
    return GalatLogin.tidakAdaJaringan;
  }
  if (galat is AuthApiException && galat.code == 'invalid_credentials') {
    return GalatLogin.kredensialSalah;
  }
  return GalatLogin.tidakTerduga;
}

/// Implementasi live memakai Supabase Auth (email dan kata sandi).
class AuthRepositoryLive implements AuthRepository {
  /// Membuat repositori dari [klien] yang sudah diinisialisasi.
  const AuthRepositoryLive(this._klien);

  final SupabaseClient _klien;

  static SesiPengguna? _petakan(Session? sesi) =>
      sesi == null ? null : SesiPengguna(userId: sesi.user.id);

  @override
  SesiPengguna? get sesiSaatIni => _petakan(_klien.auth.currentSession);

  @override
  Stream<SesiPengguna?> get perubahanSesi =>
      _klien.auth.onAuthStateChange.map((state) => _petakan(state.session));

  @override
  Future<HasilLogin> masuk({
    required String email,
    required String kataSandi,
  }) async {
    try {
      final respons = await _klien.auth.signInWithPassword(
        email: email.trim(),
        password: kataSandi,
      );
      final sesi = _petakan(respons.session);
      if (sesi == null) return const LoginGagal(GalatLogin.tidakTerduga);
      return LoginBerhasil(sesi);
    } catch (galat) {
      // Sengaja tidak dicatat: pesan galat bisa memuat data masukan.
      return LoginGagal(klasifikasiGalatLogin(galat));
    }
  }

  @override
  Future<void> keluar() async {
    try {
      await _klien.auth.signOut(scope: SignOutScope.local);
    } on AuthException {
      // Gagal menghubungi server saat keluar: sesi tetap ada dan pengguna
      // bisa mengulang. Tidak dicatat.
    }
  }

  @override
  Future<SesiPengguna?> segarkanSesi() async {
    // G6: tanpa sesi tersimpan tidak ada yang disegarkan.
    if (_klien.auth.currentSession == null) return null;
    try {
      final respons = await _klien.auth.refreshSession();
      return _petakan(respons.session ?? _klien.auth.currentSession);
    } catch (_) {
      // Sengaja tidak dicatat: pesan galat bisa memuat token. Pemanggil hanya
      // perlu tahu sesi tidak valid.
      return null;
    }
  }
}
