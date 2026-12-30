/// Potongan bersama tab BUY SELL (acuan 01 dan 02).
library;

import 'package:flutter/material.dart';

import '../../core/buy_sell/tabel_peluang.dart' show SisiTitik;
import '../../core/format/format_angka.dart';
import '../../ui/komponen/zy_focusable.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../detail/buy_sell/bingkai_kartu.dart' show TagKartu;
import '../detail/buy_sell/kartu_potensi.dart' show namaSisi, warnaSisi;

/// Lebar tabel kiri di acuan 1440 px.
const double lebarTabelAcuan = 1048;

/// Kotak bergaris dengan kepala opsional.
class Kotak extends StatelessWidget {
  const Kotak({required this.anak, this.judul, this.ket, this.kanan, super.key});

  final String? judul;
  final String? ket;
  final Widget? kanan;
  final List<Widget> anak;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: ZyColors.panel,
      border: Border.all(color: ZyColors.line),
      borderRadius: BorderRadius.circular(3),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (judul != null)
          Container(
            height: 35,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: ZyColors.line)),
            ),
            child: Row(
              children: [
                Text(judul!, style: ZyText.judulPanel),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    ket ?? '',
                    overflow: TextOverflow.ellipsis,
                    style: ZyText.keterangan.copyWith(color: ZyColors.dim),
                  ),
                ),
                ?kanan,
              ],
            ),
          ),
        ...anak,
      ],
    ),
  );
}

/// Kalimat penjelas di dalam [Kotak].
class Catatan extends StatelessWidget {
  const Catatan(this.teks, {this.redup = false, this.garis = false, super.key});

  final String teks;
  final bool redup;
  final bool garis;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: garis
        ? const BoxDecoration(
            border: Border(top: BorderSide(color: ZyColors.line)),
          )
        : null,
    child: Text(
      teks,
      style: ZyText.isiTabel.copyWith(
        color: redup ? ZyColors.dim : ZyColors.textBright,
        height: 1.5,
      ),
    ),
  );
}

/// Satu kolom: lebar tetap, atau mengisi sisa bila [lebar] null.
typedef Kolom = ({double? lebar, bool kanan, Widget isi});

Kolom kol(Widget isi, [double? lebar, bool kanan = false]) =>
    (lebar: lebar, kanan: kanan, isi: isi);

Widget _susun(List<Kolom> kolom) => Row(
  children: [
    for (final k in kolom)
      if (k.lebar == null)
        Expanded(child: _rata(k))
      else
        SizedBox(width: k.lebar, child: _rata(k)),
  ],
);

Widget _rata(Kolom k) => Align(
  alignment: k.kanan ? Alignment.centerRight : Alignment.centerLeft,
  child: k.isi,
);

Widget teks(String t, {Color? warna, bool mono = false, bool tebal = false}) =>
    Text(
      t,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      softWrap: false,
      style: (mono ? ZyText.isiTabelAngka : ZyText.isiTabel).copyWith(
        color: warna,
        fontWeight: tebal ? FontWeight.w600 : null,
      ),
    );

Widget judulKolom(String t) => Text(
  t,
  style: ZyText.keterangan.copyWith(color: ZyColors.dim, height: 1.25),
);

/// Baris judul kolom.
class KepalaTabel extends StatelessWidget {
  const KepalaTabel(
    this.kolom, {
    this.tinggi = 31,
    this.ruangKanan = 0,
    super.key,
  });

  final List<Kolom> kolom;
  final double tinggi;

  /// Ruang bilah gulir bila barisnya digulir di bawah judul (aturan h).
  final double ruangKanan;

  @override
  Widget build(BuildContext context) => Container(
    height: tinggi,
    padding: EdgeInsets.fromLTRB(12, 0, 12 + ruangKanan, 0),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: ZyColors.line)),
    ),
    child: _susun(kolom),
  );
}

/// Baris yang bisa dipilih (CM11).
class BarisPilih extends StatelessWidget {
  const BarisPilih({
    required this.kolom,
    required this.label,
    required this.terpilih,
    required this.onPilih,
    this.fokus,
    super.key,
  });

  final List<Kolom> kolom;

  /// Untuk pembaca layar.
  final String label;
  final bool terpilih;
  final VoidCallback onPilih;
  final FocusNode? fokus;

  @override
  Widget build(BuildContext context) => ZyFocusable(
    semanticLabel: label,
    selected: terpilih,
    radius: 0,
    focusNode: fokus,
    onTap: onPilih,
    builder: (context, hover, _) => Container(
      height: 30,
      padding: const EdgeInsets.only(left: 10, right: 12),
      decoration: BoxDecoration(
        color: terpilih || hover ? ZyColors.rowSel : null,
        border: Border(
          left: BorderSide(
            color: terpilih ? ZyColors.accent : Colors.transparent,
            width: 2,
          ),
          bottom: const BorderSide(color: ZyColors.rowLine),
        ),
      ),
      child: _susun(kolom),
    ),
  );
}

/// Tabel selebar paling sedikit [minimal]; di layar sempit digulir mendatar.
class TabelLebar extends StatelessWidget {
  const TabelLebar({required this.anak, this.minimal = lebarTabelAcuan, super.key});

  final Widget anak;
  final double minimal;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) => c.maxWidth >= minimal
        ? anak
        : SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(width: minimal, child: anak),
          ),
  );
}

/// "▲ BUY", "▼ SELL".
String teksSisi(SisiTitik s) =>
    '${s == SisiTitik.buy ? '▲' : '▼'} ${namaSisi(s)}';

Widget tagSisi(SisiTitik s, {bool putus = false}) => TagKartu(
  teksSisi(s),
  kecil: true,
  putus: putus,
  warna: warnaSisi(s),
  latar: putus
      ? Colors.transparent
      : s == SisiTitik.buy
      ? ZyColors.tagSegarBg
      : ZyColors.tagNegBg,
);

/// CM35. "✕ BUY" abu-abu.
Widget tagGugur(SisiTitik s) => Container(
  height: 16,
  padding: const EdgeInsets.symmetric(horizontal: 6),
  decoration: BoxDecoration(
    color: ZyColors.tagInfoBg,
    borderRadius: BorderRadius.circular(2),
  ),
  child: Center(
    widthFactor: 1,
    child: Text(
      '✕ ${namaSisi(s)}',
      style: ZyText.labelStatus.copyWith(color: ZyColors.textBright),
    ),
  ),
);

/// CM8, CM27. Perubahan bertanda dengan ▲ ▼; nol "0%", tidak ada "-".
({String teks, Color warna}) persenBertanda(double? x) {
  if (x == null) return (teks: teksKosong, warna: ZyColors.dim);
  if (x.abs() < 0.05) return (teks: '0%', warna: ZyColors.dim);
  return (
    teks: '${x > 0 ? '▲' : '▼'} ${formatTanda(x, 1)}%',
    warna: x > 0 ? ZyColors.up : ZyColors.tagNegFg,
  );
}

/// Rp miliar per hari, satu desimal.
String teksMiliar(double? rupiah) =>
    formatDesimal(rupiah == null ? null : rupiah / 1e9, 1);

/// CM7. Satu-satunya tulisan bintang di tab ini; artinya selalu Watchlist.
const String bintangWatchlist = '★';

/// Kode saham dengan tanda Watchlist dan B (Broker).
Widget selKode(String kode, {required bool pilihan, required bool broker}) =>
    Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          kode,
          style: ZyText.isiTabelAngka.copyWith(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (pilihan) ...[
          const SizedBox(width: 6),
          Text(bintangWatchlist, style: ZyText.keterangan.copyWith(color: ZyColors.warn)),
        ],
        if (broker) ...[
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            color: ZyColors.tagSebagianBg,
            child: Text(
              'B',
              style: ZyText.labelStatus.copyWith(color: ZyColors.warn),
            ),
          ),
        ],
      ],
    );
