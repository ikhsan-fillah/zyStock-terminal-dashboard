/// Penyusun hasil "Teknikal saham": satu fungsi murni yang memanggil kesembilan
/// kategori. Dart murni: tanpa Flutter, tanpa klien Supabase, tanpa kueri.
library;

import '../../../core/indikator/sr_fibo.dart';
import '../../../data/models/price_bar.dart';
import 'aturan_umum.dart';
import 'kategori_bentuk_harga.dart';
import 'kategori_candlestick.dart';
import 'kategori_indikator.dart';
import 'model_hasil.dart';

/// Pesan galat bila satu kategori melempar galat tak terduga.
const String galatTakTerduga = 'perhitungan kategori ini gagal';

/// Menghitung sembilan kategori atas [bar] (harga harian saham [kode]).
///
/// - Bar dengan OHLC tidak lengkap dibuang, sisanya diurutkan menurut tanggal
///   (terlama dulu). Bar terakhir dianggap bar akhir hari yang sudah tertutup.
/// - [hariBursaTerakhir] diberikan pemanggil (pembantu kalender app); dipakai
///   untuk status segar atau basi.
/// - [dimatikan] mematikan hitungan (status `dimatikan`); kesembilan kategori
///   tetap diisi supaya model utuh.
/// - Satu kategori yang melempar galat menjadi [Galat]; kategori lain tetap
///   dihitung.
/// - [hitungSupportResist] dipanggil SEKALI ([srDari]) dan hasilnya dibagi ke
///   kartu S/R dan deteksi breakout.
HasilTeknikalSaham hitungTeknikalSaham(
  String kode,
  List<PriceBar> bar,
  DateTime hariBursaTerakhir, {
  bool dimatikan = false,
}) {
  final lengkap = [
    for (final b in bar)
      if (b.lengkap) b,
  ]..sort((a, b) => a.tradeDate.compareTo(b.tradeDate));

  HasilKategori jaga(
    KategoriTeknikal kategori,
    HasilKategori Function() hitung,
  ) {
    try {
      return hitung();
    } on Object {
      return Galat(kategori, pesan: galatTakTerduga);
    }
  }

  // S/R dihitung sekali; galatnya ikut ke kartu yang memakainya.
  HasilSr? sr;
  Object? galatSr;
  try {
    sr = srDari(lengkap);
  } on Object catch (e) {
    galatSr = e;
  }
  HasilKategori pakaiSr(
    KategoriTeknikal kategori,
    HasilKategori Function(HasilSr) hitung,
  ) => jaga(kategori, () {
    if (galatSr != null) throw galatSr;
    return hitung(sr!);
  });

  final hasil = <KategoriTeknikal, HasilKategori>{
    KategoriTeknikal.bentukHarga: pakaiSr(
      KategoriTeknikal.bentukHarga,
      (s) => hitungKategoriBentukHarga(lengkap, s),
    ),
    KategoriTeknikal.stochRsi: jaga(
      KategoriTeknikal.stochRsi,
      () => hitungKategoriStochRsi(lengkap),
    ),
    KategoriTeknikal.macd: jaga(
      KategoriTeknikal.macd,
      () => hitungKategoriMacd(lengkap),
    ),
    KategoriTeknikal.candlestick: jaga(
      KategoriTeknikal.candlestick,
      () => hitungKategoriCandlestick(lengkap),
    ),
    KategoriTeknikal.ma: jaga(
      KategoriTeknikal.ma,
      () => hitungKategoriMa(lengkap),
    ),
    KategoriTeknikal.bollinger: jaga(
      KategoriTeknikal.bollinger,
      () => hitungKategoriBollinger(lengkap),
    ),
    KategoriTeknikal.srPivot: pakaiSr(
      KategoriTeknikal.srPivot,
      (s) => hitungKategoriSr(lengkap, s),
    ),
    KategoriTeknikal.fibo: jaga(
      KategoriTeknikal.fibo,
      () => hitungKategoriFibo(lengkap),
    ),
    KategoriTeknikal.volumeAtr: jaga(
      KategoriTeknikal.volumeAtr,
      () => hitungKategoriVolumeAtr(lengkap),
    ),
  };

  final tanggal = lengkap.isEmpty ? null : lengkap.last.tradeDate;
  return HasilTeknikalSaham(
    kode: kode,
    tanggalBarTerakhir: tanggal,
    status: statusTeknikal(
      hasil: hasil.values,
      tanggalBarTerakhir: tanggal,
      hariBursaTerakhir: hariBursaTerakhir,
      dimatikan: dimatikan,
    ),
    hasil: hasil,
    bar: lengkap,
  );
}
