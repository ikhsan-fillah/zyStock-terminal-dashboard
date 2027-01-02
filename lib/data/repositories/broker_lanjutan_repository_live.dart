import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/broker/info_data_hilang.dart';
import '../../core/broker/top5_kelompok.dart';
import '../models/broker_models.dart';
import '../models/json_helper.dart';
import '../supabase/ambil_berhalaman.dart';
import 'broker_lanjutan_repository.dart';

/// Implementasi live. Membaca `broker_group` (`broker_code`, `grp`),
/// `broker_capture_batch`, `broker_summary_row`, `v_broker_coverage`, dan
/// `v_broker_streak` (kolom dicek SELECT baca-saja 22 Nov 2026). Hanya
/// membaca.
class BrokerLanjutanRepositoryLive implements BrokerLanjutanRepository {
  /// Membuat repositori dari [klien].
  const BrokerLanjutanRepositoryLive(this._klien);

  final SupabaseClient _klien;

  /// Mengubah baris `broker_group` menjadi peta. `grp` selain `big_player` dan
  /// `ritel` tidak dimasukkan.
  static Map<String, KelompokBroker> susunKelompok(
    List<Map<String, dynamic>> baris,
  ) {
    final hasil = <String, KelompokBroker>{};
    for (final b in baris) {
      final kode = b['broker_code'];
      if (kode is! String) continue;
      switch (b['grp']) {
        case 'big_player':
          hasil[kode] = KelompokBroker.big;
        case 'ritel':
          hasil[kode] = KelompokBroker.ritel;
      }
    }
    return hasil;
  }

  /// Menyusun net harian (satu investor) dari batch [batch] dan baris
  /// ringkasannya [baris]: tanggal ke (net, lengkap). Satu hari satu batch:
  /// bila ada beberapa tangkapan untuk `range_end` yang sama, yang pertama pada
  /// [batch] (diurut terbaru dulu) dipakai. Batch `janggal` tidak dihitung:
  /// harinya tetap ada dengan `net` null dan `janggal` true (grafik menandai
  /// ✕, beda dari hari bolong yang tidak ada di peta). `perlu_cek` ikut dengan
  /// `lengkap` false. Dipisah dari klien supaya bisa diuji.
  static Map<DateTime, ({double? net, bool lengkap, bool janggal})> susunPerHari(
    List<Map<String, dynamic>> batch,
    List<Map<String, dynamic>> baris,
  ) {
    final perBatch = <String, List<Map<String, dynamic>>>{};
    for (final b in baris) {
      final id = b['batch_id']?.toString();
      if (id != null) perBatch.putIfAbsent(id, () => []).add(b);
    }
    final hasil = <DateTime, ({double? net, bool lengkap, bool janggal})>{};
    final dilihat = <DateTime>{};
    for (final b in batch) {
      final tgl = toDateOrNull(b['range_end']);
      if (tgl == null || !dilihat.add(tgl)) continue;
      final mutu = b['quality'];
      if (mutu == 'janggal') {
        hasil[tgl] = (net: null, lengkap: false, janggal: true);
        continue;
      }
      final isi = perBatch[b['id']?.toString()] ?? const [];
      List<BarisNet> sisi(String s) => [
        for (final r in isi)
          if (r['side'] == s)
            (
              kode: '${r['broker_code']}',
              lot: r['lot'] is num ? (r['lot'] as num).toDouble() : null,
            ),
      ];
      final net = netSemuaLot(sisi('buy'), sisi('sell'));
      if (net == null) continue;
      hasil[tgl] = (net: net, lengkap: mutu == 'ok', janggal: false);
    }
    return hasil;
  }

  /// Menggabungkan net semua [semua] dan net asing [asing] menjadi seri harian
  /// urut naik. Hari hanya ada bila net semua ada atau batch semua janggal;
  /// net asing null bila batch Foreign hari itu tidak ada (atau janggal).
  static List<NetHarianBroker> gabung(
    Map<DateTime, ({double? net, bool lengkap, bool janggal})> semua,
    Map<DateTime, ({double? net, bool lengkap, bool janggal})> asing,
  ) {
    final hasil = [
      for (final e in semua.entries)
        NetHarianBroker(
          tanggal: e.key,
          netSemuaLot: e.value.net,
          netAsingLot: asing[e.key]?.net,
          lengkap: e.value.lengkap,
          janggal: e.value.janggal,
          asingJanggal: asing[e.key]?.janggal ?? false,
        ),
    ]..sort((a, b) => a.tanggal.compareTo(b.tanggal));
    return hasil;
  }

  /// Menyusun [InfoDataBroker] dari baris `v_broker_coverage` [cakupan] dan
  /// `v_broker_streak` [streak].
  static InfoDataBroker susunInfo(
    List<Map<String, dynamic>> cakupan,
    List<Map<String, dynamic>> streak,
  ) {
    final hari = <HariCakupan>[];
    for (final c in cakupan) {
      final t = toDateOrNull(c['trade_date']);
      if (t == null) continue;
      hari.add((
        tanggal: t,
        ada: c['ada'] == true,
        kualitas: c['quality'] is String ? c['quality'] as String : null,
      ));
    }
    InfoStreak? info;
    if (streak.isNotEmpty) {
      final s = streak.first;
      int? angka(Object? v) => v is num && v.isFinite ? v.toInt() : null;
      info = (
        bolongTerakhir: toDateOrNull(s['bolong_terakhir']),
        hariBerturut: angka(s['hari_berturut']),
        jumlahPerluCek: angka(s['jumlah_perlu_cek']),
      );
    }
    return InfoDataBroker(hari: stripTerbaru(hari, n: 1000), streak: info);
  }

  @override
  Future<Map<String, KelompokBroker>> kelompok() async {
    final baris = await ambilBerhalaman(
      (dari, sampai) => _klien
          .from('broker_group')
          .select('broker_code, grp')
          .order('broker_code', ascending: true)
          .range(dari, sampai),
      maksBaris: 2000,
    );
    return susunKelompok(baris);
  }

  Future<Map<DateTime, ({double? net, bool lengkap, bool janggal})>> _perHari(
    String ticker,
    String investor,
    int hari,
  ) async {
    // Ambil lebih banyak dari [hari] karena satu hari bisa punya beberapa
    // tangkapan; hasil dipotong oleh pemanggil.
    final batch = await _klien
        .from('broker_capture_batch')
        .select('id, range_end, quality')
        .eq('ticker', ticker)
        .eq('investor', investor)
        .eq('board', 'regular')
        .eq('basis', 'net')
        .eq('range_label', 'Latest')
        .order('range_end', ascending: false)
        .order('captured_at', ascending: false)
        .limit(hari * 3);
    if (batch.isEmpty) return const {};
    final ids = [for (final b in batch) b['id']];
    final baris = <Map<String, dynamic>>[];
    for (var i = 0; i < ids.length; i += 10) {
      final potong = ids.sublist(i, i + 10 > ids.length ? ids.length : i + 10);
      baris.addAll(
        await ambilBerhalaman(
          (dari, sampai) => _klien
              .from('broker_summary_row')
              .select('batch_id, broker_code, side, lot')
              .inFilter('batch_id', potong.cast<Object>())
              .order('id', ascending: true)
              .range(dari, sampai),
          maksBaris: 2000,
        ),
      );
    }
    return susunPerHari(batch, baris);
  }

  @override
  Future<List<NetHarianBroker>> netHarian(
    String ticker, {
    int hari = 30,
  }) async {
    final semua = await _perHari(ticker, 'all', hari);
    if (semua.isEmpty) return const [];
    final asing = await _perHari(ticker, 'foreign', hari);
    final seri = gabung(semua, asing);
    final potong = seri.length > hari ? seri.sublist(seri.length - hari) : seri;
    final kelompok = await _netKelompok(ticker, hari);
    return gabungKelompok(potong, kelompok);
  }

  /// Net BIG dan RITEL per hari dari `v_broker_net_harian` (investor `all`,
  /// kolom diverifikasi 23 Nov 2026). View belum ada atau gagal baca: kosong,
  /// panel menulis "-" (net semua tidak ikut gagal).
  Future<List<Map<String, dynamic>>> _netKelompok(
    String ticker,
    int hari,
  ) async {
    try {
      final baris = await _klien
          .from('v_broker_net_harian')
          .select(
            'tanggal, net_big_pct, net_ritel_pct, huruf_big_hari, '
            'huruf_ritel_hari',
          )
          .eq('ticker', ticker)
          .eq('investor', 'all')
          .order('tanggal', ascending: false)
          .limit(hari * 3);
      return [for (final b in baris) b];
    } on PostgrestException {
      return const [];
    }
  }

  /// Menempelkan net BIG dan RITEL ([kelompok], baris `v_broker_net_harian`)
  /// ke seri [seri] menurut tanggal. Huruf selain `A` dan `D` menjadi null.
  /// Hari tanpa baris kelompok tetap null ("-"), bukan 0.
  static List<NetHarianBroker> gabungKelompok(
    List<NetHarianBroker> seri,
    List<Map<String, dynamic>> kelompok,
  ) {
    String? huruf(Object? v) => v == 'A' || v == 'D' ? v as String : null;
    final peta = <DateTime, Map<String, dynamic>>{};
    for (final k in kelompok) {
      final t = toDateOrNull(k['tanggal']);
      if (t != null) peta.putIfAbsent(t, () => k);
    }
    return [
      for (final n in seri)
        if (peta[n.tanggal] case final k?)
          n.denganKelompok(
            netBigPct: toDoubleOrNull(k['net_big_pct']),
            netRitelPct: toDoubleOrNull(k['net_ritel_pct']),
            hurufBig: huruf(k['huruf_big_hari']),
            hurufRitel: huruf(k['huruf_ritel_hari']),
          )
        else
          n,
    ];
  }

  @override
  Future<InfoDataBroker> infoData(String ticker, {int hari = 20}) async {
    final cakupan = await _klien
        .from('v_broker_coverage')
        .select('trade_date, ada, quality')
        .eq('ticker', ticker)
        .eq('investor', 'all')
        .order('trade_date', ascending: false)
        .limit(hari);
    final streak = await _klien
        .from('v_broker_streak')
        .select(
          'bolong_terakhir, hari_berturut, data_terakhir, jumlah_perlu_cek',
        )
        .eq('ticker', ticker)
        .eq('investor', 'all')
        .limit(1);
    return susunInfo(cakupan, streak);
  }
}
