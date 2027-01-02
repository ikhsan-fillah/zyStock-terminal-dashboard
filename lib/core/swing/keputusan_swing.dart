/// Label "Keputusan" sesudah TP2 atau SL tersentuh: kolom `keputusan` di tabel
/// `swing_keputusan` (repo ML, `sql/024_swing_keputusan.sql`). Dihitung di
/// database dari closing dan volume hari berikutnya; aplikasi hanya
/// menampilkannya. Murni Dart.
///
/// Label dan aturannya PUTUSAN Ikhsan 23 Des 2026. Ini pembacaan aturan, bukan
/// prediksi dan bukan saran investasi.
library;

import '../format/format_angka.dart';
import '../format/format_tanggal.dart';

/// Label keputusan.
enum LabelKeputusan {
  /// Closing berikutnya belum ada.
  menungguKonfirmasi('menunggu_konfirmasi', 'Menunggu konfirmasi'),

  /// TP2, closing berikutnya naik atau tetap. Selesai.
  targetTercapai('target_tercapai', 'Target tercapai'),

  /// TP2, closing berikutnya turun besar dengan volume besar. Selesai.
  berisikoTurun('berisiko_turun', 'Berisiko turun'),

  /// TP2, closing berikutnya turun kecil dengan volume kecil. Lanjut.
  koreksi('koreksi', 'Koreksi'),

  /// TP2, turun tetapi harga dan volume memberi tanda berbeda, atau rasio
  /// volumenya tidak diketahui. Lanjut.
  belumJelas('belum_jelas', 'Belum jelas'),

  /// Sesudah TP2, closing di bawah TP1. Selesai.
  turunDiBawahTp1('turun_di_bawah_tp1', 'Turun di bawah TP1'),

  /// SL, closing berikutnya naik dan kembali di atas SL. Lanjut.
  pulihSementara('pulih_sementara', 'Pulih sementara'),

  /// SL, closing berikutnya tidak pulih. Selesai.
  rencanaGagal('rencana_gagal', 'Rencana gagal'),

  /// Teks database null atau tidak dikenal; tampil "-", tidak ditebak.
  tidakDikenal(null, teksKosong);

  const LabelKeputusan(this.teksDb, this.nama);

  /// Teks di database; null untuk [tidakDikenal].
  final String? teksDb;

  /// Nama yang tampil.
  final String nama;

  /// Memetakan teks database.
  static LabelKeputusan dariTeks(String? teks) {
    final bersih = teks?.trim();
    for (final l in values) {
      if (l.teksDb != null && l.teksDb == bersih) return l;
    }
    return tidakDikenal;
  }
}

/// Keputusan satu analisa, sama dengan satu baris `swing_keputusan`.
class KeputusanSwing {
  /// Membuat keputusan.
  const KeputusanSwing({
    required this.label,
    this.level,
    this.tanggal,
    this.closing,
    this.persen,
    this.rasioVolume,
    this.selesaiTanggal,
  });

  /// Labelnya.
  final LabelKeputusan label;

  /// Level yang dinilai, teks database: `tp2` atau `sl`.
  final String? level;

  /// Bar yang menghasilkan label; saat menunggu = hari tersentuh.
  final DateTime? tanggal;

  /// Closing yang dinilai; null saat menunggu.
  final double? closing;

  /// Perubahan closing terhadap closing hari tersentuh, dalam persen.
  final double? persen;

  /// Volume dibagi rata-rata 20 bar sebelum hari tersentuh; null bila tidak
  /// bisa dihitung.
  final double? rasioVolume;

  /// Tanggal analisa selesai; null = masih lanjut.
  final DateTime? selesaiTanggal;

  /// Analisa sudah selesai.
  bool get selesai => selesaiTanggal != null;
}

String _tgl(DateTime? t) =>
    t == null ? teksKosong : '${t.day} ${namaBulanSingkat(t.month)}';

/// Alasan label dengan angka sebenarnya, mis. "Closing turun 5,5% pada 22 Des
/// dengan volume 6,4x rata-rata. Analisa selesai." Angka yang tidak ada ditulis
/// "-" (aturan d).
String kalimatKeputusan(KeputusanSwing k) {
  final namaLevel = switch (k.level) {
    'tp2' => 'TP2',
    'sl' => 'SL',
    _ => 'Level',
  };
  if (k.label == LabelKeputusan.tidakDikenal) {
    return 'Keputusan tidak dikenal ($teksKosong).';
  }
  if (k.label == LabelKeputusan.menungguKonfirmasi) {
    return '$namaLevel tersentuh ${_tgl(k.tanggal)}; closing berikutnya belum '
        'ada.';
  }
  final p = k.persen;
  final gerak = !adaNilai(p)
      ? 'berubah $teksKosong'
      : p == 0
      ? 'tetap'
      : '${p! > 0 ? 'naik' : 'turun'} ${formatDesimal(p.abs(), 1)}%';
  final volume = adaNilai(k.rasioVolume)
      ? 'volume ${formatDesimal(k.rasioVolume, 1)}x rata-rata'
      : 'volume dibanding rata-rata $teksKosong';
  final posisi = switch (k.label) {
    LabelKeputusan.turunDiBawahTp1 => ' Harga kembali di bawah TP1.',
    LabelKeputusan.pulihSementara =>
      ' Harga kembali di atas SL, belum tentu bertahan.',
    LabelKeputusan.berisikoTurun => ' Tekanan jualnya besar.',
    _ => '',
  };
  return 'Closing $gerak pada ${_tgl(k.tanggal)} dibanding hari $namaLevel '
      'tersentuh, $volume.$posisi '
      '${k.selesai ? 'Analisa selesai.' : 'Analisa lanjut.'}';
}
