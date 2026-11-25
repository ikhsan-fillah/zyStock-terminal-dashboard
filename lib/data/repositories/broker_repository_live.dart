import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/broker/flow/seri_flow.dart';
import '../../core/broker/top5_kelompok.dart' show netSemuaLot;
import '../models/broker_models.dart';
import '../models/json_helper.dart';
import '../supabase/ambil_berhalaman.dart';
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
  /// (`broker_summary_row`). Null bila `range_end` tidak ada, atau [baris]
  /// kosong dan [izinkanKosong] false. Dipisah dari klien supaya bisa diuji.
  ///
  /// [investor] `foreign`: semua baris asli broker asing, jadi `asing` diisi
  /// `true` dan jumlah lot beli dikurangi jual menjadi NET ASING (bukan net
  /// semua). Investor `all`: net semua, net asing tidak diisi (Q5).
  /// [izinkanKosong]: batch tanpa baris berarti terminal melaporkan nol
  /// transaksi (mis. tak ada asing yang bertransaksi); dikembalikan sebagai
  /// ringkasan kosong dengan net 0, bukan null ("0" bukan "-").
  ///
  /// Kualitas (USULAN, dari data 22 Nov): `brokerTerbaca` = `n_buy + n_sell`
  /// (baris yang ditangkap), `brokerTotal` = `summary.buyer + summary.seller`
  /// (broker yang ada di ringkasan sumber). Net dijumlahkan dari baris (K2).
  static BrokerRingkasan? susunBatch(
    String ticker,
    Map<String, dynamic> batch,
    List<Map<String, dynamic>> baris, {
    String investor = 'all',
    bool izinkanKosong = false,
  }) {
    final tanggal = toDateOrNull(batch['range_end']);
    if (tanggal == null || (baris.isEmpty && !izinkanKosong)) return null;
    final asing = investor == 'foreign';
    final semua = [
      for (final b in baris)
        BrokerRow.fromSummaryRow(
          b,
          tanggal: tanggal,
          asing: asing ? true : null,
        ),
    ];
    int? angka(Object? v) => v is num && v.isFinite ? v.toInt() : null;
    final nBeli = angka(batch['n_buy']);
    final nJual = angka(batch['n_sell']);
    final ringkas = batch['summary'];
    final pembeli = ringkas is Map ? angka(ringkas['buyer']) : null;
    final penjual = ringkas is Map ? angka(ringkas['seller']) : null;
    final beli = [
      for (final r in semua)
        if (r.sisi == SisiBroker.beli) r,
    ];
    final jual = [
      for (final r in semua)
        if (r.sisi == SisiBroker.jual) r,
    ];
    // Net = jumlah lot beli dikurangi jual dari baris yang terbaca (K2). Batch
    // kosong yang sah (izinkanKosong) adalah nol sungguhan; lot yang tidak
    // terbaca membuatnya null ("-").
    final net = baris.isEmpty
        ? 0.0
        : netSemuaLot(
            [for (final r in beli) (kode: r.kodeBroker, lot: r.lot)],
            [for (final r in jual) (kode: r.kodeBroker, lot: r.lot)],
          );
    return BrokerRingkasan(
      ticker: ticker,
      tanggal: tanggal,
      tanggalMulai: toDateOrNull(batch['range_start']),
      beli: beli,
      jual: jual,
      netSemuaLot: asing ? null : net,
      netAsingLot: asing ? net : null,
      kualitas: KualitasBroker(
        brokerTerbaca: nBeli == null || nJual == null ? null : nBeli + nJual,
        brokerTotal: pembeli == null || penjual == null
            ? null
            : pembeli + penjual,
        netAsingTerbaca: asing ? net != null : null,
      ),
    );
  }

  /// Ringkasan dari batch terbaru untuk [rentang] (`Latest`, `7D`, `1M`,
  /// `3M`) dan [investor] (`all`/`foreign`), papan `regular`, basis `net`.
  /// Terbaru menurut `range_end`, lalu `captured_at`. [tanggal] hanya
  /// dipakai untuk Latest.
  Future<BrokerRingkasan?> _dariBatch(
    String ticker,
    DateTime? tanggal, {
    String rentang = 'Latest',
    String investor = 'all',
    bool izinkanKosong = false,
  }) async {
    var q = _klien
        .from(tabelBatch)
        .select('id, range_start, range_end, n_buy, n_sell, summary')
        .eq('ticker', ticker)
        .eq('investor', investor)
        .eq('board', 'regular')
        .eq('basis', 'net')
        .eq('range_label', rentang);
    if (tanggal != null && rentang == 'Latest') {
      q = q.eq('range_end', _iso(tanggal));
    }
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
    return susunBatch(
      ticker,
      batch.first,
      baris,
      investor: investor,
      izinkanKosong: izinkanKosong,
    );
  }

  @override
  Future<BrokerRingkasan?> ringkasan(
    String ticker, {
    DateTime? tanggal,
    String rentang = 'Latest',
    String investor = 'all',
  }) async {
    // Rentang dan investor selain Latest/all hanya ada di batch tangkapan.
    if (rentang != 'Latest' || investor != 'all') {
      return _dariBatch(
        ticker,
        tanggal,
        rentang: rentang,
        investor: investor,
        izinkanKosong: true,
      );
    }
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

  /// Satu batch per `range_end`, paling banyak [jumlahHari] hari terbaru.
  /// [batch] harus sudah diurut terbaru dulu (`range_end`, lalu `captured_at`),
  /// jadi tangkapan pertama untuk satu tanggal yang dipakai.
  static List<Map<String, dynamic>> batchPerHari(
    List<Map<String, dynamic>> batch,
    int jumlahHari,
  ) {
    final dilihat = <DateTime>{};
    final hasil = <Map<String, dynamic>>[];
    for (final b in batch) {
      final tgl = toDateOrNull(b['range_end']);
      if (tgl == null || !dilihat.add(tgl)) continue;
      hasil.add(b);
      if (hasil.length >= jumlahHari) break;
    }
    return hasil;
  }

  /// Menyusun net harian per broker dari [batch] (satu per hari) dan [baris]
  /// ringkasannya. Sisi `buy` menambah, sisi `sell` mengurangi (basis net).
  /// Dipisah dari klien supaya bisa diuji.
  ///
  /// Aturan mutu (PUTUSAN 25 Nov 2026): batch `janggal` dianggap tidak
  /// tertangkap; `perlu_cek` yang barisnya lengkap tetap lengkap; baris kurang
  /// membuat harinya tidak lengkap (garis putus).
  ///
  /// USULAN: "lengkap" = jumlah baris beli dan jual tidak kurang dari
  /// `summary.buyer` dan `summary.seller`. Bila ringkasan tidak memuat angka
  /// itu, hanya mutu `ok` yang dianggap lengkap. Baris yang lot atau sisinya
  /// tidak terbaca membuat harinya tidak lengkap.
  static List<HariFlow> susunFlow(
    List<Map<String, dynamic>> batch,
    List<Map<String, dynamic>> baris,
  ) {
    final perBatch = <String, List<Map<String, dynamic>>>{};
    for (final r in baris) {
      final id = r['batch_id']?.toString();
      if (id != null) perBatch.putIfAbsent(id, () => []).add(r);
    }
    final hasil = <HariFlow>[];
    for (final b in batch) {
      final tgl = toDateOrNull(b['range_end']);
      if (tgl == null) continue;
      if (b['quality'] == 'janggal') {
        hasil.add(HariFlow(tanggal: tgl, lengkap: false));
        continue;
      }
      final net = <String, double>{};
      var beli = 0, jual = 0;
      var cacat = false;
      for (final r in perBatch[b['id']?.toString()] ?? const []) {
        final sisi = r['side'];
        if (sisi == 'buy') beli++;
        if (sisi == 'sell') jual++;
        final kode = r['broker_code'];
        final lot = toDoubleOrNull(r['lot']);
        if (kode is! String ||
            lot == null ||
            (sisi != 'buy' && sisi != 'sell')) {
          cacat = true;
          continue;
        }
        net[kode] = (net[kode] ?? 0) + (sisi == 'buy' ? lot : -lot);
      }
      final ringkas = b['summary'];
      final pembeli = ringkas is Map ? toDoubleOrNull(ringkas['buyer']) : null;
      final penjual = ringkas is Map ? toDoubleOrNull(ringkas['seller']) : null;
      final cukup = pembeli != null && penjual != null
          ? beli >= pembeli && jual >= penjual
          : b['quality'] == 'ok';
      hasil.add(HariFlow(tanggal: tgl, lengkap: cukup && !cacat, net: net));
    }
    return hasil..sort((a, b) => a.tanggal.compareTo(b.tanggal));
  }

  /// Net harian per broker dari batch Latest (investor semua, papan reguler,
  /// basis net). Null bila saham itu belum punya batch sama sekali.
  @override
  Future<List<HariFlow>?> seriFlow(String ticker, {int jumlahHari = 15}) async {
    final semua = await _klien
        .from(tabelBatch)
        .select('id, range_end, quality, summary')
        .eq('ticker', ticker)
        .eq('investor', 'all')
        .eq('board', 'regular')
        .eq('basis', 'net')
        .eq('range_label', 'Latest')
        .order('range_end', ascending: false)
        .order('captured_at', ascending: false)
        // Satu hari bisa punya beberapa tangkapan.
        .limit(jumlahHari * 3);
    final batch = batchPerHari(semua, jumlahHari);
    if (batch.isEmpty) return null;
    final ids = [
      for (final b in batch)
        if (b['quality'] != 'janggal') b['id'] as Object,
    ];
    final baris = <Map<String, dynamic>>[];
    for (var i = 0; i < ids.length; i += 10) {
      final potong = ids.sublist(i, i + 10 > ids.length ? ids.length : i + 10);
      baris.addAll(
        await ambilBerhalaman(
          (dari, sampai) => _klien
              .from(BrokerRow.tabelSummaryRow)
              .select('batch_id, broker_code, side, lot')
              .inFilter('batch_id', potong)
              .order('id', ascending: true)
              .range(dari, sampai),
        ),
      );
    }
    return susunFlow(batch, baris);
  }

  static String _iso(DateTime t) =>
      '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-'
      '${t.day.toString().padLeft(2, '0')}';
}
