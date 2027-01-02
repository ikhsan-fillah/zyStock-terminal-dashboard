/// Keadaan run harian `market-ml` untuk app (baca-saja). Belum dipasang ke
/// bar status: tampilannya menunggu desain desktop (urutan dari Ikhsan,
/// 2 Jan 2027).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/status/run_harian.dart';
import '../core/status/sumber_status.dart' show hariBursaSeharusnya;
import '../data/repositories/providers.dart';
import 'jam.dart';

/// Riwayat run harian. Tidak menonton jam: dibaca ulang hanya bila providernya
/// dibuat ulang, bukan tiap detik.
final riwayatRunHarianProvider = FutureProvider<List<RunHarian>?>(
  (ref) => ref.watch(runHarianRepositoryProvider).ambil(),
  retry: (_, _) => null,
);

/// Keadaan run harian untuk hari bursa yang seharusnya sudah punya data.
final keadaanRunHarianProvider = Provider<AsyncValue<KeadaanRunHarian>>((ref) {
  final sekarang = ref.watch(waktuSekarangProvider);
  final acuan = hariBursaSeharusnya(sekarang);
  return ref
      .watch(riwayatRunHarianProvider)
      .whenData((runs) => keadaanRunHarian(runs: runs, hariBursaAcuan: acuan));
});
