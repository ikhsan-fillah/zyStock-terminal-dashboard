import 'package:flutter/material.dart';

import '../../core/status/freshness_status.dart';
import '../tema/zy_colors.dart';
import '../tema/zy_text.dart';
import 'zy_status_tag.dart';

/// Kotak status kosong: judul dan penjelasan, dengan tag status opsional.
/// Data kosong tidak pernah diisi angka pengganti (aturan d).
class ZyEmptyState extends StatelessWidget {
  /// Membuat kotak status kosong. [tag] adalah tag tambahan (mis. FASE
  /// BERIKUTNYA) yang ditampilkan di atas judul.
  const ZyEmptyState({
    required this.judul,
    required this.penjelasan,
    this.status,
    this.tag,
    super.key,
  });

  /// Judul singkat, mis. "Belum ada prediksi".
  final String judul;

  /// Penjelasan satu atau dua kalimat.
  final String penjelasan;

  /// Status kesegaran yang ikut ditampilkan sebagai tag.
  final FreshnessStatus? status;

  /// Tag tambahan di atas judul (mis. `ZyTag(ZyTagVarian.faseBerikutnya)`).
  final Widget? tag;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$judul. $penjelasan',
      excludeSemantics: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: ZyColors.bg0,
          border: Border.all(color: ZyColors.line),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (status != null || tag != null) ...[
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                runSpacing: 4,
                children: [
                  if (status != null) ZyStatusTag(status!),
                  ?tag,
                ],
              ),
              const SizedBox(height: 6),
            ],
            Text(
              judul,
              textAlign: TextAlign.center,
              style: ZyText.judulIsi.copyWith(color: ZyColors.dim),
            ),
            const SizedBox(height: 4),
            Text(
              penjelasan,
              textAlign: TextAlign.center,
              style: ZyText.isiTabelRapat.copyWith(color: ZyColors.mute),
            ),
          ],
        ),
      ),
    );
  }
}
