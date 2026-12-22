/// Pemilihan kandidat "analisa saham naik tinggi" (17 Des 2026). Tanpa Flutter.
///
/// Kandidat = saham yang lolos filter Pemindai "Big akum." ATAU bersinyal NAIK
/// (skor aturan awal 4o, belum di-backtest, bukan prediksi). Big akum. hanya
/// terisi untuk saham yang brokernya di-collect, jadi syarat "keduanya" terlalu
/// sempit (PUTUSAN Ikhsan 17 Des 2026: "big akum / naik"). Dari semua yang
/// lolos, app mengambil paling banyak [jumlahKandidatNaik] teratas supaya
/// daftar tidak membengkak saat pasar baru naik dan pilihan tidak bias.
///
/// PUTUSAN Ikhsan 17 Des 2026: app (bukan pengguna) menyaring 5 peringkat
/// teratas. Revisi Ikhsan 18 Des 2026: pengguna memilih dulu mana yang dianalisa;
/// sesudah dianalisa, pengguna memilih 0 sampai 5 untuk disimpan.
/// USULAN: definisi "sinyal naik" = sinyal Pemindai (skor 4o); urutan peringkat
/// di [bandingkanKandidatNaik] (keduanya dulu, lalu NAIK saja, lalu Big akum.
/// saja; tiap tingkat menurut rasio skor); saham yang datanya tertinggal dari
/// tanggal data terbaru tidak ikut. Big akum. saja tidak menyaring sinyal
/// NETRAL atau TURUN; layar menampilkan sinyalnya. Peringkat ini bukan
/// penilaian mutu dan bukan saran.
library;

import 'pemindai.dart';
import 'sinyal.dart';

/// PUTUSAN Ikhsan 17 Des 2026: banyak kandidat yang dianalisa sekali jalan.
const int jumlahKandidatNaik = 5;

/// Apakah [b] lolos filter Big akum. (konsisten 7D dan 1M).
bool adaBigAkum(BarisPemindai b) => FilterPemindai.bigAkum.lolos(b);

/// Apakah [b] bersinyal NAIK yang terhitung.
bool adaSinyalNaik(BarisPemindai b) {
  final s = b.sinyal;
  return s != null && s.terhitung && s.label == LabelSinyal.naik;
}

/// Apakah [b] memenuhi salah satu syarat (Big akum. atau sinyal NAIK), dengan
/// harga tutup ada.
bool lolosKriteriaNaik(BarisPemindai b) =>
    b.tutup != null && (adaBigAkum(b) || adaSinyalNaik(b));

/// Tingkat peringkat: 2 = Big akum. dan NAIK, 1 = NAIK saja, 0 = Big akum.
/// saja.
int tingkatKandidatNaik(BarisPemindai b) =>
    adaBigAkum(b) && adaSinyalNaik(b) ? 2 : (adaSinyalNaik(b) ? 1 : 0);

/// Pembanding peringkat (USULAN): tingkat lebih tinggi dulu, lalu rasio skor
/// terhadap maks yang lebih besar (tanpa sinyal paling akhir), lalu skor, lalu
/// rasio volume (yang tidak ada paling akhir), lalu kode menurut abjad supaya
/// urutan selalu sama untuk data yang sama.
int bandingkanKandidatNaik(BarisPemindai a, BarisPemindai b) {
  final tingkat = tingkatKandidatNaik(b).compareTo(tingkatKandidatNaik(a));
  if (tingkat != 0) return tingkat;
  final rasio = (b.sinyal?.rasio ?? double.negativeInfinity).compareTo(
    a.sinyal?.rasio ?? double.negativeInfinity,
  );
  if (rasio != 0) return rasio;
  final skor = (b.sinyal?.skor ?? 0).compareTo(a.sinyal?.skor ?? 0);
  if (skor != 0) return skor;
  final vol = (b.volumeRasio ?? double.negativeInfinity).compareTo(
    a.volumeRasio ?? double.negativeInfinity,
  );
  if (vol != 0) return vol;
  return a.kode.compareTo(b.kode);
}

/// Tanggal data terbaru di [semua] (hanya tanggalnya); null bila tak satu pun
/// punya tanggal.
DateTime? tanggalDataTerbaru(List<BarisPemindai> semua) {
  DateTime? maks;
  for (final b in semua) {
    final t = b.tanggal;
    if (t == null) continue;
    final d = DateTime.utc(t.year, t.month, t.day);
    if (maks == null || d.isAfter(maks)) maks = d;
  }
  return maks;
}

/// Hasil pemilihan: [terpilih] untuk dianalisa (paling banyak [maks]),
/// [lolosSemua] banyak saham yang memenuhi kriteria sebelum dipotong, dan
/// [dilewati] saham yang memenuhi kriteria tetapi tidak diambil karena sudah
/// punya analisa untuk tanggal itu (daftar [sudahDianalisa] dari pemanggil).
class PilihanKandidatNaik {
  /// Membuat hasil.
  const PilihanKandidatNaik({
    required this.terpilih,
    required this.lolosSemua,
    required this.dilewati,
    required this.tanggalData,
  });

  /// Kandidat yang akan dianalisa, peringkat 1 dulu.
  final List<BarisPemindai> terpilih;

  /// Banyak saham yang lolos kriteria pada data terbaru.
  final int lolosSemua;

  /// Kode yang lolos tetapi dilewati karena sudah dianalisa.
  final List<String> dilewati;

  /// Tanggal data terbaru yang dipakai; null bila tidak ada tanggal.
  final DateTime? tanggalData;

  /// Tidak ada kandidat sama sekali ("tidak ada kandidat", bukan daftar kosong
  /// tanpa penjelasan).
  bool get kosong => terpilih.isEmpty;
}

/// Memilih kandidat dari [semua]. Hanya baris bertanggal sama dengan tanggal
/// data terbaru yang ikut (saham tertinggal tidak). Saham di
/// [sudahDianalisa] dilewati dan diganti peringkat berikutnya.
PilihanKandidatNaik pilihKandidatNaik(
  List<BarisPemindai> semua, {
  Set<String> sudahDianalisa = const {},
  int maks = jumlahKandidatNaik,
}) {
  final acuan = tanggalDataTerbaru(semua);
  if (acuan == null) {
    return const PilihanKandidatNaik(
      terpilih: [],
      lolosSemua: 0,
      dilewati: [],
      tanggalData: null,
    );
  }
  final lolos = [
    for (final b in semua)
      if (b.tanggal != null &&
          DateTime.utc(b.tanggal!.year, b.tanggal!.month, b.tanggal!.day) ==
              acuan &&
          lolosKriteriaNaik(b))
        b,
  ]..sort(bandingkanKandidatNaik);
  final dilewati = [
    for (final b in lolos)
      if (sudahDianalisa.contains(b.kode)) b.kode,
  ];
  return PilihanKandidatNaik(
    terpilih: [
      for (final b in lolos)
        if (!sudahDianalisa.contains(b.kode)) b,
    ].take(maks).toList(),
    lolosSemua: lolos.length,
    dilewati: dilewati,
    tanggalData: acuan,
  );
}
