/// Donat kepemilikan dan ringkasannya, serta tabel pemegang di atas 1% (D6).
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/fundamental/fundamental_format.dart';
import '../../core/fundamental/fundamental_tampilan.dart';
import '../../core/status/freshness_status.dart';
import '../../data/models/fundamental_models.dart';
import '../../ui/komponen/zy_kv_row.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_scroll_behavior.dart';
import '../../ui/tema/zy_text.dart';
import 'panel_status_fundamental.dart';

/// Warna irisan pemegang urutan ke-[i].
Color warnaPemegang(int i) =>
    ZyColors.donatPemegang[i % ZyColors.donatPemegang.length];

/// Pemegang di atas 1%, ditambah yang persennya tidak diketahui (ditulis "-").
List<Pemegang> pemegangTampil(List<Pemegang> semua) => [
  for (final p in semua)
    if (p.persen == null || p.persen! > batasPemegang) p,
];

/// Donat dan angka kepemilikan, bagian kiri panel pemegang (DD90).
class _IsiKepemilikan extends StatelessWidget {
  const _IsiKepemilikan({required this.data});

  final DataFundamental data;

  @override
  Widget build(BuildContext context) {
    final k = data.kepemilikan;
    final irisan = irisanKepemilikan([for (final p in data.pemegang) p.persen]);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: Donat(irisan: irisan, ukuran: 130, tebal: 20)),
          if (irisan == null)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text(
                'Donat tidak digambar: data pemegang tidak lengkap atau '
                'jumlahnya melebihi 100%.',
                textAlign: TextAlign.center,
                style: ZyText.catatan,
              ),
            ),
          const SizedBox(height: 8),
          ZyKvRow(
            label: 'Jumlah pemegang saham',
            nilai: formatInt(k?.jumlahPemegang),
          ),
          ZyKvRow(
            label: 'Perubahan jumlah pemegang',
            nilai: teksPerubahanPemegang(
              k?.jumlahPemegang,
              k?.jumlahPemegangPerubahan,
            ),
          ),
          ZyKvRow(
            label: 'Total pemegang >1%',
            nilai: teksPersenPecahan(irisan?.total),
          ),
          ZyKvRow(
            label: 'Publik lainnya (sisa 100%)',
            nilai: teksPersenPecahan(irisan?.sisa),
          ),
          ZyKvRow(
            label: 'Publik (Profile)',
            nilai: teksPersenPecahan(k?.persenPublik),
          ),
          ZyKvRow(
            label: 'Free float (Keystats)',
            nilai: teksPersenPecahan(data.snapshot?.freeFloat),
          ),
        ],
      ),
    );
  }
}

/// Donat dengan jumlah pemegang di atas 1% di tengah.
class Donat extends StatelessWidget {
  /// Membuat donat. [irisan] null menggambar cincin kosong dengan "-".
  const Donat({
    required this.irisan,
    this.ukuran = 150,
    this.tebal = 24,
    this.jariJari,
    super.key,
  });

  /// Irisan.
  final IrisanKepemilikan? irisan;

  /// Sisi kotak donat.
  final double ukuran;

  /// Tebal cincin.
  final double tebal;

  /// Jari-jari tengah cincin; null = mengisi kotak.
  final double? jariJari;

  @override
  Widget build(BuildContext context) {
    final n = irisan?.pemegang.length;
    return Semantics(
      container: true,
      label: irisan == null
          ? 'Donat kepemilikan: tidak ada data'
          : 'Donat kepemilikan: $n pemegang di atas 1% berjumlah '
                '${teksPersenPecahan(irisan!.total)}, publik lainnya '
                '${teksPersenPecahan(irisan!.sisa)}',
      excludeSemantics: true,
      child: SizedBox(
        width: ukuran,
        height: ukuran,
        child: CustomPaint(
          painter: _PainterDonat(irisan, tebal, jariJari),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  n == null ? teksKosong : '$n',
                  style: ZyText.hargaBesar.copyWith(fontSize: 22),
                ),
                // Selebar lubang cincin, supaya donat kecil membungkus teksnya.
                SizedBox(
                  width: ukuran * 0.5,
                  child: Text(
                    n == null ? 'tidak ada data' : 'pemegang >1%',
                    textAlign: TextAlign.center,
                    style: ZyText.catatan.copyWith(
                      fontSize: ukuran < 140 ? 9 : 10.5,
                      height: 1.1,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PainterDonat extends CustomPainter {
  const _PainterDonat(this.irisan, this.tebal, this.jariJari);

  final IrisanKepemilikan? irisan;
  final double tebal;
  final double? jariJari;

  @override
  void paint(Canvas canvas, Size size) {
    final kotak = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: jariJari ?? size.shortestSide / 2 - tebal / 2,
    );
    Paint cat(Color w) => Paint()
      ..color = w
      ..style = PaintingStyle.stroke
      ..strokeWidth = tebal;
    final i = irisan;
    if (i == null) {
      // Cincin putus-putus: tidak ada data.
      for (var k = 0; k < 24; k++) {
        canvas.drawArc(
          kotak,
          k * math.pi / 12,
          math.pi / 24,
          false,
          cat(ZyColors.lineControl),
        );
      }
      return;
    }
    var awal = -math.pi / 2;
    void busur(double pecahan, Color warna) {
      final sapu = pecahan * 2 * math.pi;
      canvas.drawArc(kotak, awal, sapu, false, cat(warna));
      awal += sapu;
    }

    for (var k = 0; k < i.pemegang.length; k++) {
      busur(i.pemegang[k], warnaPemegang(k));
    }
    busur(i.sisa, ZyColors.donatSisa);
  }

  @override
  bool shouldRepaint(_PainterDonat old) =>
      old.tebal != tebal ||
      old.jariJari != jariJari ||
      old.irisan?.sisa != irisan?.sisa ||
      !listEquals(old.irisan?.pemegang, irisan?.pemegang);
}

/// Tabel pemegang di atas 1%; satu-satunya daftar pemegang di halaman.
class PanelPemegang extends StatelessWidget {
  /// Membuat panel.
  const PanelPemegang({
    required this.kode,
    required this.status,
    required this.data,
    super.key,
  });

  /// Kode saham.
  final String kode;

  /// Status Profile.
  final FreshnessStatus status;

  /// Data saham; pemegang urut persen menurun.
  final DataFundamental data;

  /// Lebar kolom donat dan angka.
  static const double lebarKiri = 300;

  @override
  Widget build(BuildContext context) {
    final tampil = pemegangTampil(data.pemegang);
    final diperbarui = data.kepemilikan?.tanggalUpdate;
    return PanelStatusFundamental(
      judul: 'Pemegang saham di atas 1%',
      status: status,
      keterangan: diperbarui == null
          ? null
          : Text(
              'diperbarui ${formatTanggal(diperbarui)}',
              style: ZyText.catatan,
            ),
      kosong:
          'Belum ada data pemegang saham untuk $kode. Tidak ada baris yang '
          'diisi.',
      builder: (context) => SizedBox(
        height: 300,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: lebarKiri,
              padding: const EdgeInsets.only(right: 10),
              decoration: const BoxDecoration(
                border: Border(right: BorderSide(color: ZyColors.rowLine)),
              ),
              child: _IsiKepemilikan(data: data),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Lurus dengan daftar, yang selalu menyisihkan ruang bilah.
                  Padding(
                    padding: const EdgeInsets.only(
                      right: ZyScrollBehavior.ruang,
                    ),
                    child: _baris(
                      warna: null,
                      nama: 'Pemegang >1% · ${tampil.length}',
                      persen: '%',
                      saham: 'Saham (lembar)',
                      mom: 'Δ MoM',
                      gaya: ZyText.catatan,
                    ),
                  ),
                  Expanded(
                    child: tampil.isEmpty
                        ? const Center(
                            child: Text(
                              'Tidak ada pemegang di atas 1% pada data ini.',
                              style: ZyText.catatan,
                            ),
                          )
                        : RuangGulirTetap(
                            child: ListView.builder(
                              key: const ValueKey('daftar-pemegang'),
                              itemCount: tampil.length,
                              itemExtent: 26,
                              itemBuilder: (context, i) {
                                final p = tampil[i];
                                return _baris(
                                  warna: p.persen == null
                                      ? null
                                      : warnaPemegang(i),
                                  nama: p.nama,
                                  persen: teksPersenPecahan(p.persen),
                                  saham: formatInt(p.jumlahSaham),
                                  mom: teksPerubahanMom(p.perubahanMom),
                                  gaya: ZyText.isiTabelAngka,
                                );
                              },
                            ),
                          ),
                  ),
                  const Text(
                    'Δ MoM ditulis apa adanya dari sumber: satuan belum '
                    'dipastikan.',
                    style: ZyText.catatan,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _baris({
    required Color? warna,
    required String nama,
    required String persen,
    required String saham,
    required String mom,
    required TextStyle gaya,
  }) {
    Widget kanan(String t, double lebar) => SizedBox(
      width: lebar,
      child: Text(
        t,
        textAlign: TextAlign.right,
        maxLines: 1,
        softWrap: false,
        style: gaya,
      ),
    );
    return Semantics(
      container: true,
      child: SizedBox(
        height: 24,
        child: Row(
          children: [
            Container(width: 10, height: 10, color: warna),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                nama,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: gaya,
              ),
            ),
            kanan(persen, 60),
            kanan(saham, 115),
            kanan(mom, 95),
          ],
        ),
      ),
    );
  }
}
