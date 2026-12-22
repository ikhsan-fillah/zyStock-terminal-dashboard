import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/backfill_saham.dart';
import 'backfill_repository.dart';

/// Implementasi live [BackfillRepository]. HANYA `select`.
class BackfillRepositoryLive implements BackfillRepository {
  /// Membuat repositori dari [klien].
  const BackfillRepositoryLive(this._klien);

  final SupabaseClient _klien;

  @override
  Future<BackfillSaham?> status(String kode) async {
    final baris = await _klien
        .from(BackfillSaham.tabel)
        .select(BackfillSaham.kolomSelect)
        .eq('ticker', kode)
        .limit(1);
    return baris.isEmpty ? null : BackfillSaham.fromJson(baris.first);
  }
}
