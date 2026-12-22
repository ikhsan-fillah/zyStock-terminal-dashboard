/// Layar bila konfigurasi build kosong atau koneksi gagal disiapkan. Hanya
/// menyebut NAMA variabel, tidak pernah nilainya.
library;

import 'package:flutter/material.dart';

import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';

/// Layar galat konfigurasi.
class LayarGalatSeluler extends StatelessWidget {
  /// Membuat layar.
  const LayarGalatSeluler({
    required this.judul,
    required this.petunjuk,
    this.masalah = const [],
    super.key,
  });

  /// Judul galat.
  final String judul;

  /// Langkah perbaikan.
  final String petunjuk;

  /// Nama variabel yang bermasalah.
  final List<String> masalah;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(BentukSeluler.tepi),
          child: KartuSeluler(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(judul, style: HurufSeluler.judul(24)),
                for (final m in masalah) ...[
                  const SizedBox(height: 8),
                  Text(
                    m,
                    style: HurufSeluler.isi(
                      15,
                      berat: FontWeight.w700,
                      warna: WarnaSeluler.kunyit,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  petunjuk,
                  style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
