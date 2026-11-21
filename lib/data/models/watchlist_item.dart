import 'json_helper.dart';

/// Satu baris `watchlist` milik pengguna. `user_id` tidak dibaca.
///
/// IHSG (`^JKSE`) hanya ada di aplikasi dan tidak masuk tabel ini. Tabel ini
/// belum punya kolom penanda broker; kolom `broker_collect` diminta di
/// `docs/permintaan-skema.md` (B5, Q3 disetujui Ikhsan).
class WatchlistItem {
  /// Membuat item.
  const WatchlistItem({
    required this.id,
    required this.ticker,
    this.isActive,
    this.note,
    this.createdAt,
    this.brokerCollect,
  });

  /// Membaca baris `watchlist`. Wajib: `id`, `ticker`.
  factory WatchlistItem.fromJson(Map<String, dynamic> json) {
    final p = PembacaJson(tabel, json);
    return WatchlistItem(
      id: p.teks('id'),
      ticker: p.teks('ticker'),
      isActive: p.boolOpsional('is_active'),
      note: p.teksOpsional('note'),
      createdAt: p.waktuOpsional('created_at'),
      brokerCollect: p.boolOpsional('broker_collect'),
    );
  }

  /// Nama tabel.
  static const String tabel = 'watchlist';

  /// Kolom untuk `select(...)` (tanpa `user_id`). Sengaja TANPA
  /// `broker_collect`: memilih kolom yang belum ada membuat seluruh permintaan
  /// gagal. Tambahkan setelah kolomnya dibuat di database.
  static const String kolomSelect = 'id, ticker, is_active, note, created_at';

  /// Kunci baris. Tipe kolom di database tidak tercatat di kontrak (PERLU
  /// DICEK), jadi dibaca sebagai teks.
  final String id;

  /// Kode saham (huruf besar).
  final String ticker;

  /// Aktif atau tidak. Null dianggap tidak aktif oleh [aktif].
  final bool? isActive;

  /// Catatan pengguna.
  final String? note;

  /// Waktu dibuat.
  final DateTime? createdAt;

  /// Penanda ikut koleksi broker. Null = kolom tidak ada di baris yang dibaca
  /// (keadaan sekarang), BUKAN "tidak ikut".
  final bool? brokerCollect;

  /// Apakah item aktif (`is_active == true`).
  bool get aktif => isActive == true;
}
