/// Urutan dan pencarian halaman Daftar saham di HP (MD4, MD5). Dart murni.
library;

/// MD3. Urutan yang bisa dipilih; [bergerak] bawaan.
enum UrutDaftar { bergerak, naik, turun, kode }

/// Satu saham untuk diurutkan; persen null = "-".
typedef ButirUrut = ({String kode, double? persen});

/// MD4. Paling bergerak = |persen| terbesar dulu, Naik = terbesar dulu,
/// Turun = terkecil dulu. Persen null selalu paling bawah; bila sama, menurut
/// kode.
List<String> urutDaftar(Iterable<ButirUrut> butir, UrutDaftar urut) {
  double nilai(double p) => switch (urut) {
    UrutDaftar.bergerak => -p.abs(),
    UrutDaftar.naik => -p,
    UrutDaftar.turun => p,
    UrutDaftar.kode => 0,
  };
  final daftar = butir.toList()
    ..sort((a, b) {
      final x = a.persen;
      final y = b.persen;
      if (urut != UrutDaftar.kode && (x == null) != (y == null)) {
        return x == null ? 1 : -1;
      }
      if (urut != UrutDaftar.kode && x != null && y != null) {
        final c = nilai(x).compareTo(nilai(y));
        if (c != 0) return c;
      }
      return a.kode.compareTo(b.kode);
    });
  return [for (final b in daftar) b.kode];
}

/// MD5. Kode yang berawalan [ketikan]; ketikan kosong = semuanya.
List<String> cocokkanKode(Iterable<String> kode, String ketikan) {
  final q = ketikan.trim().toUpperCase();
  return [
    for (final k in kode)
      if (k.toUpperCase().startsWith(q)) k,
  ];
}
