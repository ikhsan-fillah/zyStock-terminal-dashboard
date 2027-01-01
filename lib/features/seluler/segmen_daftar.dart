/// Tiga pilihan Broker, Watchlist, Semua dengan jumlahnya (MD1, MD7).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/catatan_maju.dart' show LingkupDaftar;
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'data_daftar_saham.dart';

/// Pilihan daftar; dipakai tab IHSG, halaman daftar, dan Ganti saham.
class SegmenDaftar extends ConsumerWidget {
  /// Membuat pilihan.
  const SegmenDaftar({this.latar = WarnaSeluler.permukaan, super.key});

  /// Warna wadah.
  final Color latar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jumlah = {
      for (final d in urutanDaftar)
        d: ref.watch(kodeDaftarProvider(d)).value?.length,
    };
    return SegmenSeluler<LingkupDaftar>(
      pilihan: urutanDaftar,
      nilai: ref.watch(pilihanDaftarProvider),
      latar: latar,
      label: (d) => [namaDaftar(d), ?jumlah[d]].join(' '),
      semantik: (d) => [
        namaDaftar(d),
        if (jumlah[d] case final n?) '$n saham',
      ].join(', '),
      onPilih: ref.read(pilihanDaftarProvider.notifier).pilih,
    );
  }
}
