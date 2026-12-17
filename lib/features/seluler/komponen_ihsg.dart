/// Susunan bersama bagian-bagian tab IHSG: judul bagian, kartu keadaan (memuat,
/// kosong, dimatikan, gagal), dan dua kolom yang menumpuk saat teks besar.
library;

import 'package:flutter/material.dart';

import '../../core/status/freshness_status.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';

/// Teks sistem besar: susunan dua kolom ditumpuk (artboard 17).
bool teksBesar(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(15) > 22;

/// Warna bentuk status di atas latar gelap.
Color warnaStatus(FreshnessStatus s) => switch (s) {
  FreshnessStatus.segar => WarnaSeluler.naik,
  FreshnessStatus.sebagian || FreshnessStatus.basi => WarnaSeluler.kunyit,
  FreshnessStatus.kosong || FreshnessStatus.dimatikan => WarnaSeluler.teks3,
};

/// Satu bagian: judul, keterangan di kanan, status (bentuk dan nama), isi.
class BagianIhsg extends StatelessWidget {
  /// Membuat bagian.
  const BagianIhsg({
    required this.judul,
    required this.child,
    this.keterangan,
    this.status,
    this.aksi,
    super.key,
  });

  /// Judul bagian.
  final String judul;

  /// Keterangan kecil, mis. tanggal data (R21).
  final String? keterangan;

  /// Tombol di kanan judul, menggantikan keterangan dan status.
  final Widget? aksi;

  /// Status data bagian.
  final FreshnessStatus? status;

  /// Isi.
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      KepalaBagianIhsg(
        judul: judul,
        keterangan: keterangan,
        status: status,
        aksi: aksi,
      ),
      const SizedBox(height: BentukSeluler.antarKartu),
      child,
    ],
  );
}

/// Judul bagian beserta keterangan dan status di kanannya. Dipisah dari
/// [BagianIhsg] supaya bagian berdaftar panjang bisa memecah isinya menjadi
/// butir yang dibangun malas (REV8).
class KepalaBagianIhsg extends StatelessWidget {
  /// Membuat kepala.
  const KepalaBagianIhsg({
    required this.judul,
    this.keterangan,
    this.status,
    this.aksi,
    super.key,
  });

  /// Judul bagian.
  final String judul;

  /// Keterangan kecil.
  final String? keterangan;

  /// Tombol di kanan judul, menggantikan keterangan dan status.
  final Widget? aksi;

  /// Status data bagian.
  final FreshnessStatus? status;

  @override
  Widget build(BuildContext context) {
    final gaya = HurufSeluler.isi(
      13,
      berat: FontWeight.w600,
      warna: WarnaSeluler.teks3,
    );
    final s = status;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: 12,
      runSpacing: 4,
      children: [
        Semantics(
          header: true,
          child: Text(
            judul,
            style: HurufSeluler.judul(24, berat: FontWeight.w700),
          ),
        ),
        if (aksi != null)
          aksi!
        else if (keterangan != null || s != null)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (s != null) ...[
                BentukStatus(s, warna: warnaStatus(s)),
                const SizedBox(width: 5),
              ],
              Flexible(
                child: Text(
                  [?keterangan, if (s != null) namaStatus(s)].join(', '),
                  style: gaya,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// Kartu tanpa data: "-", penjelasan, dan tombol coba lagi bila gagal.
class KartuKeadaan extends StatelessWidget {
  /// Membuat kartu.
  const KartuKeadaan(
    this.pesan, {
    this.judul,
    this.onCoba,
    this.aksi = const [],
    super.key,
  });

  /// Penjelasan.
  final String pesan;

  /// Judul pengganti "-" (mis. "Belum ada saham").
  final String? judul;

  /// Mencoba lagi; null berarti tanpa tombol.
  final VoidCallback? onCoba;

  /// Tombol jalan keluar di bawah penjelasan.
  final List<Widget> aksi;

  @override
  Widget build(BuildContext context) => KartuSeluler(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          judul ?? '-',
          style: HurufSeluler.judul(24, berat: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(pesan, style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2)),
        if (onCoba != null) ...[
          const SizedBox(height: 14),
          TombolPil(label: 'Coba lagi', ikon: JenisIkon.ulang, onTekan: onCoba),
        ],
        if (aksi.isNotEmpty) ...[
          const SizedBox(height: 14),
          Wrap(spacing: 8, runSpacing: 8, children: aksi),
        ],
      ],
    ),
  );
}

/// Balok memuat.
class KartuTunggu extends StatelessWidget {
  /// Membuat balok.
  const KartuTunggu({this.tinggi = 120, super.key});

  /// Tinggi minimum.
  final double tinggi;

  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(minHeight: tinggi),
    padding: const EdgeInsets.all(20),
    alignment: Alignment.centerLeft,
    decoration: BoxDecoration(
      color: WarnaSeluler.permukaan,
      borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
    ),
    child: Text(
      'Memuat…',
      style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
    ),
  );
}

/// Dua kartu berdampingan setinggi yang sama; ditumpuk saat teks besar.
/// Anaknya tidak boleh memakai `LayoutBuilder`.
class DuaKolom extends StatelessWidget {
  /// Membuat susunan.
  const DuaKolom({
    required this.kiri,
    required this.kanan,
    this.bobotKiri = 1,
    this.bobotKanan = 1,
    super.key,
  });

  /// Kartu kiri.
  final Widget kiri;

  /// Kartu kanan; null menyisakan ruang kosong.
  final Widget? kanan;

  /// Bobot lebar kiri.
  final int bobotKiri;

  /// Bobot lebar kanan.
  final int bobotKanan;

  @override
  Widget build(BuildContext context) {
    if (teksBesar(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          kiri,
          if (kanan != null) ...[
            const SizedBox(height: BentukSeluler.antarKartu),
            kanan!,
          ],
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: bobotKiri, child: kiri),
          const SizedBox(width: BentukSeluler.antarKartu),
          Expanded(flex: bobotKanan, child: kanan ?? const SizedBox.shrink()),
        ],
      ),
    );
  }
}

/// Garis tepi putus-putus untuk kartu yang datanya kosong.
class GarisPutus extends CustomPainter {
  /// Membuat pelukis.
  const GarisPutus({
    this.radius = BentukSeluler.radiusKartu,
    this.warna = WarnaSeluler.permukaan3,
  });

  /// Warna garis.
  final Color warna;

  /// Radius sudut.
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final cat = Paint()
      ..color = warna
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final tepi = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1),
          Radius.circular(radius),
        ),
      );
    for (final m in tepi.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 14) {
        canvas.drawPath(m.extractPath(d, d + 8), cat);
      }
    }
  }

  @override
  bool shouldRepaint(GarisPutus lama) =>
      lama.radius != radius || lama.warna != warna;
}
