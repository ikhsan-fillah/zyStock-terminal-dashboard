/// Status sentuhan sebuah analisa swing terhadap harga akhir hari: kolom
/// `status` di tabel `swing_status` (USULAN, `docs/swing/`). Dihitung di
/// database; aplikasi hanya menampilkannya.
library;

/// Status sentuhan.
///
/// PERLU KEPUTUSAN (aturan e): ini enum KEDUA selain
/// `FreshnessStatus` (`segar`, `sebagian`, `basi`, `kosong`, `dimatikan`).
/// Ikhsan belum memutuskan apakah digabung; sampai itu dibuat terpisah karena
/// artinya status sentuhan, bukan status data.
enum StatusSentuh {
  /// Harga belum masuk zona entry.
  menungguEntry('menunggu_entry', 'MENUNGGU', 'Menunggu entry', false),

  /// Zona entry tersentuh.
  entryTersentuh('entry_tersentuh', 'ENTRY', 'Entry tersentuh', false),

  /// TP1 tersentuh.
  tp1Tersentuh('tp1_tersentuh', 'TP1', 'TP1 tersentuh', true),

  /// TP2 tersentuh.
  tp2Tersentuh('tp2_tersentuh', 'TP2', 'TP2 tersentuh', true),

  /// SL tersentuh.
  slTersentuh('sl_tersentuh', 'SL', 'SL tersentuh', true),

  /// TP tersentuh sebelum zona entry (keputusan Ikhsan 3 Des 2026: setup yang
  /// terlewat, bukan TP tercapai).
  terlewat('terlewat', 'TERLEWAT', 'Terlewat', true),

  /// SL tersentuh atau penutupan di bawah `level_batal` sebelum masuk zona
  /// entry.
  batalSebelumEntry(
    'batal_sebelum_entry',
    'BATAL',
    'Batal sebelum entry',
    true,
  ),

  /// SL dan target tersentuh di hari yang sama; urutan tidak diketahui.
  ambigu('ambigu', 'AMBIGU', 'Ambigu', true),

  /// Zona entry tidak tersentuh dalam 10 bar bursa.
  kedaluwarsa('kedaluwarsa', 'KEDALUWARSA', 'Kedaluwarsa', true),

  /// Teks database null atau tidak dikenal. Tampil "-", tidak pernah sebagai
  /// status lain.
  tidakDikenal(null, '-', 'Status tidak dikenal', false);

  const StatusSentuh(
    this.teksDb,
    this.tag,
    this.nama,
    this.menuntutKeputusan,
  );

  /// Teks di database; null untuk [tidakDikenal].
  final String? teksDb;

  /// Teks tag yang terlihat (aturan f: bukan hanya warna).
  final String tag;

  /// Nama lengkap untuk pembaca layar dan keterangan ("TP1 tersentuh").
  final String nama;

  /// Apakah status ini menuntut keputusan Ikhsan (banner kuning dan masuk
  /// antrean). Benar untuk semua kecuali [menungguEntry] dan [entryTersentuh].
  /// [tidakDikenal] tidak menuntut apa pun karena artinya tidak diketahui.
  final bool menuntutKeputusan;

  /// Memetakan teks database. Null atau teks tak dikenal menjadi
  /// [tidakDikenal] dan dicatat di [CatatanStatusTakDikenal]; tidak melempar
  /// dan tidak menebak.
  static StatusSentuh dariTeks(String? teks) {
    final bersih = teks?.trim();
    for (final s in StatusSentuh.values) {
      if (s.teksDb != null && s.teksDb == bersih) return s;
    }
    CatatanStatusTakDikenal.catat(teks);
    return StatusSentuh.tidakDikenal;
  }
}

/// Catatan teks `swing_status.status` yang tidak dikenal, di memori saja.
///
/// Kebijakan repo (P4, `test/kebijakan/tanpa_log_rahasia_test.dart`) melarang
/// print, debugPrint, dan paket logging di `lib/`, dan `lib/core` murni Dart,
/// jadi catatan ini tidak ditulis ke log mana pun. Isinya hanya bisa dibaca
/// lewat [daftar] (mis. panel diagnostik nanti). Dibatasi [batas] entri; yang
/// tertua dibuang.
class CatatanStatusTakDikenal {
  const CatatanStatusTakDikenal._();

  /// Jumlah entri maksimum.
  static const int batas = 50;

  static final List<String> _isi = <String>[];

  /// Teks tak dikenal yang pernah dibaca; null ditulis "(null)".
  static List<String> get daftar => List.unmodifiable(_isi);

  /// Mencatat [teks] (null berarti kolom `status` kosong).
  static void catat(String? teks) {
    _isi.add(teks == null ? '(null)' : '"$teks"');
    if (_isi.length > batas) _isi.removeAt(0);
  }

  /// Mengosongkan catatan (untuk uji).
  static void kosongkan() => _isi.clear();
}
