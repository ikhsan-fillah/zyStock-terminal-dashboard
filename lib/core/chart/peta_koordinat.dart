/// Pemetaan koordinat chart: indeks bar ke x, harga ke y (dan kebalikannya).
/// Murni Dart. Painter dan hit-test hover memakai objek yang SAMA supaya
/// gambar dan penunjuk tidak pernah berbeda.
library;

import 'dart:math' as math;

/// Pemetaan indeks bar (0 = bar terlama di jendela) ke koordinat x.
class PetaX {
  /// Membuat peta untuk [jumlah] bar pada plot selebar [lebar].
  const PetaX({required this.lebar, required this.jumlah});

  /// Lebar area plot (tanpa label sumbu harga).
  final double lebar;

  /// Jumlah bar di jendela.
  final int jumlah;

  /// Lebar satu slot bar.
  double get slot => jumlah <= 0 ? 0 : lebar / jumlah;

  /// Koordinat x tengah bar ke-[indeks].
  double xTengah(int indeks) => (indeks + 0.5) * slot;

  /// Lebar badan candle: 62% slot, minimal 1 px.
  double get lebarBadan => math.max(1.0, slot * 0.62);

  /// Indeks bar di bawah [x], atau null bila di luar plot.
  int? indeksDariX(double x) {
    if (jumlah <= 0 || x < 0 || x >= lebar) return null;
    return (x / slot).floor().clamp(0, jumlah - 1);
  }
}

/// Pemetaan harga ke koordinat y dalam satu area vertikal.
class PetaHarga {
  /// Membuat peta. [tertinggi] harus lebih besar dari [terendah].
  const PetaHarga({
    required this.atas,
    required this.tinggi,
    required this.tertinggi,
    required this.terendah,
  });

  /// Peta dengan jarak 5% di atas dan di bawah rentang [tertinggi] sampai
  /// [terendah] (seperti artboard). Rentang nol (satu harga) diberi jarak
  /// sendiri supaya garis tetap di tengah.
  factory PetaHarga.dengan({
    required double atas,
    required double tinggi,
    required double tertinggi,
    required double terendah,
  }) {
    var jarak = (tertinggi - terendah) * 0.05;
    if (jarak <= 0) jarak = math.max(tertinggi.abs() * 0.05, 1.0);
    return PetaHarga(
      atas: atas,
      tinggi: tinggi,
      tertinggi: tertinggi + jarak,
      terendah: terendah - jarak,
    );
  }

  /// Koordinat y tepi atas area.
  final double atas;

  /// Tinggi area.
  final double tinggi;

  /// Harga di tepi atas.
  final double tertinggi;

  /// Harga di tepi bawah.
  final double terendah;

  /// Koordinat y untuk [harga], dijepit ke dalam area.
  double y(double harga) {
    final bagian = (tertinggi - harga) / (tertinggi - terendah);
    return atas + bagian.clamp(0.0, 1.0) * tinggi;
  }

  /// Harga untuk koordinat [y] (kebalikan [y]).
  double harga(double y) =>
      tertinggi - ((y - atas) / tinggi) * (tertinggi - terendah);

  /// [baris] nilai harga berjarak sama dari atas ke bawah, untuk garis grid.
  List<double> nilaiGrid(int baris) {
    if (baris < 2) return [tertinggi];
    return [
      for (var i = 0; i < baris; i++)
        tertinggi - (tertinggi - terendah) * i / (baris - 1),
    ];
  }
}

/// Pemetaan nilai simetris di sekitar nol (MACD) ke koordinat y.
class PetaSimetris {
  /// Membuat peta dengan nilai terbesar mutlak [maksMutlak] di tepi area.
  const PetaSimetris({
    required this.atas,
    required this.tinggi,
    required this.maksMutlak,
  });

  /// Koordinat y tepi atas area.
  final double atas;

  /// Tinggi area.
  final double tinggi;

  /// Nilai mutlak terbesar yang masih muat (> 0).
  final double maksMutlak;

  /// Koordinat y garis nol.
  double get nol => atas + tinggi / 2;

  /// Koordinat y untuk [nilai]; sisakan 2 px di tepi.
  double y(double nilai) {
    final maks = maksMutlak <= 0 ? 1.0 : maksMutlak;
    final setengah = tinggi / 2 - 2;
    return nol - (nilai / maks).clamp(-1.0, 1.0) * setengah;
  }
}
