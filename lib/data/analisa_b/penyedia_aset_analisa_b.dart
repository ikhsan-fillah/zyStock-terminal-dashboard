/// Penyedia teks aset analisa B (prompt sistem dan skema JSON). Dipisah dari
/// Notifier supaya tes memberi teks tiruan tanpa `rootBundle`.
library;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Membaca teks aset menurut jalurnya (mis. `pathAsetSistemAnalisaB`).
typedef PenyediaAsetAnalisaB = Future<String> Function(String jalur);

/// Penyedia aset nyata: `rootBundle.loadString`. Tes menimpanya.
final penyediaAsetAnalisaBProvider = Provider<PenyediaAsetAnalisaB>(
  (ref) => rootBundle.loadString,
);
