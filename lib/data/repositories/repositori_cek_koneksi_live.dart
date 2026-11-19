import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/format/format_tanggal.dart';
import '../../core/idx/kode_saham.dart';
import '../models/hasil_cek.dart';
import '../supabase/ambil_berhalaman.dart';
import 'repositori_cek_koneksi.dart';

/// Implementasi live. HANYA `select` (CLAUDE.md aturan b). Nama tabel dan
/// kolom dari Lampiran B.1 sampai B.3.
class RepositoriCekKoneksiLive implements RepositoriCekKoneksi {
  /// Membuat repositori dari [klien] yang sudah diinisialisasi.
  const RepositoriCekKoneksiLive(this._klien);

  final SupabaseClient _klien;

  @override
  Future<HasilCek> jalankan() async => HasilCek(
        barIhsg: await _langkah(_barIhsg),
        freshness: await _langkah(_freshness),
        watchlist: await _langkah(_watchlist),
      );

  /// Membungkus langkah agar galat jadi [CekGagal] dengan pesan singkat.
  /// Pesan hanya memuat kode dan teks galat Postgrest atau jenis galatnya,
  /// tidak pernah kunci atau token.
  Future<LangkahCek<T>> _langkah<T>(Future<CekBerhasil<T>> Function() f) async {
    try {
      return await f();
    } on PostgrestException catch (e) {
      return CekGagal('${e.code ?? '-'}: ${e.message}');
    } catch (e) {
      return CekGagal('Gagal membaca (${e.runtimeType})');
    }
  }

  /// a. Semua `trade_date` untuk `^JKSE` (berhalaman, melewati batas 1.000
  /// baris), urut terbaru dulu.
  Future<CekBerhasil<RingkasanBarIhsg>> _barIhsg() async {
    final baris = await ambilBerhalaman<Map<String, dynamic>>(
      (dari, sampai) => _klien
          .from('price_history')
          .select('trade_date')
          .eq('ticker', kodeIhsgYahoo)
          .order('trade_date', ascending: false)
          .range(dari, sampai),
    );
    final terakhir =
        baris.isEmpty ? null : tanggalDariIso(baris.first['trade_date'] as String?);
    return CekBerhasil(
      RingkasanBarIhsg(jumlahBar: baris.length, tanggalTerakhir: terakhir),
      jumlahBaris: baris.length,
    );
  }

  /// b. Satu baris `v_price_freshness`.
  Future<CekBerhasil<RingkasanFreshness?>> _freshness() async {
    final baris = await _klien
        .from('v_price_freshness')
        .select('ticker, is_macro, last_date, ref_date, lag_days, n_bars, status')
        .order('ticker')
        .limit(1);
    if (baris.isEmpty) return const CekBerhasil(null, jumlahBaris: 0);
    final b = baris.first;
    return CekBerhasil(
      RingkasanFreshness(
        ticker: b['ticker'] as String,
        status: b['status'] as String?,
        isMacro: b['is_macro'] as bool?,
        lastDate: tanggalDariIso(b['last_date'] as String?),
        refDate: tanggalDariIso(b['ref_date'] as String?),
        lagDays: (b['lag_days'] as num?)?.toInt(),
        nBars: (b['n_bars'] as num?)?.toInt(),
      ),
      jumlahBaris: baris.length,
    );
  }

  /// c. Satu baris `watchlist` milik pengguna (RLS: hanya baris sendiri).
  Future<CekBerhasil<RingkasanWatchlist?>> _watchlist() async {
    final baris = await _klien
        .from('watchlist')
        .select('ticker, is_active')
        .order('ticker')
        .limit(1);
    if (baris.isEmpty) return const CekBerhasil(null, jumlahBaris: 0);
    final b = baris.first;
    return CekBerhasil(
      RingkasanWatchlist(
        ticker: b['ticker'] as String,
        isActive: b['is_active'] as bool?,
      ),
      jumlahBaris: baris.length,
    );
  }
}
