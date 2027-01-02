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
import '../../bersama/saham_terpilih.dart';
import 'data_berita.dart';
import 'logika_berita.dart';
import 'panel_berita.dart';
import 'panel_pratinjau_berita.dart';
import 'panel_statistik_berita.dart';
import 'tanda_sentimen.dart';

/// Ukuran tata letak halaman Berita (kanvas 08-berita), piksel logis.
/// DD85 sampai DD87.
abstract final class UkuranBerita {
  /// Tinggi baris daftar | pratinjau.
  static const double tinggiBaris1 = 459;

  /// Tinggi baris sentimen | per hari | status.
  static const double tinggiBaris2 = 290;

  /// Lebar kolom pratinjau.
  static const double lebarPratinjau = 440;

  /// Lebar panel sentimen.
  static const double lebarSentimen = 520;

  /// Lebar panel status pengambilan.
  static const double lebarStatus = 440;

  /// Jarak antarpanel.
  static const double jarak = 6;
}

/// Halaman Berita: bar saringan, daftar | pratinjau 440, lalu tiga panel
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
    final terpilih = ref.watch(sahamTerpilihProvider);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(j),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _BarSaringan(
            key: const ValueKey('berita-saringan'),
            filter: _filter,
            pilihanSaham: broker,
            terpilih: isIndeks(terpilih) ? null : terpilih,
            onChanged: _ubah,
          ),
          const SizedBox(height: j),
          SizedBox(
            height: UkuranBerita.tinggiBaris1,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _PanelFeed(
                    key: const ValueKey('berita-daftar'),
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
                    key: const ValueKey('berita-pratinjau'),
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
            child: _BarisRingkasan(filter: _filter),
          ),
        ],
      ),
    );
  }
}

/// Tiga panel ringkasan. Lebar tetap seperti kanvas; bila panel tengah jadi
/// kurang dari 280 px, ketiganya dibagi menurut perbandingan kanvas (U).
class _BarisRingkasan extends StatelessWidget {
  const _BarisRingkasan({required this.filter});

  final FilterBerita filter;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, batas) {
      const j = UkuranBerita.jarak;
      const s = UkuranBerita.lebarSentimen;
      const t = UkuranBerita.lebarStatus;
      final tetap = batas.maxWidth - s - t - 2 * j >= 280;
      Widget kolom(double lebar, Widget anak) => tetap
          ? SizedBox(width: lebar, child: anak)
          : Expanded(flex: lebar.round(), child: anak);
      final tengah = PanelBeritaPerHari(
        key: const ValueKey('berita-per-hari'),
        filter: filter,
      );
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          kolom(s, const PanelSentimenBerita(key: ValueKey('berita-sentimen'))),
          const SizedBox(width: j),
          tetap ? Expanded(child: tengah) : kolom(456, tengah),
          const SizedBox(width: j),
          kolom(t, const PanelKualitasBerita(key: ValueKey('berita-status'))),
        ],
      );
    },
  );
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

/// Saringan dalam dua baris di atas halaman (DD85, DD88): tentang apa dan
/// periode, lalu sentimen dan sumber. Chip turun baris bila tidak muat.
class _BarSaringan extends StatefulWidget {
  const _BarSaringan({
    required this.filter,
    required this.pilihanSaham,
    required this.terpilih,
    required this.onChanged,
    super.key,
  });

  final FilterBerita filter;

  /// Kode saham ber-broker yang jadi chip (selain saham terpilih).
  final List<String> pilihanSaham;

  /// Saham yang sedang dipilih, atau null bila IHSG.
  final String? terpilih;
  final ValueChanged<FilterBerita> onChanged;

  @override
  State<_BarSaringan> createState() => _BarSaringanState();
}

class _BarSaringanState extends State<_BarSaringan> {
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
    final terpilih = widget.terpilih;
    // Saham terpilih, lalu saham ber-broker, lalu kode dari pencarian/tautan.
    final kode = <String>[
      ?terpilih,
      for (final k in widget.pilihanSaham)
        if (k != terpilih) k,
    ];
    if (kodeAktif != null && !kode.contains(kodeAktif)) kode.add(kodeAktif);

    Widget chip(String label, bool aktif, VoidCallback aksi) => ZyButton(
      label: label,
      kecil: true,
      tinggi: 26,
      selected: aktif,
      onPressed: aksi,
    );
    Widget grup(String judul, List<Widget> isi) => Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 2),
          child: Text(judul, style: ZyText.catatan.copyWith(fontSize: 11.5)),
        ),
        ...isi,
      ],
    );
    Widget baris(Widget kiri, Widget kanan) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 6,
        children: [kiri, kanan],
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: ZyColors.panel,
        border: Border.all(color: ZyColors.line),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
            ),
            child: baris(
              grup('Berita tentang', [
                chip(
                  'Semua saham',
                  filter.saham == FilterSaham.semua,
                  () => onChanged(filter.salin(saham: FilterSaham.semua)),
                ),
                for (final k in kode)
                  chip(
                    k == terpilih ? '$k saja' : k,
                    kodeAktif == k,
                    () => onChanged(filter.salin(saham: FilterSaham.untuk(k))),
                  ),
                chip(
                  'IHSG',
                  filter.saham == FilterSaham.ihsg,
                  () => onChanged(filter.salin(saham: FilterSaham.ihsg)),
                ),
                SizedBox(
                  width: 130,
                  child: ZyTextField(
                    label: 'Cari kode saham',
                    labelTampak: false,
                    hint: 'Cari kode lain',
                    tinggi: 26,
                    controller: _kontrol,
                    onSubmitted: (_) => _pilihKode(),
                    onChanged: (_) {
                      if (_galat != null) setState(() => _galat = null);
                    },
                  ),
                ),
                chip('Pilih', false, _pilihKode),
                if (_galat != null)
                  Text(
                    _galat!,
                    style: ZyText.catatan.copyWith(color: ZyColors.down),
                  ),
              ]),
              Tooltip(
                message:
                    'Hari bursa = Senin sampai Jumat; libur bursa belum '
                    'diperhitungkan.',
                child: grup('Hari bursa terakhir', [
                  for (final p in PeriodeBerita.values)
                    chip(
                      p.label,
                      filter.periode == p,
                      () => onChanged(filter.salin(periode: p)),
                    ),
                ]),
              ),
            ),
          ),
          baris(
            grup('Sentimen', [
              chip(
                'Semua',
                filter.sentimen == null,
                () => onChanged(filter.salin(sentimen: (nilai: null))),
              ),
              for (final l in SentimenLabel.values)
                chip(
                  '${glifSentimen(l)} ${_kapital(namaSentimen(l))}',
                  filter.sentimen == l,
                  () => onChanged(filter.salin(sentimen: (nilai: l))),
                ),
            ]),
            grup('Sumber', [
              for (final s in SumberBerita.values)
                chip(
                  s.label,
                  filter.sumber == s,
                  () => onChanged(filter.salin(sumber: s)),
                ),
            ]),
          ),
        ],
      ),
    );
  }
}

String _kapital(String t) =>
    t.isEmpty ? t : '${t[0].toUpperCase()}${t.substring(1)}';

/// Teks "untuk apa" feed: SEMUA SAHAM, IHSG, atau kode.
String _untukFeed(FilterSaham f) => switch (f.jenis) {
  JenisFilterSaham.semua => 'semua saham',
  JenisFilterSaham.ihsg => 'IHSG',
  JenisFilterSaham.kode => f.kode ?? 'semua saham',
  JenisFilterSaham.kodeLain => 'kode lain',
};

class _PanelFeed extends ConsumerWidget {
  const _PanelFeed({
    required this.filter,
    required this.watchlist,
    required this.idTerpilih,
    required this.onPilih,
    super.key,
  });

  final FilterBerita filter;
  final Set<String> watchlist;
  final String? idTerpilih;
  final ValueChanged<String> onPilih;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(statusBeritaProvider).value;
    final lolos = _lolos(ref, filter, watchlist);
    final total = ref.watch(beritaSemuaProvider).value?.length;
    return ZyPanel(
      tinggiJudul: ZyPanel.tinggiJudulLaman,
      judul: 'Daftar berita',
      padding: EdgeInsets.zero,
      judulKustom: Row(
        children: [
          const Text('Daftar berita', style: ZyText.judulPanel),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              _untukFeed(filter.saham),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ZyText.catatan.copyWith(fontSize: 11.5),
            ),
          ),
        ],
      ),
      aksi: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (lolos != null && total != null) ...[
            Text(
              '${formatInt(lolos.length)} dari ${formatInt(total)}',
              style: ZyText.catatan.copyWith(fontSize: 11.5),
            ),
            const SizedBox(width: 10),
          ],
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
    final gaya = ZyText.catatan.copyWith(fontSize: 11.5);
    Text kol(String t) => Text(t, style: gaya, maxLines: 1);
    return Container(
      height: 29,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ZyColors.line)),
      ),
      child: Row(
        children: [
          SizedBox(width: _lebarTerbit, child: kol('Terbit (WIB)')),
          const SizedBox(width: _jarakKolom),
          Expanded(child: kol('Judul dan sumber')),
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
    super.key,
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
