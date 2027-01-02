import 'package:flutter/material.dart';

/// Isi satu baris yang tidak boleh terpotong: bila tempatnya kurang, isinya
/// dikecilkan. Angka yang kehilangan digit terbaca sebagai angka lain, jadi
/// memotong diam-diam tidak boleh. Teks di dalamnya pakai `softWrap: false`.
class ZyPas extends StatelessWidget {
  /// Membungkus [child], rata ke [rata].
  const ZyPas({
    required this.child,
    this.rata = Alignment.centerLeft,
    super.key,
  });

  /// Isi satu baris.
  final Widget child;

  /// Perataan di dalam tempat yang tersedia.
  final Alignment rata;

  @override
  Widget build(BuildContext context) => Align(
    alignment: rata,
    child: FittedBox(fit: BoxFit.scaleDown, alignment: rata, child: child),
  );
}
