/// Halaman BUY SELL (MH1 sampai MH9): Calon hari ini dan Catatan maju. Angka
/// server tidak dihitung ulang (CM2).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/data_siang.dart';
import '../../core/buy_sell/teks_siang.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../buy_sell/data_calon.dart';
import 'panel_calon_hp.dart';
import 'rute_seluler.dart';

class LayarBuySellHp extends ConsumerWidget {
  const LayarBuySellHp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final siang = ref.watch(siangProvider);
    final sub = ref.watch(subTabBuySellProvider);
    final terbaru = waktuHargaTerbaru(siang.harga.values, siang.hariIni);
    final kepala = kepalaSiang(
      status: siang.status,
      harga: siang.harga.values,
      putaran: siang.putaran,
      hariIni: siang.hariIni,
      sekarang: siang.sekarang,
    );
    final keterangan = terbaru == null
        ? kepala.keterangan
        : 'Harga ${jamWib(terbaru)} WIB, ${kepala.keterangan}';

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          key: const PageStorageKey('buy-sell-hp'),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              sliver: SliverList.list(
                children: [
                  Row(
                    children: [
                      TombolBulat(
                        ikon: JenisIkon.kembali,
                        label: 'Kembali',
                        onTekan: () => context.canPop()
                            ? context.pop()
                            : context.go(rutIhsgSeluler),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                'BUY SELL',
                                style: HurufSeluler.judul(22),
                              ),
                            ),
                            Text(
                              keterangan,
                              style: HurufSeluler.isi(
                                13,
                                warna: WarnaSeluler.teks2,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      TagStatus(siang.status),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SegmenSeluler<SubTabBuySell>(
                    pilihan: SubTabBuySell.values,
                    nilai: sub,
                    label: (s) => s == SubTabBuySell.calon
                        ? 'Calon hari ini'
                        : 'Catatan maju',
                    onPilih: ref.read(subTabBuySellProvider.notifier).pilih,
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
            if (sub == SubTabBuySell.calon)
              const CalonHp()
            else
              // Diisi di M9.
              const SliverToBoxAdapter(child: SizedBox.shrink()),
            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }
}
