import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/idx/kode_saham.dart';
import '../models/news_item.dart';
import '../supabase/ambil_berhalaman.dart';
import 'berita_repository.dart';

/// Implementasi live [BeritaRepository]: membaca `news_item` dan
/// `news_ticker` (skema baru, dicek SELECT baca-saja 22 Nov 2026). Hanya
/// membaca. `market_news` lama kosong dan tidak dibaca lagi.
class BeritaRepositoryLive implements BeritaRepository {
  /// Membuat repositori dari [klien] yang sudah diinisialisasi.
  const BeritaRepositoryLive(this._klien);

  final SupabaseClient _klien;

  /// Menyusun berita dari baris `news_item` [item] dan `news_ticker` [tag].
  /// Dipisah dari klien supaya bisa diuji.
  static List<NewsItem> susun(
    List<Map<String, dynamic>> item,
    List<Map<String, dynamic>> tag,
  ) {
    final perBerita = <String, List<String>>{};
    for (final t in tag) {
      final id = t['news_id']?.toString();
      final kode = t['ticker'];
      if (id == null || kode is! String) continue;
      perBerita.putIfAbsent(id, () => []).add(kode);
    }
    return [
      for (final b in item)
        NewsItem.dariNewsItem(
          b,
          kodeSaham: NewsItem.pilihKodeBerita(
            perBerita[b['id']?.toString()] ?? const [],
          ),
        ),
    ];
  }

  /// Ukuran potongan daftar id pada filter `in` (menjaga URL tetap pendek).
  static const int ukuranPotongan = 100;

  List<List<Object>> _potong(List<Object> id) => [
    for (var i = 0; i < id.length; i += ukuranPotongan)
      id.sublist(
        i,
        i + ukuranPotongan > id.length ? id.length : i + ukuranPotongan,
      ),
  ];

  @override
  Future<List<NewsItem>> berita({String? kodeSaham, int batas = 50}) async {
    final item = <Map<String, dynamic>>[];
    if (kodeSaham == null) {
      item.addAll(
        await ambilBerhalaman(
          (dari, sampai) => _klien
              .from(NewsItem.tabelNewsItem)
              .select(NewsItem.kolomSelectNewsItem)
              // Eksplisit: arah urutan bawaan berbeda antar versi paket. `id`
              // sebagai pemutus seri agar urutan deterministik.
              .order('published_at', ascending: false)
              .order('id', ascending: false)
              .range(dari, sampai),
          maksBaris: batas,
        ),
      );
    } else {
      final tag = kodeSaham == kodeIhsgYahoo ? 'IHSG' : kodeSaham;
      final baris = await ambilBerhalaman(
        (dari, sampai) => _klien
            .from(NewsItem.tabelNewsTicker)
            .select('news_id')
            .eq('ticker', tag)
            .order('news_id', ascending: false)
            .range(dari, sampai),
        maksBaris: 2000,
      );
      final ids = <Object>[
        for (final b in baris)
          if (b['news_id'] case final Object id) id,
      ];
      for (final potong in _potong(ids)) {
        item.addAll(
          await _klien
              .from(NewsItem.tabelNewsItem)
              .select(NewsItem.kolomSelectNewsItem)
              .inFilter('id', potong),
        );
      }
      item.sort((a, b) {
        final c = '${b['published_at']}'.compareTo('${a['published_at']}');
        return c != 0 ? c : '${b['id']}'.compareTo('${a['id']}');
      });
      if (item.length > batas) item.removeRange(batas, item.length);
    }
    if (item.isEmpty) return const [];
    final tag = <Map<String, dynamic>>[];
    for (final potong in _potong([
      for (final b in item)
        if (b['id'] case final Object id) id,
    ])) {
      tag.addAll(
        await _klien
            .from(NewsItem.tabelNewsTicker)
            .select('news_id, ticker')
            .inFilter('news_id', potong),
      );
    }
    return susun(item, tag);
  }
}
