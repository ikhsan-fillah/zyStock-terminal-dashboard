import 'package:flutter/material.dart';

import '../../../core/status/freshness_status.dart';
import '../../../ui/komponen/zy_empty_state.dart';
import '../../../ui/komponen/zy_panel.dart';

/// Placeholder "Broker · net per hari" (Detail). Grafik dikerjakan di N6 dan
/// menunggu definisi net (Q5) serta data broker (S3, S4). Tidak ada angka
/// pengisi.
class PanelNetPerHari extends StatelessWidget {
  /// Membuat panel.
  const PanelNetPerHari({super.key});

  @override
  Widget build(BuildContext context) {
    return const ZyPanel(
      judul: 'Broker · net per hari',
      child: ZyEmptyState(
        judul: 'Menunggu definisi net (Q5)',
        penjelasan:
            'Grafik net semua broker dan net asing per hari dibuat setelah '
            'definisi net dikunci dan datanya ada.',
        status: FreshnessStatus.kosong,
      ),
    );
  }
}
