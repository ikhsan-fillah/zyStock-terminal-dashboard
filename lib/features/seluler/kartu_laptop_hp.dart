/// Kartu "analisa di laptop" di HP (PUTUSAN Ikhsan 18 Des 2026): tombol
/// analisa versi B (satu saham, di Detail) dan analisa saham naik tinggi (di
/// Analisa), status antreannya, dan tombol batal. HP hanya mengantrekan; yang
/// menjalankan Claude, memilih saham, dan menyimpan hasil adalah app desktop
/// yang terbuka di laptop.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_status.dart' show waktuSekarangProvider;
import '../../core/format/format_angka.dart';
import '../../data/models/permintaan_laptop.dart';
import '../../data/repositories/permintaan_laptop_repository.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'data_laptop_hp.dart';

/// Berapa lama hasil akhir tetap tampil di kartu (disetujui Ikhsan 18 Des 2026).
const Duration lamaTampilAkhirLaptop = Duration(days: 1);

/// Label status untuk tag.
String labelStatusLaptop(PermintaanLaptop p) => switch (p.status) {
  StatusLaptop.antre => 'Antre di laptop',
  StatusLaptop.berjalan => 'Berjalan di laptop',
  StatusLaptop.menungguPilihan => 'Menunggu pilihan di laptop',
  StatusLaptop.selesai => 'Selesai',
  StatusLaptop.gagal => 'Gagal',
  StatusLaptop.batal => 'Dibatalkan',
  StatusLaptop.kedaluwarsa => 'Kedaluwarsa',
};

/// Nama tahap kerja.
String labelTahapLaptop(TahapLaptop? t) => switch (t) {
  TahapLaptop.ambilData => 'mengambil data',
  TahapLaptop.analisa => 'Claude menganalisa',
  TahapLaptop.periksa => 'memeriksa hasil',
  TahapLaptop.simpan => 'menyimpan',
  null => '-',
};

/// Kalimat penjelas status; nilai yang tidak ada ditulis "-" (aturan d).
String keteranganLaptop(PermintaanLaptop p) {
  final lolos = p.jumlahLolos == null ? '-' : formatInt(p.jumlahLolos);
  final simpan = p.jumlahTersimpan == null ? '-' : formatInt(p.jumlahTersimpan);
  final alasan = (p.alasan == null || p.alasan!.trim().isEmpty)
      ? '-'
      : p.alasan!.trim();
  return switch (p.status) {
    StatusLaptop.antre =>
      'Menunggu app desktop di laptop mengambilnya. Laptop harus menyala dan '
          'app terbuka; permintaan kedaluwarsa bila tidak diambil dalam 12 jam.',
    StatusLaptop.berjalan =>
      'Tahap: ${labelTahapLaptop(p.tahap)}. '
          'Kemajuan: ${p.kemajuan == null || p.kemajuan!.trim().isEmpty ? '-' : p.kemajuan!.trim()}.',
    StatusLaptop.menungguPilihan =>
      p.jenis == JenisLaptop.naik
          ? 'Hasil lolos: $lolos. Pilih yang disimpan di laptop.'
          : 'Pilih di laptop.',
    StatusLaptop.selesai =>
      p.jenis == JenisLaptop.naik
          ? 'Hasil lolos: $lolos, disimpan: $simpan.'
          : 'Hasilnya ada di tab Analisa.',
    StatusLaptop.gagal || StatusLaptop.kedaluwarsa => 'Alasan: $alasan.',
    StatusLaptop.batal => 'Tidak ada yang dijalankan atau disimpan.',
  };
}

/// Kartu satu jenis permintaan. [kode] wajib untuk [JenisLaptop.b].
class KartuLaptopHp extends ConsumerStatefulWidget {
  /// Membuat kartu.
  const KartuLaptopHp({required this.jenis, this.kode, super.key})
    : assert((jenis == JenisLaptop.b) == (kode != null));

  /// Jenis permintaan.
  final JenisLaptop jenis;

  /// Kode saham untuk versi B.
  final String? kode;

  @override
  ConsumerState<KartuLaptopHp> createState() => _KartuLaptopState();
}

class _KartuLaptopState extends ConsumerState<KartuLaptopHp> {
  bool _mengirim = false;
  String? _galat;

  Future<void> _kirim() async {
    setState(() {
      _mengirim = true;
      _galat = null;
    });
    try {
      await ref
          .read(permintaanLaptopProvider.notifier)
          .kirim(widget.jenis, ticker: widget.kode);
    } on KirimLaptopGagal catch (e) {
      _galat = e.pesan;
    } on Object {
      _galat = 'Permintaan tidak terkirim. Coba lagi.';
    }
    if (mounted) setState(() => _mengirim = false);
  }

  Future<void> _batal(String id) async {
    try {
      await ref.read(permintaanLaptopProvider.notifier).batalkan(id);
    } on Object {
      if (mounted) setState(() => _galat = 'Pembatalan gagal. Coba lagi.');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(permintaanLaptopRepositoryProvider) == null) {
      return const SizedBox.shrink();
    }
    final daftar = ref.watch(permintaanLaptopProvider);
    final d = daftar.value;
    final sekarang = ref.watch(waktuSekarangProvider);
    var p = permintaanLaptopTerbaru(
      d ?? const [],
      widget.jenis,
      kode: widget.kode,
    );
    // Yang sudah berakhir lebih dari sehari tidak ditampilkan lagi.
    if (p != null &&
        !p.aktif &&
        sekarang.difference(p.dibuat) >= lamaTampilAkhirLaptop) {
      p = null;
    }
    final naik = widget.jenis == JenisLaptop.naik;
    final judul = naik
        ? 'Analisa naik tinggi di laptop'
        : 'Analisa versi B di laptop';
    final penjelasan = naik
        ? 'Laptop menyaring 5 saham Big akum. atau sinyal Orbit naik. Anda '
              'memilih di laptop mana yang dianalisa Claude dan hasil mana '
              'yang disimpan.'
        : 'Claude di laptop menganalisa ${widget.kode} dan hasilnya disimpan '
              'di tab Analisa. Laptop harus menyala dan app desktop terbuka.';
    final kecil = HurufSeluler.isi(13, warna: WarnaSeluler.teks3);
    final aktif = p != null && p.aktif;

    return KartuSeluler(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(judul, style: HurufSeluler.judul(18)),
          const SizedBox(height: 6),
          Text(
            penjelasan,
            style: HurufSeluler.isi(14, warna: WarnaSeluler.teks2),
          ),
          if (p != null) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: TagSeluler(
                labelStatusLaptop(p),
                latar: _latar(p.status),
                warna: _warna(p.status),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              keteranganLaptop(p),
              style: HurufSeluler.isi(14, warna: WarnaSeluler.teks2),
            ),
          ],
          if (d == null && daftar.hasError) ...[
            const SizedBox(height: 8),
            Text('Daftar permintaan gagal dibaca.', style: kecil),
          ],
          if (_galat != null) ...[
            const SizedBox(height: 8),
            Text(_galat!, style: kecil),
          ],
          const SizedBox(height: 12),
          if (aktif && p.status != StatusLaptop.berjalan)
            TombolPil(
              label: 'Batalkan',
              latar: WarnaSeluler.permukaan2,
              teks: WarnaSeluler.teks,
              lebarPenuh: true,
              onTekan: () => _batal(p!.id),
            )
          else if (aktif)
            const TombolPil(
              label: 'Sedang berjalan di laptop',
              lebarPenuh: true,
              onTekan: null,
            )
          else
            TombolPil(
              label: _mengirim
                  ? 'Mengirim…'
                  : (p == null ? 'Antrekan ke laptop' : 'Antrekan lagi'),
              lebarPenuh: true,
              onTekan: _mengirim ? null : _kirim,
            ),
        ],
      ),
    );
  }

  static Color _latar(StatusLaptop s) => switch (s) {
    StatusLaptop.antre ||
    StatusLaptop.berjalan ||
    StatusLaptop.menungguPilihan => WarnaSeluler.lavender,
    StatusLaptop.selesai => WarnaSeluler.naikTipis,
    StatusLaptop.gagal => WarnaSeluler.turunTipis,
    StatusLaptop.kedaluwarsa => WarnaSeluler.kunyitTipis,
    StatusLaptop.batal => WarnaSeluler.permukaan2,
  };

  static Color _warna(StatusLaptop s) => switch (s) {
    StatusLaptop.antre ||
    StatusLaptop.berjalan ||
    StatusLaptop.menungguPilihan => WarnaSeluler.dasar,
    StatusLaptop.selesai => WarnaSeluler.naik,
    StatusLaptop.gagal => WarnaSeluler.turun,
    StatusLaptop.kedaluwarsa => WarnaSeluler.kunyit,
    StatusLaptop.batal => WarnaSeluler.teks2,
  };
}
