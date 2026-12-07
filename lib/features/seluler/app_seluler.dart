/// Akar app HP. Bila konfigurasi tidak siap atau koneksi gagal disiapkan,
/// tampilkan layar galat yang jelas, bukan crash (sama seperti desktop).
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/providers.dart';
import '../../ui/tema_seluler/tema_seluler.dart';
import 'layar_galat_seluler.dart';
import 'router_seluler.dart';

/// Akar app HP.
class ZyStockSeluler extends ConsumerWidget {
  /// Membuat akar app.
  const ZyStockSeluler({super.key});

  Widget _statis(Widget layar) => MaterialApp(
    title: 'zyStock',
    debugShowCheckedModeBanner: false,
    theme: buatTemaSeluler(),
    scrollBehavior: const PerilakuGulirSeluler(),
    home: layar,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appConfigProvider);
    final galatBootstrap = ref.watch(galatBootstrapProvider);

    if (!config.siap) {
      return _statis(
        LayarGalatSeluler(
          judul: 'Konfigurasi belum diisi',
          masalah: config.masalah,
          petunjuk:
              'Bangun ulang APK dengan '
              '--dart-define-from-file=env/app.json.',
        ),
      );
    }
    if (galatBootstrap != null) {
      return _statis(
        LayarGalatSeluler(
          judul: galatBootstrap,
          petunjuk:
              'Periksa SUPABASE_URL dan SUPABASE_PUBLISHABLE_KEY di '
              'env/app.json, lalu bangun ulang APK.',
        ),
      );
    }

    return MaterialApp.router(
      title: 'zyStock',
      debugShowCheckedModeBanner: false,
      theme: buatTemaSeluler(),
      scrollBehavior: const PerilakuGulirSeluler(),
      routerConfig: ref.watch(routerSelulerProvider),
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: gayaSistemSeluler,
        child: child!,
      ),
    );
  }
}
