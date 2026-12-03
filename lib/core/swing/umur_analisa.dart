/// Umur sebuah analisa swing: berapa hari bursa lewat dan berapa harga
/// bergerak sejak analisa. Murni Dart.
library;

import '../format/format_angka.dart';
import '../format/format_tanggal.dart';
import 'status_sentuh.dart';

/// Bar yang dibutuhkan: tanggal dan harga tutup.
typedef TutupHarian = ({DateTime tanggal, double close});

/// Umur analisa.
class UmurAnalisa {
  /// Membuat umur.
  const UmurAnalisa({required this.hariBursa, required this.persenGerak});

  /// Jumlah hari bursa (tanggal bar harga) sesudah tanggal analisa.
  final int hariBursa;

  /// Perubahan harga tutup terbaru terhadap tutup pada tanggal analisa,
  /// dalam persen (1,5 berarti +1,5%).
  final double persenGerak;
}

DateTime _hari(DateTime t) => DateTime.utc(t.year, t.month, t.day);

/// Menghitung umur analisa bertanggal [tanggalAnalisa] dari [bar] (terlama
/// dulu). Hari bursa dihitung dari bar harga, bukan kalender, jadi libur bursa
/// tidak terhitung. Null bila tidak ada bar pada atau sebelum tanggal analisa
/// (harga acuan tidak diketahui; tidak menebak) atau tutupnya tidak positif.
UmurAnalisa? hitungUmurAnalisa({
  required DateTime tanggalAnalisa,
  required List<TutupHarian> bar,
}) {
  final batas = _hari(tanggalAnalisa);
  TutupHarian? acuan;
  final sesudah = <DateTime>{};
  for (final b in bar) {
    final h = _hari(b.tanggal);
    if (h.isAfter(batas)) {
      sesudah.add(h);
    } else {
      acuan = b;
    }
  }
  if (acuan == null || acuan.close <= 0 || !acuan.close.isFinite) return null;
  final terbaru = bar.last.close;
  if (!terbaru.isFinite) return null;
  return UmurAnalisa(
    hariBursa: sesudah.length,
    persenGerak: (terbaru / acuan.close - 1) * 100,
  );
}

/// Peringatan umur analisa, atau null bila umurnya tidak diketahui atau belum
/// ada hari bursa sejak analisa (dibuat pada penutupan terakhir). Memuat angka
/// nyata, bukan teks tetap. Ambang "mulai 1 hari bursa" adalah USULAN.
String? pesanUmurAnalisa(UmurAnalisa? umur) {
  if (umur == null || umur.hariBursa < 1) return null;
  return 'Harga bergerak ${formatPersen(umur.persenGerak, 1)} sejak analisa '
      '(${umur.hariBursa} hari bursa). Cek ulang level sebelum memakainya.';
}

/// Kalimat harga untuk baris status: "Harga ▲ +8,8% sejak analisa (7 hari
/// bursa)." ▲ untuk naik, ▼ untuk turun, ◆ bila tepat nol (tanda +/− dan
/// simbol menyertai warna, aturan f). Null bila umurnya tidak diketahui atau
/// belum ada hari bursa sejak analisa.
String? kalimatHargaSejakAnalisa(UmurAnalisa? umur) {
  if (umur == null || umur.hariBursa < 1) return null;
  final g = umur.persenGerak;
  final panah = g > 0 ? '▲' : (g < 0 ? '▼' : '◆');
  return 'Harga $panah ${formatPersen(g, 1)} sejak analisa '
      '(${umur.hariBursa} hari bursa).';
}

String _tgl(DateTime? t) =>
    t == null ? teksKosong : '${t.day} ${namaBulanSingkat(t.month)}';

String _levelTeks(double? v) {
  if (!adaNilai(v)) return teksKosong;
  return v == v!.roundToDouble() ? formatInt(v) : formatDesimal(v, 2);
}

/// Kalimat rincian satu baris status sentuhan (USULAN, 3 Des 2026). Tanggal
/// tampil pendek ("26 Nov"); tanggal yang tidak ada ditulis "-" (aturan d),
/// tidak ditebak. [levelBatal] null pada ENTRY menambah peringatan bahwa
/// syarat batal belum dicek otomatis. [gapKeterangan] yang tidak dikenal
/// diabaikan.
String kalimatRincianStatus({
  required StatusSentuh status,
  DateTime? entryTanggal,
  DateTime? tp1Tanggal,
  DateTime? tp2Tanggal,
  DateTime? slTanggal,
  DateTime? batalTanggal,
  DateTime? gapTanggal,
  String? gapKeterangan,
  double? levelBatal,
  String? catatan,
}) {
  final inti = switch (status) {
    StatusSentuh.menungguEntry => 'Menunggu harga masuk zona entry.',
    StatusSentuh.entryTersentuh =>
      'Zona entry tersentuh ${_tgl(entryTanggal)}.'
          '${levelBatal == null ? ' Syarat batal belum dicek otomatis.' : ''}',
    StatusSentuh.tp1Tersentuh => 'TP1 tersentuh ${_tgl(tp1Tanggal)}.',
    StatusSentuh.tp2Tersentuh => 'TP2 tersentuh ${_tgl(tp2Tanggal)}.',
    StatusSentuh.slTersentuh => 'SL tersentuh ${_tgl(slTanggal)}.',
    StatusSentuh.terlewat =>
      '${tp1Tanggal == null && tp2Tanggal != null ? 'TP2' : 'TP1'} tersentuh '
          '${_tgl(tp1Tanggal ?? tp2Tanggal)}. Zona entry tidak pernah '
          'tersentuh.',
    StatusSentuh.batalSebelumEntry => switch ((slTanggal, batalTanggal)) {
      (final DateTime sl, _) =>
        'SL tersentuh ${_tgl(sl)} sebelum masuk zona entry.',
      (_, final DateTime batal) =>
        'Penutupan di bawah ${_levelTeks(levelBatal)} pada ${_tgl(batal)} '
            'sebelum masuk zona entry.',
      _ => 'Batal sebelum masuk zona entry (tanggal $teksKosong).',
    },
    StatusSentuh.ambigu =>
      'SL dan target tersentuh di hari yang sama; urutan tidak diketahui dari '
          'data harian.'
          '${catatan == null || catatan.trim().isEmpty ? '' : ' ${catatan.trim()}'}',
    StatusSentuh.kedaluwarsa =>
      'Zona entry tidak tersentuh dalam 10 bar bursa.',
    StatusSentuh.tidakDikenal => 'Status sentuhan tidak dikenal ($teksKosong).',
  };
  final gap = switch (gapKeterangan) {
    'buka_di_bawah_sl' => ' Buka di bawah SL ${_tgl(gapTanggal)}.',
    'buka_di_atas_tp1' => ' Buka di atas TP1 ${_tgl(gapTanggal)}.',
    _ => '',
  };
  return '$inti$gap';
}
