/// Susunan bersama tiap tab: kepala (dua baris dan aksi) lalu bagian-bagian
/// yang bisa digulir, dengan tarik untuk menyegarkan. Spanduk offline tampil di
/// atas semua tab.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../data/repositories/providers.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'kontrol_cache.dart';
import 'spanduk_offline.dart';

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
    super.key,
  });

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
    final daftar = ListView(
      key: kunciGulir,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        BentukSeluler.tepi,
        4,
        BentukSeluler.tepi,
        media.padding.bottom + BentukSeluler.tepi,
      ),
      children: [
        if (cache.offline || cache.galatServer) ...[
          SpandukOffline(
            offline: cache.offline,
            diambilPada: cache.diambilTertinggal,
            onCoba: segarkan,
          ),
          const SizedBox(height: 16),
        ],
        kepalaKhusus ?? kepala,
        for (final b in bagian) ...[
          const SizedBox(height: BentukSeluler.antarBagian),
          b,
        ],
      ],
    );

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(onRefresh: segarkan, child: daftar),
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
