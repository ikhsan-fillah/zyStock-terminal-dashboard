/// ME3. Fundamental di Detail: PER, PBV, kapitalisasi, yield dari harga siang
/// bila ada; ROE, DER, dan laba kuartal tetap. Angkanya dari `susunKpi`.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/format_angka.dart';
import '../../core/fundamental/fundamental_format.dart';
import '../../core/fundamental/fundamental_sumber.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../data/models/fundamental_models.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../fundamental/data_fundamental.dart';
import '../fundamental/susun_kpi.dart';
import 'komponen_ihsg.dart' show KartuKeadaan, KartuTunggu, teksBesar;
import 'panel_indikator_siang_hp.dart';

/// Laba satu kuartal dalam triliun, mis. ("Q3 '26", 1,2).
typedef BatangLaba = ({String label, double? triliun});

/// Enam kuartal terakhir, urut naik.
List<BatangLaba> batangLaba(List<KuartalLaba> kuartal) {
  final ambil = kuartal.length > 6
      ? kuartal.sublist(kuartal.length - 6)
      : kuartal;
  String label(String kode) {
    final m = RegExp(r'^\d{2}(\d{2})-(Q\d)$').firstMatch(kode);
    return m == null ? kode : "${m.group(2)} '${m.group(1)}";
  }

  return [
    for (final q in ambil)
      (
        label: label(q.periodeKode),
        triliun: q.labaBersih == null ? null : q.labaBersih! / 1e12,
      ),
  ];
}

class PanelFundamentalHp extends ConsumerWidget {
  const PanelFundamentalHp({required this.kode, super.key});

  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (isIndeks(kode)) return const SizedBox.shrink(); // ME5
    final baca = ref.watch(fundamentalProvider(kode));
    final data = baca.value;
    if (data == null) {
      return baca.hasError
          ? KartuKeadaan(
              'Fundamental gagal dibaca.',
              onCoba: () => ref.invalidate(fundamentalProvider(kode)),
            )
          : const KartuTunggu(tinggi: 160);
    }
    final tampil = TampilanFundamental.dari(
      data,
      sekarang: ref.watch(sekarangFundamentalProvider),
      aktif: ref.watch(fundamentalAktifProvider),
    );
    if (tampil.tanpaData) {
      return const KartuKeadaan(
        'Belum ada data fundamental untuk saham ini.',
        judul: 'Fundamental',
      );
    }
    final s = tampil.data.snapshot;
    final harga = ref.watch(hargaFundamentalProvider(kode));
    final kpi = susunKpi(s, harga);
    final siang = harga?.waktuSiang != null;
    final tutup = siang
        ? susunKpi(s, ref.watch(hargaAcuanProvider(kode)))
        : null;
    // Urutan susunKpi: PER, PBV, ROE, kapitalisasi, free float, yield.
    const kotak = [
      (0, 'PER'),
      (1, 'PBV'),
      (3, 'Kapitalisasi'),
      (5, 'Yield dividen'),
    ];
    final catatan = HurufSeluler.isi(13, warna: WarnaSeluler.teks3);
    Widget isi(int i, String nama) => KartuSeluler(
      isi: const EdgeInsets.all(16),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(nama, style: HurufSeluler.isi(13, warna: WarnaSeluler.teks2)),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(kpi[i].nilai, style: HurufSeluler.judul(28)),
            ),
            Text(
              tutup != null ? 'penutupan ${tutup[i].nilai}' : kpi[i].ket,
              style: catatan,
            ),
          ],
        ),
      ),
    );
    final satuKolom = teksBesar(context);
    final batang = batangLaba(tampil.data.kuartal);
    final maks = batang.fold<double>(
      0,
      (m, b) => math.max(m, (b.triliun ?? 0).abs()),
    );
    Widget rasio(String nama, String nilai, [String? sebab]) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: MergeSemantics(
        child: Row(
          children: [
            Expanded(
              child: Text(
                sebab == null ? nama : '$nama · $sebab',
                style: HurufSeluler.isi(14, warna: WarnaSeluler.teks2),
              ),
            ),
            Text(nilai, style: HurufSeluler.isi(15, berat: FontWeight.w800)),
          ],
        ),
      ),
    );
    final akhir = tampil.data.kuartal.lastOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        JudulSementara('Fundamental', siang ? teksHargaKpi(harga!) : null),
        const SizedBox(height: 8),
        if (tampil.keystats == FreshnessStatus.basi ||
            tampil.keystats == FreshnessStatus.sebagian) ...[
          TagStatus(tampil.keystats),
          const SizedBox(height: 8),
        ],
        if (satuKolom)
          for (final (i, nama) in kotak) ...[
            isi(i, nama),
            const SizedBox(height: 8),
          ]
        else
          for (var b = 0; b < kotak.length; b += 2) ...[
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: isi(kotak[b].$1, kotak[b].$2)),
                  const SizedBox(width: 8),
                  Expanded(child: isi(kotak[b + 1].$1, kotak[b + 1].$2)),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        KartuSeluler(
          isi: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Laba bersih per kuartal, Rp triliun',
                style: HurufSeluler.isi(15, berat: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              if (batang.isEmpty)
                Text(teksKosong, style: catatan)
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final (i, b) in batang.indexed)
                      Expanded(
                        child: _Batang(
                          b,
                          maks: maks,
                          akhir: i == batang.length - 1,
                        ),
                      ),
                  ],
                ),
              const Divider(height: 24, color: WarnaSeluler.garis),
              rasio('ROE', teksPersenPecahan(s?.roeTtm)),
              rasio(
                'DER',
                teksRasio(s?.der),
                s?.der == null ? 'tidak tersedia, lazim pada bank' : null,
              ),
              if (akhir != null)
                Text(
                  'Laporan ${akhir.periodeKode} dari '
                  '${namaSumber(akhir.source)}. Tidak berubah oleh harga '
                  'harian.',
                  style: catatan,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Satu batang; kuartal tanpa data berkotak bertepi bertulisan "-".
class _Batang extends StatelessWidget {
  const _Batang(this.b, {required this.maks, required this.akhir});

  final BatangLaba b;
  final double maks;
  final bool akhir;

  static const double _tinggi = 92;

  @override
  Widget build(BuildContext context) {
    final v = b.triliun;
    final teks = v == null ? teksKosong : formatDesimal(v, 1);
    final gaya = HurufSeluler.isi(12, berat: FontWeight.w700);
    return Semantics(
      label: '${b.label}: laba bersih $teks triliun',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Column(
          children: [
            FittedBox(fit: BoxFit.scaleDown, child: Text(teks, style: gaya)),
            const SizedBox(height: 4),
            Container(
              height: v == null || maks == 0
                  ? _tinggi
                  : math.max(4, _tinggi * v.abs() / maks),
              decoration: BoxDecoration(
                color: v == null
                    ? null
                    : v < 0
                    ? WarnaSeluler.turun.withValues(alpha: 0.6)
                    : akhir
                    ? WarnaSeluler.lavender
                    : WarnaSeluler.permukaan3,
                border: v == null
                    ? Border.all(color: WarnaSeluler.teks3)
                    : null,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                b.label,
                style: HurufSeluler.isi(12, warna: WarnaSeluler.teks3),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
