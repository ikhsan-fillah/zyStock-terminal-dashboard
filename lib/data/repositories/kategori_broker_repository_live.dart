import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/broker/kategori_broker.dart';
import '../models/json_helper.dart';
import '../supabase/ambil_berhalaman.dart';
import 'harian_saham_repository_live.dart';
import 'kategori_broker_repository.dart';

/// Implementasi live: membaca view `v_broker_kategori` (kolom diverifikasi
/// lewat `information_schema` 23 Nov 2026). Huruf `big` dan `ritel` berurutan
/// 7D, 1M, 3M. Per 23 Nov tiap rentang baru terisi 1 hari (20 Nov), jadi
/// `lengkap_7d_1m` false dan huruf TIDAK boleh dibaca sebagai tren; itu
/// ditangani [KategoriBroker.cukup]. Bila view belum ada, hasilnya kosong.
class KategoriBrokerRepositoryLive implements KategoriBrokerRepository {
  /// Membuat repositori dari [klien].
  const KategoriBrokerRepositoryLive(this._klien);

  final SupabaseClient _klien;

  /// Kolom yang dibaca.
  static const String kolom =
      'ticker, big, ritel, n_terisi_7d, n_bursa_7d, n_terisi_1m, n_bursa_1m, '
      'n_terisi_3m, n_bursa_3m, lengkap_7d_1m';

  /// Menyusun peta kategori dari baris view. Baris tanpa `ticker` diabaikan;
  /// huruf yang panjangnya bukan tiga dianggap kosong (tidak menebak).
  static Map<String, KategoriBroker> susun(List<Map<String, dynamic>> baris) =>
      {
        for (final b in baris)
          if (b['ticker'] is String && (b['ticker'] as String).isNotEmpty)
            b['ticker'] as String: KategoriBroker(
              big: KategoriKelompok.dariString(_teks(b['big'])),
              ritel: KategoriKelompok.dariString(_teks(b['ritel'])),
              ketersediaan: KetersediaanKategori(
                terisi7d: toIntOrNull(b['n_terisi_7d']),
                bursa7d: toIntOrNull(b['n_bursa_7d']),
                terisi1m: toIntOrNull(b['n_terisi_1m']),
                bursa1m: toIntOrNull(b['n_bursa_1m']),
                terisi3m: toIntOrNull(b['n_terisi_3m']),
                bursa3m: toIntOrNull(b['n_bursa_3m']),
                lengkap7d1m: toBoolOrNull(b['lengkap_7d_1m']),
              ),
            ),
      };

  static String _teks(Object? v) => v is String ? v : '';

  @override
  Future<Map<String, KategoriBroker>> semua() async {
    try {
      final baris = await ambilBerhalaman(
        (dari, sampai) => _klien
            .from('v_broker_kategori')
            .select(kolom)
            .order('ticker', ascending: true)
            .range(dari, sampai),
        maksBaris: 5000,
      );
      return susun(baris);
    } on PostgrestException catch (e) {
      if (HarianSahamRepositoryLive.tabelBelumAda(e)) return const {};
      rethrow;
    }
  }
}
