/// Bagian prompt analisa swing versi B yang memuat level dan pola dari tab
/// Teknikal saham (tahap AB2). Murni Dart: hanya menerima data polos; hasil
/// hitungan tab dipetakan oleh pemanggil (`core/` tidak mengimpor `features/`).
///
/// Data yang tidak ada ditulis "-" beserta alasannya, hitungan yang berjalan
/// tetapi tidak menemukan apa pun ditulis "tidak ada" (CLAUDE.md aturan d).
library;

import '../../format/format_angka.dart';
import '../../status/freshness_status.dart';
import 'penyusun_prompt.dart' show isoTanggalB;

/// Isi satu butir: datanya ada ([data]) atau tidak ada ([alasan]).
class IsiTeknikalB<T> {
  /// Hitungan berjalan; [data] hasilnya (boleh kosong).
  const IsiTeknikalB.ada(T this.data) : alasan = null;

  /// Data tidak ada (data kurang, galat, atau dimatikan).
  const IsiTeknikalB.tidakAdaData(String this.alasan) : data = null;

  /// Null bila [alasan] terisi.
  final T? data;

  /// Alasan singkat data tidak ada; null bila datanya ada.
  final String? alasan;

  /// Apakah hitungannya tersedia.
  bool get tersedia => alasan == null;
}

/// Satu level support atau resist.
class LevelSrTeknikalB {
  /// Membuat level.
  const LevelSrTeknikalB(this.harga, this.sentuhan);

  /// Harga level.
  final double harga;

  /// Banyak pivot yang digabung.
  final int sentuhan;
}

/// Support dan resist swing, masing-masing terdekat dulu.
class SrTeknikalB {
  /// Membuat S/R.
  const SrTeknikalB({required this.support, required this.resist});

  /// Level di bawah harga.
  final List<LevelSrTeknikalB> support;

  /// Level di atas harga.
  final List<LevelSrTeknikalB> resist;
}

/// Satu level Fibonacci.
class LevelFiboTeknikalB {
  /// Membuat level.
  const LevelFiboTeknikalB(this.persen, this.harga);

  /// 0 sampai 100.
  final double persen;

  /// Harga level.
  final double harga;
}

/// Ayunan pivot yang dipakai Fibonacci beserta level-levelnya.
class FiboTeknikalB {
  /// Membuat Fibonacci.
  const FiboTeknikalB({
    required this.naik,
    required this.tanggalAwal,
    required this.hargaAwal,
    required this.tanggalAkhir,
    required this.hargaAkhir,
    required this.level,
  });

  /// Ayunan naik (true) atau turun.
  final bool naik;

  /// Tanggal awal ayunan.
  final DateTime tanggalAwal;

  /// Harga awal ayunan.
  final double hargaAwal;

  /// Tanggal ujung ayunan.
  final DateTime tanggalAkhir;

  /// Harga ujung ayunan.
  final double hargaAkhir;

  /// Level urut persen.
  final List<LevelFiboTeknikalB> level;
}

/// Satu pola, teksnya sama dengan yang tampil di tab.
class PolaTeknikalB {
  /// Membuat pola.
  const PolaTeknikalB({
    required this.nama,
    required this.arah,
    this.keyakinan,
    this.barLalu,
  });

  /// Nama pola.
  final String nama;

  /// Teks arah (bentuk dan kata, aturan f).
  final String arah;

  /// Teks keyakinan; null bila kondisinya tanpa keyakinan.
  final String? keyakinan;

  /// Teks "hari ini" atau "N bar lalu"; null bila tidak berlaku.
  final String? barLalu;
}

/// Seluruh data Teknikal saham untuk prompt satu saham.
class TeknikalPromptB {
  /// Membuat data.
  const TeknikalPromptB({
    required this.status,
    required this.sr,
    required this.fibo,
    required this.bentukHarga,
    required this.candlestick,
  });

  /// Status data hitungan tab.
  final FreshnessStatus status;

  /// Support dan resist swing.
  final IsiTeknikalB<SrTeknikalB> sr;

  /// Fibonacci; `ada(null)` = tidak ada ayunan pivot sedikitnya 4%.
  final IsiTeknikalB<FiboTeknikalB?> fibo;

  /// Pola kategori Bentuk harga; daftar kosong = tidak ada.
  final IsiTeknikalB<List<PolaTeknikalB>> bentukHarga;

  /// Pola kategori Candlestick; daftar kosong = tidak ada.
  final IsiTeknikalB<List<PolaTeknikalB>> candlestick;
}

/// Bagian prompt Teknikal saham, diakhiri baris baru. [tutup] = harga tutup
/// pada tanggal acuan, dasar jarak persen tiap level.
String bagianTeknikalB(TeknikalPromptB data, {required double tutup}) {
  final b = StringBuffer()
    ..writeln('## Level dan pola dari tab Teknikal saham (dihitung app)')
    ..writeln(
      '- Support swing (terdekat dulu): '
      '${_teksLevel(data.sr, (s) => s.support, tutup)}.',
    )
    ..writeln(
      '- Resist swing (terdekat dulu): '
      '${_teksLevel(data.sr, (s) => s.resist, tutup)}.',
    )
    ..writeln('- Fibonacci: ${_teksFibo(data.fibo)}.')
    ..writeln('- Pola Bentuk harga: ${_teksPola(data.bentukHarga)}.')
    ..writeln('- Pola Candlestick: ${_teksPola(data.candlestick)}.');
  return b.toString();
}

/// Ringkasan untuk baris pemeriksaan data, mis. "S/R 2+2 · Fibo ada ·
/// 3 pola" (angka S/R = support+resist). "-" bila tidak ada data sama sekali.
/// Bentuk teks saat hanya sebagian data ada adalah USULAN.
String ringkasanTeknikalB(TeknikalPromptB data) {
  final pola = [data.bentukHarga, data.candlestick];
  final adaPola = pola.where((p) => p.tersedia);
  if (!data.sr.tersedia && !data.fibo.tersedia && adaPola.isEmpty) {
    return teksKosong;
  }

  final sr = data.sr.data;
  final jumlahSr = sr == null
      ? teksKosong
      : '${formatInt(sr.support.length)}+${formatInt(sr.resist.length)}';
  final fibo = !data.fibo.tersedia
      ? teksKosong
      : (data.fibo.data == null ? 'tidak ada' : 'ada');
  final banyak = adaPola.fold(0, (n, p) => n + p.data!.length);
  final teksPola = adaPola.isEmpty
      ? 'pola $teksKosong'
      : '${formatInt(banyak)} pola'
            '${adaPola.length < pola.length ? ' (sebagian)' : ''}';
  return 'S/R $jumlahSr · Fibo $fibo · $teksPola';
}

String _takAda(String alasan) => '$teksKosong ($alasan)';

String _teksLevel(
  IsiTeknikalB<SrTeknikalB> isi,
  List<LevelSrTeknikalB> Function(SrTeknikalB) sisi,
  double tutup,
) {
  final alasan = isi.alasan;
  if (alasan != null) return _takAda(alasan);
  final level = sisi(isi.data!);
  if (level.isEmpty) return 'tidak ada';
  return [
    for (final l in level)
      '${formatHarga(l.harga)} (${formatInt(l.sentuhan)} sentuhan, '
          '${_jarak(l.harga, tutup)})',
  ].join('; ');
}

String _jarak(double level, double tutup) =>
    formatPersen(tutup > 0 ? (level - tutup) / tutup * 100 : null, 1);

String _teksFibo(IsiTeknikalB<FiboTeknikalB?> isi) {
  final alasan = isi.alasan;
  if (alasan != null) return _takAda(alasan);
  final f = isi.data;
  if (f == null) return 'tidak ada ayunan pivot sedikitnya 4%';
  final level = [
    for (final l in f.level)
      '${_persenLevel(l.persen)} ${formatHarga(l.harga)}',
  ].join('; ');
  return 'ayunan ${f.naik ? 'naik' : 'turun'} '
      '${isoTanggalB(f.tanggalAwal)} ${formatHarga(f.hargaAwal)} ke '
      '${isoTanggalB(f.tanggalAkhir)} ${formatHarga(f.hargaAkhir)}. '
      'Level $level';
}

/// "0%", "23,6%", "50%".
String _persenLevel(double p) =>
    '${formatDesimal(p, p == p.roundToDouble() ? 0 : 1)}%';

String _teksPola(IsiTeknikalB<List<PolaTeknikalB>> isi) {
  final alasan = isi.alasan;
  if (alasan != null) return _takAda(alasan);
  final pola = isi.data!;
  if (pola.isEmpty) return 'tidak ada';
  return [
    for (final p in pola)
      '${p.nama} (${[p.arah, ?p.keyakinan, ?p.barLalu].join(', ')})',
  ].join('; ');
}
