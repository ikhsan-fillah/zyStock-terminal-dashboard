/// Bentuk harga tahap 2 (bagian 3.2 spesifikasi): uptrend, downtrend,
/// pullback, breakout, gap, double top, double bottom, triple top, triple
/// bottom. Dart murni.
///
/// Bentuk geometris (head and shoulders, wedge, triangle, flag, dan lain-lain)
/// BELUM dikerjakan (tahap 3, menunggu aturan yang disetujui Ikhsan).
///
/// SEMUA ambang, pembagian syarat, tanda inti, dan tafsiran kalimat spesifikasi
/// di file ini USULAN (aturan m), belum disetujui Ikhsan. Tafsiran yang saya
/// ambil dicatat di tiap detektor.
library;

import '../../../core/indikator/indikator.dart';
import '../../../core/indikator/sr_fibo.dart';
import '../../../data/models/price_bar.dart';
import 'aturan_umum.dart';
import 'bantu_deret.dart';
import 'model_hasil.dart';

/// Bentuk dicari pada sekian bar terakhir ("60 bar tampil").
const int jendelaBentuk = 60;

/// Breakout dicari pada sekian bar terakhir.
const int jendelaBreakout = 3;

/// Gap dicari pada sekian bar terakhir.
const int jendelaGap = 5;

/// Selisih puncak atau dasar yang masih dianggap sejajar (2%).
const double toleransiSejajar = 0.02;

/// Kedalaman minimum lembah (atau tinggi puncak) di antara titik (3%).
const double kedalamanAntara = 0.03;

/// Jarak minimum antar titik dalam bar.
const int jarakTitikMin = 5;

/// Breakout: jarak minimum close terakhir dari level (0,5%).
const double jarakLevelMin = 0.005;

/// Breakout: volume bar tembus minimum terhadap rata-rata 20 (1,5x).
const double rasioVolumeTembus = 1.5;

/// Gap: besar minimum dalam ATR14 (0,5x).
const double celahMinAtr = 0.5;

typedef _Calon = ({
  JenisKondisi jenis,
  String slug,
  ArahKondisi arah,
  int indeksAkhir,
  List<Syarat> syarat,
  List<Ukuran> ukuran,
  OverlayKartu overlay,
});

Syarat _inti(KunciSyarat k, bool ok) => Syarat(k, terpenuhi: ok, inti: true);
Syarat _lain(KunciSyarat k, bool ok) => Syarat(k, terpenuhi: ok);

/// Bahan hitung bersama.
class _Bahan {
  _Bahan(this.bar, this.sr)
    : n = bar.length,
      tutup = tutupDari(bar),
      tinggi = tinggiDari(bar),
      rendah = rendahDari(bar) {
    final awal = n - jendelaBentuk;
    final semua = cariPivot(tinggi, rendah, mulai: awal < 0 ? 0 : awal);
    pivotTinggi = [
      for (final p in semua)
        if (p.tinggi) p,
    ];
    pivotRendah = [
      for (final p in semua)
        if (!p.tinggi) p,
    ];
    ma20 = sma(tutup, 20).last;
    ma50 = sma(tutup, 50).last;
    atr = atrWilder(tinggi, rendah, tutup);
  }

  final List<PriceBar> bar;
  final HasilSr sr;
  final int n;
  final List<double> tutup, tinggi, rendah;
  late final List<Pivot> pivotTinggi, pivotRendah;
  late final double? ma20, ma50;
  late final List<double?> atr;

  double get close => tutup.last;
  double? get atrTerakhir => atr.last;

  Ukuran akhir(int t) => Ukuran(
    KunciUkuran.akhirPola,
    tanggal: bar[t].tradeDate,
    barLalu: n - 1 - t,
  );
}

/// Dua pivot terakhir naik (naik) atau turun (turun) pada daftar [p].
bool _berurutan(List<Pivot> p, {required bool naik}) {
  if (p.length < 2) return false;
  final a = p[p.length - 2].harga, b = p.last.harga;
  return naik ? b > a : b < a;
}

TitikOverlay _titik(Pivot p) => TitikOverlay(p.indeks, p.harga);

/// Uptrend atau downtrend (inti: dua pivot tinggi dan dua pivot rendah
/// searah; bukan inti: close terhadap MA50 dan MA20 terhadap MA50).
_Calon _tren(_Bahan x, {required bool naik}) {
  final ma20 = x.ma20, ma50 = x.ma50;
  final syarat = [
    _inti(
      naik ? KunciSyarat.puncakNaik : KunciSyarat.puncakTurun,
      _berurutan(x.pivotTinggi, naik: naik),
    ),
    _inti(
      naik ? KunciSyarat.lembahNaik : KunciSyarat.lembahTurun,
      _berurutan(x.pivotRendah, naik: naik),
    ),
    _lain(
      naik ? KunciSyarat.diAtasMa50 : KunciSyarat.diBawahMa50,
      ma50 != null && (naik ? x.close > ma50 : x.close < ma50),
    ),
    _lain(
      naik ? KunciSyarat.ma20DiAtasMa50 : KunciSyarat.ma20DiBawahMa50,
      ma20 != null && ma50 != null && (naik ? ma20 > ma50 : ma20 < ma50),
    ),
  ];
  final ph = x.pivotTinggi, pl = x.pivotRendah;
  final garis = <(TitikOverlay, TitikOverlay)>[
    if (ph.length >= 2) (_titik(ph[ph.length - 2]), _titik(ph.last)),
    if (pl.length >= 2) (_titik(pl[pl.length - 2]), _titik(pl.last)),
  ];
  return (
    jenis: naik ? JenisKondisi.uptrend : JenisKondisi.downtrend,
    slug: naik ? 'uptrend' : 'downtrend',
    arah: naik ? ArahKondisi.naik : ArahKondisi.turun,
    indeksAkhir: x.n - 1,
    syarat: syarat,
    ukuran: [
      Ukuran(KunciUkuran.close, nilai: x.close),
      Ukuran(KunciUkuran.ma20, nilai: ma20),
      Ukuran(KunciUkuran.ma50, nilai: ma50),
      if (ph.isNotEmpty)
        Ukuran(KunciUkuran.puncakTerakhir, nilai: ph.last.harga),
      if (ph.length >= 2)
        Ukuran(KunciUkuran.puncakSebelumnya, nilai: ph[ph.length - 2].harga),
      if (pl.isNotEmpty)
        Ukuran(KunciUkuran.lembahTerakhir, nilai: pl.last.harga),
      if (pl.length >= 2)
        Ukuran(KunciUkuran.lembahSebelumnya, nilai: pl[pl.length - 2].harga),
    ],
    overlay: OverlayKartu(
      garis: garis,
      lingkaran: [
        for (final p in [...ph.reversed.take(2), ...pl.reversed.take(2)])
          _titik(p),
      ],
    ),
  );
}

/// Pullback (naik). Tafsiran syarat inti 1: pivot tinggi terakhir lebih
/// tinggi dari pivot tinggi sebelumnya, dan dua pivot rendah terakhir SEBELUM
/// pivot tinggi itu naik (struktur uptrend sebelum penurunan terakhir).
_Calon _pullback(_Bahan x) {
  final ph = x.pivotTinggi, pl = x.pivotRendah;
  var struktur = false;
  double? puncak;
  if (ph.isNotEmpty) {
    puncak = ph.last.harga;
    final sebelum = [
      for (final p in pl)
        if (p.indeks < ph.last.indeks) p,
    ];
    struktur = _berurutan(ph, naik: true) && _berurutan(sebelum, naik: true);
  }
  final atr = x.atrTerakhir, ma50 = x.ma50;
  final syarat = [
    _inti(KunciSyarat.strukturNaikSebelumnya, struktur),
    _inti(
      KunciSyarat.turunDariPuncakAtr,
      puncak != null && atr != null && puncak - x.close >= atr,
    ),
    _lain(
      KunciSyarat.diAtasLembahTerakhir,
      pl.isNotEmpty && x.close > pl.last.harga,
    ),
    _lain(KunciSyarat.diAtasMa50, ma50 != null && x.close > ma50),
  ];
  return (
    jenis: JenisKondisi.pullback,
    slug: 'pullback',
    arah: ArahKondisi.naik,
    indeksAkhir: x.n - 1,
    syarat: syarat,
    ukuran: [
      Ukuran(KunciUkuran.close, nilai: x.close),
      if (puncak != null) Ukuran(KunciUkuran.puncakTerakhir, nilai: puncak),
      Ukuran(
        KunciUkuran.turunDariPuncakAtr,
        nilai: puncak == null || atr == null || atr <= 0
            ? null
            : (puncak - x.close) / atr,
      ),
      if (pl.isNotEmpty)
        Ukuran(KunciUkuran.lembahTerakhir, nilai: pl.last.harga),
    ],
    overlay: OverlayKartu(
      lingkaran: [
        if (ph.isNotEmpty) _titik(ph.last),
        if (pl.isNotEmpty) _titik(pl.last),
      ],
    ),
  );
}

/// Breakout (naik). Level DICARI di daftar `support` hasil
/// [hitungSupportResist] yang dibagi dengan kartu S/R (pilihan Ikhsan:
/// level yang ditembus kini ada di bawah harga). Bila tidak ada level di
/// daftar itu yang ditembus dalam 3 bar terakhir, bentuk ini tidak terdeteksi.
/// Syarat 2 (close terakhir di atas level) otomatis benar untuk level dari
/// daftar support, tetapi tetap dinilai.
_Calon _breakout(_Bahan x) {
  int? iTembus;
  double? level;
  for (final l in x.sr.support) {
    for (var t = x.n - 1; t >= x.n - jendelaBreakout && t >= 1; t--) {
      if (x.tutup[t] > l.harga + toleransiNol &&
          x.tutup[t - 1] <= l.harga + toleransiNol) {
        // Yang paling baru, lalu level yang lebih tinggi.
        if (iTembus == null ||
            t > iTembus ||
            (t == iTembus && l.harga > level!)) {
          iTembus = t;
          level = l.harga;
        }
        break;
      }
    }
  }

  double? rasio;
  if (iTembus != null && iTembus >= 19) {
    final isi = [
      for (final b in x.bar.sublist(iTembus - 19, iTembus + 1))
        b.volume?.toDouble(),
    ];
    if (!isi.contains(null)) {
      rasio = volumeVsRataRata([for (final v in isi) v!]).last;
    }
  }
  final jarak = level == null ? null : selisihPersen(x.close, level);
  final syarat = [
    _inti(KunciSyarat.menembusLevel, iTembus != null),
    _inti(
      KunciSyarat.masihDiAtasLevel,
      level != null && x.close > level + toleransiNol,
    ),
    _lain(
      KunciSyarat.volumeTembusTinggi,
      rasio != null && rasio >= rasioVolumeTembus - toleransiNol,
    ),
    _lain(
      KunciSyarat.jarakDiAtasLevel,
      jarak != null && jarak >= jarakLevelMin * 100 - toleransiNol,
    ),
  ];
  final t = iTembus ?? x.n - 1;
  return (
    jenis: JenisKondisi.breakout,
    slug: 'breakout',
    arah: ArahKondisi.naik,
    indeksAkhir: t,
    syarat: syarat,
    ukuran: [
      x.akhir(t),
      Ukuran(KunciUkuran.levelTembus, nilai: level),
      Ukuran(KunciUkuran.jarakDiAtasLevelPersen, nilai: jarak),
      Ukuran(KunciUkuran.rasioVolume, nilai: rasio),
    ],
    overlay: OverlayKartu(
      level: [?level],
      lingkaran: [if (iTembus != null) TitikOverlay(iTembus, x.tutup[iTembus])],
    ),
  );
}

/// Gap (netral): celah pada 5 bar terakhir, yang paling baru. Besar celah
/// dibanding ATR14 bar sebelum celah. Arah celah ada di [Ukuran.arah].
_Calon _gap(_Bahan x) {
  int? iGap;
  var keAtas = true;
  for (var t = x.n - 1; t >= x.n - jendelaGap && t >= 1; t--) {
    if (x.rendah[t] > x.tinggi[t - 1] + toleransiNol) {
      iGap = t;
      keAtas = true;
      break;
    }
    if (x.tinggi[t] < x.rendah[t - 1] - toleransiNol) {
      iGap = t;
      keAtas = false;
      break;
    }
  }
  double? besar;
  var belumTertutup = false;
  var besarCukup = false;
  double? persen;
  if (iGap != null) {
    final t = iGap;
    final tepi = keAtas ? x.tinggi[t - 1] : x.rendah[t - 1];
    besar = keAtas ? x.rendah[t] - tepi : tepi - x.tinggi[t];
    final atr = x.atr[t - 1];
    besarCukup = atr != null && besar >= celahMinAtr * atr - toleransiNol;
    persen = selisihPersen(besar, x.tutup[t - 1]);
    // Belum tertutup: bar sesudahnya tidak kembali ke tepi celah.
    belumTertutup = true;
    for (var j = t + 1; j < x.n; j++) {
      if (keAtas ? x.rendah[j] <= tepi : x.tinggi[j] >= tepi) {
        belumTertutup = false;
      }
    }
  }
  final t = iGap ?? x.n - 1;
  return (
    jenis: JenisKondisi.gap,
    slug: 'gap',
    arah: ArahKondisi.netral,
    indeksAkhir: t,
    syarat: [
      _inti(KunciSyarat.celahAda, iGap != null),
      _lain(KunciSyarat.celahBesar, besarCukup),
      _lain(KunciSyarat.celahBelumTertutup, belumTertutup),
    ],
    ukuran: [
      x.akhir(t),
      Ukuran(
        KunciUkuran.besarCelahPersen,
        nilai: persen,
        arah: iGap == null
            ? null
            : (keAtas ? ArahKondisi.naik : ArahKondisi.turun),
      ),
    ],
    overlay: OverlayKartu(
      kotak: [if (iGap != null) RentangOverlay(iGap - 1, iGap)],
    ),
  );
}

/// Nilai satu kombinasi titik puncak atau dasar.
typedef _Kombinasi = ({
  List<Pivot> titik,
  List<Syarat> syarat,
  double selisih,
  double kedalaman,
});

_Kombinasi _nilaiKombinasi(_Bahan x, List<Pivot> titik, bool atas) {
  final banyak = titik.length;
  final harga = [for (final p in titik) p.harga];
  final rata = harga.reduce((a, b) => a + b) / banyak;
  final maks = harga.reduce((a, b) => a > b ? a : b);
  final min = harga.reduce((a, b) => a < b ? a : b);
  final selisih = (maks - min) / rata;
  final dalamPer = <double>[];
  var jarakCukup = true;
  for (var i = 1; i < banyak; i++) {
    final a = titik[i - 1].indeks, b = titik[i].indeks;
    if (b - a < jarakTitikMin) jarakCukup = false;
    var ekstrem = atas ? x.rendah[a] : x.tinggi[a];
    for (var j = a; j <= b; j++) {
      ekstrem = atas
          ? (x.rendah[j] < ekstrem ? x.rendah[j] : ekstrem)
          : (x.tinggi[j] > ekstrem ? x.tinggi[j] : ekstrem);
    }
    dalamPer.add(atas ? (rata - ekstrem) / rata : (ekstrem - rata) / rata);
  }
  final kedalaman = dalamPer.reduce((a, b) => a < b ? a : b);
  final tutupOk = atas
      ? x.close < min - toleransiNol
      : x.close > maks + toleransiNol;
  return (
    titik: titik,
    selisih: selisih,
    kedalaman: kedalaman,
    syarat: [
      _inti(
        KunciSyarat.titikSejajar,
        selisih <= toleransiSejajar + toleransiNol,
      ),
      _inti(
        atas ? KunciSyarat.lembahAntaraDalam : KunciSyarat.puncakAntaraTinggi,
        kedalaman >= kedalamanAntara - toleransiNol,
      ),
      _lain(KunciSyarat.jarakTitikCukup, jarakCukup),
      _lain(
        atas
            ? KunciSyarat.tutupDiBawahPuncakTerendah
            : KunciSyarat.tutupDiAtasDasarTertinggi,
        tutupOk,
      ),
    ],
  );
}

/// Semua kombinasi [banyak] pivot dari [daftar], urut indeks.
Iterable<List<Pivot>> _kombinasi(List<Pivot> daftar, int banyak) sync* {
  if (banyak == 0) {
    yield const [];
    return;
  }
  for (var i = 0; i <= daftar.length - banyak; i++) {
    for (final sisa in _kombinasi(daftar.sublist(i + 1), banyak - 1)) {
      yield [daftar[i], ...sisa];
    }
  }
}

/// Double atau triple top (turun) dan bottom (naik) dari [banyak] pivot tinggi
/// (top) atau rendah (bottom) di dalam 60 bar.
///
/// USULAN (pilihan B1 Ikhsan, 2 Des 2026): bukan "pivot terakhir" secara
/// harfiah, karena itu memilih pivot kecil di antara puncak atau dasar pola
/// pada kartu edukasi. Semua kombinasi pivot sisi yang sama dinilai, dengan
/// dua batasan tambahan: tidak ada pivot sisi yang sama di antara titik yang
/// lebih ekstrem dari titik terpilih (puncak yang lebih tinggi di antara dua
/// puncak membatalkan bentuk), dan hanya kombinasi yang syarat intinya
/// terpenuhi yang dipilih: syarat terpenuhi terbanyak, lalu titik terakhir
/// yang paling baru, lalu titik pertama yang paling baru. Bila tidak ada yang
/// memenuhi inti, yang dilaporkan adalah [banyak] pivot terakhir.
///
/// Tafsiran: "selisih" = (maks - min) / rata-rata titik; kedalaman = jarak
/// lembah terdalam (top) atau puncak tertinggi (bottom) di antara dua titik
/// berurutan terhadap rata-rata titik, dan semua jarak berurutan harus
/// memenuhi. Tidak ada syarat kebaruan titik di spesifikasi, jadi bentuk lama
/// di dalam 60 bar tetap bisa tampil (dicatat untuk Ikhsan).
_Calon _puncakDasar(_Bahan x, {required int banyak, required bool atas}) {
  final daftar = atas ? x.pivotTinggi : x.pivotRendah;
  final jenis = switch ((banyak, atas)) {
    (2, true) => JenisKondisi.doubleTop,
    (2, false) => JenisKondisi.doubleBottom,
    (3, true) => JenisKondisi.tripleTop,
    _ => JenisKondisi.tripleBottom,
  };
  final slug =
      '${banyak == 2 ? 'double' : 'triple'}-${atas ? 'top' : 'bottom'}';
  final arah = atas ? ArahKondisi.turun : ArahKondisi.naik;

  _Kombinasi? pilih;
  if (daftar.length >= banyak) {
    int terpenuhi(_Kombinasi k) => k.syarat.where((s) => s.terpenuhi).length;
    for (final titik in _kombinasi(daftar, banyak)) {
      // Pivot sisi sama di antara titik tidak boleh lebih ekstrem.
      final batas = titik.map((p) => p.harga);
      final ekstrem = atas
          ? batas.reduce((a, b) => a > b ? a : b)
          : batas.reduce((a, b) => a < b ? a : b);
      final dipilih = {for (final p in titik) p.indeks};
      final terhalang = daftar.any(
        (p) =>
            p.indeks > titik.first.indeks &&
            p.indeks < titik.last.indeks &&
            !dipilih.contains(p.indeks) &&
            (atas
                ? p.harga > ekstrem + toleransiNol
                : p.harga < ekstrem - toleransiNol),
      );
      if (terhalang) continue;
      final k = _nilaiKombinasi(x, titik, atas);
      if (!k.syarat.every((s) => !s.inti || s.terpenuhi)) continue;
      if (pilih == null) {
        pilih = k;
        continue;
      }
      var beda = terpenuhi(k) - terpenuhi(pilih);
      if (beda == 0) beda = k.titik.last.indeks - pilih.titik.last.indeks;
      if (beda == 0) beda = k.titik.first.indeks - pilih.titik.first.indeks;
      if (beda > 0) pilih = k;
    }
    pilih ??= _nilaiKombinasi(x, daftar.sublist(daftar.length - banyak), atas);
  }

  final titik = pilih?.titik ?? const <Pivot>[];
  final t = titik.isEmpty ? x.n - 1 : titik.last.indeks;
  return (
    jenis: jenis,
    slug: slug,
    arah: arah,
    indeksAkhir: t,
    syarat:
        pilih?.syarat ??
        [
          _inti(KunciSyarat.titikSejajar, false),
          _inti(
            atas
                ? KunciSyarat.lembahAntaraDalam
                : KunciSyarat.puncakAntaraTinggi,
            false,
          ),
          _lain(KunciSyarat.jarakTitikCukup, false),
          _lain(
            atas
                ? KunciSyarat.tutupDiBawahPuncakTerendah
                : KunciSyarat.tutupDiAtasDasarTertinggi,
            false,
          ),
        ],
    ukuran: [
      x.akhir(t),
      Ukuran(
        KunciUkuran.selisihTitikPersen,
        nilai: pilih == null ? null : pilih.selisih * 100,
      ),
      Ukuran(
        KunciUkuran.kedalamanAntaraPersen,
        nilai: pilih == null ? null : pilih.kedalaman * 100,
      ),
      Ukuran(KunciUkuran.close, nilai: x.close),
    ],
    overlay: OverlayKartu(
      lingkaran: [for (final p in titik) _titik(p)],
      kotak: [if (titik.isNotEmpty) RentangOverlay(titik.first.indeks, t)],
    ),
  );
}

List<_Calon> _calon(_Bahan x) => [
  _tren(x, naik: true),
  _tren(x, naik: false),
  _pullback(x),
  _breakout(x),
  _gap(x),
  _puncakDasar(x, banyak: 2, atas: true),
  _puncakDasar(x, banyak: 3, atas: true),
  _puncakDasar(x, banyak: 2, atas: false),
  _puncakDasar(x, banyak: 3, atas: false),
];

KondisiTerdeteksi _kondisi(_Calon c) => KondisiTerdeteksi(
  jenis: c.jenis,
  slug: c.slug,
  arah: c.arah,
  keyakinan: keyakinanDari(c.syarat),
  indeksAkhir: c.indeksAkhir,
  syarat: c.syarat,
  ukuran: c.ukuran,
  overlay: c.overlay,
);

/// Semua bentuk yang layak tampil, sebelum dipilih tiga. [sr] adalah hasil
/// [srDari] yang sama dengan kartu S/R. Untuk laporan tes (matriks silang).
List<KondisiTerdeteksi> bentukTerdeteksi(List<PriceBar> bar, HasilSr sr) => [
  for (final c in _calon(_Bahan(bar, sr)))
    if (polaTampil(c.syarat)) _kondisi(c),
];

/// Syarat sebuah bentuk walaupun tidak layak tampil (untuk laporan tes).
List<Syarat> syaratBentuk(List<PriceBar> bar, HasilSr sr, JenisKondisi jenis) =>
    _calon(_Bahan(bar, sr)).firstWhere((c) => c.jenis == jenis).syarat;

/// Kategori Bentuk harga. [bar] bar lengkap, terlama dulu; [sr] hasil
/// [srDari] yang dibagi dengan kartu S/R.
HasilKategori hitungKategoriBentukHarga(List<PriceBar> bar, HasilSr sr) {
  const kategori = KategoriTeknikal.bentukHarga;
  final kurang = cekKecukupan(kategori, bar.length);
  if (kurang != null) return kurang;

  final semua = bentukTerdeteksi(bar, sr);
  if (semua.isEmpty) return const TidakAda(kategori);
  final pilihan = pilihTigaPola(semua);
  final arah = pilihan.map((k) => k.arah).toSet();
  return Cocok(
    kategori,
    kondisi: pilihan,
    // Semua searah: arah itu; campuran: netral (USULAN).
    arahKategori: arah.length == 1 ? arah.single : ArahKondisi.netral,
  );
}
