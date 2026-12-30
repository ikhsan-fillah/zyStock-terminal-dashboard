import '../models/watchlist_item.dart';

/// Hasil menambahkan saham ke watchlist.
enum HasilTulisWatchlist {
  /// Baris baru dibuat (`is_active = true`).
  ditambahkan,

  /// Baris lama yang tidak aktif diaktifkan lagi (tanpa insert baru).
  diaktifkanKembali,

  /// Kode sudah aktif; tidak ada yang diubah.
  sudahAktif,
}

/// Repositori watchlist milik pengguna. Menulis hanya empat hal (CLAUDE.md
/// aturan b): menambah baris, menonaktifkan baris, mengubah penanda B, dan
/// mengubah `pilihan`, semuanya milik sendiri. Tidak ada penghapusan sungguhan.
abstract interface class WatchlistRepository {
  /// Baris watchlist urut kode. Bawaan hanya yang aktif.
  Future<List<WatchlistItem>> baca({bool hanyaAktif = true});

  /// Menambahkan [kode] (4 huruf kapital, sudah divalidasi pemanggil). Bila
  /// barisnya ada tetapi tidak aktif, diaktifkan lagi. `user_id` TIDAK dikirim;
  /// database mengisinya dari `auth.uid()`.
  ///
  /// Melempar `WatchlistGalat` (pesan Indonesia) bila gagal.
  Future<HasilTulisWatchlist> tambah(String kode);

  /// Menonaktifkan [kode] (`is_active = false`), bukan menghapus baris, supaya
  /// riwayat utuh dan cron berhenti meng-ingest (disetujui Ikhsan).
  ///
  /// Melempar `WatchlistGalat` bila gagal atau kode tidak ada di watchlist
  /// aktif.
  Future<void> nonaktifkan(String kode);

  /// Mengubah penanda B (`broker_collect`) milik sendiri untuk [kode]. Ini
  /// satu-satunya UPDATE selain `is_active` (izin Ikhsan 22 Nov 2026). Batas
  /// [maksBrokerWatchlist] dicek pemanggil, bukan di sini.
  ///
  /// Melempar `WatchlistGalat` bila gagal atau [kode] tidak ada di watchlist.
  Future<void> ubahBroker(String kode, {required bool nilai});

  /// WL3. Mengubah `pilihan` (masuk atau keluar Watchlist) milik sendiri untuk
  /// [kode]. Data saham tetap diambil; penanda B tidak berubah.
  ///
  /// Melempar `WatchlistGalat` bila gagal atau [kode] tidak ada di watchlist
  /// aktif.
  Future<void> ubahPilihan(String kode, {required bool nilai});
}
