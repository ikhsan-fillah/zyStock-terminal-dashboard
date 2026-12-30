/// DD63, DD64. Toolbar 39 px dan baris nilai chart Detail saham.
library;

import 'package:flutter/material.dart';

import '../../../ui/komponen/zy_focusable.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';

/// Bagian chart Detail yang diisi halaman.
class BarisChartDetail {
  /// Membuat bagian.
  const BarisChartDetail({
    required this.info,
    this.awal = const SizedBox.shrink(),
    this.akhir = const SizedBox.shrink(),
    this.teksNilai = '',
    this.lebarTambahan = 0,
    this.barisTanda,
  });

  /// LB3. Baris di bawah toolbar; null = tidak ada.
  final Widget? barisTanda;

  /// Tombol di ujung kiri toolbar (buka-tutup panel saham).
  final Widget awal;

  /// Tombol di ujung kanan toolbar (Perbesar atau Kecilkan).
  final Widget akhir;

  /// Nilai O H L C, volume, dan keterangan harga di atas grafik.
  final Widget info;

  /// Teks O H L C di [info], untuk mengukur apakah ia muat sebaris dengan
  /// legenda MA. Bila tidak, keduanya dipecah menjadi dua baris.
  final String teksNilai;

  /// Lebar tag tambahan di depan nilai (jenuh bawah).
  final double lebarTambahan;
}

/// Tinggi toolbar (DD63).
const double tinggiToolbarDetail = 39;

/// Tinggi baris nilai di atas grafik (DD64).
const double tinggiBarisNilai = 24;

/// Tambahan tinggi bila baris nilai dipecah dua (lebar sempit). USULAN.
const double tambahBarisNilai = 16;

/// Toolbar satu baris: [awal] | rentang | indikator ... [akhir]. Bila tidak
/// muat, deretan indikator digulir mendatar tanpa bilah (DD63); tombol di kedua
/// ujung tetap terlihat.
class ToolbarDetailChart extends StatelessWidget {
  /// Membuat toolbar.
  const ToolbarDetailChart({
    required this.awal,
    required this.akhir,
    this.rentang = const [],
    this.indikator = const [],
    super.key,
  });

  /// Tombol ujung kiri.
  final Widget awal;

  /// Tombol ujung kanan.
  final Widget akhir;

  /// Chip rentang.
  final List<Widget> rentang;

  /// Chip indikator.
  final List<Widget> indikator;

  static const Widget _pemisah = Padding(
    padding: EdgeInsets.symmetric(horizontal: 5),
    child: SizedBox(
      width: 1,
      height: 16,
      child: ColoredBox(color: ZyColors.lineControl),
    ),
  );

  static List<Widget> _berjarak(List<Widget> chip) => [
    for (final (i, c) in chip.indexed) ...[
      if (i > 0) const SizedBox(width: 3),
      c,
    ],
  ];

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('dd-toolbar-chart'),
    height: tinggiToolbarDetail,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
    ),
    child: Row(
      children: [
        awal,
        if (rentang.isNotEmpty) ...[_pemisah, ..._berjarak(rentang), _pemisah],
        Expanded(
          child: SingleChildScrollView(
            key: const ValueKey('dd-gulir-indikator'),
            scrollDirection: Axis.horizontal,
            child: Row(children: _berjarak(indikator)),
          ),
        ),
        const SizedBox(width: 6),
        akhir,
      ],
    ),
  );
}

/// Tombol kecil 23 px di toolbar chart. Terpilih ditandai latar dan garis
/// aksen serta status "selected" untuk pembaca layar.
class ChipChart extends StatelessWidget {
  /// Membuat tombol.
  const ChipChart({
    required this.label,
    required this.nyala,
    required this.ucap,
    required this.onTap,
    this.angka = false,
    this.rapat = false,
    this.warnaTeks,
    super.key,
  });

  /// Teks tombol.
  final String label;

  /// Terpilih.
  final bool nyala;

  /// Label pembaca layar.
  final String ucap;

  /// Aksi.
  final VoidCallback onTap;

  /// Teks angka (mono), untuk chip rentang.
  final bool angka;

  /// Jarak dalam 6 px (toolbar Detail), bukan 9.
  final bool rapat;

  /// Warna teks bila tidak [nyala].
  final Color? warnaTeks;

  @override
  Widget build(BuildContext context) => ZyFocusable(
    radius: 2,
    selected: nyala,
    semanticLabel: ucap,
    onTap: onTap,
    builder: (context, hover, fokus) => Container(
      height: 23,
      padding: EdgeInsets.symmetric(horizontal: rapat ? 6 : 9),
      decoration: BoxDecoration(
        color: nyala || hover ? ZyColors.rowSel : null,
        border: Border.all(
          color: nyala ? ZyColors.accent : ZyColors.lineControl,
        ),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Center(
        widthFactor: 1,
        child: Text(
          label,
          maxLines: 1,
          softWrap: false,
          style: (angka ? ZyText.isiTabelAngka : ZyText.keterangan).copyWith(
            fontSize: 11.5,
            color: nyala ? ZyColors.text : (warnaTeks ?? ZyColors.dim),
          ),
        ),
      ),
    ),
  );
}
