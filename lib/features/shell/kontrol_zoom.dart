/// Tombol zoom di bar perintah: "−  125%  +" (DD23).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../../ui/tema/zy_zoom.dart';
import 'tombol_kepala.dart';

/// Pengatur zoom tampilan.
class KontrolZoom extends ConsumerWidget {
  /// Membuat pengatur.
  const KontrolZoom({super.key});

  static String _persen(double z) => '${(z * 100).round()}%';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pilihan = ref.watch(zoomProvider);
    final zoom = ref.read(zoomProvider.notifier);
    final terpakai = ZoomTerpakai.cari(context) ?? pilihan;
    final dibatasi = _persen(terpakai) != _persen(pilihan);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Hanya muncul bila jendela tidak muat memakai zoom pilihan.
        if (dibatasi) ...[
          Text(
            'Zoom ${_persen(pilihan)} · jendela hanya muat '
            '${_persen(terpakai)}',
            style: ZyText.catatan,
          ),
          const SizedBox(width: 6),
        ],
        TombolKepala(
          key: const ValueKey('zoom-perkecil'),
          teks: '−',
          label: 'Perkecil tampilan (Ctrl −)',
          lebar: 26,
          aktif: pilihan > pilihanZoom.first,
          onTap: zoom.perkecil,
        ),
        const SizedBox(width: 4),
        SizedBox(
          width: 38,
          child: Text(
            _persen(terpakai),
            key: const ValueKey('zoom-nilai'),
            textAlign: TextAlign.center,
            style: ZyText.angkaKecil.copyWith(color: ZyColors.textBright),
          ),
        ),
        const SizedBox(width: 4),
        TombolKepala(
          key: const ValueKey('zoom-perbesar'),
          teks: '+',
          label: 'Perbesar tampilan (Ctrl +)',
          lebar: 26,
          aktif: pilihan < pilihanZoom.last,
          onTap: zoom.perbesar,
        ),
      ],
    );
  }
}
