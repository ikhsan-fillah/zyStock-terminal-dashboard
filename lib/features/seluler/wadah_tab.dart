/// Wadah cabang tab app HP (KM2). Menggantikan bawaan `indexedStack` go_router
/// supaya kartu yang mekar bisa digambar di antara dua cabang (G6).
library;

import 'package:flutter/material.dart';

/// Hanya cabang [aktif] yang digambar dan beranimasi; cabang lain tetap hidup,
/// jadi posisi gulirnya tidak hilang.
class WadahTab extends StatelessWidget {
  /// Membuat wadah.
  const WadahTab({required this.aktif, required this.anak, super.key});

  /// Urutan cabang yang tampil.
  final int aktif;

  /// Navigator tiap cabang, urut seperti tombol dock.
  final List<Widget> anak;

  @override
  Widget build(BuildContext context) => IndexedStack(
    index: aktif,
    children: [
      for (final (i, cabang) in anak.indexed)
        Offstage(
          offstage: i != aktif,
          child: TickerMode(enabled: i == aktif, child: cabang),
        ),
    ],
  );
}
