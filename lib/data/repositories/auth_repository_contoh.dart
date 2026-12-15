import 'auth_repository.dart';

/// Implementasi contoh (mode sample): tanpa Supabase dan tanpa login. Pengguna
/// selalu dianggap masuk sebagai pengguna contoh.
class AuthRepositoryContoh implements AuthRepository {
  /// Membuat repositori auth contoh.
  const AuthRepositoryContoh();

  static const SesiPengguna _sesi = SesiPengguna(userId: 'pengguna-contoh');

  @override
  SesiPengguna? get sesiSaatIni => _sesi;

  @override
  Stream<SesiPengguna?> get perubahanSesi => const Stream.empty();

  @override
  Future<HasilLogin> masuk({
    required String email,
    required String kataSandi,
  }) async => const LoginBerhasil(_sesi);

  @override
  Future<void> keluar() async {}

  @override
  Future<SesiPengguna?> segarkanSesi() async => _sesi;
}
