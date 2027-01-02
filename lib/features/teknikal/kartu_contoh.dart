/// Satu kartu contoh tab Teknikal: strip dan judul berwarna peran, baris
/// info crosshair, grafik (CustomPaint), penjelasan, dan (Chart) baris
/// "Volume.".
library;

import 'package:flutter/material.dart';

import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import 'data_teknikal.dart';
import 'layer_crosshair_kartu.dart';
import 'logika_teknikal.dart';
import 'model_contoh.dart';
import 'painter_kartu.dart';

/// Warna strip dan judul untuk [peran].
Color warnaPeran(PeranKartu peran) => switch (peran) {
  PeranKartu.naik => ZyColors.up,
  PeranKartu.turun => ZyColors.down,
  PeranKartu.netral => ZyColors.accent,
  PeranKartu.perhatian => ZyColors.warn,
};

/// Jarak di dalam kartu versi 1 dan versi 2. USULAN: dilonggarkan dari
/// artboard supaya nyaman dibaca.
abstract final class UkuranKartuTeknikal {
  /// Padding kartu.
  static const EdgeInsets padding = EdgeInsets.fromLTRB(14, 14, 14, 16);

  /// Jarak judul ke grafik.
  static const double jarakGrafik = 12;

  /// Jarak grafik (atau legenda) ke penjelasan.
  static const double jarakTeks = 14;

  /// Tinggi baris penjelasan.
  static const double tinggiBaris = 1.65;
}

/// Widget kartu contoh. Nama berbeda dari model `KartuContoh` supaya tidak
/// bentrok.
class TampilanKartuContoh extends StatefulWidget {
  /// Membuat kartu untuk [siap].
  const TampilanKartuContoh(this.siap, {super.key});

  /// Kartu dengan deret indikator yang sudah dihitung.
  final KartuSiap siap;

  @override
  State<TampilanKartuContoh> createState() => _TampilanKartuContohState();
}

class _TampilanKartuContohState extends State<TampilanKartuContoh> {
  /// Bar yang ditunjuk mouse (null = tidak ada hover). Hanya lapisan
  /// crosshair dan baris info yang mendengarkannya.
  final ValueNotifier<int?> _indeks = ValueNotifier<int?>(null);

  @override
  void didUpdateWidget(TampilanKartuContoh old) {
    super.didUpdateWidget(old);
    if (!identical(old.siap.kartu, widget.siap.kartu)) _indeks.value = null;
  }

  @override
  void dispose() {
    _indeks.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final siap = widget.siap;
    final k = siap.kartu;
    final warna = warnaPeran(k.peran);
    final volume = k.teksVolume;
    return Semantics(
      container: true,
      label: '${k.judul}. ${k.teks}',
      excludeSemantics: true,
      child: Container(
        key: ValueKey('kartu-teknikal-${k.id}'),
        padding: UkuranKartuTeknikal.padding,
        decoration: BoxDecoration(
          color: ZyColors.panel,
          border: Border.all(color: ZyColors.line),
          borderRadius: BorderRadius.circular(5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KepalaKartuTeknikal(
              judul: k.judul,
              warna: warna,
              info: ValueListenableBuilder<int?>(
                valueListenable: _indeks,
                builder: (context, i, _) => i == null
                    ? const SizedBox.shrink()
                    : BarisInfoCrosshair(teksInfoCrosshair(k, siap.deret, i)),
              ),
            ),
            const SizedBox(height: UkuranKartuTeknikal.jarakGrafik),
            _GrafikKartu(siap: siap, indeks: _indeks),
            const SizedBox(height: UkuranKartuTeknikal.jarakTeks),
            Text(
              k.teks,
              style: ZyText.isiTabelRapat.copyWith(
                color: ZyColors.textBright,
                height: UkuranKartuTeknikal.tinggiBaris,
              ),
            ),
            if (volume != null) TeksVolumeKartu(volume),
          ],
        ),
      ),
    );
  }
}

/// Kepala kartu: strip dan judul berwarna peran. [info] ditumpuk di atas
/// kanan judul, jadi tinggi kepala ditentukan judul saja dan tidak bergeser
/// saat hover.
class KepalaKartuTeknikal extends StatelessWidget {
  /// Membuat kepala kartu.
  const KepalaKartuTeknikal({
    required this.judul,
    required this.warna,
    required this.info,
    super.key,
  });

  /// Judul kartu.
  final String judul;

  /// Warna peran.
  final Color warna;

  /// Baris info crosshair (kosong saat tidak ada hover).
  final Widget info;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.hardEdge,
    children: [
      Row(
        children: [
          Container(width: 3, height: 14, color: warna),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              judul,
              style: ZyText.isiTabel.copyWith(
                color: warna,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ],
      ),
      Positioned(top: 0, right: 0, bottom: 0, child: info),
    ],
  );
}

/// Garis pemisah putus-putus dan kalimat berawalan "Volume.".
class TeksVolumeKartu extends StatelessWidget {
  /// Membuat baris volume berisi [teks].
  const TeksVolumeKartu(this.teks, {super.key});

  /// Kalimat setelah label tebal.
  final String teks;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 12),
      const SizedBox(height: 1, child: CustomPaint(painter: _PemisahPutus())),
      const SizedBox(height: 12),
      Text.rich(
        TextSpan(
          children: [
            const TextSpan(
              text: 'Volume. ',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            TextSpan(text: teks),
          ],
        ),
        style: ZyText.isiTabelRapat.copyWith(
          fontSize: 11,
          color: ZyColors.dim,
          height: 1.6,
        ),
      ),
    ],
  );
}

/// Baris angka crosshair, rata kanan sejajar judul. Latar panel menutup
/// ujung judul yang panjang supaya angka tetap terbaca.
class BarisInfoCrosshair extends StatelessWidget {
  /// Membuat baris info berisi [teks].
  const BarisInfoCrosshair(this.teks, {super.key});

  /// Teks angka.
  final String teks;

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('info-crosshair-kartu'),
    color: ZyColors.panel,
    padding: const EdgeInsets.only(left: 8),
    alignment: Alignment.centerRight,
    child: Text(
      teks,
      maxLines: 1,
      softWrap: false,
      style: ZyText.isiTabelAngka.copyWith(
        fontSize: 10.5,
        color: warnaGarisCrosshair,
      ),
    ),
  );
}

/// Grafik kartu: [PainterKartu] (statis) dan lapisan crosshair di
/// RepaintBoundary masing-masing, di bawah MouseRegion. Gerak mouse hanya
/// mengubah [indeks].
class _GrafikKartu extends StatelessWidget {
  const _GrafikKartu({required this.siap, required this.indeks});

  final KartuSiap siap;
  final ValueNotifier<int?> indeks;

  @override
  Widget build(BuildContext context) {
    final k = siap.kartu;
    return SizedBox(
      height: UkuranGrafik.untuk(k.panel).total,
      child: LayoutBuilder(
        builder: (context, batas) {
          final sx = SkalaX(lebar: batas.maxWidth, jumlahBar: k.bar.length);
          return MouseRegion(
            key: ValueKey('grafik-teknikal-${k.id}'),
            cursor: SystemMouseCursors.precise,
            onHover: (e) => indeks.value = sx.indeksDari(e.localPosition.dx),
            onExit: (_) => indeks.value = null,
            child: Stack(
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: PainterKartu(
                        kartu: k,
                        deret: siap.deret,
                        lingkaran: siap.lingkaran,
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: ExcludeSemantics(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: PainterCrosshairKartu(
                          kartu: k,
                          deret: siap.deret,
                          indeks: indeks,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Garis pemisah putus-putus 1 px selebar kartu.
class _PemisahPutus extends CustomPainter {
  const _PemisahPutus();

  @override
  void paint(Canvas canvas, Size size) {
    final cat = Paint()
      ..color = ZyColors.line
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 6) {
      canvas.drawLine(Offset(x, 0.5), Offset(x + 3, 0.5), cat);
    }
  }

  @override
  bool shouldRepaint(_PemisahPutus old) => false;
}
