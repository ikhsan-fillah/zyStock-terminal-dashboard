import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../core/swing/permintaan.dart';
import '../../data/repositories/providers.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import 'data_swing.dart';
import 'analisa_b/pemeriksaan_analisa_b.dart';
import 'pemeriksaan.dart';
import 'permintaan_swing.dart';

/// Teks di bawah tombol salin. Dari panduan P12 tugas 4.
const String keteranganTombolSalin =
    'Tombol salin hanya menyalin kalimat permintaan; kamu yang '
    'menjalankannya di Claude Code. Analisa otomatis ada di tombol "Analisa '
    'dengan Claude" pada halaman Analisa swing.';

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
    this.kecil = false,
    this.sesudah,
    this.varian = ZyButtonVarian.utama,
    super.key,
  });

  /// Tampilan tombol; sekunder bila sebaris dengan "Analisa dengan Claude".
  final ZyButtonVarian varian;

  /// Dipanggil sesudah permintaan disalin (mis. menutup dialog).
  final VoidCallback? sesudah;

  /// Kode saham (bukan indeks).
  final String kode;

  /// Teks tombol.
  final String label;

  /// Ukuran kecil (20 px), untuk tombol di header panel.
  final bool kecil;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final periksa = ref.watch(pemeriksaanSwingProvider(kode));
    final tanggal = periksa.tanggalPenutupan;
    return ZyButton(
      label: label,
      varian: varian,
      kecil: kecil,
      semanticLabel: '$label $kode ke clipboard',
      onPressed: periksa.bisaSalin && tanggal != null
          ? () {
              ref.read(permintaanSwingProvider.notifier).salin(kode, tanggal);
              sesudah?.call();
            }
          : null,
    );
  }
}

/// Kartu "MENUNGGU · MANUAL": kalimat yang disalin dan hasil penyalinannya.
class KartuMenunggu extends StatelessWidget {
  /// Membuat kartu.
  const KartuMenunggu({
    required this.permintaan,
    this.menunggu = true,
    super.key,
  });

  /// Permintaan yang disalin.
  final PermintaanSwing permintaan;

  /// Masih menunggu hasil (bertag "MENUNGGU · MANUAL"). False bila analisa
  /// untuk tanggal itu sudah ada dan kartu hanya memberi hasil penyalinan.
  final bool menunggu;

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
              if (menunggu) ...const [
                ZyTag(
                  ZyTagVarian.manual,
                  label: 'MENUNGGU · MANUAL',
                  ikon: '◐',
                ),
                SizedBox(width: 8),
              ],
              Text('Permintaan ${permintaan.kode}', style: ZyText.catatan),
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
                color: permintaan.tersalin
                    ? ZyColors.tagSegarFg
                    : ZyColors.tagNegFg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pemeriksaan data sebelum jalan (gaya kanvas "ANALISA"): satu chip per
/// sumber dengan ikon bentuk, nama, dan keterangan. Setelah kalimat disalin,
/// kartu kecil berisi petunjuk, kalimat yang bisa digulir dan diblok, status
/// penyalinan, dan (mode sample) tombol simulasi.
class PemeriksaanData extends ConsumerWidget {
  /// Membuat bagian untuk saham [kode] (bukan indeks).
  const PemeriksaanData({required this.kode, super.key});

  /// Kode saham.
  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final periksa = ref.watch(pemeriksaanAnalisaBProvider(kode));
    final menunggu = ref.watch(permintaanMenungguProvider(kode));
    final sample = ref.watch(appConfigProvider).mode == ModeData.sample;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'PEMERIKSAAN DATA',
          style: TextStyle(
            fontFamily: ZyText.sans,
            fontFamilyFallback: ZyText.cadangan,
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.6,
            color: ZyColors.mute,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [for (final b in periksa.baris) _ChipPeriksa(baris: b)],
        ),
        if (!periksa.hargaAda) ...[
          const SizedBox(height: 6),
          Text(
            pesanBelumBisaDianalisa(labelKode(kode)),
            style: ZyText.catatan.copyWith(color: ZyColors.warn),
          ),
        ],
        if (menunggu != null) ...[
          const SizedBox(height: 6),
          _KartuTempel(
            permintaan: menunggu,
            onSimulasi: sample && periksa.hargaAda
                ? () => ref.read(simulasiSwingProvider.notifier).masukkan(kode)
                : null,
            tampilSimulasi: sample,
          ),
        ],
      ],
    );
  }
}

/// Satu chip: ikon bentuk, nama sumber, dan keterangan. Status dibedakan oleh
/// ikon dan teks, bukan hanya warna (aturan e dan f).
class _ChipPeriksa extends StatelessWidget {
  const _ChipPeriksa({required this.baris});

  final BarisPeriksa baris;

  @override
  Widget build(BuildContext context) {
    final status = baris.status;
    final (ikon, warna) = switch (status) {
      FreshnessStatus.segar => ('✓', ZyColors.up),
      FreshnessStatus.sebagian => ('◐', ZyColors.warn),
      FreshnessStatus.basi => ('◔', ZyColors.warn),
      FreshnessStatus.kosong ||
      FreshnessStatus.dimatikan => ('○', ZyColors.mute),
      null => ('…', ZyColors.mute),
    };
    return Semantics(
      container: true,
      label:
          '${baris.label}: ${status?.label ?? 'memuat'}, ${baris.keterangan}',
      excludeSemantics: true,
      child: Container(
        height: 22,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: ZyColors.bg1,
          border: Border.all(color: ZyColors.line),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              ikon,
              style: ZyText.isiTabelAngka.copyWith(color: warna, fontSize: 11),
            ),
            const SizedBox(width: 6),
            Text(
              baris.label,
              style: ZyText.isiTabel.copyWith(
                color: ZyColors.textBright,
                fontSize: 11,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              baris.keterangan,
              style: ZyText.isiTabel.copyWith(color: warna, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu kecil setelah tombol "Minta analisa" ditekan: petunjuk, kalimat
/// permintaan (maks. 2 baris, bisa digulir dan diblok), hasil penyalinan, dan
/// tombol simulasi bergaris putus (hanya mode sample).
class _KartuTempel extends StatelessWidget {
  const _KartuTempel({
    required this.permintaan,
    required this.onSimulasi,
    required this.tampilSimulasi,
  });

  final PermintaanSwing permintaan;
  final VoidCallback? onSimulasi;
  final bool tampilSimulasi;

  @override
  Widget build(BuildContext context) {
    final ok = permintaan.tersalin;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: ZyColors.bg1,
        border: Border.all(color: ZyColors.lineControl),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tempel kalimat ini ke Claude Code di folder proyek '
                  'zyStock:',
                  style: ZyText.catatan.copyWith(height: 1.5),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 32),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      permintaan.kalimat,
                      style: ZyText.isiTabelAngka.copyWith(
                        fontSize: 10.5,
                        height: 1.5,
                      ),
                    ),
                  ),
                ),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    ok ? pesanTersalin : pesanGagalSalin,
                    style: ZyText.catatan.copyWith(
                      color: ok ? ZyColors.up : ZyColors.tagNegFg,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (tampilSimulasi) ...[
            const SizedBox(width: 10),
            ZyButton(
              label: 'Simulasikan hasil masuk (mockup)',
              kecil: true,
              onPressed: onSimulasi,
            ),
          ],
        ],
      ),
    );
  }
}
