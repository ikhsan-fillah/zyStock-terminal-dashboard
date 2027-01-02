import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/chart/peta_koordinat.dart';
import '../../core/chart/zoom_chart.dart' show zoomDetail;
import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/format/perubahan.dart';
import '../../core/swing/rencana_level.dart';
import '../../data/models/price_bar.dart';
import '../../ui/komponen/zy_change_text.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_toggle_group.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../utama/chart/painter_chart.dart'
    show gayaSumbu, gambarTeks, teksSumbuHarga;
import '../utama/chart/tooltip_chart.dart' show teksPerubahan;
import '../utama/data_utama.dart';
import 'format_swing.dart';

/// Jumlah bar awal yang digambar di chart swing (bisa diubah dengan chip atau
/// scroll mouse, seperti chart Detail).
const int jumlahBarChartSwing = 45;

/// Tinggi chart swing: plot 300 (DD78) dan baris tanggal 16.
const double tinggiChartSwing = 316;

/// Lebar margin kanan untuk label garis level (TP2, TP1, Entry, SL).
const double lebarSumbuChartSwing = 78;

/// Tinggi baris tanggal di bawah plot.
const double _tinggiTanggal = 16;

/// Chart harga terakhir saham [kode] dengan zona entry, SL, TP1, dan TP2
/// dari [level]. Tiap garis diberi label teks (SL, TP1, TP2) dan gaya garis
/// putus-putus, bukan hanya warna. Zoom seperti chart Detail: chip 30H sampai
/// 120H dan scroll mouse di atas chart (naik: masuk, turun: keluar).
class ChartSwing extends ConsumerStatefulWidget {
  /// Membuat chart. [tanggalAnalisa] ditandai dengan garis tegak bila ada di
  /// jendela.
  const ChartSwing({
    required this.kode,
    required this.level,
    required this.tanggalAnalisa,
    super.key,
  });

  /// Kode saham.
  final String kode;

  /// Level yang digambar (saran atau hasil penyesuaian).
  final RencanaLevel? level;

  /// Tanggal analisa.
  final DateTime tanggalAnalisa;

  @override
  ConsumerState<ChartSwing> createState() => _ChartSwingState();
}

class _ChartSwingState extends ConsumerState<ChartSwing> {
  int _jumlah = jumlahBarChartSwing;

  /// Indeks bar yang ditunjuk mouse (relatif jendela), null = tidak ada.
  final ValueNotifier<int?> _indeks = ValueNotifier<int?>(null);

  /// Posisi mouse di area chart, untuk garis datar dan tag harga di sumbu.
  final ValueNotifier<Offset?> _posisi = ValueNotifier<Offset?>(null);

  @override
  void dispose() {
    _indeks.dispose();
    _posisi.dispose();
    super.dispose();
  }

  void _keluar() {
    _indeks.value = null;
    _posisi.value = null;
  }

  void _atur(int jumlah) {
    _keluar();
    setState(() => _jumlah = zoomDetail.jepit(jumlah));
  }

  @override
  Widget build(BuildContext context) {
    final bar = ref.watch(barUtamaProvider(widget.kode));
    return bar.when(
      loading: () => const SizedBox(
        height: tinggiChartSwing,
        child: Center(child: Text('Memuat harga…', style: ZyText.catatan)),
      ),
      error: (_, _) => const ZyEmptyState(
        judul: 'Harga gagal dibaca',
        penjelasan: 'Chart analisa tidak bisa digambar tanpa harga.',
      ),
      data: (daftar) {
        final lengkap = [
          for (final b in daftar)
            if (b.lengkap) b,
        ];
        if (lengkap.isEmpty) {
          return const ZyEmptyState(
            judul: 'Belum ada data harga',
            penjelasan: 'Chart analisa tidak bisa digambar tanpa harga.',
          );
        }
        final l = widget.level;
        final tampil = math.min(_jumlah, lengkap.length);
        final ringkas =
            'Chart $tampil hari terakhir ${widget.kode}'
            '${l == null ? '' : ', zona entry ${teksLevel(l.zonaBawah)} sampai '
                      '${teksLevel(l.zonaAtas)}, stop loss ${teksLevel(l.sl)}, '
                      'TP1 ${teksLevel(l.tp1)}, TP2 ${teksLevel(l.tp2)}'}';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                // Rentang hasil zoom (bukan chip): tidak ada chip menyala (-1).
                ZyToggleGroup<int>(
                  kecil: true,
                  value: zoomDetail.adalahPreset(_jumlah) ? _jumlah : -1,
                  onChanged: _atur,
                  items: [
                    for (final r in zoomDetail.chip)
                      ZyToggleItem(r, zoomDetail.labelChip(r)),
                  ],
                ),
                const SizedBox(width: 10),
                Text(
                  '$tampil hari bursa terlihat',
                  key: const ValueKey('teks-hari-terlihat-swing'),
                  style: ZyText.catatan,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Listener(
              // Scroll di atas chart = zoom (naik: masuk, turun: keluar).
              onPointerSignal: (e) {
                if (e is PointerScrollEvent && e.scrollDelta.dy != 0) {
                  GestureBinding.instance.pointerSignalResolver.register(
                    e,
                    (_) => _atur(
                      zoomDetail.zoom(_jumlah, masuk: e.scrollDelta.dy < 0),
                    ),
                  );
                }
              },
              child: LayoutBuilder(
                builder: (context, batas) {
                  final painter = PainterChartSwing(
                    bar: lengkap,
                    level: widget.level,
                    tanggalAnalisa: widget.tanggalAnalisa,
                    jumlah: _jumlah,
                  );
                  final lebarPlot = batas.maxWidth - lebarSumbuChartSwing;
                  return MouseRegion(
                    key: const ValueKey('area-chart-swing'),
                    cursor: SystemMouseCursors.precise,
                    onHover: (e) {
                      _posisi.value = e.localPosition;
                      _indeks.value = lebarPlot <= 0
                          ? null
                          : PetaX(
                              lebar: lebarPlot,
                              jumlah: painter.jendela.length,
                            ).indeksDariX(e.localPosition.dx);
                    },
                    onExit: (_) => _keluar(),
                    child: Semantics(
                      label: ringkas,
                      image: true,
                      excludeSemantics: true,
                      child: ExcludeSemantics(
                        child: SizedBox(
                          height: tinggiChartSwing,
                          width: double.infinity,
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: RepaintBoundary(
                                  child: CustomPaint(painter: painter),
                                ),
                              ),
                              Positioned.fill(
                                child: RepaintBoundary(
                                  child: CustomPaint(
                                    painter: PainterCrosshairSwing(
                                      kode: widget.kode,
                                      bar: lengkap,
                                      jumlah: _jumlah,
                                      level: widget.level,
                                      indeks: _indeks,
                                      posisi: _posisi,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Peta harga ke y untuk chart swing: rentang bar di [jendela] ditambah semua
/// level di [level], supaya garis level selalu terlihat. Dipakai bersama oleh
/// painter chart dan crosshair, jadi tag harga di sumbu persis sejajar garis.
PetaHarga petaHargaSwing(
  List<PriceBar> jendela,
  RencanaLevel? level,
  double tinggiPlot,
) {
  var tinggi = double.negativeInfinity;
  var rendah = double.infinity;
  for (final b in jendela) {
    tinggi = math.max(tinggi, b.high!);
    rendah = math.min(rendah, b.low!);
  }
  if (level != null) {
    for (final v in [
      level.zonaBawah,
      level.zonaAtas,
      level.sl,
      level.tp1,
      level.tp2,
    ]) {
      if (!v.isFinite) continue;
      tinggi = math.max(tinggi, v);
      rendah = math.min(rendah, v);
    }
  }
  return PetaHarga.dengan(
    atas: 4,
    tinggi: tinggiPlot - 8,
    tertinggi: tinggi,
    terendah: rendah,
  );
}

/// Painter chart swing. Candle sederhana, zona entry sebagai pita, dan tiga
/// garis level berlabel. Warna hanya dari [ZyColors].
class PainterChartSwing extends CustomPainter {
  /// Membuat painter dari [bar] (terlama dulu, OHLC lengkap).
  const PainterChartSwing({
    required this.bar,
    required this.level,
    required this.tanggalAnalisa,
    this.jumlah = jumlahBarChartSwing,
  });

  /// Jumlah bar terakhir yang digambar.
  final int jumlah;

  /// Semua bar yang tersedia; yang digambar [jumlah] terakhir.
  final List<PriceBar> bar;

  /// Level yang digambar; null berarti hanya candle.
  final RencanaLevel? level;

  /// Tanggal analisa.
  final DateTime tanggalAnalisa;

  /// Bar yang digambar.
  List<PriceBar> get jendela =>
      bar.length <= jumlah ? bar : bar.sublist(bar.length - jumlah);

  void _teks(
    Canvas canvas,
    String teks,
    Offset posisi,
    Color warna, {
    bool rataKanan = false,
    double ukuran = 10,
    FontWeight berat = FontWeight.w500,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: teks,
        style: ZyText.isiTabelAngka.copyWith(
          color: warna,
          fontSize: ukuran,
          fontWeight: berat,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    tp.paint(canvas, rataKanan ? posisi - Offset(tp.width, 0) : posisi);
  }

  void _garisPutus(Canvas canvas, double y, double lebar, Paint cat) {
    for (var x = 0.0; x < lebar; x += 8) {
      canvas.drawLine(Offset(x, y), Offset(math.min(x + 5, lebar), y), cat);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final data = jendela;
    if (data.isEmpty ||
        size.width <= lebarSumbuChartSwing ||
        size.height <= 40) {
      return;
    }
    final lebarPlot = size.width - lebarSumbuChartSwing;
    final tinggiPlot = size.height - _tinggiTanggal;

    final l = level;
    final petaX = PetaX(lebar: lebarPlot, jumlah: data.length);
    final peta = petaHargaSwing(data, l, tinggiPlot);

    final cat = Paint()
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    // Zona entry (pita biru tipis), seperti kanvas. Angkanya ada di label
    // garis Entry dan di kotak Zona entry.
    if (l != null) {
      final atas = peta.y(math.max(l.zonaBawah, l.zonaAtas));
      final bawah = peta.y(math.min(l.zonaBawah, l.zonaAtas));
      canvas.drawRect(
        Rect.fromLTRB(0, atas, lebarPlot, math.max(bawah, atas + 2)),
        Paint()..color = ZyColors.accent.withValues(alpha: 0.12),
      );
    }

    // Candle.
    for (var i = 0; i < data.length; i++) {
      final b = data[i];
      final x = petaX.xTengah(i);
      final naik = b.close! > b.open!;
      final turun = b.close! < b.open!;
      final warna = naik
          ? ZyColors.up
          : (turun ? ZyColors.down : ZyColors.mute);
      cat
        ..color = warna
        ..strokeWidth = 1;
      canvas.drawLine(
        Offset(x, peta.y(b.high!)),
        Offset(x, peta.y(b.low!)),
        cat,
      );
      final atasBadan = peta.y(math.max(b.open!, b.close!));
      final bawahBadan = peta.y(math.min(b.open!, b.close!));
      canvas.drawRect(
        Rect.fromLTRB(
          x - petaX.lebarBadan / 2,
          atasBadan,
          x + petaX.lebarBadan / 2,
          math.max(bawahBadan, atasBadan + 1),
        ),
        Paint()..color = warna,
      );
    }

    // Garis tegak tanggal analisa.
    final hari = DateTime.utc(
      tanggalAnalisa.year,
      tanggalAnalisa.month,
      tanggalAnalisa.day,
    );
    final idx = data.indexWhere(
      (b) =>
          DateTime.utc(b.tradeDate.year, b.tradeDate.month, b.tradeDate.day) ==
          hari,
    );
    if (idx >= 0) {
      final x = petaX.xTengah(idx);
      cat
        ..color = ZyColors.dim
        ..strokeWidth = 1;
      for (var y = 0.0; y < tinggiPlot; y += 6) {
        canvas.drawLine(
          Offset(x, y),
          Offset(x, math.min(y + 3, tinggiPlot)),
          cat,
        );
      }
      _teks(
        canvas,
        'Analisa',
        Offset(math.min(x + 4, lebarPlot - 50), 2),
        ZyColors.dim,
      );
    }

    // Garis level berlabel (putus-putus + teks).
    if (l != null) {
      void garisLevel(double nilai, String nama, Color warna) {
        if (!nilai.isFinite) return;
        final y = peta.y(nilai);
        cat
          ..color = warna
          ..strokeWidth = 1;
        _garisPutus(canvas, y, lebarPlot, cat);
        // Label di margin kanan, sejajar garis (seperti kanvas).
        _teks(
          canvas,
          '$nama ${teksLevel(nilai)}',
          Offset(lebarPlot + 6, y - 6),
          warna,
        );
      }

      garisLevel(l.tp2, 'TP2', ZyColors.up);
      garisLevel(l.tp1, 'TP1', ZyColors.up);
      garisLevel((l.zonaBawah + l.zonaAtas) / 2, 'Entry', ZyColors.accent);
      garisLevel(l.sl, 'SL', ZyColors.down);
    }

    // Tanggal awal dan akhir jendela.
    _teks(
      canvas,
      formatTanggal(data.first.tradeDate),
      Offset(0, tinggiPlot + 2),
      ZyColors.mute,
    );
    _teks(
      canvas,
      formatTanggal(data.last.tradeDate),
      Offset(lebarPlot, tinggiPlot + 2),
      ZyColors.mute,
      rataKanan: true,
    );
  }

  @override
  bool shouldRepaint(PainterChartSwing lama) =>
      !identical(lama.bar, bar) ||
      lama.level != level ||
      lama.tanggalAnalisa != tanggalAnalisa ||
      lama.jumlah != jumlah;
}

/// Isi tooltip hover satu bar chart swing: tanggal, B/T/R/P, volume lot, dan
/// perubahan terhadap tutup sebelumnya dengan ▲▼ dan tanda (bukan hanya warna).
/// Nilai yang tidak ada ditulis "-".
class IsiTooltipSwing {
  /// Membuat isi tooltip.
  const IsiTooltipSwing({required this.baris, required this.arah});

  /// Menyusun isi untuk bar ke-[indeks] pada [bar] (terlama dulu).
  factory IsiTooltipSwing.dari(String kode, List<PriceBar> bar, int indeks) {
    final b = bar[indeks];
    String h(double? v) => formatHargaKode(kode, v);
    double? persen;
    if (indeks > 0 && b.close != null) {
      final lalu = bar[indeks - 1].close;
      if (lalu != null && lalu != 0) persen = (b.close! - lalu) / lalu * 100;
    }
    persen = bulatkanUntukTampil(persen, 2);
    final arah = ZyArah.dari(persen);
    return IsiTooltipSwing(
      baris: [
        formatTanggalHari(b.tradeDate),
        'B ${h(b.open)}   T ${h(b.high)}',
        'R ${h(b.low)}   P ${h(b.close)}',
        'Vol ${formatVolumeLot(kode, b.volume)} lot',
        teksPerubahan(arah, persen),
      ],
      arah: arah,
    );
  }

  /// Lima baris: tanggal, "B … T …", "R … P …", volume, perubahan.
  final List<String> baris;

  /// Arah perubahan, untuk warna baris terakhir.
  final ZyArah arah;
}

/// Lapisan crosshair (garis tegak) dan tooltip chart swing. Hanya mendengarkan
/// [indeks], jadi gerak mouse tidak menggambar ulang candle.
class PainterCrosshairSwing extends CustomPainter {
  /// Membuat painter. [indeks] relatif jendela [jumlah] bar terakhir.
  PainterCrosshairSwing({
    required this.kode,
    required this.bar,
    required this.jumlah,
    required this.level,
    required this.indeks,
    required this.posisi,
  }) : super(repaint: Listenable.merge([indeks, posisi]));

  /// Kode saham.
  final String kode;

  /// Semua bar (terlama dulu, OHLC lengkap).
  final List<PriceBar> bar;

  /// Jumlah bar terakhir yang digambar.
  final int jumlah;

  /// Level yang digambar chart (ikut menentukan rentang harga di sumbu).
  final RencanaLevel? level;

  /// Indeks bar yang ditunjuk (relatif jendela), null = tidak ada.
  final ValueListenable<int?> indeks;

  /// Posisi mouse di kanvas.
  final ValueListenable<Offset?> posisi;

  static final TextStyle _gaya = ZyText.isiTabelAngka.copyWith(
    fontSize: 11,
    color: ZyColors.text,
    height: 1.25,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final i = indeks.value;
    final awal = bar.length <= jumlah ? 0 : bar.length - jumlah;
    final n = bar.length - awal;
    final lebarPlot = size.width - lebarSumbuChartSwing;
    if (i == null || i < 0 || i >= n || lebarPlot <= 0) return;
    final x = PetaX(lebar: lebarPlot, jumlah: n).xTengah(i);
    final xPiksel = x.roundToDouble() + 0.5;
    canvas.drawLine(
      Offset(xPiksel, 0),
      Offset(xPiksel, size.height - _tinggiTanggal),
      Paint()
        ..color = ZyColors.dim.withValues(alpha: 0.55)
        ..strokeWidth = 1,
    );

    // Garis datar dan tag harga di sumbu kanan, bila mouse di area plot.
    final p = posisi.value;
    final tinggiPlot = size.height - _tinggiTanggal;
    if (p != null && p.dy >= 4 && p.dy <= tinggiPlot - 4) {
      final peta = petaHargaSwing(bar.sublist(awal), level, tinggiPlot);
      final y = p.dy.roundToDouble() + 0.5;
      canvas.drawLine(
        Offset(0, y),
        Offset(lebarPlot, y),
        Paint()
          ..color = ZyColors.dim.withValues(alpha: 0.55)
          ..strokeWidth = 1,
      );
      final tag = Rect.fromLTWH(lebarPlot + 2, y - 8, 60, 16);
      canvas.drawRRect(
        RRect.fromRectAndRadius(tag, const Radius.circular(2)),
        Paint()..color = ZyColors.lineControl,
      );
      gambarTeks(
        canvas,
        teksSumbuHarga(kode, peta.harga(p.dy)),
        tag.center.dx,
        tag.center.dy,
        gayaSumbu.copyWith(color: ZyColors.text),
        rata: 0,
      );
    }

    final isi = IsiTooltipSwing.dari(kode, bar, awal + i);
    final painters = <TextPainter>[
      for (var k = 0; k < isi.baris.length; k++)
        TextPainter(
          text: TextSpan(
            text: isi.baris[k],
            style: k == isi.baris.length - 1
                ? _gaya.copyWith(
                    color: isi.arah.warna,
                    fontWeight: FontWeight.w600,
                  )
                : k == 0
                ? _gaya.copyWith(fontWeight: FontWeight.w600)
                : _gaya,
          ),
          textDirection: TextDirection.ltr,
          maxLines: 1,
        )..layout(),
    ];
    final lebarIsi = painters.fold<double>(0, (m, t) => math.max(m, t.width));
    final tinggiIsi = painters.fold<double>(0, (m, t) => m + t.height);
    const pad = 8.0;
    final lebar = lebarIsi + pad * 2;
    final tinggi = tinggiIsi + pad * 2;
    // Di kanan kursor; pindah ke kiri bila tidak muat.
    var kiri = x + 14;
    if (kiri + lebar > lebarPlot) kiri = x - 14 - lebar;
    kiri = math.max(0, kiri);
    final kotak = Rect.fromLTWH(kiri, 4, lebar, tinggi);
    final bentuk = RRect.fromRectAndRadius(kotak, const Radius.circular(4));
    canvas.drawRRect(bentuk, Paint()..color = ZyColors.rowSel);
    canvas.drawRRect(
      bentuk,
      Paint()
        ..color = ZyColors.lineControl
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    var y = kotak.top + pad;
    for (final t in painters) {
      t.paint(canvas, Offset(kiri + pad, y));
      y += t.height;
      t.dispose();
    }
  }

  @override
  bool shouldRepaint(PainterCrosshairSwing lama) =>
      !identical(lama.bar, bar) ||
      lama.jumlah != jumlah ||
      lama.kode != kode ||
      lama.level != level;
}
