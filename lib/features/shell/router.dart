import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'layar_placeholder.dart';

/// Router aplikasi. Rute lain ditambahkan di tahap berikutnya.
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const LayarPlaceholder(),
      ),
    ],
  );
});
