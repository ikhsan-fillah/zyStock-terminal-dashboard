import 'package:flutter/material.dart';

import '../tema/zy_colors.dart';
import '../tema/zy_text.dart';
import 'zy_focusable.dart';

/// Varian tombol.
enum ZyButtonVarian {
  /// Tombol utama (aksen).
  utama,

  /// Tombol sekunder (garis kontrol).
  sekunder,

  /// Tombol lavender untuk aksi yang menjalankan Claude. Teksnya wajib
  /// menyebut Claude, supaya warna bukan satu-satunya penanda (aturan f).
  claude,

  /// Tombol bergaris lavender tanpa isi ("Analisa naik tinggi", kanvas 07).
  garisClaude,
}

/// Tombol zyStock. Tinggi 26 px (kecil: 20 px, sama dengan target klik
/// minimum). [selected] non-null menjadikannya tombol pilihan (DD15): tinggi
/// kecilnya 22 px, teksnya redup, dan yang terpilih berlatar rowSel, bergaris
/// aksen, dan berteks terang. Status terpilih juga dikabarkan lewat Semantics.
class ZyButton extends StatelessWidget {
  /// Membuat tombol. [onPressed] null berarti nonaktif.
  const ZyButton({
    required this.label,
    required this.onPressed,
    this.varian = ZyButtonVarian.sekunder,
    this.kecil = false,
    this.besar = false,
    this.penuh = false,
    this.rapat = false,
    this.tinggi,
    this.selected,
    this.semanticLabel,
    super.key,
  });

  /// Teks tombol.
  final String label;

  /// Aksi klik. Null = nonaktif.
  final VoidCallback? onPressed;

  /// Varian tampilan.
  final ZyButtonVarian varian;

  /// Ukuran kecil (tinggi 20).
  final bool kecil;

  /// Ukuran besar (tinggi 30, setinggi judul kode saham 26 px), untuk tombol
  /// yang sebaris dengan judul besar. Menang atas [kecil].
  final bool besar;

  /// Melebar mengisi lebar induknya (tombol satu baris penuh).
  final bool penuh;

  /// Bantalan kiri-kanan lebih sempit (6 px), untuk deretan chip di panel sempit.
  final bool rapat;

  /// Tinggi khusus (kanvas: 28 px di halaman Analisa swing).
  final double? tinggi;

  /// Status terpilih bila ini tombol toggle; null bila bukan.
  final bool? selected;

  /// Label Semantics bila berbeda dari [label].
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final pilihan = selected != null;
    // DD15: tombol pilihan 22 sampai 26 px.
    final tinggiTombol =
        tinggi ?? (besar ? 30.0 : (kecil ? (pilihan ? 22.0 : 20.0) : 26.0));
    return ZyFocusable(
      onTap: onPressed,
      selected: selected,
      semanticLabel: semanticLabel,
      builder: (context, hover, fokus) {
        final aktif = onPressed != null;
        final terpilih = selected ?? false;
        final utama = varian == ZyButtonVarian.utama;
        final claude = varian == ZyButtonVarian.claude;

        final Color latar;
        final Color teks;
        final Color garis;
        if (!aktif) {
          latar = ZyColors.bg0;
          teks = ZyColors.mute;
          garis = ZyColors.line;
        } else if (utama || claude) {
          final dasar = claude ? ZyColors.ml : ZyColors.accent;
          latar = hover ? ZyColors.textBright : dasar;
          teks = ZyColors.bg0;
          garis = latar;
        } else if (terpilih) {
          latar = ZyColors.rowSel;
          teks = ZyColors.text;
          garis = ZyColors.accent;
        } else {
          latar = hover ? ZyColors.rowSel : ZyColors.bg0;
          teks = pilihan ? ZyColors.dim : ZyColors.textBright;
          garis = varian == ZyButtonVarian.garisClaude
              ? ZyColors.naikTinggiGaris
              : ZyColors.lineControl;
        }

        return Container(
          height: tinggiTombol,
          padding: EdgeInsets.symmetric(
            horizontal: rapat ? 6 : (besar ? 14 : (kecil ? 8 : 12)),
          ),
          decoration: BoxDecoration(
            color: latar,
            borderRadius: BorderRadius.circular(3), // DD15
            border: Border.all(color: garis),
          ),
          // Row (bukan alignment) agar lebar mengikuti isi, tidak melebar.
          child: Row(
            mainAxisSize: penuh ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: ZyText.isiTabel.copyWith(
                  color: teks,
                  fontSize: besar ? 14 : (kecil ? (pilihan ? 11.5 : 11) : 12),
                  fontWeight: utama || claude
                      ? FontWeight.w600
                      : (pilihan ? FontWeight.w400 : FontWeight.w500),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
