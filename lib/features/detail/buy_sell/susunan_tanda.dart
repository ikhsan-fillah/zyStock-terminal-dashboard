/// Susunan tanda BUY SELL, dipakai chart desktop dan HP (MT2). Tanpa tema.
library;

import '../../../core/buy_sell/indikator_buy_sell.dart' show kunciHari;
import '../../../core/buy_sell/saham_terkuat.dart';
import '../../../core/buy_sell/siang.dart';
import '../../../core/buy_sell/titik_balik.dart';
import '../../../core/format/format_angka.dart';
import '../../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../../data/models/price_bar.dart';

/// "BUY" atau "SELL".
String namaSisi(SisiTitik s) => s == SisiTitik.buy ? 'BUY' : 'SELL';

String teksRentang((int, int)? r) =>
    r == null ? teksKosong : '${r.$1}%–${r.$2}%';

/// IN6. "saat itu sudah naik 9,0%".
String teksUbahPasti(double? persen) => persen == null
    ? teksKosong
    : 'saat itu sudah ${persen < 0 ? 'turun' : 'naik'} '
          '${formatDesimal(persen.abs(), 1)}%';

enum JenisTanda { pasti, calon, sementara, gugur }

/// Satu tanda yang digambar.
class DataTanda {
  const DataTanda({
    required this.jenis,
    required this.sisi,
    required this.tanggal,
    required this.harga,
    this.titik,
    this.terkuat = false,
    this.sebab,
    this.patah,
    this.tanggalCandle,
  });

  /// Tanda Saham terkuat (tanpa persen).
  final bool terkuat;

  /// Sebab BUY atau SELL Saham terkuat.
  final String? sebab;

  /// Hari tren patah yang mengakhiri BUY itu (ST8).
  final DateTime? patah;

  final JenisTanda jenis;
  final SisiTitik sisi;
  final DateTime tanggal;
  final double harga;

  /// LS-a. Tanggal candle tempat tanda digambar bila bukan candle titiknya.
  /// [tanggal] dan [harga] tetap milik titik: dipakai mencari kartu, kunci
  /// widget, dan daftar "Tanda sebelumnya" (LS-c).
  final DateTime? tanggalCandle;

  /// Tanggal candle untuk letak, jangkar, dan neon.
  DateTime get tanggalGambar => tanggalCandle ?? tanggal;

  /// Null untuk tanda baru hari ini.
  final TitikBalik? titik;

  String get teks {
    final s = namaSisi(sisi);
    final p = titik?.sekarang?.persen;
    return switch (jenis) {
      JenisTanda.pasti || JenisTanda.sementara => s,
      JenisTanda.calon => p == null ? s : '$s $p%',
      JenisTanda.gugur => '✕ $s',
    };
  }

  /// Label pembaca layar (LB4, IN6).
  String ucapan(String kode) {
    final s = namaSisi(sisi);
    final di = 'di ${formatHargaKode(kode, harga)}, ${tanggalSingkat(tanggal)}';
    return switch (jenis) {
      // LS-f. Tanda baru hari ini; harga dan tanggalnya milik titik.
      JenisTanda.sementara when !terkuat =>
        '$s sementara, muncul hari ini. Titik '
            '${formatHargaKode(kode, harga)}, ${tanggalSingkat(tanggal)}. '
            'Belum punya persen. Buka kartu.',
      JenisTanda.sementara =>
        '$s sementara $di. Belum punya persen. Buka kartu.',
      _ when terkuat => '$s $di. $sebab. Buka kartu.',
      JenisTanda.gugur => '$s gugur $di. Buka kartu.',
      JenisTanda.calon => '$teks $di. Buka kartu.',
      JenisTanda.pasti => '$s $di. ${ketPasti(kode)} Buka kartu.',
    };
  }

  /// IN6.
  String ketPasti(String kode) {
    final t = titik;
    final kapan = t?.tanggalPasti;
    return kapan == null
        ? 'Tanda pasti.'
        : 'Pasti ${tanggalSingkat(kapan)}, ${teksUbahPasti(t!.ubahSaatPasti)}.';
  }
}

/// Menggabungkan titik balik penutupan dengan tanda sementara. Yang sementara
/// menimpa titik di tanggal dan sisi yang sama bila baru atau gugur. Tanda baru
/// (LS-a) digambar di candle [hariIni]; calon lama tetap di titiknya (LS-d).
List<DataTanda> susunTanda(
  List<TitikBalik> titik,
  List<TandaSiang> sementara, {
  DateTime? hariIni,
}) {
  String kunci(SisiTitik s, DateTime t) => '${s.name}${kunciHari(t)}';
  final timpa = {
    for (final t in sementara)
      if (t.baru || t.gugur) kunci(t.sisi, t.tanggalTitik): t,
  };
  return [
    for (final t in titik)
      if (!timpa.containsKey(kunci(t.sisi, t.tanggal)))
        DataTanda(
          jenis: t.pasti ? JenisTanda.pasti : JenisTanda.calon,
          sisi: t.sisi,
          tanggal: t.tanggal,
          harga: t.harga,
          titik: t,
        ),
    for (final t in timpa.values)
      DataTanda(
        jenis: t.gugur ? JenisTanda.gugur : JenisTanda.sementara,
        sisi: t.sisi,
        tanggal: t.tanggalTitik,
        harga: t.hargaTitik,
        tanggalCandle: t.baru ? hariIni : null,
        titik: t.baru
            ? null
            : titik
                  .where(
                    (x) =>
                        x.sisi == t.sisi &&
                        kunciHari(x.tanggal) == kunciHari(t.tanggalTitik),
                  )
                  .firstOrNull,
      ),
  ];
}

/// ST9. P, KT, dan JS di atas candle; lainnya di bawah.
bool labelAtas(LabelTerkuat l) =>
    l == LabelTerkuat.p || l == LabelTerkuat.kt || l == LabelTerkuat.js;

const Map<SebabBuy, String> namaSebabBuy = {
  SebabBuy.volume: 'Volume bangun',
  SebabBuy.tembus: 'Menembus',
  SebabBuy.lanjut: 'Lanjut',
};

/// Tanda Saham terkuat. [hariIni] diisi bila ada SELL sementara (HS13b); BUY
/// tidak punya versi sementara.
List<DataTanda> susunTerkuat(HasilSahamTerkuat h, PriceBar? hariIni) => [
  for (final b in h.buy)
    DataTanda(
      jenis: JenisTanda.pasti,
      sisi: SisiTitik.buy,
      tanggal: h.bar[b.indeks].tradeDate,
      harga: h.bar[b.indeks].close!,
      terkuat: true,
      sebab: namaSebabBuy[b.sebab],
      patah: h.trenPatah
          .where((i) => i > b.indeks)
          .map((i) => h.bar[i].tradeDate)
          .firstOrNull,
    ),
  for (final i in h.sell)
    DataTanda(
      jenis: JenisTanda.pasti,
      sisi: SisiTitik.sell,
      tanggal: h.bar[i].tradeDate,
      harga: h.bar[i].close!,
      terkuat: true,
      sebab: 'StochRSI turun',
    ),
  if (hariIni != null)
    DataTanda(
      jenis: JenisTanda.sementara,
      sisi: SisiTitik.sell,
      tanggal: hariIni.tradeDate,
      harga: hariIni.close!,
      terkuat: true,
    ),
];
