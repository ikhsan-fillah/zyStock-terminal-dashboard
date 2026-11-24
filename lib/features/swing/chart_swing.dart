import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/chart/peta_koordinat.dart';
import '../../core/chart/zoom_chart.dart' show zoomDetail;
import '../../core/format/format_tanggal.dart';
import '../../core/swing/rencana_level.dart';
import '../../data/models/price_bar.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_toggle_group.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../utama/data_utama.dart';
import 'format_swing.dart';

/// Jumlah bar awal yang digambar di chart swing (bisa diubah dengan chip atau
/// scroll mouse, seperti chart Detail).
const int jumlahBarChartSwing = 45;

/// Tinggi chart swing.
const double tinggiChartSwing = 226;

/// Lebar margin kanan untuk label garis level (TP2, TP1, Entry, SL).
const double _lebarSumbu = 78;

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

  void _atur(int jumlah) => setState(() => _jumlah = zoomDetail.jepit(jumlah));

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
            const SizedBox(height: 6),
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
              child: Semantics(
                label: ringkas,
                image: true,
                excludeSemantics: true,
                child: ExcludeSemantics(
                  child: SizedBox(
                    height: tinggiChartSwing,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: PainterChartSwing(
                        bar: lengkap,
                        level: widget.level,
                        tanggalAnalisa: widget.tanggalAnalisa,
                        jumlah: _jumlah,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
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
    if (data.isEmpty || size.width <= _lebarSumbu || size.height <= 40) return;
    final lebarPlot = size.width - _lebarSumbu;
    final tinggiPlot = size.height - _tinggiTanggal;

    var tinggi = double.negativeInfinity;
    var rendah = double.infinity;
    for (final b in data) {
      tinggi = math.max(tinggi, b.high!);
      rendah = math.min(rendah, b.low!);
    }
    final l = level;
    if (l != null) {
      for (final v in [l.zonaBawah, l.zonaAtas, l.sl, l.tp1, l.tp2]) {
        if (!v.isFinite) continue;
        tinggi = math.max(tinggi, v);
        rendah = math.min(rendah, v);
      }
    }
    final petaX = PetaX(lebar: lebarPlot, jumlah: data.length);
    final peta = PetaHarga.dengan(
      atas: 4,
      tinggi: tinggiPlot - 8,
      tertinggi: tinggi,
      terendah: rendah,
    );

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
        'ANALISA',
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
