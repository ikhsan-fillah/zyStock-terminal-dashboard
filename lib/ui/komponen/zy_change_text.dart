import 'package:flutter/material.dart';

import '../tema/zy_colors.dart';
import '../tema/zy_text.dart';

/// Arah perubahan harga.
enum ZyArah {
  /// Naik: ▲ hijau dan tanda "+".
  naik('▲', 'naik'),

  /// Turun: ▼ merah dan tanda "−" (U+2212).
  turun('▼', 'turun'),

  /// Nol sungguhan: ◆ abu, tanpa tanda.
  nol('◆', 'tidak berubah'),

  /// Tidak ada data: "-" (aturan d), bukan 0.
  kosong('', 'tidak ada data');

  const ZyArah(this.simbol, this.kata);

  /// Simbol bentuk di depan angka.
  final String simbol;

  /// Kata untuk pembaca layar.
  final String kata;

  /// Tanda angka: "+" untuk naik, "−" (U+2212) untuk turun.
  String get tanda => switch (this) {
        ZyArah.naik => '+',
        ZyArah.turun => '−',
        ZyArah.nol || ZyArah.kosong => '',
      };

  /// Warna arah.
  Color get warna => switch (this) {
        ZyArah.naik => ZyColors.up,
        ZyArah.turun => ZyColors.down,
        ZyArah.nol || ZyArah.kosong => ZyColors.dim,
      };

  /// Menentukan arah dari angka. Null berarti [kosong].
  static ZyArah dari(num? nilai) {
    if (nilai == null || nilai.isNaN) return ZyArah.kosong;
    if (nilai > 0) return ZyArah.naik;
    if (nilai < 0) return ZyArah.turun;
    return ZyArah.nol;
  }
}

/// Teks perubahan harga: simbol arah, tanda, lalu besaran. Selalu ada simbol
/// dan tanda, bukan hanya warna (CLAUDE.md aturan f).
///
/// [besaran] adalah angka mutlak yang SUDAH diformat Indonesia oleh
/// pemanggil (mis. "1,25%"), tanpa tanda. Pemformatan ada di core/format (P3).
class ZyChangeText extends StatelessWidget {
  /// Membuat teks perubahan.
  const ZyChangeText({
    required this.arah,
    this.besaran,
    this.gaya,
    super.key,
  }) : assert(arah == ZyArah.kosong || besaran != null);

  /// Arah perubahan.
  final ZyArah arah;

  /// Besaran mutlak terformat, tanpa tanda. Diabaikan bila [arah] kosong.
  final String? besaran;

  /// Gaya teks; bawaan angka tabel mono.
  final TextStyle? gaya;

  /// Teks yang ditampilkan, mis. "▲ +1,25%", "▼ −0,80%", "◆ 0,00%", "-".
  String get teks => switch (arah) {
        ZyArah.kosong => '-',
        ZyArah.nol => '${arah.simbol} $besaran',
        _ => '${arah.simbol} ${arah.tanda}$besaran',
      };

  @override
  Widget build(BuildContext context) {
    final dasar = gaya ?? ZyText.isiTabelAngka;
    return Semantics(
      label: arah == ZyArah.kosong ? arah.kata : '${arah.kata} $besaran',
      excludeSemantics: true,
      child: Text(
        teks,
        maxLines: 1,
        softWrap: false,
        style: dasar.copyWith(color: arah.warna),
      ),
    );
  }
}
