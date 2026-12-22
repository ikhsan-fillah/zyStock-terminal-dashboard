/// Logika murni tab Teknikal: menghitung indikator kartu contoh dengan fungsi
/// app di `lib/core/indikator/indikator.dart` (rumus tidak ditulis ulang),
/// mencari persilangan, dan memetakan nilai ke piksel. Dart murni, tanpa
/// Flutter.
library;

import 'dart:math' as math;

import '../../core/indikator/indikator.dart';
import 'model_contoh.dart';
import 'model_contoh_v2.dart';

/// Stoch RSI 14·14·3·3 untuk bar yang tampil: dihitung atas pemanasan +
/// penutupan bar, lalu bagian pemanasan dipotong.
StochRsiHasil hitungStoch(KartuContoh kartu) {
  final n = kartu.tutupPemanasan.length;
  final st = stochRsi(kartu.tutupLengkap);
  return StochRsiHasil(k: st.k.sublist(n), d: st.d.sublist(n));
}

/// MACD 12·26·9 untuk bar yang tampil (lihat [hitungStoch]).
MacdHasil hitungMacd(KartuContoh kartu) {
  final n = kartu.tutupPemanasan.length;
  final m = macd(kartu.tutupLengkap);
  return MacdHasil(
    garis: m.garis.sublist(n),
    sinyal: m.sinyal.sublist(n),
    histogram: m.histogram.sublist(n),
  );
}

/// Indeks i dengan [a] memotong [b]: ke atas bila `a[i-1] <= b[i-1]` dan
/// `a[i] > b[i]`, ke bawah bila `a[i-1] >= b[i-1]` dan `a[i] < b[i]`. Pasangan
/// yang memuat null dilewati. Hanya indeks [dari] sampai [sampai] (inklusif)
/// yang diperiksa; [dari] paling kecil 1.
List<int> persilangan(
  List<double?> a,
  List<double?> b,
  ArahLingkaran arah, {
  int dari = 1,
  int? sampai,
}) {
  if (a.length != b.length) {
    throw ArgumentError('a dan b harus sama panjang');
  }
  final akhir = math.min(sampai ?? a.length - 1, a.length - 1);
  final hasil = <int>[];
  for (var i = math.max(dari, 1); i <= akhir; i++) {
    final a0 = a[i - 1], b0 = b[i - 1], a1 = a[i], b1 = b[i];
    if (a0 == null || b0 == null || a1 == null || b1 == null) continue;
    final keAtas = a0 <= b0 && a1 > b1;
    final keBawah = a0 >= b0 && a1 < b1;
    final cocok = switch (arah) {
      ArahLingkaran.atas => keAtas,
      ArahLingkaran.bawah => keBawah,
      ArahLingkaran.semua => keAtas || keBawah,
    };
    if (cocok) hasil.add(i);
  }
  return hasil;
}

/// Rentang indeks kartu MACD "semua" (pasar datar), sama dengan generator:
/// `crossings(M, S, _, _i(10), _i(105))` di `gen_macd.py` dengan
/// `_i(i) = round(i × 59 / 109)` (60 bar, revisi 27 Nov), batas akhir
/// eksklusif, jadi 5 sampai 56 inklusif.
const ({int dari, int sampai}) rentangPersilanganSemuaMacd = (
  dari: 5,
  sampai: 56,
);

/// Deret indikator satu kartu yang siap digambar. Null untuk Chart.
sealed class DeretKartu {
  const DeretKartu();
}

/// Deret Stoch RSI.
final class DeretStoch extends DeretKartu {
  /// Membuat deret Stoch RSI.
  const DeretStoch(this.hasil);

  /// %K dan %D untuk bar yang tampil.
  final StochRsiHasil hasil;
}

/// Deret MACD.
final class DeretMacd extends DeretKartu {
  /// Membuat deret MACD.
  const DeretMacd(this.hasil);

  /// Garis, sinyal, histogram untuk bar yang tampil.
  final MacdHasil hasil;
}

/// Menghitung deret indikator [kartu] sesuai panelnya; null untuk volume.
DeretKartu? hitungDeret(KartuContoh kartu) => switch (kartu.panel) {
  JenisPanel.volume => null,
  JenisPanel.stochRsi => DeretStoch(hitungStoch(kartu)),
  JenisPanel.macd || JenisPanel.histogram => DeretMacd(hitungMacd(kartu)),
};

/// Persilangan yang dilingkari untuk [kartu] dengan [deret] hasil
/// [hitungDeret]: %K vs %D (Stoch RSI) atau garis vs sinyal (MACD). Kosong
/// bila kartu tidak punya `arahLingkaran`.
List<int> persilanganKartu(KartuContoh kartu, DeretKartu? deret) {
  final arah = kartu.arahLingkaran;
  if (arah == null || deret == null) return const [];
  return switch (deret) {
    DeretStoch(:final hasil) => persilangan(hasil.k, hasil.d, arah),
    DeretMacd(:final hasil) =>
      arah == ArahLingkaran.semua
          ? persilangan(
              hasil.garis,
              hasil.sinyal,
              arah,
              dari: rentangPersilanganSemuaMacd.dari,
              sampai: rentangPersilanganSemuaMacd.sampai,
            )
          : persilangan(hasil.garis, hasil.sinyal, arah),
  };
}

/// Pemetaan nilai ke piksel y. Dipakai bersama oleh skala linear
/// ([SkalaY]) dan skala harga log ([SkalaHargaLog]) supaya painter dan
/// crosshair tidak perlu tahu jenisnya.
abstract interface class SkalaNilai {
  /// y piksel untuk [nilai].
  double y(double nilai);
}

/// Skala harga log TETAP untuk area candle (bagian 4.3 dokumen
/// implementasi, revisi 27 Nov): `y(p) = atas + tinggi / 2 − (ln p −
/// tengahLog) / skalaLog × tinggi`. [skalaLog] dan [tengahLog] diambil dari
/// JSON kartu, tidak dihitung app, jadi satu persen gerak harga sama tingginya
/// di semua kartu.
class SkalaHargaLog implements SkalaNilai {
  /// Membuat skala. [skalaLog] harus > 0 (dijaga parser).
  const SkalaHargaLog({
    required this.skalaLog,
    required this.tengahLog,
    required this.atas,
    required this.tinggi,
  });

  /// Lebar rentang log harga yang mengisi [tinggi].
  final double skalaLog;

  /// Log harga di tengah area.
  final double tengahLog;

  /// y piksel atas area.
  final double atas;

  /// Tinggi area piksel.
  final double tinggi;

  @override
  double y(double nilai) =>
      atas + tinggi / 2 - (math.log(nilai) - tengahLog) / skalaLog * tinggi;
}

/// Pemetaan nilai ke sumbu y untuk area setinggi [tinggi] mulai [atas].
/// Nilai [maks] di [atas], [min] di `atas + tinggi`.
class SkalaY implements SkalaNilai {
  /// Membuat skala. Bila [min] = [maks] rentang dilebarkan 1 supaya tidak
  /// membagi nol.
  SkalaY({
    required double min,
    required double maks,
    required this.atas,
    required this.tinggi,
  }) : min = min == maks ? min - 0.5 : min,
       maks = min == maks ? maks + 0.5 : maks;

  /// Nilai terkecil.
  final double min;

  /// Nilai terbesar.
  final double maks;

  /// y piksel untuk [maks].
  final double atas;

  /// Tinggi area piksel.
  final double tinggi;

  @override
  double y(double nilai) => atas + (maks - nilai) / (maks - min) * tinggi;
}

/// Pemetaan indeks bar ke sumbu x: `slot = (lebar - 8) / jumlahBar`, pusat
/// bar i di `4 + slot * (i + 0,5)`.
class SkalaX {
  /// Membuat skala untuk area selebar [lebar] dengan [jumlahBar] bar.
  const SkalaX({required this.lebar, required this.jumlahBar});

  /// Lebar area.
  final double lebar;

  /// Jumlah bar.
  final int jumlahBar;

  /// Lebar satu slot bar.
  double get slot => jumlahBar == 0 ? 0 : (lebar - 8) / jumlahBar;

  /// Lebar badan candle: `max(1,6, slot × 0,62)`.
  double get lebarBadan => math.max(1.6, slot * 0.62);

  /// x pusat bar [i].
  double x(int i) => 4 + slot * (i + 0.5);

  /// Indeks bar di posisi [dx]: `floor((dx − 4) / slot)`, dijepit ke 0
  /// sampai `jumlahBar − 1`. Null bila tidak ada bar.
  int? indeksDari(double dx) {
    if (jumlahBar == 0 || slot <= 0) return null;
    final i = ((dx - 4) / slot).floor();
    return i.clamp(0, jumlahBar - 1);
  }
}

/// High tertinggi bar `i - radius` sampai `i + radius` (dijepit ke rentang).
double tertinggiSekitar(List<BarContoh> bar, int i, [int radius = 4]) {
  var hi = double.negativeInfinity;
  for (
    var j = math.max(0, i - radius);
    j <= math.min(bar.length - 1, i + radius);
    j++
  ) {
    hi = math.max(hi, bar[j].h);
  }
  return hi;
}

/// Low terendah bar `i - radius` sampai `i + radius` (dijepit ke rentang).
double terendahSekitar(List<BarContoh> bar, int i, [int radius = 4]) {
  var lo = double.infinity;
  for (
    var j = math.max(0, i - radius);
    j <= math.min(bar.length - 1, i + radius);
    j++
  ) {
    lo = math.min(lo, bar[j].l);
  }
  return lo;
}

/// Batas skala MACD simetris di sekitar nol: `1,1 × max(|nilai|)` atas semua
/// nilai non-null di [deret]. Paling kecil 1e-9 supaya tidak membagi nol.
double maksSimetris(Iterable<List<double?>> deret) {
  var m = 0.0;
  for (final d in deret) {
    for (final v in d) {
      if (v != null) m = math.max(m, v.abs());
    }
  }
  return math.max(m * 1.1, 1e-9);
}

/// BandWidth = (pita atas − pita bawah) ÷ tengah × 100 (StockCharts). Null
/// bila pita belum ada atau tengah 0.
List<double?> bandWidth(BollingerHasil pita) =>
    List<double?>.generate(pita.tengah.length, (i) {
      final t = pita.tengah[i], a = pita.atas[i], b = pita.bawah[i];
      if (t == null || a == null || b == null || t == 0) return null;
      return (a - b) / t * 100;
    });

/// %B = (close − pita bawah) ÷ (pita atas − pita bawah) (TradingView). Null
/// bila pita belum ada atau lebarnya 0.
List<double?> persenB(List<double> tutup, BollingerHasil pita) {
  if (tutup.length != pita.tengah.length) {
    throw ArgumentError('tutup dan pita harus sama panjang');
  }
  return List<double?>.generate(tutup.length, (i) {
    final a = pita.atas[i], b = pita.bawah[i];
    if (a == null || b == null || a == b) return null;
    return (tutup[i] - b) / (a - b);
  });
}

/// Bollinger 20·2 untuk bar yang tampil di [grafik]: dihitung atas pemanasan
/// + bar, lalu pemanasan dipotong.
BollingerHasil hitungPitaV2(GrafikContoh grafik) {
  final n = grafik.barPemanasan.length;
  final p = bollinger([for (final b in grafik.barLengkap) b.c]);
  return BollingerHasil(
    tengah: p.tengah.sublist(n),
    atas: p.atas.sublist(n),
    bawah: p.bawah.sublist(n),
  );
}

/// Deret indikator [nama] (tabel 2.1) untuk bar yang tampil di [grafik]:
/// dihitung atas pemanasan + bar, lalu pemanasan dipotong. Pita Bollinger
/// punya dua deret, jadi memakai [hitungPitaV2].
List<double?> hitungIndikatorV2(NamaIndikator nama, GrafikContoh grafik) {
  final bar = grafik.barLengkap;
  final tutup = [for (final b in bar) b.c];
  List<double> volume() => [for (final b in bar) b.v];
  final penuh = switch (nama) {
    NamaIndikator.sma20 => sma(tutup, 20),
    NamaIndikator.sma50 => sma(tutup, 50),
    NamaIndikator.bollinger => throw ArgumentError.value(
      nama,
      'nama',
      'pita punya dua deret, pakai hitungPitaV2',
    ),
    NamaIndikator.bollingerTengah => bollinger(tutup).tengah,
    NamaIndikator.bandWidth => bandWidth(bollinger(tutup)),
    NamaIndikator.persenB => persenB(tutup, bollinger(tutup)),
    NamaIndikator.atr14 => atrWilder(
      [for (final b in bar) b.h],
      [for (final b in bar) b.l],
      tutup,
    ),
    NamaIndikator.rasioVolume => volumeVsRataRata(volume()),
    NamaIndikator.rataVolume20 => sma(volume(), 20),
  };
  return penuh.sublist(grafik.barPemanasan.length);
}

/// Menggabung bar harian menjadi bar mingguan: buka hari pertama, tertinggi,
/// terendah, tutup hari terakhir, volume dijumlah. [hariPerMinggu] adalah
/// banyak hari bursa tiap minggu, berurutan; jumlahnya harus sama dengan
/// panjang [bar].
///
/// USULAN: cara gabung ini belum dicocokkan dengan Stockbit atau TradingView,
/// terutama minggu berlibur.
List<BarContoh> gabungMingguan(List<BarContoh> bar, List<int> hariPerMinggu) {
  if (hariPerMinggu.any((h) => h <= 0)) {
    throw ArgumentError('jumlah hari per minggu harus lebih besar dari 0');
  }
  final total = hariPerMinggu.fold(0, (a, b) => a + b);
  if (total != bar.length) {
    throw ArgumentError(
      'jumlah hari per minggu $total tidak sama dengan ${bar.length} bar',
    );
  }
  final hasil = <BarContoh>[];
  var awal = 0;
  for (final hari in hariPerMinggu) {
    final minggu = bar.sublist(awal, awal + hari);
    hasil.add(
      BarContoh(
        minggu.first.o,
        minggu.map((b) => b.h).reduce(math.max),
        minggu.map((b) => b.l).reduce(math.min),
        minggu.last.c,
        minggu.fold(0, (a, b) => a + b.v),
      ),
    );
    awal += hari;
  }
  return hasil;
}

/// Jarak antara blok volume dan panel bawah grafik v2.
const double jarakPanelBawahV2 = 8;

/// Tinggi kanvas satu grafik v2: candle + volume + (panel bawah bila ada).
double tinggiGrafikV2(GrafikContoh g) {
  final panel = g.panelBawah;
  return g.tinggiHarga +
      g.tinggiVolume +
      (panel == null ? 0 : jarakPanelBawahV2 + panel.tinggi);
}

/// Deret yang digambar satu grafik v2, sejajar dengan bar yang tampil.
/// Nilainya hasil hitung app; `acuan` JSON hanya dipakai bila deret tidak
/// punya nama indikator (tidak ada rumus untuk menghitungnya).
class DeretGrafik {
  /// Membuat kumpulan deret.
  const DeretGrafik({
    required this.garis,
    required this.pitaAtas,
    required this.pitaBawah,
    required this.garisVolume,
    required this.panel,
    required this.batang,
  });

  /// Sejajar `GrafikContoh.garis`.
  final List<List<double?>> garis;

  /// Pita atas; null bila grafik tanpa pita.
  final List<double?>? pitaAtas;

  /// Pita bawah; null bila grafik tanpa pita.
  final List<double?>? pitaBawah;

  /// Garis di blok volume; null bila tidak ada.
  final List<double?>? garisVolume;

  /// Sejajar `PanelBawah.deret`.
  final List<List<double?>> panel;

  /// Batang panel bawah; null bila tidak ada.
  final List<double?>? batang;
}

/// Menghitung semua deret [g] lewat [hitungIndikatorV2] dan [hitungPitaV2].
DeretGrafik hitungDeretGrafik(GrafikContoh g) {
  List<double?> deret(NamaIndikator? nama, List<double?> acuan) =>
      nama == null ? acuan : hitungIndikatorV2(nama, g);

  final pita = g.pita;
  final hasilPita = pita?.indikator == null ? null : hitungPitaV2(g);
  final garisVolume = g.garisVolume;
  final batang = g.panelBawah?.batang;
  return DeretGrafik(
    garis: [for (final x in g.garis) deret(x.indikator, x.acuan)],
    pitaAtas: hasilPita?.atas ?? pita?.atas,
    pitaBawah: hasilPita?.bawah ?? pita?.bawah,
    garisVolume: garisVolume == null
        ? null
        : deret(garisVolume.indikator, garisVolume.acuan),
    panel: [
      for (final x in g.panelBawah?.deret ?? const <DeretPanel>[])
        deret(x.indikator, x.acuan),
    ],
    batang: batang == null ? null : deret(batang.indikator, batang.acuan),
  );
}

/// Perataan teks terhadap titik x-nya.
enum RataLabel {
  /// Teks mulai di x.
  kiri,

  /// Teks berpusat di x.
  tengah,

  /// Teks berakhir di x.
  kanan,
}

/// Letak mendatar label bar: titik x, perataan, dan bar yang tertutup teks.
typedef LetakLabel = ({double x, RataLabel rata, List<int> bar});

/// Letak label di bar [i] untuk teks selebar [lebarTeks] pada kanvas selebar
/// [sx]. Label yang mentok tepi dirapatkan ke tepi itu. `bar` = semua bar yang
/// pusatnya di dalam rentang teks ± satu slot (paling sedikit bar [i]), supaya
/// tinggi label tidak menimpa candle mana pun di bawah atau di atasnya.
LetakLabel letakLabelBar(SkalaX sx, int i, double lebarTeks) {
  final xi = sx.x(i);
  final setengah = lebarTeks / 2 + 4;
  final double x, awal, akhir;
  final RataLabel rata;
  if (xi > sx.lebar - setengah) {
    x = sx.lebar - 2;
    rata = RataLabel.kanan;
    awal = x - lebarTeks;
    akhir = sx.lebar;
  } else if (xi < setengah) {
    x = 2;
    rata = RataLabel.kiri;
    awal = 0;
    akhir = x + lebarTeks;
  } else {
    x = xi;
    rata = RataLabel.tengah;
    awal = xi - lebarTeks / 2;
    akhir = xi + lebarTeks / 2;
  }
  final bar = [
    for (var q = 0; q < sx.jumlahBar; q++)
      if (sx.x(q) >= awal - sx.slot && sx.x(q) <= akhir + sx.slot) q,
  ];
  return (x: x, rata: rata, bar: bar.isEmpty ? [i] : bar);
}

/// Letak label garis vertikal ke-[urutan] dari [jumlah] garis di [xGaris]:
/// bila lebih dari satu, label pertama di kiri garisnya; garis dekat tepi
/// kanan juga memakai sisi kiri.
({double x, RataLabel rata}) letakLabelVertikal({
  required int urutan,
  required int jumlah,
  required double xGaris,
  required double lebar,
}) {
  final diKiri = (urutan == 0 && jumlah > 1) || xGaris > lebar - 90;
  return diKiri
      ? (x: xGaris - 4, rata: RataLabel.kanan)
      : (x: xGaris + 4, rata: RataLabel.kiri);
}
