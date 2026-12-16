/// Penentuan tanggal acuan analisa swing versi B (G1, G2). Murni Dart.
///
/// Tanggal acuan = tanggal BAR TERAKHIR saham itu (G1/G15; USULAN jawaban
/// bawaan laporan-b0 nomor 1). Tanggal ini dipakai sebagai `tanggal` baris
/// yang disimpan, bukan tanggal hari ini.
///
/// "Basi" memakai fungsi kesegaran yang sudah ada: pemanggil memberi
/// `sekarang` dan `ref_date` server (bila ada), lalu acuan hari bursa dihitung
/// oleh [acuanHariBursa] dan selisihnya oleh [selisihHariBursa] yang sudah
/// ada. Akibatnya:
/// - akhir pekan dan libur BEI (kalender 2026-2027) tidak membuat data basi;
/// - bar hari ini yang sudah ada sebelum 20.00 WIB boleh dipakai (bar lebih
///   baru dari acuan tidak pernah basi; USULAN jawaban bawaan nomor 14);
/// - libur dadakan yang belum ada di kalender tertangkap lewat `ref_date`,
///   tetapi hanya sampai [toleransiRefDateHariBursa]: `ref_date` yang
///   tertinggal lebih jauh berarti pipeline harga berhenti, jadi basi.
library;

import '../../berita/hari_bursa.dart';
import '../../status/sumber_status.dart';
import 'penyebab_gagal.dart';

/// Jumlah bar minimum (G2): MA50 butuh 50 bar, ditambah ruang untuk MA20
/// lima bar sebelumnya dan deret 15 bar. Di bawah ini ditolak, indikator
/// tidak diisi angka pengganti (aturan d).
const int minimumBarAnalisaB = 60;

/// Berapa hari bursa `ref_date` boleh tertinggal dari [hariBursaSeharusnya]
/// dan masih dipercaya (G1). Satu hari menampung libur dadakan yang belum ada
/// di kalender; lebih dari itu dianggap pipeline berhenti.
///
/// USULAN, belum disetujui Ikhsan (PERLU DICEK). Akibat angka 1: pipeline yang
/// terlewat tepat satu hari masih lolos, dan libur dadakan dua hari berturut
/// ditolak basi sampai data baru masuk. Nilai 0 sama ketatnya dengan
/// `statusHarga`.
const int toleransiRefDateHariBursa = 1;

/// Alasan penolakan sebelum Claude dipanggil.
enum AlasanTolakAcuan {
  /// Tidak ada bar sama sekali.
  tanpaBar,

  /// Bar kurang dari [minimumBarAnalisaB] (G2).
  barKurang,

  /// Bar terakhir tertinggal dari hari bursa yang seharusnya sudah ada (G1).
  basi,
}

/// Hasil [tentukanTanggalAcuan].
sealed class HasilTanggalAcuan {
  const HasilTanggalAcuan();
}

/// Data layak dipakai.
final class TanggalAcuanSiap extends HasilTanggalAcuan {
  /// Membuat hasil siap.
  const TanggalAcuanSiap({required this.tanggal, required this.jumlahBar});

  /// Tanggal bar terakhir (tanggal UTC tanpa jam).
  final DateTime tanggal;

  /// Jumlah bar (tanggal berbeda).
  final int jumlahBar;

  @override
  String toString() => 'TanggalAcuanSiap($tanggal, $jumlahBar bar)';
}

/// Data ditolak.
final class TanggalAcuanDitolak extends HasilTanggalAcuan {
  /// Membuat hasil ditolak.
  const TanggalAcuanDitolak({
    required this.alasan,
    required this.jumlahBar,
    this.tanggalBarTerakhir,
    this.tertinggalHariBursa = 0,
    required this.rincian,
  });

  /// Alasan penolakan.
  final AlasanTolakAcuan alasan;

  /// Jumlah bar yang ada.
  final int jumlahBar;

  /// Tanggal bar terakhir; null bila tidak ada bar.
  final DateTime? tanggalBarTerakhir;

  /// Berapa hari bursa data tertinggal (hanya bermakna untuk basi).
  final int tertinggalHariBursa;

  /// Kalimat untuk log atau rincian, Indonesia.
  final String rincian;

  /// Penyebab yang ditampilkan. Basi dipetakan ke [PenyebabGagal.basi]; bar
  /// tidak ada atau kurang (G2) dipetakan ke [PenyebabGagal.periksa]. Pemetaan
  /// G2 itu USULAN (G2 hanya menulis "tolak", dan tujuh penyebab artboard 3d
  /// tidak punya "data kurang"). PERLU DICEK.
  PenyebabGagal get penyebab => alasan == AlasanTolakAcuan.basi
      ? PenyebabGagal.basi
      : PenyebabGagal.periksa;

  @override
  String toString() => 'TanggalAcuanDitolak($alasan, $rincian)';
}

/// Menentukan tanggal acuan dari tanggal-tanggal bar saham itu.
///
/// - [tanggalBar]: tanggal semua bar `price_history` saham itu (urutan bebas,
///   jam diabaikan, tanggal sama dihitung sekali).
/// - [sekarang]: instan sekarang (dipakai [hariBursaSeharusnya] bila
///   [refDate] tidak ada atau tidak terpercaya).
/// - [refDate]: `ref_date` baris kesegaran dari server, bila diketahui.
/// - [refTerpercaya]: lihat [refDateTerpercaya] di `sumber_status.dart`.
///
/// Urutan: tanpa bar, bar kurang (G2), lalu basi (G1).
HasilTanggalAcuan tentukanTanggalAcuan({
  required Iterable<DateTime> tanggalBar,
  required DateTime sekarang,
  DateTime? refDate,
  bool refTerpercaya = true,
  int minimumBar = minimumBarAnalisaB,
}) {
  // G1, G2.
  final unik = <DateTime>{
    for (final t in tanggalBar) DateTime.utc(t.year, t.month, t.day),
  };
  if (unik.isEmpty) {
    return const TanggalAcuanDitolak(
      alasan: AlasanTolakAcuan.tanpaBar,
      jumlahBar: 0,
      rincian: 'Tidak ada bar harga untuk saham ini.',
    );
  }
  final terakhir = unik.reduce((a, b) => a.isAfter(b) ? a : b);
  if (unik.length < minimumBar) {
    return TanggalAcuanDitolak(
      alasan: AlasanTolakAcuan.barKurang,
      jumlahBar: unik.length,
      tanggalBarTerakhir: terakhir,
      rincian:
          'Bar harga ${unik.length}, kurang dari $minimumBar '
          '(MA50 butuh 50 bar).',
    );
  }
  // G1, USULAN: ref_date sendiri diperiksa terhadap jam. Tanpa ini pipeline
  // yang berhenti membuat bar lama = ref_date lama tampak segar.
  var acuan = acuanHariBursa(sekarang, refDate, terpercaya: refTerpercaya);
  final seharusnya = hariBursaSeharusnya(sekarang);
  if (selisihHariBursa(acuan, seharusnya) > toleransiRefDateHariBursa) {
    acuan = seharusnya;
  }
  final tertinggal = selisihHariBursa(terakhir, acuan);
  if (tertinggal > 0) {
    return TanggalAcuanDitolak(
      alasan: AlasanTolakAcuan.basi,
      jumlahBar: unik.length,
      tanggalBarTerakhir: terakhir,
      tertinggalHariBursa: tertinggal,
      rincian:
          'Bar terakhir tertinggal $tertinggal hari bursa dari '
          '${_iso(acuan)}.',
    );
  }
  return TanggalAcuanSiap(tanggal: terakhir, jumlahBar: unik.length);
}

String _iso(DateTime t) =>
    '${t.year.toString().padLeft(4, '0')}-'
    '${t.month.toString().padLeft(2, '0')}-'
    '${t.day.toString().padLeft(2, '0')}';
