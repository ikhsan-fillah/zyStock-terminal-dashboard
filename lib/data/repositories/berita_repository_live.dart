import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/news_item.dart';
import '../supabase/ambil_berhalaman.dart';
import 'berita_repository.dart';

/// Implementasi live [BeritaRepository]: membaca `market_news` hanya dengan
/// kolom yang ADA (Lampiran B.7), satu per satu.
///
/// Kolom kode saham, cuplikan, label sentimen, ringkasan AI, nama model, dan
/// versi prompt tidak ada di tabel (Q8, permintaan-skema B3), jadi semuanya
/// null: berita tampil dengan kode "-" dan tag "? belum dinilai". Kolom
/// `sentiment` numerik TIDAK dikonversi menjadi label karena aturan
/// konversinya belum terdokumentasi.
///
/// Pengambilan berita dimatikan sejak `market-ml` v7; lapisan provider
/// (`beritaDinyalakan`) tidak memanggil kelas ini selama masih dimatikan.
class BeritaRepositoryLive implements BeritaRepository {
  /// Membuat repositori dari [klien] yang sudah diinisialisasi.
  const BeritaRepositoryLive(this._klien);

  final SupabaseClient _klien;

  /// Memuat berita lewat [ambil] (berhalaman). Dipisah dari klien supaya bisa
  /// diuji dengan server tiruan.
  static Future<List<NewsItem>> muat(
    Future<List<Map<String, dynamic>>> Function(int dari, int sampai) ambil, {
    required int batas,
  }) async {
    final baris = await ambilBerhalaman(ambil, maksBaris: batas);
    return [for (final b in baris) NewsItem.fromJson(b)];
  }

  @override
  Future<List<NewsItem>> berita({String? kodeSaham, int batas = 50}) async {
    // Tanpa kolom kode saham, penyaringan per saham tidak mungkin (Q8): tidak
    // ada berita yang bisa dikaitkan ke kode, jadi hasilnya kosong.
    if (kodeSaham != null) return const [];
    return muat(
      (dari, sampai) => _klien
          .from(NewsItem.tabel)
          .select(NewsItem.kolomSelect)
          // Eksplisit: arah urutan bawaan berbeda antar versi paket. `id`
          // sebagai pemutus seri agar urutan deterministik.
          .order('published_at', ascending: false)
          .order('id', ascending: false)
          .range(dari, sampai),
      batas: batas,
    );
  }
}
