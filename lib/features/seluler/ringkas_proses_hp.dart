/// G14 (TG3): progres ringkas analisa per saham di atas daftar tab Analisa
/// (artboard 45): kode, tahap, dan lima segmen.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/seluler/analisa_otomatis.dart';
import '../../data/models/permintaan_laptop.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'data_laptop_hp.dart';
import 'data_permintaan_hp.dart';
import 'kemajuan_analisa_hp.dart' show judulKemajuan;
import 'proses_laptop_hp.dart' show judulProsesSaham;

/// Satu kartu per permintaan yang sedang berjalan, di server lalu di laptop.
/// Kosong bila tidak ada.
List<Widget> ringkasProses(WidgetRef ref) => [
  if (ref.watch(permintaanAnalisaRepositoryProvider) != null)
    for (final p in ref.watch(permintaanAnalisaProvider).value ?? const [])
      if (p.aktif)
        _Ringkas(
          key: Key('ringkas-${p.id}'),
          kode: p.ticker,
          judul: judulKemajuan(langkahPermintaan(p)),
          langkah: langkahPermintaan(p),
        ),
  if (ref.watch(permintaanLaptopRepositoryProvider) != null)
    for (final l in ref.watch(permintaanLaptopProvider).value ?? const [])
      if (l.jenis == JenisLaptop.b && l.aktif)
        _Ringkas(
          key: Key('ringkas-${l.id}'),
          kode: l.ticker ?? '-',
          judul: judulProsesSaham(langkahLaptop(l)),
          langkah: langkahLaptop(l),
        ),
];

class _Ringkas extends StatelessWidget {
  const _Ringkas({
    required this.kode,
    required this.judul,
    required this.langkah,
    super.key,
  });

  final String kode;
  final String judul;
  final int langkah;

  static const _banyak = 5;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: 'Analisa baru $kode, $judul, tahap ${langkah + 1} dari $_banyak',
    excludeSemantics: true,
    child: KartuSeluler(
      warna: WarnaSeluler.lavender,
      radius: BentukSeluler.radiusHero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Analisa baru $kode',
            style: HurufSeluler.isi(
              15,
              berat: FontWeight.w700,
              warna: WarnaSeluler.dasar,
            ),
          ),
          const SizedBox(height: 4),
          Text(judul, style: HurufSeluler.judul(28, warna: WarnaSeluler.dasar)),
          const SizedBox(height: 14),
          Row(
            children: [
              for (var i = 0; i < _banyak; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: LinearProgressIndicator(
                      // Tahap yang sedang dikerjakan terisi sebagian.
                      value: i < langkah
                          ? 1
                          : i == langkah
                          ? 0.6
                          : 0,
                      minHeight: 10,
                      color: WarnaSeluler.dasar,
                      backgroundColor: WarnaSeluler.garisDiLavender,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    ),
  );
}
