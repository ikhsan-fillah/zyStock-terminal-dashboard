import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/broker/top5_kelompok.dart' show netSemuaLot;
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
  static BrokerRingkasan? susun(
    String ticker,
    List<Map<String, dynamic>> baris,
  ) {
    if (baris.isEmpty) return null;
    final semua = [for (final b in baris) BrokerRow.fromBrokerDaily(b)];
    return BrokerRingkasan(
      ticker: ticker,
      tanggal: semua.first.tanggal,
      beli: [
        for (final r in semua)
          if (r.sisi == SisiBroker.beli) r,
      ],
      jual: [
        for (final r in semua)
          if (r.sisi == SisiBroker.jual) r,
      ],
    );
  }

  /// Nama tabel batch tangkapan broker (skema baru).
  static const String tabelBatch = 'broker_capture_batch';

  /// Menyusun ringkasan dari satu batch [batch] dan barisnya [baris]
  /// (`broker_summary_row`). Null bila [baris] kosong atau `range_end` tidak
  /// ada. Dipisah dari klien supaya bisa diuji.
  ///
  /// Kualitas (USULAN, dari data 22 Nov): `brokerTerbaca` = `n_buy + n_sell`
  /// (baris yang ditangkap), `brokerTotal` = `summary.buyer + summary.seller`
  /// (broker yang ada di ringkasan sumber). Net semua dijumlahkan dari baris
  /// (K2); net asing TIDAK diisi (butuh batch Foreign, Q5).
  static BrokerRingkasan? susunBatch(
    String ticker,
    Map<String, dynamic> batch,
    List<Map<String, dynamic>> baris,
  ) {
    final tanggal = toDateOrNull(batch['range_end']);
    if (tanggal == null || baris.isEmpty) return null;
    final semua = [
      for (final b in baris) BrokerRow.fromSummaryRow(b, tanggal: tanggal),
    ];
    int? angka(Object? v) => v is num && v.isFinite ? v.toInt() : null;
    final nBeli = angka(batch['n_buy']);
    final nJual = angka(batch['n_sell']);
    final ringkas = batch['summary'];
    final pembeli = ringkas is Map ? angka(ringkas['buyer']) : null;
    final penjual = ringkas is Map ? angka(ringkas['seller']) : null;
    return BrokerRingkasan(
      ticker: ticker,
      tanggal: tanggal,
      beli: [
        for (final r in semua)
          if (r.sisi == SisiBroker.beli) r,
      ],
      jual: [
        for (final r in semua)
          if (r.sisi == SisiBroker.jual) r,
      ],
      // Net semua = jumlah lot beli dikurangi jual dari baris yang terbaca
      // (K2, fungsi yang sama dengan net per hari). Null bila ada lot yang
      // tidak terbaca.
      netSemuaLot: netSemuaLot(
        [
          for (final r in semua)
            if (r.sisi == SisiBroker.beli) (kode: r.kodeBroker, lot: r.lot),
        ],
        [
          for (final r in semua)
            if (r.sisi == SisiBroker.jual) (kode: r.kodeBroker, lot: r.lot),
        ],
      ),
      kualitas: KualitasBroker(
        brokerTerbaca: nBeli == null || nJual == null ? null : nBeli + nJual,
        brokerTotal: pembeli == null || penjual == null
            ? null
            : pembeli + penjual,
      ),
    );
  }

  /// Ringkasan dari batch rentang `Latest` (investor `all`, papan `regular`,
  /// basis `net`). Terbaru menurut `range_end`, lalu `captured_at`.
  Future<BrokerRingkasan?> _dariBatch(String ticker, DateTime? tanggal) async {
    var q = _klien
        .from(tabelBatch)
        .select('id, range_end, n_buy, n_sell, summary')
        .eq('ticker', ticker)
        .eq('investor', 'all')
        .eq('board', 'regular')
        .eq('basis', 'net')
        .eq('range_label', 'Latest');
    if (tanggal != null) q = q.eq('range_end', _iso(tanggal));
    final batch = await q
        .order('range_end', ascending: false)
        .order('captured_at', ascending: false)
        .limit(1);
    if (batch.isEmpty) return null;
    final baris = await _klien
        .from(BrokerRow.tabelSummaryRow)
        .select(BrokerRow.kolomSelectSummaryRow)
        .eq('batch_id', batch.first['id'])
        .order('rank_in_side', ascending: true);
    return susunBatch(ticker, batch.first, baris);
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
      // Tanpa broker_daily (kosong sejak 18 Nov), pakai batch tangkapan baru.
      if (terbaru.isEmpty) return _dariBatch(ticker, null);
      hari = toDateOrNull(terbaru.first['trade_date']);
      if (hari == null) return null;
    }
    final baris = await _klien
        .from(BrokerRow.tabelBrokerDaily)
        .select(BrokerRow.kolomSelectBrokerDaily)
        .eq('ticker', ticker)
        .eq('trade_date', _iso(hari))
        .order('rank_in_side', ascending: true);
    return susun(ticker, baris) ?? await _dariBatch(ticker, hari);
  }

  static String _iso(DateTime t) =>
      '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-'
      '${t.day.toString().padLeft(2, '0')}';
}
