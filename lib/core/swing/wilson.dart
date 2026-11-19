/// Interval kepercayaan Wilson untuk proporsi.
library;

import 'dart:math' as math;

/// Interval Wilson untuk proporsi menang.
typedef IntervalWilson = ({double bawah, double atas});

/// Interval Wilson (bawaan z = 1,96 untuk 95%) untuk [menang] dari [total].
///
/// Rumus, dengan p = menang / total dan n = total:
///
/// ```
///   pusat  = (p + z² / 2n) / (1 + z² / n)
///   margin = z * sqrt(p(1 - p)/n + z²/4n²) / (1 + z² / n)
///   interval = [pusat - margin, pusat + margin]
/// ```
///
/// Berbeda dengan interval Wald (p ± z·sqrt(p(1-p)/n)), Wilson tetap berada di
/// [0, 1] dan masuk akal untuk n kecil. Mengembalikan null bila [total] <= 0
/// atau [menang] di luar 0..total (tidak bermakna).
IntervalWilson? wilsonInterval(int menang, int total, {double z = 1.96}) {
  if (total <= 0 || menang < 0 || menang > total) return null;
  final n = total.toDouble();
  final p = menang / n;
  final z2 = z * z;
  final penyebut = 1 + z2 / n;
  final pusat = (p + z2 / (2 * n)) / penyebut;
  final margin = z * math.sqrt(p * (1 - p) / n + z2 / (4 * n * n)) / penyebut;
  return (
    bawah: math.max(0, pusat - margin),
    atas: math.min(1, pusat + margin),
  );
}
