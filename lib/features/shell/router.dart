import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../berita/layar_berita.dart';
import '../detail/layar_detail.dart';
import '../fundamental/layar_fundamental.dart';
import '../swing/layar_swing.dart';
import '../teknikal/layar_teknikal.dart';
import '../orbit/layar_orbit.dart';
import '../../bersama/auth_provider.dart';
import 'layar_cek.dart';
import 'login_page.dart';
import 'pengalihan.dart';
import '../ihsg/layar_ihsg.dart';
import 'rute.dart';
import 'shell_page.dart';

/// Hanya untuk uji: rute awal router. Selalu [rutOrbit] di aplikasi; uji
/// yang tidak menguji Orbit memulai dari tab lain (Orbit 3D tidak dirancang
/// untuk lebar uji yang sempit).
@visibleForTesting
String rutAwalUji = rutOrbit;

/// Router aplikasi. Belum masuk dialihkan ke /login, sudah masuk ke /.
/// Halaman utama berada di dalam shell (bar perintah, tab, bar status);
/// login dan rute debug berada di luar shell.
final routerProvider = Provider<GoRouter>((ref) {
  final segarkan = ValueNotifier<int>(0);
  ref.listen(authProvider, (_, _) => segarkan.value++);
  ref.onDispose(segarkan.dispose);

  return GoRouter(
    initialLocation: rutAwalUji,
    refreshListenable: segarkan,
    redirect: (context, state) =>
        tentukanPengalihan(ref.read(authProvider), state.matchedLocation),
    routes: [
      ShellRoute(
        builder: (context, state, child) =>
            ShellPage(lokasi: state.matchedLocation, child: child),
        routes: [
          GoRoute(
            path: rutOrbit,
            builder: (context, state) =>
                LayarOrbit(kodeAwal: state.uri.queryParameters['kode']),
          ),
          GoRoute(
            path: rutIhsg,
            builder: (context, state) => const LayarIhsg(),
          ),
          GoRoute(
            path: rutDetail,
            builder: (context, state) => const LayarDetail(),
          ),
          GoRoute(
            path: rutSwing,
            builder: (context, state) => const LayarSwing(),
          ),
          GoRoute(
            path: rutBerita,
            builder: (context, state) => LayarBerita(
              sahamAwal: state.uri.queryParameters['saham'],
              idAwal: state.uri.queryParameters['id'],
            ),
          ),
          GoRoute(
            path: rutFundamental,
            builder: (context, state) => const LayarFundamental(),
          ),
          GoRoute(
            path: rutTeknikal,
            builder: (context, state) => const LayarTeknikal(),
          ),
        ],
      ),
      GoRoute(
        path: rutLogin,
        builder: (context, state) => const LoginPage(),
      ),
      if (kDebugMode)
        GoRoute(
          path: rutCek,
          builder: (context, state) => const LayarCek(),
        ),
    ],
  );
});
