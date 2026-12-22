/// Parser perintah untuk bar perintah.
///
/// TATA BAHASA INI USULAN (belum diputuskan Ikhsan; panduan C.4 menyebut
/// "tata bahasa belum diputuskan"). Dukungan minimal:
///
/// - `KODE`            memilih saham dan membuka Detail saham (mis. `BBCA`);
/// - `IHSG`            memilih IHSG (`^JKSE`) dan membuka tab IHSG;
/// - `DETAIL KODE`     membuka Detail saham untuk KODE;
/// - `SWING KODE`      membuka Analisa swing untuk KODE;
/// - `NEWS KODE`       membuka Berita untuk KODE;
/// - `TEKNIKAL`        membuka tab Teknikal (edukasi, tanpa kode; USULAN
///                     27 Nov 2026).
///
/// Besar kecil huruf tidak berpengaruh. Satu kata `NEWS` dibaca sebagai KODE
/// saham "NEWS" (4 huruf), bukan perintah tanpa kode.
library;

import '../idx/kode_saham.dart';

/// Halaman tujuan perintah berkata kerja.
enum HalamanPerintah {
  /// Detail saham.
  detail,

  /// Analisa swing.
  swing,

  /// Berita.
  berita,
}

/// Hasil penguraian masukan bar perintah.
sealed class Perintah {
  const Perintah();
}

/// Masukan kosong: tidak melakukan apa-apa.
final class PerintahKosong extends Perintah {
  /// Membuat perintah kosong.
  const PerintahKosong();
}

/// Memilih saham dan membuka Detail (IHSG: tab IHSG).
final class PilihSaham extends Perintah {
  /// Membuat perintah pilih saham.
  const PilihSaham(this.kode);

  /// Kode saham (4 huruf kapital) atau [kodeIhsgYahoo].
  final String kode;
}

/// Membuka [halaman] untuk saham [kode].
final class BukaHalaman extends Perintah {
  /// Membuat perintah buka halaman.
  const BukaHalaman(this.halaman, this.kode);

  /// Halaman tujuan.
  final HalamanPerintah halaman;

  /// Kode saham atau [kodeIhsgYahoo].
  final String kode;
}

/// Membuka tab Teknikal. Tidak memilih saham karena isinya DATA CONTOH.
final class BukaTeknikal extends Perintah {
  /// Membuat perintah buka Teknikal.
  const BukaTeknikal();
}

/// Masukan tidak bisa dijalankan; [pesan] siap ditampilkan.
final class PerintahSalah extends Perintah {
  /// Membuat perintah salah.
  const PerintahSalah(this.pesan);

  /// Pesan galat.
  final String pesan;
}

/// Pesan bila kata kerja dipakai tanpa kode.
const String pesanButuhKode = 'Perintah ini butuh kode. Contoh: DETAIL BBCA';

/// Pesan bila TEKNIKAL diberi kode.
const String pesanTeknikalTanpaKode =
    'TEKNIKAL tidak memakai kode saham. Ketik TEKNIKAL saja.';

/// Pesan bila perintah tidak dikenal.
const String pesanPerintahTidakDikenal =
    'Perintah tidak dikenal. Contoh: BBCA, DETAIL BBCA, SWING BBCA, NEWS BBCA';

const Map<String, HalamanPerintah> _kataKerja = {
  'DETAIL': HalamanPerintah.detail,
  'SWING': HalamanPerintah.swing,
  'NEWS': HalamanPerintah.berita,
};

/// Kata perintah tab Teknikal.
const String _kataTeknikal = 'TEKNIKAL';

/// Mengubah satu kata menjadi kode: "IHSG" atau "^JKSE" menjadi
/// [kodeIhsgYahoo]; selain itu harus 4 huruf. Mengembalikan null bila tidak
/// valid.
String? _kode(String kata) {
  final besar = kata.toUpperCase();
  if (besar == labelIhsg || besar == kodeIhsgYahoo) return kodeIhsgYahoo;
  final hasil = validasiKode(besar);
  return hasil is KodeValid ? hasil.kode : null;
}

/// Mengurai [masukan] dari bar perintah. Tidak melempar.
Perintah uraiPerintah(String masukan) {
  final kata = masukan.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
  if (kata.isEmpty) return const PerintahKosong();

  if (kata.length == 1) {
    final satu = kata.first.toUpperCase();
    // TEKNIKAL 8 huruf, jadi tidak mungkin kode saham.
    if (satu == _kataTeknikal) return const BukaTeknikal();
    // DETAIL dan SWING tidak mungkin kode 4 huruf; NEWS bisa, jadi dibaca kode.
    if (satu == 'DETAIL' || satu == 'SWING') {
      return const PerintahSalah(pesanButuhKode);
    }
    final kode = _kode(satu);
    return kode == null ? const PerintahSalah(pesanKodeTidakValid) : PilihSaham(kode);
  }

  if (kata.length == 2) {
    if (kata.first.toUpperCase() == _kataTeknikal) {
      return const PerintahSalah(pesanTeknikalTanpaKode);
    }
    final halaman = _kataKerja[kata.first.toUpperCase()];
    if (halaman == null) return const PerintahSalah(pesanPerintahTidakDikenal);
    final kode = _kode(kata[1]);
    return kode == null
        ? const PerintahSalah(pesanKodeTidakValid)
        : BukaHalaman(halaman, kode);
  }

  return const PerintahSalah(pesanPerintahTidakDikenal);
}
