import '../../core/idx/kode_saham.dart';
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

  /// Membaca baris `news_item` (skema baru, dicek lewat SELECT baca-saja 22 Nov
  /// 2026). Wajib: `id`, `url`, `title`. [kodeSaham] berasal dari
  /// `news_ticker` (lihat [pilihKodeBerita]).
  ///
  /// `sentiment_label` dipetakan lewat [labelDariTeks] (kosakata dari rencana
  /// Fase 2, 23 Nov 2026: positif, negatif, netral, null = belum dinilai);
  /// `sentiment_score` dibaca apa adanya.
  factory NewsItem.dariNewsItem(
    Map<String, dynamic> json, {
    String? kodeSaham,
  }) {
    final p = PembacaJson(tabelNewsItem, json);
    return NewsItem(
      id: p.teks('id'),
      url: p.teks('url'),
      title: p.teks('title'),
      source: p.teksOpsional('source'),
      publishedAt: p.waktuOpsional('published_at'),
      sentiment: p.desimalOpsional('sentiment_score'),
      fetchedAt: p.waktuOpsional('fetched_at'),
      kodeSaham: kodeSaham,
      label: labelDariTeks(p.teksOpsional('sentiment_label')),
      cuplikan: p.teksOpsional('snippet'),
      ringkasanAi: p.teksOpsional('summary_ai'),
      namaModel: p.teksOpsional('model'),
      versiPrompt: p.teksOpsional('prompt_version'),
    );
  }

  /// Memetakan nilai `news_item.sentiment_label` ke [SentimenLabel]. Kosakata
  /// (rencana Fase 2, disampaikan Ikhsan 23 Nov 2026): `positif`, `negatif`,
  /// `netral`; null = belum dinilai (garis putus, BUKAN netral). Huruf besar
  /// dan spasi di tepi diabaikan. Nilai di luar daftar juga menghasilkan null
  /// (tampil "belum dinilai"), bukan netral, supaya nilai baru tidak
  /// dianggap netral secara diam-diam.
  static SentimenLabel? labelDariTeks(String? nilai) =>
      switch (nilai?.trim().toLowerCase()) {
        'positif' => SentimenLabel.positif,
        'negatif' => SentimenLabel.negatif,
        'netral' => SentimenLabel.netral,
        _ => null,
      };

  /// Memilih satu kode untuk berita dari [tag] (kolom `ticker` di
  /// `news_ticker`). Kode saham didahulukan; hanya `IHSG` menjadi
  /// [kodeIhsgYahoo]; tanpa tag null. Saat dicek tidak ada berita dengan dua
  /// saham, jadi pilihan ini tidak menghilangkan kaitan saham; 14 berita
  /// bertag saham dan IHSG kehilangan kaitan IHSG-nya.
  static String? pilihKodeBerita(Iterable<String> tag) {
    final urut = tag.map((t) => t.trim()).where((t) => t.isNotEmpty).toList()
      ..sort();
    for (final t in urut) {
      if (t != 'IHSG') return t;
    }
    return urut.isEmpty ? null : kodeIhsgYahoo;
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

  /// Tabel berita baru.
  static const String tabelNewsItem = 'news_item';

  /// Tabel kaitan berita dan kode (`news_id`, `ticker`, `match_method`).
  static const String tabelNewsTicker = 'news_ticker';

  /// Kolom `news_item` untuk `select(...)`, satu per satu.
  static const String kolomSelectNewsItem =
      'id, url, title, source, published_at, snippet, fetched_at, '
      'sentiment_label, sentiment_score, summary_ai, model, prompt_version';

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
