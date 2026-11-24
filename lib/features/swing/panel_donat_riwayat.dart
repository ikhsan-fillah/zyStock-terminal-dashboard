import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../core/swing/ringkasan_hasil.dart';
import '../../data/models/swing_analisa.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_focusable.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../shell/saham_terpilih.dart';
import 'data_swing.dart';
import 'donat_hasil.dart';
import 'format_swing.dart';

/// Catatan definisi hasil. USULAN: belum disetujui Ikhsan (Q6).
const String catatanDefinisiHasil =
    'Definisi USULAN, belum disetujui (Q6): selesai = kena TP1 atau TP2, kena '
    'SL (cut loss), atau kedaluwarsa 10 hari bursa tanpa menyentuh level '
    '(sideways).';

/// Peringatan n kecil. Ambang [ambangNKecilSwing] adalah USULAN.
String pesanNKecil(int n) =>
    'n = $n analisa selesai, di bawah $ambangNKecilSwing (ambang USULAN). '
    'Persentase belum bisa dipercaya.';

/// Teks jumlah analisa yang masih berjalan.
String pesanMasihBerjalan(int n) =>
    '${formatInt(n)} analisa masih berjalan dan belum dihitung';

/// Panel "Hasil analisa selesai": donat, legenda, n, dan peringatan.
class PanelDonatHasil extends ConsumerWidget {
  /// Membuat panel.
  const PanelDonatHasil({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ringkasan = ref.watch(ringkasanHasilProvider);
    return ZyPanel(
      judul: 'Hasil analisa selesai',
      aksi: const ZyTag(ZyTagVarian.info, label: 'USULAN'),
      child: ringkasan.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(8),
          child: Text('Memuat…', style: ZyText.catatan),
        ),
        error: (_, _) => const ZyEmptyState(
          judul: 'Riwayat analisa gagal dibaca',
          penjelasan: 'Donat hasil tidak bisa dihitung saat ini.',
          status: FreshnessStatus.kosong,
          tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
        ),
        data: (r) => IsiDonat(ringkasan: r),
      ),
    );
  }
}

/// Isi panel donat: ring, legenda, "n = N", peringatan, dan catatan. Tanpa
/// analisa sama sekali ring menampilkan "-" dan ada status kosong.
class IsiDonat extends StatelessWidget {
  /// Membuat isi untuk [ringkasan].
  const IsiDonat({required this.ringkasan, super.key});

  /// Ringkasan hasil.
  final RingkasanHasil ringkasan;

  @override
  Widget build(BuildContext context) {
    final r = ringkasan;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            DonatHasil(ringkasan: r),
            const SizedBox(width: 12),
            Expanded(child: LegendaDonat(ringkasan: r)),
          ],
        ),
        const SizedBox(height: 10),
        // Kotak amber "n = N." seperti kanvas; bila n kecil, alasannya
        // ditulis di kotak yang sama (ambang USULAN).
        Semantics(
          container: true,
          label: r.selesai == 0
              ? 'n tidak ada'
              : 'n = ${formatInt(r.selesai)}'
                    '${r.nKecil ? ', di bawah $ambangNKecilSwing' : ''}',
          excludeSemantics: true,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: ZyColors.warnBoxBg,
              border: Border.all(color: ZyColors.warnBoxLine),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: r.selesai == 0
                        ? 'n = -.'
                        : 'n = ${formatInt(r.selesai)}.',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  if (r.selesai > 0 && r.nKecil)
                    const TextSpan(
                      text:
                          ' Di bawah $ambangNKecilSwing (ambang USULAN); '
                          'persentase belum bisa dipercaya.',
                    ),
                ],
              ),
              style: ZyText.isiTabelRapat.copyWith(
                color: ZyColors.warnBoxText,
                fontSize: 11,
                height: 1.5,
              ),
            ),
          ),
        ),
        if (r.berjalan > 0) ...[
          const SizedBox(height: 6),
          Text(pesanMasihBerjalan(r.berjalan), style: ZyText.catatan),
        ],
        if (r.total == 0) ...[
          const SizedBox(height: 8),
          const ZyEmptyState(
            judul: 'Belum ada analisa swing',
            penjelasan:
                'Belum ada hasil yang bisa dihitung. Donat terisi '
                'setelah ada analisa yang selesai.',
            status: FreshnessStatus.kosong,
          ),
        ],
        const SizedBox(height: 6),
        const Text(catatanDefinisiHasil, style: ZyText.catatan),
      ],
    );
  }
}

/// Panel "Riwayat" gaya kanvas: tabel Tanggal, Kode, Bias, Hasil yang bisa
/// digulir; di kanan header jumlah analisa.
class PanelRiwayatSwing extends ConsumerWidget {
  /// Membuat panel.
  const PanelRiwayatSwing({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final semua = ref.watch(swingSemuaProvider);
    final jumlah = semua.value?.length;
    return ZyPanel(
      judul: 'Riwayat',
      judulKustom: Row(
        children: [
          const Text('RIWAYAT', style: ZyText.panelJudul),
          const Spacer(),
          Text(
            jumlah == null
                ? teksKosong
                : '${formatInt(jumlah)} analisa · gulir',
            style: ZyText.catatan.copyWith(color: ZyColors.mute),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: semua.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(8),
          child: Text('Memuat…', style: ZyText.catatan),
        ),
        error: (_, _) => const ZyEmptyState(
          judul: 'Riwayat gagal dibaca',
          penjelasan: 'Riwayat analisa swing tidak bisa dibaca saat ini.',
          status: FreshnessStatus.kosong,
          tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
        ),
        data: (daftar) => daftar.isEmpty
            ? const ZyEmptyState(
                judul: 'Belum ada riwayat',
                penjelasan: 'Belum ada analisa swing yang tercatat.',
                status: FreshnessStatus.kosong,
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _HeaderRiwayat(),
                  for (final a in daftar) _BarisRiwayat(analisa: a),
                ],
              ),
      ),
    );
  }
}

const double _lebarTanggal = 46;
const double _lebarKode = 44;
const double _lebarHasil = 112;

class _HeaderRiwayat extends StatelessWidget {
  const _HeaderRiwayat();

  @override
  Widget build(BuildContext context) {
    final gaya = ZyText.catatan.copyWith(fontSize: 10, letterSpacing: 0.5);
    return SizedBox(
      height: 22,
      child: Row(
        children: [
          SizedBox(
            width: _lebarTanggal,
            child: Text('TANGGAL', style: gaya, maxLines: 1, softWrap: false),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: _lebarKode,
            child: Text('KODE', style: gaya, maxLines: 1, softWrap: false),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text('BIAS', style: gaya)),
          const SizedBox(width: 8),
          SizedBox(
            width: _lebarHasil,
            child: Text('HASIL', style: gaya, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }
}

class _BarisRiwayat extends ConsumerWidget {
  const _BarisRiwayat({required this.analisa});

  final SwingAnalisa analisa;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final terpilih = ref.watch(sahamTerpilihProvider) == analisa.ticker;
    final teksHasil = teksHasilRiwayat(analisa.hasil);
    return ZyFocusable(
      selected: terpilih,
      radius: 3,
      semanticLabel:
          'Riwayat ${analisa.ticker} ${formatTanggal(analisa.tanggal)}, '
          'bias ${analisa.bias?.label ?? 'tidak ada'}, hasil $teksHasil',
      onTap: () =>
          ref.read(sahamTerpilihProvider.notifier).pilih(analisa.ticker),
      builder: (context, hover, fokus) => Container(
        height: 26,
        decoration: BoxDecoration(
          color: terpilih
              ? ZyColors.rowSel
              : (hover ? ZyColors.bg1 : Colors.transparent),
          border: const Border(top: BorderSide(color: ZyColors.rowLine)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: _lebarTanggal,
              child: Text(
                tanggalPendek(analisa.tanggal),
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.clip,
                style: ZyText.isiTabelAngka.copyWith(
                  fontSize: 11.5,
                  color: ZyColors.dim,
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: _lebarKode,
              child: Text(
                labelKode(analisa.ticker),
                style: ZyText.isiTabelAngka.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                teksBiasRiwayat(analisa.bias),
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.clip,
                style: ZyText.isiTabel.copyWith(
                  color: ZyColors.textBright,
                  fontSize: 11.5,
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: _lebarHasil,
              child: Text(
                teksHasil,
                textAlign: TextAlign.right,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.clip,
                style: ZyText.isiTabel.copyWith(
                  color: warnaHasil(analisa.hasil),
                  fontSize: 11.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
