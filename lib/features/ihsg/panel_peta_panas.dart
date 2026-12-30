import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/format_angka.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/pemindai/pemindai.dart';
import '../../core/status/freshness_status.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_focusable.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../../ui/tema_seluler/warna_peta_panas.dart';
import 'buka_detail.dart';
import 'data_ihsg_siang.dart';
import 'data_pemindai.dart';
import 'panel_pemindai.dart';

/// DD58. Peta panas saham: satu ubin per saham, urut ubah harian menurun.
/// Warna latar mengikuti skala 9 tingkat (PUTUSAN D11-3, sama dengan HP) dan
/// SELALU disertai ▲ ▼ ◆ dan angka (aturan f). Bukan treemap: kapitalisasi dan
/// sektor tidak ada di database. Klik ubin menampilkan ringkasannya dengan
/// tautan ke Detail saham.
class PanelPetaPanas extends ConsumerWidget {
  /// Membuat panel.
  const PanelPetaPanas({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(barisPemindaiProvider);
    final filter = ref.watch(filterPetaProvider);
    final cari = ref.watch(cariKodeProvider);
    final terpilih = ref.watch(ubinTerpilihProvider);
    final semua = data.value;
    // LS6. Ubah siang.
    final gabung = ref.watch(pemindaiSiangProvider).value;
    final tanpa = gabung?.tanpaTransaksi ?? const <String>{};
    final ubin = semua == null
        ? const <BarisPemindai>[]
        : ubinPeta(gabung?.baris ?? semua, filter: filter, cari: cari);
    final ada = semua != null && semua.isNotEmpty;
    return ZyPanel(
      tinggiJudul: ZyPanel.tinggiJudulIhsg,
      judul: 'Peta panas saham',
      judulKustom: _Judulnya(
        jumlah: ada ? teksNdariN(ubin.length, semua.length) : null,
        semesta: ada ? semua.length : null,
        filter: filter,
      ),
      padding: EdgeInsets.zero,
      isiPenuh: true,
      child: data.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(12),
          child: Text('Memuat angka harian…', style: ZyText.catatan),
        ),
        error: (_, _) => const ZyEmptyState(
          judul: 'Peta panas gagal dibaca',
          penjelasan: 'Angka harian tidak bisa dibaca.',
          tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
        ),
        data: (daftar) {
          if (daftar.isEmpty) {
            return const ZyEmptyState(
              judul: 'Belum ada angka harian',
              penjelasan: pesanBelumAdaAngkaHarian,
              status: FreshnessStatus.kosong,
            );
          }
          final pilih = terpilih == null
              ? null
              : (gabung?.baris ?? daftar)
                    .where((b) => b.kode == terpilih)
                    .firstOrNull;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(10, 6, 10, 6),
                child: _Legenda(),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: ubin.isEmpty
                      ? const Text(
                          'Tidak ada saham yang cocok.',
                          style: ZyText.catatan,
                        )
                      : LayoutBuilder(
                          builder: (context, batas) {
                            // Ubin mengisi lebar penuh: jumlah kolom dari
                            // lebar dasar, lalu lebar ubin dibagi rata.
                            final kolom = jumlahKolomUbin(batas.maxWidth);
                            final lebar =
                                (batas.maxWidth - jarakUbin * (kolom - 1)) /
                                kolom;
                            return SingleChildScrollView(
                              child: Wrap(
                                spacing: jarakUbin,
                                runSpacing: jarakUbin,
                                children: [
                                  for (final b in ubin)
                                    _Ubin(
                                      baris: b,
                                      lebar: lebar,
                                      dipilih: b.kode == terpilih,
                                      tanpaTransaksi: tanpa.contains(b.kode),
                                      onTap: () => ref
                                          .read(ubinTerpilihProvider.notifier)
                                          .pilih(b.kode),
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ),
              _Ringkasan(
                baris: pilih,
                tanpaTransaksi: tanpa.contains(pilih?.kode),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Judul panel: judul, "n dari N", tag semesta, cari, dan saringan.
class _Judulnya extends ConsumerWidget {
  const _Judulnya({
    required this.jumlah,
    required this.semesta,
    required this.filter,
  });

  final String? jumlah;
  final int? semesta;
  final FilterPeta filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Row(
    children: [
      const Text('Peta panas saham', style: ZyText.judulPanel),
      const SizedBox(width: 9),
      if (jumlah != null)
        Text(
          jumlah!,
          key: const ValueKey('jumlah-peta'),
          style: ZyText.keterangan,
        ),
      const SizedBox(width: 10),
      Expanded(
        child: semesta == null
            ? const SizedBox.shrink()
            : Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: ZyTag(
                    ZyTagVarian.info,
                    label: 'BUKAN SELURUH BEI · $semesta SAHAM',
                  ),
                ),
              ),
      ),
      const SizedBox(width: 8),
      const SizedBox(width: 104, child: KolomCariKode(tinggi: 22)),
      for (final f in FilterPeta.values) ...[
        const SizedBox(width: 9),
        _ChipPeta(
          teks: f.label,
          dipilih: filter == f,
          onTap: () => ref.read(filterPetaProvider.notifier).pilih(f),
        ),
      ],
    ],
  );
}

/// Tombol saringan 22 px di judul panel.
class _ChipPeta extends StatelessWidget {
  const _ChipPeta({
    required this.teks,
    required this.dipilih,
    required this.onTap,
  });

  final String teks;
  final bool dipilih;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ZyFocusable(
    radius: 2,
    selected: dipilih,
    semanticLabel: 'Saring peta: $teks',
    onTap: onTap,
    builder: (context, hover, fokus) => Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      decoration: BoxDecoration(
        color: dipilih || hover ? ZyColors.rowSel : null,
        border: Border.all(
          color: dipilih ? ZyColors.accent : ZyColors.lineControl,
        ),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Center(
        widthFactor: 1,
        child: Text(
          teks,
          style: ZyText.keterangan.copyWith(
            color: dipilih ? ZyColors.text : ZyColors.dim,
          ),
        ),
      ),
    ),
  );
}

/// Tulisan legenda, urut [TingkatPetaPanas].
const List<String> _labelLegenda = [
  '≤ −5,5',
  '−3,5',
  '−1,5',
  '< 0',
  '0',
  '> 0',
  '+1,5',
  '+3,5',
  '≥ +5,5',
];

/// Legenda skala warna dan arti bingkai biru.
class _Legenda extends StatelessWidget {
  const _Legenda();

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label:
        'Skala warna ubah harian, dari turun lebih dari 5,5 persen sampai naik '
        'lebih dari 5,5 persen, sembilan tingkat. Bingkai biru: saham B.',
    excludeSemantics: true,
    child: SizedBox(
      height: 18,
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.only(right: 12),
            child: Text('Ubah harian %', style: ZyText.keterangan),
          ),
          for (final (i, t) in TingkatPetaPanas.values.indexed)
            Expanded(
              child: Container(
                margin: const EdgeInsets.only(right: 2),
                color: t.latar,
                alignment: Alignment.center,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _labelLegenda[i],
                    style: ZyText.ubin.copyWith(color: t.teks),
                  ),
                ),
              ),
            ),
          const Padding(
            padding: EdgeInsets.only(left: 12),
            child: Text('Bingkai biru: saham B', style: ZyText.keterangan),
          ),
        ],
      ),
    ),
  );
}

/// Jarak antarubin.
const double jarakUbin = 3;

/// Lebar dasar ubin; menentukan jumlah kolom.
const double lebarDasarUbin = 78;

/// Tinggi satu ubin.
const double tinggiUbin = 33;

/// Jumlah kolom ubin yang muat pada [lebar] (paling sedikit satu).
int jumlahKolomUbin(double lebar) {
  final n = ((lebar + jarakUbin) / (lebarDasarUbin + jarakUbin)).floor();
  return n < 1 ? 1 : n;
}

class _Ubin extends StatelessWidget {
  const _Ubin({
    required this.baris,
    required this.lebar,
    required this.dipilih,
    required this.onTap,
    this.tanpaTransaksi = false,
  });

  final bool tanpaTransaksi;
  final BarisPemindai baris;
  final double lebar;
  final bool dipilih;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = baris;
    final skala = warnaPetaPanas(b.ubahPct);
    final warnaTeks = skala?.teks ?? ZyColors.dim;
    final teks = teksPersenArah(b.ubahPct);
    return ZyFocusable(
      key: Key('dd-ubin-${b.kode}'),
      selected: dipilih,
      radius: 2,
      semanticLabel:
          '${labelKode(b.kode)}, ubah $teks'
          '${tanpaTransaksi ? ', belum ada transaksi hari ini' : ''}'
          '${b.adaB ? ', ikut koleksi broker' : ''}',
      onTap: onTap,
      builder: (context, hover, fokus) => Container(
        width: lebar,
        height: tinggiUbin,
        decoration: BoxDecoration(
          color: skala?.latar ?? ZyColors.panel,
          borderRadius: BorderRadius.circular(2),
        ),
        // Bingkai digambar di atas isi supaya tebalnya tidak menggeser teks.
        foregroundDecoration: BoxDecoration(
          border: Border.all(
            color: dipilih || hover
                ? ZyColors.text
                : (b.adaB
                      ? ZyColors.accent
                      : (skala?.latar ?? ZyColors.line)),
            width: dipilih || b.adaB ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(2),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                b.adaB ? '${labelKode(b.kode)}ᴮ' : labelKode(b.kode),
                maxLines: 1,
                softWrap: false,
                style: ZyText.ubinKode.copyWith(color: warnaTeks),
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                teks,
                maxLines: 1,
                softWrap: false,
                style: ZyText.ubin.copyWith(color: warnaTeks),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Baris bawah: ringkasan saham yang dipilih dan tautan ke Detail saham.
class _Ringkasan extends ConsumerWidget {
  const _Ringkasan({required this.baris, this.tanpaTransaksi = false});

  final bool tanpaTransaksi;
  final BarisPemindai? baris;

  static String _posisi(String ma, double? pct) => pct == null
      ? 'vs $ma $teksKosong'
      : (pct > 0 ? 'di atas $ma' : (pct < 0 ? 'di bawah $ma' : 'tepat di $ma'));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = baris;
    return Container(
      height: 33,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: ZyColors.line)),
      ),
      alignment: Alignment.centerLeft,
      child: b == null
          ? const Text(
              'Klik satu kotak untuk melihat ringkasannya.',
              style: ZyText.keterangan,
            )
          : Row(
              children: [
                Text(
                  labelKode(b.kode),
                  style: ZyText.isiTabelAngka.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  b.tutup == null
                      ? teksKosong
                      : formatHargaKode(b.kode, b.tutup),
                  style: ZyText.isiTabelAngka,
                ),
                const SizedBox(width: 12),
                Text(
                  teksPersenArah(b.ubahPct),
                  style: ZyText.isiTabelAngka.copyWith(
                    color: warnaArah(b.ubahPct),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${tanpaTransaksi ? 'belum ada transaksi hari ini · ' : ''}'
                    '${_posisi('MA20', b.vsMa20Pct)} · '
                    '${_posisi('MA50', b.vsMa50Pct)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ZyText.keterangan,
                  ),
                ),
                ZyFocusable(
                  radius: 2,
                  semanticLabel:
                      'Buka ${labelKode(b.kode)} di Detail saham',
                  onTap: () => bukaDetailSaham(context, ref, b.kode),
                  builder: (context, hover, fokus) => Text(
                    'Buka Detail saham',
                    style: ZyText.isiTabel.copyWith(
                      color: ZyColors.accent,
                      decoration: hover ? TextDecoration.underline : null,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
