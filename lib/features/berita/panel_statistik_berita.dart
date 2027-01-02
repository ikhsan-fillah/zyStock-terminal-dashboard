import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  )
  isi;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(statusBeritaProvider);
    final berita = ref.watch(beritaSemuaProvider);
    final acuan = ref.watch(tanggalAcuanBeritaProvider);
    // Nilai lama tetap tampil selama dibaca ulang (pembaruan otomatis), jadi
    // panel tidak berkedip menjadi "Memuat".
    final s = status.value;
    final semua = berita.value;
    if (s == null || semua == null) {
      if (status.hasError || berita.hasError) {
        return const ZyEmptyState(
          judul: 'Berita belum bisa dimuat',
          penjelasan: 'Terjadi galat saat membaca berita.',
          status: FreshnessStatus.kosong,
        );
      }
      return const Padding(
        padding: EdgeInsets.all(8),
        child: Text('Memuat berita…', style: ZyText.catatan),
      );
    }
    return switch (s) {
      FreshnessStatus.dimatikan => const ZyEmptyState(
        judul: 'Pengambilan berita dimatikan',
        penjelasan: pesanBeritaDimatikan,
        status: FreshnessStatus.dimatikan,
      ),
      FreshnessStatus.kosong => const ZyEmptyState(
        judul: 'Belum ada berita',
        penjelasan:
            'Tabel berita kosong. Kosong berarti tidak ada yang '
            'terambil, bukan berarti tidak ada kabar.',
        status: FreshnessStatus.kosong,
      ),
      FreshnessStatus.segar ||
      FreshnessStatus.sebagian ||
      FreshnessStatus.basi => Opacity(
        opacity: s == FreshnessStatus.basi ? 0.6 : 1,
        child: isi(context, semua, acuan),
      ),
    };
  }
}

/// Panel "Sentimen 5 hari · IHSG & watchlist" (kanvas Berita): satu baris per
/// IHSG dan saham ber-broker, berisi bar bertumpuk dan hitungan per label.
/// Jumlah berita, bukan skor. Tag SEDIKIT bila n < 5, KOSONG bila 0.
class PanelSentimenBerita extends ConsumerWidget {
  /// Membuat panel.
  const PanelSentimenBerita({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daftar = ref.watch(watchlistProvider).value;
    final kode = <String>[
      kodeIhsgYahoo,
      if (daftar != null)
        for (final w in daftar)
          if (!isIndeks(w.ticker) &&
              w.isActive != false &&
              w.brokerCollect == true)
            w.ticker,
    ];
    return ZyPanel(
      tinggiJudul: ZyPanel.tinggiJudulLaman,
      judul: 'Sentimen 5 hari, IHSG dan saham broker',
      aksi: Text(
        'jumlah berita, bukan skor',
        style: ZyText.catatan.copyWith(fontSize: 12.5),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
      child: PenjagaStatusBerita(
        isi: (context, semua, acuan) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final k in kode)
              _BarisSentimenSaham(
                kode: k,
                ringkasan: hitungSentimen(
                  saringBerita(
                    [
                      for (final b in semua)
                        if (b.menyebut(k)) b,
                    ],
                    const FilterBerita(),
                    acuan: acuan,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BarisSentimenSaham extends StatelessWidget {
  const _BarisSentimenSaham({required this.kode, required this.ringkasan});

  final String kode;
  final RingkasanSentimen ringkasan;

  @override
  Widget build(BuildContext context) {
    final r = ringkasan;
    final ada = !r.kosong;
    String angka(int n) => ada ? '$n' : teksKosong;
    Widget segmen(int n, Color warna) => n == 0
        ? const SizedBox.shrink()
        : Expanded(
            flex: n,
            child: Container(height: 10, color: warna),
          );
    return Semantics(
      container: true,
      label:
          '${labelKode(kode)}: ${r.positif} positif, ${r.negatif} negatif, '
          '${r.netral} netral, ${r.belumDinilai} belum dinilai',
      excludeSemantics: true,
      child: Container(
        height: 47,
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 48,
              child: Text(
                labelKode(kode),
                style: ZyText.isiTabelAngka.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(1),
                    child: Container(
                      height: 10,
                      color: ZyColors.tagInfoBg,
                      child: Row(
                        children: [
                          segmen(r.positif, ZyColors.up),
                          segmen(r.negatif, ZyColors.down),
                          segmen(r.netral, ZyColors.beritaNetral),
                          segmen(r.belumDinilai, ZyColors.lineControl),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '▲ ${angka(r.positif)} · ▼ ${angka(r.negatif)} · '
                    '◆ ${angka(r.netral)} · ? ${angka(r.belumDinilai)}',
                    style: ZyText.isiTabelAngka.copyWith(
                      fontSize: 11,
                      color: ZyColors.dim,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 150,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'n = ${ada ? r.total : teksKosong}',
                    style: ZyText.isiTabelAngka.copyWith(
                      fontSize: 11,
                      color: ZyColors.dim,
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (r.kosong)
                    const ZyTag(ZyTagVarian.kosong)
                  else if (r.sedikit)
                    const ZyTag(ZyTagVarian.sebagian, label: 'SEDIKIT')
                  else
                    const ZyTag(ZyTagVarian.segar, label: 'CUKUP'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Panel "Berita per hari · 5 hari bursa" (kanvas Berita): batang per hari
/// bursa menurut saham dan sumber yang dipilih di filter; hari terbaru
/// berwarna aksen. Hari tanpa berita ditulis "-" (aturan d), bukan 0.
class PanelBeritaPerHari extends ConsumerWidget {
  /// Membuat panel. [filter] menentukan saham dan sumber yang dihitung.
  const PanelBeritaPerHari({this.filter = const FilterBerita(), super.key});

  /// Filter halaman; hanya saham dan sumber yang dipakai.
  final FilterBerita filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final semua = ref.watch(beritaSemuaProvider).value;
    final acuan = ref.watch(tanggalAcuanBeritaProvider);
    final hari = semua == null
        ? null
        : beritaPerHari(
            saringBerita(
              semua,
              FilterBerita(
                saham: filter.saham,
                sumber: filter.sumber,
                periode: PeriodeBerita.h5,
              ),
              acuan: acuan,
            ),
            acuan,
          );
    // Total hanya tampil bila setiap hari dalam 5 hari punya angka. Hari yang
    // belum terambil (null) tidak boleh dihitung sebagai 0 (aturan d).
    final totalLengkap = hari != null && hari.every((h) => h.jumlah != null);
    final total = hari == null
        ? 0
        : hari.fold<int>(0, (a, h) => a + (h.jumlah ?? 0));
    return ZyPanel(
      tinggiJudul: ZyPanel.tinggiJudulLaman,
      judul: 'Berita per hari',
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      aksi: hari == null
          ? null
          : Text(
              'total ${totalLengkap ? formatInt(total) : teksKosong} berita',
              style: ZyText.isiTabelAngka.copyWith(
                fontSize: 11,
                color: ZyColors.dim,
              ),
            ),
      judulKustom: Row(
        children: [
          const Text('Berita per hari', style: ZyText.judulPanel),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              switch (filter.saham.jenis) {
                JenisFilterSaham.semua => 'semua saham',
                JenisFilterSaham.ihsg => 'IHSG',
                JenisFilterSaham.kode => filter.saham.kode ?? 'semua saham',
                JenisFilterSaham.kodeLain => 'kode lain',
              },
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ZyText.isiTabelAngka.copyWith(
                fontSize: 11,
                color: ZyColors.accent,
              ),
            ),
          ),
        ],
      ),
      child: PenjagaStatusBerita(
        isi: (context, _, _) {
          var maks = 1;
          for (final h in hari ?? const <HariBerita>[]) {
            if ((h.jumlah ?? 0) > maks) maks = h.jumlah!;
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, h) in (hari ?? const <HariBerita>[]).indexed)
                Expanded(
                  child: _KolomHari(
                    hari: h,
                    maks: maks,
                    terbaru: i == (hari?.length ?? 0) - 1,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _KolomHari extends StatelessWidget {
  const _KolomHari({
    required this.hari,
    required this.maks,
    required this.terbaru,
  });

  final HariBerita hari;
  final int maks;
  final bool terbaru;

  /// Tinggi area batang dan tinggi batang terpanjang.
  static const double _area = 120;
  static const double _terpanjang = 84;

  @override
  Widget build(BuildContext context) {
    final n = hari.jumlah;
    final kecil = ZyText.isiTabelAngka.copyWith(
      fontSize: 10,
      height: 1,
      color: ZyColors.mute,
    );
    return Semantics(
      label:
          '${formatTanggal(hari.tanggal)}: '
          '${n == null ? 'tidak ada berita' : '$n berita'}',
      excludeSemantics: true,
      child: Column(
        children: [
          Container(
            height: _area,
            alignment: Alignment.bottomCenter,
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: ZyColors.lineControl)),
            ),
            child: n == null || n == 0
                ? null
                : Container(
                    width: 20,
                    height: (n / maks * _terpanjang).clamp(2, _terpanjang),
                    color: terbaru ? ZyColors.accent : ZyColors.beritaBatang,
                  ),
          ),
          const SizedBox(height: 6),
          Text(
            n == null ? teksKosong : '$n',
            style: ZyText.isiTabelAngka.copyWith(
              fontSize: 13,
              height: 1,
              fontWeight: FontWeight.w600,
              color: n != null && n > 0 ? ZyColors.text : ZyColors.mute,
            ),
          ),
          const SizedBox(height: 3),
          Text('${hari.tanggal.day}', style: kecil),
          const SizedBox(height: 3),
          Text(
            namaBulanSingkat(hari.tanggal.month),
            style: kecil.copyWith(fontSize: 10),
          ),
        ],
      ),
    );
  }
}

/// Panel "Kualitas & kesegaran": status, waktu pengambilan terakhir, dan
/// seberapa banyak berita yang cocok ke kode saham dan sudah dinilai. Selalu
/// tampil, termasuk saat dimatikan. Hal yang tidak ada di database (duplikat
/// yang dibuang) tidak ditulis sebagai angka.
class PanelKualitasBerita extends ConsumerWidget {
  /// Membuat panel.
  const PanelKualitasBerita({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(statusBeritaProvider);
    final berita = ref.watch(beritaSemuaProvider);
    return ZyPanel(
      tinggiJudul: ZyPanel.tinggiJudulLaman,
      judul: 'Status pengambilan',
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      aksi: status.value == null ? null : ZyStatusTag(status.value!),
      child: switch ((status, berita)) {
        (AsyncData(value: final s), AsyncData(value: final semua)) => _Isi(
          status: s,
          semua: semua,
        ),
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
        penjelasan:
            '$pesanBeritaDimatikan Pipeline berita dikerjakan di '
            'thread lain (Q8).',
        status: FreshnessStatus.dimatikan,
      );
    }
    if (semua.isEmpty) {
      return const ZyEmptyState(
        judul: 'Belum ada berita',
        penjelasan:
            'Tabel berita kosong. Kosong berarti tidak ada yang '
            'terambil, bukan berarti tidak ada kabar.',
        status: FreshnessStatus.kosong,
      );
    }
    final r = hitungSentimen(semua);
    final terakhir = waktuAmbilTerakhir(semua);
    final bersumber = {
      for (final b in semua)
        if (b.source case final src? when src.trim().isNotEmpty) src.trim(),
    };
    final bertag = semua.where((b) => b.kodeSaham != null).length;
    final dinilai = jumlahDinilai(r);
    final diringkas = semua.where((b) => b.ringkasanAi != null).length;
    final segar = status == FreshnessStatus.segar;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ZyKvRow(
          label: 'Pengambilan terakhir',
          tinggi: 24,
          nilai: terakhir == null ? teksKosong : formatTerbit(terakhir),
          warnaNilai: segar ? ZyColors.up : ZyColors.warn,
        ),
        ZyKvRow(
          label: 'Berita dimuat',
          tinggi: 24,
          nilai: formatInt(semua.length),
        ),
        ZyKvRow(
          label: 'Penerbit RSS',
          tinggi: 24,
          nilai: bersumber.isEmpty ? teksKosong : formatInt(bersumber.length),
        ),
        const ZyKvRow(
          label: 'Duplikat dibuang',
          tinggi: 24,
          nilai: teksKosong,
          warnaNilai: ZyColors.mute,
        ),
        ZyKvRow(
          label: 'Cocok ke kode saham',
          tinggi: 24,
          nilai: '${formatInt(bertag)} dari ${formatInt(semua.length)}',
        ),
        ZyKvRow(
          label: 'Sudah dinilai AI',
          tinggi: 24,
          nilai: '${formatInt(dinilai)} dari ${formatInt(semua.length)}',
          warnaNilai: dinilai < semua.length ? ZyColors.warn : ZyColors.up,
        ),
        ZyKvRow(
          label: 'Sudah diringkas AI',
          tinggi: 24,
          nilai: '${formatInt(diringkas)} dari ${formatInt(semua.length)}',
          warnaNilai: diringkas < semua.length ? ZyColors.warn : ZyColors.up,
        ),
      ],
    );
  }
}
