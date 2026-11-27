import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/format_angka.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/pemindai/pemindai.dart';
import '../../core/status/freshness_status.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_focusable.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../shell/rute.dart';
import '../shell/saham_terpilih.dart';
import 'data_pemindai.dart';
import 'panel_pemindai.dart';

/// Peta panas: satu ubin per saham, urut ubah harian menurun. Warna mengikuti
/// ubah dan SELALU disertai ▲ ▼ dan angka (aturan f). Bukan treemap:
/// kapitalisasi dan sektor tidak ada di database. Klik ubin memilih saham dan
/// menampilkan ringkasan dengan tautan ke Detail saham.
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
    final ubin = semua == null
        ? const <BarisPemindai>[]
        : ubinPeta(semua, filter: filter, cari: cari);
    return ZyPanel(
      judul: 'Peta panas',
      aksi: semua == null || semua.isEmpty
          ? null
          : ZyTag(
              ZyTagVarian.info,
              label: 'BUKAN SELURUH BEI · ${semua.length} SAHAM',
            ),
      child: data.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(8),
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
              : daftar.where((b) => b.kode == terpilih).firstOrNull;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (final f in FilterPeta.values)
                          ZyButton(
                            label: f.label,
                            kecil: true,
                            selected: filter == f,
                            onPressed: () =>
                                ref.read(filterPetaProvider.notifier).pilih(f),
                          ),
                        const SizedBox(width: 4),
                        Text(
                          teksNdariN(ubin.length, daftar.length),
                          key: const ValueKey('jumlah-peta'),
                          style: ZyText.catatan,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const SizedBox(width: 160, child: KolomCariKode()),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: tinggiAreaUbin,
                child: ubin.isEmpty
                    ? const Text(
                        'Tidak ada saham yang cocok.',
                        style: ZyText.catatan,
                      )
                    // LayoutBuilder di DALAM area gulir: lebarnya sudah
                    // dikurangi ruang scrollbar, jadi ubin tetap mengisi penuh.
                    : SingleChildScrollView(
                        child: LayoutBuilder(
                          builder: (context, batas) {
                            // Ubin mengisi lebar penuh: jumlah kolom dari
                            // lebar dasar, lalu lebar ubin dibagi rata.
                            final kolom = jumlahKolomUbin(batas.maxWidth);
                            // Sisakan 0,01 supaya pembulatan tidak membuat ubin
                            // terakhir turun baris.
                            final lebar =
                                (batas.maxWidth -
                                    jarakUbin * (kolom - 1) -
                                    0.01) /
                                kolom;
                            return Wrap(
                              spacing: jarakUbin,
                              runSpacing: jarakUbin,
                              children: [
                                for (final b in ubin)
                                  _Ubin(
                                    baris: b,
                                    lebar: lebar,
                                    dipilih: b.kode == terpilih,
                                    onTap: () => ref
                                        .read(ubinTerpilihProvider.notifier)
                                        .pilih(b.kode),
                                  ),
                              ],
                            );
                          },
                        ),
                      ),
              ),
              if (pilih != null) _Ringkasan(baris: pilih),
            ],
          );
        },
      ),
    );
  }
}

/// Jarak antarubin.
const double jarakUbin = 4;

/// Lebar dasar ubin; menentukan jumlah kolom.
const double lebarDasarUbin = 84;

/// Tinggi area ubin yang bisa digulir.
const double tinggiAreaUbin = 232;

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
  });

  final BarisPemindai baris;
  final double lebar;
  final bool dipilih;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = baris;
    final warna = warnaArah(b.ubahPct);
    final teks = teksPersenArah(b.ubahPct);
    return ZyFocusable(
      selected: dipilih,
      radius: 3,
      semanticLabel:
          '${labelKode(b.kode)}, ubah $teks${b.adaB ? ', ikut koleksi broker' : ''}',
      onTap: onTap,
      builder: (context, hover, fokus) => Container(
        width: lebar,
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: BoxDecoration(
          color: b.ubahPct == null
              ? ZyColors.panel
              : warna.withValues(alpha: hover || dipilih ? 0.28 : 0.16),
          border: Border.all(color: dipilih ? ZyColors.accent : ZyColors.line),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    labelKode(b.kode),
                    maxLines: 1,
                    style: ZyText.isiTabelAngka.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (b.adaB)
                  Text(
                    'B',
                    style: ZyText.catatan.copyWith(color: ZyColors.accent),
                  ),
              ],
            ),
            Text(
              teks,
              maxLines: 1,
              style: ZyText.isiTabelAngka.copyWith(fontSize: 11, color: warna),
            ),
          ],
        ),
      ),
    );
  }
}

class _Ringkasan extends ConsumerWidget {
  const _Ringkasan({required this.baris});

  final BarisPemindai baris;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = baris;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        border: Border.all(color: ZyColors.line),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Row(
        children: [
          Expanded(
            child: Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                Text(labelKode(b.kode), style: ZyText.judulIsi),
                Text(
                  'Tutup ${b.tutup == null ? teksKosong : formatHargaKode(b.kode, b.tutup)}',
                  style: ZyText.isiTabelAngka,
                ),
                Text(
                  'Ubah ${teksPersenArah(b.ubahPct)}',
                  style: ZyText.isiTabelAngka,
                ),
                Text(
                  'vs MA20 ${teksPersenArah(b.vsMa20Pct)}',
                  style: ZyText.isiTabelAngka,
                ),
                Text(
                  'vs MA50 ${teksPersenArah(b.vsMa50Pct)}',
                  style: ZyText.isiTabelAngka,
                ),
              ],
            ),
          ),
          ZyButton(
            label: 'Buka di Detail saham',
            kecil: true,
            semanticLabel: 'Buka ${labelKode(b.kode)} di Detail saham',
            onPressed: () {
              ref.read(sahamTerpilihProvider.notifier).pilih(b.kode);
              context.go(rutDetail);
            },
          ),
        ],
      ),
    );
  }
}
