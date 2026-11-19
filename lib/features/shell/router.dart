import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'auth_provider.dart';
import 'layar_cek.dart';
import 'layar_galeri.dart';
import 'layar_placeholder.dart';
import 'login_page.dart';
import 'pengalihan.dart';
import 'rute.dart';

/// Router aplikasi. Belum masuk dialihkan ke /login, sudah masuk ke /.
/// Rute lain ditambahkan di tahap berikutnya.
final routerProvider = Provider<GoRouter>((ref) {
  final segarkan = ValueNotifier<int>(0);
  ref.listen(authProvider, (_, _) => segarkan.value++);
  ref.onDispose(segarkan.dispose);

  return GoRouter(
    refreshListenable: segarkan,
    redirect: (context, state) =>
        tentukanPengalihan(ref.read(authProvider), state.matchedLocation),
    routes: [
      GoRoute(
        path: rutUtama,
        builder: (context, state) => const LayarPlaceholder(),
      ),
      GoRoute(
        path: rutLogin,
        builder: (context, state) => const LoginPage(),
      ),
      if (kDebugMode) ...[
        GoRoute(
          path: rutGaleri,
          builder: (context, state) => const LayarGaleri(),
        ),
        GoRoute(
          path: rutCek,
          builder: (context, state) => const LayarCek(),
        ),
      ],
    ],
  );
});
