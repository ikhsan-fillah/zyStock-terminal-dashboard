/// Penanda bahwa analisa saham naik tinggi (batch) sedang memegang alur
/// analisa B (17 Des 2026). Terpasang dari awal sampai akhir satu putaran
/// termasuk jeda antar saham, supaya analisa tunggal tidak menyelip (G4).
///
/// Berkas kecil terpisah agar `analisa_b_notifier.dart` tidak saling impor
/// dengan notifier batch.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Pencatat penanda batch.
class KunciBatchAnalisaB extends Notifier<bool> {
  @override
  bool build() => false;

  /// Memasang atau melepas penanda.
  void atur({required bool aktif}) => state = aktif;
}

/// Benar selama putaran analisa saham naik tinggi masih berjalan.
final kunciBatchAnalisaBProvider = NotifierProvider<KunciBatchAnalisaB, bool>(
  KunciBatchAnalisaB.new,
);
