import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../core/swing/kalimat_permintaan.dart';
import '../../core/swing/permintaan.dart';
import '../../data/repositories/providers.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import 'data_swing.dart';
import 'pemeriksaan.dart';
import 'permintaan_swing.dart';

/// Teks di bawah tombol salin. Dari panduan P12 tugas 4.
const String keteranganTombolSalin =
    'Tombol ini tidak memanggil Claude secara langsung. Ia menyalin kalimat '
    'permintaan; kamu yang menjalankannya.';

/// Pesan bila penyalinan ke clipboard gagal.
const String pesanGagalSalin = 'Gagal menyalin. Blok teks di atas lalu Ctrl+C.';

/// Pesan bila penyalinan berhasil (hijau, dengan simbol ✓).
const String pesanTersalin = 'Tersalin ke clipboard ✓';

/// Tombol "Salin permintaan analisa" untuk [kode]. Menyalin kalimat dengan
/// tanggal penutupan data (bukan jam komputer). Nonaktif bila saham tidak
/// punya data harga atau tanggal penutupan belum diketahui.
class TombolSalinSwing extends ConsumerWidget {
  /// Membuat tombol.
  const TombolSalinSwing({
    required this.kode,
    this.label = 'Salin permintaan analisa',
    super.key,
  });

  /// Kode saham (bukan indeks).
  final String kode;

  /// Teks tombol.
  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final periksa = ref.watch(pemeriksaanSwingProvider(kode));
    final tanggal = periksa.tanggalPenutupan;
    return ZyButton(
      label: label,
      varian: ZyButtonVarian.utama,
      semanticLabel: '$label $kode ke clipboard',
      onPressed: periksa.bisaSalin && tanggal != null
          ? () => ref.read(permintaanSwingProvider.notifier).salin(kode, tanggal)
          : null,
    );
  }
}

/// Kartu "MENUNGGU · MANUAL": kalimat yang disalin dan hasil penyalinannya.
class KartuMenunggu extends StatelessWidget {
  /// Membuat kartu.
  const KartuMenunggu({required this.permintaan, super.key});

  /// Permintaan yang menunggu hasil.
  final PermintaanSwing permintaan;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: ZyColors.bg0,
        border: Border.all(color: ZyColors.lineControl),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const ZyTag(ZyTagVarian.manual, label: 'MENUNGGU · MANUAL', ikon: '◐'),
              const SizedBox(width: 8),
              Text(
                'Permintaan ${permintaan.kode}',
                style: ZyText.catatan,
              ),
            ],
          ),
          const SizedBox(height: 6),
          SelectableText(
            permintaan.kalimat,
            style: ZyText.isiTabelRapat.copyWith(color: ZyColors.textBright),
          ),
          const SizedBox(height: 6),
          Semantics(
            liveRegion: true,
            child: Text(
              permintaan.tersalin ? pesanTersalin : pesanGagalSalin,
              style: ZyText.isiTabelRapat.copyWith(
                color: permintaan.tersalin ? ZyColors.tagSegarFg : ZyColors.tagNegFg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Panel "Minta analisa": pemeriksaan data, tombol salin, dan kartu menunggu.
class PanelMintaAnalisa extends ConsumerWidget {
  /// Membuat panel untuk saham terpilih [kode].
  const PanelMintaAnalisa({required this.kode, super.key});

  /// Kode saham terpilih.
  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nama = labelKode(kode);
    if (isIndeks(kode)) {
      return ZyPanel(
        judul: 'Minta analisa · $nama',
        child: const ZyEmptyState(
          judul: 'Analisa swing hanya untuk saham',
          penjelasan: pesanIndeksBukanSaham,
          status: FreshnessStatus.kosong,
        ),
      );
    }
    final periksa = ref.watch(pemeriksaanSwingProvider(kode));
    final menunggu = ref.watch(permintaanMenungguProvider(kode));
    final sample = ref.watch(appConfigProvider).mode == ModeData.sample;
    final tanggal = periksa.tanggalPenutupan;
    return ZyPanel(
      judul: 'Minta analisa · $nama',
      aksi: const ZyTag(ZyTagVarian.manual),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Pemeriksaan data sebelum jalan', style: ZyText.judulIsi),
          const SizedBox(height: 4),
          for (final b in periksa.baris) _BarisPeriksaView(baris: b),
          const SizedBox(height: 8),
          Text(
            tanggal == null
                ? 'Kalimat permintaan: - (tanggal penutupan belum diketahui)'
                : bangunKalimatPermintaan(kode, tanggal),
            style: ZyText.isiTabelRapat.copyWith(color: ZyColors.dim),
          ),
          if (!periksa.hargaAda) ...[
            const SizedBox(height: 6),
            Text(
              pesanBelumBisaDianalisa(nama),
              style: ZyText.catatan.copyWith(color: ZyColors.warn),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              TombolSalinSwing(kode: kode),
              if (sample) ...[
                const SizedBox(width: 8),
                ZyButton(
                  label: 'Simulasikan hasil masuk',
                  onPressed: periksa.hargaAda
                      ? () => ref.read(simulasiSwingProvider.notifier).masukkan(kode)
                      : null,
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          const Text(keteranganTombolSalin, style: ZyText.catatan),
          if (menunggu != null) ...[
            const SizedBox(height: 8),
            KartuMenunggu(permintaan: menunggu),
          ],
        ],
      ),
    );
  }
}

class _BarisPeriksaView extends StatelessWidget {
  const _BarisPeriksaView({required this.baris});

  final BarisPeriksa baris;

  @override
  Widget build(BuildContext context) {
    final status = baris.status;
    return Semantics(
      container: true,
      label: '${baris.label}: ${status?.label ?? 'memuat'}, ${baris.keterangan}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            SizedBox(
              width: 112,
              child: Text(baris.label, style: ZyText.isiTabel),
            ),
            SizedBox(
              width: 104,
              child: Align(
                alignment: Alignment.centerLeft,
                child: status == null
                    ? const Text('…', style: ZyText.isiTabel)
                    : ZyStatusTag(status, label: baris.tagLabel),
              ),
            ),
            Expanded(
              child: Text(
                baris.keterangan,
                style: ZyText.isiTabelRapat.copyWith(color: ZyColors.mute),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
