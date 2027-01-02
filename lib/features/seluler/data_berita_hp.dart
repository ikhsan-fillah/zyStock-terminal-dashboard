/// Berita per saham di HP. Aturannya dari `logika_berita.dart`, sama dengan
/// desktop: 5 hari bursa (masa simpan server), saringan CUAN, dan hitungan
/// sentimen.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/berita/hari_bursa.dart';
import '../../core/status/freshness_status.dart';
import '../../data/models/news_item.dart';
import '../berita/data_berita.dart';
import '../berita/logika_berita.dart';

/// Satu tanggal di layar Berita saham. [jumlah] null berarti belum terambil
/// ("-"); 0 berarti pengambilan berjalan tanpa judul.
typedef HariBeritaHp = ({DateTime tanggal, int? jumlah, List<NewsItem> berita});

/// Berita satu saham dalam 5 hari bursa.
class BeritaSahamHp {
  /// Membuat data.
  const BeritaSahamHp({
    required this.status,
    required this.berita,
    required this.hari,
  });

  /// Status sumber berita.
  final FreshnessStatus status;

  /// Judul, terbaru dulu.
  final List<NewsItem> berita;

  /// Per tanggal, terbaru dulu.
  final List<HariBeritaHp> hari;

  /// Hitungan sentimen.
  RingkasanSentimen get sentimen => hitungSentimen(berita);

  /// Jumlah seluruh jendela: null ("-") bila tanpa judul dan tidak satu pun
  /// hari tercatat diambil.
  int? get jumlah => berita.isNotEmpty
      ? berita.length
      : (hari.any((h) => h.jumlah == 0) ? 0 : null);

  /// Banyaknya hari yang belum terambil.
  int get hariBelumTerambil => hari.where((h) => h.jumlah == null).length;
}

/// Menyusun berita [kode] dari [milik] (berita bertag kode itu; bawaan
/// [semua]) dan log pengambilan. [semua] dipakai untuk menentukan masa simpan.
BeritaSahamHp susunBeritaSaham(
  List<NewsItem> semua,
  String kode, {
  required FreshnessStatus status,
  required DateTime acuan,
  required Set<DateTime> hariDiambil,
  List<NewsItem>? milik,
}) {
  final sumber = milik ?? semua;
  final berita = beritaPanel(sumber, kode, acuan: acuan, batas: sumber.length);
  final mulaiNol = mulaiNolBerita(
    semua,
    acuan,
    batas: batasBeritaDimuat,
    dihitung: sumber,
  );
  bool diambil(DateTime t) => !t.isBefore(mulaiNol) && hariDiambil.contains(t);

  final perHari = <DateTime, List<NewsItem>>{
    for (final t in hariBursaTerakhir(acuan, hariBursaSimpanBerita)) t: [],
  };
  // Judul akhir pekan mendapat tanggalnya sendiri.
  for (final b in berita) {
    (perHari[tanggalTerbit(b)!] ??= []).add(b);
  }
  final tanggal = perHari.keys.toList()..sort((a, b) => b.compareTo(a));
  return BeritaSahamHp(
    status: status,
    berita: berita,
    hari: [
      for (final t in tanggal)
        (
          tanggal: t,
          jumlah: perHari[t]!.isNotEmpty
              ? perHari[t]!.length
              : (diambil(t) ? 0 : null),
          berita: perHari[t]!,
        ),
    ],
  );
}

/// Berita satu saham.
final beritaSahamHpProvider =
    Provider.family<AsyncValue<BeritaSahamHp>, String>((ref, kode) {
      final semua = ref.watch(beritaSemuaProvider);
      final milik = ref.watch(beritaKodeProvider(kode));
      final dinyalakan = ref.watch(beritaAktifProvider);
      final acuan = ref.watch(tanggalAcuanBeritaProvider);
      final log = ref.watch(hariDiambilBeritaProvider(kode)).value;
      for (final x in [semua, milik]) {
        if (x.hasError && !x.isLoading) {
          return AsyncValue.error(x.error!, x.stackTrace!);
        }
      }
      // Nilai lama tetap dipakai selagi dibaca ulang, supaya isi tidak
      // berkedip menjadi "Memuat".
      final daftar = semua.value;
      final punya = milik.value;
      if (daftar == null || punya == null || log == null) {
        return const AsyncValue.loading();
      }
      return AsyncValue.data(
        susunBeritaSaham(
          daftar,
          kode,
          status: statusBerita(
            dinyalakan: dinyalakan,
            semua: daftar,
            acuan: acuan,
          ),
          acuan: acuan,
          hariDiambil: log,
          milik: punya,
        ),
      );
    });

const List<String> _hari = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

/// Nama hari lengkap (artboard 19).
String namaHariPanjang(DateTime t) => _hari[t.weekday - 1];
