/// Satu kartu versi 2: kepala, satu atau dua grafik (harian lalu mingguan),
/// legenda, penjelasan, dan baris "Volume." (bagian 3.1 dokumen sub tab
/// baru).
library;

import 'package:flutter/material.dart';

import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import 'data_teknikal.dart';
import 'kartu_contoh.dart';
import 'layer_crosshair_kartu.dart';
import 'layer_crosshair_v2.dart';
import 'logika_teknikal.dart';
import 'model_contoh_v2.dart';
import 'painter_grafik_v2.dart';

/// Tinggi satu baris info crosshair.
const double _tinggiBarisInfo = 15;

/// Widget kartu versi 2.
class TampilanKartuV2 extends StatefulWidget {
  /// Membuat kartu [kartu] dengan [grafik] yang deretnya sudah dihitung.
  const TampilanKartuV2({required this.kartu, required this.grafik, super.key});

  /// Data kartu.
  final KartuContohV2 kartu;

  /// Sejajar `kartu.grafik`.
  final List<GrafikSiap> grafik;

  @override
  State<TampilanKartuV2> createState() => _TampilanKartuV2State();
}

class _TampilanKartuV2State extends State<TampilanKartuV2> {
  /// Bar yang ditunjuk mouse, satu per grafik.
  late List<ValueNotifier<int?>> _indeks = _buat();

  List<ValueNotifier<int?>> _buat() => [
    for (final _ in widget.grafik) ValueNotifier<int?>(null),
  ];

  void _buang() {
    for (final n in _indeks) {
      n.dispose();
    }
  }

  @override
  void didUpdateWidget(TampilanKartuV2 old) {
    super.didUpdateWidget(old);
    if (identical(old.kartu, widget.kartu)) return;
    _buang();
    _indeks = _buat();
  }

  @override
  void dispose() {
    _buang();
    super.dispose();
  }

  /// Banyak baris info yang dipesan: 2 bila ada garis atau panel indikator.
  int get _barisInfo =>
      widget.grafik.any(
        (g) => g.grafik.garis.isNotEmpty || g.grafik.panelBawah != null,
      )
      ? 2
      : 1;

  /// Teks info grafik yang sedang ditunjuk; null bila tidak ada hover.
  String? _info() {
    for (final (k, n) in _indeks.indexed) {
      final i = n.value;
      if (i != null) {
        final g = widget.grafik[k];
        return teksInfoGrafikV2(g.grafik, g.deret, i);
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final k = widget.kartu;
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
              warna: warnaPeran(k.peran),
              info: const SizedBox.shrink(),
            ),
            const SizedBox(height: 8),
            // Baris info punya tempat sendiri di bawah judul (USULAN): di
            // kartu tiga kolom angkanya tidak muat di samping judul. Tingginya
            // tetap, jadi grafik tidak bergeser saat hover.
            SizedBox(
              height: _barisInfo * _tinggiBarisInfo,
              child: ListenableBuilder(
                listenable: Listenable.merge(_indeks),
                builder: (context, _) {
                  final teks = _info();
                  return teks == null
                      ? const SizedBox.shrink()
                      : Text(
                          teks,
                          key: const ValueKey('info-crosshair-kartu'),
                          maxLines: _barisInfo,
                          softWrap: false,
                          style: ZyText.isiTabelAngka.copyWith(
                            fontSize: 10.5,
                            height: _tinggiBarisInfo / 10.5,
                            color: warnaGarisCrosshair,
                          ),
                        );
                },
              ),
            ),
            for (final (i, g) in widget.grafik.indexed) ...[
              SizedBox(height: i == 0 ? 6 : 18),
              if (g.grafik.judul case final judul?)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    judul,
                    style: ZyText.isiTabelRapat.copyWith(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: ZyColors.textBright,
                    ),
                  ),
                ),
              _GrafikV2(
                key: ValueKey('grafik-teknikal-${k.id}-$i'),
                siap: g,
                indeks: _indeks[i],
              ),
            ],
            if (k.legenda.isNotEmpty) ...[
              const SizedBox(height: 10),
              _Legenda(k.legenda),
            ],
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

/// Kanvas grafik dan lapisan crosshair di RepaintBoundary masing-masing; gerak
/// mouse hanya mengubah [indeks].
class _GrafikV2 extends StatelessWidget {
  const _GrafikV2({required this.siap, required this.indeks, super.key});

  final GrafikSiap siap;
  final ValueNotifier<int?> indeks;

  @override
  Widget build(BuildContext context) {
    final g = siap.grafik;
    return SizedBox(
      height: tinggiGrafikV2(g),
      child: LayoutBuilder(
        builder: (context, batas) {
          final sx = SkalaX(lebar: batas.maxWidth, jumlahBar: g.bar.length);
          return MouseRegion(
            cursor: SystemMouseCursors.precise,
            onHover: (e) => indeks.value = sx.indeksDari(e.localPosition.dx),
            onExit: (_) => indeks.value = null,
            child: Stack(
              children: [
                Positioned.fill(
                  child: ExcludeSemantics(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: PainterGrafikV2(grafik: g, deret: siap.deret),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: ExcludeSemantics(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: PainterCrosshairV2(grafik: g, indeks: indeks),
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

/// Baris legenda: contoh garis (putus bila `putus`) dan teksnya.
class _Legenda extends StatelessWidget {
  const _Legenda(this.butir);

  final List<LegendaContoh> butir;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 12,
    runSpacing: 3,
    children: [
      for (final l in butir)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomPaint(
              size: const Size(14, 2),
              painter: _ContohGaris(warnaContoh(l.warna), putus: l.putus),
            ),
            const SizedBox(width: 4),
            Text(
              l.teks,
              style: ZyText.isiTabelRapat.copyWith(
                fontSize: 10.5,
                color: ZyColors.dim,
              ),
            ),
          ],
        ),
    ],
  );
}

class _ContohGaris extends CustomPainter {
  const _ContohGaris(this.warna, {required this.putus});

  final Color warna;
  final bool putus;

  @override
  void paint(Canvas canvas, Size size) {
    final cat = Paint()
      ..color = warna
      ..strokeWidth = size.height;
    final y = size.height / 2;
    if (!putus) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), cat);
      return;
    }
    for (var x = 0.0; x < size.width; x += 5) {
      final akhir = x + 3 < size.width ? x + 3 : size.width;
      canvas.drawLine(Offset(x, y), Offset(akhir, y), cat);
    }
  }

  @override
  bool shouldRepaint(_ContohGaris old) =>
      old.warna != warna || old.putus != putus;
}
