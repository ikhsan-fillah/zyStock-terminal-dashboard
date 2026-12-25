/// Teks data tambahan untuk chat umum (CH8c): ringkasan watchlist dan
/// fundamental. Murni Dart. Yang tidak ada ditulis "-" (aturan d).
library;

import '../../data/models/fundamental_models.dart';
import '../format/format_angka.dart';
import '../fundamental/fundamental_calc.dart';
import '../fundamental/fundamental_sumber.dart';
import '../pemindai/pemindai.dart';

String _tanggal(DateTime? t) => t == null
    ? '-'
    : '${t.year}-${'${t.month}'.padLeft(2, '0')}-'
          '${'${t.day}'.padLeft(2, '0')}';

/// Persen dari pecahan 0 sampai 1.
String _pecahan(double? x) => x == null ? '-' : '${formatDesimal(x * 100, 2)}%';

String _sinyal(BarisPemindai? b) {
  final s = b?.sinyal;
  final label = s?.label;
  if (label == null) return '-';
  return '${label.kata} ${formatTanda(s!.skor, 0)}/${formatInt(s.maks)}';
}

/// Satu baris per saham di [watchlist], dari angka harian server [harian] (K3).
String susunRingkasanWatchlist(
  List<String> watchlist,
  List<BarisPemindai> harian,
) {
  final peta = {for (final b in harian) b.kode: b};
  String baris(String kode) {
    final b = peta[kode];
    return [
      kode,
      _tanggal(b?.tanggal),
      formatHarga(b?.tutup),
      formatPersen(b?.ubahPct, 2),
      formatPersen(b?.vsMa20Pct, 2),
      formatPersen(b?.vsMa50Pct, 2),
      formatDesimal(b?.stochK, 1),
      formatDesimal(b?.volumeRasio, 2),
      _sinyal(b),
    ].join(' | ');
  }

  return [
    '# Ringkasan watchlist (${watchlist.length} saham)',
    'Angka harian dihitung server; "-" berarti belum ada. Sinyal adalah '
        'kondisi saat ini, belum di-backtest, bukan saran.',
    'kode | tanggal | tutup | ubah | vs MA20 | vs MA50 | StochRSI K | '
        'volume/rata2 20 hari | sinyal',
    if (watchlist.isEmpty) '-' else ...([...watchlist]..sort()).map(baris),
  ].join('\n');
}

/// Fundamental satu saham. Rasio dihitung dari [tutup] terakhir (PUTUSAN 25 Nov
/// 2026), sama dengan halaman Fundamental.
String susunFundamentalChat(
  String kode,
  DataFundamental data, {
  required double? tutup,
}) {
  // Baris tanpa sumber diabaikan, seperti di halaman Fundamental.
  final s = data.snapshot?.source == null ? null : data.snapshot;
  final k = data.kepemilikan;
  if (s == null && data.kuartal.isEmpty && k == null) {
    return '# Fundamental $kode\nData fundamental $kode belum ada: -.';
  }
  return [
    '# Fundamental $kode',
    if (s != null) ...[
      'Sumber ${namaSumber(s.source)}${s.perkiraan ? ' (perkiraan)' : ''}, '
          'periode ${s.periodeKode}, diambil ${_tanggal(s.capturedAt)}'
          '${s.kualitas == 'sebagian' ? ', data sebagian' : ''}.',
      '- PER ${formatDesimal(hitungPer(tutup, s.epsTtm), 2)}, PBV '
          '${formatDesimal(hitungPbv(tutup, s.nilaiBukuPerSaham), 2)} (dari '
          'penutupan ${formatHarga(tutup)}).',
      '- EPS 12 bulan ${formatDesimal(s.epsTtm, 2)}, nilai buku per saham '
          '${formatDesimal(s.nilaiBukuPerSaham, 2)}.',
      '- ROE ${_pecahan(s.roeTtm)}, DER ${formatDesimal(s.der, 2)}, free float '
          '${_pecahan(s.freeFloat)}.',
      '- Dividen 12 bulan per saham ${formatDesimal(s.dividenTtm, 2)}, yield '
          'dividen ${_pecahan(hitungYield(tutup, s.dividenTtm))}, ex date '
          '${_tanggal(s.dividenExDate)}.',
    ],
    if (data.kuartal.isNotEmpty) 'Laba per kuartal (rupiah):',
    for (final q in data.kuartal)
      '- ${q.periodeKode}: laba bersih ${formatInt(q.labaBersih)}, pendapatan '
          '${formatInt(q.pendapatan)}',
    if (k != null)
      'Kepemilikan ${_tanggal(k.periodeBulan)}: publik '
          '${_pecahan(k.persenPublik)}, ${formatInt(k.jumlahPemegang)} '
          'pemegang saham.',
    for (final p in data.pemegang.take(5)) '- ${p.nama}: ${_pecahan(p.persen)}',
  ].join('\n');
}
