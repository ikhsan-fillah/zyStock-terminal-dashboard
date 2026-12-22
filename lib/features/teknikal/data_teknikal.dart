/// Provider tab Teknikal: memuat DATA CONTOH dari aset lokal (`rootBundle`),
/// mem-parse, dan menghitung indikator sekali per halaman. Tidak membaca
/// Supabase dan tidak memanggil layanan luar.
library;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'logika_teknikal.dart';
import 'model_contoh.dart';
import 'model_contoh_v2.dart';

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

/// Satu grafik versi 2 beserta deret yang sudah dihitung.
class GrafikSiap {
  /// Menghitung deret untuk [grafik].
  GrafikSiap(this.grafik) : deret = hitungDeretGrafik(grafik);

  /// Data grafik.
  final GrafikContoh grafik;

  /// Deret indikator hasil hitung app.
  final DeretGrafik deret;
}

/// Halaman versi 2 yang siap tampil.
class HalamanSiapV2 {
  /// Membuat halaman siap tampil.
  HalamanSiapV2(this.halaman)
    : grafik = {
        for (final k in halaman.kartu)
          k.id: [for (final g in k.grafik) GrafikSiap(g)],
      };

  /// Data halaman.
  final HalamanContohV2 halaman;

  /// Grafik siap gambar per id kartu.
  final Map<String, List<GrafikSiap>> grafik;
}

/// Pembaca teks aset. Diganti di tes.
final pemuatAsetTeknikalProvider = Provider<Future<String> Function(String)>(
  (ref) => rootBundle.loadString,
);

Future<String> _bacaAset(Ref ref, String jalur, String berkas) async {
  final muat = ref.watch(pemuatAsetTeknikalProvider);
  try {
    return await muat(jalur);
  } catch (_) {
    throw GalatAsetContoh(berkas, '', 'file aset tidak bisa dibaca');
  }
}

/// Halaman DATA CONTOH untuk satu sub tab versi 1. Galat dilempar sebagai
/// [GalatAsetContoh] dan tidak dicoba ulang (file aset tidak berubah).
final halamanTeknikalProvider =
    FutureProvider.family<HalamanSiap, SubTabTeknikal>((ref, sub) async {
      final teks = await _bacaAset(ref, sub.jalurAset, sub.berkas);
      return HalamanSiap(
        uraiHalamanContoh(teks, berkas: sub.berkas, harapan: sub),
      );
    }, retry: (_, _) => null);

/// Halaman DATA CONTOH untuk satu sub tab versi 2.
final halamanTeknikalV2Provider =
    FutureProvider.family<HalamanSiapV2, SubTabV2>((ref, sub) async {
      final teks = await _bacaAset(ref, sub.jalurAset, sub.berkas);
      return HalamanSiapV2(
        uraiHalamanContohV2(teks, berkas: sub.berkas, harapan: sub),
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
