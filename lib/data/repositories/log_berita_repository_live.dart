import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/idx/kode_saham.dart';
import '../models/json_helper.dart';
import '../supabase/ambil_berhalaman.dart';
import 'log_berita_repository.dart';

/// Membaca `news_fetch_log` (kolom `run_date`, `ok`; dicek SELECT baca-saja
/// 22 Nov 2026). USULAN: hari dianggap diambil bila ada baris `ok` benar.
class LogBeritaRepositoryLive implements LogBeritaRepository {
  /// Membuat repositori dari [klien].
  const LogBeritaRepositoryLive(this._klien);

  final SupabaseClient _klien;

  /// Nama tabel.
  static const String tabel = 'news_fetch_log';

  /// Saringan baris log untuk [kode]. Baris tanpa `ticker` (pengambilan RSS
  /// per sumber) mencakup semua saham (putusan Ikhsan, 8 Des 2026). Kode yang
  /// bukan 4 huruf tidak disisipkan ke saringan.
  static String saringKode(String kode) {
    if (kode == kodeIhsgYahoo) return 'ticker.is.null,ticker.eq.IHSG';
    return switch (validasiKode(kode)) {
      KodeValid(:final kode) => 'ticker.is.null,ticker.eq.$kode',
      KodeTidakValid() => 'ticker.is.null',
    };
  }

  /// Mengubah baris log menjadi himpunan tanggal diambil. Dipisah dari klien
  /// supaya bisa diuji.
  static Set<DateTime> susun(List<Map<String, dynamic>> baris) {
    final hasil = <DateTime>{};
    for (final b in baris) {
      if (b['ok'] != true) continue;
      final t = toDateOrNull(b['run_date']);
      if (t != null) hasil.add(DateTime.utc(t.year, t.month, t.day));
    }
    return hasil;
  }

  @override
  Future<Set<DateTime>> hariDiambil(String kode, {int hari = 21}) async {
    final awal = DateTime.now().toUtc().subtract(Duration(days: hari));
    final iso =
        '${awal.year.toString().padLeft(4, '0')}-'
        '${awal.month.toString().padLeft(2, '0')}-'
        '${awal.day.toString().padLeft(2, '0')}';
    final baris = await ambilBerhalaman((dari, sampai) {
      final q = _klien.from(tabel).select('run_date, ok').gte('run_date', iso);
      final disaring = q.or(saringKode(kode));
      return disaring
          .order('run_date', ascending: false)
          .order('id', ascending: false)
          .range(dari, sampai);
    }, maksBaris: 5000);
    return susun(baris);
  }
}
