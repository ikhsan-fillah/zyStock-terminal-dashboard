/// Rute app HP dan aturan pengalihannya. Terpisah dari router desktop.
library;

import '../../bersama/auth_provider.dart';

/// Layar masuk.
const String rutMasukSeluler = '/login';

/// Tab IHSG, halaman awal.
const String rutIhsgSeluler = '/ihsg';

/// Tab Detail saham terpilih.
const String rutDetailSeluler = '/detail';

/// Tab Analisa.
const String rutAnalisaSeluler = '/analisa';

/// Menentukan pengalihan: belum masuk ke [rutMasukSeluler]; sudah masuk tetapi
/// masih di layar masuk ke [rutIhsgSeluler]. Null bila tidak perlu dialihkan.
String? pengalihanSeluler(StatusAuth status, String lokasi) => switch (status) {
  AuthKeluar() => lokasi == rutMasukSeluler ? null : rutMasukSeluler,
  AuthMasuk() => lokasi == rutMasukSeluler ? rutIhsgSeluler : null,
};
