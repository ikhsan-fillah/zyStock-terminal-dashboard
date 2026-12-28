import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/saham_terpilih.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/saham/bar_saham.dart';
import '../../core/watchlist/universe.dart' show saringUniverse;
import '../watchlist/data_universe.dart';

/// DD41. Saham yang dipakai halaman saham (bar saham dan kelompok tab). Null =
/// belum ada (ditulis "-"); tidak pernah IHSG.
final sahamHalamanProvider = Provider<String?>((ref) {
  final terpilih = ref.watch(sahamTerpilihProvider);
  if (!isIndeks(terpilih)) return terpilih;
  final terakhir = ref.read(sahamTerpilihProvider.notifier).sahamTerakhir;
  if (terakhir != null) return terakhir;
  final daftar = ref.watch(daftarUniverseProvider).value;
  if (daftar == null || daftar.isEmpty) return null;
  // USULAN: baris pertama daftar yang terbuka (WL6), bukan baris pertama
  // seluruh saham. Bila daftarnya kosong, pakai Semua.
  final tampil = saringUniverse(daftar, ref.watch(filterUniverseAktifProvider));
  return sahamHalaman(
    terpilih: terpilih,
    pertama: (tampil.isEmpty ? daftar.first : tampil.first).kode,
  );
});
