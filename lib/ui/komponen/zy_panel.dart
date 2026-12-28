import 'package:flutter/material.dart';

import '../tema/zy_colors.dart';
import '../tema/zy_text.dart';

/// Kotak panel (DD12 sampai DD14): judul ditulis seperti kalimat, garis 1 px,
/// sudut 3 px.
///
/// Isi bisa digulir bila tinggi panel dibatasi induknya. Bila tinggi tak
/// terbatas, panel setinggi isinya.
class ZyPanel extends StatelessWidget {
  /// Membuat panel. [aksi] adalah widget opsional di kanan header.
  const ZyPanel({
    required this.judul,
    required this.child,
    this.aksi,
    this.judulKustom,
    this.tinggiJudul = tinggiJudulBawaan,
    this.gayaJudul = ZyText.judulPanel,
    this.padding = const EdgeInsets.all(8),
    this.tanpaKepala = false,
    this.isiPenuh = false,
    super.key,
  });

  /// DD52. Tanpa baris judul; [judul] tetap dipakai sebagai label Semantics.
  final bool tanpaKepala;

  /// Isi mengisi sisa tinggi panel dan mengatur gulirnya sendiri (DD55).
  /// Hanya berarti bila tinggi panel dibatasi induknya.
  final bool isiPenuh;

  /// Judul header, ditulis apa adanya (DD12).
  final String judul;

  /// Isi panel.
  final Widget child;

  /// Widget di kanan header (tag, tombol).
  final Widget? aksi;

  /// Pengganti teks judul di header (mis. judul + kode + tag). [judul] tetap
  /// dipakai sebagai label Semantics.
  final Widget? judulKustom;

  /// Padding isi.
  final EdgeInsetsGeometry padding;

  /// Tinggi judul termasuk garis bawahnya (DD14).
  final double tinggiJudul;

  /// Gaya teks [judul] bila [judulKustom] tidak dipakai.
  final TextStyle gayaJudul;

  /// DD14. Panel di halaman Detail saham, dan bawaan.
  static const double tinggiJudulBawaan = 33;

  /// DD14. Panel di halaman IHSG.
  static const double tinggiJudulIhsg = 31;

  /// DD14. Panel "Pemindai saham".
  static const double tinggiJudulPemindai = 37;

  /// DD14. Panel Analisa swing, Berita, dan Fundamental.
  static const double tinggiJudulLaman = 35;

  /// DD14. Panel tengah Analisa swing.
  static const double tinggiJudulAnalisa = 47;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: judul,
      child: Container(
        decoration: BoxDecoration(
          color: ZyColors.panel,
          border: Border.all(color: ZyColors.line),
          borderRadius: BorderRadius.circular(3),
        ),
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(
          builder: (context, batas) {
            final terbatas = batas.hasBoundedHeight;
            final isi = Padding(padding: padding, child: child);
            return Column(
              mainAxisSize: terbatas ? MainAxisSize.max : MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!tanpaKepala)
                  _Header(
                    judul: judul,
                    aksi: aksi,
                    judulKustom: judulKustom,
                    tinggi: tinggiJudul,
                    gaya: gayaJudul,
                  ),
                if (terbatas && isiPenuh)
                  Expanded(child: isi)
                else if (terbatas)
                  Expanded(child: SingleChildScrollView(child: isi))
                else
                  isi,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.judul,
    required this.aksi,
    required this.judulKustom,
    required this.tinggi,
    required this.gaya,
  });

  final String judul;
  final Widget? aksi;
  final Widget? judulKustom;
  final double tinggi;
  final TextStyle gaya;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: tinggi,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ZyColors.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child:
                judulKustom ??
                Text(
                  judul,
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  softWrap: false,
                  style: gaya,
                ),
          ),
          ?aksi,
        ],
      ),
    );
  }
}

/// Judul panel diikuti kode saham (kanvas 06, 06d, 06e).
class JudulPanelKode extends StatelessWidget {
  /// Membuat judul.
  const JudulPanelKode(this.judul, this.kode, {super.key});

  /// Judul panel.
  final String judul;

  /// Kode saham.
  final String kode;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Flexible(
        child: Text(
          judul,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          style: ZyText.judulPanel,
        ),
      ),
      const SizedBox(width: 8),
      Text(
        kode,
        style: ZyText.isiTabelAngka.copyWith(
          color: ZyColors.accent,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );
}
