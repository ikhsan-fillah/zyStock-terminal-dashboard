import 'package:flutter/material.dart';

import '../tema/zy_colors.dart';
import '../tema/zy_text.dart';

/// Kotak amber untuk peringatan jujur (mis. n kecil, model belum
/// dibandingkan dengan pembanding yang adil). Selalu diawali kata
/// "PERHATIAN" supaya maknanya tidak bergantung pada warna.
class ZyHonestWarning extends StatelessWidget {
  /// Membuat kotak peringatan.
  const ZyHonestWarning({required this.pesan, this.judul = 'PERHATIAN', super.key});

  /// Isi peringatan.
  final String pesan;

  /// Judul pendek berhuruf kapital.
  final String judul;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$judul. $pesan',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: ZyColors.warnBoxBg,
          border: Border.all(color: ZyColors.warnBoxLine),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '$judul  ',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                ),
              ),
              TextSpan(text: pesan),
            ],
          ),
          style: ZyText.isiTabelRapat.copyWith(
            color: ZyColors.warnBoxText,
            fontSize: 11,
            height: 1.4,
          ),
        ),
      ),
    );
  }
}
