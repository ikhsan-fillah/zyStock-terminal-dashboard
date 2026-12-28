import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/berita/hari_bursa.dart';
import '../../core/format/format_angka.dart';
import '../../core/status/freshness_status.dart';
import '../../data/models/news_item.dart';
import '../../data/models/swing_analisa.dart';
import '../../core/swing/hitung_rr.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/komponen/zy_pas.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../berita/data_berita.dart';
import '../berita/logika_berita.dart';
import '../berita/tanda_sentimen.dart';
import '../utama/data_utama.dart';
import '../utama/ml/data_ml.dart';
import 'data_pasar.dart';
import '../../core/chat/panel_chat.dart';
import '../chat/tampilan/tombol_tanya.dart';

const _galat = ZyEmptyState(
  judul: 'Panel gagal dibaca',
  penjelasan: 'Terjadi galat saat membaca data. Panel lain tidak terpengaruh.',
  tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
);

const _memuat = Text('Memuat…', style: ZyText.catatan);

/// Tinggi daftar Berita pasar di baris C tab IHSG (360 px, dikurangi header
/// panel, baris total, dan padding).
const double tinggiDaftarBerita = 270;

/// Panel Status data hari ini (N10): satu baris per sumber dengan tag status
/// dan keterangan. Keterangan kosong ditulis "-".
class PanelStatusData extends ConsumerWidget {
  /// Membuat panel.
  const PanelStatusData({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(statusDataIhsgProvider);
    return ZyPanel(
      tinggiJudul: ZyPanel.tinggiJudulIhsg,
      judul: 'Status data hari ini',
      aksi: const AksiDenganTanya(PanelChat.statusData),
      child: data.when(
        loading: () => _memuat,
        error: (_, _) => _galat,
        data: (baris) => Column(
          children: [
            for (final b in baris)
              Semantics(
                container: true,
                label:
                    '${b.sumber}: ${b.status.status.label}, '
                    '${b.status.keterangan}',
                excludeSemantics: true,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(b.sumber, style: ZyText.isiTabel),
                            Text(b.status.keterangan, style: ZyText.catatan),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      SizedBox(
                        width: 96,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: ZyStatusTag(b.status.status),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Label asal berita pasar: "IHSG" bila berlabel indeks, selain itu "UMUM".
String labelBeritaPasar(String? kodeSaham) =>
    kodeSaham == null || kodeSaham.trim().isEmpty ? 'UMUM' : 'IHSG';

/// Panel Berita pasar (N10): berita tanpa kode saham atau berlabel IHSG dalam
/// 5 hari bursa. Judul, sumber, waktu, sentimen; total dan "n dari N dinilai".
class PanelBeritaPasar extends ConsumerWidget {
  /// Membuat panel.
  const PanelBeritaPasar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(statusBeritaProvider);
    final semua = ref.watch(beritaSemuaProvider);
    final acuan = ref.watch(tanggalAcuanBeritaProvider);
    return ZyPanel(
      tinggiJudul: ZyPanel.tinggiJudulIhsg,
      judul: 'Berita pasar',
      aksi: status.value == null ? null : ZyStatusTag(status.value!),
      child: switch ((status, semua)) {
        (AsyncError(), _) || (_, AsyncError()) => _galat,
        (AsyncData(value: final s), AsyncData(value: final daftar)) =>
          _IsiBeritaPasar(
            status: s,
            berita: beritaPasar(daftar, acuan: acuan),
          ),
        _ => _memuat,
      },
    );
  }
}

class _IsiBeritaPasar extends StatelessWidget {
  const _IsiBeritaPasar({required this.status, required this.berita});

  final FreshnessStatus status;
  final List<NewsItem> berita;

  @override
  Widget build(BuildContext context) {
    if (status == FreshnessStatus.dimatikan) {
      return const ZyEmptyState(
        judul: 'Pengambilan berita dimatikan',
        penjelasan: 'Berita tidak diambil, jadi panel ini tidak berisi.',
        status: FreshnessStatus.dimatikan,
      );
    }
    if (berita.isEmpty) {
      return const ZyEmptyState(
        judul: 'Belum ada berita pasar',
        penjelasan:
            'Tidak ada berita umum atau berlabel IHSG dalam 5 hari bursa '
            'terakhir. Kosong berarti tidak ada yang terambil, bukan berarti '
            'tidak ada kabar.',
        status: FreshnessStatus.kosong,
      );
    }
    final ringkas = hitungSentimen(berita);
    final tampil = berita.take(batasBeritaPasar).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Total 5 hari bursa: ${berita.length} · ${teksDinilai(ringkas)}',
          key: const ValueKey('total-berita-pasar'),
          style: ZyText.catatan,
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: tinggiDaftarBerita,
          child: ListView(
            children: [
              for (final b in tampil)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              b.title,
                              style: ZyText.isiTabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              '${labelBeritaPasar(b.kodeSaham)} · '
                              '${b.source ?? teksKosong} · '
                              '${formatTerbit(b.publishedAt)}',
                              style: ZyText.catatan,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      TandaSentimen(labelEfektif(b)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Status panel swing ber-B: kosong tanpa saham ber-B; sebagian bila ada yang
/// belum punya analisa; basi bila ada analisa lebih tua dari [acuan]; segar
/// selain itu.
FreshnessStatus statusSwingB(List<BarisSwingB> baris, DateTime? acuan) {
  if (baris.isEmpty) return FreshnessStatus.kosong;
  final ada = [
    for (final b in baris)
      if (b.analisa != null) b.analisa!,
  ];
  if (ada.isEmpty) return FreshnessStatus.kosong;
  if (ada.length < baris.length) return FreshnessStatus.sebagian;
  if (acuan != null && ada.any((a) => selisihHariBursa(a.tanggal, acuan) > 0)) {
    return FreshnessStatus.basi;
  }
  return FreshnessStatus.segar;
}

/// Tinggi area tabel swing di baris C tab IHSG (360 px dikurangi header panel,
/// padding, dan baris ML IHSG di dasar).
const double tinggiTabelSwing = 262;

/// Teks umur analisa: "hari ini" atau "n hari bursa"; "-" tanpa acuan.
String teksUmurAnalisa(DateTime tanggal, DateTime? acuan) {
  if (acuan == null) return teksKosong;
  final n = selisihHariBursa(tanggal, acuan);
  return n <= 0 ? 'hari ini' : '$n hari bursa';
}

/// Teks arah ringkas "▲ Naik", "◆ Sideways", atau "▼ Turun"; "-" bila arah
/// tidak tercatat (tidak ditebak dari bias).
String teksArahSingkat(ArahSwing? arah) => switch (arah) {
  ArahSwing.naik => '${arah!.simbol} Naik',
  ArahSwing.sideways => '${arah!.simbol} Sideways',
  ArahSwing.turun => '${arah!.simbol} Turun',
  null => teksKosong,
};

/// Teks zona entry "bawah–atas"; "-" bila salah satu tidak ada.
String teksZona(SwingAnalisa a) => a.zonaBawah == null || a.zonaAtas == null
    ? teksKosong
    : '${formatHarga(a.zonaBawah)}–${formatHarga(a.zonaAtas)}';

/// Teks R:R target 1 "1 : x"; "-" bila rencana tidak valid.
String teksRr(SwingAnalisa a) => switch (a.saran?.rr) {
  RRValid(:final rr1) => '1 : ${formatDesimal(rr1, 1)}',
  _ => teksKosong,
};

/// Panel Analisa swing dan ML (N10): tabel saham ber-B dan baris ML IHSG.
/// Saham tanpa analisa ditulis "-". ML IHSG: "Belum ada model aktif" (F6).
class PanelSwingMlIhsg extends ConsumerWidget {
  /// Membuat panel.
  const PanelSwingMlIhsg({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(swingBProvider);
    final acuan = ref.watch(tanggalAcuanProvider);
    final sinyal = ref.watch(sinyalPasarProvider);
    final baris = data.value;
    return ZyPanel(
      tinggiJudul: ZyPanel.tinggiJudulIhsg,
      judul: 'Analisa swing dan ML',
      aksi: baris == null ? null : ZyStatusTag(statusSwingB(baris, acuan)),
      child: data.when(
        loading: () => _memuat,
        error: (_, _) => _galat,
        data: (baris) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: tinggiTabelSwing,
              child: baris.isEmpty
                  ? const ZyEmptyState(
                      judul: 'Belum ada saham ber-B',
                      penjelasan: 'Tabel ini memuat saham yang ikut koleksi broker (B).',
                      status: FreshnessStatus.kosong,
                    )
                  : SingleChildScrollView(
                      child: _Tabel(baris: baris, acuan: acuan),
                    ),
            ),
            Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.only(top: 8),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: ZyColors.line)),
              ),
              child: Text(
                sinyal.when(
                  loading: () => 'ML IHSG: memuat…',
                  error: (_, _) => 'ML IHSG: gagal dibaca',
                  data: (d) => d.isEmpty
                      ? 'ML IHSG: Belum ada model aktif'
                      : 'ML IHSG: ${d.first.kondisi ?? teksKosong} '
                            '(${d.first.modelVersion})',
                ),
                style: ZyText.catatan.copyWith(color: ZyColors.ml),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tabel extends StatelessWidget {
  const _Tabel({required this.baris, required this.acuan});

  final List<BarisSwingB> baris;
  final DateTime? acuan;

  @override
  Widget build(BuildContext context) {
    // Lebar kolom sebanding (flex) supaya tabel mengisi lebar panel.
    Widget sel(String t, int bobot, {TextStyle? gaya, bool kanan = false}) =>
        Expanded(
          flex: bobot,
          child: ZyPas(
            rata: kanan ? Alignment.centerRight : Alignment.centerLeft,
            child: Text(
              t,
              style: gaya ?? ZyText.isiTabelAngka,
              maxLines: 1,
              softWrap: false,
            ),
          ),
        );
    return Column(
      children: [
        Row(
          children: [
            sel('Kode', 10, gaya: ZyText.catatan),
            sel('Arah', 16, gaya: ZyText.catatan),
            sel('Zona entry', 20, gaya: ZyText.catatan),
            sel('R:R', 10, gaya: ZyText.catatan, kanan: true),
            sel('Yakin', 9, gaya: ZyText.catatan, kanan: true),
            sel('Umur', 14, gaya: ZyText.catatan, kanan: true),
          ],
        ),
        for (final b in baris)
          Semantics(
            container: true,
            label: '${b.kode}: ${_ringkas(b.analisa)}',
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  sel(b.kode, 10, gaya: ZyText.isiTabel),
                  sel(teksArahSingkat(b.analisa?.arah), 16),
                  sel(
                    b.analisa == null ? teksKosong : teksZona(b.analisa!),
                    20,
                  ),
                  sel(
                    b.analisa == null ? teksKosong : teksRr(b.analisa!),
                    10,
                    kanan: true,
                  ),
                  sel(
                    b.analisa?.keyakinan == null
                        ? teksKosong
                        : '${b.analisa!.keyakinan}/5',
                    9,
                    kanan: true,
                  ),
                  sel(
                    b.analisa == null
                        ? teksKosong
                        : teksUmurAnalisa(b.analisa!.tanggal, acuan),
                    14,
                    kanan: true,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  String _ringkas(SwingAnalisa? a) => a == null
      ? 'belum ada analisa'
      : 'arah ${a.arah?.label ?? 'tidak ada'}, ${teksZona(a)}, '
            'R:R ${teksRr(a)}, umur ${teksUmurAnalisa(a.tanggal, acuan)}';
}
