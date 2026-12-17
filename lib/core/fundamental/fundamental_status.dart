/// Status panel fundamental (D5). Murni Dart. Diturunkan di app dari
/// `captured_at` dan `kualitas`, tidak disimpan di database.
///
/// Urutan: dimatikan, kosong, basi, sebagian, segar. USULAN: basi menang atas
/// sebagian (sama dengan panel broker).
library;

import '../status/freshness_status.dart';

/// USULAN, TERBUKA (belum diputuskan Ikhsan): umur data terlama yang masih
/// dianggap segar. Keystats diambil mingguan, Profile bulanan.
const ({Duration keystats, Duration profile}) batasUmurFundamental = (
  keystats: Duration(days: 14),
  profile: Duration(days: 40),
);

FreshnessStatus _status({
  required bool aktif,
  required bool adaBaris,
  required bool belumUtuh,
  required DateTime? diambil,
  required DateTime sekarang,
  required Duration batas,
}) {
  if (!aktif) return FreshnessStatus.dimatikan;
  if (!adaBaris) return FreshnessStatus.kosong;
  if (diambil != null && sekarang.difference(diambil) > batas) {
    return FreshnessStatus.basi;
  }
  // Tanpa waktu pengambilan, umur tidak bisa dinilai: tidak disebut segar.
  if (belumUtuh || diambil == null) return FreshnessStatus.sebagian;
  return FreshnessStatus.segar;
}

/// Status data Keystats (snapshot dan kuartal). Sebagian bila `kualitas`
/// bernilai `sebagian` atau salah satu [kolomInti] (EPS, nilai buku, saham
/// beredar, free float, ROE) null.
FreshnessStatus statusKeystats({
  required bool adaBaris,
  required DateTime sekarang,
  String? kualitas,
  List<Object?> kolomInti = const [],
  DateTime? diambil,
  bool aktif = true,
}) => _status(
  aktif: aktif,
  adaBaris: adaBaris,
  belumUtuh: kualitas == 'sebagian' || kolomInti.contains(null),
  diambil: diambil,
  sekarang: sekarang,
  batas: batasUmurFundamental.keystats,
);

/// Status data Profile (kepemilikan dan pemegang). USULAN: sebagian hanya dari
/// `kualitas`.
FreshnessStatus statusProfile({
  required bool adaBaris,
  required DateTime sekarang,
  String? kualitas,
  DateTime? diambil,
  bool aktif = true,
}) => _status(
  aktif: aktif,
  adaBaris: adaBaris,
  belumUtuh: kualitas == 'sebagian',
  diambil: diambil,
  sekarang: sekarang,
  batas: batasUmurFundamental.profile,
);
