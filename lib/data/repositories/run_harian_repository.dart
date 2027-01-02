/// Baca-saja riwayat run harian `market-ml` dari `run_log`.
library;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/status/run_harian.dart';
import '../models/json_helper.dart';
import '../supabase/ambil_berhalaman.dart';

/// Antarmuka riwayat run harian. `null` dari [ambil] berarti tidak bisa
/// dibaca, bukan "tidak ada run".
abstract interface class RunHarianRepository {
  /// Baris run harian 14 hari terakhir, terbaru dahulu. Null bila tidak
  /// tersedia (mode contoh).
  Future<List<RunHarian>?> ambil({DateTime? sekarang});
}

/// Membaca `run_log` dengan klien Supabase (role authenticated, RLS
/// `run_log_baca_sendiri`; grant SELECT dicek koordinator 2 Jan 2027).
class RunHarianRepositoryLive implements RunHarianRepository {
  /// Membuat repositori dari [klien].
  const RunHarianRepositoryLive(this._klien);

  final SupabaseClient _klien;

  /// Nama tabel.
  static const String tabel = 'run_log';

  /// Berapa hari ke belakang yang dibaca.
  static const int hariDibaca = 14;

  /// Mengubah baris mentah menjadi [RunHarian]. Baris tanpa `started_at`
  /// atau `status` dilewati, bukan ditebak.
  static List<RunHarian> susun(List<Map<String, dynamic>> baris) {
    final hasil = <RunHarian>[];
    for (final b in baris) {
      final mulai = toDateTimeOrNull(b['started_at']);
      final status = b['status'];
      if (mulai == null || status is! String) continue;
      final note = b['note'];
      hasil.add(
        RunHarian(
          mulai: mulai,
          status: status,
          note: note is String ? note : null,
        ),
      );
    }
    return hasil;
  }

  @override
  Future<List<RunHarian>?> ambil({DateTime? sekarang}) async {
    final waktu = (sekarang ?? DateTime.now()).toUtc();
    final awal = waktu.subtract(const Duration(days: hariDibaca));
    final baris = await ambilBerhalaman((dari, sampai) {
      return _klien
          .from(tabel)
          .select('started_at, status, note')
          .gte('started_at', awal.toIso8601String())
          .like('note', '$awalanRunHarian%')
          .order('started_at', ascending: false)
          .range(dari, sampai);
    }, maksBaris: 500);
    return susun(baris);
  }
}

/// Mode contoh: tidak ada riwayat yang bisa dibaca.
class RunHarianRepositoryContoh implements RunHarianRepository {
  /// Membuat repositori contoh.
  const RunHarianRepositoryContoh();

  @override
  Future<List<RunHarian>?> ambil({DateTime? sekarang}) async => null;
}
