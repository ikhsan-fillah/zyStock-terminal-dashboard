import 'json_helper.dart';

/// Label sentimen berita. Berita gagal dinilai = [belumDinilai] (tag
/// "? belum dinilai"), bukan netral dan bukan angka.
enum SentimenLabel {
  /// ▲ positif.
  positif,

  /// ▼ negatif.
  negatif,

  /// ◆ netral.
  netral,

  /// ? belum dinilai.
  belumDinilai,
}

/// Satu berita (`market_news`, SELECT semua pengguna login, 0 baris saat ini).
///
/// Tabel sekarang TIDAK punya kolom kode saham per berita, cuplikan RSS, label
/// sentimen, ringkasan AI, nama model, versi prompt, atau waktu penilaian
/// (Q8). Field [kodeSaham], [cuplikan], [label], [ringkasanAi], [namaModel],
/// dan [versiPrompt] di bawah PERLU SKEMA (Q8): tidak dibaca dari JSON dan
/// hanya terisi dari implementasi contoh.
class NewsItem {
  /// Membuat berita.
  const NewsItem({
    required this.id,
    required this.url,
    required this.title,
    this.source,
    this.publishedAt,
    this.query,
    this.sentiment,
    this.posHits,
    this.negHits,
    this.topics,
    this.fetchedAt,
    this.kodeSaham,
    this.cuplikan,
    this.label,
    this.ringkasanAi,
    this.namaModel,
    this.versiPrompt,
  });

  /// Membaca baris `market_news`. Wajib: `id`, `url`, `title`. Field PERLU
  /// SKEMA (Q8) tidak ikut dibaca.
  factory NewsItem.fromJson(Map<String, dynamic> json) {
    final p = PembacaJson(tabel, json);
    return NewsItem(
      id: p.teks('id'),
      url: p.teks('url'),
      title: p.teks('title'),
      source: p.teksOpsional('source'),
      publishedAt: p.waktuOpsional('published_at'),
      query: p.teksOpsional('query'),
      sentiment: p.desimalOpsional('sentiment'),
      posHits: p.bulatOpsional('pos_hits'),
      negHits: p.bulatOpsional('neg_hits'),
      topics: _topik(p),
      fetchedAt: p.waktuOpsional('fetched_at'),
    );
  }

  /// `topics` bisa larik atau teks tunggal; tipe kolomnya tidak tercatat
  /// (PERLU DICEK).
  static List<String>? _topik(PembacaJson p) {
    final mentah = p.json['topics'];
    if (mentah == null) return null;
    if (mentah is List) return [for (final e in mentah) e.toString()];
    if (mentah is String) return mentah.trim().isEmpty ? null : [mentah];
    throw ParsingGalat(
        p.tabel, 'topics', 'bukan larik atau teks (tipe ${mentah.runtimeType})');
  }

  /// Nama tabel.
  static const String tabel = 'market_news';

  /// Kolom untuk `select(...)`, satu per satu.
  static const String kolomSelect =
      'id, url, title, source, published_at, query, sentiment, pos_hits, '
      'neg_hits, topics, fetched_at';

  /// Kunci baris.
  final String id;

  /// Tautan (unik). Dibuka di browser pengguna, bukan dipanggil aplikasi.
  final String url;

  /// Judul.
  final String title;

  /// Sumber (Google News RSS, CNBC RSS).
  final String? source;

  /// Waktu terbit.
  final DateTime? publishedAt;

  /// Kueri pencarian.
  final String? query;

  /// Skor sentimen numerik (belum berupa label).
  final double? sentiment;

  /// Jumlah kata positif terdeteksi.
  final int? posHits;

  /// Jumlah kata negatif terdeteksi.
  final int? negHits;

  /// Topik.
  final List<String>? topics;

  /// Waktu diambil.
  final DateTime? fetchedAt;

  /// PERLU SKEMA (Q8): kode saham per berita.
  final String? kodeSaham;

  /// PERLU SKEMA (Q8): cuplikan.
  final String? cuplikan;

  /// PERLU SKEMA (Q8): label sentimen.
  final SentimenLabel? label;

  /// PERLU SKEMA (Q8): ringkasan AI.
  final String? ringkasanAi;

  /// PERLU SKEMA (Q8): nama model penilai.
  final String? namaModel;

  /// PERLU SKEMA (Q8): versi prompt.
  final String? versiPrompt;
}
