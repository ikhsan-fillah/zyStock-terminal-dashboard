/// 14 pola candlestick (bagian 3.5 spesifikasi). Dart murni.
///
/// SEMUA ambang, pembagian syarat, tanda inti, dan aturan arah di file ini
/// USULAN: heuristik buatan Claude, belum diverifikasi ke sumber dan belum
/// disetujui Ikhsan (aturan m).
///
/// Notasi: r = high - low, b = |close - open|, a = bayangan atas, w =
/// bayangan bawah. Pola yang salah satu barnya r = 0 dilewati. Bar sesudah
/// pola (konfirmasi) tidak dinilai.
library;

import 'dart:math' as math;

import '../../../data/models/price_bar.dart';
import 'aturan_umum.dart';
import 'bantu_deret.dart';
import 'model_hasil.dart';

/// Pola dicari yang BERAKHIR di salah satu dari sekian bar terakhir.
const int jendelaPolaCandle = 5;

/// Batas body "sangat kecil" (doji) terhadap rentang high-low.
/// USULAN (disetujui Ikhsan 2 Des 2026 sebagai pilihan A): 5%, bukan 10% di
/// spesifikasi, karena kartu edukasi spinning top, hanging man, inverted
/// hammer, dan shooting star punya body 9,1% sampai 9,4% dari rentang.
const double batasBodyKecil = 0.05;

/// Jarak bar pembanding tren sebelum pola.
const int _jarakTren = 5;

/// Ukuran satu candle.
class _Lilin {
  _Lilin(PriceBar x)
      : o = x.open!,
        h = x.high!,
        l = x.low!,
        c = x.close!;

  final double o, h, l, c;

  double get r => h - l;
  double get b => (c - o).abs();
  double get a => h - math.max(o, c);
  double get w => math.min(o, c) - l;
  double get atasBody => math.max(o, c);
  double get bawahBody => math.min(o, c);
  double get tengahBody => (o + c) / 2;
  bool get naik => c - o > toleransiNol;
  bool get turun => o - c > toleransiNol;
}

bool _le(double x, double y) => x <= y + toleransiNol;
bool _ge(double x, double y) => x >= y - toleransiNol;
bool _lt(double x, double y) => x < y - toleransiNol;
bool _gt(double x, double y) => x > y + toleransiNol;

/// Syarat inti.
Syarat _inti(KunciSyarat k, bool ok) => Syarat(k, terpenuhi: ok, inti: true);

/// Syarat tambahan.
Syarat _lain(KunciSyarat k, bool ok) => Syarat(k, terpenuhi: ok);

typedef _Calon = ({
  JenisKondisi jenis,
  String slug,
  ArahKondisi arah,
  int panjang,
  List<Syarat> syarat,
});

/// Semua calon pola yang BERAKHIR di bar [t], termasuk yang tidak layak.
List<_Calon> _calon(List<PriceBar> bar, int t) {
  final hasil = <_Calon>[];

  /// Bar pola sepanjang [n]; null bila keluar deret atau ada r = 0.
  List<_Lilin>? ambil(int n) {
    if (t - n + 1 < 0) return null;
    final x = [for (var i = t - n + 1; i <= t; i++) _Lilin(bar[i])];
    return x.any((e) => e.r <= toleransiNol) ? null : x;
  }

  /// Close tepat sebelum pola terhadap close lima bar sebelum itu; 0 bila
  /// tidak cukup riwayat.
  int tren(int n) {
    final s = t - n; // bar tepat sebelum pola
    if (s - _jarakTren < 0) return 0;
    return tanda(bar[s].close! - bar[s - _jarakTren].close!);
  }

  void tambah(
    JenisKondisi jenis,
    String slug,
    ArahKondisi arah,
    int panjang,
    List<Syarat> syarat,
  ) =>
      hasil.add(
        (
          jenis: jenis,
          slug: slug,
          arah: arah,
          panjang: panjang,
          syarat: syarat,
        ),
      );

  final satu = ambil(1);
  if (satu != null) {
    final x = satu.single;
    tambah(JenisKondisi.doji, 'doji', ArahKondisi.netral, 1, [
      _inti(KunciSyarat.bodySangatKecil, _le(x.b, batasBodyKecil * x.r)),
    ]);
    tambah(JenisKondisi.spinningTop, 'spinning-top', ArahKondisi.netral, 1, [
      _inti(
        KunciSyarat.bodyKecil,
        _gt(x.b, batasBodyKecil * x.r) && _le(x.b, 0.3 * x.r),
      ),
      _inti(KunciSyarat.bayanganAtasSepanjangBody, _ge(x.a, x.b)),
      _inti(KunciSyarat.bayanganBawahSepanjangBody, _ge(x.w, x.b)),
    ]);
    if (x.naik || x.turun) {
      tambah(
        JenisKondisi.marubozu,
        'marubozu',
        x.naik ? ArahKondisi.naik : ArahKondisi.turun,
        1,
        [_inti(KunciSyarat.bodyHampirPenuh, _ge(x.b, 0.9 * x.r))],
      );
    }

    // Bentuk hammer dan inverted hammer. Tren dan bayangan panjang adalah
    // inti, supaya pasangan berarah lawan tidak muncul bersamaan.
    final turunDulu = tren(1) < 0, naikDulu = tren(1) > 0;
    final bodyCukup = _lain(
      KunciSyarat.bodyTidakTerlaluKecil,
      _ge(x.b, batasBodyKecil * x.r),
    );
    List<Syarat> palu(KunciSyarat trenKunci, bool trenOk) => [
          _inti(trenKunci, trenOk),
          _inti(
            KunciSyarat.bayanganBawahPanjang,
            _ge(x.w, 2 * x.b) && x.w > toleransiNol,
          ),
          _inti(KunciSyarat.bayanganAtasPendek, _le(x.a, 0.1 * x.r)),
          bodyCukup,
        ];
    List<Syarat> terbalik(KunciSyarat trenKunci, bool trenOk) => [
          _inti(trenKunci, trenOk),
          _inti(
            KunciSyarat.bayanganAtasPanjang,
            _ge(x.a, 2 * x.b) && x.a > toleransiNol,
          ),
          _inti(KunciSyarat.bayanganBawahPendek, _le(x.w, 0.1 * x.r)),
          bodyCukup,
        ];
    tambah(
      JenisKondisi.hammer,
      'hammer',
      ArahKondisi.naik,
      1,
      palu(KunciSyarat.turunSebelumPola, turunDulu),
    );
    tambah(
      JenisKondisi.hangingMan,
      'hanging-man',
      ArahKondisi.turun,
      1,
      palu(KunciSyarat.naikSebelumPola, naikDulu),
    );
    tambah(
      JenisKondisi.invertedHammer,
      'inverted-hammer',
      ArahKondisi.naik,
      1,
      terbalik(KunciSyarat.turunSebelumPola, turunDulu),
    );
    tambah(
      JenisKondisi.shootingStar,
      'shooting-star',
      ArahKondisi.turun,
      1,
      terbalik(KunciSyarat.naikSebelumPola, naikDulu),
    );
  }

  final dua = ambil(2);
  if (dua != null) {
    final p = dua[0], x = dua[1];
    final menelanNaik = _le(x.o, p.c) && _ge(x.c, p.o);
    final menelanTurun = _ge(x.o, p.c) && _le(x.c, p.o);
    tambah(
      JenisKondisi.bullishEngulfing,
      'bullish-engulfing',
      ArahKondisi.naik,
      2,
      [
        _inti(KunciSyarat.warnaBerbalikNaik, p.turun && x.naik),
        _inti(KunciSyarat.bodyMenelan, menelanNaik),
        _lain(KunciSyarat.bodyLebihBesar, _gt(x.b, p.b)),
        _lain(KunciSyarat.turunSebelumPola, tren(2) < 0),
      ],
    );
    tambah(
      JenisKondisi.bearishEngulfing,
      'bearish-engulfing',
      ArahKondisi.turun,
      2,
      [
        _inti(KunciSyarat.warnaBerbalikTurun, p.naik && x.turun),
        _inti(KunciSyarat.bodyMenelan, menelanTurun),
        _lain(KunciSyarat.bodyLebihBesar, _gt(x.b, p.b)),
        _lain(KunciSyarat.naikSebelumPola, tren(2) > 0),
      ],
    );
    if (p.naik || p.turun) {
      tambah(
        JenisKondisi.harami,
        'harami',
        p.turun ? ArahKondisi.naik : ArahKondisi.turun,
        2,
        [
          _inti(
            KunciSyarat.bodyDiDalam,
            _le(x.atasBody, p.atasBody) && _ge(x.bawahBody, p.bawahBody),
          ),
          _inti(KunciSyarat.bodyLebihKecil, _lt(x.b, p.b)),
          _lain(KunciSyarat.bodySebelumnyaBesar, _ge(p.b, 0.5 * p.r)),
        ],
      );
    }
  }

  final tiga = ambil(3);
  if (tiga != null) {
    final p = tiga[0], q = tiga[1], x = tiga[2];
    final tengahKecil = _inti(
      KunciSyarat.barTengahKecil,
      _le(q.b, 0.3 * q.r),
    );
    tambah(JenisKondisi.morningStar, 'morning-star', ArahKondisi.naik, 3, [
      _inti(
        KunciSyarat.barPertamaTurunBesar,
        p.turun && _ge(p.b, 0.6 * p.r),
      ),
      tengahKecil,
      _lain(KunciSyarat.barTengahDiBawah, _lt(q.atasBody, p.c)),
      _inti(
        KunciSyarat.barAkhirNaikMelewatiTengah,
        x.naik && _gt(x.c, p.tengahBody),
      ),
    ]);
    tambah(JenisKondisi.eveningStar, 'evening-star', ArahKondisi.turun, 3, [
      _inti(
        KunciSyarat.barPertamaNaikBesar,
        p.naik && _ge(p.b, 0.6 * p.r),
      ),
      tengahKecil,
      _lain(KunciSyarat.barTengahDiAtas, _gt(q.bawahBody, p.c)),
      _inti(
        KunciSyarat.barAkhirTurunMelewatiTengah,
        x.turun && _lt(x.c, p.tengahBody),
      ),
    ]);

    bool bukaDalam(_Lilin sebelum, _Lilin ini) =>
        _ge(ini.o, sebelum.bawahBody) && _le(ini.o, sebelum.atasBody);
    final bukaOk = bukaDalam(p, q) && bukaDalam(q, x);
    final besar = tiga.every((e) => _ge(e.b, 0.5 * e.r));
    tambah(
      JenisKondisi.threeWhiteSoldiers,
      'three-white-soldiers',
      ArahKondisi.naik,
      3,
      [
        _inti(KunciSyarat.tigaBarNaik, tiga.every((e) => e.naik)),
        _inti(KunciSyarat.tutupMakinTinggi, _gt(q.c, p.c) && _gt(x.c, q.c)),
        _lain(KunciSyarat.bukaDiDalamBodySebelumnya, bukaOk),
        _lain(KunciSyarat.bodyBesar, besar),
        _lain(
          KunciSyarat.bayanganUjungPendek,
          tiga.every((e) => _le(e.a, 0.3 * e.b)),
        ),
      ],
    );
    tambah(
      JenisKondisi.threeBlackCrows,
      'three-black-crows',
      ArahKondisi.turun,
      3,
      [
        _inti(KunciSyarat.tigaBarTurun, tiga.every((e) => e.turun)),
        _inti(KunciSyarat.tutupMakinRendah, _lt(q.c, p.c) && _lt(x.c, q.c)),
        _lain(KunciSyarat.bukaDiDalamBodySebelumnya, bukaOk),
        _lain(KunciSyarat.bodyBesar, besar),
        _lain(
          KunciSyarat.bayanganUjungPendek,
          tiga.every((e) => _le(e.w, 0.3 * e.b)),
        ),
      ],
    );
  }
  return hasil;
}

KondisiTerdeteksi _kondisi(List<PriceBar> bar, int t, _Calon c) =>
    KondisiTerdeteksi(
      jenis: c.jenis,
      slug: c.slug,
      arah: c.arah,
      keyakinan: keyakinanDari(c.syarat),
      indeksAkhir: t,
      syarat: c.syarat,
      ukuran: [
        Ukuran(
          KunciUkuran.akhirPola,
          tanggal: bar[t].tradeDate,
          barLalu: bar.length - 1 - t,
        ),
      ],
      overlay: OverlayKartu(kotak: [RentangOverlay(t - c.panjang + 1, t)]),
    );

/// Syarat sebuah pola di bar [t] walaupun tidak layak tampil (untuk laporan
/// tes). Null bila pola itu tidak bisa dinilai di bar itu.
List<Syarat>? syaratPola(List<PriceBar> bar, int t, JenisKondisi jenis) {
  for (final c in _calon(bar, t)) {
    if (c.jenis == jenis) return c.syarat;
  }
  return null;
}

/// Semua pola yang layak tampil dan berakhir di bar [t], sebelum dipilih.
List<KondisiTerdeteksi> polaDiBar(List<PriceBar> bar, int t) => [
      for (final c in _calon(bar, t))
        if (polaTampil(c.syarat)) _kondisi(bar, t, c),
    ];

/// Satu pola untuk satu bar akhir: syarat inti terbanyak; seri diputus
/// keyakinan, lalu pola yang lebih panjang, lalu urutan tabel (USULAN).
KondisiTerdeteksi utamaDiBar(List<KondisiTerdeteksi> pola) {
  int inti(KondisiTerdeteksi k) => k.syarat.where((s) => s.inti).length;
  int panjang(KondisiTerdeteksi k) =>
      k.overlay.kotak.single.i1 - k.overlay.kotak.single.i0;
  return pola.reduce((a, b) {
    var beda = inti(b) - inti(a);
    if (beda == 0) beda = a.keyakinan!.index - b.keyakinan!.index;
    if (beda == 0) beda = panjang(b) - panjang(a);
    return beda > 0 ? b : a;
  });
}

HasilKategori hitungKategoriCandlestick(List<PriceBar> bar) {
  const kategori = KategoriTeknikal.candlestick;
  final kurang = cekKecukupan(kategori, bar.length);
  if (kurang != null) return kurang;

  final perBar = <KondisiTerdeteksi>[];
  for (var t = bar.length - jendelaPolaCandle; t < bar.length; t++) {
    final pola = polaDiBar(bar, t);
    if (pola.isNotEmpty) perBar.add(utamaDiBar(pola));
  }
  if (perBar.isEmpty) return const TidakAda(kategori);

  final pilihan = pilihTigaPola(perBar);
  final arah = pilihan.map((k) => k.arah).toSet();
  return Cocok(
    kategori,
    kondisi: pilihan,
    // Semua searah: arah itu; campuran: netral (USULAN).
    arahKategori: arah.length == 1 ? arah.single : ArahKondisi.netral,
  );
}
