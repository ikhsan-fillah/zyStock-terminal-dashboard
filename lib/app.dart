import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/repositories/providers.dart';
import 'features/shell/layar_galat_env.dart';
import 'features/shell/router.dart';
import 'ui/tema/zy_scroll_behavior.dart';
import 'ui/tema/zy_theme.dart';

/// Akar aplikasi. Bila konfigurasi env tidak siap, tampilkan layar galat
/// yang jelas, bukan crash.
class ZyStockApp extends ConsumerWidget {
  /// Membuat akar aplikasi.
  const ZyStockApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appConfigProvider);
    final tema = buatTemaZy();

    if (!config.siap) {
      return MaterialApp(
        title: 'zyStock',
        debugShowCheckedModeBanner: false,
        theme: tema,
        scrollBehavior: const ZyScrollBehavior(),
        home: LayarGalatEnv(masalah: config.masalah),
      );
    }

    return MaterialApp.router(
      title: 'zyStock',
      debugShowCheckedModeBanner: false,
      theme: tema,
      scrollBehavior: const ZyScrollBehavior(),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
