import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../core/swing/istilah_swing.dart';
import '../../core/swing/kalimat_permintaan.dart';
import '../../core/swing/permintaan.dart';
import '../../core/swing/rencana_level.dart';
import '../../core/swing/ringkasan_hasil.dart';
import '../../data/models/swing_analisa.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_focusable.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../shell/rute.dart';
import '../../bersama/saham_terpilih.dart';
import 'analisa_b/tampilan_analisa_b.dart';
import 'data_swing.dart';
import 'donat_hasil.dart';
import 'format_swing.dart';
import 'kartu_level.dart' show teksRR;
import 'panel_donat_riwayat.dart';
import 'panel_minta_analisa.dart';
import 'pemeriksaan.dart';
import 'permintaan_swing.dart';

/// Panel ringkas "Analisa swing" di sub tab Analisa halaman Detail (DD70,
/// kanvas 06d): tanggal analisa, arah dan hasil, empat level, keyakinan, R:R,
/// donat ringkas, dan tombol Claude serta salin. Mengikuti saham terpilih.
class PanelSwingRingkas extends ConsumerWidget {
  /// Membuat panel.
  const PanelSwingRingkas({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = ref.watch(sahamTerpilihProvider);
    final indeks = isIndeks(kode);
    final tanggal = indeks
        ? null
        : ref.watch(swingTerbaruProvider(kode)).value?.tanggal;
    return ZyPanel(
      judul: 'Analisa swing',
      judulKustom: Row(
        children: [
          const Text('Analisa swing', style: ZyText.judulPanel),
          const SizedBox(width: 8),
          if (tanggal != null)
            Flexible(
              child: Text(
                formatTanggal(tanggal),
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: ZyText.catatan,
              ),
            ),
          const SizedBox(width: 8),
          const ZyTag(ZyTagVarian.manual),
        ],
      ),
      aksi: _Tautan(
        label: 'Buka Analisa swing',
        ucap: 'Buka halaman Analisa swing',
        onTap: () => context.go(rutSwing),
      ),
      child: indeks
          ? const ZyEmptyState(
              judul: 'Analisa swing hanya untuk saham',
              penjelasan: pesanIndeksBukanSaham,
              status: FreshnessStatus.kosong,
            )
          : _Isi(kode: kode),
    );
  }
}

class _Tautan extends StatelessWidget {
  const _Tautan({required this.label, required this.onTap, this.ucap});

  final String label;
  final String? ucap;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ZyFocusable(
    semanticLabel: ucap ?? label,
    onTap: onTap,
    builder: (context, hover, _) => Text(
      label,
      style: ZyText.isiTabel.copyWith(
        color: ZyColors.accent,
        decoration: hover ? TextDecoration.underline : null,
      ),
    ),
  );
}

class _Isi extends ConsumerStatefulWidget {
  const _Isi({required this.kode});

  final String kode;

  @override
  ConsumerState<_Isi> createState() => _IsiState();
}

class _IsiState extends ConsumerState<_Isi> {
  /// Kalimat permintaan panjang; dibuka bila diminta (USULAN).
  bool _lihatKalimat = false;

  @override
  Widget build(BuildContext context) {
    final kode = widget.kode;
    final terbaru = ref.watch(swingTerbaruProvider(kode));
    final ringkasan = ref.watch(ringkasanHasilProvider).value;
    final periksa = ref.watch(pemeriksaanSwingProvider(kode));
    final menunggu = ref.watch(permintaanMenungguProvider(kode));
    final tanggal = periksa.tanggalPenutupan;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          terbaru.when(
            loading: () => const Text('Memuat analisa…', style: ZyText.catatan),
            error: (_, _) => const ZyEmptyState(
              judul: 'Analisa gagal dibaca',
              penjelasan: 'Riwayat analisa swing tidak bisa dibaca saat ini.',
              status: FreshnessStatus.kosong,
              tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
            ),
            data: (a) => a == null
                ? ZyEmptyState(
                    judul: 'Belum ada analisa',
                    penjelasan:
                        'Belum ada analisa swing untuk $kode. Salin permintaan '
                        'di bawah lalu jalankan di Claude Code, atau tekan '
                        '"Analisa dengan Claude".',
                    status: FreshnessStatus.kosong,
                  )
                : _Ringkas(analisa: a),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              DonatHasil(
                ringkasan: ringkasan ?? const RingkasanHasil(),
                ukuran: 64,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  ringkasan == null || ringkasan.selesai == 0
                      ? 'Hasil analisa selesai: -'
                      : 'n = ${formatInt(ringkasan.selesai)}'
                            '${ringkasan.nKecil ? ' (terlalu kecil)' : ''}'
                            '${ringkasan.berjalan > 0 ? '\n${pesanMasihBerjalan(ringkasan.berjalan)}' : ''}',
                  style: ZyText.isiTabelRapat.copyWith(color: ZyColors.dim),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (menunggu != null)
            KartuMenunggu(permintaan: menunggu)
          else ...[
            Align(
              alignment: Alignment.centerLeft,
              child: _Tautan(
                label: _lihatKalimat
                    ? 'Sembunyikan kalimat permintaan'
                    : 'Lihat kalimat permintaan',
                onTap: () => setState(() => _lihatKalimat = !_lihatKalimat),
              ),
            ),
            if (_lihatKalimat) ...[
              const SizedBox(height: 4),
              Text(
                tanggal == null
                    ? 'Kalimat permintaan: -'
                    : bangunKalimatPermintaan(kode, tanggal),
                style: ZyText.catatan,
              ),
            ],
          ],
          const SizedBox(height: 8),
          CatatanAnalisaB(kode: kode),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              // Konfirmasi dan kemajuan analisa tampil di halaman Analisa
              // swing, jadi halaman itu yang dibuka (USULAN).
              TombolAnalisaClaude(
                kode: kode,
                setelahAjukan: () => context.go(rutSwing),
              ),
              TombolSalinSwing(
                kode: kode,
                label: 'Salin permintaan',
                varian: ZyButtonVarian.sekunder,
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(keteranganTombolSalin, style: ZyText.catatan),
        ],
      ),
    );
  }
}

/// Arah dan hasil, empat level, keyakinan, dan R:R satu analisa.
class _Ringkas extends ConsumerWidget {
  const _Ringkas({required this.analisa});

  final SwingAnalisa analisa;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = levelEfektif(ref.watch(levelDisesuaikanProvider), analisa);
    final berubah = disesuaikan(analisa.saran, level);
    final arah = analisa.arah;
    final k = analisa.keyakinan;
    final adaKeyakinan = k != null && k >= 1 && k <= jumlahTingkatKeyakinan;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            // Arah null tampil "ARAH: -" (aturan d).
            Text(
              arah == null ? 'ARAH: -' : '${arah.simbol} ${arah.label}',
              style: ZyText.judulPanel.copyWith(
                fontSize: 16,
                color: arah == null ? ZyColors.mute : warnaArah(arah),
              ),
            ),
            TagHasilSwing(analisa.hasil),
            if (berubah) const TagDisesuaikan(),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: const BoxDecoration(
            border: Border.symmetric(
              horizontal: BorderSide(color: ZyColors.line),
            ),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Level(
                  'Zona entry',
                  level == null
                      ? teksKosong
                      : '${teksLevel(level.zonaBawah)}–'
                            '${teksLevel(level.zonaAtas)}',
                  ZyColors.accent,
                  lebar: 3,
                  awal: true,
                ),
                _Level('Stop loss', teksLevel(level?.sl), ZyColors.tagNegFg),
                _Level('TP 1', teksLevel(level?.tp1), ZyColors.up),
                _Level('TP 2', teksLevel(level?.tp2), ZyColors.up),
              ],
            ),
          ),
        ),
        _Baris(
          label: 'Keyakinan',
          isi: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 1; i <= jumlahTingkatKeyakinan; i++) ...[
                if (i > 1) const SizedBox(width: 3),
                Container(
                  width: 20,
                  height: 5,
                  color: adaKeyakinan && i <= k
                      ? ZyColors.accent
                      : ZyColors.lineControl,
                ),
              ],
              const SizedBox(width: 10),
              Text(
                adaKeyakinan
                    ? '${labelKeyakinan(k)} · $k/$jumlahTingkatKeyakinan'
                    : teksKosong,
                style: ZyText.isiTabel,
              ),
            ],
          ),
        ),
        _Baris(
          label: 'R : R (TP1 / TP2)',
          isi: Text(
            level == null ? teksKosong : teksRR(level.rr),
            style: ZyText.isiTabelAngka,
          ),
        ),
      ],
    );
  }
}

class _Level extends StatelessWidget {
  const _Level(
    this.label,
    this.nilai,
    this.warna, {
    this.lebar = 2,
    this.awal = false,
  });

  final String label;
  final String nilai;
  final Color warna;
  final int lebar;
  final bool awal;

  @override
  Widget build(BuildContext context) => Expanded(
    flex: lebar,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        border: awal
            ? null
            : const Border(left: BorderSide(color: ZyColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: ZyText.catatan),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              nilai,
              style: ZyText.isiTabelAngka.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: nilai == teksKosong ? ZyColors.mute : warna,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Baris extends StatelessWidget {
  const _Baris({required this.label, required this.isi});

  final String label;
  final Widget isi;

  @override
  Widget build(BuildContext context) => Container(
    height: 31,
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
    ),
    child: Row(
      children: [
        Text(label, style: ZyText.isiTabel.copyWith(color: ZyColors.dim)),
        const SizedBox(width: 8),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: FittedBox(fit: BoxFit.scaleDown, child: isi),
          ),
        ),
      ],
    ),
  );
}
