/// Isi satu sub tab versi 2: susunan sama dengan versi 1
/// ([KerangkaHalamanTeknikal]) dengan kartu [TampilanKartuV2] dalam 2 kolom
/// (1 kolom di jendela sempit, USULAN).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data_teknikal.dart';
import 'halaman_contoh.dart';
import 'kartu_v2.dart';
import 'model_contoh.dart';

/// Isi sub tab [sub] (harus punya `v2`), dimuat dari aset.
class TampilanHalamanV2 extends ConsumerWidget {
  /// Membuat isi sub tab.
  const TampilanHalamanV2(this.sub, {super.key});

  /// Sub tab yang ditampilkan.
  final SubTabTeknikal sub;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(halamanTeknikalV2Provider(sub.v2!))
        .when(
          data: (siap) {
            final h = siap.halaman;
            return KerangkaHalamanTeknikal(
              sub: sub,
              label: h.label.toUpperCase(),
              judul: h.judul,
              pengantar: h.pengantar,
              seksi: [
                for (final (nama, kartu) in h.seksi)
                  (
                    nama,
                    [
                      for (final k in kartu)
                        TampilanKartuV2(kartu: k, grafik: siap.grafik[k.id]!),
                    ],
                  ),
              ],
              judulPanelSumber: h.judulPanelSumber,
              sumber: h.sumber,
              catatanKaki: h.catatanKaki,
            );
          },
          loading: () => const MemuatHalamanTeknikal(),
          error: (e, _) => GalatHalamanTeknikal(sub, e),
        );
  }
}
