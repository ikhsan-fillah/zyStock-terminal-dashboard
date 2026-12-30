import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../core/swing/ringkasan_hasil.dart';
import '../../core/swing/teks_swing.dart';
import '../../data/models/swing_analisa.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_focusable.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../../bersama/saham_terpilih.dart';
import 'data_swing.dart';
import 'donat_hasil.dart';
import 'format_swing.dart';
import 'jurnal/bar_sub_tab_swing.dart';

export '../../core/swing/teks_swing.dart' show pesanMasihBerjalan, pesanNKecil;

/// Catatan definisi hasil. USULAN: belum disetujui Ikhsan (Q6).
const String catatanDefinisiHasil =
    'Definisi USULAN, belum disetujui (Q6): selesai = kena TP1 atau TP2, kena '
    'SL (cut loss), atau kedaluwarsa 10 hari bursa tanpa menyentuh level '
    '(sideways).';

/// Panel "Hasil analisa selesai": donat, legenda, n, dan peringatan.
class PanelDonatHasil extends ConsumerWidget {
  /// Membuat panel.
  const PanelDonatHasil({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ringkasan = ref.watch(ringkasanHasilProvider);
    return ZyPanel(
      tinggiJudul: ZyPanel.tinggiJudulLaman,
      judul: 'Hasil analisa selesai',
      aksi: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ZyTag(ZyTagVarian.info, label: 'USULAN'),
          const SizedBox(width: 8),
          ZyFocusable(
            radius: 3,
            semanticLabel: 'Buka jurnal dan evaluasi',
            onTap: () => ref
                .read(mintaSubTabSwingProvider.notifier)
                .minta(SubTabSwing.jurnal),
            builder: (context, hover, _) => Text(
              'Buka jurnal',
              style: ZyText.isiTabel.copyWith(
                fontSize: 12.5,
                color: ZyColors.accent,
                decoration: hover ? TextDecoration.underline : null,
              ),
            ),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(14, 14, 13, 0),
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

/// Isi panel donat (kanvas 07): donat di kiri dan empat baris hasil di
/// kanannya, lalu keterangan. Tanpa analisa selesai donat menampilkan "-" dan
/// ada status kosong. Peringatan amber hanya muncul bila n kecil (ambang
/// USULAN); angka n ada di tengah donat.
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
            DonatHasil(ringkasan: r, ukuran: 104),
            const SizedBox(width: 20),
            Expanded(child: LegendaDonat(ringkasan: r)),
          ],
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(0, 14, 0, 12),
          child: Text(
            'Terlewat dan batal tidak dihitung karena tidak pernah masuk '
            'posisi.',
            style: ZyText.catatan,
          ),
        ),
        if (r.total == 0)
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: ZyEmptyState(
              judul: 'Belum ada analisa swing',
              penjelasan:
                  'Belum ada hasil yang bisa dihitung. Donat terisi '
                  'setelah ada analisa yang selesai.',
              status: FreshnessStatus.kosong,
            ),
          )
        else if (r.selesai > 0 && r.nKecil)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _KotakNKecil(n: r.selesai),
          ),
      ],
    );
  }
}

/// Kotak amber bila n analisa selesai di bawah ambang (USULAN).
class _KotakNKecil extends StatelessWidget {
  const _KotakNKecil({required this.n});

  final int n;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: pesanNKecil(n),
      excludeSemantics: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: ZyColors.warnBoxBg,
          border: Border.all(color: ZyColors.warnBoxLine),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Text(
          pesanNKecil(n),
          style: ZyText.isiTabelRapat.copyWith(
            color: ZyColors.warnBoxText,
            fontSize: 11,
            height: 1.5,
          ),
        ),
      ),
    );
  }
}

/// Panel "Riwayat" (kanvas 07): satu baris per analisa (tanggal, kode, arah,
/// status) yang bisa digulir, dan kalimat penutup di bawahnya. Kolom status
/// memakai tag yang sama dengan daftar saham; `swing_analisa.hasil` tidak
/// ditampilkan di sini (donat tetap hanya menghitung hasil selesai).
class PanelRiwayatSwing extends ConsumerWidget {
  /// Membuat panel.
  const PanelRiwayatSwing({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final semua = ref.watch(swingSemuaProvider);
    final jumlah = semua.value?.length;
    return ZyPanel(
      tinggiJudul: ZyPanel.tinggiJudulLaman,
      judul: 'Riwayat',
      judulKustom: Row(
        children: [
          const Text('Riwayat', style: ZyText.judulPanel),
          const SizedBox(width: 8),
          Text(
            jumlah == null ? teksKosong : '${formatInt(jumlah)} analisa',
            style: ZyText.catatan.copyWith(fontSize: 11.5),
          ),
        ],
      ),
      padding: EdgeInsets.zero,
      isiPenuh: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: semua.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('Memuat…', style: ZyText.catatan),
                ),
                error: (_, _) => const Padding(
                  padding: EdgeInsets.all(8),
                  child: ZyEmptyState(
                    judul: 'Riwayat gagal dibaca',
                    penjelasan:
                        'Riwayat analisa swing tidak bisa dibaca saat ini.',
                    status: FreshnessStatus.kosong,
                    tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
                  ),
                ),
                data: (daftar) => daftar.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(8),
                        child: ZyEmptyState(
                          judul: 'Belum ada riwayat',
                          penjelasan: 'Belum ada analisa swing yang tercatat.',
                          status: FreshnessStatus.kosong,
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final a in daftar) _BarisRiwayat(analisa: a),
                        ],
                      ),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: ZyColors.line)),
            ),
            child: Text(
              'Skenario untuk belajar, bukan saran investasi.',
              style: ZyText.catatan.copyWith(fontSize: 11.5),
            ),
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
    final lihat = ref.watch(statusAnalisaSwingProvider(analisa.id));
    final arah = analisa.arah;
    final teksArah = arah == null
        ? teksKosong
        : '${arah.simbol} ${arah.label.toLowerCase()}';
    final warnaTeksArah = arah == null ? ZyColors.mute : warnaArah(arah);
    return ZyFocusable(
      selected: terpilih,
      radius: 0,
      semanticLabel:
          'Riwayat ${analisa.ticker} ${formatTanggal(analisa.tanggal)}, '
          'arah ${arah?.label ?? 'tidak ada'}, '
          '${TagStatusSwing.ringkas(lihat, levelBatal: analisa.levelBatal)}',
      onTap: () =>
          ref.read(sahamTerpilihProvider.notifier).pilih(analisa.ticker),
      builder: (context, hover, fokus) => Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: terpilih
              ? ZyColors.rowSel
              : (hover ? ZyColors.bg1 : Colors.transparent),
          border: const Border(bottom: BorderSide(color: ZyColors.rowLine)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 50,
              child: Text(
                tanggalPendek(analisa.tanggal),
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.clip,
                style: ZyText.isiTabelAngka.copyWith(color: ZyColors.dim),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 46,
              child: Text(
                labelKode(analisa.ticker),
                style: ZyText.isiTabelAngka.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                teksArah,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.clip,
                style: ZyText.isiTabel.copyWith(color: warnaTeksArah),
              ),
            ),
            const SizedBox(width: 8),
            TagStatusSwing(lihat, levelBatal: analisa.levelBatal),
          ],
        ),
      ),
    );
  }
}
