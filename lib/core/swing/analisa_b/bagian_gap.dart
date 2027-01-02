/// Bagian prompt "Gap harga yang belum tertutup" (prompt v3). Murni Dart.
///
/// Gap dihitung app dari bar harian (`core/indikator/gap_harga.dart`), jadi
/// Claude tidak perlu memindai tabel harga. Jarak ke tiap gap dihitung app
/// dari tutup acuan, bukan oleh Claude. Gap hanya petunjuk, bukan kepastian
/// (`docs/2026-12-16/ukur-gap-5-tahun.md`).
///
/// USULAN (v3): jumlah gap yang ditampilkan 3 di bawah dan 2 di atas tutup.
library;

import '../../format/format_angka.dart';
import '../../indikator/gap_harga.dart';
import 'penyusun_prompt.dart' show isoTanggalB;

/// Banyak gap di bawah tutup yang masuk prompt (USULAN).
const int maksGapDibawahPrompt = 3;

/// Banyak gap di atas tutup yang masuk prompt (USULAN).
const int maksGapDiatasPrompt = 2;

/// Teks bagian gap untuk [semua] gap yang belum tertutup (terlama dulu) dan
/// [tutup] acuan. [jumlahBar] = banyak bar yang diperiksa (untuk kalimat
/// "dalam N bar terakhir"). Diakhiri baris baru.
String bagianGapB(
  List<GapHarga> semua, {
  required double tutup,
  required int jumlahBar,
}) {
  final pilihan = pilihGapTerdekat(
    semua,
    tutup,
    maksDibawah: maksGapDibawahPrompt,
    maksDiatas: maksGapDiatasPrompt,
  );
  final periksa = jumlahBar < riwayatGapBawaan ? jumlahBar : riwayatGapBawaan;
  final b = StringBuffer()
    ..writeln('## Gap harga yang belum tertutup (dihitung app)')
    ..writeln(
      '- Gap = loncatan harga antar hari tanpa transaksi di zona itu; hanya '
      'gap sebesar ${formatDesimal(gapMinimalBawaan * 100, 0)}% atau lebih '
      'yang dihitung, dari $periksa bar terakhir. Gap yang sudah tertutup '
      'tidak ditulis. Jarak dihitung dari tutup acuan ${formatInt(tutup)}.',
    );
  if (pilihan.dibawah.isEmpty && pilihan.diatas.isEmpty) {
    b.writeln(
      '- Tidak ada gap sebesar itu yang masih terbuka dalam $periksa bar '
      'terakhir.',
    );
    return b.toString();
  }
  _tulisSisi(b, 'Di bawah tutup', pilihan.dibawah, tutup);
  _tulisSisi(b, 'Di atas tutup', pilihan.diatas, tutup);
  return b.toString();
}

void _tulisSisi(
  StringBuffer b,
  String judul,
  List<GapHarga> daftar,
  double tutup,
) {
  if (daftar.isEmpty) {
    b.writeln('- $judul: tidak ada gap yang masih terbuka.');
    return;
  }
  b.writeln('- $judul (terdekat dulu):');
  for (var i = 0; i < daftar.length; i++) {
    final g = daftar[i];
    final jarak = g.jarakDari(tutup).abs() * 100;
    final posisi = g.bawah <= tutup && tutup <= g.atas
        ? 'tutup berada di dalam zona'
        : '${formatDesimal(jarak, 1)}% '
              '${g.atas < tutup ? 'di bawah' : 'di atas'} tutup';
    final sisa = g.sebagian
        ? ', sisa zona ${formatInt(g.bawah)} sampai ${formatInt(g.atas)}'
        : '';
    b.writeln(
      '  ${i + 1}. Gap ${g.naik ? 'naik' : 'turun'} ${g.kelas.label} '
      '${formatDesimal(g.ukuran * 100, 1)}%: zona ${formatInt(g.bawahAsli)} '
      'sampai ${formatInt(g.atasAsli)}$sisa, terbuka sejak '
      '${isoTanggalB(g.tanggal)}, $posisi.',
    );
  }
}
