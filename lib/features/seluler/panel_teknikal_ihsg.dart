/// Teknikal IHSG ringkas: gauge Stoch RSI, MA20, MA50, MACD. Angkanya dihitung
/// dengan fungsi indikator yang sama dengan desktop.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/format_angka.dart';
import '../../core/format/perubahan.dart';
import '../../core/seluler/tab_ihsg.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../core/teknikal/tren_pasar.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/penanda_arah.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'data_ihsg_seluler.dart';
import 'data_tab_ihsg.dart';
import 'komponen_ihsg.dart';
import '../../core/seluler/istilah.dart';
import 'lembar_istilah.dart';

/// Status bagian teknikal: mengikuti status harga; "sebagian" bila ada
/// indikator yang belum bisa dihitung.
FreshnessStatus statusTeknikal(TeknikalIhsg t, FreshnessStatus? harga) {
  if (harga == FreshnessStatus.dimatikan) return FreshnessStatus.dimatikan;
  if (t.kosong) return FreshnessStatus.kosong;
  if (harga == FreshnessStatus.basi) return FreshnessStatus.basi;
  if (!t.lengkap || harga == FreshnessStatus.sebagian) {
    return FreshnessStatus.sebagian;
  }
  return FreshnessStatus.segar;
}

/// Bagian teknikal.
class BagianTeknikalIhsg extends ConsumerWidget {
  /// Membuat bagian.
  const BagianTeknikalIhsg({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(teknikalIhsgProvider);
    final harga = ref.watch(ringkasanIhsgProvider).value?.status;
    final t = data.value;
    if (t == null) {
      return BagianIhsg(
        judul: 'Teknikal IHSG',
        child: data.hasError && !data.isLoading
            ? KartuKeadaan(
                'Teknikal gagal dimuat.',
                onCoba: () => ref.invalidate(barIhsgProvider),
              )
            : const KartuTunggu(),
      );
    }
    return IsiTeknikalIhsg(t, status: statusTeknikal(t, harga));
  }
}

/// Isi bagian untuk satu [status].
class IsiTeknikalIhsg extends StatelessWidget {
  /// Membuat isi.
  const IsiTeknikalIhsg(this.data, {required this.status, super.key});

  /// Angka.
  final TeknikalIhsg data;

  /// Status data.
  final FreshnessStatus status;

  @override
  Widget build(BuildContext context) {
    final tanggal = data.tanggal;
    final Widget isi;
    if (status == FreshnessStatus.kosong) {
      isi = const KartuKeadaan('Harga IHSG belum cukup untuk dihitung.');
    } else if (status == FreshnessStatus.dimatikan) {
      isi = const KartuKeadaan('Sumber data ini sedang dimatikan.');
    } else {
      final redup = status == FreshnessStatus.basi;
      final tinta = redup ? WarnaSeluler.teks2 : WarnaSeluler.teks;
      // Saat ditumpuk tingginya tidak dibatasi, jadi tidak boleh Expanded.
      final tumpuk = teksBesar(context);
      Widget isiTinggi(Widget w) => tumpuk ? w : Expanded(child: w);
      isi = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DuaKolom(
            bobotKiri: 115,
            bobotKanan: 100,
            kiri: _KartuStoch(data.stochK, tinta: tinta, redup: redup),
            kanan: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Berdampingan: kedua ubin mengisi tinggi kartu Stoch RSI.
                isiTinggi(
                  _KartuMa('MA20', data.ma20, data.tutup, tinta: tinta),
                ),
                const SizedBox(height: BentukSeluler.antarKartu),
                isiTinggi(
                  _KartuMa('MA50', data.ma50, data.tutup, tinta: tinta),
                ),
              ],
            ),
          ),
          const SizedBox(height: BentukSeluler.antarKartu),
          _KartuMacd(data, tinta: tinta, redup: redup),
        ],
      );
    }
    return BagianIhsg(
      judul: 'Teknikal IHSG',
      keterangan: tanggal == null
          ? null
          : 'harian, tutup ${tanggalSingkat(tanggal)}',
      status: status == FreshnessStatus.segar ? null : status,
      child: isi,
    );
  }
}

class _KartuStoch extends StatelessWidget {
  const _KartuStoch(this.k, {required this.tinta, required this.redup});

  final double? k;
  final Color tinta;
  final bool redup;

  @override
  Widget build(BuildContext context) {
    // Zona dinilai dari angka yang tampil (1 desimal).
    final tampil = bulatkanUntukTampil(k, 1);
    final zona = zonaStoch(tampil);
    final kata = zona == null
        ? teksKosong
        : '${zona.kata[0].toUpperCase()}${zona.kata.substring(1)}';
    final angka = Text(
      formatDesimal(k, 1),
      style: HurufSeluler.judul(32, warna: tinta, tinggi: 1),
    );
    final kecil = HurufSeluler.isi(
      12,
      berat: FontWeight.w600,
      warna: WarnaSeluler.teks3,
    );
    final besar = teksBesar(context);
    return DenganInfoIstilah(
      istilah: Istilah.stochRsi,
      child: Semantics(
        container: true,
        label: 'Stoch RSI ${formatDesimal(k, 1)}, $kata',
        excludeSemantics: true,
        child: KartuSeluler(
          isi: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Stoch RSI',
                style: HurufSeluler.isi(15, berat: FontWeight.w700),
              ),
              Text(
                '14, 14, 3, 3',
                style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
              ),
              const SizedBox(height: 8),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 140),
                  child: AspectRatio(
                    aspectRatio: 140 / 82,
                    child: CustomPaint(
                      painter: _PelukisGauge(
                        k,
                        redup ? WarnaSeluler.teks3 : WarnaSeluler.lavender,
                      ),
                      // Teks besar tidak muat di dalam busur.
                      child: besar
                          ? null
                          : Align(
                              alignment: Alignment.bottomCenter,
                              child: angka,
                            ),
                    ),
                  ),
                ),
              ),
              if (besar) Center(child: angka),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 140),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('0', style: kecil),
                      Text('100', style: kecil),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Center(
                child: TagSeluler(
                  kata,
                  depan: zona == ZonaStoch.netral
                      ? const IkonSeluler(
                          JenisIkon.netral,
                          ukuran: 12,
                          warna: WarnaSeluler.teks2,
                        )
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KartuMa extends StatelessWidget {
  const _KartuMa(this.judul, this.nilai, this.tutup, {required this.tinta});

  final String judul;
  final double? nilai;
  final double? tutup;
  final Color tinta;

  @override
  Widget build(BuildContext context) {
    final selisih = nilai == null || tutup == null ? null : tutup! - nilai!;
    final arah = ArahHarga.dari(selisih);
    final posisi = switch (arah) {
      ArahHarga.naik => 'harga di atas',
      ArahHarga.turun => 'harga di bawah',
      ArahHarga.netral => 'harga sama',
      null => teksKosong,
    };
    return Semantics(
      container: true,
      label: '$judul ${formatDesimal(nilai, 0)}, $posisi',
      excludeSemantics: true,
      child: KartuSeluler(
        isi: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              judul,
              style: HurufSeluler.isi(
                13,
                berat: FontWeight.w600,
                warna: WarnaSeluler.teks3,
              ),
            ),
            Text(
              formatDesimal(nilai, 0),
              style: HurufSeluler.judul(
                24,
                berat: FontWeight.w700,
                warna: tinta,
              ),
            ),
            _BarisArah(arah, posisi),
          ],
        ),
      ),
    );
  }
}

class _BarisArah extends StatelessWidget {
  const _BarisArah(this.arah, this.teks);

  final ArahHarga? arah;
  final String teks;

  @override
  Widget build(BuildContext context) {
    final warna = arah?.warna ?? WarnaSeluler.teks2;
    return MergeSemantics(
      child: Wrap(
        spacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (arah case final a?) PenandaArah(a, ukuran: 16, warna: warna),
          Text(
            teks,
            style: HurufSeluler.isi(13, berat: FontWeight.w700, warna: warna),
          ),
        ],
      ),
    );
  }
}

class _KartuMacd extends StatelessWidget {
  const _KartuMacd(this.data, {required this.tinta, required this.redup});

  final TeknikalIhsg data;
  final Color tinta;
  final bool redup;

  @override
  Widget build(BuildContext context) {
    final kata = kataMacd(data.histogramAkhir);
    final arah = ArahHarga.dari(data.histogramAkhir);
    final posisi = switch (arah) {
      ArahHarga.naik => 'histogram di atas nol',
      ArahHarga.turun => 'histogram di bawah nol',
      ArahHarga.netral => 'histogram tepat nol',
      null => teksKosong,
    };
    final teks = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('MACD', style: HurufSeluler.isi(15, berat: FontWeight.w700)),
        Text(kata, style: HurufSeluler.judul(24, warna: tinta)),
        _BarisArah(arah, posisi),
      ],
    );
    final batang = SizedBox(
      width: 124,
      height: 56,
      child: CustomPaint(painter: _PelukisBatang(data.histogram, redup)),
    );
    return Semantics(
      container: true,
      label: 'MACD $kata, $posisi',
      excludeSemantics: true,
      child: KartuSeluler(
        isi: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: teksBesar(context)
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [teks, const SizedBox(height: 12), batang],
              )
            : Row(
                children: [
                  Expanded(child: teks),
                  const SizedBox(width: 14),
                  batang,
                ],
              ),
      ),
    );
  }
}

class _PelukisGauge extends CustomPainter {
  const _PelukisGauge(this.nilai, this.warna);

  final double? nilai;
  final Color warna;

  @override
  void paint(Canvas canvas, Size size) {
    // Bidang acuan 140 x 82, sama dengan artboard.
    canvas.scale(size.width / 140);
    const kotak = Rect.fromLTRB(14, 14, 126, 126);
    final cat = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      kotak,
      math.pi,
      math.pi,
      false,
      cat..color = WarnaSeluler.permukaan3,
    );
    if (nilai case final v?) {
      canvas.drawArc(
        kotak,
        math.pi,
        math.pi * (v.clamp(0, 100) / 100),
        false,
        cat..color = warna,
      );
    }
  }

  @override
  bool shouldRepaint(_PelukisGauge lama) =>
      lama.nilai != nilai || lama.warna != warna;
}

class _PelukisBatang extends CustomPainter {
  const _PelukisBatang(this.nilai, this.redup);

  final List<double> nilai;
  final bool redup;

  @override
  void paint(Canvas canvas, Size size) {
    final nol = size.height / 2;
    canvas.drawLine(
      Offset(0, nol),
      Offset(size.width, nol),
      Paint()..color = WarnaSeluler.permukaan3,
    );
    if (nilai.isEmpty) return;
    final puncak = nilai.fold<double>(0, (a, v) => math.max(a, v.abs()));
    if (puncak == 0) return;
    final langkah = size.width / nilai.length;
    for (var i = 0; i < nilai.length; i++) {
      final v = nilai[i];
      if (v == 0) continue;
      final tinggi = math.max(2.0, (nol - 2) * v.abs() / puncak);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            i * langkah + langkah * 0.2,
            v > 0 ? nol - tinggi : nol,
            langkah * 0.6,
            tinggi,
          ),
          const Radius.circular(2),
        ),
        Paint()
          ..color = redup
              ? WarnaSeluler.teks3
              : v > 0
              ? WarnaSeluler.naik
              : WarnaSeluler.turun,
      );
    }
  }

  @override
  bool shouldRepaint(_PelukisBatang lama) =>
      lama.nilai != nilai || lama.redup != redup;
}
