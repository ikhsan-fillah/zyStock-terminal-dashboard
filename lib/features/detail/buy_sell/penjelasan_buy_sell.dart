/// IN4. Panel penjelasan tab BUY SELL. Kalimat dan angka disalin dari
/// `docs/2026-12-29/buy-sell/ukuran/05`, `05g`, `05i` sampai `05m`.
library;

import 'package:flutter/material.dart';

import '../../../ui/komponen/zy_focusable.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import 'teks_penjelasan.dart';

enum TabPenjelasan {
  cara('Cara membacanya'),
  asal('Dari mana peluangnya'),
  uji('Hasil uji'),
  arti('Arti tiap label');

  const TabPenjelasan(this.label);

  final String label;
}

class PenjelasanBuySell extends StatefulWidget {
  const PenjelasanBuySell({
    required this.terkuat,
    this.siang = false,
    super.key,
  });

  /// Hari ini masih harga siang: kartu ketiga menambah dua butir (acuan 05).
  final bool siang;

  /// Saham terkuat tidak punya "Dari mana peluangnya" (IN4).
  final bool terkuat;

  @override
  State<PenjelasanBuySell> createState() => _PenjelasanState();
}

class _PenjelasanState extends State<PenjelasanBuySell> {
  TabPenjelasan _tab = TabPenjelasan.cara;

  @override
  Widget build(BuildContext context) {
    final tab = widget.terkuat && _tab == TabPenjelasan.asal
        ? TabPenjelasan.cara
        : _tab;
    return Container(
      decoration: BoxDecoration(
        color: ZyColors.panel,
        border: Border.all(color: ZyColors.line),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: ZyColors.line)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Wrap(
              spacing: 22,
              children: [
                for (final t in TabPenjelasan.values)
                  if (!widget.terkuat || t != TabPenjelasan.asal)
                    ZyFocusable(
                      key: Key('bs-jelas-${t.name}'),
                      selected: t == tab,
                      radius: 0,
                      onTap: () => setState(() => _tab = t),
                      builder: (context, hover, _) => Container(
                        height: 36,
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: t == tab
                                  ? ZyColors.accent
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                        ),
                        // Tanpa `alignment`: di dalam Wrap itu membuat
                        // tombol melebar satu baris penuh.
                        child: Center(
                          widthFactor: 1,
                          child: Text(
                            t.label,
                            style: ZyText.isiTabel.copyWith(
                              fontWeight: t == tab ? FontWeight.w600 : null,
                              color: t == tab ? ZyColors.text : ZyColors.dim,
                            ),
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: switch (tab) {
              TabPenjelasan.cara =>
                widget.terkuat ? _caraTerkuat() : _caraTitik(widget.siang),
              TabPenjelasan.asal => _asal(),
              TabPenjelasan.uji => widget.terkuat ? _ujiTerkuat() : _ujiTitik(),
              TabPenjelasan.arti => _arti(),
            },
          ),
        ],
      ),
    );
  }
}

const TextStyle _isi = ZyText.isiTabel;

/// Gaya tag di judul kartu (acuan 05, 05g, 08).
enum _Tag { beli, jual, beliPersen, jualPersen, netral }

Widget _tag(String teks, _Tag gaya) {
  final (warna, latar, garis) = switch (gaya) {
    _Tag.beli => (ZyColors.bg0, ZyColors.up, null),
    _Tag.jual => (ZyColors.bg0, ZyColors.tagNegFg, null),
    _Tag.beliPersen => (ZyColors.up, ZyColors.tagSegarBg, ZyColors.up),
    _Tag.jualPersen => (
      ZyColors.tagNegFg,
      ZyColors.tagNegBg,
      ZyColors.tagNegFg,
    ),
    _Tag.netral => (ZyColors.text, Colors.transparent, ZyColors.dim),
  };
  return Container(
    height: 16,
    padding: const EdgeInsets.symmetric(horizontal: 6),
    decoration: BoxDecoration(
      color: latar,
      borderRadius: BorderRadius.circular(2),
      border: garis == null ? null : Border.all(color: garis),
    ),
    child: Center(
      widthFactor: 1,
      child: Text(
        teks,
        style: _isi.copyWith(
          fontSize: 10,
          height: 1,
          fontWeight: FontWeight.w600,
          color: warna,
        ),
      ),
    ),
  );
}

Widget _kartu(List<Widget> judul, List<String> butir) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
  decoration: BoxDecoration(
    border: Border.all(color: ZyColors.line),
    borderRadius: BorderRadius.circular(3),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(spacing: 7, children: judul),
      for (final (i, b) in butir.indexed)
        Padding(
          padding: EdgeInsets.only(top: i == 0 ? 8 : 3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(width: 17, child: Text('•', style: _isi)),
              Expanded(
                child: Text(
                  b,
                  style: _isi.copyWith(color: ZyColors.textBright),
                ),
              ),
            ],
          ),
        ),
    ],
  ),
);

Widget _tigaKartu(List<Widget> anak) => IntrinsicHeight(
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, a) in anak.indexed) ...[
        if (i > 0) const SizedBox(width: 12),
        Expanded(child: a),
      ],
    ],
  ),
);

Widget _judulKartu(String teks) =>
    Text(teks, style: _isi.copyWith(fontWeight: FontWeight.w600));

Widget _caraTitik(bool siang) => _tigaKartu([
  _kartu([
    _tag('▲ BUY', _Tag.beli),
    _tag('▼ SELL', _Tag.jual),
  ], butirTitikBalik),
  _kartu([
    _tag('▲ BUY 75%', _Tag.beliPersen),
    _tag('▼ SELL 75%', _Tag.jualPersen),
  ], butirCalon),
  _kartu([_judulKartu('Yang dipakai untuk memutuskan')], butirPutusan(siang)),
]);

Widget _caraTerkuat() => _tigaKartu([
  _kartu([_tag('▲ BUY', _Tag.beli)], butirTerkuatBuy),
  _kartu([_tag('▼ SELL', _Tag.jual)], butirTerkuatSell),
  _kartu([_tag('Tren patah', _Tag.netral)], butirTrenPatah),
]);

/// Tabel sederhana: kolom pertama lebih lebar, sisanya rata kanan.
Widget _tabel(List<List<String>> baris, {List<int>? lebar}) => Table(
  columnWidths: {
    for (final (i, w) in (lebar ?? const [2]).indexed)
      i: FlexColumnWidth(w.toDouble()),
  },
  children: [
    for (final (r, b) in baris.indexed)
      TableRow(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
        ),
        children: [
          for (final (i, sel) in b.indexed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
              child: Text(
                sel,
                textAlign: i == 0 ? TextAlign.left : TextAlign.right,
                style: r == 0 ? ZyText.keterangan : _isi,
              ),
            ),
        ],
      ),
  ],
);

Widget _catatan(String t) => Padding(
  padding: const EdgeInsets.only(top: 8),
  child: Text(t, style: ZyText.catatan),
);

const _jarakPeluang = [
  ['1 hari', '26%', '42%', '54%', '67%', '79%', '89%'],
  ['2 hari', '29%', '44%', '60%', '73%', '83%', '91%'],
  ['3 hari', '31%', '49%', '62%', '75%', '84%', '94%'],
  ['5 hari', '30%', '57%', '73%', '81%', '91%', '97%'],
  ['7 hari', '44%', '65%', '83%', '93%', '97%', '99%'],
  ['9 hari', '62%', '88%', '97%', '99%', '100%', '100%'],
];

Widget _asal() => Row(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Expanded(
      child: _tabel(
        [
          const [
            'Calon dasar sudah bertahan',
            'Jarak harga sampai 0,5',
            '0,5–1',
            '1–1,5',
            '1,5–2',
            '2–3',
            'di atas 3',
          ],
          ..._jarakPeluang,
        ],
        lebar: const [2, 2, 1, 1, 1, 1, 1],
      ),
    ),
    const SizedBox(width: 24),
    Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text(paragrafAsal[0], style: _isi),
          Text(paragrafAsal[1], style: _isi),
          Text(paragrafAsal[2], style: _isi),
          Text(paragrafAsal[3], style: _isi),
          Text(paragrafAsal[4], style: _isi),
        ],
      ),
    ),
  ],
);

Widget _ujiTitik() => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [
    _tabel(tabelUjiPotensi),
    _catatan(catatanUjiPotensi),
    const SizedBox(height: 12),
    _tabel(tabelUjiCandle),
    _catatan(catatanUjiCandle),
  ],
);

Widget _ujiTerkuat() => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [_tabel(tabelUjiTerkuat), _catatan(catatanUjiTerkuat)],
);

Widget _arti() => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [
    _tabel(tabelArtiLabel, lebar: const [2, 7, 2, 2]),
    _catatan(catatanArtiLabel),
  ],
);
