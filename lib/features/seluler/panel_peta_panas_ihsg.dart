/// "Peta panas" di tab IHSG (UX2c): bar naik, datar, turun; delapan saham naik
/// dan delapan turun terbesar; legenda skala; tombol ke layar lengkap. Satu
/// kotak per saham dari snapshot Orbit, hanya dibaca (K3).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/format_angka.dart';
import '../../core/seluler/peta_panas.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/kotak_peta_panas.dart';
import '../../ui/tema_seluler/penanda_arah.dart';
import '../../ui/tema_seluler/warna_peta_panas.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../orbit/orbit_state.dart' show orbitSnapshotProvider;
import 'data_peta_panas.dart';
import 'komponen_ihsg.dart';
import 'lembar_intip.dart';
import 'panel_saring_ihsg.dart' show bukaDetail;
import 'rute_seluler.dart';
import 'mekar_seluler.dart';
import '../../core/seluler/waktu_wib.dart' show jamWib;

/// Kartu keadaan untuk status yang tidak punya angka, atau null.
Widget? kartuKeadaanPeta(FreshnessStatus status) => switch (status) {
  FreshnessStatus.dimatikan => const KartuKeadaan(
    'Sumber data ini sedang dimatikan.',
  ),
  FreshnessStatus.kosong => const KartuKeadaan(
    'Angka harian saham belum tersedia.',
  ),
  _ => null,
};

/// Bagian Peta panas di tab IHSG.
class BagianPetaPanas extends ConsumerWidget {
  /// Membuat bagian.
  const BagianPetaPanas({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dataPetaPanasProvider);
    final d = data.value;
    if (d == null) {
      return BagianIhsg(
        judul: 'Peta panas',
        child: data.hasError && !data.isLoading
            ? KartuKeadaan(
                'Peta panas gagal dimuat.',
                onCoba: () => ref.invalidate(orbitSnapshotProvider),
              )
            : const KartuTunggu(),
      );
    }
    final kartu = kartuKeadaanPeta(d.status);
    final tanggal = d.tanggal;
    final jam = d.jam;
    return BagianIhsg(
      judul: 'Peta panas',
      keterangan: jam != null
          ? 'harga ${jamWib(jam)}'
          : kartu != null || tanggal == null
          ? null
          : '${d.kotak.length} saham, ${tanggalSingkat(tanggal)}',
      status: d.status == FreshnessStatus.segar ? null : d.status,
      child:
          kartu ??
          (jam != null
              ? _RingkasSiang(
                  d.kotak,
                  redup: d.status == FreshnessStatus.basi,
                  onSemua: () => context.go(rutPetaPanasSeluler),
                )
              : null) ??
          IsiPetaPanas(
            d.kotak,
            redup: d.status == FreshnessStatus.basi,
            onBuka: (kode) => bukaDetail(context, ref, kode),
            onSemua: () => context.go(rutPetaPanasSeluler),
          ),
    );
  }
}

/// Ringkasan siang di tab IHSG (artboard 02): sembilan batang.
class _RingkasSiang extends StatelessWidget {
  const _RingkasSiang(this.kotak, {required this.redup, required this.onSemua});

  final List<KotakPeta> kotak;
  final bool redup;
  final VoidCallback onSemua;

  @override
  Widget build(BuildContext context) {
    final r = ringkasPeta(kotak);
    final judul = r.turun > r.naik
        ? '${r.turun} turun, ${r.naik} naik'
        : '${r.naik} naik, ${r.turun} turun';
    return Opacity(
      opacity: redup ? 0.6 : 1,
      child: KartuSeluler(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              button: true,
              label: '$judul, buka peta ${kotak.length} saham',
              excludeSemantics: true,
              onTap: onSemua,
              child: InkWell(
                onTap: onSemua,
                child: SizedBox(
                  height: BentukSeluler.sentuhMinimum,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          judul,
                          style: HurufSeluler.isi(16, berat: FontWeight.w800),
                        ),
                      ),
                      Text('›', style: HurufSeluler.judul(22)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            BatangPeta(hitungTingkat(kotak), tinta: WarnaSeluler.teks),
          ],
        ),
      ),
    );
  }
}

/// MP2. Label batang, urut [TingkatPetaPanas].
const List<String> labelBatangPeta = [
  '−5,5',
  '−3,5',
  '−1,5',
  '<0',
  '0',
  '>0',
  '1,5',
  '3,5',
  '5,5',
];

/// MP2, MP3. Sembilan batang. Dengan [onPilih], batang berisi bisa diketuk;
/// batang 0 tidak.
class BatangPeta extends StatelessWidget {
  /// Membuat batang.
  const BatangPeta(
    this.jumlah, {
    required this.tinta,
    this.pilih,
    this.onPilih,
    super.key,
  });

  /// Jumlah per tingkat.
  final List<int> jumlah;

  /// Warna angka.
  final Color tinta;

  /// Tingkat yang sedang menyaring.
  final TingkatPetaPanas? pilih;

  /// Ketuk batang.
  final ValueChanged<TingkatPetaPanas>? onPilih;

  @override
  Widget build(BuildContext context) {
    var maks = 1;
    for (final n in jumlah) {
      if (n > maks) maks = n;
    }
    final skala = MediaQuery.textScalerOf(context);
    final gaya = HurufSeluler.isi(11, berat: FontWeight.w700, warna: tinta);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final t in TingkatPetaPanas.values)
          Expanded(child: _batang(t, jumlah[t.index], maks, gaya, skala)),
      ],
    );
  }

  Widget _batang(
    TingkatPetaPanas t,
    int n,
    int maks,
    TextStyle gaya,
    TextScaler skala,
  ) {
    final aktif = onPilih != null && n > 0;
    Widget teks(String s) => SizedBox(
      height: skala.scale(16),
      child: FittedBox(fit: BoxFit.scaleDown, child: Text(s, style: gaya)),
    );
    return Semantics(
      container: true,
      button: aktif,
      selected: pilih == t,
      label: '$n saham ${t.keterangan}',
      excludeSemantics: true,
      onTap: aktif ? () => onPilih!(t) : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: aktif ? () => onPilih!(t) : null,
        child: Opacity(
          opacity: pilih == null || pilih == t ? 1 : 0.45,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                teks('$n'),
                const SizedBox(height: 4),
                Container(
                  height: n == 0 ? 4 : 10 + 74 * n / maks,
                  decoration: BoxDecoration(
                    color: t.latar,
                    borderRadius: BorderRadius.circular(n == 0 ? 2 : 8),
                  ),
                ),
                const SizedBox(height: 4),
                teks(labelBatangPeta[t.index]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Isi bagian untuk data yang ada.
class IsiPetaPanas extends StatelessWidget {
  /// Membuat isi.
  const IsiPetaPanas(
    this.kotak, {
    required this.redup,
    required this.onBuka,
    required this.onSemua,
    super.key,
  });

  /// Semua kotak.
  final List<KotakPeta> kotak;

  /// Data basi: kotak diredupkan.
  final bool redup;

  /// Membuka satu saham.
  final ValueChanged<String> onBuka;

  /// Membuka layar lengkap.
  final VoidCallback onSemua;

  @override
  Widget build(BuildContext context) {
    final ringkas = ringkasPeta(kotak);
    // USULAN (rangkuman 11 Des): delapan kotak per daftar.
    final naik = naikTerbesar(kotak);
    final turun = turunTerbesar(kotak);
    return Opacity(
      opacity: redup ? 0.6 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BarArahPeta(ringkas),
          const SizedBox(height: BentukSeluler.antarKartu),
          _Daftar('Naik terbesar', naik, 'Tidak ada saham yang naik.', onBuka),
          const SizedBox(height: BentukSeluler.antarKartu),
          _Daftar(
            'Turun terbesar',
            turun,
            'Tidak ada saham yang turun.',
            onBuka,
          ),
          const SizedBox(height: BentukSeluler.antarKartu),
          const LegendaPetaPanas(),
          const SizedBox(height: BentukSeluler.antarKartu),
          _TombolSemua(jumlah: kotak.length, onTekan: onSemua),
        ],
      ),
    );
  }
}

/// Bar proporsi naik, datar, turun beserta angkanya. Tanpa data tidak masuk
/// bar; jumlahnya ditulis terpisah bila ada.
class BarArahPeta extends StatelessWidget {
  /// Membuat bar.
  const BarArahPeta(this.ringkas, {super.key});

  /// Jumlah per arah.
  final RingkasanPeta ringkas;

  @override
  Widget build(BuildContext context) {
    final total = ringkas.naik + ringkas.datar + ringkas.turun;
    final gaya = HurufSeluler.isi(
      14,
      berat: FontWeight.w700,
      warna: WarnaSeluler.teks,
    );
    Widget butir(ArahHarga arah, int n, String kata) => MergeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PenandaArah(arah, ukuran: 16),
          const SizedBox(width: 4),
          Text('$kata ${formatInt(n)}', style: gaya),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 12,
            child: total == 0
                ? const ColoredBox(color: WarnaSeluler.permukaan3)
                : Row(
                    children: [
                      if (ringkas.turun > 0)
                        Expanded(
                          flex: ringkas.turun,
                          child: const ColoredBox(color: WarnaSeluler.turun),
                        ),
                      if (ringkas.datar > 0)
                        Expanded(
                          flex: ringkas.datar,
                          child: ColoredBox(
                            color: TingkatPetaPanas.datar.latar,
                          ),
                        ),
                      if (ringkas.naik > 0)
                        Expanded(
                          flex: ringkas.naik,
                          child: const ColoredBox(color: WarnaSeluler.naik),
                        ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 16,
          runSpacing: 6,
          children: [
            butir(ArahHarga.naik, ringkas.naik, 'Naik'),
            butir(ArahHarga.netral, ringkas.datar, 'Datar'),
            butir(ArahHarga.turun, ringkas.turun, 'Turun'),
            if (ringkas.tanpaData > 0)
              Text('Tanpa data ${formatInt(ringkas.tanpaData)}', style: gaya),
          ],
        ),
      ],
    );
  }
}

class _Daftar extends StatelessWidget {
  const _Daftar(this.judul, this.kotak, this.kosong, this.onBuka);

  final String judul;
  final List<KotakPeta> kotak;
  final String kosong;
  final ValueChanged<String> onBuka;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        header: true,
        child: Text(
          judul,
          style: HurufSeluler.isi(
            14,
            berat: FontWeight.w700,
            warna: WarnaSeluler.teks2,
          ),
        ),
      ),
      const SizedBox(height: 8),
      if (kotak.isEmpty)
        Text(kosong, style: HurufSeluler.isi(14, warna: WarnaSeluler.teks3))
      else
        GridKotakPeta(kotak, onBuka: onBuka),
    ],
  );
}

/// Kotak dalam kolom sama besar, tidak digulir sendiri.
class GridKotakPeta extends StatelessWidget {
  /// Membuat grid.
  const GridKotakPeta(this.kotak, {required this.onBuka, super.key});

  /// Isi.
  final List<KotakPeta> kotak;

  /// Membuka satu saham.
  final ValueChanged<String> onBuka;

  @override
  Widget build(BuildContext context) {
    final kolom = kolomPetaPanas(context);
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: kotak.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: kolom,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        mainAxisExtent: tinggiKotakPeta(context),
      ),
      itemBuilder: (_, i) => SumberMekar(
        kode: kotak[i].kode,
        child: KotakPetaPanas(
          kotak[i],
          tinggi: tinggiKotakPeta(context),
          onTekan: () => onBuka(kotak[i].kode),
          onTekanLama: (t) => tampilkanIntip(context, kotak[i].kode, titik: t),
        ),
      ),
    );
  }
}

/// Jumlah kolom grid: empat pada teks normal; teks lebih besar memakai kolom
/// lebih sedikit supaya kode dan persen tidak terpotong.
int kolomPetaPanas(BuildContext context) {
  final skala = MediaQuery.textScalerOf(context).scale(15) / 15;
  if (skala >= 1.6) return 2;
  if (skala >= 1.15) return 3;
  return 4;
}

/// Tinggi kotak; ikut membesar bersama teks sistem.
double tinggiKotakPeta(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(BentukSeluler.sentuhMinimum + 8);

/// Legenda sembilan tingkat skala warna.
class LegendaPetaPanas extends StatelessWidget {
  /// Membuat legenda.
  const LegendaPetaPanas({super.key});

  @override
  Widget build(BuildContext context) {
    final gaya = HurufSeluler.isi(12, warna: WarnaSeluler.teks3);
    return Semantics(
      label:
          'Skala warna: dari turun lebih dari 5,5 persen sampai naik lebih '
          'dari 5,5 persen, sembilan tingkat',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              for (final t in TingkatPetaPanas.values)
                Expanded(
                  child: Container(
                    height: 10,
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    decoration: BoxDecoration(
                      color: t.latar,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${tandaMinus}5,5%', style: gaya),
              Text('0', style: gaya),
              Text('+5,5%', style: gaya),
            ],
          ),
        ],
      ),
    );
  }
}

class _TombolSemua extends StatelessWidget {
  const _TombolSemua({required this.jumlah, required this.onTekan});

  final int jumlah;
  final VoidCallback onTekan;

  @override
  Widget build(BuildContext context) {
    final label = 'Buka peta ${formatInt(jumlah)} saham';
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTekan,
      child: Material(
        color: WarnaSeluler.lavender,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTekan,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: BentukSeluler.sentuhMinimum,
            ),
            child: Center(
              child: Text(
                label,
                style: HurufSeluler.isi(
                  15,
                  berat: FontWeight.w800,
                  warna: WarnaSeluler.dasar,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
