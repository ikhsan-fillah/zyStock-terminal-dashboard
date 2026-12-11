/// Peta panas di HP (permintaan Ikhsan, REV12): ringkasan di tab IHSG dan
/// layar peta penuh. Satu ubin per saham, warna menurut ubah harian. Warna
/// bukan satu-satunya penanda: ikon arah, tanda +/−, dan kode tetap terlihat
/// (aturan f). Saham di watchlist dibingkai; saham ber-B diberi huruf B.
/// Sektor disembunyikan sampai tabel sektor terisi (K19).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/format_angka.dart';
import '../../core/seluler/peta_seluler.dart';
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../core/watchlist/universe.dart' show BarisUniverse;
import '../../data/seluler/lapisan_cache.dart' show JenisGagal, jenisGagal;
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/penanda_arah.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../ihsg/data_pemindai.dart' show barisPemindaiProvider;
import '../watchlist/data_universe.dart' show daftarUniverseProvider;
import 'komponen_ihsg.dart';
import 'panel_ihsg.dart' show KartuGagalMuat;
import 'panel_saring_ihsg.dart' show bukaDetail;
import 'rute_seluler.dart';

/// Daftar peta untuk tab IHSG dan layar penuh. Angka harian dari server (K3)
/// digabung dengan keanggotaan watchlist aktif dari daftar universe.
final petaSelulerProvider = Provider<AsyncValue<List<BarisPetaSeluler>>>((ref) {
  final harian = ref.watch(barisPemindaiProvider);
  final universe =
      ref.watch(daftarUniverseProvider).value ?? const <BarisUniverse>[];
  final diWatchlist = {
    for (final u in universe)
      if (u.diWatchlist) u.kode,
  };
  return harian.whenData(
    (daftar) => [
      for (final b in daftar)
        BarisPetaSeluler(
          kode: b.kode,
          tanggal: b.tanggal,
          tutup: b.tutup,
          ubahPct: b.ubahPct,
          adaB: b.adaB,
          diWatchlist: diWatchlist.contains(b.kode),
        ),
    ],
  );
});

/// Filter chip peta.
class FilterPetaSelulerNotifier extends Notifier<FilterPetaSeluler> {
  @override
  FilterPetaSeluler build() => FilterPetaSeluler.semua;

  /// Mengganti filter.
  void pilih(FilterPetaSeluler f) => state = f;
}

/// Filter peta yang aktif.
final filterPetaSelulerProvider =
    NotifierProvider<FilterPetaSelulerNotifier, FilterPetaSeluler>(
      FilterPetaSelulerNotifier.new,
    );

/// Urutan peta.
class UrutPetaSelulerNotifier extends Notifier<UrutPetaSeluler> {
  @override
  UrutPetaSeluler build() => UrutPetaSeluler.ubahTertinggi;

  /// Mengganti urutan.
  void pilih(UrutPetaSeluler u) => state = u;
}

/// Urutan peta yang aktif.
final urutPetaSelulerProvider =
    NotifierProvider<UrutPetaSelulerNotifier, UrutPetaSeluler>(
      UrutPetaSelulerNotifier.new,
    );

/// Teks cari kode di peta.
class CariPetaSelulerNotifier extends Notifier<String> {
  @override
  String build() => '';

  /// Mengisi teks cari.
  void isi(String teks) => state = teks;
}

/// Teks cari kode yang aktif.
final cariPetaSelulerProvider =
    NotifierProvider<CariPetaSelulerNotifier, String>(
      CariPetaSelulerNotifier.new,
    );

/// Kode ubin yang dipilih (null = belum ada).
class UbinPetaTerpilihNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  /// Memilih ubin.
  void pilih(String kode) => state = kode;
}

/// Ubin yang dipilih di peta.
final ubinPetaTerpilihProvider =
    NotifierProvider<UbinPetaTerpilihNotifier, String?>(
      UbinPetaTerpilihNotifier.new,
    );

/// Bagian peta panas di tab IHSG: bilah naik, datar, turun; delapan teratas
/// naik dan turun; tombol ke layar penuh.
class BagianPetaPanas extends ConsumerWidget {
  /// Membuat bagian.
  const BagianPetaPanas({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(petaSelulerProvider);
    final semua = data.value;
    final Widget isi;
    if (semua == null) {
      isi = _keadaanMuat(ref, data);
    } else if (semua.isEmpty) {
      isi = const KartuKeadaan(
        'Angka harian belum terambil. Tarik ke bawah untuk menyegarkan.',
        judul: 'Belum ada angka harian',
      );
    } else {
      isi = KartuSeluler(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _BilahRingkasan(ringkasanPeta(semua)),
            const SizedBox(height: 14),
            DuaKolom(
              kiri: _DaftarTeratas(
                judul: 'Naik terbesar',
                daftar: teratasNaik(semua),
                onBuka: (kode) => bukaDetail(context, ref, kode),
              ),
              kanan: _DaftarTeratas(
                judul: 'Turun terbesar',
                daftar: teratasTurun(semua),
                onBuka: (kode) => bukaDetail(context, ref, kode),
              ),
            ),
            const SizedBox(height: 14),
            TombolPil(
              label: 'Buka peta panas',
              lebarPenuh: true,
              onTekan: () => context.go(rutPetaSeluler),
            ),
          ],
        ),
      );
    }
    final tanggal = semua == null ? null : tanggalTerbaruPeta(semua);
    return BagianIhsg(
      judul: 'Peta panas',
      keterangan: semua == null
          ? null
          : [
              '${semua.length} saham',
              ?(tanggal == null ? null : tanggalSingkat(tanggal)),
            ].join(', '),
      child: isi,
    );
  }
}

/// Layar peta penuh: kepala, chip filter dan urutan, kolom cari, lalu ubin.
class LayarPetaPanas extends ConsumerWidget {
  /// Membuat layar.
  const LayarPetaPanas({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(petaSelulerProvider);
    final filter = ref.watch(filterPetaSelulerProvider);
    final urut = ref.watch(urutPetaSelulerProvider);
    final cari = ref.watch(cariPetaSelulerProvider);
    final terpilih = ref.watch(ubinPetaTerpilihProvider);
    final semua = data.value;
    final ubin = semua == null
        ? const <BarisPetaSeluler>[]
        : ubinPetaSeluler(semua, filter: filter, cari: cari, urut: urut);
    final pilih = terpilih == null || semua == null
        ? null
        : semua.where((b) => b.kode == terpilih).firstOrNull;
    final tanggal = semua == null ? null : tanggalTerbaruPeta(semua);
    final keterangan = semua == null
        ? '-'
        : tanggal == null
        ? 'Ubah harian'
        : 'Ubah harian, tutup ${tanggalSingkat(tanggal)}';

    final Widget isi;
    if (semua == null) {
      isi = _keadaanMuat(ref, data);
    } else if (semua.isEmpty) {
      isi = const KartuKeadaan(
        'Angka harian belum terambil. Tarik ke bawah untuk menyegarkan.',
        judul: 'Belum ada angka harian',
      );
    } else {
      // Sektor belum ditampilkan: tabel sektor masih kosong (K19).
      isi = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _HeroRingkasan(ringkasanPeta(semua)),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final f in FilterPetaSeluler.values)
                ChipPil(
                  label: '${f.label}  ${semua.where(f.lolos).length}',
                  terpilih: filter == f,
                  onTekan: () =>
                      ref.read(filterPetaSelulerProvider.notifier).pilih(f),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final u in UrutPetaSeluler.values)
                ChipPil(
                  label: u.label,
                  terpilih: urut == u,
                  onTekan: () =>
                      ref.read(urutPetaSelulerProvider.notifier).pilih(u),
                ),
            ],
          ),
          const SizedBox(height: 10),
          const _KolomCari(),
          const SizedBox(height: 12),
          Text(
            '${ubin.length} dari ${semua.length} saham',
            style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, batas) {
              if (ubin.isEmpty) {
                return Text(
                  'Tidak ada saham yang cocok.',
                  style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
                );
              }
              final kolom = jumlahKolomPeta(batas.maxWidth);
              final lebar =
                  (batas.maxWidth - jarakUbinPeta * (kolom - 1)) / kolom;
              return Wrap(
                spacing: jarakUbinPeta,
                runSpacing: jarakUbinPeta,
                children: [
                  for (final b in ubin)
                    _Ubin(
                      baris: b,
                      lebar: lebar,
                      dipilih: b.kode == terpilih,
                      onTekan: () => ref
                          .read(ubinPetaTerpilihProvider.notifier)
                          .pilih(b.kode),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          const _SkalaUbin(),
          if (pilih != null) ...[const SizedBox(height: 12), _Terpilih(pilih)],
        ],
      );
    }

    final media = MediaQuery.of(context);
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: WarnaSeluler.dasar,
        backgroundColor: WarnaSeluler.lavender,
        onRefresh: () async {
          ref.invalidate(barisPemindaiProvider);
          try {
            await ref.read(barisPemindaiProvider.future);
          } on Object {
            // Galat ditampilkan oleh layar; tidak perlu ditangani di sini.
          }
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            BentukSeluler.tepi,
            4,
            BentukSeluler.tepi,
            media.padding.bottom + BentukSeluler.tepi,
          ),
          children: [_Kepala(keterangan), const SizedBox(height: 16), isi],
        ),
      ),
    );
  }
}

/// Keadaan memuat atau gagal untuk peta. Gagal dibedakan offline dan lainnya.
Widget _keadaanMuat(WidgetRef ref, AsyncValue<List<BarisPetaSeluler>> data) {
  if (data.hasError && !data.isLoading) {
    return KartuGagalMuat(
      offline: jenisGagal(data.error!) == JenisGagal.offline,
      onCoba: () => ref.invalidate(barisPemindaiProvider),
    );
  }
  return const KartuTunggu();
}

/// Jarak antarubin.
const double jarakUbinPeta = 6;

/// Lebar dasar ubin; menentukan jumlah kolom.
const double lebarDasarUbinPeta = 84;

/// Jumlah kolom ubin yang muat pada [lebar] (paling sedikit tiga).
int jumlahKolomPeta(double lebar) {
  final n = ((lebar + jarakUbinPeta) / (lebarDasarUbinPeta + jarakUbinPeta))
      .floor();
  return n < 3 ? 3 : n;
}

/// Satu langkah skala warna ubin.
typedef LangkahUbin = ({Color latar, Color teks});

/// Sembilan langkah skala seperti di desain peta (PetaPanas): makin besar
/// perubahannya, makin terang. Hijau naik, merah turun, abu nol.
final List<LangkahUbin> skalaUbinPeta = [
  for (var i = 0; i < WarnaSeluler.skalaPetaLatar.length; i++)
    (
      latar: WarnaSeluler.skalaPetaLatar[i],
      teks: WarnaSeluler.skalaPetaTeks[i],
    ),
];

/// Warna ubin untuk [ubah]. Tanpa data (null) memakai latar netral dan teks
/// redup; nilainya tetap "-" di ubin (aturan d).
LangkahUbin warnaUbinPeta(double? ubah) {
  final u = bulatUbahPeta(ubah);
  if (u == null) {
    return (latar: WarnaSeluler.permukaan2, teks: WarnaSeluler.teks3);
  }
  final int i;
  if (u < 0) {
    i = u <= -5.5 ? 0 : (u <= -3.5 ? 1 : (u <= -1.5 ? 2 : 3));
  } else if (u == 0) {
    i = 4;
  } else {
    i = u < 1.5 ? 5 : (u < 3.5 ? 6 : (u < 5.5 ? 7 : 8));
  }
  return skalaUbinPeta[i];
}

/// Skala warna sembilan langkah dengan keterangan, di bawah peta.
class _SkalaUbin extends StatelessWidget {
  const _SkalaUbin();

  static const _label = [
    '≤ −5,5',
    '−3,5',
    '−1,5',
    '<0',
    '0',
    '>0',
    '+1,5',
    '+3,5',
    '≥ +5,5',
  ];

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        label:
            'Skala warna: merah untuk turun, hijau untuk naik, abu untuk nol. '
            'Makin terang, makin besar perubahannya.',
        child: ExcludeSemantics(
          child: Row(
            children: [
              for (var i = 0; i < skalaUbinPeta.length; i++)
                Expanded(
                  flex: i == 0 || i == skalaUbinPeta.length - 1 ? 13 : 10,
                  child: Container(
                    height: 28,
                    alignment: Alignment.center,
                    color: skalaUbinPeta[i].latar,
                    child: FittedBox(
                      child: Text(
                        _label[i],
                        style: HurufSeluler.isi(
                          11,
                          berat: FontWeight.w800,
                          warna: skalaUbinPeta[i].teks,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 6),
      Text(
        'Persen ubah harian. Makin terang, makin besar geraknya.',
        style: HurufSeluler.isi(12, warna: WarnaSeluler.teks3),
      ),
    ],
  );
}

/// Hero ringkasan pasar di layar penuh: jumlah naik besar, lalu turun dan
/// datar. Bilahnya membedakan bentuk (naik padat, datar pudar, turun garis),
/// jadi tidak bergantung pada warna saja.
class _HeroRingkasan extends StatelessWidget {
  const _HeroRingkasan(this.r);

  final RingkasanPeta r;

  @override
  Widget build(BuildContext context) {
    const dasar = WarnaSeluler.dasar;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: WarnaSeluler.lavender,
        borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Pasar hari ini, ${r.total} saham',
            style: HurufSeluler.isi(15, berat: FontWeight.w700, warna: dasar),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${r.naik}',
                style: HurufSeluler.judul(
                  56,
                  berat: FontWeight.w800,
                  warna: dasar,
                ),
              ),
              const SizedBox(width: 12),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'naik, ${r.turun} turun,\n${r.datar} datar',
                  style: HurufSeluler.isi(
                    15,
                    berat: FontWeight.w700,
                    warna: dasar,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 14,
            child: Row(
              children: [
                if (r.naik > 0)
                  Expanded(
                    flex: r.naik,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        color: dasar,
                        borderRadius: BorderRadius.all(Radius.circular(999)),
                      ),
                    ),
                  ),
                if (r.datar > 0)
                  Expanded(
                    flex: r.datar,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: dasar.withValues(alpha: 0.35),
                        borderRadius: const BorderRadius.all(
                          Radius.circular(999),
                        ),
                      ),
                    ),
                  ),
                if (r.turun > 0)
                  Expanded(
                    flex: r.turun,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(color: dasar, width: 2),
                        borderRadius: const BorderRadius.all(
                          Radius.circular(999),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Kepala extends StatelessWidget {
  const _Kepala(this.keterangan);

  final String keterangan;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      TombolBulat(
        ikon: JenisIkon.kembali,
        label: 'Kembali',
        onTekan: () =>
            context.canPop() ? context.pop() : context.go(rutIhsgSeluler),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Peta panas',
                style: HurufSeluler.isi(17, berat: FontWeight.w800),
              ),
            ),
            Text(
              keterangan,
              style: HurufSeluler.isi(
                13,
                berat: FontWeight.w600,
                warna: WarnaSeluler.teks3,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

/// Kolom cari kode. Teksnya disimpan di [cariPetaSelulerProvider].
class _KolomCari extends ConsumerStatefulWidget {
  const _KolomCari();

  @override
  ConsumerState<_KolomCari> createState() => _KolomCariState();
}

class _KolomCariState extends ConsumerState<_KolomCari> {
  late final TextEditingController _kendali;

  @override
  void initState() {
    super.initState();
    _kendali = TextEditingController(text: ref.read(cariPetaSelulerProvider));
  }

  @override
  void dispose() {
    _kendali.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _kendali,
    textCapitalization: TextCapitalization.characters,
    onChanged: ref.read(cariPetaSelulerProvider.notifier).isi,
    style: HurufSeluler.isi(16, warna: WarnaSeluler.teks),
    decoration: InputDecoration(
      isDense: true,
      filled: true,
      fillColor: WarnaSeluler.permukaan,
      hintText: 'Cari kode, mis. BBCA',
      hintStyle: HurufSeluler.isi(16, warna: WarnaSeluler.teks3),
      border: OutlineInputBorder(
        borderSide: BorderSide.none,
        borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    ),
  );
}

/// Ubin satu saham. Warna intensitasnya mengikuti besar ubah; ikon arah dan
/// persen tetap tampil di dalam ubin.
class _Ubin extends StatelessWidget {
  const _Ubin({
    required this.baris,
    required this.lebar,
    required this.dipilih,
    required this.onTekan,
  });

  final BarisPetaSeluler baris;
  final double lebar;
  final bool dipilih;
  final VoidCallback onTekan;

  @override
  Widget build(BuildContext context) {
    final b = baris;
    final arah = ArahHarga.dari(b.ubahPct);
    final warna = warnaUbinPeta(b.ubahPct);
    final latar = warna.latar;
    final BorderSide sisi;
    if (dipilih) {
      sisi = const BorderSide(color: WarnaSeluler.kunyit, width: 2.5);
    } else if (b.diWatchlist) {
      sisi = const BorderSide(color: WarnaSeluler.lavender, width: 2);
    } else {
      sisi = const BorderSide(color: WarnaSeluler.garis);
    }
    final label = [
      b.kode,
      if (arah != null)
        '${arah.kata} ${formatPersen(b.ubahPct, 2)}'
      else
        'ubah -',
      if (b.adaB) 'saham B',
      if (b.diWatchlist) 'watchlist',
      if (dipilih) 'dipilih',
    ].join(', ');

    return Semantics(
      button: true,
      selected: dipilih,
      label: label,
      excludeSemantics: true,
      onTap: onTekan,
      child: Material(
        color: latar,
        shape: RoundedRectangleBorder(
          side: sisi,
          borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTekan,
          child: SizedBox(
            width: lebar,
            height: 60,
            child: Padding(
              padding: const EdgeInsets.all(7),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          b.kode,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: HurufSeluler.isi(
                            13,
                            berat: FontWeight.w800,
                            warna: warna.teks,
                          ),
                        ),
                      ),
                      if (b.adaB)
                        Text(
                          'B',
                          style: HurufSeluler.isi(
                            11,
                            berat: FontWeight.w800,
                            warna: WarnaSeluler.kunyit,
                          ),
                        ),
                    ],
                  ),
                  Row(
                    children: [
                      if (arah != null) ...[
                        PenandaArah(arah, ukuran: 11, warna: WarnaSeluler.teks),
                        const SizedBox(width: 3),
                      ],
                      Expanded(
                        child: Text(
                          arah == null ? '-' : formatPersen(b.ubahPct, 2),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: HurufSeluler.isi(
                            12,
                            berat: FontWeight.w700,
                            warna: warna.teks,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ringkasan saham yang dipilih, dengan tombol ke Detail saham.
class _Terpilih extends ConsumerWidget {
  const _Terpilih(this.baris);

  final BarisPetaSeluler baris;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = baris;
    return KartuSeluler(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(b.kode, style: HurufSeluler.judul(24, berat: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(
            'Tutup ${formatHarga(b.tutup)}',
            style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
          ),
          const SizedBox(height: 4),
          TeksPerubahan(persen: b.ubahPct, ukuran: 15),
          const SizedBox(height: 12),
          TombolPil(
            label: 'Buka di Detail saham',
            lebarPenuh: true,
            onTekan: () => bukaDetail(context, ref, b.kode),
          ),
        ],
      ),
    );
  }
}

/// Bilah bertingkat naik, datar, turun, dan tanpa data, dengan hitungannya.
/// Setiap warna disertai teks atau ikon (aturan f).
class _BilahRingkasan extends StatelessWidget {
  const _BilahRingkasan(this.r);

  final RingkasanPeta r;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: SizedBox(
          height: 10,
          child: Row(
            children: [
              if (r.naik > 0)
                Expanded(
                  flex: r.naik,
                  child: const ColoredBox(color: WarnaSeluler.naik),
                ),
              if (r.datar > 0)
                Expanded(
                  flex: r.datar,
                  child: const ColoredBox(color: WarnaSeluler.teks3),
                ),
              if (r.turun > 0)
                Expanded(
                  flex: r.turun,
                  child: const ColoredBox(color: WarnaSeluler.turun),
                ),
              if (r.tanpaData > 0)
                Expanded(
                  flex: r.tanpaData,
                  child: const ColoredBox(color: WarnaSeluler.permukaan3),
                ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 14,
        runSpacing: 4,
        children: [
          _hitung(
            const PenandaArah(ArahHarga.naik, ukuran: 13),
            '${r.naik} naik',
          ),
          _hitung(null, '◆ ${r.datar} datar'),
          _hitung(
            const PenandaArah(ArahHarga.turun, ukuran: 13),
            '${r.turun} turun',
          ),
          if (r.tanpaData > 0) _hitung(null, '${r.tanpaData} tanpa data'),
        ],
      ),
    ],
  );

  Widget _hitung(Widget? ikon, String teks) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (ikon != null) ...[ikon, const SizedBox(width: 4)],
      Text(teks, style: HurufSeluler.isi(13, warna: WarnaSeluler.teks2)),
    ],
  );
}

/// Daftar singkat di bagian peta: kode, ikon arah, dan persen. Ketuk membuka
/// Detail saham.
class _DaftarTeratas extends StatelessWidget {
  const _DaftarTeratas({
    required this.judul,
    required this.daftar,
    required this.onBuka,
  });

  final String judul;
  final List<BarisPetaSeluler> daftar;
  final void Function(String kode) onBuka;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        judul,
        style: HurufSeluler.isi(
          13,
          berat: FontWeight.w700,
          warna: WarnaSeluler.teks3,
        ),
      ),
      const SizedBox(height: 6),
      if (daftar.isEmpty)
        Text('-', style: HurufSeluler.isi(14, warna: WarnaSeluler.teks2))
      else
        for (final b in daftar)
          _BarisTeratas(baris: b, onBuka: () => onBuka(b.kode)),
    ],
  );
}

class _BarisTeratas extends StatelessWidget {
  const _BarisTeratas({required this.baris, required this.onBuka});

  final BarisPetaSeluler baris;
  final VoidCallback onBuka;

  @override
  Widget build(BuildContext context) {
    final arah = ArahHarga.dari(baris.ubahPct);
    return InkWell(
      onTap: onBuka,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Expanded(
              child: Text(
                baris.kode,
                style: HurufSeluler.isi(14, berat: FontWeight.w700),
                // Kode saham tidak boleh terbelah di tengah kata (skala teks besar).
                maxLines: 1,
                softWrap: false,
              ),
            ),
            if (arah != null) ...[
              PenandaArah(arah, ukuran: 12),
              const SizedBox(width: 4),
            ],
            Text(
              formatPersen(baris.ubahPct, 2),
              style: HurufSeluler.isi(
                13,
                berat: FontWeight.w700,
                warna: arah?.warna ?? WarnaSeluler.teks2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
