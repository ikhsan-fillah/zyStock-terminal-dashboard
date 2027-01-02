/// Titik balik (BT1, BS1 sampai BS4b, BS6a). Murni Dart. Rumus acuannya
/// `docs/2026-12-29/buy-sell/skrip/acuan.py`; contoh hasilnya diuji di
/// `test/core/buy_sell/titik_balik_test.dart`.
///
/// Persen di sini adalah peluang titik tetap menjadi dasar atau puncak, bukan
/// peluang untung. Semua ambang belum terbukti menguntungkan.
library;

import 'dart:math' as math;

import '../../data/models/price_bar.dart';
import '../indikator/indikator.dart';
import 'indikator_buy_sell.dart';
import 'tabel_peluang.dart';

export 'indikator_buy_sell.dart' show CekCalon, StatusMacd;
export 'tabel_peluang.dart' show SisiTitik;

/// BT1. Bar terbaru yang dipakai.
const int barDipakaiBuySell = 1300;

/// BS1 (U). Bar terkecil supaya tanda dihitung.
const int minimalBarTitik = 60;

/// BS2. Lebar jendela ke tiap arah; umur >= ini berarti pasti (BS3).
const int sisiJendelaTitik = 10;

/// BS4a (U). Nilai transaksi rata-rata 20 bar terkecil agar titik jadi contoh.
const double _nilaiContohMinimal = 5e9;

/// BS4a (U). Contoh paling sedikit sebelum angka saham itu dipakai.
const int _contohMinimal = 20;

/// BS4a (U). Penahan pengaruh contoh yang masih sedikit.
const int _penahan = 30;

/// BS4b. Harga terendah saham turun dari Rp50 menjadi Rp1 pada 28 Sep 2026.
/// Yang dibandingkan tanggal kalendernya, supaya zona waktu tidak menggeser.
bool _sebelumAturanRp1(DateTime t) => kunciHari(t) < 20260928;

/// Asal persen: riwayat saham itu, atau gabungan semua saham.
enum SumberPersen { saham, gabungan }

/// BS4b. Kelompok harga titik.
enum KelompokHarga {
  sangatMurah('1-24'),
  murahSekali('25-49'),
  murah('50-99'),
  biasa('>=100');

  const KelompokHarga(this.label);

  final String label;
}

/// BS4b. Di bawah Rp50 tanpa persen (U).
KelompokHarga kelompokHarga(double harga) => harga < 25
    ? KelompokHarga.sangatMurah
    : harga < 50
    ? KelompokHarga.murahSekali
    : harga < 100
    ? KelompokHarga.murah
    : KelompokHarga.biasa;

/// BS4. Kolom tabel dari jarak |[tutup] - [harga]| dalam [atr]; null bila ATR
/// tidak ada atau nol.
int? selJarak(double tutup, double harga, double? atr) {
  if (atr == null || atr == 0) return null;
  final j = (tutup - harga).abs() / atr;
  return j <= 0.5
      ? 0
      : j <= 1
      ? 1
      : j <= 1.5
      ? 2
      : j <= 2
      ? 3
      : j <= 3
      ? 4
      : 5;
}

/// BS4a. Rekam jejak saham itu pada satu malam.
class RekamSaham {
  const RekamSaham({
    required this.titik,
    required this.bertahan,
    required this.selisih,
    required this.ragam,
  });

  /// Banyak contoh.
  final int titik;

  /// Contoh yang bertahan.
  final int bertahan;

  /// E: jumlah (nyata - gabungan).
  final double selisih;

  /// W: jumlah g × (1 - g).
  final double ragam;
}

/// Potensi satu titik pada satu malam.
class NilaiPeluang {
  const NilaiPeluang({
    required this.titikSaham,
    required this.titikBertahan,
    this.persen,
    this.sumber,
    this.rentang,
    this.gabungan,
  });

  /// Angka yang ditulis di tanda; null = "-" (ATR nol atau harga < Rp50).
  final int? persen;

  final SumberPersen? sumber;

  /// BS6. (bawah, atas).
  final (int, int)? rentang;

  /// Persen gabungan malam yang sama (BS6a).
  final int? gabungan;

  /// "Dari [titikSaham] titik saham ini, [titikBertahan] bertahan".
  final int titikSaham;
  final int titikBertahan;
}

double _geser(double p, RekamSaham r) =>
    1 /
    (1 + math.exp(-(math.log(p / (1 - p)) + r.selisih / (r.ragam + _penahan))));

double _g(SisiTitik sisi, int umur, int sel) =>
    math.min(0.995, math.max(0.005, tabelPeluang[sisi]![umur - 1][sel] / 100));

/// BS4a, BS4b. Persen calon berumur [umur] (1 sampai 9) di kolom [sel].
NilaiPeluang persenSaham(
  SisiTitik sisi,
  int umur,
  int? sel,
  RekamSaham rekam,
  double harga,
) {
  if (sel == null || harga < 50) {
    return NilaiPeluang(titikSaham: rekam.titik, titikBertahan: rekam.bertahan);
  }
  final gabungan = tabelPeluang[sisi]![umur - 1][sel];
  var persen = gabungan;
  var sumber = SumberPersen.gabungan;
  var rentang = tabelRentang[sisi]![umur - 1][sel];
  if (rekam.titik >= _contohMinimal) {
    sumber = SumberPersen.saham;
    persen = (100 * _geser(_g(sisi, umur, sel), rekam) + 0.5).floor().clamp(
      1,
      99,
    );
    int geser(int x) => x == 0 || x == 100
        ? x
        : 5 * (20 * _geser(x / 100, rekam) + 0.5).floor();
    rentang = (
      math.min(geser(rentang.$1), 5 * (persen ~/ 5)),
      math.max(geser(rentang.$2), 5 * ((persen + 4) ~/ 5)),
    );
  }
  return NilaiPeluang(
    persen: persen,
    sumber: sumber,
    rentang: rentang,
    gabungan: gabungan,
    titikSaham: rekam.titik,
    titikBertahan: rekam.bertahan,
  );
}

/// Potensi satu titik pada malam berumur [umur] (BS6a).
class NilaiHarian {
  const NilaiHarian({
    required this.umur,
    required this.tanggal,
    required this.tutup,
    required this.nilai,
  });

  final int umur;
  final DateTime tanggal;
  final double tutup;
  final NilaiPeluang nilai;
}

/// Satu tanda Titik balik.
class TitikBalik {
  const TitikBalik({
    required this.indeks,
    required this.sisi,
    required this.umur,
    required this.tanggal,
    required this.harga,
    required this.harian,
    this.sel,
    this.sekarang,
    this.cek,
    this.tanggalPasti,
    this.ubahSaatPasti,
  });

  /// Indeks di [HasilTitikBalik.bar].
  final int indeks;

  final SisiTitik sisi;

  /// Bar terakhir dikurangi [indeks].
  final int umur;

  /// Tanggal titik.
  final DateTime tanggal;

  /// Low untuk BUY, high untuk SELL.
  final double harga;

  /// BS3.
  bool get pasti => umur >= sisiJendelaTitik;

  KelompokHarga get kelompok => kelompokHarga(harga);

  /// Kolom jarak malam terakhir (calon saja).
  final int? sel;

  /// Potensi malam terakhir; null untuk tanda pasti.
  final NilaiPeluang? sekarang;

  /// BS6a. Umur 1 sampai 9; yang pertama = potensi awal.
  final List<NilaiHarian> harian;

  /// BS7 (calon saja).
  final CekCalon? cek;

  /// IN6. Tanggal tanda menjadi pasti (tanda pasti saja).
  final DateTime? tanggalPasti;

  /// IN6. Perubahan tutup hari itu dari harga titik, dalam persen.
  final double? ubahSaatPasti;
}

/// Hasil untuk satu saham.
class HasilTitikBalik {
  const HasilTitikBalik({
    required this.bar,
    required this.dibuang,
    required this.titik,
    required this.macd,
    required this.dimainkan,
  });

  /// BT1. Bar yang dipakai.
  final List<PriceBar> bar;

  /// Bar terdepan yang dibuang dari [barDipakaiBuySell] bar terbaru karena
  /// lonjakan.
  final int dibuang;

  /// Terlama dulu; null bila bar kurang dari [minimalBarTitik] (BS1).
  final List<TitikBalik>? titik;

  /// BS8 per bar, lihat [StatusMacd].
  final List<int> macd;

  /// BS9 per bar.
  final List<bool> dimainkan;
}

/// BT1. 1.300 bar lengkap terbaru, lalu mulai dari lonjakan tutup > 36% (atau
/// tutup sebelumnya <= 0) yang terakhir.
({List<PriceBar> bar, int dibuang}) potongBarBuySell(List<PriceBar> semua) {
  final lengkap = [
    for (final b in semua)
      if (b.lengkap) b,
  ];
  final baru = lengkap.length > barDipakaiBuySell
      ? lengkap.sublist(lengkap.length - barDipakaiBuySell)
      : lengkap;
  var a = 0;
  for (var i = 1; i < baru.length; i++) {
    final sebelum = baru[i - 1].close!;
    if (sebelum <= 0 || (baru[i].close! / sebelum - 1).abs() > 0.36) a = i;
  }
  return (bar: baru.sublist(a), dibuang: a);
}

/// BS2. Daftar (indeks, sisi) dari semua tanda.
List<(int, SisiTitik)> cariTitik(List<double> tinggi, List<double> rendah) {
  final n = rendah.length;
  final hasil = <(int, SisiTitik)>[];
  var cariBuy = true;
  var buyTerakhir = 0.0;
  var sellTerakhir = 0.0;
  for (var i = sisiJendelaTitik; i < n - 1; i++) {
    final a = i - sisiJendelaTitik;
    final b = math.min(n - 1, i + sisiJendelaTitik) + 1;
    final dasar = rendah.sublist(a, b).reduce(math.min) == rendah[i];
    final puncak = tinggi.sublist(a, b).reduce(math.max) == tinggi[i];
    if (dasar && puncak) continue; // harga datar
    if (dasar && (cariBuy || rendah[i] < buyTerakhir)) {
      hasil.add((i, SisiTitik.buy));
      cariBuy = false;
      buyTerakhir = rendah[i];
    } else if (puncak &&
        hasil.isNotEmpty &&
        (!cariBuy || tinggi[i] > sellTerakhir)) {
      hasil.add((i, SisiTitik.sell));
      cariBuy = true;
      sellTerakhir = tinggi[i];
    }
  }
  return hasil;
}

typedef _Contoh = ({int p, double selisih, double ragam, bool bertahan});

/// BS4a. Contoh dari saham itu sendiri: titik yang nasibnya sudah pasti.
List<_Contoh> _amati(List<PriceBar> bar, List<double?> atr, SisiTitik sisi) {
  final n = bar.length;
  final buy = sisi == SisiTitik.buy;
  final tinggi = [for (final b in bar) b.high!];
  final rendah = [for (final b in bar) b.low!];
  // Dibalik untuk BUY, supaya dasar dan puncak sama-sama "tertinggi".
  final z = buy ? [for (final x in rendah) -x] : tinggi;
  final harga = buy ? rendah : tinggi;
  double maks(int a, int b) => z.sublist(a, b).reduce(math.max);
  final hasil = <_Contoh>[];
  for (var p = sisiJendelaTitik; p < n - sisiJendelaTitik; p++) {
    if (z[p] < maks(p - sisiJendelaTitik, p + 1)) continue;
    // Volume tidak ada = nilai tidak diketahui, tidak dipakai.
    if (p < 19) continue;
    var nilai = 0.0;
    var lengkap = true;
    for (var j = p - 19; j <= p; j++) {
      final v = bar[j].volume;
      if (v == null) {
        lengkap = false;
        break;
      }
      nilai += bar[j].close! * v;
    }
    if (!lengkap || nilai / 20 < _nilaiContohMinimal) continue;
    if (_sebelumAturanRp1(bar[p].tradeDate) && harga[p] <= 60) continue;
    final y = z[p] >= maks(p, p + sisiJendelaTitik + 1);
    var selisih = 0.0;
    var ragam = 0.0;
    for (var u = 1; u < sisiJendelaTitik; u++) {
      final i = p + u;
      if (z[p] < z[i]) break;
      final a = p - sisiJendelaTitik;
      final datar =
          rendah.sublist(a, i + 1).reduce(math.min) == rendah[p] &&
          tinggi.sublist(a, i + 1).reduce(math.max) == tinggi[p];
      final sel = selJarak(bar[i].close!, harga[p], atr[i]);
      if (sel == null || datar) continue;
      final g = _g(sisi, u, sel);
      selisih += (y ? 1 : 0) - g;
      ragam += g * (1 - g);
    }
    if (ragam > 0) {
      hasil.add((p: p, selisih: selisih, ragam: ragam, bertahan: y));
    }
  }
  return hasil;
}

/// Pada malam bar [e]: hanya titik yang sudah pasti, dari 1.200 bar terakhir.
RekamSaham _rekam(List<_Contoh> contoh, int e) {
  var titik = 0;
  var bertahan = 0;
  var selisih = 0.0;
  var ragam = 0.0;
  for (final c in contoh) {
    if (c.p < e - 1189 || c.p > e - sisiJendelaTitik) continue;
    titik++;
    if (c.bertahan) bertahan++;
    selisih += c.selisih;
    ragam += c.ragam;
  }
  return RekamSaham(
    titik: titik,
    bertahan: bertahan,
    selisih: selisih,
    ragam: ragam,
  );
}

List<double?> _atr(List<PriceBar> bar) => atrWilder(
  [for (final b in bar) b.high!],
  [for (final b in bar) b.low!],
  [for (final b in bar) b.close!],
);

/// Rekam jejak saham itu pada malam bar [malam] (HS13i).
RekamSaham rekamTitik(List<PriceBar> bar, SisiTitik sisi, int malam) =>
    _rekam(_amati(bar, _atr(bar), sisi), malam);

/// Indeks titik yang menjadi contoh BS4a untuk [sisi].
List<int> contohTitik(List<PriceBar> bar, SisiTitik sisi) => [
  for (final c in _amati(bar, _atr(bar), sisi)) c.p,
];

/// Menghitung semua tanda dari [semua] bar penutupan (terlama dulu).
HasilTitikBalik hitungTitikBalik(List<PriceBar> semua) {
  final (:bar, :dibuang) = potongBarBuySell(semua);
  final n = bar.length;
  final tutup = [for (final b in bar) b.close!];
  List<TitikBalik>? titik;
  if (n >= minimalBarTitik) {
    final atr = _atr(bar);
    final contoh = {for (final s in SisiTitik.values) s: _amati(bar, atr, s)};
    final tanda = cariTitik(
      [for (final b in bar) b.high!],
      [for (final b in bar) b.low!],
    );
    titik = [
      for (final (i, sisi) in tanda)
        () {
          final harga = sisi == SisiTitik.buy ? bar[i].low! : bar[i].high!;
          final umur = n - 1 - i;
          final harian = [
            for (var u = 1; u < sisiJendelaTitik && u <= umur; u++)
              NilaiHarian(
                umur: u,
                tanggal: bar[i + u].tradeDate,
                tutup: tutup[i + u],
                nilai: persenSaham(
                  sisi,
                  u,
                  selJarak(tutup[i + u], harga, atr[i + u]),
                  _rekam(contoh[sisi]!, i + u),
                  harga,
                ),
              ),
          ];
          final pasti = umur >= sisiJendelaTitik;
          final saatPasti = pasti ? bar[i + sisiJendelaTitik] : null;
          return TitikBalik(
            indeks: i,
            sisi: sisi,
            umur: umur,
            tanggal: bar[i].tradeDate,
            harga: harga,
            harian: harian,
            sel: pasti ? null : selJarak(tutup[n - 1], harga, atr[n - 1]),
            sekarang: pasti ? null : harian.last.nilai,
            cek: pasti ? null : cekCalon(bar, i, sisi),
            tanggalPasti: saatPasti?.tradeDate,
            ubahSaatPasti: saatPasti == null || harga == 0
                ? null
                : (saatPasti.close! - harga) / harga * 100,
          );
        }(),
    ];
  }
  return HasilTitikBalik(
    bar: bar,
    dibuang: dibuang,
    titik: titik,
    macd: statusMacd(tutup),
    dimainkan: dimainkan(bar),
  );
}
