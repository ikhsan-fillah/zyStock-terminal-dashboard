/// Tujuh kategori indikator (bagian 3.3, 3.4, 3.6 sampai 3.10 spesifikasi).
/// Rumus indikator dipanggil dari `lib/core/indikator`, tidak ditulis ulang.
///
/// SEMUA aturan arah dan ambang di file ini USULAN (belum disetujui Ikhsan,
/// aturan m). Kondisi tambahan (bukan kondisi utama) selalu berarah netral,
/// kecuali bila disebut lain.
///
/// Bila bar cukup tetapi indikatornya tidak terdefinisi (mis. harga datar),
/// hasilnya [Galat]: dihitung "data kurang" dan tidak ada angka pengisi
/// (USULAN).
library;

import '../../../core/indikator/indikator.dart';
import '../../../core/indikator/sr_fibo.dart';
import '../../../data/models/price_bar.dart';
import 'aturan_umum.dart';
import 'bantu_deret.dart';
import 'model_hasil.dart';

/// USULAN: persilangan %K/%D dan MACD/sinyal ditampilkan bila terjadi dalam
/// sekian bar terakhir.
const int jendelaPersilangan = 5;

/// USULAN: jendela persilangan MA20 dan MA50.
const int jendelaPersilanganMa = 10;

/// USULAN: volume tinggi bila sedikitnya sekian kali rata-rata 20.
const double ambangVolumeTinggi = 1.5;

const String _takTerdefinisi = 'nilai indikator tidak terdefinisi';

Ukuran _persilangan(
  ({int barLalu, bool keAtas}) p,
  List<PriceBar> bar,
) =>
    Ukuran(
      KunciUkuran.persilangan,
      barLalu: p.barLalu,
      tanggal: bar[bar.length - 1 - p.barLalu].tradeDate,
      arah: p.keAtas ? ArahKondisi.naik : ArahKondisi.turun,
    );

ArahKondisi _arahDariTanda(int t) => t > 0
    ? ArahKondisi.naik
    : t < 0
        ? ArahKondisi.turun
        : ArahKondisi.netral;

// ---- Stoch RSI ----

/// Zona %K: di atas 80, di bawah 20, selain itu tengah (80 dan 20 tengah).
JenisKondisi zonaStoch(double k) => k > 80
    ? JenisKondisi.stochZonaAtas
    : k < 20
        ? JenisKondisi.stochZonaBawah
        : JenisKondisi.stochZonaTengah;

/// Arah kategori: %K di atas %D naik, di bawah turun, sama netral (USULAN,
/// bagian 3.3; belum disetujui Ikhsan). Ambang zona 80 dan 20 juga USULAN.
HasilKategori hitungKategoriStochRsi(List<PriceBar> bar) {
  const kategori = KategoriTeknikal.stochRsi;
  final kurang = cekKecukupan(kategori, bar.length);
  if (kurang != null) return kurang;

  final s = stochRsi(tutupDari(bar));
  final k = s.k.last, d = s.d.last;
  if (k == null || d == null) {
    return const Galat(kategori, pesan: _takTerdefinisi);
  }

  final posisi = tanda(k - d);
  final arah = _arahDariTanda(posisi);
  final silang = persilanganTerakhir(s.k, s.d, jendelaPersilangan);
  return Cocok(
    kategori,
    arahKategori: arah,
    kondisi: [
      KondisiTerdeteksi(
        jenis: posisi > 0
            ? JenisKondisi.stochKDiAtasD
            : posisi < 0
                ? JenisKondisi.stochKDiBawahD
                : JenisKondisi.stochKSamaD,
        arah: arah,
        ukuran: [
          Ukuran(KunciUkuran.persenK, nilai: k),
          Ukuran(KunciUkuran.persenD, nilai: d),
          if (silang != null) _persilangan(silang, bar),
        ],
      ),
      // Zona tidak mengubah arah (USULAN).
      KondisiTerdeteksi(jenis: zonaStoch(k), arah: ArahKondisi.netral),
    ],
  );
}

// ---- MACD ----

/// Arah kategori: tanda histogram, di atas nol naik, di bawah nol turun, nol
/// netral (USULAN, bagian 3.4; belum disetujui Ikhsan).
HasilKategori hitungKategoriMacd(List<PriceBar> bar) {
  const kategori = KategoriTeknikal.macd;
  final kurang = cekKecukupan(kategori, bar.length);
  if (kurang != null) return kurang;

  final m = macd(tutupDari(bar));
  final garis = m.garis.last, sinyal = m.sinyal.last;
  final h = m.histogram.last;
  final hLalu = m.histogram[bar.length - 2];
  if (garis == null || sinyal == null || h == null || hLalu == null) {
    return const Galat(kategori, pesan: _takTerdefinisi);
  }

  final posisi = tanda(h);
  final nol = tanda(garis);
  final membesar = h.abs() - hLalu.abs() > toleransiNol;
  final silang = persilanganTerakhir(m.garis, m.sinyal, jendelaPersilangan);
  return Cocok(
    kategori,
    arahKategori: _arahDariTanda(posisi),
    kondisi: [
      KondisiTerdeteksi(
        jenis: posisi > 0
            ? JenisKondisi.macdDiAtasSinyal
            : posisi < 0
                ? JenisKondisi.macdDiBawahSinyal
                : JenisKondisi.macdSamaSinyal,
        arah: _arahDariTanda(posisi),
        ukuran: [
          Ukuran(KunciUkuran.macd, nilai: garis),
          Ukuran(KunciUkuran.sinyal, nilai: sinyal),
          if (silang != null) _persilangan(silang, bar),
        ],
      ),
      KondisiTerdeteksi(
        jenis: membesar
            ? JenisKondisi.histogramMembesar
            : JenisKondisi.histogramMengecil,
        slug: membesar ? 'histogram-membesar' : 'histogram-mengecil',
        arah: ArahKondisi.netral,
        ukuran: [Ukuran(KunciUkuran.histogram, nilai: h)],
      ),
      KondisiTerdeteksi(
        jenis: nol > 0
            ? JenisKondisi.macdDiAtasNol
            : nol < 0
                ? JenisKondisi.macdDiBawahNol
                : JenisKondisi.macdTepatNol,
        slug: nol > 0
            ? 'garis-di-atas-nol'
            : nol < 0
                ? 'garis-di-bawah-nol'
                : null,
        arah: ArahKondisi.netral,
      ),
    ],
  );
}

// ---- MA20 dan MA50 ----

/// Posisi close terhadap kedua MA. Tepat di salah satu MA dihitung "antara".
JenisKondisi posisiMa(double close, double ma20, double ma50) {
  final a = tanda(close - ma20), b = tanda(close - ma50);
  if (a > 0 && b > 0) return JenisKondisi.diAtasKeduaMa;
  if (a < 0 && b < 0) return JenisKondisi.diBawahKeduaMa;
  return JenisKondisi.diAntaraMa;
}

/// Arah kategori: di atas MA20 dan MA50 naik, di bawah keduanya turun, selain
/// itu netral (USULAN, bagian 3.6; belum disetujui Ikhsan).
HasilKategori hitungKategoriMa(List<PriceBar> bar) {
  const kategori = KategoriTeknikal.ma;
  final kurang = cekKecukupan(kategori, bar.length);
  if (kurang != null) return kurang;

  final tutup = tutupDari(bar);
  final deret20 = sma(tutup, 20), deret50 = sma(tutup, 50);
  final close = tutup.last;
  final ma20 = deret20.last!, ma50 = deret50.last!;

  final posisi = posisiMa(close, ma20, ma50);
  final arah = switch (posisi) {
    JenisKondisi.diAtasKeduaMa => ArahKondisi.naik,
    JenisKondisi.diBawahKeduaMa => ArahKondisi.turun,
    _ => ArahKondisi.netral,
  };
  final antarMa = tanda(ma20 - ma50);
  final silang = persilanganTerakhir(deret20, deret50, jendelaPersilanganMa);
  return Cocok(
    kategori,
    arahKategori: arah,
    kondisi: [
      KondisiTerdeteksi(
        jenis: posisi,
        arah: arah,
        ukuran: [
          Ukuran(KunciUkuran.close, nilai: close),
          Ukuran(KunciUkuran.ma20, nilai: ma20),
          Ukuran(KunciUkuran.ma50, nilai: ma50),
          Ukuran(
            KunciUkuran.jarakMa20Persen,
            nilai: selisihPersen(close, ma20),
          ),
        ],
      ),
      KondisiTerdeteksi(
        jenis: antarMa > 0
            ? JenisKondisi.ma20DiAtasMa50
            : antarMa < 0
                ? JenisKondisi.ma20DiBawahMa50
                : JenisKondisi.ma20SamaMa50,
        arah: ArahKondisi.netral,
        ukuran: [if (silang != null) _persilangan(silang, bar)],
      ),
    ],
  );
}

// ---- Bollinger ----

/// Posisi %B (ambang USULAN, bagian 3.7).
JenisKondisi zonaBollinger(double persenB) {
  if (persenB >= 1) return JenisKondisi.bbDiAtasPitaAtas;
  if (persenB >= 0.8) return JenisKondisi.bbDekatPitaAtas;
  if (persenB <= 0) return JenisKondisi.bbDiBawahPitaBawah;
  if (persenB <= 0.2) return JenisKondisi.bbDekatPitaBawah;
  return JenisKondisi.bbDekatTengah;
}

/// Arah selalu netral (USULAN): pita menggambarkan sebaran, bukan arah.
HasilKategori hitungKategoriBollinger(List<PriceBar> bar) {
  const kategori = KategoriTeknikal.bollinger;
  final kurang = cekKecukupan(kategori, bar.length);
  if (kurang != null) return kurang;

  final tutup = tutupDari(bar);
  final bb = bollinger(tutup);
  final close = tutup.last;
  final atas = bb.atas.last!, tengah = bb.tengah.last!, bawah = bb.bawah.last!;
  if (atas - bawah <= toleransiNol) {
    return const Galat(kategori, pesan: _takTerdefinisi);
  }
  final persenB = (close - bawah) / (atas - bawah);
  final jenis = zonaBollinger(persenB);
  return Cocok(
    kategori,
    arahKategori: ArahKondisi.netral,
    kondisi: [
      KondisiTerdeteksi(
        jenis: jenis,
        slug: jenis == JenisKondisi.bbDiAtasPitaAtas ? 'b-di-atas-1' : null,
        arah: ArahKondisi.netral,
        ukuran: [
          Ukuran(KunciUkuran.persenB, nilai: persenB),
          Ukuran(KunciUkuran.pitaAtas, nilai: atas),
          Ukuran(KunciUkuran.pitaTengah, nilai: tengah),
          Ukuran(KunciUkuran.pitaBawah, nilai: bawah),
          Ukuran(
            KunciUkuran.jarakTengahPersen,
            nilai: selisihPersen(close, tengah),
          ),
          Ukuran(
            KunciUkuran.lebarPitaPersen,
            nilai: tengah == 0 ? null : (atas - bawah) / tengah * 100,
          ),
        ],
      ),
    ],
  );
}

// ---- Support dan resist ----

/// S/R dengan parameter bawaan app dan harga acuan close terakhir. Dipanggil
/// SEKALI per saham; hasilnya dibagi ke kartu S/R dan deteksi breakout.
HasilSr srDari(List<PriceBar> bar) => hitungSupportResist(
      tinggiDari(bar),
      rendahDari(bar),
      bar.isEmpty ? null : bar.last.close,
    );

/// Level dari pivot swing app, BUKAN pivot klasik (berbeda dari artboard 7l).
/// Jarak = (level - close) / close dalam persen.
/// Arah kategori: ada support dan resist netral, di atas semua level naik, di
/// bawah semua level turun (USULAN, bagian 3.8; belum disetujui Ikhsan).
HasilKategori hitungKategoriSr(List<PriceBar> bar, HasilSr sr) {
  const kategori = KategoriTeknikal.srPivot;
  final kurang = cekKecukupan(kategori, bar.length);
  if (kurang != null) return kurang;

  final support = sr.support.firstOrNull;
  final resist = sr.resist.firstOrNull;
  if (support == null && resist == null) return const TidakAda(kategori);

  final close = bar.last.close!;
  final (jenis, arah, slug) = switch ((support, resist)) {
    (_, null) => (
        JenisKondisi.srDiAtasSemuaLevel,
        ArahKondisi.naik,
        'tidak-ada-resist',
      ),
    (null, _) => (
        JenisKondisi.srDiBawahSemuaLevel,
        ArahKondisi.turun,
        null,
      ),
    _ => (
        JenisKondisi.srDiAntara,
        ArahKondisi.netral,
        'support-dan-resist-terdekat',
      ),
  };
  double? jarak(LevelSr? l) =>
      l == null ? null : selisihPersen(l.harga, close);
  return Cocok(
    kategori,
    arahKategori: arah,
    kondisi: [
      KondisiTerdeteksi(
        jenis: jenis,
        arah: arah,
        slug: slug,
        ukuran: [
          Ukuran(KunciUkuran.resist, nilai: resist?.harga),
          Ukuran(KunciUkuran.jarakResistPersen, nilai: jarak(resist)),
          Ukuran(
            KunciUkuran.sentuhanResist,
            nilai: resist?.sentuhan.toDouble(),
          ),
          Ukuran(KunciUkuran.support, nilai: support?.harga),
          Ukuran(KunciUkuran.jarakSupportPersen, nilai: jarak(support)),
          Ukuran(
            KunciUkuran.sentuhanSupport,
            nilai: support?.sentuhan.toDouble(),
          ),
        ],
        overlay: OverlayKartu(
          level: [
            if (resist != null) resist.harga,
            if (support != null) support.harga,
          ],
        ),
      ),
    ],
  );
}

// ---- Fibonacci ----

/// Aturan pemilihan ayunan mengikuti app ([hitungFibo]). Cadangan high/low
/// rentang TIDAK dipakai: tanpa gerakan 4% hasilnya [TidakAda] (USULAN).
/// Arah selalu netral (USULAN).
HasilKategori hitungKategoriFibo(List<PriceBar> bar) {
  const kategori = KategoriTeknikal.fibo;
  final kurang = cekKecukupan(kategori, bar.length);
  if (kurang != null) return kurang;

  final f = hitungFibo(tinggiDari(bar), rendahDari(bar));
  if (f == null || !f.dariPivot) return const TidakAda(kategori);

  final close = bar.last.close!;
  // 0% di ujung gerakan, 100% di awal gerakan (konvensi app).
  final retracement =
      (f.hargaAkhir - close) / (f.hargaAkhir - f.hargaAwal) * 100;
  final terdekat = f.level.reduce(
    (a, b) => (b.harga - close).abs() < (a.harga - close).abs() ? b : a,
  );
  final jenis = retracement < 0
      ? JenisKondisi.fiboLewatUjung
      : retracement > 100
          ? JenisKondisi.fiboLewatAwal
          : JenisKondisi.fiboAntaraLevel;

  // Tepat di sebuah level: masuk pita yang DIMULAI di level itu.
  double? bawah, atas;
  if (jenis == JenisKondisi.fiboAntaraLevel) {
    var i = 0;
    while (i < levelFibo.length - 2 && retracement >= levelFibo[i + 1]) {
      i++;
    }
    bawah = levelFibo[i];
    atas = levelFibo[i + 1];
  }

  return Cocok(
    kategori,
    arahKategori: ArahKondisi.netral,
    kondisi: [
      KondisiTerdeteksi(
        jenis: jenis,
        slug: f.naik ? 'retracement-gerakan-naik' : 'retracement-gerakan-turun',
        arah: ArahKondisi.netral,
        ukuran: [
          Ukuran(
            KunciUkuran.ayunanAwal,
            nilai: f.hargaAwal,
            tanggal: bar[f.indeksAwal].tradeDate,
          ),
          Ukuran(
            KunciUkuran.ayunanAkhir,
            nilai: f.hargaAkhir,
            tanggal: bar[f.indeksAkhir].tradeDate,
          ),
          Ukuran(KunciUkuran.retracementPersen, nilai: retracement),
          Ukuran(KunciUkuran.levelTerdekat, nilai: terdekat.harga),
          Ukuran(KunciUkuran.levelTerdekatPersen, nilai: terdekat.persen),
          Ukuran(
            KunciUkuran.jarakLevelPersen,
            nilai: selisihPersen(terdekat.harga, close),
          ),
          Ukuran(KunciUkuran.batasBawahPersen, nilai: bawah),
          Ukuran(KunciUkuran.batasAtasPersen, nilai: atas),
        ],
        overlay: OverlayKartu(
          level: [for (final l in f.level) l.harga],
          garis: [
            (
              TitikOverlay(f.indeksAwal, f.hargaAwal),
              TitikOverlay(f.indeksAkhir, f.hargaAkhir),
            ),
          ],
        ),
      ),
    ],
  );
}

// ---- Volume dan ATR ----

/// Kondisi volume menurut rasio terhadap rata-rata 20 dan warna candle.
/// [rasio] null berarti tidak ada data pembanding.
JenisKondisi kondisiVolume(double? rasio, double open, double close) {
  if (rasio == null) return JenisKondisi.volumeTanpaRasio;
  if (rasio < ambangVolumeTinggi) return JenisKondisi.volumeBiasa;
  if (close > open) return JenisKondisi.volumeTinggiCandleNaik;
  if (close < open) return JenisKondisi.volumeTinggiCandleTurun;
  return JenisKondisi.volumeTinggiTanpaArah;
}

/// Volume disimpan dalam LEMBAR; tampilan mengubahnya ke lot. Rata-rata 20
/// termasuk bar terakhir; satu saja volume kosong di jendela itu membuat
/// rata-rata dan rasio kosong, tidak ditambal.
/// Arah kategori: rasio volume >= 1,5 dan candle naik naik, candle turun turun,
/// selain itu netral (USULAN, bagian 3.10; belum disetujui Ikhsan).
HasilKategori hitungKategoriVolumeAtr(List<PriceBar> bar) {
  const kategori = KategoriTeknikal.volumeAtr;
  final kurang = cekKecukupan(kategori, bar.length);
  if (kurang != null) return kurang;

  const n = 20;
  final jendela = [
    for (final b in bar.sublist(bar.length - n)) b.volume?.toDouble(),
  ];
  double? rata, rasio;
  if (!jendela.contains(null)) {
    final isi = jendela.cast<double>();
    rata = sma(isi, n).last;
    rasio = volumeVsRataRata(isi, n).last;
  }
  final close = bar.last.close!;
  final atr =
      atrWilder(tinggiDari(bar), rendahDari(bar), tutupDari(bar)).last;
  final jenis = kondisiVolume(rasio, bar.last.open!, close);
  final arah = switch (jenis) {
    JenisKondisi.volumeTinggiCandleNaik => ArahKondisi.naik,
    JenisKondisi.volumeTinggiCandleTurun => ArahKondisi.turun,
    _ => ArahKondisi.netral,
  };
  return Cocok(
    kategori,
    arahKategori: arah,
    kondisi: [
      KondisiTerdeteksi(
        jenis: jenis,
        arah: arah,
        ukuran: [
          Ukuran(KunciUkuran.volumeLembar, nilai: bar.last.volume?.toDouble()),
          Ukuran(KunciUkuran.rataVolumeLembar, nilai: rata),
          Ukuran(KunciUkuran.rasioVolume, nilai: rasio),
          Ukuran(KunciUkuran.atr14, nilai: atr),
          Ukuran(
            KunciUkuran.atrPersen,
            nilai: atr == null || close == 0 ? null : atr / close * 100,
          ),
        ],
      ),
    ],
  );
}
