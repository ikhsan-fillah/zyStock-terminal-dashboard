/// Cakupan hari terisi pada sebuah rentang (N1). Murni Dart.
///
/// Hari bolong tidak diisi 0. Rentang yang belum penuh ditulis
/// "1M · 11 dari 21 hari bursa terisi".
library;

/// Banyak hari bursa terisi ([terisi]) dari [total] hari bursa rentang.
class CakupanHari {
  /// Membuat cakupan. [total] dan [terisi] tidak negatif; [terisi] tidak
  /// melebihi [total].
  const CakupanHari({required this.terisi, required this.total})
    : assert(terisi >= 0 && total >= 0 && terisi <= total);

  /// Hari bursa yang punya data.
  final int terisi;

  /// Hari bursa pada rentang. Jumlahnya diberikan pemanggil (dari bar harga),
  /// tidak ditebak di sini.
  final int total;

  /// Tidak ada hari terisi: tampilan kosong "-".
  bool get kosong => terisi == 0;

  /// Semua hari bursa terisi.
  bool get penuh => total > 0 && terisi == total;

  /// Sebagian: ada isi tetapi belum penuh.
  bool get sebagian => terisi > 0 && terisi < total;

  /// Kalimat keterangan, mis. `1M · 11 dari 21 hari bursa terisi`. Rentang
  /// penuh tidak perlu keterangan: null. Tidak ada hari terisi: `1M · -`.
  String? keterangan(String labelRentang) {
    if (penuh) return null;
    if (kosong) return '$labelRentang · -';
    return '$labelRentang · $terisi dari $total hari bursa terisi';
  }
}
