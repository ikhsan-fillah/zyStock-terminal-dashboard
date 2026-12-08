/// Logika murni halaman Berita: penyaringan, hitungan, status, format.
/// Tidak memakai Flutter, supaya mudah diuji.
library;

import '../../core/berita/hari_bursa.dart';
import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../data/models/news_item.dart';

/// Berapa hari bursa berita disimpan di database (cron `news-hapus-lama`).
/// Periode dan jendela panel tidak melebihi ini: berita lebih tua sudah tidak
/// ada, jadi periode yang lebih panjang hanya menyesatkan.
const int hariBursaSimpanBerita = 5;

/// Periode filter, dalam hari bursa (hari kerja, libur BEI belum dihitung).
enum PeriodeBerita {
  /// 1 hari bursa.
  h1(1, '1H'),

  /// 3 hari bursa.
  h3(3, '3H'),

  /// 5 hari bursa (seluruh masa simpan).
  h5(hariBursaSimpanBerita, '5H');

  const PeriodeBerita(this.hari, this.label);

  /// Jumlah hari bursa.
  final int hari;

  /// Teks tombol.
  final String label;
}

/// Filter sumber berita: lima penerbit RSS yang diambil news-ingest.
///
/// Pemetaan eksplisit dari nama persis di `news_item.source` (huruf besar dan
/// kecil serta spasi berlebih diabaikan), tidak menebak dari potongan kata.
/// Sumber di luar lima penerbit (mis. berita lama dari Google News yang
/// membawa nama media lain) tidak masuk kategori mana pun: hanya tampil pada
/// "Semua", dan namanya ditampilkan apa adanya.
enum SumberBerita {
  /// Semua sumber, termasuk yang tidak dikenal.
  semua('Semua', null),

  /// CNBC Indonesia.
  cnbc('CNBC Indonesia', 'cnbc indonesia'),

  /// Bloomberg Technoz.
  technoz('Bloomberg Technoz', 'bloomberg technoz'),

  /// IDX Channel.
  idxChannel('IDX Channel', 'idx channel'),

  /// IDN Financials.
  idnFinancials('IDN Financials', 'idn financials'),

  /// Investor.id.
  investorId('Investor.id', 'investor.id');

  const SumberBerita(this.label, this._kunci);

  /// Teks tombol.
  final String label;

  final String? _kunci;

  static String _normal(String? nama) =>
      (nama ?? '').trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  /// Penerbit yang cocok dengan [nama] di data, atau null bila tidak dikenal
  /// (tidak pernah [semua]).
  static SumberBerita? dariNama(String? nama) {
    final n = _normal(nama);
    for (final s in values) {
      if (s._kunci != null && s._kunci == n) return s;
    }
    return null;
  }

  /// Apakah [sumber] (nama sumber di data) cocok dengan filter ini. [semua]
  /// meloloskan apa pun, termasuk sumber tak dikenal dan kosong.
  bool cocok(String? sumber) => this == semua || dariNama(sumber) == this;
}

/// Jenis filter saham.
enum JenisFilterSaham {
  /// Semua berita.
  semua,

  /// Hanya berita berkode IHSG.
  ihsg,

  /// Satu kode (watchlist atau kode yang diminta lewat tautan).
  kode,

  /// Kode yang bukan IHSG dan bukan watchlist.
  kodeLain,
}

/// Filter saham dengan kodenya bila [jenis] adalah [JenisFilterSaham.kode].
class FilterSaham {
  /// Membuat filter saham.
  const FilterSaham(this.jenis, [this.kode]);

  /// Semua berita.
  static const FilterSaham semua = FilterSaham(JenisFilterSaham.semua);

  /// Hanya IHSG.
  static const FilterSaham ihsg = FilterSaham(JenisFilterSaham.ihsg);

  /// Kode di luar IHSG dan watchlist.
  static const FilterSaham kodeLain = FilterSaham(JenisFilterSaham.kodeLain);

  /// Filter untuk satu kode.
  const FilterSaham.untuk(String this.kode) : jenis = JenisFilterSaham.kode;

  /// Jenis filter.
  final JenisFilterSaham jenis;

  /// Kode (hanya untuk [JenisFilterSaham.kode]).
  final String? kode;

  @override
  bool operator ==(Object other) =>
      other is FilterSaham && other.jenis == jenis && other.kode == kode;

  @override
  int get hashCode => Object.hash(jenis, kode);
}

/// Filter halaman Berita.
class FilterBerita {
  /// Membuat filter.
  const FilterBerita({
    this.saham = FilterSaham.semua,
    this.sentimen,
    this.periode = PeriodeBerita.h5,
    this.sumber = SumberBerita.semua,
  });

  /// Filter saham.
  final FilterSaham saham;

  /// Label sentimen; null = semua.
  final SentimenLabel? sentimen;

  /// Periode.
  final PeriodeBerita periode;

  /// Sumber.
  final SumberBerita sumber;

  /// Salinan dengan sebagian nilai diganti. [sentimen] memakai pembungkus agar
  /// null (semua) bisa diatur.
  FilterBerita salin({
    FilterSaham? saham,
    ({SentimenLabel? nilai})? sentimen,
    PeriodeBerita? periode,
    SumberBerita? sumber,
  }) => FilterBerita(
    saham: saham ?? this.saham,
    sentimen: sentimen != null ? sentimen.nilai : this.sentimen,
    periode: periode ?? this.periode,
    sumber: sumber ?? this.sumber,
  );
}

/// Label efektif: berita tanpa label dianggap belum dinilai, bukan netral.
SentimenLabel labelEfektif(NewsItem b) => b.label ?? SentimenLabel.belumDinilai;

/// Teks kolom saham: "-" bila berita tidak menyebut kode, "IHSG" untuk
/// indeks.
String kodeTampil(NewsItem b) {
  final k = b.kodeSaham;
  if (k == null || k.trim().isEmpty) return teksKosong;
  return labelKode(k);
}

/// Tanggal WIB terbit berita (UTC tanpa jam), atau null bila waktu terbit
/// tidak ada.
DateTime? tanggalTerbit(NewsItem b) {
  final t = b.publishedAt;
  return t == null ? null : tanggalWib(t);
}

/// Hari pertama periode [hari] hari bursa yang berakhir pada [acuan].
DateTime awalPeriode(DateTime acuan, int hari) =>
    hariBursaTerakhir(acuan, hari).first;

/// Menyaring [semua] dengan [filter]. [watchlist] adalah kode watchlist
/// (untuk "Kode lain"). Berita tanpa waktu terbit tidak lolos filter periode.
/// Hasil mempertahankan urutan [semua].
List<NewsItem> saringBerita(
  List<NewsItem> semua,
  FilterBerita filter, {
  required DateTime acuan,
  Set<String> watchlist = const {},
}) {
  final awal = awalPeriode(acuan, filter.periode.hari);
  // Satu berita bisa punya beberapa tag (news_ticker): filter memakai semuanya,
  // bukan hanya kode tampilan. Tanpa kodeTag (data contoh) jatuh ke kodeSaham.
  bool saham(NewsItem b) {
    final tag = b.kodeTag.isNotEmpty ? b.kodeTag : [?b.kodeSaham];
    return switch (filter.saham.jenis) {
      JenisFilterSaham.semua => true,
      JenisFilterSaham.ihsg => tag.contains(kodeIhsgYahoo),
      JenisFilterSaham.kode =>
        filter.saham.kode != null && tag.contains(filter.saham.kode),
      JenisFilterSaham.kodeLain => tag.any(
        (k) => k != kodeIhsgYahoo && !watchlist.contains(k),
      ),
    };
  }

  return [
    for (final b in semua)
      if (saham(b) &&
          filter.sumber.cocok(b.source) &&
          (filter.sentimen == null || labelEfektif(b) == filter.sentimen))
        if (tanggalTerbit(b) case final t? when !t.isBefore(awal)) b,
  ];
}

/// Jumlah berita per label sentimen. Hanya hitungan, bukan skor.
class RingkasanSentimen {
  /// Membuat ringkasan.
  const RingkasanSentimen({
    required this.positif,
    required this.negatif,
    required this.netral,
    required this.belumDinilai,
  });

  /// Jumlah ▲ positif.
  final int positif;

  /// Jumlah ▼ negatif.
  final int negatif;

  /// Jumlah ◆ netral.
  final int netral;

  /// Jumlah ? belum dinilai.
  final int belumDinilai;

  /// Jumlah seluruh berita.
  int get total => positif + negatif + netral + belumDinilai;

  /// Ambang "sedikit": kurang dari 5 berita.
  static const int ambangSedikit = 5;

  /// Kosong bila tidak ada berita (bukan 0 sebagai angka sentimen).
  bool get kosong => total == 0;

  /// Tag SEDIKIT bila ada berita tetapi kurang dari [ambangSedikit].
  bool get sedikit => total > 0 && total < ambangSedikit;
}

/// Menghitung [RingkasanSentimen] dari [berita].
RingkasanSentimen hitungSentimen(Iterable<NewsItem> berita) {
  var p = 0, n = 0, t = 0, b = 0;
  for (final item in berita) {
    switch (labelEfektif(item)) {
      case SentimenLabel.positif:
        p++;
      case SentimenLabel.negatif:
        n++;
      case SentimenLabel.netral:
        t++;
      case SentimenLabel.belumDinilai:
        b++;
    }
  }
  return RingkasanSentimen(positif: p, negatif: n, netral: t, belumDinilai: b);
}

/// Jumlah berita pada satu hari bursa. [jumlah] null berarti tidak ada berita
/// (KOSONG), bukan 0 (PUTUSAN).
typedef HariBerita = ({DateTime tanggal, int? jumlah});

/// Jumlah berita per hari untuk [hari] hari bursa terakhir (urut naik).
/// Berita di akhir pekan tidak dihitung ke hari mana pun.
List<HariBerita> beritaPerHari(
  Iterable<NewsItem> berita,
  DateTime acuan, {
  int hari = hariBursaSimpanBerita,
}) {
  final tanggal = hariBursaTerakhir(acuan, hari);
  final hitung = <DateTime, int>{};
  for (final b in berita) {
    final t = tanggalTerbit(b);
    if (t != null) hitung[t] = (hitung[t] ?? 0) + 1;
  }
  return [for (final t in tanggal) (tanggal: t, jumlah: hitung[t])];
}

/// Status sumber berita.
///
/// - [dinyalakan] false: dimatikan (konstanta `beritaDinyalakan`, USULAN).
/// - menyala tanpa baris: kosong.
/// - ada baris: segar bila pengambilan terakhir (WIB) jatuh pada hari bursa
///   terakhir sebelum atau sama dengan [acuan]; selain itu basi. Tanpa waktu
///   pengambilan sama sekali, basi (tidak bisa dibuktikan segar).
FreshnessStatus statusBerita({
  required bool dinyalakan,
  required List<NewsItem> semua,
  required DateTime acuan,
}) {
  if (!dinyalakan) return FreshnessStatus.dimatikan;
  if (semua.isEmpty) return FreshnessStatus.kosong;
  final terakhir = waktuAmbilTerakhir(semua);
  if (terakhir == null) return FreshnessStatus.basi;
  final tertinggal = selisihHariBursa(tanggalWib(terakhir), acuan);
  return tertinggal <= 0 ? FreshnessStatus.segar : FreshnessStatus.basi;
}

/// Waktu pengambilan terbaru di [semua], atau null bila tidak ada.
DateTime? waktuAmbilTerakhir(Iterable<NewsItem> semua) {
  DateTime? hasil;
  for (final b in semua) {
    final t = b.fetchedAt;
    if (t != null && (hasil == null || t.isAfter(hasil))) hasil = t;
  }
  return hasil;
}

/// Waktu terbit untuk tabel: "17 Nov 14:05" (WIB), "-" bila tidak ada.
String formatTerbit(DateTime? waktu) {
  if (waktu == null) return teksKosong;
  final w = waktu.toUtc().add(const Duration(hours: 7));
  final jam = w.hour.toString().padLeft(2, '0');
  final menit = w.minute.toString().padLeft(2, '0');
  return '${w.day} ${namaBulanSingkat(w.month)} $jam:$menit';
}

/// Jam terbit WIB untuk kolom feed: "14:05", "-" bila tidak ada.
String jamTerbit(DateTime? waktu) {
  if (waktu == null) return teksKosong;
  final w = waktu.toUtc().add(const Duration(hours: 7));
  return '${w.hour.toString().padLeft(2, '0')}:'
      '${w.minute.toString().padLeft(2, '0')}';
}

/// Tanggal terbit WIB singkat untuk kolom feed: "17 Nov", "-" bila tidak ada.
String tanggalTerbitSingkat(DateTime? waktu) {
  if (waktu == null) return teksKosong;
  final w = waktu.toUtc().add(const Duration(hours: 7));
  return '${w.day} ${namaBulanSingkat(w.month)}';
}

/// Waktu terbit untuk pratinjau: "17 Nov 2026 · 18:39 WIB", "-" bila tidak ada.
String formatTerbitPratinjau(DateTime? waktu) {
  if (waktu == null) return teksKosong;
  return '${formatTanggal(tanggalWib(waktu))} · ${formatWib(waktu)}';
}

/// Membersihkan cuplikan RSS: membuang tag HTML, mengurai entitas umum, dan
/// merapikan spasi. RSS Google News mengirim cuplikan berupa HTML (tautan dan
/// font), yang tidak boleh tampil mentah. Hasil kosong menjadi null.
String? bersihkanCuplikan(String? mentah) {
  if (mentah == null) return null;
  var t = mentah.replaceAll(RegExp(r'<[^>]*>'), ' ');
  const entitas = {
    '&nbsp;': ' ',
    '&amp;': '&',
    '&lt;': '<',
    '&gt;': '>',
    '&quot;': '"',
    '&#39;': "'",
    '&apos;': "'",
  };
  entitas.forEach((k, v) => t = t.replaceAll(k, v));
  t = t.replaceAllMapped(RegExp(r'&#(\d+);'), (m) {
    final kode = int.tryParse(m[1]!);
    return kode == null || kode < 32 || kode > 0x10FFFF
        ? ' '
        : String.fromCharCode(kode);
  });
  t = t.replaceAll(RegExp(r'\s+'), ' ').trim();
  return t.isEmpty ? null : t;
}

/// Waktu terbit lengkap untuk pratinjau: "Sel 17 Nov 2026 · 14:05 WIB".
String formatTerbitLengkap(DateTime? waktu) {
  if (waktu == null) return teksKosong;
  return '${formatTanggalHari(tanggalWib(waktu))} · ${formatWib(waktu)}';
}

/// Berita untuk panel Utama/Detail: yang menyebut [kode], dalam 5 hari bursa
/// terakhir sebelum atau pada [acuan], terbaru dulu, paling banyak [batas].
List<NewsItem> beritaPanel(
  List<NewsItem> semua,
  String kode, {
  required DateTime acuan,
  int batas = 5,
}) {
  final awal = awalPeriode(acuan, hariBursaSimpanBerita);
  final hasil = [
    for (final b in semua)
      // CUAN: "cuan" huruf kecil adalah kata gaul, bukan saham (N7).
      if (b.menyebut(kode) &&
          (kode != 'CUAN' || judulMenyebutKode(b.title, kode)))
        if (tanggalTerbit(b) case final t? when !t.isBefore(awal)) b,
  ]..sort((a, b) => b.publishedAt!.compareTo(a.publishedAt!));
  return hasil.length > batas ? hasil.sublist(0, batas) : hasil;
}

/// Menguraikan parameter `saham` dari tautan `/berita?saham=KODE` menjadi
/// filter. Kosong atau tidak valid berarti semua. "IHSG" dan "^JKSE" menjadi
/// filter IHSG; selain itu harus 4 huruf kapital.
FilterSaham filterDariParameter(String? saham) {
  final s = saham?.trim().toUpperCase();
  if (s == null || s.isEmpty) return FilterSaham.semua;
  if (s == labelIhsg || s == kodeIhsgYahoo) return FilterSaham.ihsg;
  if (RegExp(r'^[A-Z]{4}$').hasMatch(s)) return FilterSaham.untuk(s);
  return FilterSaham.semua;
}

/// Harga tutup di sekitar tanggal berita. HANYA urutan waktu: bukan bukti
/// bahwa berita yang menggerakkan harga.
class HargaSekitarBerita {
  /// Membuat hasil.
  const HargaSekitarBerita({
    required this.tutup,
    required this.indeksBerita,
    required this.tanggalHariBursa,
    required this.perubahanHariBerita,
    required this.perubahanSesudah,
  });

  /// Tutup pada jendela di sekitar berita (urut naik).
  final List<double> tutup;

  /// Indeks hari bursa berita di [tutup].
  final int indeksBerita;

  /// Tanggal hari bursa yang dipakai (bar terakhir pada atau sebelum tanggal
  /// terbit; berbeda dari tanggal terbit bila berita terbit di akhir pekan).
  final DateTime tanggalHariBursa;

  /// Perubahan persen tutup hari berita terhadap hari sebelumnya, atau null.
  final double? perubahanHariBerita;

  /// Perubahan persen tutup [hariSesudah] hari bursa sesudahnya terhadap hari
  /// berita, atau null bila belum ada datanya.
  final double? perubahanSesudah;

  /// Jumlah hari bursa untuk baris "sesudah".
  static const int hariSesudah = 3;
}

/// Menyusun [HargaSekitarBerita] dari [bar] (urut naik) untuk berita yang
/// terbit pada [tanggalBerita] (WIB). Null bila tidak ada bar pada atau
/// sebelum tanggal itu. Bar tanpa tutup dilewati.
HargaSekitarBerita? hargaSekitarBerita(
  List<({DateTime tanggal, double? tutup})> bar,
  DateTime tanggalBerita, {
  int jendela = 5,
}) {
  final ada = [
    for (final b in bar)
      if (b.tutup != null && b.tutup!.isFinite)
        (tanggal: b.tanggal, tutup: b.tutup!),
  ];
  var i = -1;
  for (var k = 0; k < ada.length; k++) {
    if (ada[k].tanggal.isAfter(tanggalBerita)) break;
    i = k;
  }
  if (i < 0) return null;
  final awal = i - jendela < 0 ? 0 : i - jendela;
  final akhir = i + jendela >= ada.length ? ada.length - 1 : i + jendela;
  double? ubah(double a, double b) => b == 0 ? null : (a - b) / b * 100;
  final sesudah = i + HargaSekitarBerita.hariSesudah;
  return HargaSekitarBerita(
    tutup: [for (var k = awal; k <= akhir; k++) ada[k].tutup],
    indeksBerita: i - awal,
    tanggalHariBursa: ada[i].tanggal,
    perubahanHariBerita: i > 0 ? ubah(ada[i].tutup, ada[i - 1].tutup) : null,
    perubahanSesudah: sesudah < ada.length
        ? ubah(ada[sesudah].tutup, ada[i].tutup)
        : null,
  );
}

/// Jumlah berita per hari bursa untuk [hari] hari terakhir (N7), dengan
/// pembeda "0" dan "-" (aturan d):
/// - ada berita: jumlahnya;
/// - tidak ada berita dan hari itu tercatat DIAMBIL ([hariDiambil], dari log
///   pengambilan): 0, yaitu pengambilan berjalan tanpa hasil;
/// - tidak ada berita dan [hariDiambil] null atau tidak memuat hari itu: null
///   (ditulis "-"), karena tidak bisa dibedakan dari hari yang tidak diambil;
/// - hari di luar masa simpan ([hariBursaSimpanBerita] hari bursa): beritanya
///   sudah dihapus server, jadi tidak pernah 0.
///
/// Sumber log: `news_fetch_log` lewat `hariDiambilBeritaProvider` (satu
/// kode per panggilan).
List<HariBerita> beritaPerHariBedaNol(
  Iterable<NewsItem> berita,
  DateTime acuan, {
  int hari = hariBursaSimpanBerita,
  Set<DateTime>? hariDiambil,
  DateTime? mulaiNol,
}) {
  final dasar = beritaPerHari(berita, acuan, hari: hari);
  final awalSimpan = mulaiNol ?? awalPeriode(acuan, hariBursaSimpanBerita);
  return [
    for (final h in dasar)
      (
        tanggal: h.tanggal,
        jumlah:
            h.jumlah ??
            (!h.tanggal.isBefore(awalSimpan) &&
                    (hariDiambil?.contains(h.tanggal) ?? false)
                ? 0
                : null),
      ),
  ];
}

/// Tanggal paling awal yang boleh ditulis "0". Sebelum itu beritanya bisa sudah
/// dihapus server atau tidak ikut dimuat, jadi ditulis "-".
///
/// - Masa simpan dihitung dari [acuan] atau dari berita terbaru di [semua] bila
///   itu lebih baru (bar IHSG bisa tertinggal dari acuan server).
/// - [dihitung] (bawaan [semua]) adalah daftar yang dihitung per hari; bila
///   terpotong di [batas], hari tertuanya dan sebelumnya tidak lengkap.
DateTime mulaiNolBerita(
  List<NewsItem> semua,
  DateTime acuan, {
  required int batas,
  List<NewsItem>? dihitung,
}) {
  final terbaru = semua.isEmpty ? null : tanggalTerbit(semua.first);
  var mulai = awalPeriode(
    terbaru != null && terbaru.isAfter(acuan) ? terbaru : acuan,
    hariBursaSimpanBerita,
  );
  final daftar = dihitung ?? semua;
  if (daftar.length >= batas) {
    final sesudah = tanggalTerbit(daftar.last)?.add(const Duration(days: 1));
    if (sesudah != null && sesudah.isAfter(mulai)) mulai = sesudah;
  }
  return mulai;
}

/// Berita yang dinilai: bukan "belum dinilai".
int jumlahDinilai(RingkasanSentimen r) => r.total - r.belumDinilai;

/// Keterangan "n dari N dinilai". Tanpa berita: "-".
String teksDinilai(RingkasanSentimen r) =>
    r.kosong ? teksKosong : '${jumlahDinilai(r)} dari ${r.total} dinilai';

/// Nama perusahaan untuk pencocokan judul, hanya untuk kode yang kodenya sendiri
/// kata biasa. CUAN: "Petrindo Jaya Kreasi Tbk." (sumber: berkas sektor IDX-IC,
/// PR #4; nama pada berkas itu terpotong 30 karakter di beberapa baris, jadi
/// daftar ini TIDAK diperluas dari berkas itu untuk kode lain).
const Map<String, String> namaPerusahaanPencocokan = {
  'CUAN': 'Petrindo Jaya Kreasi Tbk.',
};

/// Pola nama perusahaan tanpa akhiran "Tbk." (judul jarang memuatnya), huruf
/// besar atau kecil sama, spasi berapa pun, dan batas kata di kedua sisi.
RegExp _polaNama(String nama) {
  final inti = nama
      .replaceAll(RegExp(r'\s*Tbk\.?\s*$', caseSensitive: false), '')
      .trim();
  final bagian = inti.split(RegExp(r'\s+')).map(RegExp.escape).join(r'\s+');
  return RegExp('(?<![A-Za-z0-9])$bagian(?![A-Za-z0-9])', caseSensitive: false);
}

/// Apakah [judul] benar-benar menyebut saham [kode]. Cocok bila kode ada
/// sebagai kata utuh HURUF BESAR (jadi kata gaul "cuan" huruf kecil tidak
/// dihitung dan "CUANTUM" bukan CUAN), atau bila judul menyebut nama
/// perusahaannya ([namaPerusahaanPencocokan]).
bool judulMenyebutKode(String judul, String kode) {
  final adaKode = RegExp(
    '(?<![A-Za-z0-9])${RegExp.escape(kode)}(?![A-Za-z0-9])',
  ).hasMatch(judul);
  if (adaKode) return true;
  final nama = namaPerusahaanPencocokan[kode];
  return nama != null && _polaNama(nama).hasMatch(judul);
}
