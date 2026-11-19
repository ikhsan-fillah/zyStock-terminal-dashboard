import 'package:flutter/material.dart';

import '../tema/zy_colors.dart';
import 'zy_focusable.dart';

/// Tombol ikon 24 px. [semanticLabel] WAJIB agar pembaca layar tahu fungsinya.
class ZyIconButton extends StatelessWidget {
  /// Membuat tombol ikon. [onPressed] null berarti nonaktif.
  const ZyIconButton({
    required this.ikon,
    required this.semanticLabel,
    required this.onPressed,
    super.key,
  });

  /// Ikon yang ditampilkan.
  final IconData ikon;

  /// Label Semantics (mis. "Hapus BBCA dari watchlist").
  final String semanticLabel;

  /// Aksi klik. Null = nonaktif.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return ZyFocusable(
      onTap: onPressed,
      semanticLabel: semanticLabel,
      builder: (context, hover, fokus) {
        final aktif = onPressed != null;
        return Tooltip(
          message: semanticLabel,
          waitDuration: const Duration(milliseconds: 600),
          child: Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: hover ? ZyColors.rowSel : Colors.transparent,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Icon(
              ikon,
              size: 14,
              color: aktif ? ZyColors.textBright : ZyColors.mute,
            ),
          ),
        );
      },
    );
  }
}
