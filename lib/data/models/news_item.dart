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

/// Satu berita dari `news_item` (SELECT semua pengguna login). Kolom mengikuti
/// `sql/009_fase2_skema_broker_berita.sql` di repo ML (lihat
/// `docs/kontrak-data.md` bagian 8). Tabel lama `market_news` tidak dipakai lagi.
///
/// `news_item` tidak punya kolom kode saham; kode berasal dari `news_ticker`
/// (satu berita bisa punya beberapa ticker): [kodeTag] memuat semuanya,
/// [kodeSaham] satu kode untuk tampilan (lihat [pilihKodeBerita]).
class NewsItem {
  /// Membuat berita.
  const NewsItem({
    required this.id,
    required this.url,
    required this.title,
    this.source,
    this.publishedAt,
    this.sentiment,
    this.fetchedAt,
    this.kodeSaham,
    this.kodeTag = const [],
    this.cuplikan,
    this.label,
    this.ringkasanAi,
    this.namaModel,
    this.versiPrompt,
  });

  /// Membaca baris `news_item` (dicek lewat SELECT baca-saja 22 Nov 2026).
  /// Wajib: `id`, `url`, `title`. [kodeSaham] dan [kodeTag] berasal dari
  /// `news_ticker` (lihat [pilihKodeBerita] dan [kodeDariTag]).
  ///
  /// `sentiment_label` dipetakan lewat [labelDariTeks] (kosakata dari rencana
  /// Fase 2, 23 Nov 2026: positif, negatif, netral, null = belum dinilai);
  /// `sentiment_score` dibaca apa adanya.
  factory NewsItem.fromJson(
    Map<String, dynamic> json, {
    String? kodeSaham,
    List<String> kodeTag = const [],
  }) {
    final p = PembacaJson(tabel, json);
    return NewsItem(
      id: p.teks('id'),
      url: p.teks('url'),
      title: p.teks('title'),
      source: p.teksOpsional('source'),
      publishedAt: p.waktuOpsional('published_at'),
      sentiment: p.desimalOpsional('sentiment_score'),
      fetchedAt: p.waktuOpsional('fetched_at'),
      kodeSaham: kodeSaham,
      kodeTag: kodeTag,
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

  /// Menormalkan [tag] (kolom `ticker` di `news_ticker`): spasi di tepi
  /// dibuang, yang kosong dibuang, `IHSG` menjadi [kodeIhsgYahoo], tanpa
  /// duplikat, urut abjad.
  static List<String> kodeDariTag(Iterable<String> tag) {
    final hasil = <String>{
      for (final t in tag)
        if (t.trim().isNotEmpty) t.trim() == 'IHSG' ? kodeIhsgYahoo : t.trim(),
    }.toList()..sort();
    return hasil;
  }

  /// Memilih satu kode untuk tampilan dari [tag]. Kode saham didahulukan
  /// (urut abjad); berita yang hanya bertag `IHSG` menjadi [kodeIhsgYahoo]
  /// (tampil "IHSG", bukan kode saham); tanpa tag null. Kaitan lengkap ada di
  /// [kodeTag], jadi berita bertag saham dan IHSG tetap muncul di filter IHSG.
  static String? pilihKodeBerita(Iterable<String> tag) {
    final kode = kodeDariTag(tag);
    for (final k in kode) {
      if (k != kodeIhsgYahoo) return k;
    }
    return kode.isEmpty ? null : kodeIhsgYahoo;
  }

  /// Tabel berita.
  static const String tabel = 'news_item';

  /// Tabel kaitan berita dan kode (`news_id`, `ticker`, `match_method`).
  static const String tabelTicker = 'news_ticker';

  /// Kolom `news_item` untuk `select(...)`, satu per satu.
  static const String kolomSelect =
      'id, url, title, source, published_at, snippet, fetched_at, '
      'sentiment_label, sentiment_score, summary_ai, model, prompt_version';

  /// Kunci baris.
  final String id;

  /// Tautan (unik). Dibuka di browser pengguna, bukan dipanggil aplikasi.
  final String url;

  /// Judul.
  final String title;

  /// Nama penerbit (`news_item.source`). Dari kode news-ingest versi RSS
  /// (`SUMBER_RSS`, repo ML): `CNBC Indonesia`, `Bloomberg Technoz`,
  /// `IDX Channel`, `IDN Financials`, `Investor.id`. Nilai nyata yang sudah
  /// muncul (24 Nov 2026): `CNBC Indonesia`, `Bloomberg Technoz`,
  /// `IDN Financials`. Lihat [SumberBerita].
  final String? source;

  /// Waktu terbit.
  final DateTime? publishedAt;

  /// Skor sentimen (`sentiment_score`, -1 sampai 1); null = belum dinilai.
  final double? sentiment;

  /// Waktu diambil.
  final DateTime? fetchedAt;

  /// Satu kode untuk tampilan, dari `news_ticker.ticker` (lihat
  /// [pilihKodeBerita]); null bila berita tanpa tag.
  final String? kodeSaham;

  /// Semua kode berita ini dari `news_ticker` (ternormalkan, lihat
  /// [kodeDariTag]; IHSG = [kodeIhsgYahoo]). Satu berita bisa punya beberapa.
  final List<String> kodeTag;

  /// Apakah berita ini bertag [kode] (kode saham atau [kodeIhsgYahoo]).
  /// Memakai [kodeTag]; bila kosong, jatuh ke [kodeSaham].
  bool menyebut(String kode) =>
      kodeTag.isNotEmpty ? kodeTag.contains(kode) : kodeSaham == kode;

  /// Cuplikan (`snippet`).
  final String? cuplikan;

  /// Label sentimen (`sentiment_label`); null = belum dinilai.
  final SentimenLabel? label;

  /// Ringkasan AI (`summary_ai`).
  final String? ringkasanAi;

  /// Nama model penilai (`model`).
  final String? namaModel;

  /// Versi prompt (`prompt_version`).
  final String? versiPrompt;
}
