import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/format_angka.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../data/models/news_item.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_focusable.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../utama/data_utama.dart';
import 'data_berita.dart';
import 'logika_berita.dart';
import 'panel_berita.dart';
import 'panel_pratinjau_berita.dart';
import 'panel_statistik_berita.dart';
import 'tanda_sentimen.dart';

/// Ukuran tata letak halaman Berita (kanvas C.11), dalam piksel logis.
abstract final class UkuranBerita {
  /// Tinggi baris 1 (filter | feed | pratinjau).
  static const double tinggiBaris1 = 640;

  /// Tinggi baris 2 (sentimen | per hari | kualitas).
  static const double tinggiBaris2 = 322;

  /// Lebar kolom filter.
  static const double lebarFilter = 290;

  /// Lebar kolom pratinjau.
  static const double lebarPratinjau = 420;

  /// Jarak antarpanel.
  static const double jarak = 6;
}

/// Halaman Berita: filter 290 | feed | pratinjau 420, lalu tiga panel
/// ringkasan. [sahamAwal] berasal dari tautan `/berita?saham=KODE`.
///
/// Berita pasar umum berkode IHSG; berita tanpa kode menampilkan "-" di kolom
/// saham dan hanya muncul di filter Semua (PUTUSAN: tidak ada tab "tanpa kode
/// saham"). Pilihan saham di panel Filter hanya Semua, IHSG, dan saham
/// watchlist yang ditandai broker (`broker_collect`), seperti kanvas Berita.
class LayarBerita extends ConsumerStatefulWidget {
  /// Membuat layar.
  const LayarBerita({this.sahamAwal, this.idAwal, super.key});

  /// Parameter `saham` dari tautan (mentah), atau null.
  final String? sahamAwal;

  /// Parameter `id` dari tautan: berita yang langsung dipilih (dari klik di
  /// panel Utama atau Detail), atau null.
  final String? idAwal;

  @override
  ConsumerState<LayarBerita> createState() => _LayarBeritaState();
}

class _LayarBeritaState extends ConsumerState<LayarBerita> {
  late FilterBerita _filter;
  String? _idTerpilih;

  @override
  void initState() {
    super.initState();
    _filter = FilterBerita(saham: filterDariParameter(widget.sahamAwal));
    _idTerpilih = widget.idAwal;
  }

  @override
  void didUpdateWidget(LayarBerita lama) {
    super.didUpdateWidget(lama);
    if (lama.sahamAwal != widget.sahamAwal || lama.idAwal != widget.idAwal) {
      setState(() {
        _filter = _filter.salin(saham: filterDariParameter(widget.sahamAwal));
        _idTerpilih = widget.idAwal;
      });
    }
  }

  void _ubah(FilterBerita baru) => setState(() => _filter = baru);

  @override
  Widget build(BuildContext context) {
    const j = UkuranBerita.jarak;
    final daftar = ref.watch(watchlistProvider).value;
    final watch = <String>[
      if (daftar != null)
        for (final w in daftar)
          if (!isIndeks(w.ticker)) w.ticker,
    ];
    // Chip filter saham: hanya yang ditandai broker (aktif dan broker_collect).
    final broker = <String>[
      if (daftar != null)
        for (final w in daftar)
          if (!isIndeks(w.ticker) &&
              w.isActive != false &&
              w.brokerCollect == true)
            w.ticker,
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(j),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: UkuranBerita.tinggiBaris1,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: UkuranBerita.lebarFilter,
                  child: _PanelFilter(
                    filter: _filter,
                    pilihanSaham: broker,
                    onChanged: _ubah,
                  ),
                ),
                const SizedBox(width: j),
                Expanded(
                  child: _PanelFeed(
                    filter: _filter,
                    watchlist: watch.toSet(),
                    idTerpilih: _idTerpilih,
                    onPilih: (id) => setState(() => _idTerpilih = id),
                  ),
                ),
                const SizedBox(width: j),
                SizedBox(
                  width: UkuranBerita.lebarPratinjau,
                  child: _PanelPratinjau(
                    filter: _filter,
                    watchlist: watch.toSet(),
                    idTerpilih: _idTerpilih,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: j),
          const SizedBox(
            height: UkuranBerita.tinggiBaris2,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: PanelSentimenBerita()),
                SizedBox(width: j),
                Expanded(child: PanelBeritaPerHari()),
                SizedBox(width: j),
                Expanded(child: PanelKualitasBerita()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Berita yang lolos [filter], dihitung dari provider. Null selama memuat,
/// kosong bila fitur dimatikan.
List<NewsItem>? _lolos(
  WidgetRef ref,
  FilterBerita filter,
  Set<String> watchlist,
) {
  final semua = ref.watch(beritaSemuaProvider).value;
  if (semua == null) return null;
  final acuan = ref.watch(tanggalAcuanBeritaProvider);
  return saringBerita(semua, filter, acuan: acuan, watchlist: watchlist);
}

class _PanelFilter extends StatelessWidget {
  const _PanelFilter({
    required this.filter,
    required this.pilihanSaham,
    required this.onChanged,
  });

  final FilterBerita filter;

  /// Kode saham ber-broker yang jadi chip (selain Semua dan IHSG).
  final List<String> pilihanSaham;
  final ValueChanged<FilterBerita> onChanged;

  @override
  Widget build(BuildContext context) {
    final kodeAktif = filter.saham.kode;
    return ZyPanel(
      judul: 'Filter',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Grup(
            judul: 'Saham',
            pilihan: [
              _Pilihan('Semua', filter.saham == FilterSaham.semua,
                  () => onChanged(filter.salin(saham: FilterSaham.semua))),
              _Pilihan('IHSG', filter.saham == FilterSaham.ihsg,
                  () => onChanged(filter.salin(saham: FilterSaham.ihsg))),
              for (final k in pilihanSaham)
                _Pilihan(k, kodeAktif == k,
                    () => onChanged(filter.salin(saham: FilterSaham.untuk(k)))),
              // Kode dari tautan yang bukan pilihan broker tetap terlihat dipilih.
              if (kodeAktif != null && !pilihanSaham.contains(kodeAktif))
                _Pilihan(kodeAktif, true, () {}),
            ],
          ),
          _Grup(
            judul: 'Sentimen',
            pilihan: [
              _Pilihan('Semua', filter.sentimen == null,
                  () => onChanged(filter.salin(sentimen: (nilai: null)))),
              for (final l in SentimenLabel.values)
                _Pilihan(
                  '${glifSentimen(l)} ${namaSentimen(l)}',
                  filter.sentimen == l,
                  () => onChanged(filter.salin(sentimen: (nilai: l))),
                ),
            ],
          ),
          _Grup(
            judul: 'Periode (hari bursa)',
            pilihan: [
              for (final p in PeriodeBerita.values)
                _Pilihan(p.label, filter.periode == p,
                    () => onChanged(filter.salin(periode: p))),
            ],
          ),
          _Grup(
            judul: 'Sumber',
            pilihan: [
              for (final s in SumberBerita.values)
                _Pilihan(s.label, filter.sumber == s,
                    () => onChanged(filter.salin(sumber: s))),
            ],
          ),
          const Text(
            'Hari bursa = Senin sampai Jumat; libur bursa belum '
            'diperhitungkan.',
            style: ZyText.catatan,
          ),
        ],
      ),
    );
  }
}

class _Pilihan {
  const _Pilihan(this.label, this.terpilih, this.aksi);

  final String label;
  final bool terpilih;
  final VoidCallback aksi;
}

class _Grup extends StatelessWidget {
  const _Grup({required this.judul, required this.pilihan});

  final String judul;
  final List<_Pilihan> pilihan;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(judul, style: ZyText.catatan),
            const SizedBox(height: 4),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                for (final p in pilihan)
                  ZyButton(
                    label: p.label,
                    kecil: true,
                    selected: p.terpilih,
                    onPressed: p.aksi,
                  ),
              ],
            ),
          ],
        ),
      );
}

class _PanelFeed extends ConsumerWidget {
  const _PanelFeed({
    required this.filter,
    required this.watchlist,
    required this.idTerpilih,
    required this.onPilih,
  });

  final FilterBerita filter;
  final Set<String> watchlist;
  final String? idTerpilih;
  final ValueChanged<String> onPilih;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(statusBeritaProvider).value;
    final lolos = _lolos(ref, filter, watchlist);
    return ZyPanel(
      judul: 'Feed berita',
      aksi: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const TagJudulContoh(),
          if (status != null) ...[
            const SizedBox(width: 4),
            ZyStatusTag(status),
          ],
        ],
      ),
      child: PenjagaStatusBerita(
        isi: (context, semua, acuan) {
          final tampil = lolos ?? const <NewsItem>[];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _HeaderFeed(),
              if (tampil.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: ZyEmptyState(
                    judul: 'Tidak ada berita yang cocok',
                    penjelasan: 'Ubah filter, atau perluas periode. Kosong '
                        'berarti tidak ada yang terambil, bukan berarti tidak '
                        'ada kabar.',
                    status: FreshnessStatus.kosong,
                  ),
                )
              else
                for (final b in tampil)
                  _BarisFeed(
                    berita: b,
                    terpilih: b.id == (idTerpilih ?? tampil.first.id),
                    onTap: () => onPilih(b.id),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _HeaderFeed extends StatelessWidget {
  const _HeaderFeed();

  @override
  Widget build(BuildContext context) => Container(
        height: 22,
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: ZyColors.line)),
        ),
        child: const Row(
          children: [
            SizedBox(width: 92, child: Text('Terbit WIB', style: ZyText.catatan)),
            Expanded(child: Text('Judul · sumber', style: ZyText.catatan)),
            SizedBox(width: 56, child: Text('Saham', style: ZyText.catatan)),
            SizedBox(width: 120, child: Text('Sentimen', style: ZyText.catatan)),
          ],
        ),
      );
}

class _BarisFeed extends StatelessWidget {
  const _BarisFeed({
    required this.berita,
    required this.terpilih,
    required this.onTap,
  });

  final NewsItem berita;
  final bool terpilih;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ZyFocusable(
        selected: terpilih,
        radius: 3,
        semanticLabel: 'Berita ${berita.title}, saham ${kodeTampil(berita)}, '
            'sentimen ${namaSentimen(labelEfektif(berita))}'
            '${terpilih ? ', terpilih' : ''}',
        onTap: onTap,
        builder: (context, hover, fokus) => Container(
          constraints: const BoxConstraints(minHeight: 32),
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
            color: terpilih
                ? ZyColors.rowSel
                : (hover ? ZyColors.panel : Colors.transparent),
            border: const Border(bottom: BorderSide(color: ZyColors.rowLine)),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 92,
                child: Text(formatTerbit(berita.publishedAt),
                    style: ZyText.isiTabelRapat.copyWith(color: ZyColors.dim)),
              ),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: berita.title, style: ZyText.isiTabel),
                      TextSpan(
                        text: '  ·  ${berita.source ?? teksKosong}',
                        style:
                            ZyText.isiTabelRapat.copyWith(color: ZyColors.mute),
                      ),
                    ],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              SizedBox(
                width: 56,
                child: Text(kodeTampil(berita), style: ZyText.isiTabelAngka),
              ),
              SizedBox(
                width: 120,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TandaSentimen(labelEfektif(berita)),
                ),
              ),
            ],
          ),
        ),
      );
}

class _PanelPratinjau extends ConsumerWidget {
  const _PanelPratinjau({
    required this.filter,
    required this.watchlist,
    required this.idTerpilih,
  });

  final FilterBerita filter;
  final Set<String> watchlist;
  final String? idTerpilih;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lolos = _lolos(ref, filter, watchlist);
    NewsItem? dipilih;
    if (lolos != null && lolos.isNotEmpty) {
      dipilih = lolos.firstWhere(
        (b) => b.id == idTerpilih,
        orElse: () => lolos.first,
      );
    }
    return ZyPanel(
      judul: 'Pratinjau',
      child: PenjagaStatusBerita(
        isi: (context, semua, acuan) => dipilih == null
            ? const ZyEmptyState(
                judul: 'Tidak ada berita dipilih',
                penjelasan: 'Pilih satu berita di feed untuk melihat '
                    'pratinjaunya.',
                status: FreshnessStatus.kosong,
              )
            : IsiPratinjauBerita(berita: dipilih),
      ),
    );
  }
}
