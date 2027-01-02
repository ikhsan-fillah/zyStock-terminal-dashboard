import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/freshness_row.dart';
import '../supabase/ambil_berhalaman.dart';
import 'universe_repository.dart';

/// Implementasi live [UniverseRepository]: membaca `v_price_freshness`.
class UniverseRepositoryLive implements UniverseRepository {
  /// Membuat repositori dari [klien] yang sudah diinisialisasi.
  const UniverseRepositoryLive(this._klien);

  final SupabaseClient _klien;

  @override
  Future<List<FreshnessRow>> saham() async {
    final baris = await ambilBerhalaman(
      (dari, sampai) => _klien
          .from(FreshnessRow.tabel)
          .select(FreshnessRow.kolomSelect)
          .eq('is_macro', false)
          // Urutan unik supaya halaman tidak tumpang tindih.
          .order('ticker', ascending: true)
          .range(dari, sampai),
    );
    return [for (final b in baris) FreshnessRow.fromJson(b)];
  }
}
