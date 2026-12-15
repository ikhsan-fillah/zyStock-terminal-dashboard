/// Antarmuka autentikasi. UI dan provider tidak tahu apakah di baliknya
/// Supabase (live) atau sesi contoh (sample).
library;

/// Sesi pengguna yang sedang masuk. Sengaja hanya memuat id: tidak ada token,
/// email, atau kata sandi yang lewat ke lapis atas.
class SesiPengguna {
  /// Membuat sesi untuk pengguna [userId].
  const SesiPengguna({required this.userId});

  /// Id pengguna (`auth.uid()`).
  final String userId;
}

/// Alasan login gagal. Pesannya (Bahasa Indonesia) ada di lapis UI.
enum GalatLogin {
  /// Email atau kata sandi salah.
  kredensialSalah,

  /// Tidak ada koneksi ke server.
  tidakAdaJaringan,

  /// Server menjawab, tetapi dengan galat 500 ke atas (mis. 504).
  serverBermasalah,

  /// Galat lain yang tidak diduga.
  tidakTerduga,
}

/// Hasil percobaan masuk.
sealed class HasilLogin {
  const HasilLogin();
}

/// Masuk berhasil.
final class LoginBerhasil extends HasilLogin {
  /// Membuat hasil berhasil.
  const LoginBerhasil(this.sesi);

  /// Sesi yang baru terbentuk.
  final SesiPengguna sesi;
}

/// Masuk gagal karena [galat].
final class LoginGagal extends HasilLogin {
  /// Membuat hasil gagal.
  const LoginGagal(this.galat);

  /// Alasan gagal.
  final GalatLogin galat;
}

/// Repositori autentikasi.
abstract interface class AuthRepository {
  /// Sesi saat ini, atau null bila belum masuk. Sesi tersimpan sudah terpasang
  /// begitu inisialisasi selesai.
  SesiPengguna? get sesiSaatIni;

  /// Perubahan sesi: nilai baru setiap masuk, keluar, atau sesi kedaluwarsa
  /// (null = keluar).
  Stream<SesiPengguna?> get perubahanSesi;

  /// Masuk dengan email dan kata sandi. Tidak pernah melempar; kegagalan
  /// dikembalikan sebagai [LoginGagal]. Argumen tidak pernah dicatat.
  Future<HasilLogin> masuk({required String email, required String kataSandi});

  /// Keluar dari sesi ini.
  Future<void> keluar();

  /// Menyegarkan token sesi ke server (G6 analisa B: dipanggil sebelum mulai
  /// dan sekali lagi tepat sebelum insert). Mengembalikan sesi yang valid
  /// setelahnya, atau null bila belum masuk atau penyegaran gagal (mis. tanpa
  /// jaringan). Tidak pernah melempar dan tidak mencatat token.
  Future<SesiPengguna?> segarkanSesi();
}
