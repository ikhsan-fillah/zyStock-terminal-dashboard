/// "Saring saham": baris chip geser dengan jumlah, lima saham, lalu "Lihat
/// semua". Chip dan baris saham juga dipakai layar lengkap.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/data_siang.dart';
import '../../bersama/saham_terpilih.dart';
import '../../core/format/format_angka.dart';
import '../../core/orbit/orbit_model.dart';
import '../../core/pemindai/daftar_jenuh.dart';
import '../../core/pemindai/jenuh_bawah.dart';
import '../../core/seluler/saring.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../ui/tema_seluler/tahan_intip.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/penanda_arah.dart';
import '../../ui/tema_seluler/penanda_jenuh_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../orbit/orbit_state.dart' show orbitSnapshotProvider, statusOrbit;
import '../utama/data_utama.dart' show tanggalAcuanProvider;
import 'data_daftar_saham.dart';
import 'data_saring.dart';
import 'komponen_ihsg.dart';
import 'lembar_intip.dart';
import 'panel_jenuh_saring.dart';
import 'rute_seluler.dart';
import '../../core/seluler/istilah.dart';
import 'lembar_istilah.dart';
import 'gulir_tab.dart';
import 'mekar_seluler.dart';

/// Penjelasan di bawah saringan (K21).
const String catatanSaring =
    'Sinyal naik dan turun memakai aturan awal 6 komponen teknikal (ditambah '
    'broker bila datanya lengkap), belum diuji (backtest), bukan prediksi. '
    'Akum dan dist hanya untuk saham B.';

/// Penjelasan saat sebuah chip tidak punya saham.
String teksSaringKosong(PilihanSaring p) => p.broker
    ? 'Tidak ada saham pada saringan ini. Kategori broker hanya terisi bila '
          'data 7D dan 1M sudah lengkap.'
    : 'Tidak ada saham pada saringan ini.';

/// Membuka tab Detail untuk [kode].
void bukaDetail(BuildContext context, WidgetRef ref, String kode) {
  // KM7: selama kartu lain sedang mekar, ketukan ini diabaikan.
  if (!ref.read(mekarProvider.notifier).siapkan(kode)) return;
  if (ref.read(mekarProvider) != null) {
    final gulir = ref.read(pengendaliGulirTabProvider(tabDetail));
    if (gulir.hasClients) gulir.jumpTo(0);
  }
  ref.read(sahamTerpilihProvider.notifier).pilih(kode);
  context.go(rutDetailSeluler);
}

/// Bagian saringan di tab IHSG.
class BagianSaring extends ConsumerWidget {
  /// Membuat bagian.
  const BagianSaring({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(orbitSnapshotProvider);
    final pilihan = ref.watch(pilihanSaringProvider);
    final jenuh = ref.watch(saringJenuhProvider);
    final keadaanJenuh = ref.watch(keadaanJenuhHpProvider);
    final d = data.value;
    // HJ9: chip jenuh bawah tidak bergantung pada snapshot Orbit.
    if (jenuh) return BagianJenuhIhsg(orbit: d);
    if (d == null) {
      return BagianIhsg(
        judul: 'Saring saham',
        child: data.hasError && !data.isLoading
            ? KartuKeadaan(
                'Saringan saham gagal dimuat.',
                onCoba: () => ref.invalidate(orbitSnapshotProvider),
              )
            : const KartuTunggu(),
      );
    }
    // MI8. Siang: jumlah label dari penutupan, geraknya dari harga siang.
    final status = statusOrbit(d, ref.watch(tanggalAcuanProvider));
    if (ref.watch(jamSiangProvider) != null &&
        (status == FreshnessStatus.segar ||
            status == FreshnessStatus.sebagian)) {
      return _SaringSiang(d);
    }
    return IsiSaring(
      d,
      pilihan: pilihan,
      status: status,
      onPilih: ref.read(pilihanSaringProvider.notifier).pilih,
      jumlahJenuh: keadaanJenuh.ringkas?.jumlah,
      onJenuh: () => ref.read(saringJenuhProvider.notifier).atur(true),
      onBuka: (kode) => bukaDetail(context, ref, kode),
      onSemua: () => context.go(rutSaringSeluler),
    );
  }
}

/// MI8. Dua baris Sinyal naik dan turun untuk mode siang.
class _SaringSiang extends ConsumerWidget {
  const _SaringSiang(this.data);

  final OrbitSnapshot data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final siang = ref.watch(siangProvider);
    final tanggal = data.tanggalAcuan;
    Widget baris(PilihanSaring p, String judul, Color warna) {
      final daftar = daftarSaring(data, p);
      var naik = 0, turun = 0, ada = 0;
      for (final s in daftar) {
        final persen = persenSiang(siang.harga[s.kode], siang.hariIni);
        if (persen == null) continue;
        ada++;
        if (persen > 0) naik++;
        if (persen < 0) turun++;
      }
      final ket = ada == 0 ? 'hari ini -' : 'hari ini $naik naik, $turun turun';
      void buka() {
        ref.read(pilihanSaringProvider.notifier).pilih(p);
        context.go(rutSaringSeluler);
      }

      return Semantics(
        container: true,
        button: true,
        label: '$judul, ${daftar.length} saham, $ket',
        excludeSemantics: true,
        onTap: buka,
        child: InkWell(
          onTap: buka,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 62),
                  child: Text(
                    '${daftar.length}',
                    style: HurufSeluler.judul(28, warna: warna),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        judul,
                        style: HurufSeluler.isi(16, berat: FontWeight.w800),
                      ),
                      Text(
                        ket,
                        style: HurufSeluler.isi(14, warna: WarnaSeluler.teks3),
                      ),
                    ],
                  ),
                ),
                Text('›', style: HurufSeluler.judul(22)),
              ],
            ),
          ),
        ),
      );
    }

    return BagianIhsg(
      judul: 'Saring saham',
      keterangan: tanggal == null
          ? null
          : 'label penutupan ${tanggalSingkat(tanggal)}',
      child: Material(
        color: WarnaSeluler.permukaan,
        borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            baris(PilihanSaring.sinyalNaik, 'Sinyal naik', WarnaSeluler.naik),
            const Divider(height: 1, color: WarnaSeluler.garis),
            baris(
              PilihanSaring.sinyalTurun,
              'Sinyal turun',
              WarnaSeluler.turun,
            ),
          ],
        ),
      ),
    );
  }
}

/// Isi bagian untuk satu [status].
class IsiSaring extends StatelessWidget {
  /// Membuat isi.
  const IsiSaring(
    this.data, {
    required this.pilihan,
    required this.status,
    required this.onPilih,
    required this.onBuka,
    required this.onSemua,
    this.jumlahJenuh,
    this.onJenuh,
    super.key,
  });

  /// Jumlah chip jenuh bawah.
  final int? jumlahJenuh;

  /// Memilih chip jenuh bawah; null = chipnya tidak ada.
  final VoidCallback? onJenuh;

  /// Snapshot Orbit.
  final OrbitSnapshot data;

  /// Chip aktif.
  final PilihanSaring pilihan;

  /// Status data.
  final FreshnessStatus status;

  /// Memilih chip.
  final ValueChanged<PilihanSaring> onPilih;

  /// Membuka satu saham.
  final ValueChanged<String> onBuka;

  /// Membuka layar lengkap.
  final VoidCallback onSemua;

  @override
  Widget build(BuildContext context) {
    final tanggal = data.tanggalAcuan;
    final tanpaAngka =
        status == FreshnessStatus.kosong || status == FreshnessStatus.dimatikan;
    final Widget isi;
    if (status == FreshnessStatus.dimatikan) {
      isi = const KartuKeadaan('Sumber data ini sedang dimatikan.');
    } else if (status == FreshnessStatus.kosong) {
      isi = const KartuKeadaan('Angka harian saham belum tersedia.');
    } else {
      final daftar = daftarSaring(data, pilihan);
      isi = DaftarSaham(
        daftar.take(batasSaringIhsg).toList(),
        pilihan: pilihan,
        redup: status == FreshnessStatus.basi,
        onBuka: onBuka,
        kaki: _Kaki(
          daftar.isEmpty
              ? 'Buka saring saham'
              : 'Lihat semua ${daftar.length} saham',
          onSemua,
        ),
      );
    }
    return BagianIhsg(
      judul: 'Saring saham',
      keterangan: tanpaAngka || tanggal == null
          ? null
          : '${data.terisiPada(0).length} saham, ${tanggalSingkat(tanggal)}',
      status: status == FreshnessStatus.segar ? null : status,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BarisChipSaring(
            jumlah: tanpaAngka ? null : hitungSaring(data),
            pilihan: pilihan,
            onPilih: onPilih,
            jumlahJenuh: jumlahJenuh,
            onJenuh: onJenuh,
          ),
          const SizedBox(height: BentukSeluler.antarKartu),
          isi,
          const SizedBox(height: BentukSeluler.antarKartu),
          Text(
            catatanSaring,
            style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
          ),
          const BarisIstilah([Istilah.akumDist, Istilah.sahamB]),
        ],
      ),
    );
  }
}

JenisIkon _ikonPilihan(PilihanSaring p) => switch (p) {
  PilihanSaring.akum || PilihanSaring.sinyalNaik => JenisIkon.trenNaik,
  PilihanSaring.dist || PilihanSaring.sinyalTurun => JenisIkon.trenTurun,
  PilihanSaring.perhatian => JenisIkon.bendera,
};

/// Satu baris chip yang digeser ke samping. [jumlah] null ditulis "-".
class BarisChipSaring extends StatelessWidget {
  /// Membuat baris chip.
  const BarisChipSaring({
    required this.jumlah,
    required this.pilihan,
    required this.onPilih,
    this.jenuhAktif = false,
    this.jumlahJenuh,
    this.onJenuh,
    super.key,
  });

  /// HJ9. Chip jenuh bawah aktif.
  final bool jenuhAktif;

  /// Jumlahnya; null ditulis "-".
  final int? jumlahJenuh;

  /// Memilihnya; null = chipnya tidak ditampilkan.
  final VoidCallback? onJenuh;

  /// Jumlah saham per chip.
  final Map<PilihanSaring, int>? jumlah;

  /// Chip aktif.
  final PilihanSaring pilihan;

  /// Memilih chip.
  final ValueChanged<PilihanSaring> onPilih;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final p in PilihanSaring.values) ...[
          if (p.index > 0) const SizedBox(width: 8),
          _Chip(
            label: p.label,
            ikon: (tinta) => IkonSeluler(
              _ikonPilihan(p),
              ukuran: 18,
              tebal: 2.6,
              warna: tinta,
            ),
            jumlah: jumlah?[p],
            aktif: !jenuhAktif && p == pilihan,
            onTekan: () => onPilih(p),
          ),
          // HJ9: sesudah "Sinyal turun".
          if (p == PilihanSaring.sinyalTurun && onJenuh != null) ...[
            const SizedBox(width: 8),
            _Chip(
              label: 'Jenuh bawah',
              ikon: (tinta) => IkonJenuh(KondisiJenuh.pantau, warna: tinta),
              jumlah: jumlahJenuh,
              aktif: jenuhAktif,
              onTekan: onJenuh!,
              gulirKeSini: jenuhAktif,
            ),
          ],
        ],
      ],
    ),
  );
}

class _Chip extends StatefulWidget {
  const _Chip({
    required this.label,
    required this.ikon,
    required this.jumlah,
    required this.aktif,
    required this.onTekan,
    this.gulirKeSini = false,
  });

  final String label;
  final Widget Function(Color tinta) ikon;
  final int? jumlah;
  final bool aktif;
  final VoidCallback onTekan;

  /// Baris chip digulir supaya chip ini terlihat saat pertama dibangun.
  final bool gulirKeSini;

  @override
  State<_Chip> createState() => _ChipState();
}

class _ChipState extends State<_Chip> {
  @override
  void initState() {
    super.initState();
    if (!widget.gulirKeSini) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final kotak = context.findRenderObject();
      if (kotak == null) return;
      // Hanya baris chip yang digeser, bukan halaman di atasnya.
      Scrollable.maybeOf(context)?.position
          .ensureVisible(kotak, alignment: 0.5);
    });
  }

  @override
  Widget build(BuildContext context) {
    final aktif = widget.aktif;
    final jumlah = widget.jumlah;
    final onTekan = widget.onTekan;
    final tinta = aktif ? WarnaSeluler.dasar : WarnaSeluler.teks2;
    final angka = jumlah == null ? teksKosong : formatInt(jumlah);
    return Semantics(
      container: true,
      button: true,
      selected: aktif,
      label: '${widget.label}, $angka saham',
      excludeSemantics: true,
      onTap: onTekan,
      child: Material(
        color: aktif ? WarnaSeluler.lavender : WarnaSeluler.permukaan,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTekan,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: BentukSeluler.sentuhMinimum,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 10, 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  widget.ikon(tinta),
                  const SizedBox(width: 8),
                  Text(
                    widget.label,
                    style: HurufSeluler.isi(
                      14,
                      berat: FontWeight.w700,
                      warna: tinta,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    constraints: const BoxConstraints(
                      minWidth: 28,
                      minHeight: 26,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    alignment: Alignment.center,
                    decoration: ShapeDecoration(
                      color: aktif
                          ? WarnaSeluler.dasar
                          : WarnaSeluler.permukaan3,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      angka,
                      style: HurufSeluler.isi(
                        13,
                        berat: FontWeight.w800,
                        warna: aktif
                            ? WarnaSeluler.lavender
                            : WarnaSeluler.teks,
                      ),
                    ),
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

/// Kartu daftar saham hasil saringan. Tanpa saham, berisi penjelasan.
class DaftarSaham extends StatelessWidget {
  /// Membuat daftar.
  const DaftarSaham(
    this.saham, {
    required this.pilihan,
    required this.onBuka,
    this.redup = false,
    this.kaki,
    super.key,
  });

  /// Saham yang ditampilkan.
  final List<OrbitSaham> saham;

  /// Chip aktif, menentukan keterangan baris.
  final PilihanSaring pilihan;

  /// Membuka satu saham.
  final ValueChanged<String> onBuka;

  /// Data basi.
  final bool redup;

  /// Baris tambahan di bawah daftar.
  final Widget? kaki;

  @override
  Widget build(BuildContext context) {
    final baris = <Widget>[
      if (saham.isEmpty)
        Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            teksSaringKosong(pilihan),
            style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
          ),
        )
      else
        for (final s in saham)
          _BarisSaham(s, pilihan: pilihan, redup: redup, onBuka: onBuka),
      ?kaki,
    ];
    return Material(
      color: WarnaSeluler.permukaan,
      borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < baris.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: WarnaSeluler.garis),
            baris[i],
          ],
        ],
      ),
    );
  }
}

class _BarisSaham extends StatelessWidget {
  const _BarisSaham(
    this.saham, {
    required this.pilihan,
    required this.redup,
    required this.onBuka,
  });

  final OrbitSaham saham;
  final PilihanSaring pilihan;
  final bool redup;
  final ValueChanged<String> onBuka;

  @override
  Widget build(BuildContext context) {
    final h = saham.pada(0);
    final harga = formatHarga(h?.tutup);
    final arah = ArahHarga.dari(h?.ubahPct);
    final keterangan = keteranganSaring(pilihan, h);
    final tinta = redup ? WarnaSeluler.teks2 : WarnaSeluler.teks;
    return SumberMekar(
      kode: saham.kode,
      child: Semantics(
        container: true,
        button: true,
        label: [
          saham.kode,
          'harga $harga',
          if (arah != null) '${arah.kata} ${formatPersen(h?.ubahPct, 2)}',
          keterangan,
        ].join(', '),
        excludeSemantics: true,
        onTap: () => onBuka(saham.kode),
        onLongPress: () => tampilkanIntip(context, saham.kode),
        child: TahanIntip(
          onTahan: (t) => tampilkanIntip(context, saham.kode, titik: t),
          child: InkWell(
            onTap: () => onBuka(saham.kode),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      Text(
                        saham.kode,
                        style: HurufSeluler.judul(20, warna: tinta),
                      ),
                      Text(
                        harga,
                        style: HurufSeluler.judul(
                          20,
                          berat: FontWeight.w700,
                          warna: tinta,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      Text(
                        keterangan,
                        style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
                      ),
                      TeksPerubahan(
                        persen: h?.ubahPct,
                        ukuran: 13,
                        warna: redup ? WarnaSeluler.teks2 : null,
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

class _Kaki extends StatelessWidget {
  const _Kaki(this.teks, this.onTekan);

  final String teks;
  final VoidCallback onTekan;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    label: teks,
    excludeSemantics: true,
    onTap: onTekan,
    child: InkWell(
      onTap: onTekan,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  teks,
                  textAlign: TextAlign.center,
                  style: HurufSeluler.isi(
                    15,
                    berat: FontWeight.w800,
                    warna: WarnaSeluler.lavender,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const IkonSeluler(
                JenisIkon.menuju,
                ukuran: 18,
                warna: WarnaSeluler.lavender,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
