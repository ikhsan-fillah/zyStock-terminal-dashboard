import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/broker_models.dart';
import '../models/json_helper.dart';
import 'broker_repository.dart';

/// Implementasi live [BrokerRepository]. HANYA `select` pada `broker_daily`
/// (Lampiran B.6). Tabel itu kosong sejak 18 Nov 2026, jadi hasilnya null.
///
/// Bila suatu saat ada baris, yang dikembalikan hanya baris beli dan jual
/// apa adanya. "Net semua" dan "net asing" TIDAK dihitung di klien (rumusnya
/// milik fungsi Python Ikhsan, Q5), jadi tetap null dan seri 10 hari kosong;
/// panel menulis "-" dengan keterangan. Tidak ada kolom yang dikarang.
class BrokerRepositoryLive implements BrokerRepository {
  /// Membuat repositori dari [klien] yang sudah diinisialisasi.
  const BrokerRepositoryLive(this._klien);

  final SupabaseClient _klien;

  /// Menyusun ringkasan dari baris `broker_daily` satu hari. Dipisah dari
  /// klien supaya bisa diuji. Null bila [baris] kosong.
  static BrokerRingkasan? susun(String ticker, List<Map<String, dynamic>> baris) {
    if (baris.isEmpty) return null;
    final semua = [for (final b in baris) BrokerRow.fromBrokerDaily(b)];
    return BrokerRingkasan(
      ticker: ticker,
      tanggal: semua.first.tanggal,
      beli: [for (final r in semua) if (r.sisi == SisiBroker.beli) r],
      jual: [for (final r in semua) if (r.sisi == SisiBroker.jual) r],
    );
  }

  @override
  Future<BrokerRingkasan?> ringkasan(String ticker, {DateTime? tanggal}) async {
    var hari = tanggal;
    if (hari == null) {
      final terbaru = await _klien
          .from(BrokerRow.tabelBrokerDaily)
          .select('trade_date')
          .eq('ticker', ticker)
          // Eksplisit: arah urutan bawaan berbeda antar versi paket.
          .order('trade_date', ascending: false)
          .limit(1);
      if (terbaru.isEmpty) return null;
      hari = toDateOrNull(terbaru.first['trade_date']);
      if (hari == null) return null;
    }
    final baris = await _klien
        .from(BrokerRow.tabelBrokerDaily)
        .select(BrokerRow.kolomSelectBrokerDaily)
        .eq('ticker', ticker)
        .eq('trade_date', _iso(hari))
        .order('rank_in_side', ascending: true);
    return susun(ticker, baris);
  }

  static String _iso(DateTime t) =>
      '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-'
      '${t.day.toString().padLeft(2, '0')}';
}
