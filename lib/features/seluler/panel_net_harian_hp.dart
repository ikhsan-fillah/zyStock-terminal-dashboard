/// Net per hari (H2, HB5 sampai HB9): empat grafik bertumpuk untuk 5, 15, atau
/// 30 hari bursa, dengan satu hari terpilih bersama. Hari bolong tidak pernah
/// digambar atau ditulis sebagai 0.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/broker/cakupan_hari.dart';
import '../../core/broker/grafik_net.dart';
import '../../core/broker/info_data_hilang.dart';
import '../../core/broker/sel_net.dart';
import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/seluler/broker_hp.dart';
import '../../core/status/freshness_status.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../detail/broker/data_broker.dart';
import '../utama/data_utama.dart';
import 'data_broker_hp.dart';
import 'grafik_net_hp.dart';
import 'komponen_ihsg.dart';
import 'panel_broker_summary_hp.dart';

/// Tinggi area tiap grafik.
const double _tinggiGrafik = 104;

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
    final hari = ref.watch(rentangNetHpProvider);
    final sorot = ref.watch(sorotNetHpProvider);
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
        : susunSelNet(isi, acuan, hari);
    final cakupan = CakupanHari(
      terisi: [
        for (final s in sel)
          if (s.data != null && !s.data!.janggal) s,
      ].length,
      total: sel.length,
    );
    final status = statusNetPerHari(cakupan);
    final tampil = selTampil(sel);
    final i = indeksSorot(tampil, sorot);
    final pilih = ref.read(sorotNetHpProvider.notifier).pilih;
    final hilang = info.value;

    return KartuSeluler(
      isi: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          JudulBroker('Net per hari', kanan: TagStatus(status)),
          if (isi.isEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Belum ada ringkasan broker harian untuk saham ini.',
              style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
            ),
          ] else ...[
            const SizedBox(height: 4),
            Text(
              '${cakupan.terisi} dari ${cakupan.total} hari terisi',
              style: _catatan,
            ),
            const SizedBox(height: 10),
            SegmenSeluler<int>(
              pilihan: pilihanHariNetHp,
              nilai: hari,
              latar: WarnaSeluler.permukaan2,
              label: (h) => '$h hari',
              semantik: (h) => 'Net per hari $h hari',
              onPilih: ref.read(rentangNetHpProvider.notifier).pilih,
            ),
            if (i != null) ...[
              const SizedBox(height: 8),
              _PindahHari(
                tanggal: tampil[i].tanggal,
                onMundur: i > 0 ? () => pilih(tampil[i - 1].tanggal) : null,
                onMaju: i < tampil.length - 1
                    ? () => pilih(tampil[i + 1].tanggal)
                    : null,
              ),
              ..._grafik(tampil, i, pilih),
            ],
            if (status == FreshnessStatus.kosong) ...[
              const SizedBox(height: 10),
              Text(
                'Tidak ada hari yang bisa dihitung pada $hari hari terakhir.',
                style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
              ),
            ],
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

  List<Widget> _grafik(
    List<SelNet> tampil,
    int i,
    void Function(DateTime) pilih,
  ) {
    // HB7: dua grafik lot satu skala, dua grafik persen satu skala.
    final lot = skalaBarisNet(tampil, [
      SeriNetHp.semua.grafik,
      SeriNetHp.asing.grafik,
    ]);
    final persen = skalaBarisNet(tampil, [
      SeriNetHp.big.grafik,
      SeriNetHp.ritel.grafik,
    ]);
    bool ada(SeriNetHp g) => tampil.any(
      (s) =>
          nilaiSelNet(s, g.grafik) != null || selJanggal(s, g.grafik.janggal),
    );
    return [
      for (final g in SeriNetHp.values) ...[
        const SizedBox(height: 12),
        if (g != SeriNetHp.semua && !ada(g))
          Text(
            g == SeriNetHp.asing
                ? 'Net asing: $teksKosong (butuh tangkapan filter Foreign).'
                : '${g.judul}: $teksKosong',
            style: _catatan,
          )
        else
          _Seri(
            key: ValueKey('net-seri-${g.name}'),
            seri: g,
            sel: tampil,
            sorot: i,
            skala: g.persen ? persen : lot,
            onPilih: pilih,
          ),
      ],
      const SizedBox(height: 4),
      Row(
        children: [
          Expanded(child: Text(_pendek(tampil.first.tanggal), style: _catatan)),
          Text(_pendek(tampil.last.tanggal), style: _catatan),
        ],
      ),
      const SizedBox(height: 8),
      Text(teksSkalaNetHp(lot, persen), style: _catatan),
      const SizedBox(height: 8),
      const Wrap(
        spacing: 18,
        runSpacing: 6,
        children: [
          _Legenda('!', WarnaSeluler.kunyit, 'perlu cek, tetap dihitung'),
          _Legenda('○', WarnaSeluler.teks2, 'hari bolong'),
          _Legenda('×', WarnaSeluler.kunyit, 'janggal, tidak dihitung'),
        ],
      ),
    ];
  }

  static String _pendek(DateTime t) => '${t.day} ${namaBulanSingkat(t.month)}';
}

/// HB6 dan HB9: tanggal terpilih dengan panah yang berhenti di ujung.
class _PindahHari extends StatelessWidget {
  const _PindahHari({
    required this.tanggal,
    required this.onMundur,
    required this.onMaju,
  });

  final DateTime tanggal;
  final VoidCallback? onMundur;
  final VoidCallback? onMaju;

  Widget _panah(String label, int putar, VoidCallback? onTekan) => Semantics(
    container: true,
    button: true,
    enabled: onTekan != null,
    label: label,
    excludeSemantics: true,
    onTap: onTekan,
    child: InkResponse(
      onTap: onTekan,
      radius: 24,
      child: SizedBox(
        width: BentukSeluler.sentuhMinimum,
        height: BentukSeluler.sentuhMinimum,
        child: Center(
          child: RotatedBox(
            quarterTurns: putar,
            child: IkonSeluler(
              JenisIkon.lanjut,
              ukuran: 20,
              warna: onTekan == null
                  ? WarnaSeluler.teks3.withValues(alpha: 0.4)
                  : WarnaSeluler.teks,
            ),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: WarnaSeluler.permukaan2,
      borderRadius: BorderRadius.circular(28),
    ),
    child: Row(
      children: [
        _panah('Hari sebelumnya', 2, onMundur),
        Expanded(
          child: Text(
            tanggalPanjangHp(tanggal),
            textAlign: TextAlign.center,
            style: HurufSeluler.isi(15, berat: FontWeight.w800),
          ),
        ),
        _panah('Hari berikutnya', 0, onMaju),
      ],
    ),
  );
}

/// Satu grafik: judul, nilai hari terpilih, dan batangnya.
class _Seri extends StatelessWidget {
  const _Seri({
    required this.seri,
    required this.sel,
    required this.sorot,
    required this.skala,
    required this.onPilih,
    super.key,
  });

  final SeriNetHp seri;
  final List<SelNet> sel;
  final int sorot;
  final double skala;
  final void Function(DateTime) onPilih;

  @override
  Widget build(BuildContext context) {
    final hari = sel[sorot];
    final v = nilaiSelNet(hari, seri.grafik);
    final warna = v == null || v == 0
        ? WarnaSeluler.teks2
        : (v > 0 ? WarnaSeluler.naik : WarnaSeluler.turun);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 8,
              children: [
                Text(
                  seri.judul,
                  style: HurufSeluler.isi(15, berat: FontWeight.w800),
                ),
                Text(seri.satuan, style: _catatan),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (v != null) ...[
                  IkonSeluler(
                    v > 0
                        ? JenisIkon.trenNaik
                        : v < 0
                        ? JenisIkon.trenTurun
                        : JenisIkon.netral,
                    ukuran: 15,
                    tebal: 2.6,
                    warna: warna,
                  ),
                  const SizedBox(width: 5),
                ],
                Text(
                  teksNilaiNetHp(hari, seri),
                  style: HurufSeluler.isi(
                    15,
                    berat: FontWeight.w800,
                    warna: warna,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 4),
        Semantics(
          container: true,
          image: true,
          label: labelGrafikNetHp(hari, seri),
          excludeSemantics: true,
          child: LayoutBuilder(
            builder: (_, batas) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              // HB9: ketuk kolom. Kolomnya sempit pada 30 hari, jadi panah
              // tetap ada.
              onTapUp: (d) {
                final k = (d.localPosition.dx / batas.maxWidth * sel.length)
                    .floor()
                    .clamp(0, sel.length - 1);
                onPilih(sel[k].tanggal);
              },
              child: CustomPaint(
                key: ValueKey('net-grafik-${seri.name}'),
                size: Size(batas.maxWidth, _tinggiGrafik),
                painter: PainterNetHp(
                  nilai: [for (final s in sel) nilaiSelNet(s, seri.grafik)],
                  tanda: [for (final s in sel) tandaNetHp(s, seri)],
                  skala: skala,
                  sorot: sorot,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Legenda extends StatelessWidget {
  const _Legenda(this.simbol, this.warna, this.arti);

  final String simbol;
  final Color warna;
  final String arti;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          simbol,
          style: HurufSeluler.isi(13, berat: FontWeight.w800, warna: warna),
        ),
        const SizedBox(width: 7),
        Flexible(child: Text(arti, style: _catatan)),
      ],
    ),
  );
}
