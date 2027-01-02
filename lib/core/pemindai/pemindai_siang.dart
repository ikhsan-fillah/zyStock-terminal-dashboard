/// Harga siang di atas angka harian tab IHSG (LS1, LS3, LS5). Murni Dart.
///
/// Hanya harga dan Ubah yang berganti. Sinyal, MA, Stoch RSI, volume, Jenuh
/// bawah, dan Perhatian tetap dari penutupan.
library;

import '../../data/models/harga_siang.dart';
import '../buy_sell/indikator_buy_sell.dart' show kunciHari;
import '../buy_sell/siang.dart' show ubahSiang;
import '../buy_sell/status_siang.dart';
import '../buy_sell/teks_siang.dart' show waktuHargaTerbaru;
import '../idx/kode_saham.dart';
import '../status/freshness_status.dart';
import 'pemindai.dart';

/// Baris Pemindai sesudah digabung dengan harga siang.
class PemindaiSiang {
  /// Membuat hasil gabungan.
  const PemindaiSiang({
    required this.baris,
    required this.status,
    this.siang = false,
    this.jam,
    this.tanpaTransaksi = const {},
    this.belumTerambil = const {},
  });

  /// Urutannya sama dengan masukan.
  final List<BarisPemindai> baris;

  /// Status harga siang (SG6).
  final FreshnessStatus status;

  /// Harga dan Ubah di [baris] dari harga siang.
  final bool siang;

  /// Waktu harga saham terbaru; null bila [siang] false.
  final DateTime? jam;

  /// LS3, LS5. Belum ada transaksi hari ini: harga dan Ubah null.
  final Set<String> tanpaTransaksi;

  /// LS5. Harganya dari putaran sebelumnya.
  final Set<String> belumTerambil;
}

/// SG4, SG6. Harga siang hanya dipakai sebelum penutupan hari ini masuk.
bool pakaiHargaSiang({
  required DateTime? refDate,
  required DateTime hariIni,
  required FreshnessStatus status,
}) =>
    refDate != null &&
    kunciHari(refDate) < kunciHari(hariIni) &&
    status != FreshnessStatus.kosong &&
    status != FreshnessStatus.dimatikan;

/// LS1, LS2. Harga saham saja: IHSG tidak ikut.
Iterable<HargaSiang> hargaSahamSaja(Map<String, HargaSiang> harga) =>
    harga.values.where((h) => h.kode != kodeIhsgYahoo);

/// LS1. Menggabungkan [semua] dengan harga siang.
PemindaiSiang gabungPemindai({
  required List<BarisPemindai> semua,
  required Map<String, HargaSiang> harga,
  required List<PutaranSiang> putaran,
  required FreshnessStatus status,
  required DateTime? refDate,
  required DateTime hariIni,
  required DateTime sekarang,
}) {
  final jam = waktuHargaTerbaru(hargaSahamSaja(harga), hariIni);
  if (jam == null ||
      !pakaiHargaSiang(refDate: refDate, hariIni: hariIni, status: status)) {
    return PemindaiSiang(baris: semua, status: status);
  }
  final tanpa = <String>{};
  final belum = <String>{};
  final baris = <BarisPemindai>[];
  for (final b in semua) {
    final h = harga[b.kode];
    final k = keadaanSaham(
      kode: b.kode,
      pilihan: b.adaWatchlist,
      harga: h,
      putaran: putaran,
      status: status,
      sekarang: sekarang,
    );
    if (h == null || k.jenis == JenisKeadaan.belumTransaksi) {
      tanpa.add(b.kode);
      baris.add(b.denganHarga(null, null));
      continue;
    }
    if (k.jenis == JenisKeadaan.belumTerambil) belum.add(b.kode);
    baris.add(b.denganHarga(h.harga, ubahSiang(h)));
  }
  return PemindaiSiang(
    baris: baris,
    status: status,
    siang: true,
    jam: jam,
    tanpaTransaksi: tanpa,
    belumTerambil: belum,
  );
}
