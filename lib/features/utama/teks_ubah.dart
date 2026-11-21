import 'package:flutter/material.dart';

import '../../core/format/format_angka.dart';
import '../../ui/komponen/zy_change_text.dart';
import 'ringkasan_harga.dart';

/// Teks perubahan harian: ▲ +1,25%, ▼ −0,80%, ◆ 0,00%, atau "-" bila tidak
/// bisa dihitung. Arah mengikuti angka yang TAMPIL (dibulatkan 2 digit).
class TeksUbah extends StatelessWidget {
  /// Membuat teks perubahan untuk [ringkasan] (null = tidak ada data).
  const TeksUbah({required this.ringkasan, this.gaya, super.key});

  /// Ringkasan harga, atau null bila bar kosong.
  final RingkasanHarga? ringkasan;

  /// Gaya teks; bawaan angka tabel mono.
  final TextStyle? gaya;

  /// Membuat widget perubahan dari [persenTampil] (sudah dibulatkan).
  static ZyChangeText dariPersen(double? persenTampil, {TextStyle? gaya}) {
    final arah = ZyArah.dari(persenTampil);
    return ZyChangeText(
      arah: arah,
      besaran: persenTampil == null ? null : '${formatDesimal(persenTampil.abs(), 2)}%',
      gaya: gaya,
    );
  }

  @override
  Widget build(BuildContext context) =>
      dariPersen(ringkasan?.perubahanTampil, gaya: gaya);
}
