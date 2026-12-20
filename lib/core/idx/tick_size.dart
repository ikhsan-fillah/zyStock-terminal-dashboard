/// Fraksi harga (tick size) saham IDX.
library;

/// Satu baris tabel fraksi: harga mulai dari [batasBawah] (inklusif) memakai
/// tick [tick].
typedef BarisTick = ({int batasBawah, int tick});

/// Tabel fraksi harga, urut naik.
///
/// PERLU DICEK ke sumber resmi BEI (Q11). Tabel ini diambil dari kode mockup
/// di kanvas, bukan dari dokumen BEI. Jangan dipakai membulatkan SL dan TP
/// sebagai nilai final sebelum diverifikasi.
const List<BarisTick> tabelTick = [
  (batasBawah: 0, tick: 1), // di bawah 200
  (batasBawah: 200, tick: 2), // 200 sampai kurang dari 500
  (batasBawah: 500, tick: 5), // 500 sampai kurang dari 2.000
  (batasBawah: 2000, tick: 10), // 2.000 sampai kurang dari 5.000
  (batasBawah: 5000, tick: 25), // 5.000 ke atas
];

/// Tick size untuk [harga]. Null bila [harga] null, NaN, tak hingga, atau
/// tidak positif (tidak ada tick untuk harga yang tidak bermakna).
int? tickSize(num? harga) {
  if (harga == null || !harga.isFinite || harga <= 0) return null;
  var tick = tabelTick.first.tick;
  for (final baris in tabelTick) {
    if (harga >= baris.batasBawah) tick = baris.tick;
  }
  return tick;
}

/// Membulatkan [harga] ke kelipatan tick terdekat (seri dibulatkan ke atas).
/// Tick ditentukan dari band harga ASLI. Hasil minimal satu tick. Null bila
/// [tickSize] null.
int? bulatkanKeTick(num? harga) {
  final tick = tickSize(harga);
  if (tick == null) return null;
  final kelipatan = (harga!.toDouble() / tick).round();
  return (kelipatan < 1 ? 1 : kelipatan) * tick;
}

/// Apakah [harga] sudah kelipatan tick untuk bandnya.
bool kelipatanTick(num? harga) {
  final tick = tickSize(harga);
  if (tick == null) return false;
  return harga! % tick == 0;
}

/// Satu level harga yang dibulatkan ke fraksi IDX terdekat.
///
/// Dicatat di hasil validasi supaya rincian bisa menyebut angka asli dan
/// angka setelah pembulatan.
final class PembulatanFraksi {
  /// Membuat catatan pembulatan.
  const PembulatanFraksi({
    required this.nama,
    required this.asli,
    required this.hasil,
    required this.tick,
  });

  /// Nama level, mis. `tp2` atau `sl`.
  final String nama;

  /// Harga dari jawaban model, sebelum dibulatkan.
  final double asli;

  /// Harga setelah dibulatkan; kelipatan [tick].
  final int hasil;

  /// Fraksi yang dipakai, ditentukan dari band harga asli.
  final int tick;

  /// Selisih mutlak antara [asli] dan [hasil] (kurang dari [tick]).
  double get selisih => (hasil - asli).abs();
}

/// Membulatkan [nilai] ke kelipatan tick terdekat bila selisihnya kurang dari
/// satu fraksi (pilihan Ikhsan, 20 Des 2026).
///
/// Mengembalikan null, dan nilai dibiarkan untuk diperiksa pemeriksa, bila:
/// - [nilai] sudah kelipatan tick, null, atau tidak bermakna;
/// - [nilai] kurang dari Rp1 (harga IDX terendah; tidak ada yang dibulatkan);
/// - selisihnya satu fraksi atau lebih. Dengan pembulatan ke terdekat, selisih
///   selalu tidak lebih dari setengah fraksi, jadi cabang ini tidak tercapai
///   untuk pembulatan terdekat; tetap ada sebagai penjaga.
///
/// Tick ditentukan dari band harga asli, sama dengan [bulatkanKeTick].
PembulatanFraksi? bulatkanSatuFraksi(String nama, num? nilai) {
  if (nilai == null || !nilai.isFinite || nilai < 1) return null;
  if (kelipatanTick(nilai)) return null;
  final tick = tickSize(nilai);
  final hasil = bulatkanKeTick(nilai);
  if (tick == null || hasil == null) return null;
  final catatan = PembulatanFraksi(
    nama: nama,
    asli: nilai.toDouble(),
    hasil: hasil,
    tick: tick,
  );
  if (catatan.selisih >= tick) return null;
  return catatan;
}
