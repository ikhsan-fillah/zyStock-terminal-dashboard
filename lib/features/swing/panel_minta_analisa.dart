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
    this.kecil = false,
    super.key,
  });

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
      varian: ZyButtonVarian.utama,
      kecil: kecil,
      semanticLabel: '$label $kode ke clipboard',
      onPressed: periksa.bisaSalin && tanggal != null
          ? () =>
                ref.read(permintaanSwingProvider.notifier).salin(kode, tanggal)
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
              const ZyTag(
                ZyTagVarian.manual,
                label: 'MENUNGGU · MANUAL',
                ikon: '◐',
              ),
              const SizedBox(width: 8),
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

/// Chip pemeriksaan data sebelum jalan (gaya kanvas "ANALISA"): satu chip per
/// sumber dengan ikon bentuk, nama, dan keterangan; di akhir baris, status
/// permintaan setelah kalimat disalin dan (mode sample) tombol simulasi. Bila
/// penyalinan gagal, kartu berisi kalimat ditampilkan supaya bisa diblok.
class PemeriksaanData extends ConsumerWidget {
  /// Membuat chip untuk saham [kode] (bukan indeks).
  const PemeriksaanData({required this.kode, super.key});

  /// Kode saham.
  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final periksa = ref.watch(pemeriksaanSwingProvider(kode));
    final menunggu = ref.watch(permintaanMenungguProvider(kode));
    final sample = ref.watch(appConfigProvider).mode == ModeData.sample;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 6),
          child: Text(
            'PEMERIKSAAN DATA',
            style: TextStyle(
              fontFamily: ZyText.sans,
              fontFamilyFallback: ZyText.cadangan,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.63,
              color: ZyColors.dim,
            ),
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final b in periksa.baris) _ChipPeriksa(baris: b),
            if (menunggu != null && menunggu.tersalin)
              _StatusMenunggu(permintaan: menunggu),
            if (menunggu != null && sample)
              ZyButton(
                label: 'Simulasikan hasil masuk (khusus mockup)',
                kecil: true,
                onPressed: periksa.hargaAda
                    ? () => ref
                          .read(simulasiSwingProvider.notifier)
                          .masukkan(kode)
                    : null,
              ),
          ],
        ),
        if (!periksa.hargaAda) ...[
          const SizedBox(height: 6),
          Text(
            pesanBelumBisaDianalisa(labelKode(kode)),
            style: ZyText.catatan.copyWith(color: ZyColors.warn),
          ),
        ],
        if (menunggu != null && !menunggu.tersalin) ...[
          const SizedBox(height: 8),
          KartuMenunggu(permintaan: menunggu),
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
      FreshnessStatus.sebagian || FreshnessStatus.basi => ('◐', ZyColors.warn),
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
        height: 26,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: ZyColors.bg0,
          border: Border.all(color: ZyColors.lineControl),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(ikon, style: ZyText.isiTabelAngka.copyWith(color: warna)),
            const SizedBox(width: 6),
            Text(
              baris.label,
              style: ZyText.isiTabel.copyWith(
                color: ZyColors.textBright,
                fontSize: 11.5,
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

/// Chip status setelah kalimat berhasil disalin: tag MENUNGGU · MANUAL dan
/// "Tersalin ke clipboard ✓", tanpa menampilkan kalimatnya.
class _StatusMenunggu extends StatelessWidget {
  const _StatusMenunggu({required this.permintaan});

  final PermintaanSwing permintaan;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      container: true,
      label: 'Menunggu, manual. $pesanTersalin',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ZyTag(
            ZyTagVarian.manual,
            label: 'MENUNGGU · MANUAL',
            ikon: '◐',
          ),
          const SizedBox(width: 6),
          Text(
            pesanTersalin,
            style: ZyText.isiTabelRapat.copyWith(
              color: ZyColors.tagSegarFg,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
