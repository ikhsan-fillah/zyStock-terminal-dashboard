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
import '../../ui/komponen/zy_text_field.dart';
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
    final semuaBerita = ref.watch(beritaSemuaProvider).value;
    final tampilBerita = _lolos(ref, _filter, watch.toSet());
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
                    tampil: tampilBerita?.length,
                    total: semuaBerita?.length,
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
          SizedBox(
            height: UkuranBerita.tinggiBaris2,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Expanded(child: PanelSentimenBerita()),
                const SizedBox(width: j),
                Expanded(child: PanelBeritaPerHari(filter: _filter)),
                const SizedBox(width: j),
                const Expanded(child: PanelKualitasBerita()),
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

class _PanelFilter extends StatefulWidget {
  const _PanelFilter({
    required this.filter,
    required this.pilihanSaham,
    required this.tampil,
    required this.total,
    required this.onChanged,
  });

  final FilterBerita filter;

  /// Kode saham ber-broker yang jadi chip (selain Semua dan IHSG).
  final List<String> pilihanSaham;

  /// Jumlah berita yang lolos filter dan jumlah seluruhnya; null selama
  /// belum ada data.
  final int? tampil;
  final int? total;
  final ValueChanged<FilterBerita> onChanged;

  @override
  State<_PanelFilter> createState() => _PanelFilterState();
}

class _PanelFilterState extends State<_PanelFilter> {
  final _kontrol = TextEditingController();
  String? _galat;

  @override
  void dispose() {
    _kontrol.dispose();
    super.dispose();
  }

  /// Memilih kode dari kolom "Cari kode lain": harus 4 huruf.
  void _pilihKode() {
    final kode = _kontrol.text.trim().toUpperCase();
    if (!RegExp(r'^[A-Z]{4}$').hasMatch(kode)) {
      setState(() => _galat = 'Kode IDX harus 4 huruf.');
      return;
    }
    setState(() => _galat = null);
    _kontrol.clear();
    widget.onChanged(widget.filter.salin(saham: filterDariParameter(kode)));
  }

  @override
  Widget build(BuildContext context) {
    final filter = widget.filter;
    final onChanged = widget.onChanged;
    final kodeAktif = filter.saham.kode;
    return ZyPanel(
      tinggiJudul: ZyPanel.tinggiJudulLaman,
      judul: 'Filter',
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      aksi: widget.tampil == null || widget.total == null
          ? null
          : Text(
              '${formatInt(widget.tampil!)} dari ${formatInt(widget.total!)}',
              style: ZyText.isiTabelAngka.copyWith(
                fontSize: 11,
                color: ZyColors.mute,
              ),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Grup(
            judul: 'Saham',
            atas: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ZyTextField(
                        label: 'Cari kode saham',
                        labelTampak: false,
                        hint: 'CARI KODE LAIN',
                        tinggi: 24,
                        controller: _kontrol,
                        onSubmitted: (_) => _pilihKode(),
                        onChanged: (_) {
                          if (_galat != null) setState(() => _galat = null);
                        },
                      ),
                    ),
                    const SizedBox(width: 6),
                    ZyButton(
                      label: 'Pilih',
                      kecil: true,
                      onPressed: _pilihKode,
                    ),
                  ],
                ),
                if (_galat != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      _galat!,
                      style: ZyText.catatan.copyWith(color: ZyColors.down),
                    ),
                  ),
              ],
            ),
            pilihan: [
              _Pilihan(
                'Semua',
                filter.saham == FilterSaham.semua,
                () => onChanged(filter.salin(saham: FilterSaham.semua)),
              ),
              _Pilihan(
                'IHSG',
                filter.saham == FilterSaham.ihsg,
                () => onChanged(filter.salin(saham: FilterSaham.ihsg)),
              ),
              for (final k in widget.pilihanSaham)
                _Pilihan(
                  k,
                  kodeAktif == k,
                  () => onChanged(filter.salin(saham: FilterSaham.untuk(k))),
                ),
              // Kode yang dipilih lewat pencarian atau tautan tetap terlihat.
              if (kodeAktif != null && !widget.pilihanSaham.contains(kodeAktif))
                _Pilihan(kodeAktif, true, () {}),
            ],
          ),
          _Grup(
            judul: 'Sentimen',
            pilihan: [
              _Pilihan(
                'Semua',
                filter.sentimen == null,
                () => onChanged(filter.salin(sentimen: (nilai: null))),
              ),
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
                _Pilihan(
                  p.label,
                  filter.periode == p,
                  () => onChanged(filter.salin(periode: p)),
                ),
            ],
          ),
          _Grup(
            judul: 'Sumber',
            pilihan: [
              for (final s in SumberBerita.values)
                _Pilihan(
                  s.label,
                  filter.sumber == s,
                  () => onChanged(filter.salin(sumber: s)),
                ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              'Hari bursa = Senin sampai Jumat; libur bursa belum '
              'diperhitungkan.',
              style: ZyText.catatan,
            ),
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

/// Label kelompok kecil berhuruf kapital (gaya `.lb` di kanvas Berita).
TextStyle get _gayaLabelGrup => ZyText.catatan.copyWith(
  fontWeight: FontWeight.w600,
  letterSpacing: 0.63,
  color: ZyColors.mute,
);

class _Grup extends StatelessWidget {
  const _Grup({required this.judul, required this.pilihan, this.atas});

  final String judul;
  final List<_Pilihan> pilihan;

  /// Isi di atas chip (kolom pencarian).
  final Widget? atas;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(judul.toUpperCase(), style: _gayaLabelGrup),
        const SizedBox(height: 6),
        if (atas != null) ...[atas!, const SizedBox(height: 6)],
        Wrap(
          spacing: 5,
          runSpacing: 5,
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

/// Teks "untuk apa" feed: SEMUA SAHAM, IHSG, atau kode.
String _untukFeed(FilterSaham f) => switch (f.jenis) {
  JenisFilterSaham.semua => 'SEMUA SAHAM',
  JenisFilterSaham.ihsg => 'IHSG',
  JenisFilterSaham.kode => f.kode ?? 'SEMUA SAHAM',
  JenisFilterSaham.kodeLain => 'KODE LAIN',
};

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
      tinggiJudul: ZyPanel.tinggiJudulLaman,
      judul: 'Berita',
      padding: EdgeInsets.zero,
      judulKustom: Row(
        children: [
          const Text('Berita', style: ZyText.judulPanel),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              _untukFeed(filter.saham),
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
                  padding: EdgeInsets.all(12),
                  child: ZyEmptyState(
                    judul: 'Tidak ada berita yang cocok',
                    penjelasan:
                        'Ubah filter, atau perluas periode. Kosong '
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

/// Lebar kolom feed (kanvas Berita): terbit 84, saham 112, sentimen 116,
/// jarak antarkolom 10.
const double _lebarTerbit = 84;
const double _lebarSaham = 112;
const double _lebarSentimen = 116;
const double _jarakKolom = 10;

class _HeaderFeed extends StatelessWidget {
  const _HeaderFeed();

  @override
  Widget build(BuildContext context) {
    final gaya = ZyText.catatan.copyWith(letterSpacing: 0.5);
    Text kol(String t) => Text(t.toUpperCase(), style: gaya, maxLines: 1);
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ZyColors.line)),
      ),
      child: Row(
        children: [
          SizedBox(width: _lebarTerbit, child: kol('Terbit (WIB)')),
          const SizedBox(width: _jarakKolom),
          Expanded(child: kol('Judul · sumber')),
          const SizedBox(width: _jarakKolom),
          SizedBox(width: _lebarSaham, child: kol('Saham')),
          const SizedBox(width: _jarakKolom),
          SizedBox(width: _lebarSentimen, child: kol('Sentimen')),
        ],
      ),
    );
  }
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
  Widget build(BuildContext context) {
    final kode = kodeTampil(berita);
    return ZyFocusable(
      selected: terpilih,
      radius: 3,
      semanticLabel:
          'Berita ${berita.title}, saham $kode, '
          'sentimen ${namaSentimen(labelEfektif(berita))}'
          '${terpilih ? ', terpilih' : ''}',
      onTap: onTap,
      builder: (context, hover, fokus) => Container(
        padding: const EdgeInsets.fromLTRB(9, 9, 12, 9),
        decoration: BoxDecoration(
          color: terpilih
              ? ZyColors.rowSel
              : (hover ? ZyColors.bg1 : Colors.transparent),
          border: Border(
            left: BorderSide(
              color: terpilih ? ZyColors.accent : Colors.transparent,
              width: 3,
            ),
            bottom: const BorderSide(color: ZyColors.rowLine),
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: _lebarTerbit,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    jamTerbit(berita.publishedAt),
                    style: ZyText.isiTabelAngka.copyWith(fontSize: 11.5),
                  ),
                  Text(
                    tanggalTerbitSingkat(berita.publishedAt),
                    style: ZyText.catatan,
                  ),
                ],
              ),
            ),
            const SizedBox(width: _jarakKolom),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    berita.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ZyText.isiTabel.copyWith(
                      fontSize: 12.5,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    berita.source ?? teksKosong,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ZyText.catatan,
                  ),
                ],
              ),
            ),
            const SizedBox(width: _jarakKolom),
            SizedBox(
              width: _lebarSaham,
              child: Text(
                kode,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ZyText.isiTabelAngka.copyWith(
                  fontSize: 11.5,
                  color: kode == teksKosong ? ZyColors.mute : ZyColors.accent,
                ),
              ),
            ),
            const SizedBox(width: _jarakKolom),
            SizedBox(
              width: _lebarSentimen,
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
      tinggiJudul: ZyPanel.tinggiJudulLaman,
      judul: 'Pratinjau',
      padding: const EdgeInsets.all(12),
      child: PenjagaStatusBerita(
        isi: (context, semua, acuan) => dipilih == null
            ? const ZyEmptyState(
                judul: 'Tidak ada berita dipilih',
                penjelasan:
                    'Pilih satu berita di feed untuk melihat '
                    'pratinjaunya.',
                status: FreshnessStatus.kosong,
              )
            : IsiPratinjauBerita(berita: dipilih),
      ),
    );
  }
}
