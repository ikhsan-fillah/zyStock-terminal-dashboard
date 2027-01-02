/// Kartu kesegaran di tab Detail (REV10, K-R1 disetujui 9 Des 2026): muncul di
/// bawah kepala saham hanya bila datanya tidak segar, menjelaskan sebabnya, dan
/// bisa ditutup untuk sesi ini. Hilang sendiri begitu data segar. Tag status di
/// kepala saham tetap ada.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/seluler/waktu_wib.dart';
import '../../core/status/freshness_status.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'data_ihsg_seluler.dart';
import 'komponen_ihsg.dart';

/// Kode saham yang kartu kesegarannya ditutup pengguna pada sesi ini. Tidak
/// disimpan: app dibuka lagi, kartunya muncul lagi bila data masih tidak segar.
class KesegaranDitutupNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  /// Menutup kartu untuk [kode].
  void tutup(String kode) => state = {...state, kode};

  /// Membuka lagi kartu [kode] (data sudah segar: tutupan lama dilupakan).
  void lupakan(String kode) {
    if (state.contains(kode)) state = {...state}..remove(kode);
  }
}

/// Penutupan kartu kesegaran per saham pada sesi ini.
final kesegaranDitutupProvider =
    NotifierProvider<KesegaranDitutupNotifier, Set<String>>(
      KesegaranDitutupNotifier.new,
    );

/// Apakah kartu ditampilkan: hanya bila statusnya diketahui, bukan segar, dan
/// belum ditutup. Saat data masih dimuat atau gagal dimuat tidak ada status
/// untuk dijelaskan, jadi kartu tidak tampil.
bool tampilKartuKesegaran(RingkasanIhsg? ringkasan, {required bool ditutup}) {
  if (ringkasan == null || ditutup) return false;
  return ringkasan.status != FreshnessStatus.segar;
}

/// Kalimat penjelas per status (tanpa angka karangan; "-" bila tanggal tidak ada).
String kalimatKesegaran(RingkasanIhsg r) {
  final tanggal = r.tanggal == null ? '-' : tanggalBursaPanjang(r.tanggal!);
  return switch (r.status) {
    FreshnessStatus.segar => 'Data hari bursa terakhir sudah masuk.',
    FreshnessStatus.sebagian =>
      'Sebagian data saham ini belum terbarui, jadi angka di atas bisa belum '
          'lengkap. Tutup terakhir: $tanggal.',
    FreshnessStatus.basi =>
      r.tertinggal > 0
          ? 'Tutup terakhir $tanggal, tertinggal ${r.tertinggal} hari bursa '
                'dari yang seharusnya sudah ada.'
          : 'Tutup terakhir $tanggal, lebih lama dari yang seharusnya.',
    FreshnessStatus.kosong =>
      'Harga saham ini belum terambil, jadi tidak ada angka untuk ditampilkan.',
    FreshnessStatus.dimatikan =>
      'Sumber harga saham ini dimatikan, jadi angkanya tidak ditampilkan.',
  };
}

/// Kartu kesegaran. Pemanggil memutuskan tampil lewat [tampilKartuKesegaran].
class KartuKesegaranDetail extends ConsumerWidget {
  /// Membuat kartu untuk [kode].
  const KartuKesegaranDetail({
    required this.kode,
    required this.ringkasan,
    super.key,
  });

  /// Kode saham.
  final String kode;

  /// Ringkasan yang statusnya dijelaskan.
  final RingkasanIhsg ringkasan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ringkasan.status;
    return KartuSeluler(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              BentukStatus(s, warna: warnaStatus(s)),
              const SizedBox(width: 8),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    'Data ${namaStatus(s).toLowerCase()}',
                    style: HurufSeluler.judul(20),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            kalimatKesegaran(ringkasan),
            style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: TombolPil(
              label: 'Tutup',
              tinggi: 44,
              latar: WarnaSeluler.permukaan2,
              teks: WarnaSeluler.teks,
              onTekan: () =>
                  ref.read(kesegaranDitutupProvider.notifier).tutup(kode),
            ),
          ),
        ],
      ),
    );
  }
}
