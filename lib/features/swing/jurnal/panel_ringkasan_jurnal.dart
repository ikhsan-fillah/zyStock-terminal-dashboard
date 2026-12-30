/// Banner dan sembilan tile angka ringkas Jurnal.
library;

import 'package:flutter/material.dart';

import '../../../core/format/format_angka.dart';
import '../../../core/format/format_tanggal.dart';
import '../../../core/status/freshness_status.dart';
import '../../../core/swing/jurnal/ringkasan_jurnal.dart';
import '../../../core/swing/jurnal/status_jurnal.dart';
import '../../../core/swing/jurnal/teks_jurnal.dart';
import '../../../core/swing/ringkasan_hasil.dart';
import '../../../ui/komponen/zy_tag.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import 'data_jurnal.dart';
import 'format_jurnal.dart';

export '../../../core/swing/jurnal/teks_jurnal.dart' show pesanContohJurnal;

/// Teks banner sampel kecil (ambang [ambangNKecilSwing], USULAN D4).
String pesanSampelKecil(RingkasanJurnal r) =>
    'Baru ${formatInt(r.total)} analisa dan ${formatInt(r.penyebut)} entry '
    'dengan TP atau SL. Di bawah $ambangNKecilSwing (ambang USULAN), win rate '
    'dan R rata-rata belum bisa dipercaya.';

/// Banner di atas ringkasan: contoh, sampel kecil, sebagian, basi, terpotong.
class BannerJurnal extends StatelessWidget {
  /// Membuat banner untuk [data].
  const BannerJurnal({required this.data, required this.ringkasan, super.key});

  /// Data jurnal.
  final DataJurnal data;

  /// Ringkasan seluruh baris.
  final RingkasanJurnal ringkasan;

  @override
  Widget build(BuildContext context) {
    final r = ringkasan;
    final belum = data.baris.where((b) => !punyaStatus(b)).length;
    final evaluasi = data.evaluasiTerakhir;
    final daftar = <Widget>[
      if (data.contoh)
        const _Banner(
          tag: ZyTag(ZyTagVarian.ml, label: 'CONTOH ILUSTRASI'),
          teks: pesanContohJurnal,
        ),
      if (r.total > 0 && r.nKecilWinRate)
        _Banner(
          amber: true,
          tag: const ZyTag(ZyTagVarian.sebagian, label: 'SAMPEL KECIL'),
          teks: pesanSampelKecil(r),
        ),
      if (data.status == FreshnessStatus.basi)
        _Banner(
          tag: const ZyTag(ZyTagVarian.basi, label: 'BASI', ikon: '◔'),
          teks: kalimatEvaluasiBasi(evaluasi),
        ),
      if (belum > 0)
        _Banner(
          tag: const ZyTag(ZyTagVarian.sebagian, label: 'SEBAGIAN', ikon: '◐'),
          teks: kalimatBelumDievaluasi(belum, r.total),
        ),
      if (data.terpotong)
        _Banner(
          tag: const ZyTag(ZyTagVarian.sebagian, label: 'TERPOTONG', ikon: '◐'),
          teks: kalimatTerpotong(batasBacaJurnal),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < daftar.length; i++) ...[
          if (i > 0) const SizedBox(height: 6),
          daftar[i],
        ],
      ],
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.tag, required this.teks, this.amber = false});

  final Widget tag;
  final String teks;

  /// Kotak peringatan (sampel kecil).
  final bool amber;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 30),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: amber ? ZyColors.warnBoxBg : ZyColors.bg1,
        border: Border.all(color: amber ? ZyColors.warnBoxLine : ZyColors.line),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Row(
        children: [
          tag,
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              teks,
              style: ZyText.isiTabelRapat.copyWith(
                color: amber ? ZyColors.warnBoxText : ZyColors.textBright,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Isi satu tile.
class _Kpi {
  const _Kpi(this.label, this.nilai, this.keterangan, {this.warna, this.tag});

  final String label;
  final String nilai;
  final String keterangan;
  final Color? warna;
  final String? tag;
}

String _rentangTanggal(DataJurnal data) {
  if (data.baris.isEmpty) return teksKosong;
  var awal = data.baris.first.tanggal;
  var akhir = awal;
  for (final b in data.baris) {
    if (b.tanggal.isBefore(awal)) awal = b.tanggal;
    if (b.tanggal.isAfter(akhir)) akhir = b.tanggal;
  }
  return '${formatTanggal(awal)} sampai ${formatTanggal(akhir)}';
}

List<_Kpi> _susunKpi(DataJurnal data, RingkasanJurnal r) {
  // Tanpa analisa: semua "-". Ada analisa tetapi tidak satu pun dievaluasi:
  // hanya jumlah analisa yang diketahui (aturan d: bukan 0).
  final adaAnalisa = r.total > 0;
  final adaStatus = r.dievaluasi > 0;
  String n(int x) => adaStatus ? formatInt(x) : teksKosong;
  String ket(String teks) => adaStatus ? teks : teksKosong;
  Color? warna(int x, Color c) => adaStatus && x > 0 ? c : null;

  final belum = [
    if (r.belumDievaluasi > 0) 'belum dievaluasi ${r.belumDievaluasi}',
    if (r.tidakDikenal > 0) 'status tak dikenal ${r.tidakDikenal}',
  ];

  return [
    _Kpi(
      'Analisa',
      adaAnalisa ? formatInt(r.total) : teksKosong,
      [_rentangTanggal(data), ...belum].join(' · '),
    ),
    _Kpi(
      'Berjalan',
      n(r.berjalan),
      ket('menunggu ${r.menunggu} · entry ${r.entry}'),
      warna: warna(r.berjalan, ZyColors.accent),
    ),
    _Kpi(
      'TP1 tercapai',
      n(r.tp1),
      ket('dihitung menang sementara'),
      warna: warna(r.tp1, ZyColors.up),
      tag: 'BELUM FINAL',
    ),
    _Kpi(
      'TP2 tercapai',
      n(r.tp2),
      ket('final'),
      warna: warna(r.tp2, ZyColors.up),
    ),
    _Kpi('Kena SL', n(r.sl), ket('final'), warna: warna(r.sl, ZyColors.down)),
    _Kpi(
      'Terlewat',
      n(r.terlewat),
      ket('TP lebih dulu dari zona'),
      warna: warna(r.terlewat, ZyColors.warn),
    ),
    _Kpi(
      'Lainnya',
      n(r.lainnya),
      ket(
        'batal ${r.batal} · kedaluwarsa ${r.kedaluwarsa} · ambigu ${r.ambigu}',
      ),
    ),
    _Kpi(
      'Win rate',
      teksWinRate(r),
      adaStatus ? teksSelang(r) : teksKosong,
      warna: r.winRate == null
          ? ZyColors.mute
          : (r.nKecilWinRate ? ZyColors.warn : null),
    ),
    _Kpi(
      'R rata-rata',
      teksRataR(r),
      r.nR == 0
          ? (adaStatus ? 'belum ada R' : teksKosong)
          : 'dari ${formatInt(r.nR)} entry',
      warna: warnaR(r.rataR),
    ),
  ];
}

/// Sembilan angka ringkasan, satu panel setinggi 103 px (DD83).
class TileRingkasanJurnal extends StatelessWidget {
  /// Membuat baris tile.
  const TileRingkasanJurnal({
    required this.data,
    required this.ringkasan,
    super.key,
  });

  /// Data jurnal.
  final DataJurnal data;

  /// Ringkasan seluruh baris.
  final RingkasanJurnal ringkasan;

  @override
  Widget build(BuildContext context) {
    final kpi = _susunKpi(data, ringkasan);
    return Container(
      constraints: const BoxConstraints(minHeight: 103),
      decoration: BoxDecoration(
        color: ZyColors.panel,
        border: Border.all(color: ZyColors.line),
        borderRadius: BorderRadius.circular(3),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < kpi.length; i++)
              Expanded(child: _Tile(kpi[i], garis: i > 0)),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.kpi, {required this.garis});

  final _Kpi kpi;

  /// Garis kiri pemisah.
  final bool garis;

  @override
  Widget build(BuildContext context) {
    final tag = kpi.tag;
    return Semantics(
      container: true,
      label:
          '${kpi.label}: ${kpi.nilai}. ${kpi.keterangan}'
          '${tag == null ? '' : '. $tag'}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          border: garis
              ? const Border(left: BorderSide(color: ZyColors.rowLine))
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(kpi.label, style: ZyText.catatan.copyWith(fontSize: 11)),
            Text(
              kpi.nilai,
              style: ZyText.hargaBesar.copyWith(
                fontSize: kpi.nilai.length > 7 ? 18 : 24,
                height: 1.25,
                color: kpi.warna ?? ZyColors.text,
              ),
            ),
            const SizedBox(height: 3),
            // Tile bertag: keterangannya pindah ke tooltip supaya baris tetap
            // 103 px.
            if (tag == null)
              Text(
                kpi.keterangan,
                style: ZyText.catatan.copyWith(color: ZyColors.dim),
              )
            else
              Tooltip(
                message: kpi.keterangan,
                child: ZyTag(ZyTagVarian.sebagian, label: tag),
              ),
          ],
        ),
      ),
    );
  }
}
