import 'repositori_auth.dart';

/// Implementasi contoh (mode sample): tanpa Supabase dan tanpa login. Pengguna
/// selalu dianggap masuk sebagai pengguna contoh.
class RepositoriAuthContoh implements RepositoriAuth {
  /// Membuat repositori auth contoh.
  const RepositoriAuthContoh();

  static const SesiPengguna _sesi = SesiPengguna(userId: 'pengguna-contoh');

  @override
  SesiPengguna? get sesiSaatIni => _sesi;

  @override
  Stream<SesiPengguna?> get perubahanSesi => const Stream.empty();

  @override
  Future<HasilLogin> masuk({
    required String email,
    required String kataSandi,
  }) async =>
      const LoginBerhasil(_sesi);

  @override
  Future<void> keluar() async {}
}
