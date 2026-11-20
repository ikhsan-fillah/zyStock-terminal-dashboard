/// Pembagian tinggi area chart. Murni Dart, tanpa Flutter.
library;

import 'dart:math' as math;

/// Satu area vertikal pada chart: [atas] dan [tinggi] dalam piksel.
class AreaChart {
  /// Membuat area.
  const AreaChart(this.atas, this.tinggi);

  /// Koordinat y tepi atas.
  final double atas;

  /// Tinggi area.
  final double tinggi;

  /// Koordinat y tepi bawah.
  double get bawah => atas + tinggi;
}

/// Pembagian tinggi chart menjadi area harga, volume, RSI, dan MACD, mengikuti
/// artboard Utama (area harga 236, volume 40, RSI 56, MACD 68, label tanggal
/// di bawah). Bobot itu diskalakan ke tinggi yang tersedia; area yang
/// dimatikan tidak memakan tempat dan ruangnya dibagi ulang.
class TataLetakChart {
  /// Membuat tata letak dari area yang sudah dihitung.
  const TataLetakChart({
    required this.harga,
    required this.labelTanggalAtas,
    required this.tinggiTotal,
    this.volume,
    this.rsi,
    this.macd,
  });

  /// Menghitung tata letak untuk [tinggi] piksel. Area yang `false` dilewati.
  factory TataLetakChart.hitung({
    required double tinggi,
    bool volume = true,
    bool rsi = true,
    bool macd = true,
  }) {
    final bobot = bobotHarga +
        (volume ? bobotVolume : 0) +
        (rsi ? bobotRsi : 0) +
        (macd ? bobotMacd : 0);
    final jumlahJarak = [volume, rsi, macd].where((e) => e).length;
    final tetap = tinggiLabelTanggal + jumlahJarak * jarakAntarArea;
    final skala = math.max(0.0, tinggi - tetap) / bobot;

    var y = 0.0;
    final harga = AreaChart(y, bobotHarga * skala);
    y = harga.bawah;

    AreaChart? area(bool aktif, double b) {
      if (!aktif) return null;
      y += jarakAntarArea;
      final a = AreaChart(y, b * skala);
      y = a.bawah;
      return a;
    }

    final av = area(volume, bobotVolume);
    final ar = area(rsi, bobotRsi);
    final am = area(macd, bobotMacd);
    return TataLetakChart(
      harga: harga,
      volume: av,
      rsi: ar,
      macd: am,
      labelTanggalAtas: y,
      tinggiTotal: tinggi,
    );
  }

  /// Bobot area harga (artboard Utama).
  static const double bobotHarga = 236;

  /// Bobot area volume.
  static const double bobotVolume = 40;

  /// Bobot area RSI.
  static const double bobotRsi = 56;

  /// Bobot area MACD.
  static const double bobotMacd = 68;

  /// Jarak antararea, tempat judul kecil area ("VOLUME (lot)", "RSI 14").
  static const double jarakAntarArea = 14;

  /// Tinggi baris label tanggal di bawah.
  static const double tinggiLabelTanggal = 22;

  /// Area harga (candlestick, MA, grid).
  final AreaChart harga;

  /// Area volume, null bila dimatikan.
  final AreaChart? volume;

  /// Area RSI, null bila dimatikan.
  final AreaChart? rsi;

  /// Area MACD, null bila dimatikan.
  final AreaChart? macd;

  /// Koordinat y atas baris label tanggal.
  final double labelTanggalAtas;

  /// Tinggi seluruh chart.
  final double tinggiTotal;

  @override
  bool operator ==(Object other) =>
      other is TataLetakChart &&
      other.tinggiTotal == tinggiTotal &&
      _sama(other.harga, harga) &&
      _sama(other.volume, volume) &&
      _sama(other.rsi, rsi) &&
      _sama(other.macd, macd);

  @override
  int get hashCode => Object.hash(
        tinggiTotal,
        harga.atas,
        harga.tinggi,
        volume?.atas,
        rsi?.atas,
        macd?.atas,
      );

  static bool _sama(AreaChart? a, AreaChart? b) =>
      a == null || b == null
          ? a == b
          : a.atas == b.atas && a.tinggi == b.tinggi;
}
