import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/repositories/providers.dart';
import 'features/shell/layar_galat_env.dart';
import 'features/shell/router.dart';
import 'features/swing/analisa_b/pekerja_antrean_laptop.dart';
import 'features/swing/analisa_b/penjaga_keluar_analisa_b.dart';
import 'ui/tema/zy_scroll_behavior.dart';
import 'ui/tema/zy_theme.dart';
import 'ui/tema/zy_zoom.dart';

/// Akar aplikasi. Bila konfigurasi env tidak siap atau koneksi gagal disiapkan,
/// tampilkan layar galat yang jelas, bukan crash.
class ZyStockApp extends ConsumerWidget {
  /// Membuat akar aplikasi.
  const ZyStockApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appConfigProvider);
    final galatBootstrap = ref.watch(galatBootstrapProvider);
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

    if (galatBootstrap != null) {
      return MaterialApp(
        title: 'zyStock',
        debugShowCheckedModeBanner: false,
        theme: tema,
        scrollBehavior: const ZyScrollBehavior(),
        home: LayarGalatEnv(
          judul: galatBootstrap,
          masalah: const [],
          petunjuk:
              'Periksa SUPABASE_URL dan SUPABASE_PUBLISHABLE_KEY di '
              'env/app.json, lalu jalankan ulang aplikasi.',
        ),
      );
    }

    // Antrean ke laptop dari HP (PUTUSAN Ikhsan 18 Des 2026): hidup selama app.
    // Sesudah cek env dan bootstrap supaya layar galat tetap tampil.
    ref.watch(pekerjaAntreanLaptopProvider);
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'zyStock',
      debugShowCheckedModeBanner: false,
      theme: tema,
      scrollBehavior: const ZyScrollBehavior(),
      routerConfig: router,
      // G12: menutup jendela saat analisa berjalan minta persetujuan dulu.
      builder: (context, child) => PenjagaKeluarAnalisaB(
        konteksDialog: () => router.routerDelegate.navigatorKey.currentContext,
        child: ZyZoom(child: child!),
      ),
    );
  }
}
