/// Model baris `public.kondisi_jenuh_harian` (baca-saja). Tanpa Flutter.
///
/// Tabelnya datang dari `025_kondisi_jenuh_harian.sql` (disetujui dan
/// diterapkan 25 Des 2026). Ambang di dalamnya tetap USULAN.
library;

import '../../core/pemindai/jenuh_bawah.dart';

/// Kondisi jenuh bawah satu saham pada bar terakhir, dihitung di server.
class KondisiJenuhHarian {
  /// Membuat baris.
  const KondisiJenuhHarian({
    required this.kode,
    required this.terhitung,
    this.tanggal,
    this.kondisi,
    this.mulai,
    this.umurBar,
    this.support,
    this.syaratBerbalik,
    this.nilaiRata20,
  });

  /// Kode saham.
  final String kode;

  /// Tanggal bar terakhir yang dihitung.
  final DateTime? tanggal;

  /// False = riwayat kurang atau ada lonjakan harga (JB2); ditulis "-".
  final bool terhitung;

  /// Kondisi; null = tidak ada kondisi (bila [terhitung]).
  final KondisiJenuh? kondisi;

  /// Tanggal Pantau terakhir, Berbalik, atau Batal.
  final DateTime? mulai;

  /// Banyak bar sejak [mulai]; 0 = bar terakhir.
  final int? umurBar;

  /// Support terkunci.
  final double? support;

  /// Tiga syarat berbalik; null bila server tidak mengisinya.
  final SyaratBerbalik? syaratBerbalik;

  /// Rata-rata tutup x volume (rupiah) 20 bar terakhir (JB8).
  final double? nilaiRata20;

  /// JB17. Hanya dipakai bila terhitung dan tanggalnya sama dengan tanggal
  /// saham itu di angka harian ([tanggalHarian]).
  bool berlakuPada(DateTime? tanggalHarian) {
    final a = tanggal;
    return terhitung &&
        a != null &&
        tanggalHarian != null &&
        a.year == tanggalHarian.year &&
        a.month == tanggalHarian.month &&
        a.day == tanggalHarian.day;
  }
}
