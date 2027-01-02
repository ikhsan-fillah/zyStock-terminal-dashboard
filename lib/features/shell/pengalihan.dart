import '../../bersama/auth_provider.dart';
import 'rute.dart';

/// Menentukan pengalihan router dari status auth dan lokasi saat ini.
/// Mengembalikan null bila tidak perlu dialihkan.
///
/// - belum masuk: semua lokasi dialihkan ke /login;
/// - sudah masuk: /login dialihkan ke IHSG (DD27, USULAN).
String? tentukanPengalihan(StatusAuth status, String lokasi) {
  return switch (status) {
    AuthKeluar() => lokasi == rutLogin ? null : rutLogin,
    AuthMasuk() => lokasi == rutLogin ? rutIhsg : null,
  };
}
