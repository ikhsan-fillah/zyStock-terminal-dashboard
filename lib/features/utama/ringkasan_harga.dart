import '../../core/format/perubahan.dart';
import '../../data/models/price_bar.dart';

/// Ringkasan harga terakhir satu saham, dihitung dari deret bar (terlama
/// dulu). Dipakai judul harga di Utama dan baris watchlist.
class RingkasanHarga {
  /// Membuat ringkasan.
  const RingkasanHarga({
    required this.kode,
    required this.terakhir,
    this.tutupSebelumnya,
  });

  /// Menghitung dari [bar] (terlama dulu). Null bila [bar] kosong.
  static RingkasanHarga? dariBar(String kode, List<PriceBar> bar) {
    if (bar.isEmpty) return null;
    return RingkasanHarga(
      kode: kode,
      terakhir: bar.last,
      tutupSebelumnya: bar.length >= 2 ? bar[bar.length - 2].close : null,
    );
  }

  /// Kode saham.
  final String kode;

  /// Bar terbaru.
  final PriceBar terakhir;

  /// Harga tutup bar sebelumnya, null bila hanya ada satu bar.
  final double? tutupSebelumnya;

  /// Harga tutup terbaru.
  double? get tutup => terakhir.close;

  /// Perubahan persen terhadap bar sebelumnya, null bila tidak bisa dihitung.
  double? get perubahanPersen => hitungPerubahanPersen(tutup, tutupSebelumnya);

  /// Perubahan yang TAMPIL (dibulatkan 2 digit) supaya arah panah mengikuti
  /// angka yang terlihat.
  double? get perubahanTampil => bulatkanUntukTampil(perubahanPersen, 2);
}
