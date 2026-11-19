import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/watchlist_item.dart';
import '../supabase/ambil_berhalaman.dart';
import 'watchlist_repository.dart';

/// Implementasi live [WatchlistRepository]. Baru membaca (`select`); menulis
/// ditambahkan di P7 pada berkas `watchlist_*` ini saja.
class WatchlistRepositoryLive implements WatchlistRepository {
  /// Membuat repositori dari [klien] yang sudah diinisialisasi.
  const WatchlistRepositoryLive(this._klien);

  final SupabaseClient _klien;

  /// Membaca semua baris lewat [ambil] (berhalaman) dan memetakannya.
  static Future<List<WatchlistItem>> muat(
    Future<List<Map<String, dynamic>>> Function(int dari, int sampai) ambil,
  ) async {
    final baris = await ambilBerhalaman(ambil);
    return [for (final b in baris) WatchlistItem.fromJson(b)];
  }

  @override
  Future<List<WatchlistItem>> baca({bool hanyaAktif = true}) => muat(
        (dari, sampai) {
          final dasar = _klien.from(WatchlistItem.tabel).select(WatchlistItem.kolomSelect);
          final saring = hanyaAktif ? dasar.eq('is_active', true) : dasar;
          // Urutan unik (ticker lalu id) supaya halaman tidak tumpang tindih.
          return saring
              .order('ticker', ascending: true)
              .order('id', ascending: true)
              .range(dari, sampai);
        },
      );
}
