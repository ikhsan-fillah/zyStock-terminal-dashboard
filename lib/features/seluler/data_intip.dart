/// Data tambahan kartu Intip (UX4a). Hampir semua isi kartu sudah ada di
/// `kartuSahamProvider` (harga, status, garis 20 hari, kategori broker, status
/// analisa); di sini hanya Stoch RSI per saham, yang dibaca dari snapshot Orbit
/// (`v_orbit_harian`, K3: satu sumber, app tidak menghitung ulang).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../orbit/orbit_state.dart' show orbitSnapshotProvider;

/// Stoch RSI %K hari bursa terbaru untuk satu saham. Nilai null berarti saham
/// tidak ada di snapshot atau tidak punya angka (ditulis "-"); loading dan
/// galat dibawa apa adanya supaya kartu bisa menulis "memuat".
final stochSahamProvider = Provider.family<AsyncValue<double?>, String>((
  ref,
  kode,
) {
  final snapshot = ref.watch(orbitSnapshotProvider);
  return snapshot.whenData((d) {
    for (final s in d.saham) {
      if (s.kode == kode) return s.pada(0)?.stochK;
    }
    return null;
  });
});
