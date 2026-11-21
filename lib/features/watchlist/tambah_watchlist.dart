import '../../core/idx/kode_saham.dart';
import '../../data/models/watchlist_item.dart';
import '../../data/repositories/harga_repository.dart';
import '../../data/repositories/watchlist_galat.dart';
import '../../data/repositories/watchlist_repository.dart';

/// Hasil percobaan menambah saham ke watchlist.
sealed class HasilTambah {
  const HasilTambah();
}

/// Saham tertulis ke watchlist (baru atau diaktifkan lagi).
final class TambahBerhasil extends HasilTambah {
  /// Membuat hasil berhasil untuk [kode].
  const TambahBerhasil(this.kode, {this.diaktifkanKembali = false});

  /// Kode yang ditambahkan.
  final String kode;

  /// Apakah barisnya sudah ada dan hanya diaktifkan lagi.
  final bool diaktifkanKembali;
}

/// Masukan ditolak sebelum atau saat menulis, dengan [pesan] untuk kolom input.
final class TambahDitolak extends HasilTambah {
  /// Membuat penolakan.
  const TambahDitolak(this.pesan);

  /// Pesan Indonesia untuk pengguna.
  final String pesan;
}

/// Pesan bila pengguna mengetik IHSG: indeks ini tersemat di aplikasi.
const String pesanIhsgTersemat =
    'IHSG sudah tersemat di paling atas watchlist.';

/// Pesan bila kode sudah aktif di watchlist.
String pesanSudahAda(String kode) => '$kode sudah ada di watchlist.';

/// Memvalidasi [masukan] lalu menambahkannya ke watchlist. Urutan (panduan P7):
///  a. 4 huruf ([validasiKode]);
///  b. belum ada di [aktif];
///  c. bukan IHSG;
///  d. punya bar di `price_history` (lewat [harga]);
///  e. tulis lewat [watchlist] (satu-satunya penulisan yang diizinkan).
///
/// Penolakan dikembalikan sebagai [TambahDitolak]. Galat jaringan atau RLS
/// dilempar (diteruskan dari repositori) agar penampil menampilkannya, tidak
/// ditelan di sini.
Future<HasilTambah> tambahKeWatchlist(
  String masukan, {
  required List<WatchlistItem> aktif,
  required HargaRepository harga,
  required WatchlistRepository watchlist,
}) async {
  final hasil = validasiKode(masukan);
  if (hasil is KodeTidakValid) return TambahDitolak(hasil.pesan);
  final kode = (hasil as KodeValid).kode;

  if (aktif.any((e) => e.aktif && e.ticker == kode)) {
    return TambahDitolak(pesanSudahAda(kode));
  }
  if (kode == labelIhsg) return const TambahDitolak(pesanIhsgTersemat);

  final bar = await harga.bar(kode, jumlah: 1);
  if (bar.isEmpty) return TambahDitolak(pesanTidakAdaData(kode));

  final tulis = await watchlist.tambah(kode);
  return switch (tulis) {
    HasilTulisWatchlist.ditambahkan => TambahBerhasil(kode),
    HasilTulisWatchlist.diaktifkanKembali => TambahBerhasil(
      kode,
      diaktifkanKembali: true,
    ),
    HasilTulisWatchlist.sudahAktif => TambahDitolak(pesanSudahAda(kode)),
  };
}

/// Pesan Indonesia untuk galat apa pun dari alur tambah/nonaktifkan.
String pesanGalatTulis(Object galat) => WatchlistGalat.dari(galat).pesan;
