import 'package:flutter/material.dart';

import '../../core/status/freshness_status.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_status_tag.dart';

/// Teks bila saham tidak punya data fundamental sama sekali.
const String pesanTanpaFundamental =
    'Belum ada data fundamental untuk saham ini. Ditulis -, bukan 0.';

/// Panel Fundamental dengan lima status: dimatikan dan kosong mengganti isi
/// (tanpa angka pengisi), basi diredupkan, sebagian dan segar tampil apa
/// adanya. Tag status selalu ada di header.
class PanelStatusFundamental extends StatelessWidget {
  /// Membuat panel.
  const PanelStatusFundamental({
    required this.judul,
    required this.status,
    required this.kosong,
    required this.builder,
    this.keterangan,
    super.key,
  });

  /// Judul panel.
  final String judul;

  /// Status data panel.
  final FreshnessStatus status;

  /// Penjelasan saat kosong.
  final String kosong;

  /// Isi saat ada data.
  final WidgetBuilder builder;

  /// Teks tambahan di header, mis. periode.
  final Widget? keterangan;

  @override
  Widget build(BuildContext context) {
    return ZyPanel(
      tinggiJudul: ZyPanel.tinggiJudulLaman,
      judul: judul,
      aksi: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (keterangan != null) ...[keterangan!, const SizedBox(width: 8)],
          ZyStatusTag(status),
        ],
      ),
      child: switch (status) {
        FreshnessStatus.dimatikan => const ZyEmptyState(
          judul: 'Fundamental dimatikan',
          penjelasan: 'Data tidak ditampilkan. Ditulis -, bukan 0.',
        ),
        FreshnessStatus.kosong => ZyEmptyState(
          judul: 'Belum ada data',
          penjelasan: kosong,
        ),
        FreshnessStatus.basi => Opacity(opacity: 0.6, child: builder(context)),
        FreshnessStatus.segar || FreshnessStatus.sebagian => builder(context),
      },
    );
  }
}
