import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../ui/komponen/zy_focusable.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import 'rute.dart';

/// Tab halaman 30 px: Utama, Detail saham, Analisa swing, Berita, Fundamental
/// (nonaktif, DITUNDA), dan Sistem desain (hanya mode debug).
class TabHalaman extends StatelessWidget {
  /// Membuat tab halaman. [lokasi] adalah rute yang sedang aktif.
  const TabHalaman({required this.lokasi, super.key});

  /// Rute aktif.
  final String lokasi;

  /// Tinggi bar tab.
  static const double tinggi = 30;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: tinggi,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: const BoxDecoration(
        color: ZyColors.bg1,
        border: Border(bottom: BorderSide(color: ZyColors.line)),
      ),
      child: Row(
        children: [
          _Tab(label: 'Utama', rute: rutUtama, aktif: lokasi == rutUtama),
          _Tab(label: 'Detail saham', rute: rutDetail, aktif: lokasi == rutDetail),
          _Tab(label: 'Analisa swing', rute: rutSwing, aktif: lokasi == rutSwing),
          _Tab(label: 'Berita', rute: rutBerita, aktif: lokasi == rutBerita),
          const _TabNonaktif(label: 'Fundamental', tag: 'DITUNDA'),
          const Spacer(),
          if (kDebugMode)
            const _Tab(label: 'Sistem desain', rute: rutGaleri, aktif: false),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.label, required this.rute, required this.aktif});

  final String label;
  final String rute;
  final bool aktif;

  @override
  Widget build(BuildContext context) {
    return ZyFocusable(
      selected: aktif,
      radius: 0,
      onTap: aktif ? () {} : () => context.go(rute),
      builder: (context, hover, fokus) => Container(
        height: TabHalaman.tinggi - 1,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: hover && !aktif ? ZyColors.rowSel : Colors.transparent,
          border: Border(
            bottom: BorderSide(
              color: aktif ? ZyColors.accent : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Text(
          label,
          style: ZyText.isiTabel.copyWith(
            color: aktif ? ZyColors.text : ZyColors.dim,
            fontWeight: aktif ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

/// Tab yang tidak bisa dibuka, dengan tag teks (bukan hanya warna redup).
class _TabNonaktif extends StatelessWidget {
  const _TabNonaktif({required this.label, required this.tag});

  final String label;
  final String tag;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label, nonaktif, $tag',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            Text(label, style: ZyText.isiTabel.copyWith(color: ZyColors.mute)),
            const SizedBox(width: 6),
            ZyTag(ZyTagVarian.info, label: tag),
          ],
        ),
      ),
    );
  }
}
