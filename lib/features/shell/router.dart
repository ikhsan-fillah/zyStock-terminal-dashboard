import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../utama/layar_utama.dart';
import 'auth_provider.dart';
import 'layar_cek.dart';
import 'layar_fase.dart';
import 'layar_galeri.dart';
import 'login_page.dart';
import 'pengalihan.dart';
import 'rute.dart';
import 'shell_page.dart';

/// Router aplikasi. Belum masuk dialihkan ke /login, sudah masuk ke /.
/// Halaman utama berada di dalam shell (bar perintah, tab, bar status);
/// login dan rute debug berada di luar shell.
final routerProvider = Provider<GoRouter>((ref) {
  final segarkan = ValueNotifier<int>(0);
  ref.listen(authProvider, (_, _) => segarkan.value++);
  ref.onDispose(segarkan.dispose);

  return GoRouter(
    refreshListenable: segarkan,
    redirect: (context, state) =>
        tentukanPengalihan(ref.read(authProvider), state.matchedLocation),
    routes: [
      ShellRoute(
        builder: (context, state, child) =>
            ShellPage(lokasi: state.matchedLocation, child: child),
        routes: [
          GoRoute(
            path: rutUtama,
            builder: (context, state) => const LayarUtama(),
          ),
          GoRoute(
            path: rutDetail,
            builder: (context, state) => const LayarFase(
              judul: 'Detail saham',
              tahap: 'P8 dan P9',
              keterangan: 'Chart besar, panel teknikal, ML, berita, dan broker.',
            ),
          ),
          GoRoute(
            path: rutSwing,
            builder: (context, state) => const LayarFase(
              judul: 'Analisa swing',
              tahap: 'P12',
              keterangan: 'Kartu hasil, R:R, dan tombol salin kalimat permintaan.',
            ),
          ),
          GoRoute(
            path: rutBerita,
            builder: (context, state) => const LayarFase(
              judul: 'Berita',
              tahap: 'P13',
              keterangan: 'Daftar berita dengan label sentimen.',
            ),
          ),
        ],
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
