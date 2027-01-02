/// Spanduk saat data tidak bisa disegarkan (artboard 11). "OFFLINE" adalah tag
/// teks, bukan status kesegaran baru.
library;

import 'package:flutter/widgets.dart';

import '../../core/seluler/waktu_wib.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';

/// Spanduk kunyit dengan tombol "Coba lagi".
class SpandukOffline extends StatelessWidget {
  /// Membuat spanduk.
  const SpandukOffline({
    required this.offline,
    required this.diambilPada,
    required this.onCoba,
    super.key,
  });

  /// True bila tidak sampai ke server; false bila server menjawab galat.
  final bool offline;

  /// Waktu data tersimpan diambil; null bila tidak ada data tersimpan.
  final DateTime? diambilPada;

  /// Mencoba lagi.
  final VoidCallback onCoba;

  /// Judul spanduk.
  String get judul {
    final awal = offline ? 'OFFLINE' : 'GAGAL MEMPERBARUI';
    return diambilPada == null
        ? awal
        : '$awal · diambil ${tanggalJamWib(diambilPada!)}';
  }

  @override
  Widget build(BuildContext context) {
    final isi = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          judul,
          style: HurufSeluler.isi(
            15,
            berat: FontWeight.w800,
            warna: WarnaSeluler.dasar,
          ),
        ),
        Text(
          diambilPada == null
              ? 'Belum ada data tersimpan.'
              : 'Menampilkan data tersimpan.',
          style: HurufSeluler.isi(
            13,
            berat: FontWeight.w600,
            warna: WarnaSeluler.dasar,
          ),
        ),
      ],
    );
    final tombol = TombolPil(
      label: 'Coba lagi',
      ikon: JenisIkon.ulang,
      latar: WarnaSeluler.dasar,
      teks: WarnaSeluler.kunyit,
      tinggi: BentukSeluler.sentuhMinimum,
      onTekan: onCoba,
    );
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 12, 12, 12),
        decoration: BoxDecoration(
          color: WarnaSeluler.kunyit,
          borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
        ),
        // Teks besar atau layar sempit: tombol turun ke bawah teks.
        child: Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const IkonSeluler(JenisIkon.offline, warna: WarnaSeluler.dasar),
                const SizedBox(width: 10),
                Flexible(child: isi),
              ],
            ),
            tombol,
          ],
        ),
      ),
    );
  }
}
