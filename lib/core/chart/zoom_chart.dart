/// Rentang dan zoom chart Detail (N3, revisi 4d). Murni Dart.
///
/// "Rentang penuh" = jumlah candle pada lebar plot PENUH (chip 30H, 60H, 90H,
/// 120H, atau hasil zoom). Saat watchlist dibuka, plot menyempit tetapi ukuran
/// satu candle (piksel per hari) tidak berubah, jadi jumlah candle yang
/// terlihat berkurang. Angka di bawah mengikuti kanvas Detail (22 Nov 2026).
library;

/// Chip rentang yang tersedia (hari bursa pada lebar penuh).
const List<int> chipRentang = [30, 60, 90, 120];

/// Rentang bawaan saat halaman dibuka.
const int rentangBawaan = 90;

/// Batas bawah rentang penuh hasil zoom (hari bursa).
const int rentangMin = 15;

/// Batas atas rentang penuh hasil zoom (hari bursa).
const int rentangMaks = 140;

/// Pengali rentang saat scroll naik (zoom masuk, candle melebar).
const double faktorZoomMasuk = 0.85;

/// Pengali rentang saat scroll turun (zoom keluar, candle menyempit).
const double faktorZoomKeluar = 1.18;

/// Batas jumlah candle terlihat setelah penyesuaian lebar plot.
const int candleTerlihatMin = 10;

/// Batas atas jumlah candle terlihat.
const int candleTerlihatMaks = 150;

/// Pengaturan zoom satu chart: chip, bawaan, dan batas. Detail memakai
/// [zoomDetail]; tab IHSG memakai [zoomIhsg] (N8).
class PengaturanZoom {
  /// Membuat pengaturan.
  const PengaturanZoom({
    required this.chip,
    required this.bawaan,
    required this.min,
    required this.maks,
    required this.labelChip,
    this.candleMin = candleTerlihatMin,
    this.candleMaks = candleTerlihatMaks,
  });

  /// Chip rentang (hari bursa pada lebar penuh).
  final List<int> chip;

  /// Rentang awal.
  final int bawaan;

  /// Batas bawah rentang penuh.
  final int min;

  /// Batas atas rentang penuh.
  final int maks;

  /// Label chip dari nilainya, mis. 90 menjadi `90H`.
  final String Function(int rentang) labelChip;

  /// Batas bawah candle terlihat.
  final int candleMin;

  /// Batas atas candle terlihat.
  final int candleMaks;

  /// Rentang penuh dijepit ke [min] sampai [maks].
  int jepit(num rentang) => rentang.round().clamp(min, maks).toInt();

  /// Rentang baru setelah satu langkah scroll.
  int zoom(int rentangPenuh, {required bool masuk}) =>
      jepit(rentangPenuh * (masuk ? faktorZoomMasuk : faktorZoomKeluar));

  /// Apakah [rentang] sama dengan salah satu chip.
  bool adalahPreset(int rentang) => chip.contains(rentang);
}

/// Zoom Detail (revisi 4d): 30H, 60H, 90H, 120H; batas 15 sampai 140.
const PengaturanZoom zoomDetail = PengaturanZoom(
  chip: chipRentang,
  bawaan: rentangBawaan,
  min: rentangMin,
  maks: rentangMaks,
  labelChip: _labelH,
);

/// Zoom tab IHSG (revisi 4f): 1B, 3B, 6B, 1T = 21, 63, 126, 250 hari bursa;
/// batas 10 sampai 250. Rentang awal 3B (PUTUSAN Ikhsan 23 Nov 2026;
/// revisi tidak menyebut bawaannya).
const PengaturanZoom zoomIhsg = PengaturanZoom(
  chip: [21, 63, 126, 250],
  bawaan: 63,
  min: 10,
  maks: 250,
  labelChip: _labelIhsg,
  candleMaks: 250,
);

String _labelH(int r) => '${r}H';

String _labelIhsg(int r) => switch (r) {
  21 => '1B',
  63 => '3B',
  126 => '6B',
  250 => '1T',
  _ => '${r}H',
};

/// Rentang penuh dijepit ke [rentangMin] sampai [rentangMaks].
int jepitRentang(num rentang) => zoomDetail.jepit(rentang);

/// Rentang baru setelah satu langkah scroll. [masuk] true = scroll naik
/// (menyempitkan rentang), false = scroll turun (melebarkan).
int zoomRentang(int rentangPenuh, {required bool masuk}) =>
    zoomDetail.zoom(rentangPenuh, masuk: masuk);

/// Apakah [rentang] sama dengan salah satu chip. Rentang hasil zoom (custom)
/// tidak menyalakan chip mana pun.
bool adalahPreset(int rentang) => zoomDetail.adalahPreset(rentang);

/// Jumlah candle yang terlihat: `round(rentangPenuh x lebarPlot / lebarPlotPenuh)`,
/// dijepit ke batas [pengaturan] (bawaan [zoomDetail]). Lebar plot penuh tidak
/// positif memberi rentang penuh apa adanya (tidak menebak).
int candleTerlihat({
  required int rentangPenuh,
  required double lebarPlot,
  required double lebarPlotPenuh,
  PengaturanZoom pengaturan = zoomDetail,
}) {
  final lo = pengaturan.candleMin;
  final hi = pengaturan.candleMaks;
  if (lebarPlotPenuh <= 0 || lebarPlot <= 0) {
    return rentangPenuh.clamp(lo, hi).toInt();
  }
  final n = (rentangPenuh * lebarPlot / lebarPlotPenuh).round();
  return n.clamp(lo, hi).toInt();
}

/// Lebar satu slot hari (piksel). Tetap selama [rentangPenuh] tetap, berapa
/// pun lebar plot yang tersedia.
double lebarSlot({required int rentangPenuh, required double lebarPlotPenuh}) =>
    lebarPlotPenuh / rentangPenuh;

/// Teks legenda, mis. `90 hari bursa terlihat`.
String teksHariTerlihat(int jumlah) => '$jumlah hari bursa terlihat';
