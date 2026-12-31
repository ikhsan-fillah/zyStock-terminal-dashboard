/// Router app HP: /login, /ihsg (awal) dengan /ihsg/ringkasan, /detail,
/// /analisa, dan /pengaturan. Tanpa Orbit, bar perintah, dan zoom. Tidak memulihkan tab terakhir: app selalu dibuka di
/// IHSG.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/auth_provider.dart';
import 'kerangka_seluler.dart';
import '../../core/buy_sell/tabel_peluang.dart' show SisiTitik;
import 'layar_bergerak_hp.dart';
import 'layar_buy_sell_hp.dart';
import 'layar_kartu_potensi_hp.dart';
import 'layar_notifikasi_bursa.dart';
import 'layar_penjelasan_buy_sell_hp.dart';
import 'layar_analisa_seluler.dart';
import 'layar_atur_ihsg.dart';
import 'layar_berita_saham.dart';
import 'layar_chart_penuh.dart';
import 'layar_chat_hp.dart';
import 'layar_daftar_saham.dart';
import 'layar_detail_seluler.dart';
import 'layar_ihsg_seluler.dart';
import 'layar_masuk.dart';
import 'layar_pengaturan.dart';
import 'layar_ringkasan.dart';
import 'layar_riwayat_chat_hp.dart';
import 'layar_peta_panas.dart';
import 'layar_saring.dart';
import 'rute_seluler.dart';
import 'wadah_tab.dart';

/// Router app HP.
final routerSelulerProvider = Provider<GoRouter>((ref) {
  final segarkan = ValueNotifier<int>(0);
  ref.listen(authProvider, (_, _) => segarkan.value++);
  ref.onDispose(segarkan.dispose);

  final router = GoRouter(
    initialLocation: rutIhsgSeluler,
    refreshListenable: segarkan,
    redirect: (context, state) =>
        pengalihanSeluler(ref.read(authProvider), state.matchedLocation),
    routes: [
      GoRoute(path: '/', redirect: (_, _) => rutIhsgSeluler),
      StatefulShellRoute(
        builder: (context, state, shell) => KerangkaSeluler(shell: shell),
        navigatorContainerBuilder: (context, shell, anak) =>
            WadahTab(shell: shell, anak: anak),
        // Urutan cabang = urutan tombol di dock.
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: rutIhsgSeluler,
                builder: (_, _) => const LayarIhsgSeluler(),
                routes: [
                  GoRoute(
                    path: 'ringkasan',
                    builder: (_, _) => const LayarRingkasan(),
                  ),
                  GoRoute(
                    path: 'saring',
                    builder: (_, _) => const LayarSaring(),
                  ),
                  GoRoute(
                    path: 'buysell',
                    builder: (_, _) => const LayarBuySellHp(),
                    routes: [
                      GoRoute(
                        path: 'baca',
                        builder: (_, _) => const LayarPenjelasanBuySellHp(),
                      ),
                      GoRoute(
                        path: 'kartu',
                        builder: (_, s) {
                          final q = s.uri.queryParameters;
                          return LayarKartuPotensiHp(
                            kode: q['kode'] ?? '',
                            sisi: q['sisi'] == 'sell'
                                ? SisiTitik.sell
                                : SisiTitik.buy,
                            tanggal: DateTime.tryParse(
                              '${q['tanggal']}T00:00:00Z',
                            ),
                            terkuat: q['terkuat'] == '1',
                          );
                        },
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'bergerak',
                    builder: (_, _) => const LayarBergerakHp(),
                  ),
                  GoRoute(
                    path: 'saham',
                    builder: (_, _) => const LayarDaftarSaham(),
                  ),
                  GoRoute(
                    path: 'peta',
                    builder: (_, _) => const LayarPetaPanas(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: rutDetailSeluler,
                builder: (_, state) => LayarDetailSeluler(
                  bukaCari: state.uri.queryParameters['cari'] == '1',
                  bukaAnalisa: state.uri.queryParameters['analisa'] == '1',
                ),
                routes: [
                  GoRoute(
                    path: 'berita',
                    builder: (_, _) => const LayarBeritaSaham(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: rutAnalisaSeluler,
                builder: (_, state) => LayarAnalisaSeluler(
                  kode: state.uri.queryParameters['kode'],
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(path: rutMasukSeluler, builder: (_, _) => const LayarMasuk()),
      GoRoute(
        path: rutChartSeluler,
        builder: (_, _) => const LayarChartPenuh(),
      ),
      GoRoute(
        path: rutChatSeluler,
        builder: (_, state) =>
            LayarChatHp(kode: state.uri.queryParameters['kode']),
      ),
      GoRoute(
        path: rutRiwayatChatSeluler,
        builder: (_, _) => const LayarRiwayatChatHp(),
      ),
      GoRoute(
        path: rutPengaturanSeluler,
        builder: (_, _) => const LayarPengaturan(),
        routes: [
          GoRoute(path: 'kartu-ihsg', builder: (_, _) => const LayarAturIhsg()),
          GoRoute(
            path: 'notifikasi',
            builder: (_, _) => const LayarNotifikasiBursa(),
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

// Diisi di M8 sampai M10.
class _Sementara extends StatelessWidget {
  const _Sementara(this.judul);

  final String judul;

  @override
  Widget build(BuildContext context) =>
      SafeArea(child: Center(child: Text(judul)));
}
