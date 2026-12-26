import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/chat/providers_chat.dart';
import 'data/repositories/providers.dart';
import 'features/chat/chat_notifier.dart';
import 'features/chat_hp/pekerja_chat_hp.dart';
import 'features/shell/bingkai_jendela.dart';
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
  /// Membuat akar aplikasi. [bingkaiJendela] true hanya di app desktop, untuk
  /// memasang bilah judul sendiri.
  const ZyStockApp({super.key, this.bingkaiJendela = false});

  /// Pasang [BingkaiJendelaZy] di atas semua layar. Bawaan mati supaya tes
  /// dan HP tidak memanggil jendela native.
  final bool bingkaiJendela;

  /// Membungkus [child] dengan bilah judul bila [bingkaiJendela] menyala.
  Widget _bungkus(Widget child) =>
      bingkaiJendela ? BingkaiJendelaZy(child: child) : child;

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
        builder: (context, child) => _bungkus(child ?? const SizedBox.shrink()),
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
        builder: (context, child) => _bungkus(child ?? const SizedBox.shrink()),
      );
    }

    // Antrean ke laptop dari HP (PUTUSAN Ikhsan 18 Des 2026): hidup selama app.
    // Sesudah cek env dan bootstrap supaya layar galat tetap tampil.
    ref.watch(pekerjaAntreanLaptopProvider);
    // Chat dari HP yang dijawab laptop (PUTUSAN Ikhsan 25 Des 2026).
    ref.watch(pekerjaChatHpProvider);
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'zyStock',
      debugShowCheckedModeBanner: false,
      theme: tema,
      scrollBehavior: const ZyScrollBehavior(),
      routerConfig: router,
      // G12: menutup jendela saat analisa berjalan minta persetujuan dulu.
      builder: (context, child) => _bungkus(
        PenjagaKeluarAnalisaB(
          konteksDialog: () =>
              router.routerDelegate.navigatorKey.currentContext,
          // CH5: chat baru dihentikan sesudah keluar dipastikan; potongan
          // jawabannya disimpan, tanpa dialog (USULAN).
          sebelumKeluar: () async {
            // Berhenti mengambil pertanyaan HP dulu, lalu hasil yang sedang
            // berjalan sempat ditulis.
            final hp = ref.read(pekerjaChatHpProvider).akhiri();
            await ref.read(chatProvider.notifier).berhentiDanTunggu();
            await hp;
            await ref.read(penjalanChatProvider).hentikanSemua();
          },
          child: ZyZoom(child: child!),
        ),
      ),
    );
  }
}
