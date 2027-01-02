/// Bagian atas Jurnal (artboard 5): petak win rate dengan rentang Wilson dan
/// banner. Angkanya dari `RingkasanJurnal`, sama dengan desktop.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/format/format_angka.dart';
import '../../core/status/freshness_status.dart';
import '../../core/swing/jurnal/ringkasan_jurnal.dart';
import '../../core/swing/jurnal/status_jurnal.dart';
import '../../core/swing/jurnal/teks_jurnal.dart';
import '../../core/swing/ringkasan_hasil.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../swing/jurnal/data_jurnal.dart';
import 'komponen_ihsg.dart';
import '../../core/seluler/istilah.dart';
import 'lembar_istilah.dart';

/// Isi banner sampel kecil (ambang [ambangNKecilSwing], sama dengan desktop).
String pesanSampelKecilHp(RingkasanJurnal r) => r.penyebut == 0
    ? 'Belum ada hasil TP atau SL, jadi win rate belum bisa dihitung. '
          'Minimal $ambangNKecilSwing hasil sebelum bisa disimpulkan.'
    : 'Baru ${formatInt(r.penyebut)} dari minimal $ambangNKecilSwing hasil TP '
          'atau SL, jadi rentangnya lebar dan belum bisa disimpulkan.';

/// Petak lavender win rate.
class PetakWinRate extends StatelessWidget {
  /// Membuat petak.
  const PetakWinRate(this.r, {super.key});

  /// Ringkasan seluruh baris.
  final RingkasanJurnal r;

  @override
  Widget build(BuildContext context) {
    final selang = r.selang;
    final isi = HurufSeluler.isi(
      15,
      berat: FontWeight.w600,
      warna: WarnaSeluler.dasar,
    );
    String persen(double x) => '${formatDesimal(x * 100, 0)}%';
    return Semantics(
      container: true,
      label: [
        'Win rate ${persenWinRate(r)}',
        if (selang != null) ...[
          '${r.menang} dari ${r.penyebut}',
          'rentang Wilson 95 persen ${persen(selang.bawah)} sampai '
              '${persen(selang.atas)}',
        ],
        if (r.tp1 > 0) '${r.tp1} TP1 belum final',
      ].join(', '),
      excludeSemantics: true,
      child: KartuSeluler(
        warna: WarnaSeluler.lavender,
        radius: BentukSeluler.radiusHero,
        isi: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Win rate (TP vs SL)',
              style: HurufSeluler.isi(
                15,
                berat: FontWeight.w700,
                warna: WarnaSeluler.dasar,
              ),
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                persenWinRate(r),
                style: HurufSeluler.judul(96, warna: WarnaSeluler.dasar),
              ),
            ),
            Text(
              selang == null
                  ? 'Belum ada hasil TP atau SL.'
                  : '${formatInt(r.menang)} dari ${formatInt(r.penyebut)}',
              style: HurufSeluler.isi(
                17,
                berat: FontWeight.w700,
                warna: WarnaSeluler.dasar,
              ),
            ),
            if (selang != null) ...[
              const SizedBox(height: 16),
              _SkalaWilson(
                bawah: selang.bawah,
                atas: selang.atas,
                titik: r.winRate!,
              ),
              const SizedBox(height: 12),
              Text(
                'Rentang Wilson 95%: ${persen(selang.bawah)} sampai '
                '${persen(selang.atas)}, n = ${formatInt(r.penyebut)}. Hanya '
                'TP1, TP2, dan SL yang dihitung.',
                style: isi,
              ),
              const BarisIstilah([Istilah.wilson95]),
            ],
            if (r.tp1 > 0) ...[
              const SizedBox(height: 10),
              TagSeluler(
                '${formatInt(r.tp1)} TP1 belum final, menang sementara',
                latar: Colors.transparent,
                warna: WarnaSeluler.dasar,
                garis: WarnaSeluler.garisDiLavender,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Garis 0 sampai 100 dengan kotak rentang dan titik win rate.
class _SkalaWilson extends StatelessWidget {
  const _SkalaWilson({
    required this.bawah,
    required this.atas,
    required this.titik,
  });

  final double bawah;
  final double atas;
  final double titik;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: math.max(54, 32 + MediaQuery.textScalerOf(context).scale(13) * 1.6),
    child: LayoutBuilder(
      builder: (context, batas) {
        final lebar = batas.maxWidth;
        const kotak = 40.0;
        // Angka batas tidak boleh keluar kartu atau saling menimpa.
        var kiri = (bawah * lebar - kotak / 2).clamp(0.0, lebar - kotak);
        var kanan = (atas * lebar - kotak / 2).clamp(0.0, lebar - kotak);
        if (kanan - kiri < kotak) {
          final tengah = ((kiri + kanan) / 2).clamp(
            kotak / 2,
            lebar - kotak * 1.5,
          );
          kiri = tengah - kotak / 2;
          kanan = kiri + kotak;
        }
        final angka = HurufSeluler.isi(
          13,
          berat: FontWeight.w800,
          warna: WarnaSeluler.dasar,
        );
        final faktor = MediaQuery.textScalerOf(context).scale(12) / 12;
        // Jarak dari tepi kotak sampai tepi terjauh angkanya. Pada teks besar
        // angkanya mengisi seluruh kotak, jadi "0" dan "100" harus mengalah
        // lebih awal supaya tidak menempel.
        final jangkau = math.min(kotak, kotak / 2 + 14 * faktor);
        final sela = math.max(0.0, 4 * (faktor - 1));
        final ujung = HurufSeluler.isi(
          12,
          berat: FontWeight.w600,
          warna: WarnaSeluler.dasar.withValues(alpha: 0.7),
        );
        Widget label(double x, double nilai) => Positioned(
          left: x,
          width: kotak,
          top: 32,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('${formatDesimal(nilai * 100, 0)}%', style: angka),
          ),
        );
        return Stack(
          children: [
            const Positioned(
              left: 0,
              right: 0,
              top: 12,
              height: 4,
              child: ColoredBox(color: WarnaSeluler.garisDiLavender),
            ),
            Positioned(
              left: bawah * lebar,
              width: math.max((atas - bawah) * lebar, 6),
              top: 4,
              height: 20,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: WarnaSeluler.dasar, width: 3),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            Positioned(
              left: (titik * lebar - 12).clamp(0.0, lebar - 24),
              top: 2,
              width: 24,
              height: 24,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  color: WarnaSeluler.dasar,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            if (kiri + kotak - jangkau >= 9 * faktor + sela)
              Positioned(left: 0, top: 33, child: Text('0', style: ujung)),
            if (kanan + jangkau <= lebar - 22 * faktor - sela)
              Positioned(right: 0, top: 33, child: Text('100', style: ujung)),
            label(kiri, bawah),
            label(kanan, atas),
          ],
        );
      },
    ),
  );
}

/// Banner sampel kecil, basi, sebagian, dan terpotong. Syaratnya sama dengan
/// banner desktop.
List<Widget> bannerJurnalHp(DataJurnal data, RingkasanJurnal r) {
  final belum = data.baris.where((b) => !punyaStatus(b)).length;
  return [
    if (r.total > 0 && r.nKecilWinRate) _SampelKecil(pesanSampelKecilHp(r)),
    if (data.status == FreshnessStatus.basi)
      _Catatan(
        FreshnessStatus.basi,
        kalimatEvaluasiBasi(data.evaluasiTerakhir),
      ),
    if (belum > 0)
      _Catatan(
        FreshnessStatus.sebagian,
        kalimatBelumDievaluasi(belum, r.total),
      ),
    if (data.terpotong)
      _Catatan(FreshnessStatus.sebagian, kalimatTerpotong(batasBacaJurnal)),
  ];
}

class _SampelKecil extends StatelessWidget {
  const _SampelKecil(this.pesan);

  final String pesan;

  @override
  Widget build(BuildContext context) {
    final gaya = HurufSeluler.isi(
      15,
      berat: FontWeight.w600,
      warna: WarnaSeluler.dasar,
    );
    return KartuSeluler(
      warna: WarnaSeluler.kunyit,
      isi: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!teksBesar(context)) ...[
            ExcludeSemantics(
              child: Text(
                '!',
                style: HurufSeluler.judul(32, warna: WarnaSeluler.dasar),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'Sampel masih kecil. ',
                    style: gaya.copyWith(fontWeight: FontWeight.w800),
                  ),
                  TextSpan(text: pesan),
                ],
              ),
              style: gaya,
            ),
          ),
        ],
      ),
    );
  }
}

class _Catatan extends StatelessWidget {
  const _Catatan(this.status, this.pesan);

  final FreshnessStatus status;
  final String pesan;

  @override
  Widget build(BuildContext context) => KartuSeluler(
    isi: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TagStatus(status),
        const SizedBox(height: 8),
        Text(pesan, style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2)),
      ],
    ),
  );
}
