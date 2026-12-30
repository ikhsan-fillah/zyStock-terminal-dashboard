import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/berita/hari_bursa.dart';
import '../../core/format/format_angka.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/sumber_status.dart';
import '../../core/swing/istilah_swing.dart';
import '../../core/status/freshness_status.dart';
import '../../data/models/news_item.dart';
import '../../data/models/swing_analisa.dart';
import '../../core/swing/hitung_rr.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_focusable.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_scroll_behavior.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../berita/data_berita.dart';
import '../berita/logika_berita.dart';
import '../berita/tanda_sentimen.dart';
import '../../bersama/saham_terpilih.dart';
import '../shell/rute.dart';
import '../swing/data_swing.dart';
import '../swing/format_swing.dart';
import '../utama/data_utama.dart';

import 'data_pasar.dart';
import '../../core/chat/panel_chat.dart';
import '../chat/tampilan/tombol_tanya.dart';

const _galat = ZyEmptyState(
  judul: 'Panel gagal dibaca',
  penjelasan: 'Terjadi galat saat membaca data. Panel lain tidak terpengaruh.',
  tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
);

const _memuat = Text('Memuat…', style: ZyText.catatan);

/// Tautan di judul panel ("Semua berita", "Buka Analisa swing").
class _Tautan extends StatelessWidget {
  const _Tautan(this.teks, {required this.onTap});

  final String teks;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ZyFocusable(
    radius: 2,
    semanticLabel: teks,
    onTap: onTap,
    builder: (context, hover, fokus) => Text(
      teks,
      maxLines: 1,
      softWrap: false,
      style: ZyText.isiTabel.copyWith(
        color: ZyColors.accent,
        decoration: hover ? TextDecoration.underline : null,
      ),
    ),
  );
}

/// DD59. Panel Status data: enam baris, satu per sumber, dengan tag status dan
/// keterangan. Keterangan kosong ditulis "-".
///
/// Harga dan teknikal IHSG berasal dari bacaan yang sama, jadi ditulis satu
/// baris.
class PanelStatusData extends ConsumerWidget {
  /// Membuat panel.
  const PanelStatusData({super.key});

  static List<BarisStatusData> _enam(List<BarisStatusData> baris) => [
    for (final b in baris)
      if (b.sumber != 'Teknikal IHSG')
        (
          sumber: b.sumber == 'Harga IHSG (Yahoo)'
              ? 'Harga dan teknikal IHSG'
              : b.sumber,
          status: b.status,
        ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(statusDataIhsgProvider);
    return ZyPanel(
      tinggiJudul: ZyPanel.tinggiJudulIhsg,
      judul: 'Status data',
      aksi: const AksiDenganTanya(PanelChat.statusData),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: data.when(
        loading: () => _memuat,
        error: (_, _) => _galat,
        data: (baris) => Column(
          children: [
            for (final b in _enam(baris))
              Semantics(
                container: true,
                label:
                    '${b.sumber}: ${b.status.status.label}, '
                    '${b.status.keterangan}',
                excludeSemantics: true,
                child: Container(
                  // LS7. Tujuh baris harus muat di panel.
                  height: 38,
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              b.sumber,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ZyText.isiTabel,
                            ),
                            Text(
                              b.status.keterangan,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ZyText.angkaKecil,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      ZyStatusTag(b.status.status),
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

/// DD59. Panel Berita pasar (N10): berita tanpa kode saham atau berlabel IHSG
/// dalam 5 hari bursa. Judul, sumber, waktu, sentimen; jumlah dan "n dari N
/// dinilai" di kaki panel.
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
      aksi: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (status.value case final s?) ...[
            ZyStatusTag(s),
            const SizedBox(width: 9),
          ],
          _Tautan(
            'Semua berita',
            onTap: () => GoRouter.maybeOf(context)?.go(rutBerita),
          ),
        ],
      ),
      padding: EdgeInsets.zero,
      isiPenuh: true,
      child: switch ((status, semua)) {
        (AsyncError(), _) || (_, AsyncError()) => const Padding(
          padding: EdgeInsets.all(12),
          child: _galat,
        ),
        (AsyncData(value: final s), AsyncData(value: final daftar)) =>
          _IsiBeritaPasar(
            status: s,
            berita: beritaPasar(daftar, acuan: acuan),
          ),
        _ => const Padding(padding: EdgeInsets.all(12), child: _memuat),
      },
    );
  }
}

class _IsiBeritaPasar extends StatelessWidget {
  const _IsiBeritaPasar({required this.status, required this.berita});

  final FreshnessStatus status;
  final List<NewsItem> berita;

  /// Keadaan kosong di dalam panel setinggi tetap: bisa digulir bila sempit.
  static Widget _kosong(Widget isi) => SingleChildScrollView(
    padding: const EdgeInsets.all(12),
    child: isi,
  );

  @override
  Widget build(BuildContext context) {
    if (status == FreshnessStatus.dimatikan) {
      return _kosong(
        const ZyEmptyState(
          judul: 'Pengambilan berita dimatikan',
          penjelasan: 'Berita tidak diambil, jadi panel ini tidak berisi.',
          status: FreshnessStatus.dimatikan,
        ),
      );
    }
    if (berita.isEmpty) {
      return _kosong(
        const ZyEmptyState(
          judul: 'Belum ada berita pasar',
          penjelasan:
              'Tidak ada berita umum atau berlabel IHSG dalam 5 hari bursa '
              'terakhir. Kosong berarti tidak ada yang terambil, bukan berarti '
              'tidak ada kabar.',
          status: FreshnessStatus.kosong,
        ),
      );
    }
    final ringkas = hitungSentimen(berita);
    final tampil = berita.take(batasBeritaPasar).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: RuangGulirTetap(
            child: ListView.builder(
              itemCount: tampil.length,
              itemExtent: 45,
              itemBuilder: (context, i) => _BarisBerita(tampil[i]),
            ),
          ),
        ),
        Container(
          key: const ValueKey('total-berita-pasar'),
          height: 33,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: ZyColors.line)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${berita.length} berita 5 hari bursa',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ZyText.angkaKecil,
                ),
              ),
              Text(teksDinilai(ringkas), style: ZyText.angkaKecil),
            ],
          ),
        ),
      ],
    );
  }
}

class _BarisBerita extends StatelessWidget {
  const _BarisBerita(this.berita);

  final NewsItem berita;

  @override
  Widget build(BuildContext context) {
    final b = berita;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  b.title,
                  style: ZyText.isiTabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${labelBeritaPasar(b.kodeSaham)} · '
                  '${b.source ?? teksKosong} · '
                  '${formatTerbit(b.publishedAt)}',
                  style: ZyText.angkaKecil,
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

/// Teks umur analisa: "hari ini" atau "n hari bursa"; "-" tanpa acuan.
String teksUmurAnalisa(DateTime tanggal, DateTime? acuan) {
  if (acuan == null) return teksKosong;
  final n = selisihHariBursa(tanggal, acuan);
  return n <= 0 ? 'hari ini' : '$n hari bursa';
}

/// Teks arah "▲ up trend", "◆ sideways", atau "▼ down trend"; "-" bila arah
/// tidak tercatat (tidak ditebak dari bias).
String teksArahSingkat(ArahSwing? arah) => arah == null
    ? teksKosong
    : '${arah.simbol} ${arah.label.toLowerCase()}';

/// Teks zona entry "bawah – atas"; "-" bila salah satu tidak ada.
String teksZona(SwingAnalisa a) => a.zonaBawah == null || a.zonaAtas == null
    ? teksKosong
    : '${formatHarga(a.zonaBawah)} – ${formatHarga(a.zonaAtas)}';

/// Teks R:R target 1 "1:x"; "-" bila rencana tidak valid.
String teksRr(SwingAnalisa a) => switch (a.saran?.rr) {
  RRValid(:final rr1) => '1:${formatDesimal(rr1, 1)}',
  _ => teksKosong,
};

/// DD59. Panel Analisa swing (N10): satu baris per saham ber-B, analisa
/// terbarunya. Saham tanpa analisa ditulis "-". Baris ML IHSG ada di panel
/// Teknikal IHSG (DD54).
class PanelSwingMlIhsg extends ConsumerWidget {
  /// Membuat panel.
  const PanelSwingMlIhsg({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(swingBProvider);
    final acuan = ref.watch(tanggalAcuanProvider);
    final baris = data.value;
    return ZyPanel(
      tinggiJudul: ZyPanel.tinggiJudulIhsg,
      judul: 'Analisa swing',
      judulKustom: const Row(
        children: [
          Text('Analisa swing', style: ZyText.judulPanel),
          SizedBox(width: 9),
          Flexible(
            child: Text(
              'terakhir per saham B',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ZyText.keterangan,
            ),
          ),
        ],
      ),
      aksi: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (baris != null) ...[
            ZyStatusTag(statusSwingB(baris, acuan)),
            const SizedBox(width: 9),
          ],
          _Tautan(
            'Buka Analisa swing',
            onTap: () => GoRouter.maybeOf(context)?.go(rutSwing),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: data.when(
        loading: () => _memuat,
        error: (_, _) => _galat,
        data: (baris) => baris.isEmpty
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: ZyEmptyState(
                  judul: 'Belum ada saham ber-B',
                  penjelasan:
                      'Tabel ini memuat saham yang ikut koleksi broker (B).',
                  status: FreshnessStatus.kosong,
                ),
              )
            : Column(
                children: [
                  const _BarisSwing(
                    sel: [
                      Text('Kode', style: ZyText.keterangan),
                      Text('Arah', style: ZyText.keterangan),
                      Text('Zona entry', style: ZyText.keterangan),
                      Text('R : R', style: ZyText.keterangan),
                      Text('Keyakinan', style: ZyText.keterangan),
                      Text('Tanggal', style: ZyText.keterangan),
                      Text('Status', style: ZyText.keterangan),
                    ],
                    tinggi: 25,
                  ),
                  for (final b in baris) _BarisAnalisa(baris: b, acuan: acuan),
                ],
              ),
      ),
    );
  }
}

/// Lebar tiap kolom tabel swing sebagai bobot, dari kanvas 05. Kolom Status
/// dilebarkan sedikit supaya tag "BATAL · KENA SL" tetap terbaca.
const List<int> _bobotSwing = [56, 100, 112, 54, 104, 56, 102];

/// Satu baris tabel swing: tujuh sel berbobot; isi mengecil bila sempit.
class _BarisSwing extends StatelessWidget {
  const _BarisSwing({required this.sel, required this.tinggi});

  final List<Widget> sel;
  final double tinggi;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: tinggi,
    child: Row(
      children: [
        for (final (i, w) in sel.indexed)
          Expanded(
            flex: _bobotSwing[i],
            child: Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(fit: BoxFit.scaleDown, child: w),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Analisa terbaru satu saham. Menekan barisnya membuka Analisa swing saham itu.
class _BarisAnalisa extends ConsumerWidget {
  const _BarisAnalisa({required this.baris, required this.acuan});

  final BarisSwingB baris;
  final DateTime? acuan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = baris.analisa;
    final lihat = a == null ? null : ref.watch(statusAnalisaSwingProvider(a.id));
    final kode = labelKode(baris.kode);
    final ringkas = a == null
        ? 'belum ada analisa'
        : 'arah ${a.arah?.label ?? 'tidak ada'}, ${teksZona(a)}, '
              'R:R ${teksRr(a)}, keyakinan ${labelKeyakinan(a.keyakinan)}, '
              'umur ${teksUmurAnalisa(a.tanggal, acuan)}, '
              '${TagStatusSwing.ringkas(lihat!, levelBatal: a.levelBatal)}';
    return ZyFocusable(
      key: Key('dd-swing-${baris.kode}'),
      radius: 0,
      semanticLabel: '$kode: $ringkas. Buka di Analisa swing',
      onTap: () {
        ref.read(sahamTerpilihProvider.notifier).pilih(baris.kode);
        GoRouter.maybeOf(context)?.go(rutSwing);
      },
      builder: (context, hover, fokus) => Container(
        decoration: BoxDecoration(
          color: hover ? ZyColors.rowSel : null,
          border: const Border(top: BorderSide(color: ZyColors.rowLine)),
        ),
        child: _BarisSwing(
          tinggi: 56,
          sel: [
            Text(
              kode,
              style: ZyText.isiTabelAngka.copyWith(fontWeight: FontWeight.w600),
            ),
            Text(
              teksArahSingkat(a?.arah),
              style: ZyText.isiTabel.copyWith(color: warnaArah(a?.arah)),
            ),
            Text(
              a == null ? teksKosong : teksZona(a),
              style: ZyText.isiTabelAngka,
            ),
            Text(
              a == null ? teksKosong : teksRr(a),
              style: ZyText.isiTabelAngka,
            ),
            Text(labelKeyakinan(a?.keyakinan), style: ZyText.isiTabel),
            Text(
              a == null ? teksKosong : tanggalSingkat(a.tanggal),
              style: ZyText.angkaKecil,
            ),
            lihat == null
                ? const Text(teksKosong, style: ZyText.catatan)
                : TagStatusSwing(lihat, levelBatal: a!.levelBatal),
          ],
        ),
      ),
    );
  }
}
