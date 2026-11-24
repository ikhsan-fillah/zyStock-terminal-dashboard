import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../core/swing/permintaan.dart';
import '../../data/repositories/providers.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_panel.dart';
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

/// Panel "Minta analisa" gaya kanvas: kiri daftar pemeriksaan data sebelum
/// jalan, kanan tombol salin dan (setelah disalin) kartu MENUNGGU · MANUAL.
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
    final kiri = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 3),
          child: Text(
            'PEMERIKSAAN DATA SEBELUM JALAN',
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
        for (final b in periksa.baris) _BarisPeriksaView(baris: b),
      ],
    );
    final kanan = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: 34, child: TombolSalinSwing(kode: kode)),
        if (!periksa.hargaAda) ...[
          const SizedBox(height: 6),
          Text(
            pesanBelumBisaDianalisa(nama),
            style: ZyText.catatan.copyWith(color: ZyColors.warn),
          ),
        ],
        if (menunggu != null) ...[
          const SizedBox(height: 6),
          // Berhasil: satu baris status saja (kalimatnya sudah di clipboard).
          // Gagal: kartu lengkap supaya kalimat bisa diblok dan disalin sendiri.
          if (menunggu.tersalin)
            _StatusMenunggu(permintaan: menunggu)
          else
            KartuMenunggu(permintaan: menunggu),
          if (sample) ...[
            const SizedBox(height: 6),
            ZyButton(
              label: 'Simulasikan hasil masuk (khusus mockup)',
              onPressed: periksa.hargaAda
                  ? () =>
                        ref.read(simulasiSwingProvider.notifier).masukkan(kode)
                  : null,
            ),
          ],
        ],
      ],
    );
    return ZyPanel(
      judul: 'Minta analisa · $nama',
      judulKustom: Row(
        children: [
          const Text('MINTA ANALISA', style: ZyText.panelJudul),
          const SizedBox(width: 8),
          Text(
            nama,
            style: ZyText.isiTabelAngka.copyWith(
              color: ZyColors.accent,
              fontSize: 11,
            ),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: LayoutBuilder(
        builder: (context, c) {
          if (c.maxWidth < 560) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [kiri, const SizedBox(height: 10), kanan],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: kiri),
              const SizedBox(width: 14),
              SizedBox(width: 270, child: kanan),
            ],
          );
        },
      ),
    );
  }
}

/// Satu baris pemeriksaan: ikon bentuk, nama sumber, dan keterangan di kanan.
/// Status dibedakan oleh ikon dan teks, bukan hanya warna (aturan e dan f).
class _BarisPeriksaView extends StatelessWidget {
  const _BarisPeriksaView({required this.baris});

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
    final tag = baris.tagLabel;
    final nilai = tag == null ? baris.keterangan : '$tag · ${baris.keterangan}';
    return Semantics(
      container: true,
      label:
          '${baris.label}: ${status?.label ?? 'memuat'}, ${baris.keterangan}',
      excludeSemantics: true,
      child: SizedBox(
        height: 22,
        child: Row(
          children: [
            SizedBox(
              width: 18,
              child: Text(
                ikon,
                style: ZyText.isiTabelAngka.copyWith(color: warna),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              baris.label,
              style: ZyText.isiTabel.copyWith(
                color: ZyColors.textBright,
                fontSize: 11.5,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                nilai,
                textAlign: TextAlign.right,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: ZyText.isiTabel.copyWith(color: warna, fontSize: 11.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Status ringkas setelah kalimat berhasil disalin: tag MENUNGGU · MANUAL dan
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
      // Ditumpuk, bukan sebaris: di lebar 270 px keduanya tidak muat satu
      // baris dan tanda ✓ terputus ke baris sendiri.
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ZyTag(
            ZyTagVarian.manual,
            label: 'MENUNGGU · MANUAL',
            ikon: '◐',
          ),
          const SizedBox(height: 4),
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
