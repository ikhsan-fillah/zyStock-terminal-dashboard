import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/idx/kode_saham.dart';
import '../../../core/broker/cakupan_hari.dart';
import '../../../core/broker/grafik_net.dart';
import '../../../core/broker/sel_net.dart';
import '../../../core/format/format_angka.dart';
import '../../../core/format/format_tanggal.dart';
import '../../../core/status/freshness_status.dart';
import '../../../data/models/broker_models.dart';
import '../../../ui/komponen/zy_empty_state.dart';
import '../../../ui/komponen/zy_panel.dart';
import '../../../ui/komponen/zy_status_tag.dart';
import '../../../ui/komponen/zy_tag.dart';
import '../../../ui/komponen/zy_toggle_group.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../../../bersama/saham_terpilih.dart';
import '../../utama/data_utama.dart';
import 'data_broker.dart';
import 'format_broker.dart' show teksNetLot;

export '../../../core/broker/sel_net.dart';

/// TB2. Ukuran satu grafik: area gambar, slot tanda di garis nol, baris
/// tanggal, lajur angka sumbu, dan baris judul.
const double _tinggiGambar = 160;
const double _tinggiNol = 12;
const double _paro = (_tinggiGambar - _tinggiNol) / 2;
const double _tinggiTanggal = 16;
const double _lebarSumbu = 52;
const double _tinggiJudul = 24;

/// Satu dari empat grafik (TB2).
typedef _Isian = ({
  String id,
  String judul,
  String satuan,
  bool persen,
  GrafikNet grafik,
  bool Function(NetHarianBroker) ada,
  String kunciKosong,
  String teksKosongGrafik,
});

bool _tidakJanggal(NetHarianBroker d) => false;

/// Kiri atas, kanan atas; kiri bawah, kanan bawah. Satu baris satu skala (TB3).
final List<List<_Isian>> _baris = [
  [
    (
      id: 'semua',
      judul: 'Net semua broker',
      satuan: 'lot',
      persen: false,
      grafik: (nilai: (d) => d.netSemuaLot, janggal: (d) => d.janggal),
      ada: (d) => true,
      kunciKosong: '',
      teksKosongGrafik: '',
    ),
    (
      id: 'asing',
      judul: 'Net broker asing',
      satuan: 'lot',
      persen: false,
      grafik: (nilai: (d) => d.netAsingLot, janggal: (d) => d.asingJanggal),
      ada: (d) => d.netAsingLot != null || d.asingJanggal,
      // TB6: alasan ditulis di tempat grafiknya.
      kunciKosong: 'net-asing-kosong',
      teksKosongGrafik: '- (butuh batch filter Foreign, belum ada)',
    ),
  ],
  [
    (
      id: 'big',
      judul: 'Net big player',
      satuan: '% dari transaksi · USULAN',
      persen: true,
      grafik: (nilai: (d) => d.netBigPct, janggal: _tidakJanggal),
      ada: (d) => d.netBigPct != null,
      kunciKosong: 'net-big-kosong',
      teksKosongGrafik: teksKosong,
    ),
    (
      id: 'ritel',
      judul: 'Net ritel',
      satuan: '% dari transaksi · USULAN',
      persen: true,
      grafik: (nilai: (d) => d.netRitelPct, janggal: _tidakJanggal),
      ada: (d) => d.netRitelPct != null,
      kunciKosong: 'net-ritel-kosong',
      teksKosongGrafik: teksKosong,
    ),
  ],
];

/// Nilai hari sorot di kanan judul grafik. TB5: tidak ada = "-", nol = "0".
String _teksNilai(double? v, {required bool persen}) {
  if (v == null) return teksKosong;
  if (!persen) return '${teksNetLot(v)} lot';
  final bulat = (v * 10).round() / 10;
  if (bulat == 0) return '◆ 0%';
  return '${bulat > 0 ? '▲' : '▼'} ${formatTanda(bulat, 1)}%';
}

/// Angka sumbu tanpa tanda: "10 rb", "2,5 jt", "20%".
String _teksSumbu(double skala, {required bool persen}) {
  final (angka, akhiran) = persen
      ? (skala, '%')
      : skala >= 1e6
      ? (skala / 1e6, ' jt')
      : skala >= 1e3
      ? (skala / 1e3, ' rb')
      : (skala, '');
  final digit = angka == angka.roundToDouble()
      ? 0
      : (angka * 10 == (angka * 10).roundToDouble() ? 1 : 2);
  return '${formatDesimal(angka, digit)}$akhiran';
}

/// Panel "Broker · net per hari" (Detail, N6): empat grafik 2x2 (TB2) untuk 15
/// atau 30 hari bursa. Net semua dijumlahkan app dari ringkasan broker (K2).
/// Satu hari disorot serentak di keempatnya (TB4). ○ hari bolong. Hari "perlu
/// cek" tetap dihitung: batangnya terisi dan diberi tanda "!" di garis nol
/// (USULAN 26 Nov 2026).
class PanelNetPerHari extends ConsumerStatefulWidget {
  /// Membuat panel.
  const PanelNetPerHari({super.key});

  @override
  ConsumerState<PanelNetPerHari> createState() => _PanelNetPerHariState();
}

class _PanelNetPerHariState extends ConsumerState<PanelNetPerHari> {
  int _hari = 15;

  /// TB4. Hari yang disorot; null = hari terakhir.
  DateTime? _sorot;

  final FocusNode _fokus = FocusNode(debugLabel: 'net per hari');

  @override
  void dispose() {
    _fokus.dispose();
    super.dispose();
  }

  void _sorotkan(DateTime? tanggal) {
    if (tanggal != _sorot) setState(() => _sorot = tanggal);
  }

  /// TB4. Panah kiri dan kanan saat panel berfokus. USULAN.
  KeyEventResult _tombol(KeyEvent e, List<SelNet> sel) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    final arah = e.logicalKey == LogicalKeyboardKey.arrowLeft
        ? -1
        : (e.logicalKey == LogicalKeyboardKey.arrowRight ? 1 : 0);
    if (arah == 0 || sel.isEmpty) return KeyEventResult.ignored;
    _sorotkan(geserSorot(sel, _sorot, arah));
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final kode = ref.watch(sahamTerpilihProvider);
    ref.listen(sahamTerpilihProvider, (_, _) => _sorotkan(null));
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
    final tampil = selTampil(sel);
    final mulai = tampil.length < sel.length
        ? ' · tampil mulai ${tampil.first.tanggal.day}/'
              '${tampil.first.tanggal.month}'
        : '';
    final keterangan =
        '${cakupan.keterangan('${_hari}H') ?? '${_hari}H · semua hari bursa terisi'}'
        '$mulai';
    return MouseRegion(
      // TB4: kursor keluar panel, kembali ke hari terakhir.
      onExit: (_) => _sorotkan(null),
      child: Focus(
        focusNode: _fokus,
        onFocusChange: (_) => setState(() {}),
        onKeyEvent: (_, e) => _tombol(e, tampil),
        child: ZyPanel(
          judul: 'Broker · net per hari',
          judulKustom: JudulPanelKode('Broker · net per hari', labelKode(kode)),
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
                : _isi(tampil, keterangan),
          ),
        ),
      ),
    );
  }

  Widget _isi(List<SelNet> tampil, String keterangan) {
    final i = indeksSorot(tampil, _sorot);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            ZyToggleGroup<int>(
              kecil: true,
              value: _hari,
              onChanged: (v) => setState(() {
                _hari = v;
                _sorot = null;
              }),
              items: const [ZyToggleItem(15, '15H'), ZyToggleItem(30, '30H')],
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 12,
                children: [
                  Text(
                    keterangan,
                    key: const ValueKey('cakupan-net'),
                    style: ZyText.catatan,
                  ),
                  const Text(
                    'Arahkan kursor ke satu hari untuk membandingkan '
                    'keempatnya',
                    style: ZyText.catatan,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: ZyColors.rowSel,
                borderRadius: BorderRadius.circular(2),
                border: Border.all(
                  color: _fokus.hasFocus ? ZyColors.accent : ZyColors.rowSel,
                ),
              ),
              child: Text(
                formatTanggalHari(i == null ? null : tampil[i].tanggal),
                key: const ValueKey('tanggal-sorot'),
                style: ZyText.isiTabelAngka.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        // DD69: jarak mengikuti kanvas 06 (panel 539).
        const SizedBox(height: 10),
        const Divider(height: 1, thickness: 1, color: ZyColors.rowLine),
        const SizedBox(height: 10),
        for (final (n, baris) in _baris.indexed) ...[
          if (n > 0) const SizedBox(height: 16),
          _susunBaris(baris, tampil, i),
        ],
        const SizedBox(height: 10),
        const Padding(
          padding: EdgeInsets.only(left: _lebarSumbu),
          child: Text(
            '! perlu cek, tetap dihitung · ○ hari bolong · '
            '✕ janggal, tidak dihitung',
            style: ZyText.catatan,
          ),
        ),
      ],
    );
  }

  Widget _susunBaris(List<_Isian> baris, List<SelNet> sel, int? sorot) {
    // TB3: skala dari kedua grafik di baris ini.
    final skala = skalaBarisNet(sel, [for (final g in baris) g.grafik]);
    Widget blok(_Isian g) => Expanded(
      child: _Blok(
        key: ValueKey('grafik-net-${g.id}'),
        isian: g,
        sel: sel,
        sorot: sorot,
        skala: skala,
        onSorot: _sorotkan,
        onPilih: (t) {
          _fokus.requestFocus();
          _sorotkan(t);
        },
      ),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [blok(baris[0]), const SizedBox(width: 28), blok(baris[1])],
    );
  }
}

/// Satu grafik: judul beserta nilai hari sorot, lalu batangnya atau alasan
/// kosongnya. Tingginya sama untuk keduanya (TB6).
class _Blok extends StatelessWidget {
  const _Blok({
    required this.isian,
    required this.sel,
    required this.sorot,
    required this.skala,
    required this.onSorot,
    required this.onPilih,
    super.key,
  });

  final _Isian isian;
  final List<SelNet> sel;
  final int? sorot;
  final double skala;
  final ValueChanged<DateTime> onSorot;
  final ValueChanged<DateTime> onPilih;

  @override
  Widget build(BuildContext context) {
    final ada = sel.any((s) => s.data != null && isian.ada(s.data!));
    final i = sorot;
    final hari = ada && i != null ? sel[i] : null;
    final v = hari == null ? null : nilaiSelNet(hari, isian.grafik);
    final tanda = hari == null
        ? null
        : selJanggal(hari, isian.grafik.janggal)
        ? '✕ janggal'
        : v == null
        ? '○ bolong'
        : (hari.data!.lengkap ? null : '! perlu cek');
    final warna = v == null || v == 0
        ? ZyColors.dim
        : (v > 0 ? ZyColors.up : ZyColors.down);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: _tinggiJudul,
          child: Row(
            children: [
              Text(
                isian.judul,
                style: ZyText.isiTabel.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  isian.satuan,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ZyText.catatan,
                ),
              ),
              if (tanda != null) ...[
                Text(
                  tanda,
                  key: ValueKey('tanda-net-${isian.id}'),
                  style: ZyText.catatan,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                _teksNilai(v, persen: isian.persen),
                key: ValueKey('nilai-net-${isian.id}'),
                style: ZyText.isiTabelAngka.copyWith(
                  color: warna,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: _tinggiGambar + _tinggiTanggal,
          child: ada
              ? _gambar()
              : Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    isian.teksKosongGrafik,
                    key: ValueKey(isian.kunciKosong),
                    style: ZyText.catatan,
                  ),
                ),
        ),
      ],
    );
  }

  Widget _gambar() {
    final angka = skala == 0 ? null : _teksSumbu(skala, persen: isian.persen);
    final gaya = ZyText.catatan.copyWith(fontSize: 10);
    Widget sumbu(double atas, String teks, [String? kunci]) => Positioned(
      top: atas,
      right: 8,
      child: Text(
        teks,
        key: kunci == null ? null : ValueKey('$kunci-${isian.id}'),
        style: gaya,
      ),
    );
    Widget garis(double atas) => Positioned(
      top: atas,
      left: 0,
      right: 0,
      height: 1,
      child: const ColoredBox(color: ZyColors.gridLine),
    );
    return Row(
      key: isian.persen ? ValueKey('net-${isian.id}-pct') : null,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: _lebarSumbu,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (angka != null) sumbu(0, '+$angka', 'sumbu-atas'),
              sumbu(_tinggiGambar / 2 - 7, '0'),
              if (angka != null)
                sumbu(_tinggiGambar - 13, '−$angka', 'sumbu-bawah'),
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, batas) {
              final lebar = lebarBarNet(batas.maxWidth, sel.length);
              return Stack(
                children: [
                  garis(0),
                  garis(_tinggiGambar - 1),
                  Positioned.fill(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < sel.length; i++)
                          Expanded(
                            child: _Kolom(
                              sel: sel[i],
                              grafik: isian.grafik,
                              persen: isian.persen,
                              skala: skala,
                              lebarBar: lebar,
                              disorot: i == sorot,
                              // Hari sedikit: semua berlabel; selain itu tiap
                              // tiga, dihitung dari hari terakhir.
                              labelTanggal:
                                  sel.length <= 8 ||
                                  (sel.length - 1 - i) % 3 == 0,
                              onSorot: onSorot,
                              onPilih: onPilih,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Lebar bar harian: 70% lebar kolom, antara 3 dan 72 px. Batas atas besar
/// supaya data yang baru beberapa hari tidak tampil renggang.
double lebarBarNet(double lebarGrafik, int hari) =>
    hari <= 0 ? 3 : (lebarGrafik / hari * 0.7).clamp(3.0, 72.0);

class _Kolom extends StatelessWidget {
  const _Kolom({
    required this.sel,
    required this.grafik,
    required this.persen,
    required this.skala,
    required this.lebarBar,
    required this.disorot,
    required this.labelTanggal,
    required this.onSorot,
    required this.onPilih,
  });

  final SelNet sel;
  final GrafikNet grafik;
  final bool persen;
  final double skala;
  final double lebarBar;
  final bool disorot;
  final bool labelTanggal;
  final ValueChanged<DateTime> onSorot;
  final ValueChanged<DateTime> onPilih;

  @override
  Widget build(BuildContext context) {
    final d = sel.data;
    final janggal = selJanggal(sel, grafik.janggal);
    final v = d == null ? null : grafik.nilai(d);
    final tgl = '${sel.tanggal.day}/${sel.tanggal.month}';
    final teks = janggal
        ? 'janggal, tidak dihitung'
        : v == null
        ? 'bolong'
        : '${v > 0 ? 'naik' : (v < 0 ? 'turun' : 'nol')} '
              '${formatTanda(v, persen ? 1 : 0)} ${persen ? '%' : 'lot'}'
              '${d!.lengkap ? '' : ', perlu cek'}';
    final warna = v == null || v == 0
        ? ZyColors.mute
        : (v > 0 ? ZyColors.up : ZyColors.down);
    final kotak = v == null || v == 0 || janggal || skala == 0
        ? const SizedBox.shrink()
        : Container(
            key: const ValueKey('batang-net'),
            width: lebarBar,
            height: (v.abs() / skala * _paro).clamp(2.0, _paro),
            color: warna,
          );
    // Center supaya garis nol benar-benar 1 px, bukan setinggi 10.
    final garisNol = Center(child: Container(height: 1, color: ZyColors.line));
    return Semantics(
      container: true,
      label: '$tgl: $teks',
      excludeSemantics: true,
      child: MouseRegion(
        onEnter: (_) => onSorot(sel.tanggal),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onPilih(sel.tanggal),
          child: Stack(
            children: [
              if (disorot)
                const Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: _tinggiGambar,
                  child: ColoredBox(
                    key: ValueKey('sorot'),
                    color: ZyColors.rowSel,
                  ),
                ),
              Positioned.fill(
                child: Column(
                  children: [
                    SizedBox(
                      height: _paro,
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: v != null && v > 0
                            ? kotak
                            : const SizedBox.shrink(),
                      ),
                    ),
                    SizedBox(
                      height: _tinggiNol,
                      child: _tandaNol(janggal, v, garisNol),
                    ),
                    SizedBox(
                      height: _paro,
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: v != null && v < 0
                            ? kotak
                            : const SizedBox.shrink(),
                      ),
                    ),
                    SizedBox(
                      height: _tinggiTanggal,
                      child: labelTanggal
                          ? OverflowBox(
                              maxWidth: 40,
                              child: Text(
                                tgl,
                                softWrap: false,
                                style: ZyText.catatan.copyWith(
                                  fontSize: 10,
                                  color: disorot ? ZyColors.text : null,
                                ),
                              ),
                            )
                          : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// TB5. Isi slot garis nol: ✕ janggal, ○ bolong, "!" perlu cek.
  Widget _tandaNol(bool janggal, double? v, Widget garisNol) {
    if (janggal) {
      return const Center(
        child: Text(
          '✕',
          key: ValueKey('hari-janggal'),
          style: TextStyle(fontSize: 10, height: 1, color: ZyColors.warn),
        ),
      );
    }
    if (v == null) {
      return const Center(
        child: Text(
          '○',
          style: TextStyle(fontSize: 10, height: 1, color: ZyColors.mute),
        ),
      );
    }
    if (sel.data!.lengkap) return garisNol;
    return Stack(
      alignment: Alignment.center,
      children: [
        garisNol,
        const Text(
          '!',
          key: ValueKey('hari-perlu-cek'),
          style: TextStyle(
            fontSize: 10,
            height: 1,
            fontWeight: FontWeight.w700,
            color: ZyColors.warn,
          ),
        ),
      ],
    );
  }
}
