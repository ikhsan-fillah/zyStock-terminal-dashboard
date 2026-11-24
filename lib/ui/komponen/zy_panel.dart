import 'package:flutter/material.dart';

import '../tema/zy_colors.dart';
import '../tema/zy_text.dart';

/// Kotak panel: header 28 px berhuruf kapital, border 1 px, radius 4.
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
    this.padding = const EdgeInsets.all(8),
    super.key,
  });

  /// Judul header (ditampilkan huruf kapital).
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

  /// Tinggi header.
  static const double tinggiHeader = 28;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: judul,
      child: Container(
        decoration: BoxDecoration(
          color: ZyColors.panel,
          border: Border.all(color: ZyColors.line),
          borderRadius: BorderRadius.circular(4),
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
                _Header(judul: judul, aksi: aksi, judulKustom: judulKustom),
                if (terbatas)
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
  });

  final String judul;
  final Widget? aksi;
  final Widget? judulKustom;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: ZyPanel.tinggiHeader,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ZyColors.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child:
                judulKustom ??
                Text(
                  judul.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  softWrap: false,
                  style: ZyText.panelJudul,
                ),
          ),
          ?aksi,
        ],
      ),
    );
  }
}
