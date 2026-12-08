/// Data "Saring saham" app HP. Angka chip dan daftarnya berasal dari
/// `orbitSnapshotProvider`, provider yang sama dengan tab Orbit desktop.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/broker/kategori_broker.dart';
import '../../core/seluler/saring.dart';
import '../detail/broker/data_broker.dart' show kategoriBrokerProvider;
import '../watchlist/data_universe.dart' show daftarUniverseProvider;

/// Chip yang dipilih, dipakai bagian di tab IHSG dan layar lengkap. Awalnya
/// "Akum" (PUTUSAN 8 Des 2026).
class PilihanSaringNotifier extends Notifier<PilihanSaring> {
  @override
  PilihanSaring build() => PilihanSaring.akum;

  /// Mengganti chip.
  void pilih(PilihanSaring p) => state = p;
}

/// Chip saringan aktif.
final pilihanSaringProvider =
    NotifierProvider<PilihanSaringNotifier, PilihanSaring>(
      PilihanSaringNotifier.new,
    );

/// Segmen BIG atau RITEL.
class SisiBrokerNotifier extends Notifier<SisiBroker> {
  @override
  SisiBroker build() => SisiBroker.big;

  /// Mengganti sisi.
  void pilih(SisiBroker s) => state = s;
}

/// Sisi broker aktif.
final sisiBrokerProvider = NotifierProvider<SisiBrokerNotifier, SisiBroker>(
  SisiBrokerNotifier.new,
);

/// Satu saham B dan kategorinya (null = tidak ada baris di server).
typedef SahamB = ({String kode, KategoriBroker? kategori});

/// Semua saham ber-B urut kode, termasuk yang belum punya data.
final sahamBProvider = Provider<AsyncValue<List<SahamB>>>((ref) {
  final universe = ref.watch(daftarUniverseProvider);
  final kategori = ref.watch(kategoriBrokerProvider);
  final daftar = universe.value;
  if (daftar == null) {
    return universe.hasError && !universe.isLoading
        ? AsyncValue.error(universe.error!, universe.stackTrace!)
        : const AsyncValue.loading();
  }
  final peta = kategori.value;
  if (peta == null) return const AsyncValue.loading();
  final kode = [
    for (final u in daftar)
      if (u.adaB) u.kode,
  ]..sort();
  return AsyncValue.data([for (final k in kode) (kode: k, kategori: peta[k])]);
});
