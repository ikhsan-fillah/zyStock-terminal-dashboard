import '../models/news_item.dart';

/// Repositori berita (`news_item`, `news_ticker`, `news_fetch_log`).
abstract interface class BeritaRepository {
  /// Berita terbaru, paling banyak [batas]. [kodeSaham] menyaring berita satu
  /// saham (`^JKSE` untuk pasar umum). Berita yang menyebut beberapa kode
  /// muncul satu kali per kode.
  Future<List<NewsItem>> berita({String? kodeSaham, int batas = 50});

  /// Tanggal (UTC tanpa jam) ketika pengambilan berita berjalan dan berhasil,
  /// dari `news_fetch_log`, [hari] hari kalender terakhir. Dipakai membedakan
  /// "0 berita" (pengambilan jalan, tidak ada berita) dari "-" (tidak ada
  /// data).
  Future<Set<DateTime>> hariTerambil({int hari = 40});
}
