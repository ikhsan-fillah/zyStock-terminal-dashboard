import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/json_helper.dart';
import '../models/news_item.dart';
import '../supabase/ambil_berhalaman.dart';
import 'berita_repository.dart';

/// Implementasi live [BeritaRepository] (Fase 2): `select` pada `news_item`
/// (dengan embed `news_ticker`) dan `news_fetch_log`. Label sentimen hanya
/// tampil bila server menilainya (model, versi prompt, dan waktu nilai
/// tersimpan); berita belum dinilai tampil "? belum dinilai".
class BeritaRepositoryLive implements BeritaRepository {
  /// Membuat repositori dari [klien] yang sudah diinisialisasi.
  const BeritaRepositoryLive(this._klien);

  final SupabaseClient _klien;

  /// Memuat berita lewat [ambil] (berhalaman). Dipisah dari klien supaya bisa
  /// diuji dengan server tiruan. Satu baris bisa menjadi beberapa item (satu
  /// per kode); [batas] membatasi baris sumber.
  static Future<List<NewsItem>> muat(
    Future<List<Map<String, dynamic>>> Function(int dari, int sampai) ambil, {
    required int batas,
  }) async {
    final baris = await ambilBerhalaman(ambil, maksBaris: batas);
    return [for (final b in baris) ...NewsItem.daftarDariBaris(b)];
  }

  @override
  Future<List<NewsItem>> berita({String? kodeSaham, int batas = 50}) async {
    final kode = kodeSaham == '^JKSE' ? 'IHSG' : kodeSaham;
    final hasil = await muat((dari, sampai) {
      final kueri = _klien
          .from(NewsItem.tabelBerita)
          .select(
            kode == null
                ? NewsItem.kolomSelectBerita
                : NewsItem.kolomSelectBeritaPerKode,
          );
      return (kode == null ? kueri : kueri.eq('news_ticker.ticker', kode))
          // Eksplisit: arah urutan bawaan berbeda antar versi paket. `id`
          // sebagai pemutus seri agar urutan deterministik.
          .order('published_at', ascending: false)
          .order('id', ascending: false)
          .range(dari, sampai);
    }, batas: batas);
    return hasil;
  }

  @override
  Future<Set<DateTime>> hariTerambil({int hari = 40}) async {
    final awal = DateTime.now().toUtc().subtract(Duration(days: hari));
    final baris = await ambilBerhalaman(
      (dari, sampai) => _klien
          .from('news_fetch_log')
          .select('id, run_date')
          .eq('ok', true)
          .gte('run_date', _iso(awal))
          .order('id', ascending: false)
          .range(dari, sampai),
      maksBaris: 2000,
    );
    return {
      for (final b in baris)
        ?toDateOrNull(b['run_date']),
    };
  }

  static String _iso(DateTime t) =>
      '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-'
      '${t.day.toString().padLeft(2, '0')}';
}
