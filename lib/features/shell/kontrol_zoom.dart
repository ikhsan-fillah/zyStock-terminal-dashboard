/// Tombol zoom di kanan baris tab: "−  125%  +".
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/komponen/zy_focusable.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../../ui/tema/zy_zoom.dart';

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
        Text(
          dibatasi
              ? 'Zoom ${_persen(pilihan)} · jendela hanya muat '
                    '${_persen(terpakai)}'
              : 'Zoom',
          style: ZyText.catatan,
        ),
        const SizedBox(width: 6),
        _Tombol(
          key: const ValueKey('zoom-perkecil'),
          teks: '−',
          label: 'Perkecil tampilan (Ctrl −)',
          aktif: pilihan > pilihanZoom.first,
          onTap: zoom.perkecil,
        ),
        SizedBox(
          width: 44,
          child: Text(
            _persen(terpakai),
            key: const ValueKey('zoom-nilai'),
            textAlign: TextAlign.center,
            style: ZyText.isiTabelAngka,
          ),
        ),
        _Tombol(
          key: const ValueKey('zoom-perbesar'),
          teks: '+',
          label: 'Perbesar tampilan (Ctrl +)',
          aktif: pilihan < pilihanZoom.last,
          onTap: zoom.perbesar,
        ),
      ],
    );
  }
}

class _Tombol extends StatelessWidget {
  const _Tombol({
    required this.teks,
    required this.label,
    required this.aktif,
    required this.onTap,
    super.key,
  });

  final String teks;
  final String label;
  final bool aktif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: aktif,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: ZyFocusable(
          onTap: aktif ? onTap : () {},
          builder: (context, hover, fokus) => Container(
            width: 22,
            height: 20,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: hover && aktif ? ZyColors.rowSel : Colors.transparent,
              border: Border.all(color: ZyColors.lineControl),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Text(
              teks,
              style: ZyText.angkaKunci.copyWith(
                color: aktif ? ZyColors.text : ZyColors.line,
                height: 1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
