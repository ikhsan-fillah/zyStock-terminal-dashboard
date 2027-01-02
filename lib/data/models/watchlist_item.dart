import 'json_helper.dart';

/// Satu baris `watchlist` milik pengguna. `user_id` tidak dibaca.
///
/// IHSG (`^JKSE`) hanya ada di aplikasi dan tidak masuk tabel ini. Kolom
/// penanda broker `broker_collect` sudah ada di database (Q3, 22 Nov 2026).
class WatchlistItem {
  /// Membuat item.
  const WatchlistItem({
    required this.id,
    required this.ticker,
    this.isActive,
    this.note,
    this.createdAt,
    this.brokerCollect,
    this.pilihan,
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
      pilihan: p.boolOpsional('pilihan'),
    );
  }

  /// Nama tabel.
  static const String tabel = 'watchlist';

  /// Kolom untuk `select(...)` (tanpa `user_id`).
  static const String kolomSelect = '$kolomSelectLama, pilihan';

  /// WL2. Kolom sebelum SQL 028, dipakai bila database belum mengenal `pilihan`.
  static const String kolomSelectLama =
      'id, ticker, is_active, note, created_at, broker_collect';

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

  /// WL1. Saham pilihan sendiri (Watchlist). Null = kolom belum ada di
  /// database (WL2), BUKAN "tidak dipilih".
  final bool? pilihan;

  /// Apakah item aktif (`is_active == true`).
  bool get aktif => isActive == true;

  /// Salinan dengan sebagian nilai diganti; yang null dipertahankan.
  WatchlistItem salin({bool? isActive, bool? brokerCollect, bool? pilihan}) =>
      WatchlistItem(
        id: id,
        ticker: ticker,
        isActive: isActive ?? this.isActive,
        note: note,
        createdAt: createdAt,
        brokerCollect: brokerCollect ?? this.brokerCollect,
        pilihan: pilihan ?? this.pilihan,
      );
}
