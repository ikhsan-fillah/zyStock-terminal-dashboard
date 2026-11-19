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
