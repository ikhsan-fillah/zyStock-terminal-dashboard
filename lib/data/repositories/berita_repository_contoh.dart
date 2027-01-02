import '../../core/data_contoh/bar_contoh.dart';
import '../models/news_item.dart';
import 'berita_repository.dart';

/// Kode IHSG di data berita (berita pasar umum diberi kode IHSG, PUTUSAN).
const String kodeBeritaIhsg = '^JKSE';

/// Implementasi contoh [BeritaRepository]: berita deterministik tanpa
/// jaringan. SEMUA judul, cuplikan, dan ringkasan adalah karangan contoh
/// (tag "JUDUL CONTOH" di UI), bukan berita atau keluaran model sungguhan.
class BeritaRepositoryContoh implements BeritaRepository {
  /// Membuat repositori contoh.
  const BeritaRepositoryContoh();

  @override
  Future<List<NewsItem>> berita({String? kodeSaham, int batas = 50}) async {
    final semua = buat();
    final saring = kodeSaham == null
        ? semua
        : [
            for (final b in semua)
              if (b.menyebut(kodeSaham)) b,
          ];
    return saring.length > batas ? saring.sublist(0, batas) : saring;
  }

  /// Nama sumber contoh: lima penerbit RSS dan satu nama di luar daftar (mis.
  /// berita lama dari Google News) untuk menguji sumber tak dikenal.
  static const List<String> _sumberContoh = [
    'CNBC Indonesia',
    'Bloomberg Technoz',
    'IDX Channel',
    'IDN Financials',
    'Investor.id',
    'Kontan',
  ];

  static const List<String> _kode = [
    kodeBeritaIhsg,
    'BBCA',
    'BBRI',
    'CUAN',
    'DOOH',
    'MMIX',
    'TLKM',
    'ASII',
  ];

  static const List<String> _judulIhsg = [
    'IHSG dibuka menguat tipis di awal sesi (judul contoh)',
    'Bursa Asia bervariasi, IHSG cenderung mendatar (judul contoh)',
    'Investor menunggu data inflasi, IHSG ditutup terbatas (judul contoh)',
  ];

  static const List<String> _judulSaham = [
    'kinerja kuartalan melampaui perkiraan analis (judul contoh)',
    'umumkan rencana aksi korporasi pekan depan (judul contoh)',
    'tertekan aksi ambil untung di akhir pekan (judul contoh)',
    'manajemen paparkan target tahun berikutnya (judul contoh)',
    'volume transaksi meningkat di tengah sentimen pasar (judul contoh)',
  ];

  /// Berita contoh, terbaru dulu. Sebaran sentimen ▲ ▼ ◆ dan ? belum dinilai,
  /// sumber Google News dan CNBC, kode saham (termasuk IHSG dan tanpa kode),
  /// satu tautan bersekema tidak aman untuk menguji penolakan, dan satu hari
  /// bursa tanpa berita.
  static List<NewsItem> buat() {
    final acuan = tanggalAkhirContoh;
    final hasil = <NewsItem>[];
    var n = 0;
    // 21 hari kalender ke belakang dari tanggal akhir data contoh (lebih dari
    // cukup untuk 5 hari bursa; sisanya menguji filter periode).
    for (var hari = 0; hari < 21; hari++) {
      final tgl = acuan.subtract(Duration(days: hari));
      if (tgl.weekday >= DateTime.saturday) continue;
      // Satu hari bursa sengaja tanpa berita (kosong, bukan 0).
      if (hari == 6) continue;
      final jumlah = 1 + (seedDariKode('H$hari') % 4);
      for (var k = 0; k < jumlah; k++) {
        final seed = seedDariKode('B$hari-$k');
        // Berita pertama tiap hari berkode IHSG (pasar umum, PUTUSAN).
        final kodeIdx = k == 0 ? 0 : seed % (_kode.length + 1);
        // Indeks terakhir = berita tanpa kode (kolom saham "-").
        final String? kode = kodeIdx == _kode.length ? null : _kode[kodeIdx];
        final jam = 8 + (seed >> 3) % 9; // 08:00-16:59 WIB
        final menit = (seed >> 7) % 60;
        // Waktu terbit tersimpan UTC: WIB dikurangi 7 jam.
        final terbit = DateTime.utc(
          tgl.year,
          tgl.month,
          tgl.day,
          jam,
          menit,
        ).subtract(const Duration(hours: 7));
        final label = switch ((seed >> 11) % 8) {
          0 || 1 => SentimenLabel.positif,
          2 || 3 => SentimenLabel.negatif,
          4 || 5 => SentimenLabel.netral,
          _ => SentimenLabel.belumDinilai,
        };
        final judul = kode == kodeBeritaIhsg
            ? _judulIhsg[seed % _judulIhsg.length]
            : kode == null
            ? 'Pasar menanti data ekonomi pekan ini (judul contoh)'
            : '$kode ${_judulSaham[seed % _judulSaham.length]}';
        final dinilai = label != SentimenLabel.belumDinilai;
        final adaRingkasan = dinilai && (seed >> 9) % 2 == 0;
        n++;
        hasil.add(
          NewsItem(
            id: 'contoh-$n',
            // Tautan contoh bersekema aman; satu sengaja tidak aman (n == 5).
            url: n == 5
                ? 'javascript:contoh()'
                : 'https://contoh.invalid/berita/$n',
            title: judul,
            source: _sumberContoh[seed % _sumberContoh.length],
            publishedAt: terbit,
            fetchedAt: terbit.add(const Duration(minutes: 20)),
            kodeSaham: kode,
            cuplikan: (seed >> 5) % 3 != 0
                ? 'Cuplikan RSS contoh untuk berita $n. Bukan isi artikel '
                      'sungguhan.'
                : null,
            label: label,
            ringkasanAi: adaRingkasan
                ? 'Ringkasan contoh untuk berita $n (bukan keluaran model '
                      'sungguhan).'
                : null,
            namaModel: adaRingkasan ? 'model-contoh' : null,
            versiPrompt: adaRingkasan ? 'prompt-contoh-v0' : null,
          ),
        );
      }
    }
    hasil.sort((a, b) => b.publishedAt!.compareTo(a.publishedAt!));
    return hasil;
  }
}
