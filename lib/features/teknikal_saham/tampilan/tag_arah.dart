import 'package:flutter/material.dart';

import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../domain/model_hasil.dart';
import '../teks/teks_teknikal.dart';

/// Tag arah: ▲ ▼ ◆ bersama warna dan teks (aturan f), tidak bergantung warna.
class TagArah extends StatelessWidget {
  /// Membuat tag untuk [arah].
  const TagArah(this.arah, {super.key});

  /// Arah yang ditampilkan.
  final ArahKondisi arah;

  @override
  Widget build(BuildContext context) {
    final (latar, warna) = switch (arah) {
      ArahKondisi.naik => (ZyColors.tagSegarBg, ZyColors.up),
      ArahKondisi.turun => (ZyColors.tagNegBg, ZyColors.down),
      ArahKondisi.netral => (ZyColors.tagInfoBg, ZyColors.dim),
    };
    final teks = teksArah(arah);
    return Semantics(
      label: teks,
      excludeSemantics: true,
      child: Container(
        height: 16,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: latar,
          borderRadius: BorderRadius.circular(3),
        ),
        child: Text(
          teks.toUpperCase(),
          style: ZyText.tag.copyWith(color: warna),
        ),
      ),
    );
  }
}
