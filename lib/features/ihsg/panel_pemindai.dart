import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/broker/kategori_broker.dart'
    show ArahKategori, KategoriKelompok;
import '../../core/broker/perhatian.dart' show AlasanPerhatian;
import '../../core/buy_sell/teks_siang.dart' show jamWib;
import '../../core/format/format_angka.dart';
import '../../core/format/perubahan.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/pemindai/daftar_jenuh.dart';
import '../../core/pemindai/pemindai.dart';
import '../../core/pemindai/pemindai_siang.dart';
import '../../core/pemindai/sinyal.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../core/watchlist/universe.dart' show kolomPilihanAda;
import '../../ui/komponen/penanda_jenuh.dart';
import '../../ui/komponen/zy_change_text.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_focusable.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/komponen/zy_text_field.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_scroll_behavior.dart';
import '../../ui/tema/zy_text.dart';
import '../utama/chart/tooltip_chart.dart' show teksPerubahan;
import '../utama/data_utama.dart' show tanggalAcuanProvider;
import '../watchlist/data_universe.dart';
import 'buka_detail.dart';
import 'data_ihsg_siang.dart';
import 'data_pemindai.dart';
import 'tabel_jenuh.dart';

/// Pesan bila server belum menyediakan angka harian (K3).
const String pesanBelumAdaAngkaHarian =
    'Angka harian semua saham dihitung di server (K3) dan belum tersedia. '
    'Aplikasi tidak menghitungnya sendiri untuk daftar ini.';

/// Teks persen berarah ▲ ▼ ◆ dengan tanda; "-" bila null. Mengikuti angka
/// yang tampil (2 digit).
String teksPersenArah(double? nilai) {
  final tampil = bulatkanUntukTampil(nilai, 2);
  return teksPerubahan(ZyArah.dari(tampil), tampil);
}

/// Warna arah untuk [nilai].
Color warnaArah(double? nilai) =>
    ZyArah.dari(bulatkanUntukTampil(nilai, 2)).warna;

/// DD55. Panel "Pemindai saham", 626 px: judul dengan nama saringan dan
/// "n dari N", chip saringan berkelompok, judul kolom yang bisa diklik, lalu
/// daftar yang digulir sendiri. Menekan satu baris membuka Detail saham.
/// Kolom cari kode dibagi dengan Peta panas. Saham tanpa B menulis "-" untuk
/// Big player dan Ritel.
class PanelPemindai extends ConsumerWidget {
  /// Membuat panel.
  const PanelPemindai({super.key});

  /// Tinggi panel.
  static const double tinggi = 626;

  /// Tinggi baris.
  static const double tinggiBaris = 30;

  /// Tinggi baris judul kolom.
  static const double tinggiKepala = 31;

  /// Nama saringan di judul panel.
  static String namaSaring(FilterPemindai f) => switch (f) {
    FilterPemindai.semua => 'Semua saham',
    FilterPemindai.sinyalNaik => 'Sinyal naik',
    FilterPemindai.sinyalTurun => 'Sinyal turun',
    FilterPemindai.bigAkum => 'Big player akumulasi',
    FilterPemindai.bigDist => 'Big player distribusi',
    FilterPemindai.ritelAkum => 'Ritel akumulasi',
    FilterPemindai.ritelDist => 'Ritel distribusi',
    _ => f.label,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(barisPemindaiProvider);
    final filter = ref.watch(filterPemindaiProvider);
    final cari = ref.watch(cariKodeProvider);
    final urutan = ref.watch(urutanPemindaiProvider);
    final semua = data.value;
    // LS1, LS5. Harga dan Ubah dari lapisan siang.
    final gabung = ref.watch(pemindaiSiangProvider).value;
    final refDate = ref.watch(tanggalAcuanProvider);
    final tampil = semua == null
        ? const <BarisPemindai>[]
        : saringDanUrut(
            gabung?.baris ?? semua,
            filter: filter,
            cari: cari,
            urutan: urutan,
          );
    final ada = semua != null && semua.isNotEmpty;
    return SizedBox(
      height: tinggi,
      child: ZyPanel(
        tinggiJudul: ZyPanel.tinggiJudulPemindai,
        gayaJudul: ZyText.judulPanelBesar,
        judul: 'Pemindai saham',
        padding: EdgeInsets.zero,
        isiPenuh: true,
        judulKustom: _Judulnya(
          nama: namaSaring(filter),
          jumlah: ada ? teksNdariN(tampil.length, semua.length) : null,
          ket: ada ? keteranganSiang(gabung, refDate) : null,
        ),
        child: data.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(12),
            child: Text('Memuat angka harian…', style: ZyText.catatan),
          ),
          error: (_, _) => const ZyEmptyState(
            judul: 'Pemindai gagal dibaca',
            penjelasan: 'Angka harian tidak bisa dibaca.',
            tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
          ),
          data: (daftar) {
            if (daftar.isEmpty) {
              return const ZyEmptyState(
                judul: 'Belum ada angka harian',
                penjelasan: pesanBelumAdaAngkaHarian,
                status: FreshnessStatus.kosong,
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _BarFilter(daftar: daftar),
                // JB18. Chip "Jenuh bawah" mengganti tabelnya.
                Expanded(
                  child: filter == FilterPemindai.jenuh
                      ? TabelJenuh(semua: daftar)
                      : _Tabel(
                          tampil: tampil,
                          urutan: urutan,
                          siang: gabung,
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// LS5. Kalimat asal harga di judul Pemindai.
String? keteranganSiang(PemindaiSiang? g, DateTime? refDate) {
  if (g == null || refDate == null) return null;
  final tutup = 'penutupan ${tanggalSingkat(refDate)}';
  if (g.status == FreshnessStatus.kosong ||
      g.status == FreshnessStatus.dimatikan) {
    return 'Semua kolom dari $tutup';
  }
  final jam = g.jam;
  if (jam == null) return null;
  return 'Harga dan Ubah pukul ${jamWib(jam)}, kolom lain dari $tutup'
      '${g.belumTerambil.isEmpty ? '' : '. ${FreshnessStatus.sebagian.ikon} belum terambil lagi'}';
}

/// Isi baris judul panel: judul, nama saringan dan jumlah, petunjuk, dan
/// kolom cari.
class _Judulnya extends StatelessWidget {
  const _Judulnya({required this.nama, required this.jumlah, this.ket});

  final String nama;

  /// LS5. Asal harga; null bila tidak perlu ditulis.
  final String? ket;

  /// "n dari N"; null bila datanya belum ada.
  final String? jumlah;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Text('Pemindai saham', style: ZyText.judulPanelBesar),
      const SizedBox(width: 9),
      Expanded(
        child: jumlah == null
            ? const SizedBox.shrink()
            : Row(
                children: [
                  Flexible(
                    child: Text(
                      '$nama, ',
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: ZyText.keterangan,
                    ),
                  ),
                  Text(
                    jumlah!,
                    key: const Key('jumlah-pemindai'),
                    style: ZyText.keterangan,
                  ),
                  if (ket != null)
                    Flexible(
                      flex: 3,
                      child: Text(
                        '. $ket',
                        key: const Key('ket-pemindai'),
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: ZyText.keterangan,
                      ),
                    ),
                ],
              ),
      ),
      const SizedBox(width: 12),
      const Text(
        'Klik satu baris untuk membuka Detail saham',
        style: ZyText.keterangan,
      ),
      const SizedBox(width: 9),
      const SizedBox(width: 104, child: KolomCariKode(tinggi: 25)),
    ],
  );
}

/// DD56. Chip saringan berkelompok; tiap chip memuat jumlahnya.
class _BarFilter extends ConsumerWidget {
  const _BarFilter({required this.daftar});

  final List<BarisPemindai> daftar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(filterPemindaiProvider);
    // JB18. Jumlah di chip sama dengan strip; tanpa data "-".
    final r = ringkasJenuh(daftar);
    // WL2. Kolom `pilihan` belum ada: chip Watchlist "-" dan mati.
    final universe = ref.watch(daftarUniverseProvider).value;
    final adaKolom = universe == null || kolomPilihanAda(universe);
    final adaSinyal = daftar.any((b) => b.sinyal?.terhitung ?? false);
    final adaKategori = daftar.any((b) => b.kategoriTampil != null);

    String jumlah(FilterPemindai f, {bool ada = true}) =>
        ada ? formatInt(daftar.where(f.lolos).length) : teksKosong;

    Widget chip(FilterPemindai f, String teks, {bool mati = false}) =>
        _ChipSaring(
          key: Key('dd-chip-${f.name}'),
          teks: teks,
          ucap: 'Saring ${PanelPemindai.namaSaring(f)}',
          dipilih: filter == f,
          onTap: mati
              ? null
              : () => ref.read(filterPemindaiProvider.notifier).pilih(f),
        );

    Widget label(String t) => Padding(
      padding: const EdgeInsets.only(left: 14),
      child: Text(t, style: ZyText.keterangan),
    );

    return Container(
      constraints: const BoxConstraints(minHeight: 43),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ZyColors.line)),
      ),
      child: Wrap(
        spacing: 5,
        runSpacing: 5,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          chip(
            FilterPemindai.semua,
            'Semua ${jumlah(FilterPemindai.semua)}',
          ),
          chip(
            FilterPemindai.watchlist,
            'Watchlist ${jumlah(FilterPemindai.watchlist, ada: adaKolom)}',
            mati: !adaKolom,
          ),
          chip(
            FilterPemindai.b,
            '${FilterPemindai.b.label} ${jumlah(FilterPemindai.b)}',
          ),
          label('Sinyal'),
          chip(
            FilterPemindai.sinyalNaik,
            '↗ Naik ${jumlah(FilterPemindai.sinyalNaik, ada: adaSinyal)}',
          ),
          chip(
            FilterPemindai.sinyalTurun,
            '↘ Turun ${jumlah(FilterPemindai.sinyalTurun, ada: adaSinyal)}',
          ),
          label('Kondisi'),
          chip(
            FilterPemindai.jenuh,
            '◇ ${FilterPemindai.jenuh.label} '
            '${r.ada ? formatInt(r.jumlah) : teksKosong}',
          ),
          chip(
            FilterPemindai.perhatian,
            'Perhatian ${jumlah(FilterPemindai.perhatian)}',
          ),
          label('Big player'),
          chip(
            FilterPemindai.bigAkum,
            '▲ Akum ${jumlah(FilterPemindai.bigAkum, ada: adaKategori)}',
          ),
          chip(
            FilterPemindai.bigDist,
            '▼ Dist ${jumlah(FilterPemindai.bigDist, ada: adaKategori)}',
          ),
          label('Ritel'),
          chip(
            FilterPemindai.ritelAkum,
            '▲ Akum ${jumlah(FilterPemindai.ritelAkum, ada: adaKategori)}',
          ),
          chip(
            FilterPemindai.ritelDist,
            '▼ Dist ${jumlah(FilterPemindai.ritelDist, ada: adaKategori)}',
          ),
        ],
      ),
    );
  }
}

/// Chip 25 px. Terpilih ditandai latar, garis aksen, dan status "selected".
class _ChipSaring extends StatelessWidget {
  const _ChipSaring({
    required this.teks,
    required this.ucap,
    required this.dipilih,
    required this.onTap,
    super.key,
  });

  final String teks;
  final String ucap;
  final bool dipilih;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ZyFocusable(
    radius: 2,
    selected: dipilih,
    semanticLabel: '$ucap: $teks',
    onTap: onTap,
    builder: (context, hover, fokus) => Container(
      height: 25,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: dipilih || hover ? ZyColors.rowSel : null,
        border: Border.all(
          color: dipilih
              ? ZyColors.accent
              : (onTap == null ? ZyColors.line : ZyColors.lineControl),
        ),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Center(
        widthFactor: 1,
        child: Text(
          teks,
          maxLines: 1,
          softWrap: false,
          style: ZyText.isiTabel.copyWith(
            color: dipilih
                ? ZyColors.text
                : (onTap == null ? ZyColors.mute : ZyColors.dim),
          ),
        ),
      ),
    ),
  );
}

/// Kolom cari kode yang dibagi Pemindai dan Peta panas.
class KolomCariKode extends ConsumerStatefulWidget {
  /// Membuat kolom.
  const KolomCariKode({this.tinggi = 30, super.key});

  /// Tinggi kolom.
  final double tinggi;

  @override
  ConsumerState<KolomCariKode> createState() => _KolomCariState();
}

class _KolomCariState extends ConsumerState<KolomCariKode> {
  late final TextEditingController _c = TextEditingController(
    text: ref.read(cariKodeProvider),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Isi ikut state bersama bila diubah dari kolom lain.
    ref.listen(cariKodeProvider, (_, baru) {
      if (_c.text != baru) _c.text = baru;
    });
    return ZyTextField(
      label: 'Cari kode',
      labelTampak: false,
      hint: 'Cari kode',
      tinggi: widget.tinggi,
      controller: _c,
      onChanged: (t) => ref.read(cariKodeProvider.notifier).isi(t),
    );
  }
}

/// Lebar kolom: (lebar di kanvas, lebar terkecil). Kolom terakhir, Perhatian,
/// mengisi sisa ruang.
const List<(KolomPemindai?, String, double, double)> _kolom = [
  (KolomPemindai.kode, 'Kode', 68, 44),
  (KolomPemindai.b, 'B', 40, 26),
  (KolomPemindai.tutup, 'Tutup', 58, 54),
  (KolomPemindai.ubah, 'Ubah', 98, 70),
  (KolomPemindai.vsMa20, 'vs MA20', 90, 68),
  (KolomPemindai.vsMa50, 'vs MA50', 90, 68),
  (KolomPemindai.stoch, 'Stoch RSI %K', 72, 44),
  (KolomPemindai.volume, 'Volume×', 68, 40),
  (KolomPemindai.sinyal, 'Sinyal', 128, 100),
  (null, 'Jenuh bawah', 108, 80),
  (null, 'Big player', 178, 120),
  (null, 'Ritel', 178, 120),
  (null, 'Perhatian', 150, 130),
];

/// Lebar tiap kolom untuk ruang selebar [ruang].
List<double> _lebarKolom(double ruang) {
  double jumlah(double Function((KolomPemindai?, String, double, double)) f) =>
      _kolom.fold(0, (a, k) => a + f(k));
  final kanvas = jumlah((k) => k.$3);
  final minimum = jumlah((k) => k.$4);
  if (ruang >= kanvas) {
    return [
      for (final (i, k) in _kolom.indexed)
        i == _kolom.length - 1 ? k.$3 + ruang - kanvas : k.$3,
    ];
  }
  if (ruang >= minimum) {
    final t = (ruang - minimum) / (kanvas - minimum);
    return [for (final k in _kolom) k.$4 + t * (k.$3 - k.$4)];
  }
  return [for (final k in _kolom) k.$4 * ruang / minimum];
}

bool _kananKolom(KolomPemindai? k) => switch (k) {
  KolomPemindai.tutup ||
  KolomPemindai.ubah ||
  KolomPemindai.vsMa20 ||
  KolomPemindai.vsMa50 ||
  KolomPemindai.stoch ||
  KolomPemindai.volume => true,
  _ => false,
};

/// Jarak di kiri isi kolom Sinyal dan sesudahnya, dari angka di kirinya.
const double _jarakTeks = 10;

/// Judul kolom dan daftar barisnya.
class _Tabel extends StatelessWidget {
  const _Tabel({required this.tampil, required this.urutan, this.siang});

  final PemindaiSiang? siang;

  final List<BarisPemindai> tampil;
  final UrutanPemindai urutan;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, batas) {
      // Ruang bilah gulir selalu disisihkan supaya judul lurus dengan isi.
      final lebar = _lebarKolom(
        math.max(0, batas.maxWidth - 24 - ZyScrollBehavior.ruang),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Header(
            urutan: urutan,
            lebar: lebar,
            judulHarga: siang?.jam == null
                ? null
                : 'Harga ${jamWib(siang!.jam!)}',
          ),
          Expanded(
            child: tampil.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      'Tidak ada saham yang cocok.',
                      style: ZyText.catatan,
                    ),
                  )
                : RuangGulirTetap(
                    child: ListView.builder(
                      itemCount: tampil.length,
                      itemExtent: PanelPemindai.tinggiBaris,
                      itemBuilder: (_, i) => _Baris(
                        baris: tampil[i],
                        lebar: lebar,
                        belumTerambil:
                            siang?.belumTerambil.contains(tampil[i].kode) ??
                            false,
                        redup:
                            (siang?.siang ?? false) &&
                            siang!.status == FreshnessStatus.basi,
                      ),
                    ),
                  ),
          ),
        ],
      );
    },
  );
}

class _Header extends ConsumerWidget {
  const _Header({
    required this.urutan,
    required this.lebar,
    this.judulHarga,
  });

  /// LS5. "Harga 13.38"; null = "Tutup".
  final String? judulHarga;

  final UrutanPemindai urutan;
  final List<double> lebar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      height: PanelPemindai.tinggiKepala,
      padding: const EdgeInsets.only(left: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ZyColors.line)),
      ),
      child: Row(
        children: [
          for (final (i, (k, label, _, _)) in _kolom.indexed)
            SizedBox(
              width: lebar[i],
              child: Padding(
                padding: EdgeInsets.only(
                  // Judul Stoch selebar kolomnya: diberi jarak dari vs MA50.
                  left: i >= 8
                      ? _jarakTeks
                      : (k == KolomPemindai.stoch ? 8 : 0),
                ),
                child: k == null
                    ? Text(
                        label,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: ZyText.keterangan.copyWith(color: ZyColors.mute),
                      )
                    : _Judul(
                        kolom: k,
                        teks: k == KolomPemindai.tutup ? judulHarga : null,
                        aktif: urutan.kolom == k,
                        naik: urutan.naik,
                        kanan: _kananKolom(k),
                        onTap: () =>
                            ref.read(urutanPemindaiProvider.notifier).klik(k),
                      ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Judul extends StatelessWidget {
  const _Judul({
    required this.kolom,
    required this.aktif,
    required this.naik,
    required this.kanan,
    required this.onTap,
    this.teks,
  });

  /// Pengganti judul bawaan.
  final String? teks;

  final KolomPemindai kolom;
  final bool aktif;
  final bool naik;
  final bool kanan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final panah = aktif ? (naik ? ' ↑' : ' ↓') : '';
    final arahKata = aktif ? (naik ? ', menaik' : ', menurun') : '';
    return ZyFocusable(
      radius: 2,
      selected: aktif,
      semanticLabel: 'Urutkan menurut ${teks ?? kolom.label}$arahKata',
      onTap: onTap,
      builder: (context, hover, fokus) => Align(
        alignment: kanan ? Alignment.centerRight : Alignment.centerLeft,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '${teks ?? kolom.label}$panah',
            maxLines: 1,
            softWrap: false,
            style: ZyText.keterangan.copyWith(
              color: aktif
                  ? ZyColors.accent
                  : (hover ? ZyColors.text : ZyColors.mute),
            ),
          ),
        ),
      ),
    );
  }
}

/// Warna sinyal: naik hijau, turun merah, netral abu (4o). Teks dan simbol
/// arah selalu ikut, jadi warna bukan satu-satunya penanda (aturan f).
Color warnaSinyal(LabelSinyal? l) => switch (l) {
  LabelSinyal.naik => ZyColors.up,
  LabelSinyal.turun => ZyColors.down,
  LabelSinyal.netral => ZyColors.dim,
  null => ZyColors.mute,
};

/// Tag 16 px di sel tabel; mengecil bila kolomnya sempit.
class _TagSel extends StatelessWidget {
  const _TagSel(this.teks, {required this.latar, required this.warna});

  final String teks;
  final Color latar;
  final Color warna;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Container(
        height: 16,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: latar,
          borderRadius: BorderRadius.circular(2),
        ),
        alignment: Alignment.center,
        child: Text(
          teks,
          maxLines: 1,
          softWrap: false,
          style: ZyText.tag.copyWith(color: warna),
        ),
      ),
    ),
  );
}

/// Sel kosong: "-".
const Widget _kosong = Text(
  teksKosong,
  maxLines: 1,
  style: ZyText.catatan,
);

/// Sel Sinyal: `↗ NAIK +4/6`, tooltip memuat tiap komponen. Belum ada: "-".
/// Dipakai juga di tab Teknikal Detail saham.
class TagSinyal extends StatelessWidget {
  /// Membuat tag dari [sinyal].
  const TagSinyal({required this.sinyal, super.key});

  /// Sinyal server; null = belum ada.
  final SinyalSaham? sinyal;

  @override
  Widget build(BuildContext context) {
    final s = sinyal;
    if (s == null || !s.terhitung) return _kosong;
    final (latar, warna) = switch (s.label) {
      LabelSinyal.naik => (ZyColors.tagSegarBg, ZyColors.up),
      LabelSinyal.turun => (ZyColors.tagNegBg, ZyColors.tagNegFg),
      _ => (ZyColors.tagInfoBg, ZyColors.textBright),
    };
    return Semantics(
      container: true,
      label: 'Sinyal ${s.teks}, belum di-backtest, bukan prediksi',
      excludeSemantics: true,
      child: Tooltip(
        message: s.tooltip,
        child: _TagSel(s.teks, latar: latar, warna: warna),
      ),
    );
  }
}

/// Sel kategori broker: satu tag, warnanya menurut arah rentang pertama yang
/// terisi (7D). Panah dan kata selalu ikut. Tidak ada kategori: "-".
class _SelKategori extends StatelessWidget {
  const _SelKategori({required this.kategori});

  final KategoriKelompok? kategori;

  @override
  Widget build(BuildContext context) {
    final teks = kategori?.teks ?? teksKosong;
    if (teks == teksKosong) return _kosong;
    final akum = teks.startsWith(ArahKategori.akumulasi.panah);
    return _TagSel(
      teks.replaceAll(' | ', ' '),
      latar: akum ? ZyColors.tagSegarBg : ZyColors.tagNegBg,
      warna: akum ? ZyColors.up : ZyColors.tagNegFg,
    );
  }
}

/// Sel Perhatian: semua alasan dalam satu tag amber, teks dan simbol arahnya
/// ikut. Tanpa alasan: "-".
class _SelPerhatian extends StatelessWidget {
  const _SelPerhatian({required this.alasan});

  final List<AlasanPerhatian> alasan;

  @override
  Widget build(BuildContext context) => alasan.isEmpty
      ? _kosong
      : _TagSel(
          alasan.map((a) => a.teks).join(' · '),
          latar: ZyColors.tagSebagianBg,
          warna: ZyColors.warn,
        );
}

class _Baris extends ConsumerWidget {
  const _Baris({
    required this.baris,
    required this.lebar,
    this.belumTerambil = false,
    this.redup = false,
  });

  /// LS5. Ditandai ◐ dan warnanya redup.
  final bool belumTerambil;

  /// LS5. Harga basi: harga dan Ubah diredupkan.
  final bool redup;

  final BarisPemindai baris;
  final List<double> lebar;

  static Widget _teks(
    String teks, {
    Color? warna,
    bool kanan = false,
    FontWeight? tebal,
  }) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: kanan ? Alignment.centerRight : Alignment.centerLeft,
    child: Text(
      teks,
      maxLines: 1,
      softWrap: false,
      style: ZyText.isiTabelAngka.copyWith(color: warna, fontWeight: tebal),
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = baris;
    final kategori = b.kategoriTampil;
    final stoch = b.stochK;
    final isi = <Widget>[
      _teks(labelKode(b.kode), tebal: FontWeight.w600),
      // Kosong = bukan saham Broker (ya/tidak, bukan data yang hilang).
      _teks(b.adaB ? 'B' : '', warna: ZyColors.warn, tebal: FontWeight.w600),
      _teks(
        b.tutup == null
            ? teksKosong
            : '${belumTerambil ? '${FreshnessStatus.sebagian.ikon} ' : ''}'
                  '${formatHargaKode(b.kode, b.tutup)}',
        warna: belumTerambil || redup ? ZyColors.dim : null,
        kanan: true,
      ),
      _teks(
        teksPersenArah(b.ubahPct),
        warna: belumTerambil || redup ? ZyColors.dim : warnaArah(b.ubahPct),
        kanan: true,
      ),
      _teks(
        teksPersenArah(b.vsMa20Pct),
        warna: warnaArah(b.vsMa20Pct),
        kanan: true,
      ),
      _teks(
        teksPersenArah(b.vsMa50Pct),
        warna: warnaArah(b.vsMa50Pct),
        kanan: true,
      ),
      _teks(
        stoch == null ? teksKosong : formatDesimal(stoch, 1),
        warna: stoch == null
            ? null
            : (stoch > 80
                  ? ZyColors.down
                  : (stoch < 20 ? ZyColors.up : null)),
        kanan: true,
      ),
      _teks(
        b.volumeRasio == null
            ? teksKosong
            : '${formatDesimal(b.volumeRasio!, 1)}×',
        kanan: true,
      ),
      TagSinyal(sinyal: b.sinyal),
      switch (b.jenuh?.kondisi) {
        null => _kosong,
        final kondisi => Align(
          alignment: Alignment.centerLeft,
          // Dibacakan katanya saja: ◆ di app juga berarti "netral" (JB10).
          child: Semantics(
            container: true,
            label: kondisi.kata,
            excludeSemantics: true,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: TagJenuh(kondisi),
            ),
          ),
        ),
      },
      _SelKategori(kategori: kategori?.big),
      _SelKategori(kategori: kategori?.ritel),
      _SelPerhatian(alasan: b.alasan),
    ];
    return ZyFocusable(
      key: Key('dd-baris-${b.kode}'),
      radius: 0,
      anakTetapTerbaca: true,
      semanticLabel: 'Buka ${labelKode(b.kode)} di Detail saham',
      onTap: () => bukaDetailSaham(context, ref, b.kode),
      builder: (context, hover, fokus) => Container(
        height: PanelPemindai.tinggiBaris,
        padding: const EdgeInsets.only(left: 12),
        decoration: BoxDecoration(
          color: hover ? ZyColors.rowSel : null,
          border: const Border(bottom: BorderSide(color: ZyColors.rowLine)),
        ),
        child: Row(
          children: [
            for (final (i, w) in isi.indexed)
              SizedBox(
                width: lebar[i],
                child: Padding(
                  padding: EdgeInsets.only(left: i >= 8 ? _jarakTeks : 0),
                  child: w,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
