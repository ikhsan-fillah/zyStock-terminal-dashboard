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

/// Rentang penuh dijepit ke [rentangMin] sampai [rentangMaks].
int jepitRentang(num rentang) =>
    rentang.round().clamp(rentangMin, rentangMaks).toInt();

/// Rentang baru setelah satu langkah scroll. [masuk] true = scroll naik
/// (menyempitkan rentang), false = scroll turun (melebarkan).
int zoomRentang(int rentangPenuh, {required bool masuk}) =>
    jepitRentang(rentangPenuh * (masuk ? faktorZoomMasuk : faktorZoomKeluar));

/// Apakah [rentang] sama dengan salah satu chip. Rentang hasil zoom (custom)
/// tidak menyalakan chip mana pun.
bool adalahPreset(int rentang) => chipRentang.contains(rentang);

/// Jumlah candle yang terlihat: `round(rentangPenuh x lebarPlot / lebarPlotPenuh)`,
/// dijepit ke [candleTerlihatMin] sampai [candleTerlihatMaks]. Lebar plot
/// penuh tidak positif memberi rentang penuh apa adanya (tidak menebak).
int candleTerlihat({
  required int rentangPenuh,
  required double lebarPlot,
  required double lebarPlotPenuh,
}) {
  if (lebarPlotPenuh <= 0 || lebarPlot <= 0) {
    return rentangPenuh.clamp(candleTerlihatMin, candleTerlihatMaks).toInt();
  }
  final n = (rentangPenuh * lebarPlot / lebarPlotPenuh).round();
  return n.clamp(candleTerlihatMin, candleTerlihatMaks).toInt();
}

/// Lebar satu slot hari (piksel). Tetap selama [rentangPenuh] tetap, berapa
/// pun lebar plot yang tersedia.
double lebarSlot({required int rentangPenuh, required double lebarPlotPenuh}) =>
    lebarPlotPenuh / rentangPenuh;

/// Teks legenda, mis. `90 hari bursa terlihat`.
String teksHariTerlihat(int jumlah) => '$jumlah hari bursa terlihat';
