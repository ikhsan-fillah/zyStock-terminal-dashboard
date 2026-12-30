/// Teks harga siang di kepala dan bar saham (LB1, LB2, SG7 sampai SG9).
/// Murni Dart.
library;

import '../idx/kode_saham.dart';
import '../../data/models/harga_siang.dart';
import '../status/freshness_status.dart';
import '../status/sumber_status.dart' show tanggalSingkat;
import 'indikator_buy_sell.dart';
import 'status_siang.dart';

/// "13.38" menurut WIB.
String jamWib(DateTime waktu) {
  final w = waktu.toUtc().add(const Duration(hours: 7));
  return '${w.hour.toString().padLeft(2, '0')}.'
      '${w.minute.toString().padLeft(2, '0')}';
}

/// Waktu harga terbaru dari semua saham hari [hariIni]; null bila tidak ada.
DateTime? waktuHargaTerbaru(Iterable<HargaSiang> harga, DateTime hariIni) {
  DateTime? hasil;
  for (final h in harga) {
    if (kunciHari(h.tanggal) != kunciHari(hariIni)) continue;
    if (hasil == null || h.waktuHarga.isAfter(hasil)) hasil = h.waktuHarga;
  }
  return hasil;
}

/// LB1. Isi kotak harga siang di kepala. Bila [jam] null, hanya [keterangan]
/// yang ditulis.
typedef KepalaSiang = ({
  FreshnessStatus status,
  String? jam,
  String keterangan,
});

KepalaSiang kepalaSiang({
  required FreshnessStatus status,
  required Iterable<HargaSiang> harga,
  required List<PutaranSiang> putaran,
  required DateTime hariIni,
  required DateTime sekarang,
}) {
  KepalaSiang kalimat(FreshnessStatus s, String t) =>
      (status: s, jam: null, keterangan: t);
  if (status == FreshnessStatus.dimatikan) {
    return kalimat(status, 'Harga siang dimatikan');
  }
  final terbaru = waktuHargaTerbaru(harga, hariIni);
  if (status == FreshnessStatus.kosong || terbaru == null) {
    return kalimat(FreshnessStatus.kosong, 'Harga hari ini belum ada');
  }
  var keterangan = teksUmurHarga(terbaru, sekarang);
  if (status == FreshnessStatus.sebagian) {
    PutaranSiang? akhir;
    for (final p in putaran) {
      if (p.diolah == null) continue;
      if (akhir == null || p.dikirim.isAfter(akhir.dikirim)) akhir = p;
    }
    // SG4a. ^JKSE adalah IHSG, tidak dihitung sebagai saham.
    final belum = akhir?.belum ?? const <String>[];
    final n = belum.isEmpty
        ? akhir?.gagal ?? 0
        : belum.where((k) => k != kodeIhsgYahoo).length;
    if (n > 0) keterangan = '$n saham belum terambil';
  }
  return (status: status, jam: jamWib(terbaru), keterangan: keterangan);
}

/// LS7. Baris "Harga siang" di panel Status data.
({FreshnessStatus status, String keterangan}) statusHargaSiang({
  required FreshnessStatus status,
  required Map<String, HargaSiang> harga,
  required List<PutaranSiang> putaran,
  required DateTime hariIni,
  required DateTime? refDate,
}) {
  if (status == FreshnessStatus.dimatikan) {
    return (
      status: status,
      keterangan: refDate == null
          ? 'memakai penutupan'
          : 'memakai penutupan ${tanggalSingkat(refDate)}',
    );
  }
  final terbaru = waktuHargaTerbaru(
    harga.values.where((h) => h.kode != kodeIhsgYahoo),
    hariIni,
  );
  if (status == FreshnessStatus.kosong || terbaru == null) {
    return (
      status: FreshnessStatus.kosong,
      keterangan: 'belum ada harga hari ini',
    );
  }
  PutaranSiang? akhir;
  for (final p in putaran) {
    if (p.diolah == null) continue;
    if (akhir == null || p.dikirim.isAfter(akhir.dikirim)) akhir = p;
  }
  final jamHarga = jamWib(terbaru);
  if (status == FreshnessStatus.basi) {
    return (status: status, keterangan: 'harga $jamHarga, belum bertambah');
  }
  final jamPutaran = akhir == null ? null : jamWib(akhir.dikirim);
  if (status == FreshnessStatus.sebagian && akhir != null) {
    // SG4a. IHSG ikut diminta, tetapi bukan saham.
    final total =
        akhir.diminta - (harga.containsKey(kodeIhsgYahoo) ? 1 : 0);
    final gagal = akhir.belum.isEmpty
        ? akhir.gagal ?? 0
        : akhir.belum.where((k) => k != kodeIhsgYahoo).length;
    return (
      status: status,
      keterangan: '${total - gagal} dari $total terambil, $jamPutaran',
    );
  }
  return (
    status: status,
    keterangan:
        'harga $jamHarga${jamPutaran == null ? '' : ', putaran $jamPutaran'}',
  );
}

/// Warna baris kedua bar saham. Arti selalu ada di teks atau simbol.
enum NadaBaris { biasa, peringatan, basi }

/// LB2. Harga yang ditampilkan untuk satu saham. [siang] false = harga
/// penutupan.
typedef HargaTampil = ({
  bool siang,
  double? harga,
  double? ubah,
  String baris,
  NadaBaris nada,
  bool redup,
});

HargaTampil hargaTampil({
  required String kode,
  required bool pilihan,
  required double? tutup,
  required double? ubah,
  required DateTime? refDate,
  required HargaSiang? harga,
  required List<PutaranSiang> putaran,
  required FreshnessStatus status,
  required DateTime hariIni,
  required DateTime sekarang,
  required String Function(double) formatHarga,
}) {
  final penutupan = (
    siang: false,
    harga: tutup,
    ubah: ubah,
    baris: refDate == null ? '-' : 'Penutupan ${tanggalSingkat(refDate)}',
    nada: NadaBaris.biasa,
    redup: false,
  );
  // Tanpa ref_date, sesudah penutupan hari ini masuk (SG4), atau tanpa harga
  // hari ini: kembali ke penutupan.
  if (refDate == null ||
      kunciHari(refDate) >= kunciHari(hariIni) ||
      status == FreshnessStatus.kosong ||
      status == FreshnessStatus.dimatikan) {
    return penutupan;
  }
  final k = keadaanSaham(
    kode: kode,
    pilihan: pilihan,
    harga: harga,
    putaran: putaran,
    status: status,
    sekarang: sekarang,
  );
  if (harga == null || k.jenis == JenisKeadaan.belumTransaksi) {
    return (
      siang: true,
      harga: null,
      ubah: null,
      baris:
          'Belum ada transaksi. Tutup '
          '${tutup == null ? '-' : formatHarga(tutup)}',
      nada: NadaBaris.biasa,
      redup: false,
    );
  }
  var baris =
      '${jamWib(harga.waktuHarga)} WIB, '
      '${teksUmurHarga(harga.waktuHarga, sekarang)}';
  var nada = NadaBaris.biasa;
  final basi = status == FreshnessStatus.basi;
  if (harga.janggal) {
    // SG9.
    baris = 'harga janggal, menunggu penutupan';
    nada = NadaBaris.peringatan;
  } else if (basi) {
    baris = '${FreshnessStatus.basi.ikon} $baris';
    nada = NadaBaris.basi;
  } else if (k.jenis == JenisKeadaan.sepi) {
    baris = 'Transaksi terakhir ${k.jam} WIB';
  } else if (k.jenis == JenisKeadaan.belumTerambil) {
    baris =
        '${FreshnessStatus.sebagian.ikon} ${k.jam} WIB, belum terambil lagi';
    nada = NadaBaris.peringatan;
  }
  return (
    siang: true,
    harga: harga.harga,
    ubah: harga.persen,
    baris: baris,
    nada: nada,
    redup: basi,
  );
}
