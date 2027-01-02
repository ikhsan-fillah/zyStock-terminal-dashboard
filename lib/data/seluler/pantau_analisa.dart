/// Memberi tahu permintaan analisa yang sudah berakhir. Dipakai app selagi
/// memantau, dan tugas latar WorkManager saat app ditutup.
library;

import '../../core/seluler/analisa_otomatis.dart';
import '../models/permintaan_analisa.dart';
import '../models/swing_analisa.dart';
import '../repositories/harga_repository.dart';
import '../repositories/swing_repository.dart';
import 'pemeriksa_malam.dart';
import 'pengaturan_seluler.dart';
import 'pengirim_notifikasi.dart';

/// Mengirim notifikasi untuk permintaan yang ditunggu dan sudah berakhir.
/// Id yang tidak ada di [daftar] dilupakan. True = tidak ada lagi yang
/// ditunggu.
Future<bool> kabariAnalisa({
  required List<PermintaanAnalisa> daftar,
  required PengaturanSeluler pengaturan,
  required PengirimNotifikasi notifikasi,
  required SwingRepository swing,
  required HargaRepository harga,
}) async {
  final tunggu = pengaturan.analisaDitunggu;
  if (tunggu.isEmpty) return true;
  final beres = <String>{};
  final siap = <PermintaanAnalisa>[];
  for (final id in tunggu) {
    final p = daftar.where((p) => p.id == id).firstOrNull;
    if (p != null && p.aktif) continue;
    beres.add(id);
    if (p != null && p.status != StatusPermintaan.batal) siap.add(p);
  }
  // Dicatat dulu, supaya pemeriksaan yang tumpang tindih tidak mengulang.
  await pengaturan.selesaiMenunggu(beres);
  for (final p in siap) {
    SwingAnalisa? analisa;
    double? tutup;
    if (p.status == StatusPermintaan.selesai) {
      try {
        analisa = (await swing.semua())
            .where((a) => a.id == p.analisaId)
            .firstOrNull;
        tutup = (await harga.bar(p.ticker, jumlah: 1)).lastOrNull?.close;
      } on Object {
        // Notifikasi tetap dikirim tanpa rincian.
      }
    }
    final teks = teksNotifikasiAnalisa(p, analisa: analisa, tutup: tutup);
    await notifikasi.analisa(p.ticker, judul: teks.judul, isi: teks.isi);
  }
  return tunggu.difference(beres).isEmpty;
}

/// Satu pemeriksaan di latar. False = minta diulang (masih berjalan atau
/// server belum terjangkau).
Future<bool> pantauAnalisaLatar({
  required PengaturanSeluler pengaturan,
  required PengirimNotifikasi notifikasi,
  required Future<SesiLatar> Function() bukaSesi,
  required DateTime sekarang,
}) async {
  if (pengaturan.analisaDitunggu.isEmpty) return true;
  final sesi = await bukaSesi();
  if (sesi is SesiTertunda) return false;
  if (sesi is! SesiSiap) {
    await pengaturan.selesaiMenunggu(pengaturan.analisaDitunggu);
    return true;
  }
  try {
    final repo = sesi.sumber.permintaan;
    if (repo == null) return true;
    final daftar = await repo.terbaru(
      sekarang.subtract(const Duration(days: 1)),
    );
    return await kabariAnalisa(
      daftar: daftar,
      pengaturan: pengaturan,
      notifikasi: notifikasi,
      swing: sesi.sumber.swing,
      harga: sesi.sumber.harga,
    );
  } on Object {
    return false;
  } finally {
    await sesi.tutup?.call();
  }
}
