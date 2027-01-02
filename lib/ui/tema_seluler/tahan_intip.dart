/// IT1. Tahan untuk Intip.
library;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// IT1: lama tahan.
const Duration durasiTahanIntip = Duration(milliseconds: 320);

/// IT1: jari yang bergeser lebih dari ini membatalkan.
const double slopTahanIntip = 8;

/// Memanggil [onTahan] dengan titik sentuh (koordinat layar) sesudah jari diam
/// [durasiTahanIntip]. Ketukan di bawahnya batal begitu tahan diterima.
///
/// Semantiknya tidak ikut dibuat: pemanggil menulis `Semantics(onLongPress:)`.
class TahanIntip extends StatelessWidget {
  /// Membuat pengenal. [onTahan] null berarti tidak ada Intip.
  const TahanIntip({required this.onTahan, required this.child, super.key});

  /// Aksi tahan.
  final ValueChanged<Offset>? onTahan;

  /// Isi yang ditahan.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final aksi = onTahan;
    if (aksi == null) return child;
    return RawGestureDetector(
      excludeFromSemantics: true,
      gestures: {
        LongPressGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
              () => LongPressGestureRecognizer(
                duration: durasiTahanIntip,
                debugOwner: this,
              ),
              (g) => g
                ..gestureSettings = const DeviceGestureSettings(
                  touchSlop: slopTahanIntip,
                )
                ..onLongPressStart = (d) => aksi(d.globalPosition),
            ),
      },
      child: child,
    );
  }
}
