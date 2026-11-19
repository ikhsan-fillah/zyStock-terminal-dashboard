import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/providers.dart';
import '../../data/repositories/repositori_auth.dart';

/// Status autentikasi untuk UI dan router.
sealed class StatusAuth {
  const StatusAuth();
}

/// Sudah masuk.
final class AuthMasuk extends StatusAuth {
  /// Membuat status masuk.
  const AuthMasuk(this.sesi);

  /// Sesi yang aktif.
  final SesiPengguna sesi;
}

/// Belum masuk (atau sesi berakhir).
final class AuthKeluar extends StatusAuth {
  /// Membuat status keluar.
  const AuthKeluar();
}

/// Mengikuti sesi dari [RepositoriAuth]. Sesi tersimpan sudah terpasang saat
/// Supabase selesai diinisialisasi, jadi tidak ada keadaan "memuat".
class AuthNotifier extends Notifier<StatusAuth> {
  @override
  StatusAuth build() {
    final repo = ref.watch(repositoriAuthProvider);
    final langganan = repo.perubahanSesi.listen(
      (sesi) => state = _dari(sesi),
      // Galat aliran (mis. gagal menyegarkan token tanpa jaringan) tidak boleh
      // menjatuhkan aplikasi dan tidak dicatat.
      onError: (Object _) {},
    );
    ref.onDispose(() => unawaited(langganan.cancel()));
    return _dari(repo.sesiSaatIni);
  }

  static StatusAuth _dari(SesiPengguna? sesi) =>
      sesi == null ? const AuthKeluar() : AuthMasuk(sesi);

  /// Masuk dengan email dan kata sandi. Status ikut berubah bila berhasil.
  Future<HasilLogin> masuk({
    required String email,
    required String kataSandi,
  }) async {
    final hasil = await ref
        .read(repositoriAuthProvider)
        .masuk(email: email, kataSandi: kataSandi);
    if (hasil is LoginBerhasil) state = AuthMasuk(hasil.sesi);
    return hasil;
  }

  /// Keluar. Status menjadi [AuthKeluar] bila sesi memang sudah hilang.
  Future<void> keluar() async {
    final repo = ref.read(repositoriAuthProvider);
    await repo.keluar();
    state = _dari(repo.sesiSaatIni);
  }
}

/// Status autentikasi saat ini.
final authProvider =
    NotifierProvider<AuthNotifier, StatusAuth>(AuthNotifier.new);
