/// "Saring saham": baris chip geser dengan jumlah, lima saham, lalu "Lihat
/// semua". Chip dan baris saham juga dipakai layar lengkap.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/saham_terpilih.dart';
import '../../core/format/format_angka.dart';
import '../../core/orbit/orbit_model.dart';
import '../../core/seluler/saring.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/penanda_arah.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../orbit/orbit_state.dart' show orbitSnapshotProvider, statusOrbit;
import '../utama/data_utama.dart' show tanggalAcuanProvider;
import 'data_saring.dart';
import 'komponen_ihsg.dart';
import 'lembar_intip.dart';
import 'rute_seluler.dart';
import '../../core/seluler/istilah.dart';
import 'lembar_istilah.dart';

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
    final d = data.value;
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
    return IsiSaring(
      d,
      pilihan: pilihan,
      status: statusOrbit(d, ref.watch(tanggalAcuanProvider)),
      onPilih: ref.read(pilihanSaringProvider.notifier).pilih,
      onBuka: (kode) => bukaDetail(context, ref, kode),
      onSemua: () => context.go(rutSaringSeluler),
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
    super.key,
  });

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
    super.key,
  });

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
            p,
            jumlah: jumlah?[p],
            aktif: p == pilihan,
            onTekan: () => onPilih(p),
          ),
        ],
      ],
    ),
  );
}

class _Chip extends StatelessWidget {
  const _Chip(
    this.pilihan, {
    required this.jumlah,
    required this.aktif,
    required this.onTekan,
  });

  final PilihanSaring pilihan;
  final int? jumlah;
  final bool aktif;
  final VoidCallback onTekan;

  @override
  Widget build(BuildContext context) {
    final tinta = aktif ? WarnaSeluler.dasar : WarnaSeluler.teks2;
    final angka = jumlah == null ? teksKosong : formatInt(jumlah);
    return Semantics(
      container: true,
      button: true,
      selected: aktif,
      label: '${pilihan.label}, $angka saham',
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
                  IkonSeluler(
                    _ikonPilihan(pilihan),
                    ukuran: 18,
                    tebal: 2.6,
                    warna: tinta,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    pilihan.label,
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
    return Semantics(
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
      child: InkWell(
        onTap: () => onBuka(saham.kode),
        onLongPress: () => tampilkanIntip(context, saham.kode),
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
                  Text(saham.kode, style: HurufSeluler.judul(20, warna: tinta)),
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
