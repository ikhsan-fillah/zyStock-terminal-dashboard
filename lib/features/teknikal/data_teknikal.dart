/// Provider tab Teknikal: memuat DATA CONTOH dari aset lokal (`rootBundle`),
/// mem-parse, dan menghitung indikator sekali per halaman. Tidak membaca
/// Supabase dan tidak memanggil layanan luar.
library;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'logika_teknikal.dart';
import 'model_contoh.dart';

/// Kartu beserta deret indikator dan persilangan yang sudah dihitung.
class KartuSiap {
  /// Membuat kartu siap gambar.
  const KartuSiap(this.kartu, this.deret, this.lingkaran);

  /// Menghitung deret dan persilangan untuk [kartu].
  factory KartuSiap.dari(KartuContoh kartu) {
    final deret = hitungDeret(kartu);
    return KartuSiap(kartu, deret, persilanganKartu(kartu, deret));
  }

  /// Data kartu.
  final KartuContoh kartu;

  /// Deret indikator; null untuk Chart.
  final DeretKartu? deret;

  /// Indeks persilangan yang dilingkari (dihitung app, bukan dari JSON).
  final List<int> lingkaran;
}

/// Halaman sub tab yang siap tampil.
class HalamanSiap {
  /// Membuat halaman siap tampil.
  HalamanSiap(this.halaman)
    : kartu = {for (final k in halaman.kartu) k.id: KartuSiap.dari(k)};

  /// Data halaman.
  final HalamanContoh halaman;

  /// Kartu siap gambar per id.
  final Map<String, KartuSiap> kartu;
}

/// Pembaca teks aset. Diganti di tes.
final pemuatAsetTeknikalProvider = Provider<Future<String> Function(String)>(
  (ref) => rootBundle.loadString,
);

/// Halaman DATA CONTOH untuk satu sub tab. Galat dilempar sebagai
/// [GalatAsetContoh] dan tidak dicoba ulang (file aset tidak berubah).
final halamanTeknikalProvider =
    FutureProvider.family<HalamanSiap, SubTabTeknikal>((ref, sub) async {
      final muat = ref.watch(pemuatAsetTeknikalProvider);
      final String teks;
      try {
        teks = await muat(sub.jalurAset);
      } catch (_) {
        throw GalatAsetContoh(sub.berkas, '', 'file aset tidak bisa dibaca');
      }
      return HalamanSiap(
        uraiHalamanContoh(teks, berkas: sub.berkas, harapan: sub),
      );
    }, retry: (_, _) => null);

/// Sub tab Teknikal terpilih. Diingat selama sesi, tidak disimpan permanen
/// (dokumen bagian 4.1).
class SubTabTeknikalNotifier extends Notifier<SubTabTeknikal> {
  @override
  SubTabTeknikal build() => SubTabTeknikal.chart;

  /// Mengganti sub tab.
  void pilih(SubTabTeknikal sub) => state = sub;
}

/// Sub tab Teknikal terpilih.
final subTabTeknikalProvider =
    NotifierProvider<SubTabTeknikalNotifier, SubTabTeknikal>(
      SubTabTeknikalNotifier.new,
    );
