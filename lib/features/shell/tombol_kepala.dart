import 'package:flutter/material.dart';

import '../../ui/komponen/zy_focusable.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';

/// Tombol setinggi 24 px di bar perintah (zoom dan Keluar, DD22).
class TombolKepala extends StatelessWidget {
  /// Membuat tombol. Bila tidak [aktif], klik diabaikan tetapi tombol tetap
  /// bisa difokus.
  const TombolKepala({
    required this.teks,
    required this.onTap,
    this.label,
    this.lebar,
    this.aktif = true,
    super.key,
  });

  /// Teks tombol.
  final String teks;

  /// Label tooltip dan pembaca layar bila [teks] hanya simbol.
  final String? label;

  /// Lebar tetap; null berarti mengikuti teks dengan bantalan 10 px.
  final double? lebar;

  /// Bisa dipakai atau tidak.
  final bool aktif;

  /// Aksi klik.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tombol = ZyFocusable(
      onTap: aktif ? onTap : () {},
      radius: 3,
      builder: (context, hover, fokus) => Container(
        width: lebar,
        height: 24,
        padding: EdgeInsets.symmetric(horizontal: lebar == null ? 10 : 0),
        decoration: BoxDecoration(
          color: hover && aktif ? ZyColors.rowSel : Colors.transparent,
          border: Border.all(color: ZyColors.lineControl),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Center(
          widthFactor: lebar == null ? 1 : null,
          child: Text(
            teks,
            style: ZyText.isiTabel.copyWith(
              color: aktif ? ZyColors.textBright : ZyColors.mute,
            ),
          ),
        ),
      ),
    );
    final bacaan = label;
    if (bacaan == null) return tombol;
    return Semantics(
      button: true,
      enabled: aktif,
      label: bacaan,
      excludeSemantics: true,
      child: Tooltip(message: bacaan, child: tombol),
    );
  }
}
