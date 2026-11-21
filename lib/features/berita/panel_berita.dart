import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../data/models/news_item.dart';
import '../../data/repositories/providers.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_focusable.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../shell/rute.dart';
import '../shell/saham_terpilih.dart';
import 'data_berita.dart';
import 'logika_berita.dart';
import 'tanda_sentimen.dart';

/// Pesan panel bila pengambilan berita dimatikan.
const String pesanBeritaDimatikan =
    'Pengambilan berita dimatikan. Data dikosongkan 18 Nov 2026; tidak ada '
    'angka pengisi.';

/// Pesan panel bila tidak ada berita yang menyebut [kode] dalam 7 hari bursa.
String pesanBeritaKosong(String kode) =>
    'Tidak ada berita yang menyebut ${labelKode(kode)} dalam 7 hari bursa '
    'terakhir. Kosong berarti tidak ada yang terambil, bukan berarti tidak ada '
    'kabar.';

/// Tag "JUDUL CONTOH": hanya di mode sample.
class TagJudulContoh extends ConsumerWidget {
  /// Membuat tag.
  const TagJudulContoh({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(appConfigProvider).mode == ModeData.sample
          ? const ZyTag(ZyTagVarian.info, label: 'JUDUL CONTOH')
          : const SizedBox.shrink();
}

/// Panel Berita di Utama dan Detail: 5 berita terbaru untuk saham terpilih
/// dalam 7 hari bursa terakhir, dengan tautan "Lihat semua →" ke
/// `/berita?saham=KODE`. Punya tampilan untuk kelima status.
class PanelBerita extends ConsumerWidget {
  /// Membuat panel.
  const PanelBerita({super.key});

  /// Jumlah berita yang ditampilkan.
  static const int jumlah = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = ref.watch(sahamTerpilihProvider);
    final status = ref.watch(statusBeritaProvider);
    final berita = ref.watch(beritaSemuaProvider);
    final acuan = ref.watch(tanggalAcuanBeritaProvider);
    return ZyPanel(
      judul: 'Berita · ${labelKode(kode)}',
      aksi: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const TagJudulContoh(),
          if (status.value != null) ...[
            const SizedBox(width: 4),
            ZyStatusTag(status.value!),
          ],
        ],
      ),
      child: switch ((status, berita)) {
        (AsyncError(), _) || (_, AsyncError()) => const ZyEmptyState(
            judul: 'Berita belum bisa dimuat',
            penjelasan: 'Terjadi galat saat membaca berita. Panel lain tidak '
                'terpengaruh.',
            status: FreshnessStatus.kosong,
          ),
        (AsyncData(value: final s), AsyncData(value: final semua)) =>
          _Isi(status: s, kode: kode, semua: semua, acuan: acuan),
        _ => const Padding(
            padding: EdgeInsets.all(8),
            child: Text('Memuat berita…', style: ZyText.catatan),
          ),
      },
    );
  }
}

class _Isi extends StatelessWidget {
  const _Isi({
    required this.status,
    required this.kode,
    required this.semua,
    required this.acuan,
  });

  final FreshnessStatus status;
  final String kode;
  final List<NewsItem> semua;
  final DateTime acuan;

  @override
  Widget build(BuildContext context) {
    return switch (status) {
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
      // segar, sebagian, dan basi sama-sama menampilkan baris; basi diredupkan
      // (bukan disembunyikan) dan tag di header menyebut statusnya.
      FreshnessStatus.segar ||
      FreshnessStatus.sebagian ||
      FreshnessStatus.basi =>
        Opacity(
          opacity: status == FreshnessStatus.basi ? 0.6 : 1,
          child: _Daftar(kode: kode, semua: semua, acuan: acuan),
        ),
    };
  }
}

class _Daftar extends StatelessWidget {
  const _Daftar({required this.kode, required this.semua, required this.acuan});

  final String kode;
  final List<NewsItem> semua;
  final DateTime acuan;

  @override
  Widget build(BuildContext context) {
    final tampil = beritaPanel(semua, kode, acuan: acuan, batas: PanelBerita.jumlah);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (tampil.isEmpty)
          ZyEmptyState(
            judul: 'Tidak ada berita ${labelKode(kode)}',
            penjelasan: pesanBeritaKosong(kode),
            status: FreshnessStatus.kosong,
          )
        else
          for (final b in tampil) _BarisBerita(berita: b, kode: kode),
        Align(
          alignment: Alignment.centerRight,
          child: _LihatSemua(kode: kode),
        ),
      ],
    );
  }
}

class _LihatSemua extends StatelessWidget {
  const _LihatSemua({required this.kode});

  final String kode;

  @override
  Widget build(BuildContext context) => ZyFocusable(
        radius: 3,
        semanticLabel: 'Lihat semua berita ${labelKode(kode)}',
        onTap: () => context
            .go('$rutBerita?saham=${Uri.encodeQueryComponent(kode)}'),
        builder: (context, hover, fokus) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: Text(
            'Lihat semua →',
            style: ZyText.catatan.copyWith(
              color: hover || fokus ? ZyColors.text : ZyColors.accent,
            ),
          ),
        ),
      );
}

/// Satu baris berita di panel. Bisa diklik: membuka halaman Berita dengan
/// berita ini terpilih (pratinjau, tombol buka situs sumber).
class _BarisBerita extends StatelessWidget {
  const _BarisBerita({required this.berita, required this.kode});

  final NewsItem berita;
  final String kode;

  @override
  Widget build(BuildContext context) => ZyFocusable(
        radius: 3,
        semanticLabel: 'Buka berita ${berita.title} di halaman Berita',
        onTap: () => context.go(
          '$rutBerita?saham=${Uri.encodeQueryComponent(kode)}'
          '&id=${Uri.encodeQueryComponent(berita.id)}',
        ),
        builder: (context, hover, fokus) => Container(
        padding: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: hover || fokus ? ZyColors.rowSel : Colors.transparent,
          border: const Border(bottom: BorderSide(color: ZyColors.rowLine)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 78,
              child: Text(formatTerbit(berita.publishedAt),
                  style: ZyText.isiTabelRapat.copyWith(color: ZyColors.dim)),
            ),
            Expanded(
              child: Text(
                berita.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: ZyText.isiTabel,
              ),
            ),
            const SizedBox(width: 6),
            TandaSentimen(labelEfektif(berita)),
          ],
        ),
        ),
      );
}
