/// Kartu "Analisa naik tinggi" di tab Analisa (artboard 26b; G13: AL6, AL8
/// sampai AL10). HP hanya mengantrekan (PUTUSAN Ikhsan 18 Des 2026); yang
/// menjalankan Claude, memilih saham, dan menyimpan hasil adalah app desktop
/// yang terbuka di laptop.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_status.dart' show waktuSekarangProvider;
import '../../core/format/format_angka.dart';
import '../../core/seluler/analisa_otomatis.dart';
import '../../data/models/permintaan_laptop.dart';
import '../../data/repositories/permintaan_laptop_repository.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'data_laptop_hp.dart';
import 'komponen_ihsg.dart' show teksBesar;
import 'proses_laptop_hp.dart';

/// Berapa lama hasil akhir tetap tampil di kartu (disetujui Ikhsan 18 Des 2026).
const Duration lamaTampilAkhirLaptop = Duration(days: 1);

/// Label status akhir untuk tag.
String labelStatusLaptop(PermintaanLaptop p) => switch (p.status) {
  StatusLaptop.antre => 'Antre di laptop',
  StatusLaptop.berjalan => 'Berjalan di laptop',
  StatusLaptop.menungguPilihan => 'Menunggu pilihan di laptop',
  StatusLaptop.selesai => 'Selesai',
  StatusLaptop.gagal => 'Gagal',
  StatusLaptop.batal => 'Dibatalkan',
  StatusLaptop.kedaluwarsa => 'Kedaluwarsa',
};

/// Kalimat untuk permintaan yang berakhir tanpa hasil (teks lama, AL9).
String keteranganLaptop(PermintaanLaptop p) {
  final alasan = p.alasan?.trim() ?? '';
  return p.status == StatusLaptop.batal
      ? 'Tidak ada yang dijalankan atau disimpan.'
      : 'Alasan: ${alasan.isEmpty ? teksKosong : alasan}.';
}

/// Kartu permintaan yang tidak berhasil, di server atau di laptop.
class KartuGagalHp extends StatelessWidget {
  /// Membuat kartu. [onUlang] null berarti tanpa tombol "Coba lagi".
  const KartuGagalHp({
    required this.tag,
    required this.judul,
    required this.isi,
    this.onUlang,
    super.key,
  });

  /// Tag status.
  final Widget tag;

  /// Judul, bila ada.
  final String? judul;

  /// Penjelasan.
  final String isi;

  /// Mengulang lewat jalur yang sama.
  final VoidCallback? onUlang;

  @override
  Widget build(BuildContext context) => KartuSeluler(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        tag,
        const SizedBox(height: 10),
        if (judul case final j?) ...[
          Text(j, style: HurufSeluler.judul(20)),
          const SizedBox(height: 8),
        ],
        Text(isi, style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2)),
        if (onUlang != null) ...[
          const SizedBox(height: 12),
          TombolPil(
            label: 'Coba lagi',
            latar: WarnaSeluler.permukaan2,
            teks: WarnaSeluler.teks,
            lebarPenuh: true,
            onTekan: onUlang,
          ),
        ],
      ],
    ),
  );
}

/// Kartu analisa naik tinggi.
class KartuNaikHp extends ConsumerStatefulWidget {
  /// Membuat kartu.
  const KartuNaikHp({super.key});

  @override
  ConsumerState<KartuNaikHp> createState() => _KartuNaikState();
}

class _KartuNaikState extends ConsumerState<KartuNaikHp> {
  bool _mengirim = false;
  String? _galat;

  /// Tahap terjauh per permintaan: laporan yang datang terlambat tidak
  /// memundurkan kartu.
  final Map<String, int> _terjauh = {};

  Future<void> _kirim() async {
    setState(() {
      _mengirim = true;
      _galat = null;
    });
    String? galat;
    try {
      await ref.read(permintaanLaptopProvider.notifier).kirim(JenisLaptop.naik);
    } on KirimLaptopGagal catch (e) {
      galat = e.pesan;
    } on Object {
      galat = 'Permintaan tidak terkirim. Coba lagi.';
    }
    if (!mounted) return;
    setState(() {
      _mengirim = false;
      _galat = galat;
    });
  }

  /// AL8: daftar dibaca ulang sesudahnya, jadi yang tampil keadaan
  /// sebenarnya walau laptop lebih dulu mengambil.
  Future<void> _batal(String id) async {
    try {
      await ref.read(permintaanLaptopProvider.notifier).batalkan(id);
    } on Object {
      if (mounted) setState(() => _galat = 'Pembatalan gagal. Coba lagi.');
    }
  }

  Widget _progres(PermintaanLaptop p) {
    final k = math.max(_terjauh[p.id] ?? 0, langkahNaik(p));
    _terjauh[p.id] = k;
    // Jumlah kandidat dari kalimat kemajuan laptop.
    final kandidat = int.tryParse(
      RegExp(r'^(\d+) kandidat').firstMatch(p.kemajuan ?? '')?.group(1) ?? '',
    );
    return KartuProses(
      key: ValueKey('proses-${p.id}'),
      judul: 'Analisa naik tinggi',
      dibuat: p.dibuat,
      tahap: tahapNaik(kandidat: kandidat),
      langkah: k,
      // AL8: hanya saat antre dan saat menunggu pilihan saham.
      onBatal: k == 0 || k == 2 ? () => _batal(p.id) : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(permintaanLaptopRepositoryProvider) == null) {
      return const SizedBox.shrink();
    }
    final daftar = ref.watch(permintaanLaptopProvider);
    final d = daftar.value;
    final sekarang = ref.watch(waktuSekarangProvider);
    var p = permintaanLaptopTerbaru(d ?? const [], JenisLaptop.naik);
    if (p != null && p.aktif) return _progres(p);
    // Yang sudah berakhir lebih dari sehari tidak ditampilkan lagi.
    if (p != null && sekarang.difference(p.dibuat) >= lamaTampilAkhirLaptop) {
      p = null;
    }

    final gagal = p?.status == StatusLaptop.gagal;
    final kosong = gagal && p?.alasan?.trim() == 'tidak ada kandidat';
    final kecil = HurufSeluler.isi(13, warna: WarnaSeluler.teks3);
    String angka(int? n) => n == null ? teksKosong : formatInt(n);
    final keterangan = p != null && p.status == StatusLaptop.selesai
        ? '${angka(p.jumlahTersimpan)} analisa baru disimpan, dari '
              '${angka(p.jumlahLolos)} yang lolos.'
        : 'Dikerjakan di laptop, sampai 5 saham.';

    final teks = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Analisa naik tinggi',
          style: HurufSeluler.isi(17, berat: FontWeight.w800),
        ),
        Text(
          keterangan,
          style: HurufSeluler.isi(14, warna: WarnaSeluler.teks2),
        ),
      ],
    );
    final tombol = TombolPil(
      label: _mengirim
          ? 'Mengirim…'
          : gagal
          ? 'Coba lagi' // AL9
          : 'Mulai',
      tinggi: 48,
      onTekan: _mengirim ? null : _kirim,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (p != null && p.status != StatusLaptop.selesai) ...[
          KartuGagalHp(
            tag: TagSeluler(
              labelStatusLaptop(p),
              latar: gagal ? WarnaSeluler.turunTipis : WarnaSeluler.permukaan2,
              warna: gagal ? WarnaSeluler.turun : WarnaSeluler.teks2,
            ),
            judul: kosong
                ? 'Tidak ada kandidat'
                : gagal
                ? 'Laptop tidak menyelesaikan analisa'
                : null,
            isi: kosong
                ? 'Belum ada saham dengan Big akum. atau sinyal naik. '
                      'Tidak ada yang disimpan.'
                : keteranganLaptop(p),
          ),
          const SizedBox(height: 12),
        ],
        KartuSeluler(
          child: teksBesar(context)
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [teks, const SizedBox(height: 12), tombol],
                )
              : Row(
                  children: [
                    Expanded(child: teks),
                    const SizedBox(width: 14),
                    tombol,
                  ],
                ),
        ),
        for (final s in [
          ?_galat,
          if (d == null && daftar.hasError) 'Daftar permintaan gagal dibaca.',
        ]) ...[const SizedBox(height: 8), Text(s, style: kecil)],
      ],
    );
  }
}
