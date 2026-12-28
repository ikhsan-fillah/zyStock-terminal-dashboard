import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/broker/kategori_broker.dart' show ArahKategori;
import '../../core/broker/perhatian.dart' show AlasanPerhatian;
import '../../core/format/format_angka.dart';
import '../../core/format/perubahan.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/pemindai/daftar_jenuh.dart';
import '../../core/pemindai/pemindai.dart';
import '../../core/pemindai/sinyal.dart';
import '../../core/status/freshness_status.dart';
import '../../core/watchlist/universe.dart' show kolomPilihanAda;
import '../../ui/komponen/penanda_jenuh.dart';
import '../../ui/komponen/zy_button.dart';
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
import '../watchlist/data_universe.dart';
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

/// Panel Pemindai saham: judul kolom bisa diklik untuk mengurutkan, chip
/// filter, dan kolom cari kode (dibagi dengan Peta panas). Tanpa pemilih
/// rentang (keputusan 22 Nov). Saham tanpa B menulis "-" untuk Big player dan
/// Ritel.
class PanelPemindai extends ConsumerWidget {
  /// Membuat panel.
  const PanelPemindai({super.key});

  /// Tinggi baris.
  static const double tinggiBaris = 26;

  /// Baris yang terlihat tanpa menggulir (permintaan Ikhsan 23 Nov: 20).
  /// Sisanya digulir di dalam panel.
  static const int barisTerlihat = 20;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(barisPemindaiProvider);
    final filter = ref.watch(filterPemindaiProvider);
    final cari = ref.watch(cariKodeProvider);
    final urutan = ref.watch(urutanPemindaiProvider);
    final semua = data.value;
    final tampil = semua == null
        ? const <BarisPemindai>[]
        : saringDanUrut(semua, filter: filter, cari: cari, urutan: urutan);
    return ZyPanel(
      tinggiJudul: ZyPanel.tinggiJudulPemindai,
      gayaJudul: ZyText.judulPanelBesar,
      judul: 'Pemindai saham',
      aksi: semua == null || semua.isEmpty
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'klik judul kolom untuk mengurutkan',
                  style: ZyText.catatan,
                ),
                const SizedBox(width: 12),
                Text(
                  teksNdariN(tampil.length, semua.length),
                  style: ZyText.catatan,
                  key: const ValueKey('jumlah-pemindai'),
                ),
              ],
            ),
      child: data.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(8),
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
              const _BarFilter(),
              const SizedBox(height: 6),
              // JB18. Chip "Jenuh bawah" mengganti tabelnya.
              if (filter == FilterPemindai.jenuh)
                TabelJenuh(semua: daftar)
              else ...[
                // Lurus dengan daftar, yang selalu menyisihkan ruang bilah.
                Padding(
                  padding: const EdgeInsets.only(right: ZyScrollBehavior.ruang),
                  child: _Header(urutan: urutan),
                ),
                SizedBox(
                  height: barisTerlihat * tinggiBaris,
                  child: tampil.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(8),
                          child: Text(
                            'Tidak ada saham yang cocok.',
                            style: ZyText.catatan,
                          ),
                        )
                      : RuangGulirTetap(
                          child: ListView.builder(
                            itemCount: tampil.length,
                            itemExtent: tinggiBaris,
                            itemBuilder: (_, i) => _Baris(baris: tampil[i]),
                          ),
                        ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _BarFilter extends ConsumerWidget {
  const _BarFilter();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(filterPemindaiProvider);
    // JB18. Jumlah di chip sama dengan strip "Hari ini"; tanpa data "-".
    final r = ringkasJenuh(ref.watch(barisPemindaiProvider).value ?? const []);
    final chipJenuh =
        '◇ ${FilterPemindai.jenuh.label} '
        '${r.ada ? formatInt(r.jumlah) : teksKosong}';
    // WL2. Kolom `pilihan` belum ada: chip Watchlist "-" dan mati.
    final universe = ref.watch(daftarUniverseProvider).value;
    final adaKolom = universe == null || kolomPilihanAda(universe);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Wrap(
            spacing: 4,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final f in FilterPemindai.values)
                ZyButton(
                  label: switch (f) {
                    FilterPemindai.jenuh => chipJenuh,
                    FilterPemindai.watchlist when !adaKolom =>
                      '${f.label} $teksKosong',
                    _ => f.label,
                  },
                  kecil: true,
                  selected: filter == f,
                  onPressed: f == FilterPemindai.watchlist && !adaKolom
                      ? null
                      : () =>
                            ref.read(filterPemindaiProvider.notifier).pilih(f),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        const SizedBox(width: 180, child: KolomCariKode()),
      ],
    );
  }
}

/// Kolom cari kode yang dibagi Pemindai dan Peta panas.
class KolomCariKode extends ConsumerStatefulWidget {
  /// Membuat kolom.
  const KolomCariKode({super.key});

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
      controller: _c,
      onChanged: (t) => ref.read(cariKodeProvider.notifier).isi(t),
    );
  }
}

const List<(KolomPemindai, int)> _lebar = [
  (KolomPemindai.kode, 8),
  (KolomPemindai.b, 4),
  (KolomPemindai.tutup, 9),
  (KolomPemindai.ubah, 11),
  (KolomPemindai.vsMa20, 11),
  (KolomPemindai.vsMa50, 11),
  (KolomPemindai.stoch, 10),
  (KolomPemindai.volume, 8),
  (KolomPemindai.sinyal, 14),
];

class _Header extends ConsumerWidget {
  const _Header({required this.urutan});

  final UrutanPemindai urutan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      height: 24,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ZyColors.line)),
      ),
      child: Row(
        children: [
          for (final (k, w) in _lebar)
            Expanded(
              flex: w,
              child: _Judul(
                kolom: k,
                aktif: urutan.kolom == k,
                naik: urutan.naik,
                kanan:
                    k != KolomPemindai.kode &&
                    k != KolomPemindai.b &&
                    k != KolomPemindai.sinyal,
                onTap: () => ref.read(urutanPemindaiProvider.notifier).klik(k),
              ),
            ),
          const _SelTeks(14, 'Big player', ZyText.catatan),
          const _SelTeks(14, 'Ritel', ZyText.catatan),
          const _SelTeks(18, 'Perhatian', ZyText.catatan),
        ],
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

/// Sel Sinyal: `↗ NAIK +4/6`, tooltip memuat tiap komponen. Belum ada: "-".
class _SelSinyal extends StatelessWidget {
  const _SelSinyal({required this.sinyal});

  final SinyalSaham? sinyal;

  @override
  Widget build(BuildContext context) {
    final s = sinyal;
    if (s == null || !s.terhitung) {
      return const Padding(
        padding: EdgeInsets.only(left: 16),
        child: Text(teksKosong, maxLines: 1, style: ZyText.catatan),
      );
    }
    final warna = warnaSinyal(s.label);
    return Semantics(
      container: true,
      label: 'Sinyal ${s.teks}, belum di-backtest, bukan prediksi',
      excludeSemantics: true,
      child: Tooltip(
        message: s.tooltip,
        child: Align(
          alignment: Alignment.centerLeft,
          child: Container(
            margin: const EdgeInsets.only(left: 16),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: warna.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(2),
            ),
            child: Text(
              s.teks,
              maxLines: 1,
              style: ZyText.isiTabelAngka.copyWith(color: warna, fontSize: 11),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sel Perhatian: tiap alasan diberi latar berwarna supaya terbaca (kontras
/// dengan baris gelap). Akumulasi hijau dan distribusi merah (BIG maupun
/// RITEL); Stoch RSI dan ubah harian netral arah, jadi kuning. Teks dan
/// simbol selalu ikut: warna bukan satu-satunya penanda. Tanpa alasan: "-".
class _SelPerhatian extends StatelessWidget {
  const _SelPerhatian({required this.alasan});

  final List<AlasanPerhatian> alasan;

  @override
  Widget build(BuildContext context) {
    if (alasan.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(left: 16),
        child: Text(teksKosong, maxLines: 1, style: ZyText.catatan),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(left: 16),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final a in alasan)
                Container(
                  margin: const EdgeInsets.only(right: 4),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: _latar(a),
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: Text(
                    a.teks,
                    maxLines: 1,
                    style: ZyText.catatan.copyWith(
                      color: _huruf(a),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static Color _latar(AlasanPerhatian a) => switch (a.arah) {
    ArahKategori.akumulasi => ZyColors.tagSegarBg,
    ArahKategori.distribusi => ZyColors.tagNegBg,
    _ => ZyColors.tagSebagianBg,
  };

  static Color _huruf(AlasanPerhatian a) => switch (a.arah) {
    ArahKategori.akumulasi => ZyColors.tagSegarFg,
    ArahKategori.distribusi => ZyColors.tagNegFg,
    _ => ZyColors.tagSebagianFg,
  };
}

/// Sel teks rata kiri dengan jarak dari kolom angka di sebelah kirinya.
class _SelTeks extends StatelessWidget {
  const _SelTeks(this.flex, this.teks, this.gaya);

  final int flex;
  final String teks;
  final TextStyle gaya;

  @override
  Widget build(BuildContext context) => Expanded(
    flex: flex,
    child: Padding(
      padding: const EdgeInsets.only(left: 16),
      child: Text(teks, maxLines: 1, style: gaya),
    ),
  );
}

class _Judul extends StatelessWidget {
  const _Judul({
    required this.kolom,
    required this.aktif,
    required this.naik,
    required this.kanan,
    required this.onTap,
  });

  final KolomPemindai kolom;
  final bool aktif;
  final bool naik;
  final bool kanan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final panah = aktif ? (naik ? ' ▲' : ' ▼') : '';
    final arahKata = aktif ? (naik ? ', menaik' : ', menurun') : '';
    return ZyFocusable(
      radius: 2,
      selected: aktif,
      semanticLabel: 'Urutkan menurut ${kolom.label}$arahKata',
      onTap: onTap,
      builder: (context, hover, fokus) => Align(
        alignment: kanan ? Alignment.centerRight : Alignment.centerLeft,
        child: Text(
          '${kolom.label}$panah',
          maxLines: 1,
          style: ZyText.catatan.copyWith(
            color: aktif || hover ? ZyColors.text : ZyColors.dim,
            fontWeight: aktif ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris({required this.baris});

  final BarisPemindai baris;

  Widget _sel(int flex, String teks, {Color? warna, bool kanan = true}) =>
      Expanded(
        flex: flex,
        child: Text(
          teks,
          maxLines: 1,
          textAlign: kanan ? TextAlign.right : TextAlign.left,
          style: ZyText.isiTabelAngka.copyWith(color: warna),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final b = baris;
    final k = b.kategoriTampil;
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
      ),
      child: Row(
        children: [
          // JB18. Pada filter lain, simbol tampil di samping kode.
          Expanded(
            flex: 8,
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    labelKode(b.kode),
                    maxLines: 1,
                    softWrap: false,
                    style: ZyText.isiTabelAngka,
                  ),
                ),
                if (b.jenuh?.kondisi case final kondisi?) ...[
                  const SizedBox(width: 4),
                  PenandaJenuh(kondisi),
                ],
              ],
            ),
          ),
          _sel(4, b.adaB ? 'B' : '·', kanan: false),
          _sel(
            9,
            b.tutup == null ? teksKosong : formatHargaKode(b.kode, b.tutup),
          ),
          _sel(11, teksPersenArah(b.ubahPct), warna: warnaArah(b.ubahPct)),
          _sel(11, teksPersenArah(b.vsMa20Pct), warna: warnaArah(b.vsMa20Pct)),
          _sel(11, teksPersenArah(b.vsMa50Pct), warna: warnaArah(b.vsMa50Pct)),
          _sel(10, b.stochK == null ? teksKosong : formatDesimal(b.stochK!, 1)),
          _sel(
            8,
            b.volumeRasio == null
                ? teksKosong
                : '${formatDesimal(b.volumeRasio!, 2)}×',
          ),
          Expanded(flex: 14, child: _SelSinyal(sinyal: b.sinyal)),
          _SelTeks(14, k == null ? teksKosong : k.big.teks, ZyText.catatan),
          _SelTeks(14, k == null ? teksKosong : k.ritel.teks, ZyText.catatan),
          Expanded(flex: 18, child: _SelPerhatian(alasan: b.alasan)),
        ],
      ),
    );
  }
}
