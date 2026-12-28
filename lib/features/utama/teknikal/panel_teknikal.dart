import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/format_angka.dart';
import '../../../core/format/format_tanggal.dart';
import '../../../core/idx/kode_saham.dart';
import '../../../core/status/sumber_status.dart';
import '../../../core/status/freshness_status.dart';
import '../../../ui/komponen/zy_change_text.dart';
import '../../../ui/komponen/zy_empty_state.dart';
import '../../../ui/komponen/zy_panel.dart';
import '../../../ui/komponen/zy_status_tag.dart';
import '../../../ui/komponen/zy_tag.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../../../bersama/saham_terpilih.dart';
import '../chart/tooltip_chart.dart' show teksPerubahan;
import '../data_utama.dart';
import 'data_teknikal.dart';
import 'format_teknikal.dart';

/// Panel Ringkasan teknikal (Utama, 7 baris): Tutup vs MA20, MA20 vs MA50,
/// RSI 14, MACD histogram, ATR 14, Volume vs rata² 20h, Support / Resist 20h.
/// Dihitung di aplikasi dari harga harian, memakai bar dan fungsi yang sama
/// dengan chart.
///
/// Status (aturan e): segar = tanpa penanda tambahan selain tag; sebagian =
/// tag amber; basi = tag merah muda dan isi diredupkan; kosong (tidak ada
/// bar) = kotak status kosong; dimatikan = tag. Nilai yang belum cukup bar
/// ditulis "-" dengan keterangan butuh berapa bar.
class PanelTeknikal extends ConsumerWidget {
  /// Membuat panel untuk saham terpilih.
  const PanelTeknikal({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = ref.watch(sahamTerpilihProvider);
    final nama = labelKode(kode);
    final hasil = ref.watch(teknikalProvider(kode));
    final baris = ref.watch(kesegaranProvider(kode)).value;
    final status = baris?.statusPanel;

    return ZyPanel(
      judul: 'Ringkasan teknikal · $nama',
      aksi: status == null || hasil.value == null
          ? null
          : ZyStatusTag(
              status,
              label: labelTagHarga(status, hariTertinggal: baris?.hariBursaTertinggal),
            ),
      child: hasil.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(4),
          child: Text('Menghitung…', style: ZyText.catatan),
        ),
        error: (_, _) => const ZyEmptyState(
          judul: 'Ringkasan teknikal gagal dihitung',
          penjelasan: 'Harga harian tidak bisa dibaca, jadi indikator tidak '
              'bisa dihitung.',
          tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
        ),
        data: (h) => h == null
            ? ZyEmptyState(
                judul: 'Ringkasan teknikal $nama belum tersedia',
                penjelasan: 'Belum ada bar harga lengkap untuk $nama. '
                    'Aplikasi tidak menebak angka yang belum ada.',
                status: FreshnessStatus.kosong,
              )
            : _IsiTeknikal(kode: kode, hasil: h, status: status),
      ),
    );
  }
}

class _IsiTeknikal extends StatelessWidget {
  const _IsiTeknikal({
    required this.kode,
    required this.hasil,
    required this.status,
  });

  final String kode;
  final HasilTeknikal hasil;
  final FreshnessStatus? status;

  @override
  Widget build(BuildContext context) {
    final r = hasil.ringkasan;
    final baris = <(String, SelTeknikal)>[
      ('Tutup vs MA20', selTutupVsMa20(r)),
      ('MA20 vs MA50', selMa20VsMa50(r)),
      ('RSI 14', selRsi(r)),
      ('MACD histogram', selMacd(r)),
      ('ATR 14', selAtr(kode, r)),
      ('Volume vs rata² 20h', selVolume(r)),
      ('Support / Resist 20h', selSupportResist(kode, r)),
    ];

    // Basi: isi diredupkan, bukan disembunyikan (Lampiran C.5).
    final isi = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (label, sel) in baris) BarisTeknikal(label: label, sel: sel),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        status == FreshnessStatus.basi ? Opacity(opacity: 0.6, child: isi) : isi,
        const SizedBox(height: 6),
        if (hasil.lonjakan != null) _CatatanAksiKorporasi(hasil: hasil),
        Text(
          'Dihitung di aplikasi dari ${formatInt(r.jumlahBar)} bar harga harian · EOD',
          style: ZyText.catatan,
        ),
      ],
    );
  }
}

/// Satu baris panel: label dengan kata penjelas di kiri, nilai mono di kanan.
class BarisTeknikal extends StatelessWidget {
  /// Membuat baris untuk [label] dan [sel].
  const BarisTeknikal({
    required this.label,
    required this.sel,
    this.ringkas = false,
    this.tinggi = 22,
    super.key,
  });

  /// Tinggi baris bila [ringkas].
  final double tinggi;

  /// Nama indikator.
  final String label;

  /// Nilai siap tampil.
  final SelTeknikal sel;

  /// Satu baris (label, kata, nilai berdampingan) untuk panel Detail yang
  /// padat; kata penjelas tetap ada, di sebelah nilai.
  final bool ringkas;

  @override
  Widget build(BuildContext context) {
    final kata = sel.kata;
    if (ringkas) {
      return _BarisRingkas(label: label, sel: sel, tinggi: tinggi);
    }
    return Semantics(
      container: true,
      label: '$label: ${sel.kosong ? 'tidak ada data' : sel.teks}'
          '${kata == null ? '' : ', $kata'}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 3),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ZyText.isiTabel.copyWith(color: ZyColors.dim),
                  ),
                  if (kata != null)
                    Text(
                      kata,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ZyText.catatan,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              sel.teks,
              maxLines: 1,
              softWrap: false,
              style: ZyText.isiTabelAngka.copyWith(color: sel.warna),
            ),
          ],
        ),
      ),
    );
  }
}

class _CatatanAksiKorporasi extends StatelessWidget {
  const _CatatanAksiKorporasi({required this.hasil});

  final HasilTeknikal hasil;

  @override
  Widget build(BuildContext context) {
    final l = hasil.lonjakan!;
    final arah = ZyArah.dari(l.persen);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const ZyTag(ZyTagVarian.sebagian, label: 'CEK AKSI KORPORASI'),
          Text(
            'Tutup ${teksPerubahan(arah, double.parse(l.persen.toStringAsFixed(2)))} '
            'pada ${formatTanggal(hasil.tanggalLonjakan)} (lebih dari 40% dalam '
            'sehari). Harga tidak disesuaikan; MA dan RSI di sekitar tanggal itu '
            'bisa menyesatkan.',
            style: ZyText.catatan,
          ),
        ],
      ),
    );
  }
}

class _BarisRingkas extends StatelessWidget {
  const _BarisRingkas({
    required this.label,
    required this.sel,
    required this.tinggi,
  });

  final String label;
  final SelTeknikal sel;
  final double tinggi;

  @override
  Widget build(BuildContext context) {
    final kata = sel.kata;
    return Semantics(
      container: true,
      label: '$label: ${sel.kosong ? 'tidak ada data' : sel.teks}'
          '${kata == null ? '' : ', $kata'}',
      excludeSemantics: true,
      child: Container(
        height: tinggi,
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 5,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ZyText.isiTabel.copyWith(color: ZyColors.dim),
              ),
            ),
            if (kata != null)
              Expanded(
                flex: 5,
                child: Text(
                  kata,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: ZyText.catatan,
                ),
              ),
            const SizedBox(width: 8),
            Text(
              sel.teks,
              maxLines: 1,
              softWrap: false,
              style: ZyText.isiTabelAngka.copyWith(color: sel.warna),
            ),
          ],
        ),
      ),
    );
  }
}
