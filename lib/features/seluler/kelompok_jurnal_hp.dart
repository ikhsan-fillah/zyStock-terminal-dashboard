/// Kartu per arah dan per keyakinan (artboard 5), pengganti tabel desktop.
/// Angkanya dari `ringkasanPerArah` dan `ringkasanPerKeyakinan`.
library;

import 'package:flutter/material.dart';

import '../../core/format/format_angka.dart';
import '../../core/swing/istilah_swing.dart';
import '../../core/swing/jurnal/ringkasan_jurnal.dart';
import '../../core/swing/jurnal/teks_jurnal.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../swing/jurnal/data_jurnal.dart';
import 'komponen_analisa_hp.dart';
import 'komponen_ihsg.dart';

/// Nama pendek arah di kartu dan chip.
String namaArahPendekHp(ArahSwing arah) => switch (arah) {
  ArahSwing.naik => 'Up',
  ArahSwing.turun => 'Down',
  ArahSwing.sideways => 'Sideways',
};

/// Urutan arah di artboard 5.
const List<ArahSwing> urutanArahHp = [
  ArahSwing.naik,
  ArahSwing.turun,
  ArahSwing.sideways,
];

/// Teks di bawah persen: "5 dari 9", atau jumlah analisanya bila belum ada
/// hasil TP atau SL. [adaData] false (jurnal kosong): "-".
String dariKelompok(RingkasanJurnal r, {required bool adaData}) {
  if (!adaData) return teksKosong;
  return r.penyebut > 0
      ? '${formatInt(r.menang)} dari ${formatInt(r.penyebut)}'
      : '${formatInt(r.total)} analisa';
}

/// Tiga kartu per arah.
class PerArahHp extends StatelessWidget {
  /// Membuat kartu.
  const PerArahHp({required this.data, super.key});

  /// Data jurnal.
  final DataJurnal data;

  @override
  Widget build(BuildContext context) {
    final per = ringkasanPerArah(data.baris);
    final adaData = data.baris.isNotEmpty;
    final kartu = [
      for (final a in urutanArahHp) _KartuArah(a, per[a]!, adaData: adaData),
    ];
    return BagianIhsg(
      judul: 'Per arah',
      child: teksBesar(context)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, k) in kartu.indexed) ...[
                  if (i > 0) const SizedBox(height: 10),
                  k,
                ],
              ],
            )
          : IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, k) in kartu.indexed) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(child: k),
                  ],
                ],
              ),
            ),
    );
  }
}

class _KartuArah extends StatelessWidget {
  const _KartuArah(this.arah, this.r, {required this.adaData});

  final ArahSwing arah;
  final RingkasanJurnal r;
  final bool adaData;

  @override
  Widget build(BuildContext context) {
    final kosong = r.total == 0;
    final warna = warnaArahHp(arah);
    final isi = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            IkonSeluler(
              ikonArah(arah)!,
              ukuran: MediaQuery.textScalerOf(context).scale(13) * 1.2,
              tebal: 2.6,
              warna: warna,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  namaArahPendekHp(arah),
                  style: HurufSeluler.isi(
                    13,
                    berat: FontWeight.w800,
                    warna: warna,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(persenWinRate(r), style: HurufSeluler.judul(30)),
        ),
        Text(
          dariKelompok(r, adaData: adaData),
          style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
        ),
      ],
    );
    return Semantics(
      container: true,
      label:
          '${namaArahPendekHp(arah)}: win rate ${persenWinRate(r)}, '
          '${dariKelompok(r, adaData: adaData)}',
      excludeSemantics: true,
      // Arah tanpa analisa: garis putus, tanpa isi kartu (artboard 5).
      child: kosong
          ? CustomPaint(
              painter: const _GarisPutus(),
              child: Padding(padding: const EdgeInsets.all(14), child: isi),
            )
          : KartuSeluler(isi: const EdgeInsets.all(14), child: isi),
    );
  }
}

class _GarisPutus extends CustomPainter {
  const _GarisPutus();

  @override
  void paint(Canvas canvas, Size size) {
    final jalur = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1),
          const Radius.circular(BentukSeluler.radiusKartu),
        ),
      );
    final kuas = Paint()
      ..color = WarnaSeluler.permukaan3
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final m in jalur.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 12) {
        canvas.drawPath(m.extractPath(d, d + 7), kuas);
      }
    }
  }

  @override
  bool shouldRepaint(_GarisPutus lama) => false;
}

/// Batang per keyakinan 1 sampai 5.
class PerKeyakinanHp extends StatelessWidget {
  /// Membuat kartu.
  const PerKeyakinanHp({required this.data, super.key});

  /// Data jurnal.
  final DataJurnal data;

  @override
  Widget build(BuildContext context) {
    final per = ringkasanPerKeyakinan(data.baris);
    final adaData = data.baris.isNotEmpty;
    return KartuSeluler(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Per keyakinan',
              style: HurufSeluler.judul(20, berat: FontWeight.w700),
            ),
          ),
          for (final e in per.entries)
            Semantics(
              container: true,
              label:
                  'Keyakinan ${e.key}: win rate ${persenWinRate(e.value)}, '
                  '${dariKelompok(e.value, adaData: adaData)}',
              excludeSemantics: true,
              child: Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      children: [
                        Text(
                          'Keyakinan ${e.key}',
                          style: HurufSeluler.isi(15, berat: FontWeight.w700),
                        ),
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: persenWinRate(e.value),
                                style: HurufSeluler.isi(
                                  15,
                                  berat: FontWeight.w800,
                                ),
                              ),
                              TextSpan(
                                text:
                                    '  ${dariKelompok(e.value, adaData: adaData)}',
                                style: HurufSeluler.isi(
                                  13,
                                  warna: WarnaSeluler.teks3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    // Bar hanya digambar bila win rate ada. Null berarti "-",
                    // bukan 0% (aturan d).
                    if (e.value.winRate case final wr?) ...[
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: wr,
                          minHeight: 12,
                          backgroundColor: WarnaSeluler.permukaan3,
                          color: WarnaSeluler.lavender,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
