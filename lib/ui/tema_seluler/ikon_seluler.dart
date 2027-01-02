/// Ikon garis app HP, digambar dari jalur SVG kanvas (bidang 24 x 24) tanpa
/// paket tambahan. Ikon bersifat hiasan: makna selalu diberikan oleh teks atau
/// label `Semantics` pemakainya.
library;

import 'package:flutter/widgets.dart';

/// Jenis ikon.
enum JenisIkon {
  /// Garis tren naik (pengganti ▲).
  trenNaik,

  /// Garis tren turun (pengganti ▼).
  trenTurun,

  /// Netral ◆ (diisi penuh).
  netral,

  /// Tab IHSG.
  tabIhsg,

  /// Tab Detail (dua candle).
  tabDetail,

  /// Tab Analisa (sasaran).
  tabAnalisa,

  /// Mata terbuka: tampilkan kata sandi.
  mata,

  /// Mata dicoret: sembunyikan kata sandi.
  mataTutup,

  /// Sinyal dicoret: offline.
  offline,

  /// Panah memutar: coba lagi.
  ulang,

  /// Pintu keluar.
  keluar,

  /// Lonceng: ringkasan malam dan notifikasi.
  lonceng,

  /// Roda gigi: pengaturan.
  gigi,

  /// Panah kembali.
  kembali,

  /// Silang: hapus.
  silang,

  /// Tambah.
  tambah,

  /// Dua lembar: salin.
  salin,

  /// Baterai.
  baterai,

  /// Bulan sabit: malam.
  bulan,

  /// Panah ke kanan: "menjadi".
  menuju,

  /// Bendera: Perhatian.
  bendera,

  /// Kaca pembesar: cari.
  cari,

  /// Empat sudut: layar penuh.
  perbesar,

  /// Gembok: hanya baca.
  gembok,

  /// Centang: baris terpilih.
  centang,

  /// Tanda tanya: arti istilah.
  tanya,

  /// Lingkaran berhuruf "i": penjelasan istilah (UX4b).
  info,

  /// Kurung siku ke kanan: bisa diketuk untuk melihat isinya.
  lanjut,

  /// Panah ke kanan atas: membuka halaman rincian.
  buka,

  /// Panah ke atas: kembali ke atas (DK7).
  keAtas,

  /// Awan: analisa di server (AL1).
  awan,

  /// Laptop: analisa di laptop.
  laptop,

  /// Ponsel: ujung jalur ke laptop.
  ponsel,

  /// Jam: waktu berjalan.
  jam,

  /// Kilau: analisa ulang.
  kilau,

  /// Gelembung percakapan: chat (DK3).
  obrolan,

  /// Gelembung bercentang: jawaban siap.
  obrolanSiap,

  /// Panah ke kiri atas menurut artboard: pertanyaan contoh.
  sarankan,

  /// Kurung siku ke bawah: tutup atau pilih.
  turun,

  /// Jam bulat: riwayat chat.
  riwayat,

  /// Tempat sampah: hapus chat (GB5).
  sampah,

  /// Bingkai gambar: lampiran (CG1).
  gambar,

  /// Kamera.
  kamera,
}

/// Menggambar [jenis] dengan warna [warna] (bawaan: warna teks sekitar).
class IkonSeluler extends StatelessWidget {
  /// Membuat ikon.
  const IkonSeluler(
    this.jenis, {
    this.ukuran = 22,
    this.tebal = 2,
    this.warna,
    super.key,
  });

  /// Jenis ikon.
  final JenisIkon jenis;

  /// Sisi bidang gambar.
  final double ukuran;

  /// Tebal garis pada bidang 24.
  final double tebal;

  /// Warna garis; null mengikuti `DefaultTextStyle`.
  final Color? warna;

  @override
  Widget build(BuildContext context) {
    final pakai =
        warna ??
        DefaultTextStyle.of(context).style.color ??
        IconTheme.of(context).color!;
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(ukuran),
        painter: _PelukisIkon(jenis, pakai, tebal),
      ),
    );
  }
}

class _PelukisIkon extends CustomPainter {
  const _PelukisIkon(this.jenis, this.warna, this.tebal);

  final JenisIkon jenis;
  final Color warna;
  final double tebal;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final garis = Paint()
      ..color = warna
      ..style = PaintingStyle.stroke
      ..strokeWidth = tebal
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (jenis == JenisIkon.netral) {
      final belah = Path()
        ..moveTo(12, 6)
        ..lineTo(19, 12)
        ..lineTo(12, 18)
        ..lineTo(5, 12)
        ..close();
      canvas.drawPath(belah, Paint()..color = warna);
      return;
    }
    for (final jalur in _jalur(jenis)) {
      canvas.drawPath(jalur, garis);
    }
  }

  static List<Path> _jalur(JenisIkon jenis) => switch (jenis) {
    // M2.5 17.5l6-6 4 4L21 7 | M14.5 7H21v6.5
    JenisIkon.trenNaik => [
      Path()
        ..moveTo(2.5, 17.5)
        ..lineTo(8.5, 11.5)
        ..lineTo(12.5, 15.5)
        ..lineTo(21, 7),
      Path()
        ..moveTo(14.5, 7)
        ..lineTo(21, 7)
        ..lineTo(21, 13.5),
    ],
    // M2.5 6.5l6 6 4-4L21 17 | M14.5 17H21v-6.5
    JenisIkon.trenTurun => [
      Path()
        ..moveTo(2.5, 6.5)
        ..lineTo(8.5, 12.5)
        ..lineTo(12.5, 8.5)
        ..lineTo(21, 17),
      Path()
        ..moveTo(14.5, 17)
        ..lineTo(21, 17)
        ..lineTo(21, 10.5),
    ],
    JenisIkon.netral => const [],
    JenisIkon.tabIhsg => [
      Path()
        ..moveTo(3, 17)
        ..lineTo(8, 12)
        ..lineTo(12, 16)
        ..lineTo(20, 7),
      Path()
        ..moveTo(15, 7)
        ..lineTo(20, 7)
        ..lineTo(20, 12),
    ],
    JenisIkon.tabDetail => [
      Path()
        ..moveTo(7, 4)
        ..lineTo(7, 20)
        ..moveTo(17, 4)
        ..lineTo(17, 20),
      Path()
        ..addRRect(RRect.fromLTRBR(4.5, 8, 9.5, 15, const Radius.circular(1))),
      Path()..addRRect(
        RRect.fromLTRBR(14.5, 6, 19.5, 15, const Radius.circular(1)),
      ),
    ],
    JenisIkon.tabAnalisa => [
      Path()..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 8)),
      Path()..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 3)),
    ],
    JenisIkon.mata => [_kelopak(), _pupil()],
    JenisIkon.mataTutup => [
      _kelopak(),
      _pupil(),
      Path()
        ..moveTo(3, 3)
        ..lineTo(21, 21),
    ],
    JenisIkon.offline => [
      Path()
        ..moveTo(2, 8.8)
        ..arcToPoint(const Offset(6.2, 6.2), radius: const Radius.circular(15))
        ..moveTo(22, 8.8)
        ..arcToPoint(
          const Offset(10.7, 5),
          radius: const Radius.circular(15),
          clockwise: false,
        )
        ..moveTo(5, 12.9)
        ..arcToPoint(
          const Offset(10.2, 10.2),
          radius: const Radius.circular(10),
        )
        ..moveTo(19, 12.9)
        ..arcToPoint(
          const Offset(16.6, 11.3),
          radius: const Radius.circular(10),
          clockwise: false,
        )
        ..moveTo(8.5, 16.4)
        ..arcToPoint(const Offset(15.5, 16.4), radius: const Radius.circular(5))
        ..moveTo(12, 20)
        ..lineTo(12.01, 20)
        ..moveTo(3, 3)
        ..lineTo(21, 21),
    ],
    JenisIkon.ulang => [
      Path()
        ..moveTo(20, 11)
        ..arcToPoint(
          const Offset(17.7, 16.7),
          radius: const Radius.circular(8),
          largeArc: true,
          clockwise: false,
        ),
      Path()
        ..moveTo(20, 4)
        ..lineTo(20, 11)
        ..lineTo(13, 11),
    ],
    JenisIkon.keluar => [
      Path()
        ..moveTo(10, 4)
        ..lineTo(5, 4)
        ..lineTo(5, 20)
        ..lineTo(10, 20),
      Path()
        ..moveTo(15, 8)
        ..lineTo(19, 12)
        ..lineTo(15, 16)
        ..moveTo(19, 12)
        ..lineTo(9, 12),
    ],
    JenisIkon.lonceng => [
      Path()
        ..moveTo(6, 16)
        ..lineTo(6, 11)
        ..arcToPoint(const Offset(18, 11), radius: const Radius.circular(6))
        ..lineTo(18, 16)
        ..lineTo(20, 18)
        ..lineTo(4, 18)
        ..close(),
      Path()
        ..moveTo(10, 21)
        ..lineTo(14, 21),
    ],
    JenisIkon.gigi => [
      Path()..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 3)),
      Path()..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 7)),
      Path()
        ..moveTo(12, 2.5)
        ..lineTo(12, 5)
        ..moveTo(12, 19)
        ..lineTo(12, 21.5)
        ..moveTo(2.5, 12)
        ..lineTo(5, 12)
        ..moveTo(19, 12)
        ..lineTo(21.5, 12)
        ..moveTo(5.3, 5.3)
        ..lineTo(7.1, 7.1)
        ..moveTo(16.9, 16.9)
        ..lineTo(18.7, 18.7)
        ..moveTo(5.3, 18.7)
        ..lineTo(7.1, 16.9)
        ..moveTo(16.9, 7.1)
        ..lineTo(18.7, 5.3),
    ],
    JenisIkon.keAtas => [
      Path()
        ..moveTo(12, 19)
        ..lineTo(12, 5)
        ..moveTo(6, 11)
        ..lineTo(12, 5)
        ..lineTo(18, 11),
    ],
    JenisIkon.buka => [
      Path()
        ..moveTo(7, 17)
        ..lineTo(17, 7)
        ..moveTo(8, 7)
        ..lineTo(17, 7)
        ..lineTo(17, 16),
    ],
    JenisIkon.lanjut => [
      Path()
        ..moveTo(9, 5)
        ..lineTo(16, 12)
        ..lineTo(9, 19),
    ],
    JenisIkon.kembali => [
      Path()
        ..moveTo(15, 5)
        ..lineTo(8, 12)
        ..lineTo(15, 19),
    ],
    JenisIkon.silang => [
      Path()
        ..moveTo(6, 6)
        ..lineTo(18, 18)
        ..moveTo(18, 6)
        ..lineTo(6, 18),
    ],
    JenisIkon.tambah => [
      Path()
        ..moveTo(12, 5)
        ..lineTo(12, 19)
        ..moveTo(5, 12)
        ..lineTo(19, 12),
    ],
    JenisIkon.salin => [
      Path()..addRRect(RRect.fromLTRBR(9, 9, 20, 20, const Radius.circular(2))),
      Path()
        ..moveTo(5, 15)
        ..lineTo(4, 15)
        ..lineTo(4, 4)
        ..lineTo(15, 4)
        ..lineTo(15, 5),
    ],
    JenisIkon.baterai => [
      Path()..addRRect(RRect.fromLTRBR(3, 8, 18, 16, const Radius.circular(2))),
      Path()
        ..moveTo(21, 11)
        ..lineTo(21, 13)
        ..moveTo(7, 11)
        ..lineTo(7, 13),
    ],
    JenisIkon.bulan => [
      Path()
        ..moveTo(20, 14.5)
        ..arcToPoint(
          const Offset(9.5, 4),
          radius: const Radius.circular(8),
          largeArc: true,
        )
        ..arcToPoint(
          const Offset(20, 14.5),
          radius: const Radius.circular(7),
          clockwise: false,
        ),
    ],
    JenisIkon.menuju => [
      Path()
        ..moveTo(4, 12)
        ..lineTo(19, 12)
        ..moveTo(13, 6)
        ..lineTo(19, 12)
        ..lineTo(13, 18),
    ],
    JenisIkon.bendera => [
      Path()
        ..moveTo(6, 21)
        ..lineTo(6, 4)
        ..lineTo(18, 4)
        ..lineTo(15, 8.5)
        ..lineTo(18, 13)
        ..lineTo(6, 13),
    ],
    JenisIkon.cari => [
      Path()..addOval(Rect.fromCircle(center: const Offset(11, 11), radius: 6)),
      Path()
        ..moveTo(15.5, 15.5)
        ..lineTo(20, 20),
    ],
    JenisIkon.perbesar => [
      Path()
        ..moveTo(4, 9)
        ..lineTo(4, 4)
        ..lineTo(9, 4)
        ..moveTo(15, 4)
        ..lineTo(20, 4)
        ..lineTo(20, 9)
        ..moveTo(20, 15)
        ..lineTo(20, 20)
        ..lineTo(15, 20)
        ..moveTo(9, 20)
        ..lineTo(4, 20)
        ..lineTo(4, 15),
    ],
    JenisIkon.centang => [
      Path()
        ..moveTo(5, 12.5)
        ..lineTo(9.5, 17)
        ..lineTo(19, 7.5),
    ],
    JenisIkon.tanya => [
      Path()..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 9)),
      Path()
        ..moveTo(9.4, 9.6)
        ..cubicTo(9.6, 6.4, 14.6, 6.4, 14.6, 9.6)
        ..cubicTo(14.6, 11.8, 12, 11.6, 12, 13.6),
      Path()
        ..moveTo(12, 16.8)
        ..lineTo(12.01, 16.8),
    ],
    JenisIkon.info => [
      Path()..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 9)),
      Path()
        ..moveTo(12, 11)
        ..lineTo(12, 16.5)
        ..moveTo(12, 7.8)
        ..lineTo(12.01, 7.8),
    ],
    JenisIkon.gembok => [
      Path()..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(5, 11, 14, 10),
          const Radius.circular(2),
        ),
      ),
      Path()
        ..moveTo(8, 11)
        ..lineTo(8, 8)
        ..arcToPoint(const Offset(16, 8), radius: const Radius.circular(4))
        ..lineTo(16, 11),
    ],
    JenisIkon.awan => [
      Path()
        ..moveTo(7, 18.5)
        ..lineTo(17.5, 18.5)
        ..arcToPoint(
          const Offset(18.1, 10.55),
          radius: const Radius.circular(4),
          clockwise: false,
        )
        ..arcToPoint(
          const Offset(6.2, 11.6),
          radius: const Radius.circular(6.2),
          clockwise: false,
        )
        ..arcToPoint(
          const Offset(7, 18.5),
          radius: const Radius.circular(3.5),
          clockwise: false,
        )
        ..close(),
    ],
    JenisIkon.laptop => [
      Path()
        ..addRRect(RRect.fromLTRBR(5, 5, 19, 15, const Radius.circular(1.5)))
        ..moveTo(2.5, 19)
        ..lineTo(21.5, 19),
    ],
    JenisIkon.ponsel => [
      Path()
        ..addRRect(RRect.fromLTRBR(7, 3, 17, 21, const Radius.circular(2.5)))
        ..moveTo(11, 18)
        ..lineTo(13, 18),
    ],
    JenisIkon.obrolan => [_gelembung()],
    JenisIkon.obrolanSiap => [
      _gelembung(),
      Path()
        ..moveTo(8.5, 10.8)
        ..lineTo(10.9, 13.1)
        ..lineTo(15.5, 8.5),
    ],
    JenisIkon.sarankan => [
      Path()
        ..moveTo(7, 17)
        ..lineTo(7, 8)
        ..lineTo(16, 8)
        ..moveTo(7, 8)
        ..lineTo(18, 19),
    ],
    JenisIkon.turun => [
      Path()
        ..moveTo(7, 10)
        ..lineTo(12, 15)
        ..lineTo(17, 10),
    ],
    JenisIkon.riwayat => [
      Path()..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 8)),
      Path()
        ..moveTo(12, 7.5)
        ..lineTo(12, 12)
        ..lineTo(15, 14),
    ],
    JenisIkon.sampah => [
      Path()
        ..moveTo(5, 7)
        ..lineTo(19, 7)
        ..moveTo(10, 7)
        ..lineTo(10, 5)
        ..lineTo(14, 5)
        ..lineTo(14, 7),
      Path()
        ..moveTo(7, 7)
        ..lineTo(8, 19)
        ..lineTo(16, 19)
        ..lineTo(17, 7),
    ],
    JenisIkon.gambar => [
      Path()..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(3.5, 4.5, 17, 15),
          const Radius.circular(3),
        ),
      ),
      Path()..addOval(Rect.fromCircle(center: const Offset(9, 10), radius: 1.6)),
      Path()
        ..moveTo(5, 18)
        ..lineTo(10, 13)
        ..lineTo(13, 16)
        ..lineTo(16, 13.5)
        ..lineTo(20.5, 17),
    ],
    JenisIkon.kamera => [
      Path()
        ..moveTo(4, 8)
        ..lineTo(7.5, 8)
        ..lineTo(9.5, 5.5)
        ..lineTo(14.5, 5.5)
        ..lineTo(16.5, 8)
        ..lineTo(20, 8)
        ..lineTo(20, 19)
        ..lineTo(4, 19)
        ..close(),
      Path()..addOval(Rect.fromCircle(center: const Offset(12, 13), radius: 3.5)),
    ],
    JenisIkon.kilau => [
      Path()
        ..moveTo(12, 4)
        ..lineTo(13.8, 9.2)
        ..lineTo(19, 11)
        ..lineTo(13.8, 12.8)
        ..lineTo(12, 18)
        ..lineTo(10.2, 12.8)
        ..lineTo(5, 11)
        ..lineTo(10.2, 9.2)
        ..close(),
      Path()
        ..moveTo(19, 16)
        ..lineTo(19, 20)
        ..moveTo(17, 18)
        ..lineTo(21, 18),
    ],
    JenisIkon.jam => [
      Path()
        ..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 8.5)),
      Path()
        ..moveTo(12, 7.5)
        ..lineTo(12, 12)
        ..lineTo(15, 14),
    ],
  };

  // M4 5h16v11.5H11.5L7 20.5v-4H4z
  static Path _gelembung() => Path()
    ..moveTo(4, 5)
    ..lineTo(20, 5)
    ..lineTo(20, 16.5)
    ..lineTo(11.5, 16.5)
    ..lineTo(7, 20.5)
    ..lineTo(7, 16.5)
    ..lineTo(4, 16.5)
    ..close();

  static Path _kelopak() => Path()
    ..moveTo(2, 12)
    ..cubicTo(2, 12, 5.5, 5, 12, 5)
    ..cubicTo(18.5, 5, 22, 12, 22, 12)
    ..cubicTo(22, 12, 18.5, 19, 12, 19)
    ..cubicTo(5.5, 19, 2, 12, 2, 12)
    ..close();

  static Path _pupil() =>
      Path()..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 3));

  @override
  bool shouldRepaint(_PelukisIkon lama) =>
      lama.jenis != jenis || lama.warna != warna || lama.tebal != tebal;
}
