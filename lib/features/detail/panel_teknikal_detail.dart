import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/format_tanggal.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/sumber_status.dart';
import '../../core/status/freshness_status.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_text.dart';
import '../shell/saham_terpilih.dart';
import '../utama/chart/tooltip_chart.dart' show teksPerubahan;
import '../utama/data_utama.dart';
import '../utama/teknikal/data_teknikal.dart';
import '../utama/teknikal/format_teknikal.dart';
import '../utama/teknikal/panel_teknikal.dart';
import '../../ui/komponen/zy_change_text.dart';

/// Tinggi panel Teknikal di Detail (kanvas).
const double tinggiPanelTeknikalDetail = 268;

/// Panel Teknikal Detail (10 baris): Tutup vs MA20, MA20 / MA50, RSI 14,
/// MACD / sinyal, Histogram, Bollinger %B, ATR 14, Volume vs rata² 20h,
/// Support 20h, Resist 20h. Memakai [RingkasanTeknikal] yang sama dengan
/// Utama (bar dan fungsi yang sama dengan chart). Status dan keadaan sama
/// dengan panel Utama: kosong, galat, memuat, basi (diredupkan), "-" dengan
/// keterangan "butuh N bar" bila riwayat kurang.
class PanelTeknikalDetail extends ConsumerWidget {
  /// Membuat panel untuk saham terpilih.
  const PanelTeknikalDetail({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = ref.watch(sahamTerpilihProvider);
    final nama = labelKode(kode);
    final hasil = ref.watch(teknikalProvider(kode));
    final baris = ref.watch(kesegaranProvider(kode)).value;
    final status = baris?.statusPanel;

    return ZyPanel(
      judul: 'Teknikal · $nama',
      aksi: status == null || hasil.value == null
          ? null
          : ZyStatusTag(
              status,
              label: labelTagHarga(status, hariTertinggal: baris?.hariBursaTertinggal),
            ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: hasil.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(4),
          child: Text('Menghitung…', style: ZyText.catatan),
        ),
        error: (_, _) => const ZyEmptyState(
          judul: 'Teknikal gagal dihitung',
          penjelasan: 'Harga harian tidak bisa dibaca, jadi indikator tidak '
              'bisa dihitung.',
          tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
        ),
        data: (h) {
          if (h == null) {
            return ZyEmptyState(
              judul: 'Teknikal $nama belum tersedia',
              penjelasan: 'Belum ada bar harga lengkap untuk $nama. Aplikasi '
                  'tidak menebak angka yang belum ada.',
              status: FreshnessStatus.kosong,
            );
          }
          final r = h.ringkasan;
          final baris = <(String, SelTeknikal)>[
            ('Tutup vs MA20', selTutupVsMa20(r)),
            ('MA20 / MA50', selMa20VsMa50(r)),
            ('RSI 14', selRsi(r)),
            ('MACD / sinyal', selMacdSinyal(r)),
            ('Histogram', selHistogram(r)),
            ('Bollinger %B', selPersenB(r)),
            ('ATR 14', selAtr(kode, r)),
            ('Volume vs rata² 20h', selVolume(r)),
            ('Support 20h', selSupport(kode, r)),
            ('Resist 20h', selResist(kode, r)),
          ];
          final isi = Column(
            children: [
              for (final (label, sel) in baris)
                BarisTeknikal(label: label, sel: sel, ringkas: true),
            ],
          );
          final l = h.lonjakan;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              status == FreshnessStatus.basi
                  ? Opacity(opacity: 0.6, child: isi)
                  : isi,
              if (l != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Wrap(
                    spacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const ZyTag(
                        ZyTagVarian.sebagian,
                        label: 'CEK AKSI KORPORASI',
                      ),
                      Text(
                        'Tutup ${teksPerubahan(ZyArah.dari(l.persen), double.parse(l.persen.toStringAsFixed(2)))} '
                        'pada ${formatTanggal(h.tanggalLonjakan)}',
                        style: ZyText.catatan,
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
