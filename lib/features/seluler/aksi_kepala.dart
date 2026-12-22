/// Tombol di kepala tab: ringkasan malam dan pengaturan.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'keadaan_notifikasi.dart';
import 'rute_seluler.dart';

/// Lonceng, dengan titik bila ada ringkasan yang belum dibaca.
class TombolRingkasan extends ConsumerWidget {
  /// Membuat tombol.
  const TombolRingkasan({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final baru = ref.watch(notifikasiProvider.select((k) => k.belumDibaca));
    return Stack(
      children: [
        TombolBulat(
          ikon: JenisIkon.lonceng,
          label: baru ? 'Ringkasan malam, ada yang baru' : 'Ringkasan malam',
          onTekan: () => context.go(rutRingkasanSeluler),
        ),
        if (baru)
          const Positioned(
            top: 10,
            right: 10,
            child: IgnorePointer(
              child: SizedBox.square(
                dimension: 9,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: WarnaSeluler.kunyit,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Roda gigi menuju Pengaturan.
class TombolPengaturan extends StatelessWidget {
  /// Membuat tombol.
  const TombolPengaturan({super.key});

  @override
  Widget build(BuildContext context) => TombolBulat(
    ikon: JenisIkon.gigi,
    label: 'Pengaturan',
    onTekan: () => context.push(rutPengaturanSeluler),
  );
}
