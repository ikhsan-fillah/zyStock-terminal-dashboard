/// Keadaan panel broker. Murni Dart.
///
/// Q5 (sumber "net semua" dan "net asing") masih terbuka, jadi bentuk data
/// broker USULAN. Aplikasi tidak menghitung "net semua" sendiri; rumusnya
/// milik fungsi Python Ikhsan (PUTUSAN) dan aplikasi hanya menampilkan.
library;

import '../status/freshness_status.dart';

/// Lima keadaan panel broker (Lampiran C.9).
enum KeadaanBroker {
  /// Semua broker terbaca dan data terbaru.
  lengkap('LENGKAP'),

  /// Sebagian broker belum terbaca ("7/10 broker terbaca").
  sebagian('SEBAGIAN'),

  /// Data tertinggal satu hari bursa atau lebih; diredupkan.
  basi('BASI'),

  /// Saham di watchlist broker tetapi data belum masuk.
  kosong('BELUM ADA DATA'),

  /// Saham tidak ada di watchlist broker (atau indeks): tampilan sama,
  /// kolom "-".
  bukanWatchlist('BUKAN WATCHLIST BROKER');

  const KeadaanBroker(this.label);

  /// Label tag (huruf kapital).
  final String label;

  /// Pemetaan ke enum status tunggal (aturan e): lengkap = segar, sebagian,
  /// basi, kosong, dan bukan watchlist = dimatikan (sengaja tidak dikumpulkan).
  FreshnessStatus get status => switch (this) {
        KeadaanBroker.lengkap => FreshnessStatus.segar,
        KeadaanBroker.sebagian => FreshnessStatus.sebagian,
        KeadaanBroker.basi => FreshnessStatus.basi,
        KeadaanBroker.kosong => FreshnessStatus.kosong,
        KeadaanBroker.bukanWatchlist => FreshnessStatus.dimatikan,
      };
}

/// Jumlah hari bursa data tertinggal: banyaknya tanggal di
/// [tanggalBarHarga] (tanggal bar harga saham itu) yang LEBIH BARU dari
/// [tanggalData]. Hari bursa diambil dari bar harga, bukan dari kalender,
/// jadi libur bursa tidak terhitung.
int hariBursaTertinggal(DateTime tanggalData, Iterable<DateTime> tanggalBarHarga) {
  final d = DateTime.utc(tanggalData.year, tanggalData.month, tanggalData.day);
  return tanggalBarHarga
      .map((t) => DateTime.utc(t.year, t.month, t.day))
      .where((t) => t.isAfter(d))
      .toSet()
      .length;
}

/// Menentukan keadaan panel broker.
///
/// Urutan: indeks atau [brokerCollect] false = [KeadaanBroker.bukanWatchlist];
/// tidak ada data = [KeadaanBroker.kosong]; tertinggal = basi; broker terbaca
/// kurang dari total (atau jumlahnya tidak diketahui) = sebagian; sisanya
/// lengkap. [brokerCollect] null (kolom penanda belum ada, B5) tidak
/// dianggap "bukan watchlist": tidak menebak.
KeadaanBroker tentukanKeadaanBroker({
  required bool adaData,
  bool? brokerCollect,
  bool indeks = false,
  int? brokerTerbaca,
  int? brokerTotal,
  int hariTertinggal = 0,
}) {
  if (indeks || brokerCollect == false) return KeadaanBroker.bukanWatchlist;
  if (!adaData) return KeadaanBroker.kosong;
  if (hariTertinggal > 0) return KeadaanBroker.basi;
  if (brokerTerbaca == null || brokerTotal == null || brokerTerbaca < brokerTotal) {
    return KeadaanBroker.sebagian;
  }
  return KeadaanBroker.lengkap;
}
