import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/berita/hari_bursa.dart';
import '../../../core/broker/cakupan_hari.dart';
import '../../../core/format/format_angka.dart';
import '../../../core/status/freshness_status.dart';
import '../../../data/models/broker_models.dart';
import '../../../ui/komponen/zy_empty_state.dart';
import '../../../ui/komponen/zy_panel.dart';
import '../../../ui/komponen/zy_status_tag.dart';
import '../../../ui/komponen/zy_tag.dart';
import '../../../ui/komponen/zy_toggle_group.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../../shell/saham_terpilih.dart';
import '../../utama/data_utama.dart';
import 'data_broker.dart';

/// Satu sel hari pada grafik net per hari.
typedef SelNet = ({DateTime tanggal, NetHarianBroker? data});

/// Menyusun sel untuk [hari] hari bursa berakhir pada [acuan]. Hari tanpa
/// data menjadi sel kosong (bolong), bukan net 0.
List<SelNet> susunSelNet(List<NetHarianBroker> data, DateTime acuan, int hari) {
  final peta = {
    for (final d in data)
      DateTime.utc(d.tanggal.year, d.tanggal.month, d.tanggal.day): d,
  };
  return [
    for (final t in hariBursaTerakhir(acuan, hari)) (tanggal: t, data: peta[t]),
  ];
}

/// Apakah [s] hari janggal pada grafik yang membaca [janggal] (✕, tidak
/// dihitung). Hari janggal tidak dianggap terisi.
bool selJanggal(SelNet s, bool Function(NetHarianBroker) janggal) =>
    s.data != null && janggal(s.data!);

/// Status panel dari cakupan: kosong, sebagian, atau segar.
FreshnessStatus statusNetPerHari(CakupanHari c) => c.kosong
    ? FreshnessStatus.kosong
    : (c.sebagian ? FreshnessStatus.sebagian : FreshnessStatus.segar);

/// Panel "Broker · net per hari" (Detail, N6). Rentang 15H atau 30H hari
/// bursa. Net semua dijumlahkan app dari ringkasan broker (K2). Net asing butuh
/// batch filter Foreign yang belum ada, jadi ditulis "-". ○ hari bolong, bar
/// kosong bergaris untuk "perlu cek".
class PanelNetPerHari extends ConsumerStatefulWidget {
  /// Membuat panel.
  const PanelNetPerHari({super.key});

  @override
  ConsumerState<PanelNetPerHari> createState() => _PanelNetPerHariState();
}

class _PanelNetPerHariState extends ConsumerState<PanelNetPerHari> {
  int _hari = 15;

  @override
  Widget build(BuildContext context) {
    final kode = ref.watch(sahamTerpilihProvider);
    final data = ref.watch(netHarianProvider(kode));
    final acuanIhsg = ref.watch(tanggalAcuanProvider);
    final isi = data.value;
    final acuan =
        acuanIhsg ?? (isi == null || isi.isEmpty ? null : isi.last.tanggal);
    final sel = isi == null || acuan == null
        ? const <SelNet>[]
        : susunSelNet(isi, acuan, _hari);
    final cakupan = CakupanHari(
      terisi: [
        for (final s in sel)
          if (s.data != null && !s.data!.janggal) s,
      ].length,
      total: sel.length,
    );
    return ZyPanel(
      judul: 'Broker · net per hari',
      aksi: isi == null ? null : ZyStatusTag(statusNetPerHari(cakupan)),
      child: data.when(
        loading: () => const Text('Memuat…', style: ZyText.catatan),
        error: (_, _) => const ZyEmptyState(
          judul: 'Net per hari gagal dibaca',
          penjelasan: 'Panel lain tidak terpengaruh.',
          tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
        ),
        data: (d) => d.isEmpty
            ? const ZyEmptyState(
                judul: 'Belum ada data broker',
                penjelasan:
                    'Saham ini belum punya ringkasan broker harian. Grafik '
                    'dibuat setelah datanya ada.',
                status: FreshnessStatus.kosong,
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ZyToggleGroup<int>(
                    kecil: true,
                    value: _hari,
                    onChanged: (v) => setState(() => _hari = v),
                    items: const [
                      ZyToggleItem(15, '15H'),
                      ZyToggleItem(30, '30H'),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 6, bottom: 6),
                    child: Text(
                      cakupan.keterangan('${_hari}H') ??
                          '${_hari}H · semua hari bursa terisi',
                      key: const ValueKey('cakupan-net'),
                      style: ZyText.catatan,
                    ),
                  ),
                  const Text(
                    'NET SEMUA BROKER (LOT)',
                    style: ZyText.panelJudul,
                  ),
                  _Grafik(
                    sel: sel,
                    nilai: (d) => d.netSemuaLot,
                    janggal: (d) => d.janggal,
                  ),
                  const SizedBox(height: 8),
                  const Text('NET ASING (LOT)', style: ZyText.panelJudul),
                  if (sel.any(
                    (s) =>
                        s.data?.netAsingLot != null ||
                        (s.data?.asingJanggal ?? false),
                  ))
                    _Grafik(
                      sel: sel,
                      nilai: (d) => d.netAsingLot,
                      janggal: (d) => d.asingJanggal,
                    )
                  else
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: Text(
                        '- (butuh batch filter Foreign, belum ada)',
                        key: ValueKey('net-asing-kosong'),
                        style: ZyText.catatan,
                      ),
                    ),
                  const SizedBox(height: 8),
                  const Text(
                    'NET BIG (% DARI TRANSAKSI) · USULAN',
                    style: ZyText.panelJudul,
                  ),
                  if (sel.any((s) => s.data?.netBigPct != null))
                    _Grafik(
                      key: const ValueKey('net-big-pct'),
                      sel: sel,
                      nilai: (d) => d.netBigPct,
                      janggal: (d) => false,
                      satuan: '%',
                      digit: 1,
                    )
                  else
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: Text('-', style: ZyText.catatan),
                    ),
                  const SizedBox(height: 8),
                  const Text(
                    'NET RITEL (% DARI TRANSAKSI) · USULAN',
                    style: ZyText.panelJudul,
                  ),
                  if (sel.any((s) => s.data?.netRitelPct != null))
                    _Grafik(
                      key: const ValueKey('net-ritel-pct'),
                      sel: sel,
                      nilai: (d) => d.netRitelPct,
                      janggal: (d) => false,
                      satuan: '%',
                      digit: 1,
                    )
                  else
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: Text('-', style: ZyText.catatan),
                    ),
                  const SizedBox(height: 6),
                  const Text(
                    '○ hari bolong · ✕ janggal, tidak dihitung · '
                    'bar kosong bergaris = perlu cek',
                    style: ZyText.catatan,
                  ),
                ],
              ),
      ),
    );
  }
}

class _Grafik extends StatelessWidget {
  const _Grafik({
    required this.sel,
    required this.nilai,
    required this.janggal,
    this.satuan = 'lot',
    this.digit = 0,
    super.key,
  });

  final List<SelNet> sel;
  final double? Function(NetHarianBroker) nilai;
  final bool Function(NetHarianBroker) janggal;

  /// Satuan tooltip: `lot` atau `%`.
  final String satuan;

  /// Digit desimal tooltip.
  final int digit;

  @override
  Widget build(BuildContext context) {
    final nilaiAda = [
      for (final s in sel)
        if (s.data != null && nilai(s.data!) != null) nilai(s.data!)!.abs(),
    ];
    final maks = nilaiAda.isEmpty
        ? 0.0
        : nilaiAda.reduce((a, b) => a > b ? a : b);
    return SizedBox(
      height: 110,
      child: LayoutBuilder(
        builder: (context, batas) {
          final lebar = lebarBarNet(batas.maxWidth, sel.length);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < sel.length; i++)
                Expanded(
                  child: _Kolom(
                    sel: sel[i],
                    nilai: nilai,
                    janggal: selJanggal(sel[i], janggal),
                    satuan: satuan,
                    digit: digit,
                    maks: maks,
                    lebarBar: lebar,
                    labelTanggal: i % 3 == 0,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Lebar bar harian: 70% lebar kolom, antara 3 dan 22 px.
double lebarBarNet(double lebarGrafik, int hari) =>
    hari <= 0 ? 3 : (lebarGrafik / hari * 0.7).clamp(3.0, 22.0);

class _Kolom extends StatelessWidget {
  const _Kolom({
    required this.sel,
    required this.nilai,
    required this.janggal,
    required this.maks,
    required this.labelTanggal,
    required this.satuan,
    required this.digit,
    required this.lebarBar,
  });

  final SelNet sel;
  final double? Function(NetHarianBroker) nilai;
  final bool janggal;
  final String satuan;
  final int digit;
  final double maks;
  final bool labelTanggal;
  final double lebarBar;

  @override
  Widget build(BuildContext context) {
    final d = sel.data;
    final v = d == null ? null : nilai(d);
    final tgl = '${sel.tanggal.day}/${sel.tanggal.month}';
    final teks = janggal
        ? 'janggal, tidak dihitung'
        : v == null
        ? 'bolong'
        : '${v > 0 ? 'naik' : (v < 0 ? 'turun' : 'nol')} ${formatTanda(v, digit)} $satuan'
              '${d!.lengkap ? '' : ', perlu cek'}';
    final warna = v == null || v == 0
        ? ZyColors.mute
        : (v > 0 ? ZyColors.up : ZyColors.down);
    final tinggi = v == null || maks == 0
        ? 0.0
        : (v.abs() / maks * 40).clamp(2.0, 40.0);
    final kotak = v == null || v == 0
        ? const SizedBox.shrink()
        : Container(
            width: lebarBar,
            height: tinggi,
            decoration: BoxDecoration(
              color: d!.lengkap ? warna : null,
              border: d.lengkap ? null : Border.all(color: warna),
            ),
          );
    return Semantics(
      container: true,
      label: '$tgl: $teks',
      excludeSemantics: true,
      child: Column(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: v != null && v > 0 ? kotak : const SizedBox.shrink(),
            ),
          ),
          SizedBox(
            height: 10,
            child: janggal
                ? const Text(
                    '✕',
                    key: ValueKey('hari-janggal'),
                    style: TextStyle(fontSize: 9, color: ZyColors.warn),
                  )
                : v == null
                ? const Text(
                    '○',
                    style: TextStyle(fontSize: 9, color: ZyColors.mute),
                  )
                // Center supaya garis nol benar-benar 1 px, bukan setinggi 10.
                : Center(child: Container(height: 1, color: ZyColors.line)),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: v != null && v < 0 ? kotak : const SizedBox.shrink(),
            ),
          ),
          SizedBox(
            height: 12,
            child: labelTanggal
                ? OverflowBox(
                    maxWidth: 40,
                    child: Text(
                      tgl,
                      softWrap: false,
                      style: ZyText.catatan.copyWith(fontSize: 9),
                    ),
                  )
                : null,
          ),
        ],
      ),
    );
  }
}
