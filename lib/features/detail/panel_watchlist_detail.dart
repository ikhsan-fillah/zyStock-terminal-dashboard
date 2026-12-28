import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/format_angka.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../core/watchlist/riwayat.dart';
import '../../core/watchlist/universe.dart';
import '../../data/repositories/providers.dart';
import '../../ui/komponen/penanda_jenuh.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_focusable.dart';
import '../../ui/komponen/zy_pas.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_sparkline.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../../bersama/saham_terpilih.dart';
import '../ihsg/data_pemindai.dart' show kondisiSahamProvider;
import '../orbit/penanda_orbit.dart';
import '../utama/data_utama.dart';
import '../utama/ringkasan_harga.dart';
import '../utama/teks_ubah.dart';
import '../watchlist/data_universe.dart';
import '../watchlist/form_tambah.dart';
import '../watchlist/tambah_watchlist.dart';

/// Lebar panel saham Detail. USULAN (WL7): 256 dilebarkan menjadi 276 untuk
/// kolom bintang, supaya kolom Tutup tidak menyempit.
const double lebarWatchlistDetail = 276;

// Kolom penanda Orbit (_kTanda) diambil dari kode dan grafik mini, supaya
// kolom Tutup tidak menyempit.
// JB16: kolom kode 42 (dari 34) untuk simbol jenuh bawah, grafik mini 30
// (dari 38); kolom lain tidak bergeser.
const double _kKode = 42;
const double _kSpark = 30;
const double _kTanda = 22;
const double _kUbah = 66;
const double _kBintang = 20;
const double _kB = 24;
const double _kHapus = 20;

/// Panel saham di halaman Detail (N4, WL5). Urutan: judul + "+ Tambah", chip
/// Semua/Watchlist/Broker, pesan galat, lalu tabel. IHSG tidak ada di sini
/// (K8: tidak).
///
/// Satu-satunya tombol sembunyi ada di judul saham pada chart, bukan di panel.
class PanelWatchlistDetail extends ConsumerStatefulWidget {
  /// Membuat panel.
  const PanelWatchlistDetail({super.key});

  @override
  ConsumerState<PanelWatchlistDetail> createState() => _PanelState();
}

class _PanelState extends ConsumerState<PanelWatchlistDetail> {
  bool _formTerbuka = false;
  String? _galat;
  String? _sibukKode;

  Future<void> _ubahB(BarisUniverse baris, List<BarisUniverse> daftar) async {
    if (_sibukKode != null) return;
    if (!baris.adaB && !bolehTambahB(daftar)) {
      setState(() => _galat = pesanBatasB);
      return;
    }
    final repo = ref.read(watchlistRepositoryProvider);
    setState(() {
      _sibukKode = baris.kode;
      _galat = null;
    });
    try {
      // Saham universe yang belum punya baris watchlist ditambahkan dulu.
      if (!baris.diWatchlist) await repo.tambah(baris.kode);
      await repo.ubahBroker(baris.kode, nilai: !baris.adaB);
    } catch (e) {
      if (!mounted) return;
      setState(() => _galat = pesanGalatTulis(e));
    } finally {
      if (mounted) {
        // Juga saat gagal: tambah mungkin sudah tersimpan sebelum galat.
        ref.invalidate(watchlistProvider);
        setState(() => _sibukKode = null);
      }
    }
  }

  /// WL3, WL7, WL8. Hanya mengubah `pilihan`; saham di chart tidak berganti.
  Future<void> _ubahPilihan(BarisUniverse baris) async {
    if (_sibukKode != null) return;
    final repo = ref.read(watchlistRepositoryProvider);
    setState(() {
      _sibukKode = baris.kode;
      _galat = null;
    });
    try {
      if (!baris.diWatchlist) await repo.tambah(baris.kode);
      await repo.ubahPilihan(baris.kode, nilai: !baris.adaWatchlist);
    } catch (e) {
      if (!mounted) return;
      setState(() => _galat = pesanGalatTulis(e));
    } finally {
      if (mounted) {
        ref.invalidate(watchlistProvider);
        setState(() => _sibukKode = null);
      }
    }
  }

  /// USULAN (WL9): saham yang ditambahkan saat chip Watchlist terbuka langsung
  /// diberi bintang. Bila gagal, sahamnya tetap ada dan galatnya ditampilkan.
  Future<void> _bintangiBaru(String kode) async {
    if (ref.read(filterUniverseAktifProvider) != FilterUniverse.watchlist) {
      return;
    }
    setState(() => _galat = null);
    try {
      await ref
          .read(watchlistRepositoryProvider)
          .ubahPilihan(kode, nilai: true);
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _galat =
            '$kode sudah ditambahkan, tetapi bintang gagal: '
            '${pesanGalatTulis(e)}',
      );
    }
  }

  Future<void> _hapus(BarisUniverse baris) async {
    if (_sibukKode != null) return;
    final repo = ref.read(watchlistRepositoryProvider);
    setState(() {
      _sibukKode = baris.kode;
      _galat = null;
    });
    try {
      await repo.nonaktifkan(baris.kode);
      if (!mounted) return;
      ref.invalidate(watchlistProvider);
    } catch (e) {
      if (!mounted) return;
      setState(() => _galat = pesanGalatTulis(e));
    } finally {
      if (mounted) setState(() => _sibukKode = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(daftarUniverseProvider);
    final filter = ref.watch(filterUniverseAktifProvider);
    final daftar = async.value;
    // WL2. Belum terbaca dianggap ada, supaya tidak berkedip "-".
    final adaKolom = daftar == null || kolomPilihanAda(daftar);
    // Kolom × hanya disediakan bila ada baris yang bisa dibatalkan.
    final ruangHapus =
        daftar != null &&
        saringUniverse(daftar, filter).any((b) => b.bolehDihapus);
    return ZyPanel(
      judul: 'Saham',
      aksi: ZyButton(
        label: '+ Tambah',
        kecil: true,
        selected: _formTerbuka,
        semanticLabel: 'Tambah saham',
        onPressed: () => setState(() => _formTerbuka = !_formTerbuka),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_formTerbuka)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: FormTambahWatchlist(
                sesudahDitambah: _bintangiBaru,
                onSelesai: () {
                  ref.invalidate(universeMentahProvider);
                  setState(() => _formTerbuka = false);
                },
              ),
            ),
          if (daftar != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              // WL5. Tiga chip selalu satu baris; hanya diperkecil bila
              // angkanya kelak tidak muat, tidak pernah terpotong.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    for (final f in FilterUniverse.values)
                      ZyButton(
                        label: labelChip(f, daftar),
                        kecil: true,
                        rapat: true,
                        selected: filter == f,
                        onPressed: f == FilterUniverse.watchlist && !adaKolom
                            ? null
                            : () => ref
                                  .read(filterUniverseProvider.notifier)
                                  .pilih(f),
                      ),
                  ],
                ),
              ),
            ),
          if (_galat != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  '✕ $_galat',
                  style: ZyText.catatan.copyWith(color: ZyColors.down),
                ),
              ),
            ),
          _Header(ruangHapus: ruangHapus),
          ...async.when(
            loading: () => const [
              Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('Memuat daftar saham…', style: ZyText.catatan),
              ),
            ],
            error: (_, _) => const [
              Padding(
                padding: EdgeInsets.only(top: 8),
                child: ZyEmptyState(
                  judul: 'Daftar saham gagal dibaca',
                  penjelasan: 'Daftar saham tidak bisa dibaca.',
                  tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
                ),
              ),
            ],
            data: (semua) {
              final tampil = saringUniverse(semua, filter);
              if (tampil.isEmpty) {
                // WL11.
                final (judulKosong, sebab) = switch (filter) {
                  FilterUniverse.watchlist => (
                    'Watchlist masih kosong',
                    'Tekan ☆ pada saham di daftar Semua.',
                  ),
                  FilterUniverse.b => (
                    'Belum ada saham broker',
                    'Tekan B pada saham mana pun, paling banyak '
                        '$maksBrokerWatchlist.',
                  ),
                  FilterUniverse.semua => (
                    'Tidak ada saham',
                    'Belum ada saham yang datanya diambil.',
                  ),
                };
                return [
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: ZyEmptyState(
                      judul: judulKosong,
                      penjelasan: sebab,
                      status: FreshnessStatus.kosong,
                    ),
                  ),
                ];
              }
              return [
                for (final b in tampil)
                  BarisWatchlistDetail(
                    baris: b,
                    ruangHapus: ruangHapus,
                    sibuk: _sibukKode == b.kode,
                    onB: () => _ubahB(b, semua),
                    onBintang: () => _ubahPilihan(b),
                    bintangMenunggu: !adaKolom,
                    onHapus: () => _hapus(b),
                  ),
              ];
            },
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.ruangHapus});

  final bool ruangHapus;

  @override
  Widget build(BuildContext context) {
    const gaya = ZyText.catatan;
    return Container(
      height: 22,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ZyColors.line)),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: _kKode,
            child: Text('Kode', style: gaya),
          ),
          const SizedBox(
            width: _kSpark,
            child: Text('20h', style: gaya),
          ),
          // Kolom penanda Orbit tanpa judul: terlalu sempit untuk teks. Isinya
          // dijelaskan tooltip dan label pembaca layar di tiap sel.
          const Tooltip(
            message:
                'Tanda Orbit: ▲ Big akum., ▼ Big dist., ↗ sinyal naik, '
                '↘ sinyal turun (sinyal: aturan awal, belum di-backtest)',
            child: SizedBox(
              width: _kTanda,
              child: Text('', style: gaya),
            ),
          ),
          const Expanded(
            child: Text('Tutup', style: gaya, textAlign: TextAlign.right),
          ),
          const SizedBox(
            width: _kUbah,
            child: Text('Ubah', style: gaya, textAlign: TextAlign.right),
          ),
          // Kolom bintang tanpa judul, seperti kolom penanda Orbit.
          const SizedBox(width: _kBintang),
          const SizedBox(
            width: _kB,
            child: Text('B', style: gaya, textAlign: TextAlign.center),
          ),
          if (ruangHapus) const SizedBox(width: _kHapus),
        ],
      ),
    );
  }
}

/// Satu baris saham Detail: kode, grafik mini 20 hari, tutup, ubah, tombol
/// bintang (WL7), tombol B, dan × (hanya untuk saham backfill).
class BarisWatchlistDetail extends ConsumerWidget {
  /// Membuat baris.
  const BarisWatchlistDetail({
    required this.baris,
    required this.onB,
    required this.onBintang,
    required this.onHapus,
    this.bintangMenunggu = false,
    this.sibuk = false,
    this.ruangHapus = true,
    super.key,
  });

  /// Data baris.
  final BarisUniverse baris;

  /// Klik tombol B.
  final VoidCallback onB;

  /// Klik ×.
  final VoidCallback onHapus;

  /// Klik bintang.
  final VoidCallback onBintang;

  /// WL2. Kolom `pilihan` belum ada di database: bintang mati.
  final bool bintangMenunggu;

  /// Sedang menulis (tombol dinonaktifkan).
  final bool sibuk;

  /// Sediakan kolom ×. Panel mematikannya bila tidak ada baris yang bisa
  /// dibatalkan, supaya kolom Tutup cukup untuk harga lima dan enam digit.
  final bool ruangHapus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = baris.kode;
    final terpilih = ref.watch(sahamTerpilihProvider) == kode;
    final backfill = baris.backfill;
    final bar = backfill ? null : ref.watch(barUtamaProvider(kode)).value;
    final ringkasan = bar == null ? null : RingkasanHarga.dariBar(kode, bar);
    final semua =
        bar?.map((b) => b.close).whereType<double>().toList() ??
        const <double>[];
    final penutupan = semua.length > 20
        ? semua.sublist(semua.length - 20)
        : semua;
    final nama = labelKode(kode);
    // JB16: dari data server; tanpa kondisi atau tanpa data dibiarkan kosong
    // (penanda, bukan nilai).
    final kondisi = ref.watch(kondisiSahamProvider(kode));
    final harga = backfill
        ? 'riwayat belum cukup, backfill'
        : ringkasan == null
        ? 'tidak ada data'
        : 'tutup ${formatHargaKode(kode, ringkasan.tutup)}';

    return ZyFocusable(
      selected: terpilih,
      radius: 3,
      anakTetapTerbaca: true,
      semanticLabel:
          '$nama, $harga${baris.adaB ? ', ikut koleksi broker' : ''}'
          '${kondisi == null ? '' : ', jenuh bawah ${kondisi.kata}'}'
          '${terpilih ? ', terpilih' : ''}',
      onTap: () => ref.read(sahamTerpilihProvider.notifier).pilih(kode),
      builder: (context, hover, fokus) => Container(
        height: 26,
        decoration: BoxDecoration(
          color: terpilih
              ? ZyColors.rowSel
              : (hover ? ZyColors.panel : Colors.transparent),
          border: const Border(bottom: BorderSide(color: ZyColors.rowLine)),
        ),
        child: Row(
          children: [
            SizedBox(
              key: ValueKey('kode-$kode'),
              width: _kKode,
              child: ExcludeSemantics(
                child: Row(
                  children: [
                    Text(
                      nama,
                      maxLines: 1,
                      softWrap: false,
                      style: ZyText.isiTabelAngka.copyWith(
                        fontWeight: terpilih
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                    if (kondisi != null) ...[
                      const SizedBox(width: 2),
                      // Kode tidak boleh terpotong: simbol yang mengecil.
                      Flexible(child: ZyPas(child: PenandaJenuh(kondisi))),
                    ],
                  ],
                ),
              ),
            ),
            ExcludeSemantics(
              child: SizedBox(
                key: ValueKey('grafik-$kode'),
                width: _kSpark,
                child: backfill
                    ? ZyPas(
                        child: Text(
                          'backfill',
                          maxLines: 1,
                          softWrap: false,
                          style: ZyText.catatan.copyWith(
                            color: ZyColors.warn,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                    : penutupan.length >= 2
                    ? ZySparkline(
                        nilai: penutupan,
                        semanticLabel: 'Grafik mini 20 hari $nama',
                        lebar: _kSpark - 4,
                      )
                    : const Text(teksKosong, style: ZyText.isiTabelAngka),
              ),
            ),
            ExcludeSemantics(
              child: PenandaOrbitRingkas(kode: kode, lebar: _kTanda),
            ),
            Expanded(
              key: ValueKey('tutup-$kode'),
              child: ExcludeSemantics(
                child: ZyPas(
                  rata: Alignment.centerRight,
                  child: Text(
                    ringkasan == null
                        ? teksKosong
                        : formatHargaKode(kode, ringkasan.tutup),
                    maxLines: 1,
                    softWrap: false,
                    style: ZyText.isiTabelAngka,
                  ),
                ),
              ),
            ),
            ExcludeSemantics(
              child: SizedBox(
                width: _kUbah,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TeksUbah(ringkasan: ringkasan),
                ),
              ),
            ),
            SizedBox(
              width: _kBintang,
              child: Center(
                child: _TombolBintang(
                  key: ValueKey('bintang-$kode'),
                  nama: nama,
                  ada: baris.adaWatchlist,
                  menunggu: bintangMenunggu,
                  onPressed: sibuk || bintangMenunggu ? null : onBintang,
                ),
              ),
            ),
            SizedBox(
              width: _kB,
              child: Center(
                child: _TombolB(
                  key: ValueKey('b-$kode'),
                  nama: nama,
                  adaB: baris.adaB,
                  onPressed: sibuk ? null : onB,
                ),
              ),
            ),
            if (ruangHapus || baris.bolehDihapus)
              SizedBox(
                width: _kHapus,
                child: baris.bolehDihapus
                    ? Semantics(
                        button: true,
                        label: 'Batalkan $nama dari watchlist',
                        excludeSemantics: true,
                        onTap: sibuk ? null : onHapus,
                        child: Tooltip(
                          message: 'Batalkan (masih backfill)',
                          child: InkWell(
                            onTap: sibuk ? null : onHapus,
                            child: const Center(
                              child: Text('×', style: ZyText.isiTabelAngka),
                            ),
                          ),
                        ),
                      )
                    : null,
              ),
          ],
        ),
      ),
    );
  }
}

/// WL7. Bintang 20 x 18: ★ ada di Watchlist, ☆ tidak (bentuk, bukan warna
/// saja). USULAN.
class _TombolBintang extends StatelessWidget {
  const _TombolBintang({
    super.key,
    required this.nama,
    required this.ada,
    required this.menunggu,
    required this.onPressed,
  });

  final String nama;
  final bool ada;
  final bool menunggu;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final label = ada
        ? 'Keluarkan $nama dari Watchlist'
        : 'Masukkan $nama ke Watchlist';
    return Semantics(
      button: true,
      enabled: onPressed != null,
      toggled: ada,
      label: label,
      excludeSemantics: true,
      onTap: onPressed,
      child: Tooltip(
        message: menunggu ? 'Menunggu pembaruan database' : label,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: 20,
            height: 18,
            child: Center(
              child: Text(
                ada ? '★' : '☆',
                style: ZyText.isiTabelAngka.copyWith(
                  color: ada ? ZyColors.accent : ZyColors.mute,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kotak B 20 x 18: huruf B di tengah. Status selalu dengan teks ("B" atau
/// "·"), bukan warna saja.
class _TombolB extends StatelessWidget {
  const _TombolB({
    super.key,
    required this.nama,
    required this.adaB,
    required this.onPressed,
  });

  final String nama;
  final bool adaB;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: adaB,
      label: adaB ? 'Lepas penanda broker $nama' : 'Beri penanda broker $nama',
      excludeSemantics: true,
      onTap: onPressed,
      child: Tooltip(
        message: adaB ? 'Lepas B' : 'Beri B',
        child: InkWell(
          onTap: onPressed,
          child: Container(
            width: 20,
            height: 18,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.all(color: adaB ? ZyColors.accent : ZyColors.line),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Text(
              adaB ? 'B' : '·',
              style: ZyText.isiTabelAngka.copyWith(
                color: adaB ? ZyColors.accent : ZyColors.mute,
                fontWeight: adaB ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
