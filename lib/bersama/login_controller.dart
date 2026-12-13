import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/auth_repository.dart';
import 'auth_provider.dart';

/// State layar login. Tidak menyimpan email maupun kata sandi.
class StateLogin {
  /// Membuat state login.
  const StateLogin({this.sedangProses = false, this.galat});

  /// Apakah permintaan masuk sedang berjalan.
  final bool sedangProses;

  /// Alasan gagal terakhir, null bila belum ada atau sedang mencoba lagi.
  final GalatLogin? galat;
}

/// Pesan galat Bahasa Indonesia untuk pengguna.
String pesanGalatLogin(GalatLogin galat) => switch (galat) {
      GalatLogin.kredensialSalah => 'Email atau kata sandi salah.',
      GalatLogin.tidakAdaJaringan =>
        'Tidak ada koneksi ke server. Periksa internet Anda lalu coba lagi.',
      GalatLogin.serverBermasalah =>
        'Server sedang bermasalah. Coba lagi beberapa saat lagi.',
      GalatLogin.tidakTerduga => 'Terjadi kesalahan tak terduga. Coba lagi.',
    };

/// Mengendalikan proses masuk.
class LoginController extends Notifier<StateLogin> {
  @override
  StateLogin build() => const StateLogin();

  /// Mencoba masuk. Email dan kata sandi hanya diteruskan ke repositori,
  /// tidak disimpan di state dan tidak dicatat.
  Future<void> masuk({required String email, required String kataSandi}) async {
    if (state.sedangProses) return;
    state = const StateLogin(sedangProses: true);
    final hasil = await ref
        .read(authProvider.notifier)
        .masuk(email: email, kataSandi: kataSandi);
    if (!ref.mounted) return;
    state = switch (hasil) {
      LoginBerhasil() => const StateLogin(),
      LoginGagal(:final galat) => StateLogin(galat: galat),
    };
  }
}

/// Controller layar login.
final loginControllerProvider =
    NotifierProvider<LoginController, StateLogin>(LoginController.new);
