/// Net broker per hari (artboard 3): lima hari bursa terakhir. Penanda hari
/// sama dengan desktop: "!" perlu cek (tetap dihitung), ○ bolong, × janggal
/// (tidak dihitung). Hari bolong tidak pernah digambar sebagai 0.
/// Desktop memakai tanda silang U+2715; huruf HP tidak memuatnya, jadi U+00D7.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/broker/cakupan_hari.dart';
import '../../core/broker/info_data_hilang.dart';
import '../../core/broker/sel_net.dart';
import '../../core/format/format_angka.dart';
import '../../core/seluler/broker_hp.dart';
import '../../core/status/freshness_status.dart';
import '../../data/models/broker_models.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../detail/broker/data_broker.dart';
import '../utama/data_utama.dart';
import 'komponen_ihsg.dart';
import 'panel_broker_summary_hp.dart';

/// Arti penanda hari, sama dengan desktop.
const String keteranganPenandaNet =
    '! perlu cek, tetap dihitung. ○ hari bolong. × janggal, tidak dihitung.';

TextStyle get _catatan =>
    HurufSeluler.isi(13, warna: WarnaSeluler.teks3, tinggi: 1.4);

/// Kartu net broker per hari.
class NetHarianHp extends ConsumerWidget {
  /// Membuat kartu.
  const NetHarianHp({required this.kode, super.key});

  /// Kode saham.
  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(netHarianProvider(kode));
    final acuanIhsg = ref.watch(tanggalAcuanProvider);
    final info = ref.watch(infoDataBrokerProvider(kode));
    final isi = data.value;
    if (isi == null) {
      if (data.hasError) {
        return KartuKeadaan(
          pesanGagalBroker(data.error!),
          onCoba: () => ref.invalidate(netHarianProvider(kode)),
        );
      }
      return const KartuTunggu(tinggi: 200);
    }
    final acuan = acuanIhsg ?? (isi.isEmpty ? null : isi.last.tanggal);
    final sel = isi.isEmpty || acuan == null
        ? const <SelNet>[]
        : susunSelNet(isi, acuan, hariNetHp);
    final cakupan = CakupanHari(
      terisi: [
        for (final s in sel)
          if (s.data != null && !s.data!.janggal) s,
      ].length,
      total: sel.length,
    );
    final status = statusNetPerHari(cakupan);
    final tampil = selTampil(sel);
    final adaAsing = sel.any(
      (s) => s.data?.netAsingLot != null || (s.data?.asingJanggal ?? false),
    );
    final hilang = info.value;

    return KartuSeluler(
      isi: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          JudulBroker('Net broker per hari, lot', kanan: TagStatus(status)),
          const SizedBox(height: 4),
          Text('$hariNetHp hari bursa terakhir', style: _catatan),
          const SizedBox(height: 10),
          if (status == FreshnessStatus.kosong)
            Text(
              isi.isEmpty
                  ? 'Belum ada ringkasan broker harian untuk saham ini.'
                  : 'Tidak ada hari yang bisa dihitung pada $hariNetHp hari '
                        'terakhir.',
              style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
            ),
          if (isi.isNotEmpty) ...[
            GrafikNetHp(
              sel: tampil,
              judul: 'Net semua broker',
              nilai: (d) => d.netSemuaLot,
              janggal: (d) => d.janggal,
            ),
            const SizedBox(height: 12),
            if (adaAsing) ...[
              Text(
                'Net asing, lot',
                style: HurufSeluler.isi(15, berat: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              GrafikNetHp(
                sel: tampil,
                judul: 'Net asing',
                nilai: (d) => d.netAsingLot,
                janggal: (d) => d.asingJanggal,
              ),
            ] else
              Text(
                'Net asing: $teksKosong (butuh tangkapan filter Foreign).',
                style: _catatan,
              ),
            const SizedBox(height: 10),
            Text(keteranganPenandaNet, style: _catatan),
          ],
          if (hilang != null) ...[
            const SizedBox(height: 6),
            Text(
              'Cakupan data: '
              '${teksInfoDataHilang(stripTerbaru(hilang.hari), hilang.streak)}',
              style: _catatan,
            ),
          ],
        ],
      ),
    );
  }
}

/// Batang per hari di sekitar garis nol. Teks besar: daftar per hari.
class GrafikNetHp extends StatelessWidget {
  /// Membuat grafik.
  const GrafikNetHp({
    required this.sel,
    required this.judul,
    required this.nilai,
    required this.janggal,
    super.key,
  });

  /// Hari yang tampil.
  final List<SelNet> sel;

  /// Nama seri untuk pembaca layar.
  final String judul;

  /// Angka seri.
  final double? Function(NetHarianBroker) nilai;

  /// Apakah harinya janggal untuk seri ini.
  final bool Function(NetHarianBroker) janggal;

  static const double _tinggiBatang = 90;

  double? _angka(SelNet s) {
    final d = s.data;
    return d == null || janggal(d) ? null : nilai(d);
  }

  /// "○", "×", atau "-" bila tidak ada angka; null bila angkanya ada.
  String? _tanda(SelNet s) {
    final d = s.data;
    if (d == null) return '○';
    if (janggal(d)) return '×';
    return nilai(d) == null ? teksKosong : null;
  }

  String _label(SelNet s) =>
      '${labelHariNet(s.tanggal)}'
      '${s.data != null && !s.data!.lengkap && !janggal(s.data!) ? ' !' : ''}';

  @override
  Widget build(BuildContext context) {
    final suara = ringkasanNetHarian(
      sel,
      judul: judul,
      nilai: nilai,
      janggal: janggal,
    );
    final Widget isi;
    if (teksBesar(context)) {
      isi = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final s in sel)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 12,
                children: [
                  Text(_label(s), style: HurufSeluler.isi(15)),
                  Text(
                    _tanda(s) ?? '${teksNetHp(_angka(s))} lot',
                    style: HurufSeluler.isi(15, berat: FontWeight.w700),
                  ),
                ],
              ),
            ),
        ],
      );
    } else {
      var atas = 0.0, bawah = 0.0;
      for (final s in sel) {
        final v = _angka(s) ?? 0;
        if (v > atas) atas = v;
        if (-v > bawah) bawah = -v;
      }
      final rentang = atas + bawah;
      // Garis nol di tengah bila belum ada angka sama sekali.
      final tinggiAtas = rentang == 0
          ? _tinggiBatang / 2
          : _tinggiBatang * atas / rentang;
      final tinggiBawah = _tinggiBatang - tinggiAtas;
      final tinggiTeks = MediaQuery.textScalerOf(context).scale(12) * 1.5;
      isi = Row(
        children: [
          for (final s in sel)
            Expanded(
              child: _Kolom(
                nilai: _angka(s),
                tanda: _tanda(s),
                label: _label(s),
                bagian: rentang == 0
                    ? 0
                    : (_angka(s) ?? 0).abs() / rentang * _tinggiBatang,
                tinggiAtas: tinggiAtas + tinggiTeks,
                tinggiBawah: tinggiBawah + tinggiTeks,
                tinggiTeks: tinggiTeks,
              ),
            ),
        ],
      );
    }
    return Semantics(
      container: true,
      image: true,
      label: suara,
      excludeSemantics: true,
      child: isi,
    );
  }
}

class _Kolom extends StatelessWidget {
  const _Kolom({
    required this.nilai,
    required this.tanda,
    required this.label,
    required this.bagian,
    required this.tinggiAtas,
    required this.tinggiBawah,
    required this.tinggiTeks,
  });

  final double? nilai;
  final String? tanda;
  final String label;
  final double bagian;
  final double tinggiAtas;
  final double tinggiBawah;
  final double tinggiTeks;

  Widget _teks(String t, {Color warna = WarnaSeluler.teks}) => SizedBox(
    height: tinggiTeks,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        t,
        style: HurufSeluler.isi(12, berat: FontWeight.w700, warna: warna),
      ),
    ),
  );

  Widget _batang(Color warna) => Container(
    height: bagian < 3 ? 3 : bagian,
    margin: const EdgeInsets.symmetric(horizontal: 8),
    decoration: BoxDecoration(
      color: warna,
      borderRadius: BorderRadius.circular(6),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final v = nilai;
    final naik = v != null && v >= 0;
    return Column(
      children: [
        SizedBox(
          height: tinggiAtas,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (tanda != null)
                _teks(tanda!, warna: WarnaSeluler.teks3)
              else if (naik) ...[
                _teks(teksNetHp(v)),
                if (v != 0) _batang(WarnaSeluler.naik),
              ],
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: WarnaSeluler.permukaan3),
        SizedBox(
          height: tinggiBawah,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (v != null && v < 0) ...[
                _batang(WarnaSeluler.turun),
                _teks(teksNetHp(v)),
              ],
            ],
          ),
        ),
        const SizedBox(height: 4),
        _teks(label, warna: WarnaSeluler.teks3),
      ],
    );
  }
}
