/// Adaptor murni `HasilTeknikalSaham` ke grafik v2 (`GrafikContoh` dan
/// `DeretGrafik`) supaya kartu memakai `PainterGrafikV2` yang sama dengan tab
/// Teknikal edukasi (bagian 6.2 spesifikasi). Tidak ada painter baru.
///
/// Deret yang digambar adalah hasil hitung app (`lib/core/indikator`) atas bar
/// hasil, bukan `acuan` JSON: tiap deret diberikan lewat `acuan` dengan
/// `indikator: null`, dan `DeretGrafik` dibuat langsung. Dart murni.
///
/// USULAN (aturan m): tinggi grafik, warna garis, jumlah bar (60, Candlestick
/// 30), dan ruang 6% di atas dan bawah rentang harga belum disetujui Ikhsan.
library;

import 'dart:math' as math;

import '../../../core/format/format_angka.dart';
import '../../../core/indikator/indikator.dart';
import '../../../core/indikator/sr_fibo.dart' show levelFibo;
import '../../../data/models/price_bar.dart';
import '../../teknikal/logika_teknikal.dart'
    show DeretGrafik, jarakPanelBawahV2;
import '../../teknikal/model_contoh.dart';
import '../../teknikal/model_contoh_v2.dart';
import '../domain/bantu_deret.dart';
import '../domain/model_hasil.dart';
import '../teks/teks_teknikal.dart';

/// Bar yang digambar per kartu; Candlestick lebih sedikit dan lebih besar.
const int jumlahBarKartu = 60;

/// Bar yang digambar di kartu Candlestick.
const int jumlahBarKartuCandlestick = 30;

/// Ruang kosong di atas dan di bawah rentang harga (6% tinggi grafik).
const double ruangRentang = 0.06;

/// Tinggi area candle (piksel). USULAN.
const double tinggiHargaKartu = 150;

/// Tinggi area candle kartu Candlestick (piksel). USULAN.
const double tinggiHargaCandlestick = 230;

/// Tinggi blok volume termasuk jarak di atasnya (piksel).
const double tinggiVolumeKartu = 38;

/// Tinggi panel bawah (piksel).
const double tinggiPanelKartu = 54;

/// Hasil adaptor satu kartu.
class GrafikKartu {
  /// Membuat hasil.
  const GrafikKartu({
    required this.grafik,
    required this.deret,
    required this.legenda,
    required this.levelDiLuar,
    this.histogram,
    this.histogramSebelum,
  });

  /// Model grafik untuk painter.
  final GrafikContoh grafik;

  /// Deret hasil hitung app.
  final DeretGrafik deret;

  /// Butir legenda di bawah grafik.
  final List<LegendaContoh> legenda;

  /// Banyak level yang tidak digambar karena di luar rentang tampilan.
  final int levelDiLuar;

  /// WI3. Histogram MACD sejajar bar tampil; hanya kartu MACD. Diabaikan HP.
  final List<double?>? histogram;

  /// WI4. Histogram hari bursa sebelum bar pertama yang tampil.
  final double? histogramSebelum;
}

/// Jumlah bar yang digambar untuk [kategori].
int jumlahBarUntuk(KategoriTeknikal kategori) =>
    kategori == KategoriTeknikal.candlestick
    ? jumlahBarKartuCandlestick
    : jumlahBarKartu;

/// Grafik untuk satu kartu; null bila kartu tidak bergambar ([DataKurang],
/// [Galat], atau tanpa bar). [TidakAda] tetap bergambar (tanpa anotasi).
/// [tinggiTotal] menciutkan tinggi grafik (kartu ringkas desktop, DD72);
/// tanpa itu tinggi aslinya dipakai.
GrafikKartu? adaptorGrafik(
  HasilTeknikalSaham h,
  KategoriTeknikal kategori, {
  double? tinggiTotal,
}) {
  final hasil = h.hasil[kategori];
  if (hasil == null || hasil is DataKurang || hasil is Galat) return null;
  final semua = h.bar;
  if (semua.isEmpty) return null;
  final n = math.min(semua.length, jumlahBarUntuk(kategori));
  final awal = semua.length - n;
  final tampil = semua.sublist(awal);

  final tutup = tutupDari(semua);
  List<double?> potong(List<double?> x) => x.sublist(awal);
  double positif(double x) => x > 1e-9 ? x : 1e-9;

  final garis = <GarisIndikator>[];
  final deretGaris = <List<double?>>[];
  PitaContoh? pita;
  List<double?>? pitaAtas, pitaBawah;
  GarisVolumeContoh? garisVolume;
  List<double?>? deretVolume;
  PanelBawah? panel;
  List<double?>? histogram;
  double? histogramSebelum;
  final deretPanel = <List<double?>>[];
  final legenda = <LegendaContoh>[];

  void tambahGaris(
    List<double?> nilai,
    WarnaContoh warna,
    String nama, {
    PolaPutus? putus,
  }) {
    final irisan = potong(nilai);
    garis.add(
      GarisIndikator(
        indikator: null,
        warna: warna,
        putus: putus,
        tebal: 1.4,
        acuan: irisan,
      ),
    );
    deretGaris.add(irisan);
    legenda.add(LegendaContoh(nama, warna, putus: putus != null));
  }

  var denganVolume = false;
  switch (kategori) {
    case KategoriTeknikal.bentukHarga:
    case KategoriTeknikal.candlestick:
    case KategoriTeknikal.srPivot:
    case KategoriTeknikal.fibo:
      break;
    case KategoriTeknikal.ma:
      tambahGaris(sma(tutup, 20), WarnaContoh.accent, 'MA20');
      tambahGaris(sma(tutup, 50), WarnaContoh.warn, 'MA50');
    case KategoriTeknikal.bollinger:
      final bb = bollinger(tutup);
      pitaAtas = potong(bb.atas);
      pitaBawah = potong(bb.bawah);
      pita = PitaContoh(indikator: null, atas: pitaAtas, bawah: pitaBawah);
      tambahGaris(bb.tengah, WarnaContoh.warn, 'Tengah', putus: const [4, 3]);
      legenda.add(
        const LegendaContoh(
          'Pita atas dan bawah',
          WarnaContoh.mute,
          putus: false,
        ),
      );
    case KategoriTeknikal.stochRsi:
      denganVolume = true;
      final st = stochRsi(tutup);
      final k = potong(st.k), d = potong(st.d);
      deretPanel
        ..add(k)
        ..add(d);
      final lingkaran = <LingkaranPanel>[];
      for (final kond in _kondisi(hasil)) {
        for (final u in kond.ukuran) {
          if (u.kunci != KunciUkuran.persilangan || u.barLalu == null) continue;
          final i = n - 1 - u.barLalu!;
          if (i >= 0 && i < n && k[i] != null) {
            lingkaran.add(LingkaranPanel(i, k[i]!));
          }
        }
      }
      panel = PanelBawah(
        judul: 'Stoch RSI',
        tinggi: tinggiPanelKartu,
        min: 0,
        maks: 100,
        acuanGaris: const [AcuanGaris(80, '80'), AcuanGaris(20, '20')],
        deret: [
          DeretPanel(
            indikator: null,
            warna: WarnaContoh.accent,
            putus: null,
            acuan: k,
          ),
          DeretPanel(
            indikator: null,
            warna: WarnaContoh.warn,
            putus: const [4, 3],
            acuan: d,
          ),
        ],
        batang: null,
        lingkaran: lingkaran,
      );
      legenda
        ..add(const LegendaContoh('%K', WarnaContoh.accent, putus: false))
        ..add(const LegendaContoh('%D', WarnaContoh.warn, putus: true));
    case KategoriTeknikal.macd:
      denganVolume = true;
      final m = macd(tutup);
      final garisM = potong(m.garis), sinyal = potong(m.sinyal);
      histogram = potong(m.histogram);
      histogramSebelum = awal > 0 ? m.histogram[awal - 1] : null;
      deretPanel
        ..add(garisM)
        ..add(sinyal);
      final nilai = [...garisM, ...sinyal].nonNulls.toList();
      var lo = nilai.isEmpty ? -1.0 : nilai.reduce(math.min);
      var hi = nilai.isEmpty ? 1.0 : nilai.reduce(math.max);
      lo = math.min(lo, 0);
      hi = math.max(hi, 0);
      final pad = (hi - lo) * 0.1 + 1e-9;
      final lingkaran = <LingkaranPanel>[];
      for (final kond in _kondisi(hasil)) {
        for (final u in kond.ukuran) {
          if (u.kunci != KunciUkuran.persilangan || u.barLalu == null) continue;
          final i = n - 1 - u.barLalu!;
          if (i >= 0 && i < n && garisM[i] != null) {
            lingkaran.add(LingkaranPanel(i, garisM[i]!));
          }
        }
      }
      panel = PanelBawah(
        judul: 'MACD',
        tinggi: tinggiPanelKartu,
        min: lo - pad,
        maks: hi + pad,
        acuanGaris: const [AcuanGaris(0, '0')],
        deret: [
          DeretPanel(
            indikator: null,
            warna: WarnaContoh.accent,
            putus: null,
            acuan: garisM,
          ),
          DeretPanel(
            indikator: null,
            warna: WarnaContoh.warn,
            putus: const [4, 3],
            acuan: sinyal,
          ),
        ],
        // `batang` model v2 hanya dari nol ke atas, jadi histogram (bisa
        // negatif) dibawa di [GrafikKartu.histogram], bukan di sini.
        batang: null,
        lingkaran: lingkaran,
      );
      legenda
        ..add(const LegendaContoh('MACD', WarnaContoh.accent, putus: false))
        ..add(const LegendaContoh('Sinyal', WarnaContoh.warn, putus: true));
    case KategoriTeknikal.volumeAtr:
      denganVolume = true;
      final rata = _rataVolume(semua, 20);
      deretVolume = potong(rata);
      garisVolume = GarisVolumeContoh(
        indikator: null,
        warna: WarnaContoh.warn,
        acuan: deretVolume,
      );
      legenda.add(
        const LegendaContoh('Rata-rata 20 bar', WarnaContoh.warn, putus: true),
      );
  }

  // Anotasi dari overlay kondisi.
  final kotak = <KotakContoh>[];
  final lingkaranHarga = <LingkaranHarga>[];
  final garisMiring = <GarisMiring>[];
  final kandidatLevel = <(double, String)>[];
  final close = tutup.last;
  final kode = h.kode;
  for (final kond in _kondisi(hasil)) {
    final o = kond.overlay;
    for (final r in o.kotak) {
      if (r.i1 < awal) continue;
      kotak.add(
        KotakContoh(
          math.max(r.i0 - awal, 0),
          r.i1 - awal,
          judulKondisi(kond.jenis),
        ),
      );
    }
    for (final t in o.lingkaran) {
      if (t.i >= awal) lingkaranHarga.add(LingkaranHarga(t.i - awal, t.harga));
    }
    for (final (a, b) in o.garis) {
      if (b.i < awal || b.i == a.i) continue;
      var i0 = a.i;
      var h0 = a.harga;
      if (i0 < awal) {
        h0 = a.harga + (b.harga - a.harga) * (awal - a.i) / (b.i - a.i);
        i0 = awal;
      }
      garisMiring.add(GarisMiring(i0 - awal, h0, b.i - awal, b.harga));
    }
    for (final (idx, level) in o.level.indexed) {
      final label = switch (kategori) {
        KategoriTeknikal.srPivot =>
          '${level < close ? 'S' : 'R'} ${formatHargaKode(kode, level)}',
        KategoriTeknikal.fibo =>
          '${formatDesimal(idx < levelFibo.length ? levelFibo[idx] : null, 1)}%',
        _ => formatHargaKode(kode, level),
      };
      kandidatLevel.add((level, label));
    }
  }

  // Rentang harga: bar, garis indikator, pita, dan anotasi bukan level.
  var rendah = double.infinity, tinggi = double.negativeInfinity;
  void catat(double? v) {
    if (v == null) return;
    rendah = math.min(rendah, v);
    tinggi = math.max(tinggi, v);
  }

  for (final b in tampil) {
    catat(b.low);
    catat(b.high);
  }
  for (final d in [...deretGaris, ?pitaAtas, ?pitaBawah]) {
    d.forEach(catat);
  }
  for (final l in lingkaranHarga) {
    catat(l.harga);
  }
  for (final g in garisMiring) {
    catat(g.h0);
    catat(g.h1);
  }
  final batasBawah = positif(rendah), batasAtas = positif(tinggi);

  var diLuar = 0;
  final level = <GarisLevel>[];
  for (final (harga, label) in kandidatLevel) {
    if (harga < batasBawah || harga > batasAtas) {
      diLuar++;
    } else {
      level.add(GarisLevel(harga, label, SisiLabel.kanan));
    }
  }

  final lo = math.log(batasBawah), hi = math.log(batasAtas);
  final lebarLog = hi - lo;
  final skalaLog = lebarLog < 1e-6 ? 0.02 : lebarLog / (1 - 2 * ruangRentang);

  final tinggiHarga = kategori == KategoriTeknikal.candlestick
      ? tinggiHargaCandlestick
      : tinggiHargaKartu;
  final tinggiVolume = denganVolume ? tinggiVolumeKartu : 0.0;
  var skala = 1.0;
  if (tinggiTotal != null) {
    final p = panel;
    final jarak = p == null ? 0.0 : jarakPanelBawahV2;
    skala =
        (tinggiTotal - jarak) / (tinggiHarga + tinggiVolume + (p?.tinggi ?? 0));
    if (p != null) {
      panel = PanelBawah(
        judul: p.judul,
        tinggi: p.tinggi * skala,
        min: p.min,
        maks: p.maks,
        acuanGaris: p.acuanGaris,
        deret: p.deret,
        batang: p.batang,
        lingkaran: p.lingkaran,
      );
    }
  }

  final grafik = GrafikContoh(
    judul: null,
    tinggiHarga: tinggiHarga * skala,
    tinggiVolume: tinggiVolume * skala,
    skalaLog: skalaLog,
    tengahLog: (hi + lo) / 2,
    barPemanasan: const [],
    bar: [for (final b in tampil) _barContoh(b)],
    garis: garis,
    pita: pita,
    garisVolume: garisVolume,
    garisLevel: level,
    garisMiring: garisMiring,
    label: const [],
    kotak: kotak,
    lingkaran: lingkaranHarga,
    garisVertikal: const [],
    panelBawah: panel,
    hariPerMinggu: const [],
    hariPerMingguPemanasan: const [],
    sumberLevel: null,
  );
  return GrafikKartu(
    histogram: histogram,
    histogramSebelum: histogramSebelum,
    grafik: grafik,
    deret: DeretGrafik(
      garis: deretGaris,
      pitaAtas: pitaAtas,
      pitaBawah: pitaBawah,
      garisVolume: deretVolume,
      panel: deretPanel,
      batang: null,
    ),
    legenda: legenda,
    levelDiLuar: diLuar,
  );
}

List<KondisiTerdeteksi> _kondisi(HasilKategori h) =>
    h is Cocok ? h.kondisi : const [];

BarContoh _barContoh(PriceBar b) =>
    BarContoh(b.open!, b.high!, b.low!, b.close!, b.volume?.toDouble() ?? 0);

/// Rata-rata bergulir [n] bar volume; null bila ada volume kosong di jendela
/// (tidak ditambal), sama dengan kartu Volume dan ATR.
List<double?> _rataVolume(List<PriceBar> bar, int n) => [
  for (var i = 0; i < bar.length; i++)
    if (i < n - 1)
      null
    else
      () {
        var jumlah = 0.0;
        for (var j = i - n + 1; j <= i; j++) {
          final v = bar[j].volume;
          if (v == null) return null;
          jumlah += v;
        }
        return jumlah / n;
      }(),
];

/// Kalimat "n level di luar tampilan", null bila tidak ada.
String? teksLevelDiLuar(int n) => n <= 0
    ? null
    : n == 1
    ? '1 level di luar tampilan'
    : '${formatInt(n)} level di luar tampilan';
