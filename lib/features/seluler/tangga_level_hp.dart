/// Tangga level di Rincian (artboard 6): hanya baca. Disusun menurut harga;
/// bila level berdekatan, jaraknya direnggangkan supaya labelnya terbaca,
/// urutannya tetap. R:R dihitung dengan fungsi yang sama dengan desktop.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/format_angka.dart';
import '../../core/seluler/detail_saham.dart';
import '../../core/seluler/teks_ringkasan.dart';
import '../../core/swing/hitung_rr.dart';
import '../../core/swing/rencana_level.dart';
import '../../data/models/swing_analisa.dart';
import '../../data/models/swing_status.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'keadaan_notifikasi.dart';
import 'komponen_analisa_hp.dart';
import 'komponen_ihsg.dart';
import '../../core/seluler/istilah.dart';
import 'lembar_istilah.dart';

/// Kartu "Tangga level".
class TanggaLevelHp extends ConsumerWidget {
  /// Membuat kartu.
  const TanggaLevelHp({
    required this.analisa,
    required this.status,
    required this.tutup,
    super.key,
  });

  /// Analisa.
  final SwingAnalisa analisa;

  /// Baris status, bila ada (untuk tanda mendekati).
  final SwingStatus? status;

  /// Harga tutup terakhir.
  final double? tutup;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = analisa.saran;
    final rr = level == null
        ? null
        : hitungRR(
            zonaBawah: level.zonaBawah,
            zonaAtas: level.zonaAtas,
            sl: level.sl,
            tp1: level.tp1,
            tp2: level.tp2,
          );
    final s = status;
    final kotakRr = _Kotak(
      judul: 'R : R ke TP1',
      istilah: Istilah.rr,
      isi: switch (rr) {
        RRValid(:final rr1) => '1 : ${formatDesimal(rr1, 1)}',
        _ => teksKosong,
      },
      keterangan: switch (rr) {
        RRValid(:final rr2) => 'ke TP2 1 : ${formatDesimal(rr2, 1)}',
        RRGalat(:final pesan) => pesan,
        null => 'Level belum lengkap, R:R tidak dihitung.',
      },
    );
    final dekat =
        s != null &&
        dekatAmbang(analisa, s, tutup, ref.watch(ambangMendekatiProvider));
    final jarak = dekat ? jarakLevel(analisa, s, tutup) : null;
    final kotakDekat = dekat
        ? _Kotak(
            judul: jarak == null
                ? 'Mendekati level'
                : 'Mendekati ${namaLevelKalimat(jarak.nama)}',
            isi: jarak == null
                ? teksKosong
                : '${formatDesimal(jarak.persen, 1)}% lagi',
            kunyit: true,
          )
        : null;

    return KartuSeluler(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Tangga level',
                  style: HurufSeluler.judul(20, berat: FontWeight.w700),
                ),
              ),
              const TagSeluler(
                'Baca saja',
                depan: IkonSeluler(
                  JenisIkon.gembok,
                  ukuran: 14,
                  warna: WarnaSeluler.teks2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (level == null || teksBesar(context))
            _Daftar(analisa: analisa, tutup: tutup)
          else
            _Tangga(level: level, harga: tutup),
          const SizedBox(height: 12),
          if (kotakDekat == null)
            kotakRr
          else
            DuaKolom(kiri: kotakRr, kanan: kotakDekat),
        ],
      ),
    );
  }
}

class _Kotak extends StatelessWidget {
  const _Kotak({
    required this.judul,
    required this.isi,
    this.keterangan,
    this.kunyit = false,
    this.istilah,
  });

  /// Istilah yang dijelaskan lewat ikon info di pojok kanan atas (UX4b).
  final Istilah? istilah;

  final String judul;
  final String isi;
  final String? keterangan;
  final bool kunyit;

  @override
  Widget build(BuildContext context) {
    final warna = kunyit ? WarnaSeluler.kunyit : WarnaSeluler.teks;
    final kotak = MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: kunyit ? WarnaSeluler.kunyitTipis : WarnaSeluler.permukaan2,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (kunyit) ...[
                  IkonSeluler(JenisIkon.bendera, ukuran: 14, warna: warna),
                  const SizedBox(width: 5),
                ],
                Flexible(
                  child: Text(
                    judul,
                    style: HurufSeluler.isi(
                      13,
                      berat: FontWeight.w700,
                      warna: kunyit ? warna : WarnaSeluler.teks3,
                    ),
                  ),
                ),
              ],
            ),
            Text(isi, style: HurufSeluler.judul(24, warna: warna)),
            if (keterangan != null)
              Text(
                keterangan!,
                style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
              ),
          ],
        ),
      ),
    );
    return istilah == null
        ? kotak
        : DenganInfoIstilah(istilah: istilah!, child: kotak);
  }
}

/// Bentuk baris: teks besar atau level yang tidak lengkap.
class _Daftar extends StatelessWidget {
  const _Daftar({required this.analisa, required this.tutup});

  final SwingAnalisa analisa;
  final double? tutup;

  @override
  Widget build(BuildContext context) {
    final a = analisa;
    final zona = a.zonaBawah == null && a.zonaAtas == null
        ? teksKosong
        : '${teksHarga(a.zonaBawah)} sampai ${teksHarga(a.zonaAtas)}';
    return Column(
      children: [
        for (final (nama, nilai, warna) in [
          ('TP2', teksHarga(a.tp2), WarnaSeluler.naik),
          ('TP1', teksHarga(a.tp1), WarnaSeluler.naik),
          ('Harga', teksHarga(tutup), WarnaSeluler.teks),
          ('Zona entry', zona, WarnaSeluler.lavender),
          ('SL', teksHarga(a.sl), WarnaSeluler.turun),
        ])
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 12,
                children: [
                  Text(
                    nama,
                    style: HurufSeluler.isi(
                      15,
                      berat: FontWeight.w800,
                      warna: warna,
                    ),
                  ),
                  Text(
                    nilai,
                    style: HurufSeluler.judul(20, berat: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Posisi tegak tiap baris dan penanda harga di tangga setinggi [tinggi].
/// Baris yang berdekatan direnggangkan; harga disisipkan di antara dua baris
/// yang mengapitnya menurut nilainya, supaya urutannya tidak pernah salah.
({List<double> baris, double? harga}) posisiTangga(
  RencanaLevel l, {
  required double? harga,
  required double tinggi,
  required double jarak,
}) {
  const tepi = 24.0;
  final nilai = [l.tp2, l.tp1, (l.zonaAtas + l.zonaBawah) / 2, l.sl];
  final semua = [...nilai, ?harga];
  final atas = semua.reduce(math.max);
  final rentang = math.max(atas - semua.reduce(math.min), 1e-9);
  double y(double v) => tepi + (atas - v) / rentang * (tinggi - 2 * tepi);
  final baris = susunLabel(
    [for (final v in nilai) y(v)],
    tinggi: jarak,
    atas: 0,
    bawah: tinggi,
  );
  if (harga == null) return (baris: baris, harga: null);

  // Titik acuan (nilai, posisi) dari yang tertinggi.
  final acuan = [for (var i = 0; i < 4; i++) (nilai[i], baris[i])]
    ..sort((a, b) => b.$1.compareTo(a.$1));
  double posisi;
  if (harga >= acuan.first.$1) {
    posisi = math.max(y(harga), tepi / 2);
    posisi = math.min(posisi, acuan.first.$2 - jarak / 2);
  } else if (harga <= acuan.last.$1) {
    posisi = math.max(y(harga), acuan.last.$2 + jarak / 2);
  } else {
    var i = 0;
    while (harga < acuan[i + 1].$1) {
      i++;
    }
    final (va, ya) = acuan[i];
    final (vb, yb) = acuan[i + 1];
    final t = va == vb ? 0.5 : (va - harga) / (va - vb);
    // Tidak menimpa label level di atas atau di bawahnya.
    final sisi = math.min(jarak / 2, (yb - ya) / 2);
    posisi = (ya + t * (yb - ya)).clamp(ya + sisi, yb - sisi);
  }
  return (baris: baris, harga: posisi.clamp(0, tinggi));
}

class _Tangga extends StatelessWidget {
  const _Tangga({required this.level, required this.harga});

  final RencanaLevel level;
  final double? harga;

  @override
  Widget build(BuildContext context) {
    final l = level;
    final f = math.max(MediaQuery.textScalerOf(context).scale(15) / 15, 1.0);
    final tinggi = 380 * f;
    final jarak = 52 * f;
    final p = posisiTangga(l, harga: harga, tinggi: tinggi, jarak: jarak);
    final lebarNama = 62 * f;
    final lebarNilai = 76 * f;

    Widget nama(String teks, Color warna) => SizedBox(
      width: lebarNama,
      child: Text(
        teks,
        style: HurufSeluler.isi(13, berat: FontWeight.w800, warna: warna),
      ),
    );

    Widget garisLevel(String teks, double nilai, Color warna, double y) =>
        Positioned(
          left: 0,
          right: 0,
          top: y - 14 * f,
          height: 28 * f,
          child: Row(
            children: [
              nama(teks, warna),
              Expanded(
                child: CustomPaint(
                  size: const Size.fromHeight(2),
                  painter: _Putus(warna),
                ),
              ),
              SizedBox(
                width: lebarNilai,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    teksHarga(nilai),
                    style: HurufSeluler.judul(20, berat: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        );

    final yZona = p.baris[2];
    return Semantics(
      container: true,
      image: true,
      label:
          'Tangga level: TP2 ${teksHarga(l.tp2)}, TP1 ${teksHarga(l.tp1)}, '
          'harga ${teksHarga(harga)}, zona entry ${teksHarga(l.zonaBawah)} '
          'sampai ${teksHarga(l.zonaAtas)}, SL ${teksHarga(l.sl)}',
      excludeSemantics: true,
      child: SizedBox(
        height: tinggi,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: lebarNama + 6,
              right: lebarNilai + 6,
              top: math.min(p.baris[0], p.baris[1]),
              height: (p.baris[1] - p.baris[0]).abs(),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: WarnaSeluler.naik.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: yZona - 22 * f,
              height: 44 * f,
              child: Row(
                children: [
                  nama('Entry', WarnaSeluler.lavender),
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: WarnaSeluler.lavender,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Zona entry',
                        style: HurufSeluler.isi(
                          15,
                          berat: FontWeight.w800,
                          warna: WarnaSeluler.dasar,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: lebarNilai,
                    child: Text(
                      '${teksHarga(l.zonaAtas)}\n${teksHarga(l.zonaBawah)}',
                      textAlign: TextAlign.right,
                      style: HurufSeluler.isi(
                        15,
                        berat: FontWeight.w700,
                        tinggi: 1.15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            garisLevel('TP2', l.tp2, WarnaSeluler.naik, p.baris[0]),
            garisLevel('TP1', l.tp1, WarnaSeluler.naik, p.baris[1]),
            garisLevel('SL', l.sl, WarnaSeluler.turun, p.baris[3]),
            if (p.harga != null)
              Positioned(
                left: lebarNama - 2,
                right: lebarNilai + 4,
                top: p.harga! - 14 * f,
                height: 28 * f,
                child: _PenandaHarga(teksHarga(harga)),
              ),
          ],
        ),
      ),
    );
  }
}

/// Titik, garis, dan chip "Harga 9.250". Chip mengecil bila tidak muat.
class _PenandaHarga extends StatelessWidget {
  const _PenandaHarga(this.harga);

  final String harga;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, batas) => Row(
      children: [
        const SizedBox.square(
          dimension: 14,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: WarnaSeluler.teks,
              shape: BoxShape.circle,
            ),
          ),
        ),
        const Expanded(
          child: SizedBox(
            height: 3,
            child: ColoredBox(color: WarnaSeluler.teks),
          ),
        ),
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: math.max(batas.maxWidth - 24, 0),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: DecoratedBox(
              decoration: const ShapeDecoration(
                color: WarnaSeluler.teks,
                shape: StadiumBorder(),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 3,
                ),
                child: Text(
                  'Harga $harga',
                  style: HurufSeluler.isi(
                    15,
                    berat: FontWeight.w800,
                    warna: WarnaSeluler.dasar,
                    tinggi: 1.2,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _Putus extends CustomPainter {
  const _Putus(this.warna);

  final Color warna;

  @override
  void paint(Canvas canvas, Size size) {
    final cat = Paint()
      ..color = warna.withValues(alpha: 0.7)
      ..strokeWidth = 2;
    final y = size.height / 2;
    for (var x = 6.0; x < size.width - 6; x += 11) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + 6, size.width - 6), y),
        cat,
      );
    }
  }

  @override
  bool shouldRepaint(_Putus lama) => lama.warna != warna;
}
