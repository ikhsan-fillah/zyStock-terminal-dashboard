/// Aturan kecil tab IHSG app HP. Murni Dart.
library;

import '../broker/kategori_broker.dart';
import '../format/format_angka.dart';
import '../berita/hari_bursa.dart';

/// Rentang grafik IHSG. Jumlah bar USULAN (hari bursa).
enum RentangIhsg {
  /// 1 bulan.
  b1('1B', '1 bulan', 21),

  /// 3 bulan.
  b3('3B', '3 bulan', 63),

  /// 6 bulan.
  b6('6B', '6 bulan', 126),

  /// 1 tahun.
  t1('1T', '1 tahun', 250),

  /// Semua yang dimuat (sekitar 5 tahun).
  maks('Maks', 'seluruh riwayat', jumlahBarIhsgMaks);

  const RentangIhsg(this.label, this.nama, this.jumlahBar);

  /// Tulisan tombol.
  final String label;

  /// Nama untuk pembaca layar.
  final String nama;

  /// Bar terakhir yang digambar.
  final int jumlahBar;

  /// Bar yang diminta ke server: riwayat panjang hanya dimuat saat dipilih.
  int get jumlahDimuat =>
      this == RentangIhsg.maks ? jumlahBarIhsgMaks : jumlahBarIhsg;
}

/// Bar IHSG untuk grafik sampai 1 tahun dan teknikal ringkas. Cukup panjang
/// supaya MACD dan Stoch RSI sama dengan hitungan dari 5 tahun.
const int jumlahBarIhsg = 260;

/// Bar IHSG untuk rentang "Maks" (sama dengan chart desktop).
const int jumlahBarIhsgMaks = 1300;

/// Keadaan bursa menurut jam [sekarang] (instan), untuk kepala layar. USULAN:
/// buka 09.00 sampai 16.00 WIB pada hari bursa, tanpa membedakan jeda siang.
String teksStatusBursa(DateTime sekarang) {
  final wib = sekarang.toUtc().add(const Duration(hours: 7));
  if (!hariKerja(DateTime.utc(wib.year, wib.month, wib.day))) {
    return 'Bursa libur';
  }
  if (wib.hour < 9) return 'Pasar belum buka';
  if (wib.hour < 16) return 'Pasar sedang buka';
  return 'Pasar sudah tutup';
}

/// Kata MACD: arah histogram dibanding bar sebelumnya. USULAN, belum
/// diputuskan. "-" bila salah satu tidak ada.
String kataMacd(double? histogram, double? sebelumnya) {
  if (histogram == null || sebelumnya == null) return teksKosong;
  if (histogram > sebelumnya) return 'Menguat';
  if (histogram < sebelumnya) return 'Melemah';
  return 'Tetap';
}

/// Teks tag kategori satu kelompok broker di kartu watchlist: "BIG akum",
/// "BIG dist", "BIG campur" (7D dan 1M berbeda), atau "BIG -" bila 7D atau 1M
/// kosong atau harinya belum lengkap. Aturannya sama dengan Orbit desktop.
/// Kata "campur" USULAN.
String teksKategoriKartu(String kelompok, KategoriKelompok? k, bool cukup) {
  if (k == null || !cukup) return '$kelompok $teksKosong';
  return switch (k.konsisten) {
    ArahKategori.akumulasi => '$kelompok akum',
    ArahKategori.distribusi => '$kelompok dist',
    // Hanya "campur" bila keduanya terisi; 3M saja tidak cukup.
    _ when k.d7 != ArahKategori.kosong && k.m1 != ArahKategori.kosong =>
      '$kelompok campur',
    _ => '$kelompok $teksKosong',
  };
}

/// Angka ringkas untuk layar sempit: "1,2 rb", "3,4 jt", "5,6 M", "1,5 T"
/// (R17, akhiran USULAN). Di bawah seribu ditulis penuh; null menjadi "-".
/// Belum dipakai di tab IHSG karena tab ini tidak menampilkan volume atau
/// nilai rupiah.
String teksRingkasHp(double? nilai) {
  if (!adaNilai(nilai)) return teksKosong;
  final tanda = nilai! < 0 ? tandaMinus : '';
  final mutlak = nilai.abs();
  if (mutlak < 1000) return '$tanda${formatInt(mutlak)}';
  const satuan = [(1e3, 'rb'), (1e6, 'jt'), (1e9, 'M'), (1e12, 'T')];
  var i = 0;
  while (i < satuan.length - 1 && mutlak >= satuan[i + 1].$1) {
    i++;
  }
  // Pembulatan yang mencapai 1.000 pindah ke satuan berikutnya.
  if (i < satuan.length - 1 &&
      double.parse((mutlak / satuan[i].$1).toStringAsFixed(1)) >= 1000) {
    i++;
  }
  var angka = formatDesimal(mutlak / satuan[i].$1, 1);
  if (angka.endsWith(',0')) angka = angka.substring(0, angka.length - 2);
  return '$tanda$angka ${satuan[i].$2}';
}
