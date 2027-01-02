/// Tipe masukan murni dan hitungan indikator untuk prompt analisa swing B.
/// Murni Dart: tidak mengimpor model Flutter, Riverpod, atau Supabase.
///
/// Pemetaan dari `PriceBar`, `MlPrediction`, dan baris broker ke tipe di sini
/// dikerjakan tahap B5. Hitungan memanggil fungsi yang SUDAH ADA di
/// `lib/core/indikator/indikator.dart` (sma, rsiWilder, stochRsi, macd,
/// supportResist); di sini hanya penataan deret per bar dan hitungan tipis
/// yang belum ada (VMA20 mutlak dalam lot, MA20 lima bar sebelumnya).
library;

import '../../indikator/indikator.dart';

/// Satu bar harian. Volume dalam LEMBAR (seperti `price_history.volume`;
/// 1 lot = 100 lembar). Harga dalam rupiah.
///
/// Aturan d (nol sungguhan vs tidak ada data):
/// - Volume boleh null (`PriceBar.volume` nullable) = TIDAK ADA data, ditulis
///   "-" dan tidak pernah diganti 0. Volume 0 = nol sungguhan.
/// - Harga (buka/tinggi/rendah/tutup) wajib ada. Pemanggil (B5) harus
///   menyingkirkan bar yang salah satu harganya null SEBELUM membuat
///   [BarHargaB] dan sebelum menyetor tanggal ke `tentukanTanggalAcuan`: bar
///   tanpa harga bukan bar (konsisten dengan G2, jumlah bar minimum dihitung
///   dari bar berharga lengkap saja), dan tidak diisi harga pengganti.
class BarHargaB {
  /// Membuat bar.
  const BarHargaB({
    required this.tanggal,
    required this.buka,
    required this.tinggi,
    required this.rendah,
    required this.tutup,
    required this.volumeLembar,
  });

  /// Tanggal bar (hanya tanggalnya yang dipakai).
  final DateTime tanggal;

  /// Harga buka.
  final double buka;

  /// Harga tertinggi.
  final double tinggi;

  /// Harga terendah.
  final double rendah;

  /// Harga tutup.
  final double tutup;

  /// Volume dalam lembar; null = tidak ada data.
  final double? volumeLembar;

  /// Volume dalam lot (lembar / 100), pecahan dipertahankan; null bila
  /// [volumeLembar] null.
  double? get volumeLot {
    final v = volumeLembar;
    return v == null ? null : v / 100;
  }
}

/// Satu baris tabel "Indikator 15 bar terakhir". Nilai null = belum cukup
/// data (ditulis "-", bukan 0; aturan d).
class BarisIndikatorB {
  /// Membuat baris.
  const BarisIndikatorB({
    required this.tanggal,
    required this.tutup,
    required this.ma20,
    required this.ma50,
    required this.macd,
    required this.sinyal,
    required this.histogram,
    required this.rsi14,
    required this.stochK,
    required this.stochD,
    required this.volumeLembar,
    required this.vma20Lot,
  });

  /// Tanggal bar.
  final DateTime tanggal;

  /// Harga tutup.
  final double tutup;

  /// MA20.
  final double? ma20;

  /// MA50.
  final double? ma50;

  /// Garis MACD 12-26-9.
  final double? macd;

  /// Garis sinyal MACD.
  final double? sinyal;

  /// Histogram MACD.
  final double? histogram;

  /// RSI 14 (Wilder).
  final double? rsi14;

  /// Stoch RSI %K (14-14-3-3).
  final double? stochK;

  /// Stoch RSI %D.
  final double? stochD;

  /// Volume bar dalam lembar; null = tidak ada data.
  final double? volumeLembar;

  /// Rata-rata volume 20 bar (termasuk bar ini) dalam LOT, pecahan
  /// dipertahankan. Null bila bar kurang dari 20 atau ada volume yang tidak
  /// ada datanya dalam jendela 20 bar itu (rata-rata parsial tidak disajikan).
  final double? vma20Lot;
}

/// Tertinggi dan terendah satu jendela; null bila bar kurang dari jendela.
typedef RentangHargaB = ({double? tertinggi, double? terendah});

/// Ringkasan teknikal pada tanggal acuan.
class RingkasanAcuanB {
  /// Membuat ringkasan.
  const RingkasanAcuanB({
    required this.tanggal,
    required this.tutup,
    required this.ma20,
    required this.ma20LimaBarSebelumnya,
    required this.ma50,
    required this.macd,
    required this.sinyal,
    required this.histogram,
    required this.rsi14,
    required this.stochK,
    required this.stochD,
    required this.volumeLembar,
    required this.vma20Lot,
    required this.rentang20,
    required this.rentang60,
    required this.rentang120,
  });

  /// Tanggal bar acuan.
  final DateTime tanggal;

  /// Harga tutup acuan.
  final double tutup;

  /// MA20 pada bar acuan.
  final double? ma20;

  /// MA20 pada bar lima bar sebelum bar acuan (dasar arah MA20).
  final double? ma20LimaBarSebelumnya;

  /// MA50.
  final double? ma50;

  /// Garis MACD.
  final double? macd;

  /// Garis sinyal.
  final double? sinyal;

  /// Histogram.
  final double? histogram;

  /// RSI 14.
  final double? rsi14;

  /// Stoch RSI %K.
  final double? stochK;

  /// Stoch RSI %D.
  final double? stochD;

  /// Volume bar acuan dalam lembar; null = tidak ada data.
  final double? volumeLembar;

  /// VMA20 dalam lot.
  final double? vma20Lot;

  /// Tertinggi/terendah 20 bar.
  final RentangHargaB rentang20;

  /// Tertinggi/terendah 60 bar.
  final RentangHargaB rentang60;

  /// Tertinggi/terendah 120 bar.
  final RentangHargaB rentang120;
}

/// Hasil [hitungIndikatorAnalisaB].
class HasilIndikatorB {
  /// Membuat hasil.
  const HasilIndikatorB({required this.deret, required this.acuan});

  /// Satu baris per bar, urut tanggal naik (sejajar dengan bar terurut).
  final List<BarisIndikatorB> deret;

  /// Ringkasan bar terakhir.
  final RingkasanAcuanB acuan;
}

/// Jumlah bar pada tabel indikator di prompt.
const int jumlahBarIndikatorPrompt = 15;

/// Jumlah bar pada tabel harga di prompt.
const int jumlahBarHargaPrompt = 120;

/// Selisih indeks MA20 "5 bar sebelumnya" (cocok dengan prompt sistem).
const int selisihBarMa20Arah = 5;

/// Menghitung semua indikator dari [bar] (urutan bebas; diurutkan menurut
/// tanggal naik, tanggal ganda dibuang lewat [urutkanBarB]: yang terakhir
/// muncul dipakai, sama dengan `tentukanTanggalAcuan` yang menghitung tanggal
/// unik). Melempar [ArgumentError] bila [bar] kosong.
///
/// Bar harus sudah berharga lengkap (lihat [BarHargaB]). Volume yang null
/// membuat VMA20 pada jendela yang memuatnya null; indikator harga tidak
/// terpengaruh.
///
/// Catatan keterbatasan: deret yang rekursif (EMA di MACD, Wilder di RSI)
/// bergantung pada panjang riwayat. Dengan 120 bar saja hasilnya sedikit
/// berbeda dari yang dihitung dari riwayat penuh; pemanggil sebaiknya memberi
/// SEMUA bar yang tersedia, bukan hanya 120 (jawaban bawaan USULAN, B5).
HasilIndikatorB hitungIndikatorAnalisaB(List<BarHargaB> bar) {
  if (bar.isEmpty) throw ArgumentError('bar tidak boleh kosong');
  final urut = urutkanBarB(bar);
  final tutup = [for (final b in urut) b.tutup];
  final tinggi = [for (final b in urut) b.tinggi];
  final rendah = [for (final b in urut) b.rendah];
  final volLot = [for (final b in urut) b.volumeLot];

  final ma20 = sma(tutup, 20);
  final ma50 = sma(tutup, 50);
  final m = macd(tutup);
  final rsi = rsiWilder(tutup);
  final st = stochRsi(tutup);
  final vma20 = _vmaLot(volLot, 20);

  final deret = List<BarisIndikatorB>.generate(
    urut.length,
    (i) => BarisIndikatorB(
      tanggal: urut[i].tanggal,
      tutup: tutup[i],
      ma20: ma20[i],
      ma50: ma50[i],
      macd: m.garis[i],
      sinyal: m.sinyal[i],
      histogram: m.histogram[i],
      rsi14: rsi[i],
      stochK: st.k[i],
      stochD: st.d[i],
      volumeLembar: urut[i].volumeLembar,
      vma20Lot: vma20[i],
    ),
  );

  final akhir = urut.length - 1;
  final indeksLalu = akhir - selisihBarMa20Arah;
  RentangHargaB rentang(int n) {
    final r = supportResist(rendah, tinggi, n);
    return (tertinggi: r.resist, terendah: r.support);
  }

  final a = deret[akhir];
  return HasilIndikatorB(
    deret: deret,
    acuan: RingkasanAcuanB(
      tanggal: a.tanggal,
      tutup: a.tutup,
      ma20: a.ma20,
      ma20LimaBarSebelumnya: indeksLalu >= 0 ? ma20[indeksLalu] : null,
      ma50: a.ma50,
      macd: a.macd,
      sinyal: a.sinyal,
      histogram: a.histogram,
      rsi14: a.rsi14,
      stochK: a.stochK,
      stochD: a.stochD,
      volumeLembar: a.volumeLembar,
      vma20Lot: a.vma20Lot,
      rentang20: rentang(20),
      rentang60: rentang(60),
      rentang120: rentang(120),
    ),
  );
}

/// Rata-rata bergerak sederhana atas volume lot yang boleh null. Sama dengan
/// `sma` (jumlah jendela dihitung ulang), tetapi null bila ada nilai yang
/// tidak ada (null atau tidak finite) dalam jendela: jumlah parsial tidak
/// boleh tampil sebagai rata-rata (aturan d).
List<double?> _vmaLot(List<double?> lot, int n) {
  final hasil = List<double?>.filled(lot.length, null);
  for (var i = n - 1; i < lot.length; i++) {
    var jumlah = 0.0;
    var lengkap = true;
    for (var j = i - n + 1; j <= i; j++) {
      final v = lot[j];
      if (v == null || !v.isFinite) {
        lengkap = false;
        break;
      }
      jumlah += v;
    }
    if (lengkap) hasil[i] = jumlah / n;
  }
  return hasil;
}

/// Salinan [bar] terurut menurut tanggal naik dengan tanggal ganda dibuang.
///
/// Dua bar yang tanggal kalendernya sama (jam diabaikan) dianggap satu bar;
/// yang TERAKHIR muncul dalam [bar] dipertahankan (pembaruan belakangan
/// menimpa). Perilaku ini sama dengan `tentukanTanggalAcuan` yang menghitung
/// bar unik, sehingga jumlah bar, deret indikator, dan tabel harga di prompt
/// konsisten.
List<BarHargaB> urutkanBarB(List<BarHargaB> bar) {
  final perTanggal = <DateTime, BarHargaB>{};
  for (final b in bar) {
    final t = b.tanggal;
    perTanggal[DateTime.utc(t.year, t.month, t.day)] = b;
  }
  final kunci = perTanggal.keys.toList()..sort();
  return [for (final k in kunci) perTanggal[k]!];
}
