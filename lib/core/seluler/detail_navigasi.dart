/// Navigasi di tab Detail (UX3): bagian yang bisa dilompati lewat chip, bagian
/// aktif menurut posisi gulir, dan posisi saham di Watchlist saya untuk geser
/// antar saham. Murni Dart.
library;

/// Bagian layar Detail yang punya chip, urut dari atas ke bawah.
enum BagianLompat {
  /// Chart candle.
  chart('Chart'),

  /// Strip analisa swing.
  analisa('Analisa'),

  /// Teknikal ringkas.
  teknikal('Teknikal'),

  /// ME3. Angka fundamental.
  fundamental('Fundamental'),

  /// "Lebih dalam": panel broker.
  broker('Broker'),

  /// HJ2. "Lebih dalam": bagian Jenuh bawah.
  jenuh('Jenuh bawah'),

  /// Berita saham.
  berita('Berita'),

  /// Sinyal ML.
  ml('ML');

  const BagianLompat(this.label);

  /// Tulisan chip.
  final String label;
}

/// Bagian yang benar-benar ada di layar Detail saat ini (bagian yang belum
/// dibangun tidak diberi chip). IHSG tidak punya teknikal per saham, broker,
/// berita, dan ML. Kurang dari dua bagian berarti tidak ada yang bisa
/// dilompati, jadi daftar kosong.
List<BagianLompat> bagianTersedia({
  required bool indeks,
  required bool adaAnalisa,
  bool fundamental = true,
}) {
  final daftar = [
    BagianLompat.chart,
    if (adaAnalisa) BagianLompat.analisa,
    if (!indeks) ...[
      BagianLompat.teknikal,
      if (fundamental) BagianLompat.fundamental,
      BagianLompat.broker,
      BagianLompat.jenuh,
      BagianLompat.berita,
      BagianLompat.ml,
    ],
  ];
  return daftar.length < 2 ? const [] : daftar;
}

/// Bagian aktif: bagian terbawah yang bagian atasnya sudah mencapai [batas]
/// (garis tepat di bawah bilah menempel). [atas] hanya berisi bagian yang
/// sedang terbangun (daftar malas), nilainya jarak bagian atas dari puncak
/// layar. Di dasar halaman bagian terakhir yang dipilih, supaya bagian pendek
/// di ujung (ML) tetap bisa aktif. Tanpa petunjuk sama sekali: bagian pertama.
BagianLompat bagianAktif(
  Map<BagianLompat, double> atas,
  double batas,
  List<BagianLompat> urut, {
  bool diDasar = false,
}) {
  if (urut.isEmpty) return BagianLompat.chart;
  if (diDasar) return urut.last;
  BagianLompat? pilih;
  double? terdekat;
  for (final b in urut) {
    final y = atas[b];
    if (y == null || y > batas) continue;
    if (terdekat == null || y >= terdekat) {
      pilih = b;
      terdekat = y;
    }
  }
  return pilih ?? urut.first;
}

/// Posisi saham di Watchlist saya: urutan mulai 1 dari [total].
typedef PosisiWatchlist = ({int urutan, int total});

/// Posisi [kode] di [daftar], atau null bila bukan Watchlist saya (tanpa titik,
/// tanpa geser).
PosisiWatchlist? posisiWatchlist(List<String> daftar, String kode) {
  final i = daftar.indexOf(kode);
  return i < 0 ? null : (urutan: i + 1, total: daftar.length);
}

/// Saham sesudah ([berikut] true) atau sebelum [kode] di [daftar]. Null di
/// ujung daftar atau bila [kode] bukan Watchlist saya (tanpa putaran balik).
String? tetanggaWatchlist(
  List<String> daftar,
  String kode, {
  required bool berikut,
}) {
  final i = daftar.indexOf(kode);
  if (i < 0) return null;
  final j = berikut ? i + 1 : i - 1;
  return j < 0 || j >= daftar.length ? null : daftar[j];
}

/// KM8. [jarak] dan [kecepatan] geser mendatar (kiri negatif). Hasil true =
/// saham berikutnya, false = sebelumnya, null = batal. Jadi bila jaraknya lebih
/// dari 110 px atau kecepatannya lebih dari 700 px per detik; sentakan balik
/// ke arah semula membatalkan.
bool? arahGeser(double jarak, double? kecepatan) {
  final v = kecepatan ?? 0;
  if (v.abs() > 700) return v * jarak < 0 ? null : v < 0;
  return jarak.abs() > ambangGeserSaham ? jarak < 0 : null;
}

/// KM8: jarak geser yang cukup untuk pindah saham.
const double ambangGeserSaham = 110;
