import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/broker_models.dart';
import '../models/json_helper.dart';
import 'broker_repository.dart';

/// Implementasi live [BrokerRepository] (Fase 2). HANYA `select` pada
/// `broker_capture_batch` dan `broker_summary_row`.
///
/// Satu batch = satu bacaan terminal Stockbit (Net, Regular, Latest) untuk
/// satu saham, tanggal, dan investor. Investor `all` mengisi mode "Semua
/// broker"; investor `foreign` (filter Foreign terminal, BUKAN klasifikasi
/// broker) mengisi mode "Asing". Net Volume diambil dari kotak ringkasan
/// terminal yang tersimpan di `summary` ("net_volume"); aplikasi tidak
/// menghitungnya. Batch berkualitas `janggal` tidak ditampilkan.
class BrokerRepositoryLive implements BrokerRepository {
  /// Membuat repositori dari [klien] yang sudah diinisialisasi.
  const BrokerRepositoryLive(this._klien);

  final SupabaseClient _klien;

  /// Tabel batch.
  static const String tabelBatch = 'broker_capture_batch';

  /// Kolom batch untuk `select(...)`, satu per satu.
  static const String kolomBatch =
      'id, investor, range_start, captured_at, source, quality, quality_note, '
      'n_buy, n_sell, summary';

  /// Jumlah hari bursa pada seri net.
  static const int jumlahHariSeri = 10;

  /// Menyusun ringkasan dari [batch] (baris `broker_capture_batch` bacaan
  /// Latest, semua investor, boleh banyak hari, `janggal` sudah dibuang) dan
  /// [baris] (baris `broker_summary_row` milik batch hari terpilih). Dipisah
  /// dari klien supaya bisa diuji. [tanggal] null = hari terbaru yang punya
  /// batch `all`. Null bila tidak ada batch `all`.
  static BrokerRingkasan? susun(
    String ticker,
    List<Map<String, dynamic>> batch,
    List<Map<String, dynamic>> baris, {
    DateTime? tanggal,
  }) {
    final semuaBatch = [for (final b in batch) _Batch.dari(b)];
    final batchAll = semuaBatch.where((b) => b.investor == 'all').toList()
      ..sort((a, b) => b.tanggal.compareTo(a.tanggal));
    if (batchAll.isEmpty) return null;
    final hari = tanggal == null
        ? batchAll.first
        : batchAll.where((b) => _sama(b.tanggal, tanggal)).firstOrNull;
    if (hari == null) return null;
    final asing = semuaBatch
        .where((b) => b.investor == 'foreign' && _sama(b.tanggal, hari.tanggal))
        .firstOrNull;

    List<BrokerRow> sisi(_Batch? b, SisiBroker s) => b == null
        ? const []
        : [
            for (final r in baris)
              if (r['batch_id']?.toString() == b.id)
                BrokerRow.fromSummaryRow(r, b.tanggal),
          ].where((r) => r.sisi == s).toList();

    final beli = sisi(hari, SisiBroker.beli);
    final jual = sisi(hari, SisiBroker.jual);

    // Seri net: hari bursa terbaru yang ADA batch `all`-nya (maks 10), terlama
    // dulu. Hari tanpa batch tidak masuk daftar (bukan net 0).
    final hariSeri = batchAll
        .where((b) => !b.tanggal.isAfter(hari.tanggal))
        .take(jumlahHariSeri)
        .toList()
        .reversed;
    final net10 = [
      for (final b in hariSeri)
        NetHarianBroker(
          tanggal: b.tanggal,
          netSemuaLot: b.netVolume,
          netAsingLot: semuaBatch
              .where((f) => f.investor == 'foreign' && _sama(f.tanggal, b.tanggal))
              .firstOrNull
              ?.netVolume,
          lengkap: b.mutu == 'ok',
        ),
    ];

    return BrokerRingkasan(
      ticker: ticker,
      tanggal: hari.tanggal,
      beli: beli,
      jual: jual,
      beliAsing: asing == null ? null : sisi(asing, SisiBroker.beli),
      jualAsing: asing == null ? null : sisi(asing, SisiBroker.jual),
      netSemuaLot: hari.netVolume,
      netAsingLot: asing?.netVolume,
      kualitas: KualitasBroker(
        brokerTerbaca: beli.length + jual.length,
        brokerTotal: hari.nBeli == null || hari.nJual == null
            ? null
            : hari.nBeli! + hari.nJual!,
        netAsingTerbaca: asing?.netVolume != null,
        mutu: hari.mutu,
        catatanMutu: hari.catatanMutu,
      ),
      net10: net10,
      sumber: hari.sumber,
      dibacaPada: hari.dibacaPada,
    );
  }

  @override
  Future<BrokerRingkasan?> ringkasan(String ticker, {DateTime? tanggal}) async {
    var kueri = _klien
        .from(tabelBatch)
        .select(kolomBatch)
        .eq('ticker', ticker)
        .eq('basis', 'net')
        .eq('board', 'regular')
        .eq('range_label', 'Latest')
        .neq('quality', 'janggal');
    if (tanggal != null) kueri = kueri.lte('range_start', _iso(tanggal));
    final batch = await kueri
        // Eksplisit: arah urutan bawaan berbeda antar versi paket. 10 hari x 2
        // investor = 20 batch; ruang tambahan untuk hari yang hanya punya satu.
        .order('range_start', ascending: false)
        .limit(jumlahHariSeri * 2 + 4);
    final batchAll = [for (final b in batch) _Batch.dari(b)]
        .where((b) => b.investor == 'all')
        .toList()
      ..sort((a, b) => b.tanggal.compareTo(a.tanggal));
    if (batchAll.isEmpty) return null;
    final hari = tanggal == null
        ? batchAll.first
        : batchAll.where((b) => _sama(b.tanggal, tanggal)).firstOrNull;
    if (hari == null) return null;
    final idHari = [
      for (final b in batch)
        if (_sama(_Batch.dari(b).tanggal, hari.tanggal)) b['id'].toString(),
    ];
    final baris = await _klien
        .from(BrokerRow.tabelSummaryRow)
        .select(BrokerRow.kolomSelectSummaryRow)
        .inFilter('batch_id', idHari)
        .order('rank_in_side', ascending: true)
        .limit(1000);
    return susun(ticker, batch, baris, tanggal: tanggal);
  }

  static bool _sama(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String _iso(DateTime t) =>
      '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-'
      '${t.day.toString().padLeft(2, '0')}';
}

/// Satu baris `broker_capture_batch` yang sudah dibaca.
class _Batch {
  const _Batch({
    required this.id,
    required this.investor,
    required this.tanggal,
    required this.mutu,
    this.catatanMutu,
    this.nBeli,
    this.nJual,
    this.netVolume,
    this.sumber,
    this.dibacaPada,
  });

  factory _Batch.dari(Map<String, dynamic> json) {
    final p = PembacaJson(BrokerRepositoryLive.tabelBatch, json);
    final ringkas = json['summary'];
    return _Batch(
      id: p.teks('id'),
      investor: p.teks('investor'),
      tanggal: p.tanggal('range_start'),
      mutu: p.teks('quality'),
      catatanMutu: p.teksOpsional('quality_note'),
      nBeli: p.bulatOpsional('n_buy'),
      nJual: p.bulatOpsional('n_sell'),
      netVolume: ringkas is Map ? toDoubleOrNull(ringkas['net_volume']) : null,
      sumber: p.teksOpsional('source'),
      dibacaPada: p.waktuOpsional('captured_at'),
    );
  }

  final String id;
  final String investor;
  final DateTime tanggal;
  final String mutu;
  final String? catatanMutu;
  final int? nBeli;
  final int? nJual;
  final double? netVolume;
  final String? sumber;
  final DateTime? dibacaPada;
}
