import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/news_item.dart';

/// Penanda ringan perubahan berita untuk pembaruan otomatis: satu baris
/// `fetched_at` terbaru dari `news_item`. Hanya membaca. Dipakai selama tabel
/// berita belum terdaftar di Supabase Realtime.
class PenandaBeritaRepository {
  /// Membuat repositori dari [klien] yang sudah diinisialisasi.
  const PenandaBeritaRepository(this._klien);

  final SupabaseClient _klien;

  /// Teks penanda (waktu ambil terbaru); kosong bila tabel tanpa baris.
  Future<String> terbaru() async {
    final baris = await _klien
        .from(NewsItem.tabelNewsItem)
        .select('fetched_at')
        .order('fetched_at', ascending: false)
        .limit(1);
    return baris.isEmpty ? '' : '${baris.first['fetched_at']}';
  }
}
