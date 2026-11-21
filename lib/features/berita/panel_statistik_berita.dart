import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/berita/hari_bursa.dart';
import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../data/models/news_item.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_kv_row.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../utama/data_utama.dart';
import 'data_berita.dart';
import 'logika_berita.dart';
import 'panel_berita.dart';
import 'tanda_sentimen.dart';

/// Membangun isi panel menurut status berita. Dimatikan dan kosong memakai
/// kotak penjelasan; segar, sebagian, dan basi memakai [isi] (basi diredupkan,
/// bukan disembunyikan). Galat dan memuat ditangani di sini.
class PenjagaStatusBerita extends ConsumerWidget {
  /// Membuat penjaga status.
  const PenjagaStatusBerita({required this.isi, super.key});

  /// Isi bila ada data. Menerima daftar berita dan tanggal acuan.
  final Widget Function(
    BuildContext context,
    List<NewsItem> semua,
    DateTime acuan,
  ) isi;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(statusBeritaProvider);
    final berita = ref.watch(beritaSemuaProvider);
    final acuan = ref.watch(tanggalAcuanBeritaProvider);
    return switch ((status, berita)) {
      (AsyncError(), _) || (_, AsyncError()) => const ZyEmptyState(
          judul: 'Berita belum bisa dimuat',
          penjelasan: 'Terjadi galat saat membaca berita.',
          status: FreshnessStatus.kosong,
        ),
      (AsyncData(value: final s), AsyncData(value: final semua)) => switch (s) {
          FreshnessStatus.dimatikan => const ZyEmptyState(
              judul: 'Pengambilan berita dimatikan',
              penjelasan: pesanBeritaDimatikan,
              status: FreshnessStatus.dimatikan,
            ),
          FreshnessStatus.kosong => const ZyEmptyState(
              judul: 'Belum ada berita',
              penjelasan: 'Tabel berita kosong. Kosong berarti tidak ada yang '
                  'terambil, bukan berarti tidak ada kabar.',
              status: FreshnessStatus.kosong,
            ),
          FreshnessStatus.segar ||
          FreshnessStatus.sebagian ||
          FreshnessStatus.basi =>
            Opacity(
              opacity: s == FreshnessStatus.basi ? 0.6 : 1,
              child: isi(context, semua, acuan),
            ),
        },
      _ => const Padding(
          padding: EdgeInsets.all(8),
          child: Text('Memuat berita…', style: ZyText.catatan),
        ),
    };
  }
}

/// Panel "Sentimen 7 hari · IHSG & watchlist": jumlah berita per label (bukan
/// skor). Tag SEDIKIT bila n < 5, KOSONG bila 0.
class PanelSentimenBerita extends ConsumerWidget {
  /// Membuat panel.
  const PanelSentimenBerita({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final watch = {
      for (final w in ref.watch(watchlistProvider).value ?? const []) w.ticker,
    };
    return ZyPanel(
      judul: 'Sentimen 7 hari · IHSG & watchlist',
      child: PenjagaStatusBerita(
        isi: (context, semua, acuan) {
          final dalam = saringBerita(
            [
              for (final b in semua)
                if (b.kodeSaham == kodeIhsgYahoo || watch.contains(b.kodeSaham))
                  b,
            ],
            const FilterBerita(),
            acuan: acuan,
          );
          final r = hitungSentimen(dalam);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text('Jumlah berita: ${r.total == 0 ? teksKosong : formatInt(r.total)}',
                      style: ZyText.judulIsi),
                  const SizedBox(width: 8),
                  if (r.kosong)
                    const ZyTag(ZyTagVarian.kosong)
                  else if (r.sedikit)
                    const ZyTag(ZyTagVarian.sebagian, label: 'SEDIKIT'),
                ],
              ),
              const SizedBox(height: 8),
              if (!r.kosong) ...[
                for (final (label, n) in [
                  (SentimenLabel.positif, r.positif),
                  (SentimenLabel.negatif, r.negatif),
                  (SentimenLabel.netral, r.netral),
                  (SentimenLabel.belumDinilai, r.belumDinilai),
                ])
                  _BarisJumlah(label: label, jumlah: n, total: r.total),
              ],
              const SizedBox(height: 6),
              const Text(
                'Jumlah berita, bukan skor. Berita belum dinilai tidak '
                'dihitung sebagai netral.',
                style: ZyText.catatan,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BarisJumlah extends StatelessWidget {
  const _BarisJumlah({
    required this.label,
    required this.jumlah,
    required this.total,
  });

  final SentimenLabel label;
  final int jumlah;
  final int total;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            SizedBox(width: 120, child: Align(
              alignment: Alignment.centerLeft,
              child: TandaSentimen(label),
            )),
            Expanded(
              child: LayoutBuilder(
                builder: (context, batas) => Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    height: 8,
                    width: batas.maxWidth * jumlah / total,
                    color: label == SentimenLabel.belumDinilai
                        ? ZyColors.lineControl
                        : ZyColors.accent,
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 32,
              child: Text(formatInt(jumlah),
                  textAlign: TextAlign.right, style: ZyText.isiTabelAngka),
            ),
          ],
        ),
      );
}

/// Panel "Berita per hari · 14 hari bursa". Hari yang pengambilannya tercatat
/// berhasil tanpa berita ditulis "0"; hari tanpa catatan pengambilan ditulis "-".
class PanelBeritaPerHari extends ConsumerWidget {
  /// Membuat panel.
  const PanelBeritaPerHari({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ZyPanel(
        judul: 'Berita per hari · 14 hari bursa',
        child: PenjagaStatusBerita(
          isi: (context, semua, acuan) {
            final hari = beritaPerHari(
              semua,
              acuan,
              hariTerambil: ref.watch(hariTerambilBeritaProvider).value ?? const {},
            );
            var maks = 1;
            for (final h in hari) {
              if ((h.jumlah ?? 0) > maks) maks = h.jumlah!;
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 150,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final h in hari)
                        Expanded(
                          child: _KolomHari(hari: h, maks: maks),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${formatTanggal(hari.first.tanggal)} sampai '
                  '${formatTanggal(hari.last.tanggal)}. Hari tanpa berita '
                  'kosong ("-"), bukan 0.',
                  style: ZyText.catatan,
                ),
              ],
            );
          },
        ),
      );
}

class _KolomHari extends StatelessWidget {
  const _KolomHari({required this.hari, required this.maks});

  final HariBerita hari;
  final int maks;

  @override
  Widget build(BuildContext context) {
    final n = hari.jumlah;
    return Semantics(
      label: '${formatTanggal(hari.tanggal)}: '
          '${n == null ? 'tidak ada berita' : '$n berita'}',
      excludeSemantics: true,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(n == null ? teksKosong : '$n', style: ZyText.catatan),
          const SizedBox(height: 2),
          if (n != null)
            Container(
              height: 90 * n / maks,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              color: ZyColors.accent,
            )
          else
            const SizedBox(height: 1),
          const SizedBox(height: 3),
          Text('${hari.tanggal.day}', style: ZyText.catatan),
        ],
      ),
    );
  }
}

/// Panel "Kualitas & kesegaran": status, jumlah berita, yang belum dinilai,
/// dan waktu pengambilan terakhir. Selalu tampil, termasuk saat dimatikan.
class PanelKualitasBerita extends ConsumerWidget {
  /// Membuat panel.
  const PanelKualitasBerita({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(statusBeritaProvider);
    final berita = ref.watch(beritaSemuaProvider);
    return ZyPanel(
      judul: 'Kualitas & kesegaran',
      aksi: status.value == null ? null : ZyStatusTag(status.value!),
      child: switch ((status, berita)) {
        (AsyncData(value: final s), AsyncData(value: final semua)) =>
          _Isi(status: s, semua: semua),
        (AsyncError(), _) || (_, AsyncError()) => const ZyEmptyState(
            judul: 'Berita belum bisa dimuat',
            penjelasan: 'Terjadi galat saat membaca berita.',
            status: FreshnessStatus.kosong,
          ),
        _ => const Text('Memuat berita…', style: ZyText.catatan),
      },
    );
  }
}

class _Isi extends StatelessWidget {
  const _Isi({required this.status, required this.semua});

  final FreshnessStatus status;
  final List<NewsItem> semua;

  @override
  Widget build(BuildContext context) {
    if (status == FreshnessStatus.dimatikan) {
      return const ZyEmptyState(
        judul: 'Pengambilan berita dimatikan',
        penjelasan: '$pesanBeritaDimatikan Pipeline berita dikerjakan di '
            'thread lain (Q8).',
        status: FreshnessStatus.dimatikan,
      );
    }
    if (semua.isEmpty) {
      return const ZyEmptyState(
        judul: 'Belum ada berita',
        penjelasan: 'Tabel berita kosong. Kosong berarti tidak ada yang '
            'terambil, bukan berarti tidak ada kabar.',
        status: FreshnessStatus.kosong,
      );
    }
    final r = hitungSentimen(semua);
    final terakhir = waktuAmbilTerakhir(semua);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ZyKvRow(label: 'Berita dimuat', nilai: formatInt(semua.length)),
        ZyKvRow(label: 'Belum dinilai', nilai: formatInt(r.belumDinilai)),
        ZyKvRow(
          label: 'Terakhir diambil',
          nilai: terakhir == null
              ? teksKosong
              : '${formatTanggal(tanggalWib(terakhir))} · ${formatWib(terakhir)}',
        ),
        const SizedBox(height: 6),
        const Text(
          'Berita yang gagal dinilai tetap tampil dengan tag "? belum '
          'dinilai"; tautan sumber selalu bisa dibuka.',
          style: ZyText.catatan,
        ),
      ],
    );
  }
}
