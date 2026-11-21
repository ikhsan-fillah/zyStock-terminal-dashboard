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
import '../../ui/komponen/zy_honest_warning.dart';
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
        const SizedBox(height: 8),
        Text(
          r.selesai == 0 ? 'n = -' : 'n = ${formatInt(r.selesai)}',
          style: ZyText.angkaKunci,
        ),
        if (r.berjalan > 0) ...[
          const SizedBox(height: 2),
          Text(pesanMasihBerjalan(r.berjalan), style: ZyText.catatan),
        ],
        if (r.total == 0) ...[
          const SizedBox(height: 8),
          const ZyEmptyState(
            judul: 'Belum ada analisa swing',
            penjelasan: 'Belum ada hasil yang bisa dihitung. Donat terisi '
                'setelah ada analisa yang selesai.',
            status: FreshnessStatus.kosong,
          ),
        ] else if (r.selesai > 0 && r.nKecil) ...[
          const SizedBox(height: 8),
          ZyHonestWarning(pesan: pesanNKecil(r.selesai)),
        ],
        const SizedBox(height: 8),
        const Text(catatanDefinisiHasil, style: ZyText.catatan),
      ],
    );
  }
}

/// Panel "Riwayat": tabel Tanggal, Kode, Bias, Hasil yang bisa digulir.
class PanelRiwayatSwing extends ConsumerWidget {
  /// Membuat panel.
  const PanelRiwayatSwing({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final semua = ref.watch(swingSemuaProvider);
    return ZyPanel(
      judul: 'Riwayat',
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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

const List<(String, int)> _kolomRiwayat = [
  ('Tanggal', 12),
  ('Kode', 8),
  ('Bias', 13),
  ('Hasil', 15),
];

class _HeaderRiwayat extends StatelessWidget {
  const _HeaderRiwayat();

  @override
  Widget build(BuildContext context) => Container(
        height: 22,
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: ZyColors.line)),
        ),
        child: Row(
          children: [
            for (final (nama, bobot) in _kolomRiwayat)
              Expanded(flex: bobot, child: Text(nama, style: ZyText.catatan)),
          ],
        ),
      );
}

class _BarisRiwayat extends ConsumerWidget {
  const _BarisRiwayat({required this.analisa});

  final SwingAnalisa analisa;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final terpilih = ref.watch(sahamTerpilihProvider) == analisa.ticker;
    final teksHasil = teksHasilPendek(analisa.hasil);
    return ZyFocusable(
      selected: terpilih,
      radius: 3,
      semanticLabel: 'Riwayat ${analisa.ticker} ${formatTanggal(analisa.tanggal)}, '
          'bias ${analisa.bias?.label ?? 'tidak ada'}, hasil $teksHasil',
      onTap: () => ref.read(sahamTerpilihProvider.notifier).pilih(analisa.ticker),
      builder: (context, hover, fokus) => Container(
        height: 24,
        decoration: BoxDecoration(
          color: terpilih
              ? ZyColors.rowSel
              : (hover ? ZyColors.panel : Colors.transparent),
          border: const Border(bottom: BorderSide(color: ZyColors.rowLine)),
        ),
        child: Row(
          children: [
            Expanded(
              flex: _kolomRiwayat[0].$2,
              child: Text(
                formatTanggal(analisa.tanggal),
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.clip,
                style: ZyText.isiTabelAngka.copyWith(fontSize: 11.5),
              ),
            ),
            Expanded(
              flex: _kolomRiwayat[1].$2,
              child: Text(
                labelKode(analisa.ticker),
                style: ZyText.isiTabelAngka.copyWith(
                  fontWeight: terpilih ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            Expanded(
              flex: _kolomRiwayat[2].$2,
              child: Text(
                teksBiasPendek(analisa.bias),
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.clip,
                style: ZyText.isiTabelRapat,
              ),
            ),
            Expanded(
              flex: _kolomRiwayat[3].$2,
              child: Text(
                teksHasil,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.clip,
                style: ZyText.isiTabelRapat.copyWith(
                  color: warnaHasil(analisa.hasil),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
