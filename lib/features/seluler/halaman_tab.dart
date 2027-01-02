/// Susunan bersama tiap tab: kepala (dua baris dan aksi) lalu bagian-bagian
/// yang bisa digulir, dengan tarik untuk menyegarkan. Spanduk offline tampil di
/// atas semua tab.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../data/repositories/providers.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'gerak_getar.dart';
import 'kontrol_cache.dart';
import 'pil_ke_atas.dart';
import 'spanduk_offline.dart';

/// Bagian yang daftarnya panjang: memecah isinya menjadi butir yang dibangun
/// malas oleh [HalamanTab], jadi hanya butir yang terlihat (dan sedikit di
/// sekitarnya) yang dibangun dan memicu pembacaan datanya (REV8).
abstract interface class BagianBerbutir {
  /// Butir-butir bagian, urut dari atas. Spasi antarbutir diatur pemanggil.
  List<Widget> butir(BuildContext context, WidgetRef ref);
}

/// Satu halaman tab.
class HalamanTab extends ConsumerWidget {
  /// Membuat halaman.
  const HalamanTab({
    required this.judul,
    required this.bagian,
    this.keterangan,
    this.aksi = const [],
    this.kepalaKhusus,
    this.kunciGulir,
    this.pengendali,
    this.atasPil,
    super.key,
  });

  /// Pengendali gulir tab ini; dipakai dock untuk "ketuk tab aktif = ke atas".
  final ScrollController? pengendali;

  /// Jarak pil "Kembali ke atas" dari atas (DK7); null memakai bawaan.
  final ValueListenable<double>? atasPil;

  /// Kunci posisi gulir, supaya tidak kembali ke atas saat halaman dibangun
  /// ulang (mis. kembali dari Rincian).
  final PageStorageKey<String>? kunciGulir;

  /// Kepala pengganti judul dan aksi (tab Detail: tombol ganti saham).
  final Widget? kepalaKhusus;

  /// Baris pertama kepala (judul tab atau tanggal data).
  final String judul;

  /// Baris kedua kepala (kode saham, status data).
  final String? keterangan;

  /// Tombol di kanan kepala. Tombol yang belum berfungsi tidak ditampilkan.
  final List<Widget> aksi;

  /// Bagian-bagian halaman, berjarak [BentukSeluler.antarBagian].
  final List<Widget> bagian;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contoh = ref.watch(appConfigProvider).mode == ModeData.sample;
    final teks = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            judul,
            style: HurufSeluler.isi(
              15,
              berat: FontWeight.w600,
              warna: WarnaSeluler.teks2,
            ),
          ),
        ),
        if (keterangan != null)
          Text(
            keterangan!,
            style: HurufSeluler.isi(
              15,
              berat: FontWeight.w700,
              warna: WarnaSeluler.teks,
            ),
          ),
        if (contoh)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            // Penanda mode sample supaya angka contoh tidak terbaca sungguhan.
            child: TagSeluler('Data contoh'),
          ),
      ],
    );
    // Teks sistem besar: tombol turun ke bawah judul (artboard 17).
    final besar = MediaQuery.textScalerOf(context).scale(15) > 22;
    final tombol = Wrap(spacing: 8, runSpacing: 8, children: aksi);
    final kepala = besar
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              teks,
              if (aksi.isNotEmpty) ...[const SizedBox(height: 8), tombol],
            ],
          )
        : Row(
            children: [
              Expanded(child: teks),
              if (aksi.isNotEmpty) ...[const SizedBox(width: 8), tombol],
            ],
          );

    final media = MediaQuery.of(context);
    final cache = ref.watch(keadaanCacheProvider);
    Future<void> segarkan() =>
        segarkanSemua(ProviderScope.containerOf(context, listen: false));
    // Butir daftar: spasi menyatu dengan butirnya supaya `ListView.builder`
    // hanya membangun yang terlihat (REV8, 9 Des 2026).
    final butir = <Widget>[
      if (cache.offline || cache.galatServer)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: SpandukOffline(
            offline: cache.offline,
            diambilPada: cache.diambilTertinggal,
            onCoba: segarkan,
          ),
        ),
      kepalaKhusus ?? kepala,
      for (final b in bagian)
        if (b is BagianBerbutir) ...[
          for (final (i, x)
              in (b as BagianBerbutir).butir(context, ref).indexed)
            Padding(
              padding: EdgeInsets.only(
                top: i == 0
                    ? BentukSeluler.antarBagian
                    : BentukSeluler.antarKartu,
              ),
              child: x,
            ),
        ] else
          Padding(
            padding: const EdgeInsets.only(top: BentukSeluler.antarBagian),
            child: b,
          ),
    ];
    final daftar = ListView.builder(
      key: kunciGulir,
      controller: pengendali,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        BentukSeluler.tepi,
        4,
        BentukSeluler.tepi,
        media.padding.bottom + BentukSeluler.tepi,
      ),
      itemCount: butir.length,
      itemBuilder: (_, i) => butir[i],
    );

    return SafeArea(
      bottom: false,
      child: PenjagaKeAtas(
        atas: atasPil,
        gerak: gerakPenuh(context, ref),
        child: RefreshIndicator(onRefresh: segarkan, child: daftar),
      ),
    );
  }
}

/// Kerangka sementara untuk bagian yang isinya dikerjakan di tahap lain.
class KartuBelumDikerjakan extends StatelessWidget {
  /// Membuat kartu.
  const KartuBelumDikerjakan(this.keterangan, {super.key});

  /// Penjelasan singkat.
  final String keterangan;

  @override
  Widget build(BuildContext context) => KartuSeluler(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('-', style: HurufSeluler.judul(32)),
        const SizedBox(height: 8),
        Text(
          keterangan,
          style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
        ),
      ],
    ),
  );
}
