/// Model hasil sub tab "Teknikal saham" (bagian 2 dan 4 spesifikasi
/// `docs/teknikal-per-saham/implementasi-teknikal-per-saham-2026-12-01.md`).
/// Dart murni: tanpa Flutter, tanpa klien Supabase.
///
/// Model hanya menyimpan KUNCI dan angka mentah. Judul, label, dan kalimat
/// dibuat di lapisan teks terpisah (ts05). Enum kunci bertambah di ts02
/// sampai ts04.
library;

import '../../../core/status/freshness_status.dart';
import '../../../data/models/price_bar.dart';

/// Arah satu kondisi atau kategori (▲ ▼ ◆).
enum ArahKondisi { naik, turun, netral }

/// Keyakinan pola dari jumlah syarat (PUTUSAN D3). [rendah] tidak pernah
/// sampai ke tampilan.
enum KeyakinanPola { tinggi, sedang, rendah }

/// Sembilan kategori, urut tampil seperti artboard 7l.
enum KategoriTeknikal {
  bentukHarga,
  stochRsi,
  macd,
  candlestick,
  ma,
  bollinger,
  srPivot,
  fibo,
  volumeAtr,
}

/// Kunci jenis kondisi yang terdeteksi.
enum JenisKondisi {
  // Stoch RSI
  stochKDiAtasD,
  stochKDiBawahD,
  stochKSamaD,
  stochZonaAtas,
  stochZonaTengah,
  stochZonaBawah,
  // MACD
  macdDiAtasSinyal,
  macdDiBawahSinyal,
  macdSamaSinyal,
  histogramMembesar,
  histogramMengecil,
  macdDiAtasNol,
  macdDiBawahNol,
  macdTepatNol,
  // MA20 dan MA50
  diAtasKeduaMa,
  diBawahKeduaMa,
  diAntaraMa,
  ma20DiAtasMa50,
  ma20DiBawahMa50,
  ma20SamaMa50,
  // Bollinger
  bbDiAtasPitaAtas,
  bbDekatPitaAtas,
  bbDekatTengah,
  bbDekatPitaBawah,
  bbDiBawahPitaBawah,
  // S/R
  srDiAntara,
  srDiAtasSemuaLevel,
  srDiBawahSemuaLevel,
  // Fibonacci
  fiboAntaraLevel,
  fiboLewatUjung,
  fiboLewatAwal,
  // Volume dan ATR
  volumeTinggiCandleNaik,
  volumeTinggiCandleTurun,
  volumeTinggiTanpaArah,
  volumeBiasa,
  volumeTanpaRasio,
  // Candlestick
  doji,
  spinningTop,
  marubozu,
  hammer,
  hangingMan,
  invertedHammer,
  shootingStar,
  bullishEngulfing,
  bearishEngulfing,
  harami,
  morningStar,
  eveningStar,
  threeWhiteSoldiers,
  threeBlackCrows,
  // Bentuk harga (tahap 2)
  uptrend,
  downtrend,
  pullback,
  breakout,
  gap,
  doubleTop,
  doubleBottom,
  tripleTop,
  tripleBottom,
}

/// Kunci syarat sebuah pola.
enum KunciSyarat {
  // Bentuk harga
  puncakNaik,
  lembahNaik,
  diAtasMa50,
  ma20DiAtasMa50,
  puncakTurun,
  lembahTurun,
  diBawahMa50,
  ma20DiBawahMa50,
  strukturNaikSebelumnya,
  turunDariPuncakAtr,
  diAtasLembahTerakhir,
  menembusLevel,
  masihDiAtasLevel,
  volumeTembusTinggi,
  jarakDiAtasLevel,
  celahAda,
  celahBesar,
  celahBelumTertutup,
  titikSejajar,
  lembahAntaraDalam,
  puncakAntaraTinggi,
  jarakTitikCukup,
  tutupDiBawahPuncakTerendah,
  tutupDiAtasDasarTertinggi,
  // Candlestick
  bodySangatKecil,
  bodyKecil,
  bayanganAtasSepanjangBody,
  bayanganBawahSepanjangBody,
  bodyHampirPenuh,
  turunSebelumPola,
  naikSebelumPola,
  bayanganBawahPanjang,
  bayanganAtasPanjang,
  bayanganAtasPendek,
  bayanganBawahPendek,
  bodyTidakTerlaluKecil,
  warnaBerbalikNaik,
  warnaBerbalikTurun,
  bodyMenelan,
  bodyLebihBesar,
  bodyDiDalam,
  bodyLebihKecil,
  bodySebelumnyaBesar,
  barPertamaTurunBesar,
  barPertamaNaikBesar,
  barTengahKecil,
  barTengahDiBawah,
  barTengahDiAtas,
  barAkhirNaikMelewatiTengah,
  barAkhirTurunMelewatiTengah,
  tigaBarNaik,
  tigaBarTurun,
  tutupMakinTinggi,
  tutupMakinRendah,
  bukaDiDalamBodySebelumnya,
  bodyBesar,
  bayanganUjungPendek,
}

/// Kunci baris label-nilai di kartu.
enum KunciUkuran {
  akhirPola,
  persenK,
  persenD,
  persilangan,
  macd,
  sinyal,
  histogram,
  close,
  ma20,
  ma50,
  jarakMa20Persen,
  persenB,
  pitaAtas,
  pitaTengah,
  pitaBawah,
  jarakTengahPersen,
  lebarPitaPersen,
  resist,
  jarakResistPersen,
  sentuhanResist,
  support,
  jarakSupportPersen,
  sentuhanSupport,
  ayunanAwal,
  ayunanAkhir,
  retracementPersen,
  levelTerdekat,
  levelTerdekatPersen,
  jarakLevelPersen,
  batasBawahPersen,
  batasAtasPersen,
  volumeLembar,
  rataVolumeLembar,
  rasioVolume,
  atr14,
  atrPersen,
  // Bentuk harga
  puncakTerakhir,
  puncakSebelumnya,
  lembahTerakhir,
  lembahSebelumnya,
  turunDariPuncakAtr,
  levelTembus,
  jarakDiAtasLevelPersen,
  besarCelahPersen,
  selisihTitikPersen,
  kedalamanAntaraPersen,
}

/// Satu syarat pola. [inti] berarti wajib: pola tidak bermakna tanpanya.
class Syarat {
  const Syarat(this.kunci, {required this.terpenuhi, this.inti = false});

  final KunciSyarat kunci;
  final bool terpenuhi;
  final bool inti;

  @override
  bool operator ==(Object other) =>
      other is Syarat &&
      other.kunci == kunci &&
      other.terpenuhi == terpenuhi &&
      other.inti == inti;

  @override
  int get hashCode => Object.hash(kunci, terpenuhi, inti);

  @override
  String toString() => 'Syarat(${kunci.name}, $terpenuhi, inti: $inti)';
}

/// Satu baris label-nilai. Semua nilai mentah; null berarti tidak ada data
/// dan ditulis "-" (aturan d), bukan 0.
class Ukuran {
  const Ukuran(
    this.kunci, {
    this.nilai,
    this.tanggal,
    this.barLalu,
    this.arah,
  });

  final KunciUkuran kunci;
  final double? nilai;
  final DateTime? tanggal;

  /// Berapa bar sebelum bar terakhir kejadiannya (0 = bar terakhir).
  final int? barLalu;
  final ArahKondisi? arah;

  @override
  bool operator ==(Object other) =>
      other is Ukuran &&
      other.kunci == kunci &&
      other.nilai == nilai &&
      other.tanggal == tanggal &&
      other.barLalu == barLalu &&
      other.arah == arah;

  @override
  int get hashCode => Object.hash(kunci, nilai, tanggal, barLalu, arah);

  @override
  String toString() =>
      'Ukuran(${kunci.name}, $nilai, $tanggal, $barLalu, ${arah?.name})';
}

/// Titik pada chart: indeks bar (di [HasilTeknikalSaham.bar]) dan harga.
class TitikOverlay {
  const TitikOverlay(this.i, this.harga);

  final int i;
  final double harga;

  @override
  bool operator ==(Object other) =>
      other is TitikOverlay && other.i == i && other.harga == harga;

  @override
  int get hashCode => Object.hash(i, harga);

  @override
  String toString() => 'TitikOverlay($i, $harga)';
}

/// Rentang bar [i0] sampai [i1] yang dilingkupi kotak.
class RentangOverlay {
  const RentangOverlay(this.i0, this.i1);

  final int i0;
  final int i1;

  @override
  bool operator ==(Object other) =>
      other is RentangOverlay && other.i0 == i0 && other.i1 == i1;

  @override
  int get hashCode => Object.hash(i0, i1);

  @override
  String toString() => 'RentangOverlay($i0, $i1)';
}

/// Apa yang digambar di chart untuk satu kondisi.
class OverlayKartu {
  const OverlayKartu({
    this.level = const [],
    this.garis = const [],
    this.lingkaran = const [],
    this.kotak = const [],
  });

  /// Garis datar pada harga ini.
  final List<double> level;

  /// Garis miring, tiap pasang dari titik awal ke titik akhir.
  final List<(TitikOverlay, TitikOverlay)> garis;
  final List<TitikOverlay> lingkaran;
  final List<RentangOverlay> kotak;

  @override
  bool operator ==(Object other) =>
      other is OverlayKartu &&
      _sama(other.level, level) &&
      _sama(other.garis, garis) &&
      _sama(other.lingkaran, lingkaran) &&
      _sama(other.kotak, kotak);

  @override
  int get hashCode => Object.hash(
        Object.hashAll(level),
        Object.hashAll(garis),
        Object.hashAll(lingkaran),
        Object.hashAll(kotak),
      );
}

/// Satu kondisi yang cocok dengan harga saham.
class KondisiTerdeteksi {
  const KondisiTerdeteksi({
    required this.jenis,
    required this.arah,
    this.slug,
    this.keyakinan,
    this.indeksAkhir,
    this.syarat = const [],
    this.ukuran = const [],
    this.overlay = const OverlayKartu(),
  });

  final JenisKondisi jenis;
  final ArahKondisi arah;

  /// Id kartu edukasi (mis. "uptrend"); null bila tidak ada padanan.
  final String? slug;

  /// Null untuk kondisi yang bukan pola.
  final KeyakinanPola? keyakinan;

  /// Indeks bar tempat kejadiannya berakhir; null bila berupa keadaan bar
  /// terakhir.
  final int? indeksAkhir;
  final List<Syarat> syarat;
  final List<Ukuran> ukuran;
  final OverlayKartu overlay;

  @override
  bool operator ==(Object other) =>
      other is KondisiTerdeteksi &&
      other.jenis == jenis &&
      other.arah == arah &&
      other.slug == slug &&
      other.keyakinan == keyakinan &&
      other.indeksAkhir == indeksAkhir &&
      _sama(other.syarat, syarat) &&
      _sama(other.ukuran, ukuran) &&
      other.overlay == overlay;

  @override
  int get hashCode => Object.hash(
        jenis,
        arah,
        slug,
        keyakinan,
        indeksAkhir,
        Object.hashAll(syarat),
        Object.hashAll(ukuran),
        overlay,
      );

  @override
  String toString() =>
      'KondisiTerdeteksi(${jenis.name}, ${arah.name}, ${keyakinan?.name})';
}

/// Hasil satu kategori.
sealed class HasilKategori {
  const HasilKategori(this.kategori);

  final KategoriTeknikal kategori;
}

/// Ada 1 sampai 3 kondisi yang cocok.
class Cocok extends HasilKategori {
  /// Melempar [ArgumentError] bila [kondisi] kosong, lebih dari 3, atau
  /// memuat keyakinan rendah (PUTUSAN 1 Des 2026).
  Cocok(
    super.kategori, {
    required List<KondisiTerdeteksi> kondisi,
    required this.arahKategori,
  }) : kondisi = List.unmodifiable(kondisi) {
    if (kondisi.isEmpty || kondisi.length > 3) {
      throw ArgumentError.value(kondisi.length, 'kondisi', 'harus 1 sampai 3');
    }
    if (kondisi.any((k) => k.keyakinan == KeyakinanPola.rendah)) {
      throw ArgumentError('keyakinan rendah tidak boleh ditampilkan');
    }
  }

  /// Kondisi utama ada di indeks 0.
  final List<KondisiTerdeteksi> kondisi;
  final ArahKondisi arahKategori;

  @override
  bool operator ==(Object other) =>
      other is Cocok &&
      other.kategori == kategori &&
      other.arahKategori == arahKategori &&
      _sama(other.kondisi, kondisi);

  @override
  int get hashCode =>
      Object.hash(kategori, arahKategori, Object.hashAll(kondisi));

  @override
  String toString() => 'Cocok(${kategori.name}, ${arahKategori.name}, $kondisi)';
}

/// Data cukup, tidak ada yang cocok.
class TidakAda extends HasilKategori {
  const TidakAda(super.kategori);

  @override
  bool operator ==(Object other) =>
      other is TidakAda && other.kategori == kategori;

  @override
  int get hashCode => Object.hash(TidakAda, kategori);

  @override
  String toString() => 'TidakAda(${kategori.name})';
}

/// Riwayat belum cukup. Tidak memuat angka tebakan.
class DataKurang extends HasilKategori {
  const DataKurang(super.kategori, {required this.butuh, required this.punya});

  final int butuh;
  final int punya;

  @override
  bool operator ==(Object other) =>
      other is DataKurang &&
      other.kategori == kategori &&
      other.butuh == butuh &&
      other.punya == punya;

  @override
  int get hashCode => Object.hash(kategori, butuh, punya);

  @override
  String toString() => 'DataKurang(${kategori.name}, $punya dari $butuh)';
}

/// Perhitungan kategori ini gagal. [pesan] rincian teknis, bukan teks kartu.
class Galat extends HasilKategori {
  const Galat(super.kategori, {required this.pesan});

  final String pesan;

  @override
  bool operator ==(Object other) =>
      other is Galat && other.kategori == kategori && other.pesan == pesan;

  @override
  int get hashCode => Object.hash(kategori, pesan);

  @override
  String toString() => 'Galat(${kategori.name}, $pesan)';
}

/// Hitungan arah tanpa bobot dan tanpa skor (PUTUSAN D1).
class Ringkasan {
  const Ringkasan({
    required this.naik,
    required this.turun,
    required this.netral,
    required this.dataKurang,
    required this.tidakAda,
  });

  /// [TidakAda] punya hitungan sendiri, bukan netral (PUTUSAN 7 Des 2026,
  /// bagian 4.1). [Galat] dihitung data kurang.
  factory Ringkasan.dari(Iterable<HasilKategori> hasil) {
    var naik = 0, turun = 0, netral = 0, kurang = 0, tidakAda = 0;
    for (final h in hasil) {
      switch (h) {
        case Cocok(arahKategori: ArahKondisi.naik):
          naik++;
        case Cocok(arahKategori: ArahKondisi.turun):
          turun++;
        case Cocok(arahKategori: ArahKondisi.netral):
          netral++;
        case TidakAda():
          tidakAda++;
        case DataKurang():
        case Galat():
          kurang++;
      }
    }
    return Ringkasan(
      naik: naik,
      turun: turun,
      netral: netral,
      dataKurang: kurang,
      tidakAda: tidakAda,
    );
  }

  final int naik;
  final int turun;
  final int netral;
  final int dataKurang;

  /// Kategori yang datanya cukup tetapi tidak ada tanda yang cocok.
  final int tidakAda;

  int get total => naik + turun + netral + dataKurang + tidakAda;

  @override
  bool operator ==(Object other) =>
      other is Ringkasan &&
      other.naik == naik &&
      other.turun == turun &&
      other.netral == netral &&
      other.dataKurang == dataKurang &&
      other.tidakAda == tidakAda;

  @override
  int get hashCode =>
      Object.hash(naik, turun, netral, dataKurang, tidakAda);

  @override
  String toString() =>
      'Ringkasan(naik $naik, turun $turun, netral $netral, '
      'kurang $dataKurang, tidak ada $tidakAda)';
}

/// Hasil seluruh kategori satu saham.
class HasilTeknikalSaham {
  /// Melempar [ArgumentError] bila [hasil] tidak memuat tepat sembilan
  /// kategori atau kuncinya tidak sesuai isinya.
  HasilTeknikalSaham({
    required this.kode,
    required this.tanggalBarTerakhir,
    required this.status,
    required Map<KategoriTeknikal, HasilKategori> hasil,
    required List<PriceBar> bar,
  })  : hasil = Map.unmodifiable({
          for (final k in KategoriTeknikal.values)
            if (hasil[k] != null) k: hasil[k]!,
        }),
        bar = List.unmodifiable(bar) {
    if (this.hasil.length != KategoriTeknikal.values.length) {
      throw ArgumentError('hasil harus memuat sembilan kategori');
    }
    if (this.hasil.entries.any((e) => e.value.kategori != e.key)) {
      throw ArgumentError('kunci hasil tidak sesuai kategorinya');
    }
  }

  final String kode;

  /// Null bila tidak ada bar sama sekali.
  final DateTime? tanggalBarTerakhir;
  final FreshnessStatus status;

  /// Urut sesuai [KategoriTeknikal].
  final Map<KategoriTeknikal, HasilKategori> hasil;

  /// Bar yang dipakai (terlama dulu), untuk chart.
  final List<PriceBar> bar;

  Ringkasan get ringkasan => Ringkasan.dari(hasil.values);

  /// Daftar "Kondisi yang aktif sekarang" (bagian 4.2): hanya yang [Cocok].
  List<Cocok> get aktif => hasil.values.whereType<Cocok>().toList();

  /// Bar dibandingkan menurut identitas objeknya.
  @override
  bool operator ==(Object other) =>
      other is HasilTeknikalSaham &&
      other.kode == kode &&
      other.tanggalBarTerakhir == tanggalBarTerakhir &&
      other.status == status &&
      _sama(other.hasil.values.toList(), hasil.values.toList()) &&
      _sama(other.bar, bar);

  @override
  int get hashCode => Object.hash(
        kode,
        tanggalBarTerakhir,
        status,
        Object.hashAll(hasil.values),
        Object.hashAll(bar),
      );
}

bool _sama<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
