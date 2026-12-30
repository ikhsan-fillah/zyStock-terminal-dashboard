import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_siang.dart';
import '../../bersama/saham_terpilih.dart';
import '../../core/buy_sell/indikator_buy_sell.dart' show kunciHari;
import '../../core/buy_sell/teks_siang.dart';
import '../../core/format/format_angka.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/pemindai/pemindai.dart';
import '../../core/status/freshness_status.dart';
import '../../core/saham/bar_saham.dart';
import '../../core/watchlist/universe.dart' show BarisUniverse, saringUniverse;
import '../ihsg/data_pemindai.dart' show barisPemindaiProvider;
import '../utama/data_utama.dart' show tanggalAcuanProvider;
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

/// LB2. Harga satu saham untuk bar saham dan pemilih saham. Saham yang tidak
/// ada di daftar dianggap bukan pilihan.
final hargaTampilProvider = Provider.family<HargaTampil, String>((ref, kode) {
  final siang = ref.watch(siangProvider);
  final daftar =
      ref.watch(daftarUniverseProvider).value ?? const <BarisUniverse>[];
  double? tutup;
  double? ubah;
  for (final b
      in ref.watch(barisPemindaiProvider).value ?? const <BarisPemindai>[]) {
    if (b.kode == kode) {
      tutup = b.tutup;
      ubah = b.ubahPct;
      break;
    }
  }
  return hargaTampil(
    kode: kode,
    pilihan: daftar.any((e) => e.kode == kode && e.adaWatchlist),
    tutup: tutup,
    ubah: ubah,
    refDate: ref.watch(tanggalAcuanProvider),
    harga: siang.harga[kode],
    putaran: siang.putaran,
    status: siang.status,
    hariIni: siang.hariIni,
    sekarang: siang.sekarang,
    formatHarga: (h) => formatHargaKode(kode, h),
  );
});

/// LB9. Apakah daftar saham menampilkan harga siang hari ini.
final hargaSiangAktifProvider = Provider<bool>((ref) {
  final acuan = ref.watch(tanggalAcuanProvider);
  if (acuan == null) return false;
  return ref.watch(
    siangProvider.select(
      (s) =>
          kunciHari(acuan) < kunciHari(s.hariIni) &&
          s.status != FreshnessStatus.kosong &&
          s.status != FreshnessStatus.dimatikan,
    ),
  );
});
