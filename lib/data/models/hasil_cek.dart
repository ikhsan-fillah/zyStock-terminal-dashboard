/// Hasil smoke test "Cek koneksi" (rute debug /cek). Kolom yang dibaca
/// mengikuti Lampiran B.1 sampai B.3 di docs/fase1/prompt-fase1-build.md.
library;

/// Hasil satu langkah cek: berhasil membawa [nilai], gagal membawa pesan.
sealed class LangkahCek<T> {
  const LangkahCek();
}

/// Langkah berhasil. [jumlahBaris] adalah jumlah baris yang dibaca.
final class CekBerhasil<T> extends LangkahCek<T> {
  /// Membuat hasil berhasil.
  const CekBerhasil(this.nilai, {required this.jumlahBaris});

  /// Hasil langkah.
  final T nilai;

  /// Jumlah baris yang dibaca langkah ini.
  final int jumlahBaris;
}

/// Langkah gagal dengan [pesan] singkat (tanpa kunci atau token).
final class CekGagal<T> extends LangkahCek<T> {
  /// Membuat hasil gagal.
  const CekGagal(this.pesan);

  /// Pesan galat.
  final String pesan;
}

/// Ringkasan bar IHSG (`^JKSE`) di `price_history`.
class RingkasanBarIhsg {
  /// Membuat ringkasan.
  const RingkasanBarIhsg({required this.jumlahBar, this.tanggalTerakhir});

  /// Jumlah bar.
  final int jumlahBar;

  /// `trade_date` terbaru, null bila tidak ada bar.
  final DateTime? tanggalTerakhir;
}

/// Satu baris `v_price_freshness`. Nilai kosong dibiarkan null (bukan 0).
class RingkasanFreshness {
  /// Membuat ringkasan.
  const RingkasanFreshness({
    required this.ticker,
    this.status,
    this.isMacro,
    this.lastDate,
    this.refDate,
    this.lagDays,
    this.nBars,
  });

  /// Kolom `ticker`.
  final String ticker;

  /// Kolom `status` (`segar` | `terlambat` | `basi`).
  final String? status;

  /// Kolom `is_macro`.
  final bool? isMacro;

  /// Kolom `last_date`.
  final DateTime? lastDate;

  /// Kolom `ref_date`.
  final DateTime? refDate;

  /// Kolom `lag_days`.
  final int? lagDays;

  /// Kolom `n_bars`.
  final int? nBars;
}

/// Satu baris `watchlist` milik pengguna (tanpa `user_id`).
class RingkasanWatchlist {
  /// Membuat ringkasan.
  const RingkasanWatchlist({required this.ticker, this.isActive});

  /// Kolom `ticker`.
  final String ticker;

  /// Kolom `is_active`.
  final bool? isActive;
}

/// Gabungan tiga langkah cek. Nilai langkah null berarti tidak ada baris.
class HasilCek {
  /// Membuat hasil cek.
  const HasilCek({
    required this.barIhsg,
    required this.freshness,
    required this.watchlist,
  });

  /// a. jumlah bar dan tanggal terakhir `^JKSE`.
  final LangkahCek<RingkasanBarIhsg> barIhsg;

  /// b. satu baris `v_price_freshness`.
  final LangkahCek<RingkasanFreshness?> freshness;

  /// c. satu baris `watchlist` milik pengguna.
  final LangkahCek<RingkasanWatchlist?> watchlist;
}
