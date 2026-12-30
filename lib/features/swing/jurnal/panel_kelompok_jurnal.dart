/// Tabel "Per arah" dan "Per keyakinan".
library;

import 'package:flutter/material.dart';

import '../../../core/format/format_angka.dart';
import '../../../core/swing/jurnal/ringkasan_jurnal.dart';
import '../../../ui/komponen/zy_panel.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../format_swing.dart';
import 'data_jurnal.dart';
import 'format_jurnal.dart';

const List<String> _judulKolom = [
  'n',
  'Entry',
  'TP',
  'SL',
  'Lewat',
  'Win',
  'R rata-rata',
];

const List<double> _lebarKolom = [40, 46, 40, 36, 46, 66, 76];

const double _selaKolom = 6;

/// Tinggi panel Per arah dan Per keyakinan (DD83).
const double tinggiPanelKelompok = 204;

/// Isi sel satu baris kelompok. [adaData] false (jurnal kosong): semua "-".
/// Kelompok tanpa analisa: cacah "0" (nol sungguhan), rasio "-". Kelompok
/// berisi analisa yang belum satu pun dievaluasi: hanya n yang diketahui.
List<String> selKelompok(RingkasanJurnal r, {required bool adaData}) {
  if (!adaData) return List.filled(_judulKolom.length, teksKosong);
  final diketahui = r.total == 0 || r.dievaluasi > 0;
  String n(int x) => diketahui ? formatInt(x) : teksKosong;
  return [
    formatInt(r.total),
    n(r.pernahEntry),
    n(r.menang),
    n(r.sl),
    n(r.terlewat),
    teksWinRate(r),
    teksRataR(r),
  ];
}

/// Tabel per arah.
class PanelPerArah extends StatelessWidget {
  /// Membuat panel.
  const PanelPerArah({required this.data, super.key});

  /// Data jurnal.
  final DataJurnal data;

  @override
  Widget build(BuildContext context) {
    final per = ringkasanPerArah(data.baris);
    return _PanelKelompok(
      judul: 'Per arah',
      kolomPertama: 'Arah',
      tinggiBaris: 41,
      data: data,
      baris: [
        for (final e in per.entries)
          (teksArahPendek(e.key), warnaArah(e.key), e.value),
      ],
    );
  }
}

/// Tabel per keyakinan Claude, 1 sampai 5 (dipilih Ikhsan 4 Des 2026).
class PanelPerKeyakinan extends StatelessWidget {
  /// Membuat panel.
  const PanelPerKeyakinan({required this.data, super.key});

  /// Data jurnal.
  final DataJurnal data;

  @override
  Widget build(BuildContext context) {
    final per = ringkasanPerKeyakinan(data.baris);
    return _PanelKelompok(
      judul: 'Per keyakinan Claude',
      kolomPertama: 'Keyakinan',
      tinggiBaris: 28,
      data: data,
      baris: [
        for (final e in per.entries) ('${e.key}/5', ZyColors.text, e.value),
      ],
    );
  }
}

class _PanelKelompok extends StatelessWidget {
  const _PanelKelompok({
    required this.judul,
    required this.kolomPertama,
    required this.data,
    required this.baris,
    required this.tinggiBaris,
  });

  final double tinggiBaris;
  final String judul;
  final String kolomPertama;
  final DataJurnal data;
  final List<(String, Color, RingkasanJurnal)> baris;

  @override
  Widget build(BuildContext context) {
    final gayaJudul = ZyText.catatan.copyWith(fontSize: 11);
    return ZyPanel(
      tinggiJudul: ZyPanel.tinggiJudulLaman,
      judul: judul,
      aksi: TagPanelJurnal(status: data.status, contoh: data.contoh),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 25,
            child: Row(
              children: [
                Expanded(child: Text(kolomPertama, style: gayaJudul)),
                for (var i = 0; i < _judulKolom.length; i++)
                  Container(
                    width: _lebarKolom[i],
                    margin: const EdgeInsets.only(left: _selaKolom),
                    child: Text(
                      _judulKolom[i],
                      maxLines: 1,
                      softWrap: false,
                      style: gayaJudul,
                      textAlign: TextAlign.right,
                    ),
                  ),
              ],
            ),
          ),
          for (final (label, warna, r) in baris)
            _Baris(
              label: label,
              warnaLabel: warna,
              sel: selKelompok(r, adaData: data.baris.isNotEmpty),
              redup: r.total == 0,
              tinggi: tinggiBaris,
            ),
        ],
      ),
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris({
    required this.label,
    required this.warnaLabel,
    required this.sel,
    required this.redup,
    required this.tinggi,
  });

  final double tinggi;

  final String label;
  final Color warnaLabel;
  final List<String> sel;
  final bool redup;

  @override
  Widget build(BuildContext context) {
    final gaya = ZyText.isiTabelAngka.copyWith(
      fontSize: 11.5,
      color: redup ? ZyColors.mute : ZyColors.text,
    );
    return Semantics(
      container: true,
      label: [
        label,
        for (var i = 0; i < sel.length; i++) '${_judulKolom[i]} ${sel[i]}',
      ].join(', '),
      excludeSemantics: true,
      child: Container(
        height: tinggi,
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: ZyColors.rowLine)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: ZyText.isiTabel.copyWith(
                  color: warnaLabel,
                  fontWeight: FontWeight.w600,
                  fontSize: 11.5,
                ),
              ),
            ),
            for (var i = 0; i < sel.length; i++)
              Container(
                width: _lebarKolom[i],
                margin: const EdgeInsets.only(left: _selaKolom),
                child: Text(
                  sel[i],
                  maxLines: 1,
                  softWrap: false,
                  textAlign: TextAlign.right,
                  style: gaya,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
