/// Baris harga siang (SG1). Kolom dari `sql/031_harga_siang.sql` dan
/// `sql/032_harga_siang_5_menit.sql`. Harga Yahoo yang terlambat, bukan harga
/// resmi penutupan. Aplikasi hanya membaca.
library;

import 'json_helper.dart';

/// Satu baris `harga_siang`: harga terakhir satu saham.
class HargaSiang {
  const HargaSiang({
    required this.kode,
    required this.tanggal,
    required this.waktuHarga,
    required this.buka,
    required this.tinggi,
    required this.rendah,
    required this.harga,
    required this.volume,
    required this.janggal,
    required this.diambil,
    this.tutupKemarin,
    this.persen,
  });

  factory HargaSiang.fromJson(Map<String, dynamic> json) {
    final p = PembacaJson(tabel, json);
    return HargaSiang(
      kode: p.teks('kode'),
      tanggal: p.tanggal('tanggal'),
      waktuHarga: _waktu(p, 'waktu_harga'),
      buka: p.desimal('buka'),
      tinggi: p.desimal('tinggi'),
      rendah: p.desimal('rendah'),
      harga: p.desimal('harga'),
      volume: p.bulat('volume'),
      tutupKemarin: p.desimalOpsional('tutup_kemarin'),
      persen: p.desimalOpsional('persen'),
      janggal: p.boolOpsional('janggal') ?? false,
      diambil: _waktu(p, 'diambil'),
    );
  }

  static const String tabel = 'harga_siang';

  static const String kolomSelect =
      'kode, tanggal, waktu_harga, buka, tinggi, rendah, harga, volume, '
      'tutup_kemarin, persen, janggal, diambil';

  final String kode;
  final DateTime tanggal;

  /// Waktu harga menurut sumber.
  final DateTime waktuHarga;

  final double buka;
  final double tinggi;
  final double rendah;
  final double harga;

  /// Lembar, sejak pembukaan.
  final int volume;

  final double? tutupKemarin;
  final double? persen;
  final bool janggal;
  final DateTime diambil;
}

/// Satu baris `harga_siang_potret`.
class PotretSiang {
  const PotretSiang({
    required this.kode,
    required this.waktuHarga,
    required this.tinggi,
    required this.rendah,
    required this.harga,
    required this.volume,
  });

  factory PotretSiang.fromJson(Map<String, dynamic> json) {
    final p = PembacaJson(tabel, json);
    return PotretSiang(
      kode: p.teks('kode'),
      waktuHarga: _waktu(p, 'waktu_harga'),
      tinggi: p.desimal('tinggi'),
      rendah: p.desimal('rendah'),
      harga: p.desimal('harga'),
      volume: p.bulat('volume'),
    );
  }

  static const String tabel = 'harga_siang_potret';

  static const String kolomSelect =
      'kode, waktu_harga, tinggi, rendah, harga, volume';

  final String kode;
  final DateTime waktuHarga;
  final double tinggi;
  final double rendah;
  final double harga;
  final int volume;
}

/// Satu baris `harga_siang_putaran`: catatan satu pengambilan.
class PutaranSiang {
  const PutaranSiang({
    required this.id,
    required this.dikirim,
    required this.diminta,
    required this.belum,
    required this.lingkup,
    this.diolah,
    this.berhasil,
    this.hariIni,
    this.gagal,
  });

  factory PutaranSiang.fromJson(Map<String, dynamic> json) {
    final p = PembacaJson(tabel, json);
    return PutaranSiang(
      id: p.bulat('id'),
      dikirim: _waktu(p, 'dikirim'),
      diolah: p.waktuOpsional('diolah'),
      diminta: p.bulat('diminta'),
      berhasil: p.bulatOpsional('berhasil'),
      hariIni: p.bulatOpsional('hari_ini'),
      gagal: p.bulatOpsional('gagal'),
      belum: [for (final k in p.daftarOpsional('belum') ?? const []) '$k'],
      lingkup: p.teksOpsional('lingkup') ?? 'semua',
    );
  }

  static const String tabel = 'harga_siang_putaran';

  static const String kolomSelect =
      'id, dikirim, diolah, diminta, berhasil, hari_ini, gagal, belum, lingkup';

  final int id;
  final DateTime dikirim;

  /// Null selama jawabannya belum diolah.
  final DateTime? diolah;

  final int diminta;
  final int? berhasil;
  final int? hariIni;
  final int? gagal;

  /// Saham tanpa harga hari ini pada putaran ini.
  final List<String> belum;

  /// `semua` atau `watchlist` (hanya saham pilihan).
  final String lingkup;
}

DateTime _waktu(PembacaJson p, String kolom) =>
    p.waktuOpsional(kolom) ?? (throw ParsingGalat(p.tabel, kolom, 'wajib ada'));
