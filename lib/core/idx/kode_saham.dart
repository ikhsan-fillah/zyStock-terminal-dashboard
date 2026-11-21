/// Kode saham IDX dan kode indeks.
library;

/// Kode IHSG di Yahoo (dan di data zyStock). IHSG hanya ada di aplikasi dan
/// tidak masuk tabel `watchlist`.
const String kodeIhsgYahoo = '^JKSE';

/// Label tampilan untuk IHSG.
const String labelIhsg = 'IHSG';

/// Pesan galat bila kode bukan 4 huruf. Sama dengan desain.
const String pesanKodeTidakValid = 'Kode IDX harus 4 huruf.';

/// Apakah [kode] kode indeks (berawalan "^"), mis. `^JKSE`. Indeks tidak
/// dibulatkan ke tick dan tampil 2 desimal (USULAN).
bool isIndeks(String kode) => kode.startsWith('^');

/// Label untuk ditampilkan: "IHSG" untuk [kodeIhsgYahoo], selain itu kodenya.
String labelKode(String kode) => kode == kodeIhsgYahoo ? labelIhsg : kode;

/// Hasil validasi kode saham.
sealed class HasilKode {
  const HasilKode();
}

/// Kode valid, sudah dinormalkan ke huruf besar.
final class KodeValid extends HasilKode {
  /// Membuat hasil valid.
  const KodeValid(this.kode);

  /// Kode 4 huruf kapital.
  final String kode;
}

/// Kode tidak valid, dengan [pesan] untuk ditampilkan.
final class KodeTidakValid extends HasilKode {
  /// Membuat hasil tidak valid.
  const KodeTidakValid([this.pesan = pesanKodeTidakValid]);

  /// Pesan galat.
  final String pesan;
}

final RegExp _empatHuruf = RegExp(r'^[A-Za-z]{4}$');

/// Memvalidasi kode saham: tepat 4 huruf A-Z (tanpa peduli besar kecil),
/// dinormalkan ke huruf besar. Spasi di ujung diabaikan. Kode indeks seperti
/// `^JKSE` BUKAN kode saham dan ditolak di sini.
HasilKode validasiKode(String masukan) {
  final bersih = masukan.trim();
  if (!_empatHuruf.hasMatch(bersih)) return const KodeTidakValid();
  return KodeValid(bersih.toUpperCase());
}

/// Pesan bila [kode] valid tetapi belum punya data harga di zyStock.
String pesanTidakAdaData(String kode) =>
    '$kode belum ada datanya di zyStock (harus ada dari Yahoo).';

/// Pesan bila IHSG dibuka di Detail: IHSG adalah indeks, hanya dilihat di
/// Utama.
const String pesanDetailHanyaSaham =
    'IHSG adalah indeks, bukan saham, jadi tidak ada halaman Detail untuknya. '
    'Lihat IHSG di layar Utama.';
