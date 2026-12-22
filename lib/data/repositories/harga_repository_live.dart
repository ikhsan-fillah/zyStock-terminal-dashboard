import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/freshness_row.dart';
import '../models/price_bar.dart';
import '../supabase/ambil_berhalaman.dart';
import 'harga_bar_lama.dart';
import 'harga_repository.dart';

/// Implementasi live [HargaRepository]. HANYA `select`; kolom disebut satu per
/// satu dari model.
class HargaRepositoryLive implements HargaRepository, HargaBarLama {
  /// Membuat repositori dari [klien] yang sudah diinisialisasi.
  const HargaRepositoryLive(this._klien);

  final SupabaseClient _klien;

  /// Memuat bar terbaru lewat [ambil] (berhalaman, urutan MENURUN), membatasi
  /// [jumlah], lalu membaliknya ke urutan NAIK di Dart. Dipisah dari klien
  /// supaya bisa diuji dengan server tiruan.
  static Future<List<PriceBar>> muatBar(
    Future<List<Map<String, dynamic>>> Function(int dari, int sampai) ambil, {
    required int jumlah,
  }) async {
    final baris = await ambilBerhalaman(ambil, maksBaris: jumlah);
    return [for (final b in baris.reversed) PriceBar.fromJson(b)];
  }

  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) => muatBar(
        (dari, sampai) => _klien
            .from(PriceBar.tabel)
            .select(PriceBar.kolomSelect)
            .eq('ticker', ticker)
            // Eksplisit: arah urutan bawaan berbeda antar versi paket.
            .order('trade_date', ascending: false)
            .range(dari, sampai),
        jumlah: jumlah,
      );

  @override
  Future<List<PriceBar>> barSebelum(
    String ticker,
    DateTime sebelum, {
    required int jumlah,
  }) => muatBar(
        (dari, sampai) => _klien
            .from(PriceBar.tabel)
            .select(PriceBar.kolomSelect)
            .eq('ticker', ticker)
            .lt('trade_date', sebelum.toIso8601String().substring(0, 10))
            // Eksplisit: arah urutan bawaan berbeda antar versi paket.
            .order('trade_date', ascending: false)
            .range(dari, sampai),
        jumlah: jumlah,
      );

  @override
  Future<FreshnessRow?> kesegaran(String ticker) async {
    final baris = await _klien
        .from(FreshnessRow.tabel)
        .select(FreshnessRow.kolomSelect)
        .eq('ticker', ticker)
        .limit(1);
    return baris.isEmpty ? null : FreshnessRow.fromJson(baris.first);
  }
}
