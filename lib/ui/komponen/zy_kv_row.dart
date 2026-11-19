import 'package:flutter/material.dart';

import '../tema/zy_colors.dart';
import '../tema/zy_text.dart';

/// Baris label-nilai (tinggi 21 sampai 24 px). Label di kiri, nilai mono di
/// kanan. Nilai kosong ditulis "-" oleh pemanggil (aturan d).
class ZyKvRow extends StatelessWidget {
  /// Membuat baris. [nilai] teks mono; pakai [nilaiWidget] untuk isi khusus
  /// (mis. ZyChangeText atau tag).
  const ZyKvRow({
    required this.label,
    this.nilai,
    this.nilaiWidget,
    this.warnaNilai,
    this.tinggi = 22,
    super.key,
  }) : assert(nilai != null || nilaiWidget != null);

  /// Label di kiri.
  final String label;

  /// Nilai berupa teks (mono, tabular).
  final String? nilai;

  /// Nilai berupa widget; menggantikan [nilai].
  final Widget? nilaiWidget;

  /// Warna teks [nilai]. Jangan jadi satu-satunya penanda arah (aturan f).
  final Color? warnaNilai;

  /// Tinggi baris, 21 sampai 24.
  final double tinggi;

  @override
  Widget build(BuildContext context) {
    assert(tinggi >= 21 && tinggi <= 24, 'tinggi baris harus 21 sampai 24');
    return Semantics(
      container: true,
      label: nilai == null ? label : '$label: $nilai',
      child: Container(
        height: tinggi,
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ZyText.isiTabel.copyWith(color: ZyColors.dim),
              ),
            ),
            const SizedBox(width: 8),
            nilaiWidget ??
                Text(
                  nilai!,
                  maxLines: 1,
                  style: ZyText.isiTabelAngka.copyWith(
                    color: warnaNilai ?? ZyColors.text,
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
