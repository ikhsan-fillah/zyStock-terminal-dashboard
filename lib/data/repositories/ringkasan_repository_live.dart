import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/freshness_row.dart';
import 'ringkasan_repository.dart';

/// Implementasi live [RingkasanRepository]. Hanya `select` kolom eksplisit;
/// penyaringan `broker_capture_batch` mengikuti `BrokerRepositoryLive`.
class RingkasanRepositoryLive implements RingkasanRepository {
  /// Membuat repositori dari [klien].
  const RingkasanRepositoryLive(this._klien);

  final SupabaseClient _klien;

  @override
  Future<List<FreshnessRow>> kesegaran(List<String> kode) async {
    if (kode.isEmpty) return const [];
    final baris = await _klien
        .from(FreshnessRow.tabel)
        .select(FreshnessRow.kolomSelect)
        .inFilter('ticker', kode);
    return [for (final b in baris) FreshnessRow.fromJson(b)];
  }

  @override
  Future<Set<String>> brokerMasuk(DateTime tanggal, List<String> kode) async {
    if (kode.isEmpty) return const {};
    final iso = tanggal.toIso8601String().substring(0, 10);
    final baris = await _klien
        .from('broker_capture_batch')
        .select('ticker, quality')
        .inFilter('ticker', kode)
        .eq('investor', 'all')
        .eq('board', 'regular')
        .eq('basis', 'net')
        .eq('range_label', 'Latest')
        .eq('range_end', iso);
    return {
      for (final b in baris)
        if (b['quality'] != 'janggal' && b['ticker'] is String)
          b['ticker'] as String,
    };
  }
}
