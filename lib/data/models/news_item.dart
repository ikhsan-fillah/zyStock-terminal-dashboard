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

/// Satu berita untuk satu kode saham.
///
/// Sumber live (Fase 2): `news_item` digabung `news_ticker` ([daftarDariBaris]):
/// berita yang menyebut beberapa kode menjadi satu [NewsItem] per kode, dan
/// berita tanpa kode menjadi satu item dengan [kodeSaham] null. Berita pasar
/// umum diberi kode IHSG (`^JKSE`). Pembacaan `market_news` ([fromJson]) adalah
/// jalur lama (tabel dikosongkan 18 Nov 2026) dan tidak dipakai mode live lagi.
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

  /// Membaca baris `market_news` (jalur lama). Wajib: `id`, `url`, `title`. Field PERLU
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

  /// Nama tabel berita Fase 2.
  static const String tabelBerita = 'news_item';

  /// Kolom `news_item` plus kode saham dari `news_ticker` (embed), satu per
  /// satu. [kolomSelectBerita] memakai embed biasa (berita tanpa kode ikut),
  /// [kolomSelectBeritaPerKode] memakai `!inner` agar bisa disaring per kode.
  static const String kolomSelectBerita =
      'id, url, title, source, published_at, snippet, fetched_at, '
      'sentiment_label, sentiment_score, summary_ai, model, prompt_version, '
      'news_ticker(ticker)';

  /// Seperti [kolomSelectBerita] tetapi hanya berita yang punya baris kode.
  static const String kolomSelectBeritaPerKode =
      'id, url, title, source, published_at, snippet, fetched_at, '
      'sentiment_label, sentiment_score, summary_ai, model, prompt_version, '
      'news_ticker!inner(ticker)';

  /// Mengubah satu baris `news_item` (dengan embed `news_ticker`) menjadi satu
  /// [NewsItem] per kode. Kode `IHSG` menjadi `^JKSE`. Tanpa kode: satu item
  /// dengan [kodeSaham] null. Label null (belum dinilai) tetap null.
  /// Wajib: `id`, `url`, `title`, `published_at`.
  static List<NewsItem> daftarDariBaris(Map<String, dynamic> json) {
    final p = PembacaJson(tabelBerita, json);
    final embed = json['news_ticker'];
    final kode = <String>{
      if (embed is List)
        for (final e in embed)
          if (e is Map && e['ticker'] != null)
            e['ticker'] == 'IHSG' ? '^JKSE' : e['ticker'].toString(),
    }.toList()..sort();
    final label = switch (p.teksOpsional('sentiment_label')) {
      'positif' => SentimenLabel.positif,
      'negatif' => SentimenLabel.negatif,
      'netral' => SentimenLabel.netral,
      null => null,
      _ => throw const ParsingGalat(
        tabelBerita,
        'sentiment_label',
        'nilai tidak dikenal',
      ),
    };
    final id = p.teks('id');
    NewsItem buat(String? k, String idItem) => NewsItem(
      id: idItem,
      url: p.teks('url'),
      title: p.teks('title'),
      source: p.teksOpsional('source'),
      publishedAt: p.waktuOpsional('published_at'),
      fetchedAt: p.waktuOpsional('fetched_at'),
      sentiment: p.desimalOpsional('sentiment_score'),
      kodeSaham: k,
      cuplikan: p.teksOpsional('snippet'),
      label: label,
      ringkasanAi: p.teksOpsional('summary_ai'),
      namaModel: p.teksOpsional('model'),
      versiPrompt: p.teksOpsional('prompt_version'),
    );
    if (kode.isEmpty) return [buat(null, id)];
    if (kode.length == 1) return [buat(kode.first, id)];
    return [for (final k in kode) buat(k, '$id:$k')];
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

  /// Kode saham (`^JKSE` untuk pasar umum), null bila berita tidak menyebut kode.
  final String? kodeSaham;

  /// Cuplikan RSS publik (`snippet`).
  final String? cuplikan;

  /// Label sentimen; null = belum dinilai.
  final SentimenLabel? label;

  /// Ringkasan AI (`summary_ai`).
  final String? ringkasanAi;

  /// Nama model penilai (`model`).
  final String? namaModel;

  /// Versi prompt penilai (`prompt_version`).
  final String? versiPrompt;
}
