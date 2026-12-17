/// Broker flow: seri net harian per broker dan kumulatifnya (D2). Murni Dart.
///
/// Aturan data (PUTUSAN Ikhsan 25 Nov 2026):
/// - Titik pertama garis kumulatif = net hari pertama.
/// - Broker yang tidak muncul pada hari yang tertangkap LENGKAP bernet 0.
/// - Broker yang tidak muncul pada hari yang tidak lengkap (tidak tertangkap,
///   atau barisnya kurang) tidak diketahui: garisnya putus.
/// - Garis kelompok (Big, Ritel) pada hari yang barisnya kurang = jumlah
///   anggota yang tertangkap (PUTUSAN Ikhsan 26 Nov 2026; tangkapan terminal
///   hanya 25 baris per sisi, jadi tanpa ini garisnya tidak pernah muncul).
///   Putus bila hari itu tidak tertangkap atau tidak ada anggotanya.
///
/// USULAN: broker yang MUNCUL pada hari tidak lengkap tetap dipakai angkanya,
/// karena barisnya memang terbaca.
library;

import '../cakupan_hari.dart';
import '../top5_kelompok.dart' show KelompokBroker;

/// Satu hari bursa.
class HariFlow {
  /// Membuat hari. Hari yang tidak tertangkap sama sekali (atau janggal):
  /// [lengkap] false dan [net] kosong.
  const HariFlow({
    required this.tanggal,
    required this.lengkap,
    this.net = const {},
  });

  /// Tanggal bursa.
  final DateTime tanggal;

  /// Semua baris broker hari itu tertangkap.
  final bool lengkap;

  /// Net lot per kode broker yang barisnya terbaca (positif = net beli).
  final Map<String, double> net;

  /// Apakah hari ini punya data broker sama sekali.
  bool get adaData => lengkap || net.isNotEmpty;
}

/// Menyusun seri [jumlah] hari bursa terakhir. Hari bursa = gabungan tanggal bar
/// harga ([tanggalHarga]) dan tanggal data broker ([data]). Tanggal tanpa data
/// broker menjadi hari tidak lengkap (garis putus), bukan hari bernet 0.
SeriBrokerFlow susunSeriFlow({
  required Iterable<DateTime> tanggalHarga,
  required List<HariFlow> data,
  required Map<String, KelompokBroker> grup,
  required int jumlah,
}) {
  DateTime hari(DateTime t) => DateTime.utc(t.year, t.month, t.day);
  final peta = {for (final d in data) hari(d.tanggal): d};
  final semua = <DateTime>{...tanggalHarga.map(hari), ...peta.keys}.toList()
    ..sort();
  return SeriBrokerFlow(
    grup: grup,
    hari: [
      for (final t in semua) peta[t] ?? HariFlow(tanggal: t, lengkap: false),
    ],
  ).terakhir(jumlah);
}

/// Seri harian satu saham, urut tanggal naik.
class SeriBrokerFlow {
  /// Membuat seri. [grup] memetakan kode broker ke kelompoknya.
  const SeriBrokerFlow({required this.hari, this.grup = const {}});

  /// Hari bursa, terlama dulu.
  final List<HariFlow> hari;

  /// Kelompok per kode broker (`broker_group`).
  final Map<String, KelompokBroker> grup;

  /// Kode semua broker yang muncul di sedikitnya satu hari.
  Set<String> get kodeBroker => {for (final h in hari) ...h.net.keys};

  /// Net harian broker [kode]; null = tidak diketahui.
  List<double?> netBroker(String kode) => [
    for (final h in hari) h.net[kode] ?? (h.lengkap ? 0.0 : null),
  ];

  /// Net harian kelompok [kelompok]. Pada hari tidak lengkap hanya anggota
  /// yang tertangkap yang dijumlahkan; null bila tidak ada satu pun.
  ///
  /// Bila tidak ada satu pun broker berkelompok itu di [grup] (klasifikasi
  /// tidak terbaca), semua hari null: tidak diketahui, bukan 0.
  List<double?> netKelompok(KelompokBroker kelompok) {
    if (!grup.containsValue(kelompok)) {
      return List<double?>.filled(hari.length, null);
    }
    return [for (final h in hari) _netHari(h, kelompok)];
  }

  double? _netHari(HariFlow h, KelompokBroker kelompok) {
    final anggota = h.net.entries.where((e) => grup[e.key] == kelompok);
    if (!h.lengkap && anggota.isEmpty) return null;
    return anggota.fold<double>(0, (a, e) => a + e.value);
  }

  /// Seri yang hanya memuat [jumlah] hari bursa terakhir.
  SeriBrokerFlow terakhir(int jumlah) => hari.length <= jumlah
      ? this
      : SeriBrokerFlow(hari: hari.sublist(hari.length - jumlah), grup: grup);

  /// Seri yang dimulai dari hari berdata pertama: hari sebelum pengambilan
  /// data dimulai tidak digambar. Angka kumulatif tidak berubah karena hari itu
  /// memang tidak menambah apa-apa. USULAN (26 Nov 2026).
  SeriBrokerFlow mulaiBerdata() {
    final i = hari.indexWhere((h) => h.adaData);
    return i <= 0 ? this : SeriBrokerFlow(hari: hari.sublist(i), grup: grup);
  }

  /// Hari yang punya data dari seluruh hari seri ("N dari M hari terambil").
  CakupanHari get cakupan => CakupanHari(
    terisi: hari.where((h) => h.adaData).length,
    total: hari.length,
  );

  /// Hari berdata yang barisnya tidak penuh.
  int get hariTidakPenuh => hari.where((h) => h.adaData && !h.lengkap).length;
}

/// Net kumulatif dari [net] harian. Hari null memutus garis (hasilnya null) dan
/// tidak menambah apa-apa; jumlah berlanjut pada hari berikutnya. Titik pertama
/// sama dengan net hari pertama yang ada.
List<double?> kumulatif(List<double?> net) {
  var jumlah = 0.0;
  return [
    for (final n in net)
      if (n == null) null else jumlah += n,
  ];
}

/// Jumlah net pada rentang, hanya hari yang ada datanya. Null bila tidak ada
/// satu hari pun (bukan 0).
double? netRentang(List<double?> net) {
  double? jumlah;
  for (final n in net) {
    if (n != null) jumlah = (jumlah ?? 0) + n;
  }
  return jumlah;
}
