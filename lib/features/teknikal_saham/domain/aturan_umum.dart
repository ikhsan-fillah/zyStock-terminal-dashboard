/// Aturan lintas kategori: bar minimum, keyakinan pola, batas tiga kondisi,
/// dan status data (bagian 2.3, 2.4, dan 5 spesifikasi). Dart murni.
library;

import '../../../core/berita/hari_bursa.dart';
import '../../../core/status/freshness_status.dart';
import 'model_hasil.dart';

/// Bar minimum tiap kategori. USULAN (bagian 2.3), belum disetujui Ikhsan.
const Map<KategoriTeknikal, int> barMinimum = {
  KategoriTeknikal.bentukHarga: 60,
  KategoriTeknikal.stochRsi: 34,
  KategoriTeknikal.macd: 35,
  KategoriTeknikal.candlestick: 10,
  KategoriTeknikal.ma: 50,
  KategoriTeknikal.bollinger: 20,
  KategoriTeknikal.srPivot: 7,
  KategoriTeknikal.fibo: 60,
  // ATR sendiri sudah punya nilai pertama pada 15 bar; kategori memakai 20.
  KategoriTeknikal.volumeAtr: 20,
};

/// [DataKurang] bila [punya] di bawah minimum [kategori]; null bila cukup.
DataKurang? cekKecukupan(KategoriTeknikal kategori, int punya) {
  final butuh = barMinimum[kategori]!;
  return punya < butuh
      ? DataKurang(kategori, butuh: butuh, punya: punya)
      : null;
}

/// Tinggi = semua syarat, sedang = kurang satu, selain itu rendah (PUTUSAN
/// D3). Tanpa satu pun syarat terpenuhi selalu rendah.
KeyakinanPola keyakinanDari(List<Syarat> syarat) {
  final terpenuhi = syarat.where((s) => s.terpenuhi).length;
  if (terpenuhi == 0) return KeyakinanPola.rendah;
  if (terpenuhi == syarat.length) return KeyakinanPola.tinggi;
  if (terpenuhi == syarat.length - 1) return KeyakinanPola.sedang;
  return KeyakinanPola.rendah;
}

/// Pola tampil bila semua syarat inti terpenuhi dan keyakinannya bukan rendah
/// (USULAN, bagian 2.4).
bool polaTampil(List<Syarat> syarat) =>
    syarat.every((s) => !s.inti || s.terpenuhi) &&
    keyakinanDari(syarat) != KeyakinanPola.rendah;

/// Paling banyak tiga pola: keyakinan tinggi lebih dulu, lalu yang berakhir
/// paling baru; seri mempertahankan urutan masukan (USULAN, bagian 2.4).
List<KondisiTerdeteksi> pilihTigaPola(List<KondisiTerdeteksi> semua) {
  final urut = semua.indexed.toList()
    ..sort((a, b) {
      final keyakinan = (a.$2.keyakinan?.index ?? 0)
          .compareTo(b.$2.keyakinan?.index ?? 0);
      if (keyakinan != 0) return keyakinan;
      final baru = (b.$2.indeksAkhir ?? -1).compareTo(a.$2.indeksAkhir ?? -1);
      return baru != 0 ? baru : a.$1.compareTo(b.$1);
    });
  return [for (final e in urut.take(3)) e.$2];
}

/// Status data halaman (satu enum proyek). Kondisinya USULAN (bagian 5).
///
/// Urutan: dimatikan, kosong, basi, sebagian, segar (basi menang atas
/// sebagian). [hariBursaTerakhir] diberikan pemanggil; selisihnya dihitung
/// dengan [selisihHariBursa], pembantu yang sama dengan panel lain.
FreshnessStatus statusTeknikal({
  required Iterable<HasilKategori> hasil,
  required DateTime? tanggalBarTerakhir,
  required DateTime hariBursaTerakhir,
  bool dimatikan = false,
}) {
  if (dimatikan) return FreshnessStatus.dimatikan;
  bool tanpaNilai(HasilKategori h) => h is DataKurang || h is Galat;
  if (tanggalBarTerakhir == null || hasil.every(tanpaNilai)) {
    return FreshnessStatus.kosong;
  }
  if (selisihHariBursa(tanggalBarTerakhir, hariBursaTerakhir) >= 1) {
    return FreshnessStatus.basi;
  }
  return hasil.any(tanpaNilai)
      ? FreshnessStatus.sebagian
      : FreshnessStatus.segar;
}
