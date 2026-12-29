/// Tabel tab BUY SELL (CM1). Kolom dari `sql/030_catatan_maju.sql` dan
/// `sql/034_titik_siang.sql`. Semua diisi server; aplikasi hanya membaca dan
/// tidak menghitung ulang (CM2). Null tetap null, 0 tetap 0.
library;

import '../../core/buy_sell/indikator_buy_sell.dart' show CekCalon;
import '../../core/buy_sell/tabel_peluang.dart' show SisiTitik;
import '../../core/buy_sell/titik_balik.dart';
import 'json_helper.dart';

SisiTitik _sisi(PembacaJson p) =>
    p.teks('sisi') == 'BUY' ? SisiTitik.buy : SisiTitik.sell;

/// Teks enum yang tidak dikenal menjadi null, bukan galat.
T? _enum<T extends Enum>(Object? v, List<T> semua) {
  for (final e in semua) {
    if (e.name == v) return e;
  }
  return null;
}

NilaiPeluang _nilai(PembacaJson p, {String persen = 'persen'}) {
  final bawah = p.bulatOpsional('bawah');
  final atas = p.bulatOpsional('atas');
  return NilaiPeluang(
    persen: p.bulatOpsional(persen),
    sumber: _enum(p.json['sumber'], SumberPersen.values),
    rentang: bawah == null || atas == null ? null : (bawah, atas),
    gabungan: p.bulatOpsional('gabungan'),
    titikSaham: p.bulatOpsional('titik') ?? 0,
    titikBertahan: p.bulatOpsional('bertahan') ?? 0,
  );
}

/// Kolom `harian`: potensi tiap malam (BS6a).
List<NilaiHarian> _harian(PembacaJson p) => [
  for (final b in p.daftarOpsional('harian') ?? const [])
    if (b is Map)
      () {
        final h = PembacaJson('harian', Map<String, dynamic>.from(b));
        return NilaiHarian(
          umur: h.bulat('umur'),
          tanggal: h.tanggal('tanggal'),
          tutup: h.desimal('tutup'),
          nilai: _nilai(h),
        );
      }(),
];

/// Satu baris `calon_harian` (CM6).
class CalonHarian {
  const CalonHarian({
    required this.kode,
    required this.sisi,
    required this.tanggalTitik,
    required this.tanggal,
    required this.hargaTitik,
    required this.tutup,
    required this.umur,
    required this.titikSaham,
    required this.titikBertahan,
    required this.cek,
    required this.harian,
    this.persenAwal,
    this.gabunganAwal,
    this.persen,
    this.gabungan,
    this.sumber,
    this.rentang,
    this.nilai,
  });

  factory CalonHarian.fromJson(Map<String, dynamic> json) {
    final p = PembacaJson(tabel, json);
    final bawah = p.bulatOpsional('bawah');
    final atas = p.bulatOpsional('atas');
    return CalonHarian(
      kode: p.teks('kode'),
      sisi: _sisi(p),
      tanggalTitik: p.tanggal('tanggal_titik'),
      tanggal: p.tanggal('tanggal'),
      hargaTitik: p.desimal('harga_titik'),
      tutup: p.desimal('tutup'),
      umur: p.bulat('umur'),
      persenAwal: p.bulatOpsional('persen_awal'),
      gabunganAwal: p.bulatOpsional('gabungan_awal'),
      persen: p.bulatOpsional('persen'),
      gabungan: p.bulatOpsional('gabungan'),
      sumber: _enum(json['sumber'], SumberPersen.values),
      rentang: bawah == null || atas == null ? null : (bawah, atas),
      titikSaham: p.bulat('titik_saham'),
      titikBertahan: p.bulat('titik_bertahan'),
      cek: CekCalon(
        stoch: p.boolOpsional('cek_stoch') ?? false,
        candle: p.boolOpsional('cek_candle'),
        macd: p.boolOpsional('cek_macd') ?? false,
      ),
      nilai: p.desimalOpsional('nilai'),
      harian: _harian(p),
    );
  }

  static const String tabel = 'calon_harian';

  static const String kolomSelect =
      'kode, sisi, tanggal_titik, tanggal, harga_titik, tutup, umur, '
      'persen_awal, gabungan_awal, persen, gabungan, sumber, bawah, atas, '
      'titik_saham, titik_bertahan, cek_stoch, cek_candle, cek_macd, nilai, '
      'harian';

  final String kode;
  final SisiTitik sisi;
  final DateTime tanggalTitik;
  final DateTime tanggal;
  final double hargaTitik;
  final double tutup;
  final int umur;
  final int? persenAwal;
  final int? gabunganAwal;
  final int? persen;
  final int? gabungan;
  final SumberPersen? sumber;
  final (int, int)? rentang;
  final int titikSaham;
  final int titikBertahan;
  final CekCalon cek;

  /// Rata-rata nilai transaksi per hari, rupiah.
  final double? nilai;
  final List<NilaiHarian> harian;

  /// Untuk kartu potensi (CM11): angka server apa adanya.
  TitikBalik keTitikBalik() => TitikBalik(
    indeks: 0,
    sisi: sisi,
    umur: umur,
    tanggal: tanggalTitik,
    harga: hargaTitik,
    harian: harian,
    cek: cek,
    sekarang: NilaiPeluang(
      persen: persen,
      sumber: sumber,
      rentang: rentang,
      gabungan: gabungan,
      titikSaham: titikSaham,
      titikBertahan: titikBertahan,
    ),
  );
}

/// Satu baris `titik_siang` (CM32): titik yang bisa menjadi BUY atau SELL
/// baru besok.
class TitikSiang {
  const TitikSiang({
    required this.kode,
    required this.sisi,
    required this.tanggal,
    required this.hargaTitik,
    required this.tutup,
    this.atr,
    this.nilai,
  });

  factory TitikSiang.fromJson(Map<String, dynamic> json) {
    final p = PembacaJson(tabel, json);
    return TitikSiang(
      kode: p.teks('kode'),
      sisi: _sisi(p),
      tanggal: p.tanggal('tanggal'),
      hargaTitik: p.desimal('harga_titik'),
      tutup: p.desimal('tutup'),
      atr: p.desimalOpsional('atr'),
      nilai: p.desimalOpsional('nilai'),
    );
  }

  static const String tabel = 'titik_siang';

  static const String kolomSelect =
      'kode, sisi, tanggal, harga_titik, tutup, atr, nilai';

  final String kode;
  final SisiTitik sisi;
  final DateTime tanggal;
  final double hargaTitik;
  final double tutup;
  final double? atr;
  final double? nilai;
}

/// Satu baris `catatan_maju_malam` (CM4).
class MalamCatatan {
  const MalamCatatan({
    required this.tanggal,
    required this.versi,
    required this.dihitungPada,
    required this.terlambat,
    required this.sahamAktif,
    required this.belumMasuk,
    required this.gagal,
  });

  factory MalamCatatan.fromJson(Map<String, dynamic> json) {
    final p = PembacaJson(tabel, json);
    return MalamCatatan(
      tanggal: p.tanggal('tanggal'),
      versi: p.teks('versi'),
      dihitungPada: p.waktuOpsional('dihitung_pada'),
      terlambat: p.boolOpsional('terlambat') ?? false,
      sahamAktif: p.bulatOpsional('saham_aktif'),
      belumMasuk: [
        for (final k in p.daftarOpsional('belum_masuk') ?? const []) '$k',
      ],
      gagal: [for (final k in p.daftarOpsional('gagal') ?? const []) '$k'],
    );
  }

  static const String tabel = 'catatan_maju_malam';

  static const String kolomSelect =
      'tanggal, versi, dihitung_pada, terlambat, saham_aktif, belum_masuk, '
      'gagal';

  final DateTime tanggal;
  final String versi;
  final DateTime? dihitungPada;
  final bool terlambat;
  final int? sahamAktif;
  final List<String> belumMasuk;
  final List<String> gagal;
}

enum JenisCatatan { titikBalik, terkuat }

enum StatusTitik { calon, pasti, gugur, berhenti }

enum StatusCatatan { menunggu, berjalan, selesai, dihentikan }

enum HasilCatatan { target, batas, tidak }

/// Satu baris `catatan_maju` (CM14 sampai CM23).
class CatatanMaju {
  const CatatanMaju({
    required this.id,
    required this.versi,
    required this.jenis,
    required this.sisi,
    required this.kode,
    required this.tanggalTitik,
    required this.hargaTitik,
    required this.tanggalLahir,
    required this.tutupLahir,
    required this.terlambat,
    required this.harian,
    required this.hari,
    required this.faktorHarga,
    this.sebab,
    this.persenAwal,
    this.gabunganAwal,
    this.rentangAwal,
    this.statusTitik,
    this.tanggalStatus,
    this.status,
    this.hargaAcuan,
    this.minggu1,
    this.minggu2,
    this.minggu3,
    this.hasil,
  });

  factory CatatanMaju.fromJson(Map<String, dynamic> json) {
    final p = PembacaJson(tabel, json);
    final bawah = p.bulatOpsional('bawah_awal');
    final atas = p.bulatOpsional('atas_awal');
    return CatatanMaju(
      id: p.bulat('id'),
      versi: p.teks('versi'),
      jenis: p.teks('jenis') == 'terkuat'
          ? JenisCatatan.terkuat
          : JenisCatatan.titikBalik,
      sisi: _sisi(p),
      kode: p.teks('kode'),
      sebab: p.teksOpsional('sebab'),
      tanggalTitik: p.tanggal('tanggal_titik'),
      hargaTitik: p.desimal('harga_titik'),
      tanggalLahir: p.tanggal('tanggal_lahir'),
      tutupLahir: p.desimal('tutup_lahir'),
      persenAwal: p.bulatOpsional('persen_awal'),
      gabunganAwal: p.bulatOpsional('gabungan_awal'),
      rentangAwal: bawah == null || atas == null ? null : (bawah, atas),
      terlambat: p.boolOpsional('terlambat') ?? false,
      harian: _harian(p),
      statusTitik: _enum(json['status_titik'], StatusTitik.values),
      tanggalStatus: p.tanggalOpsional('tanggal_status'),
      status: _enum(json['status'], StatusCatatan.values),
      faktorHarga: p.desimalOpsional('faktor_harga') ?? 1,
      hargaAcuan: p.desimalOpsional('harga_acuan'),
      hari: p.bulatOpsional('hari') ?? 0,
      minggu1: p.desimalOpsional('minggu1'),
      minggu2: p.desimalOpsional('minggu2'),
      minggu3: p.desimalOpsional('minggu3'),
      hasil: _enum(json['hasil'], HasilCatatan.values),
    );
  }

  static const String tabel = 'catatan_maju';

  static const String kolomSelect =
      'id, versi, jenis, sisi, kode, sebab, tanggal_titik, harga_titik, '
      'tanggal_lahir, tutup_lahir, persen_awal, gabungan_awal, bawah_awal, '
      'atas_awal, terlambat, harian, status_titik, tanggal_status, status, '
      'faktor_harga, harga_acuan, hari, minggu1, minggu2, minggu3, hasil';

  final int id;
  final String versi;
  final JenisCatatan jenis;
  final SisiTitik sisi;
  final String kode;
  final String? sebab;
  final DateTime tanggalTitik;
  final double hargaTitik;
  final DateTime tanggalLahir;
  final double tutupLahir;
  final int? persenAwal;
  final int? gabunganAwal;
  final (int, int)? rentangAwal;
  final bool terlambat;
  final List<NilaiHarian> harian;
  final StatusTitik? statusTitik;
  final DateTime? tanggalStatus;
  final StatusCatatan? status;

  /// CM21. Bukan 1 bila harga lama disesuaikan stock split.
  final double faktorHarga;
  final double? hargaAcuan;
  final int hari;
  final double? minggu1;
  final double? minggu2;
  final double? minggu3;
  final HasilCatatan? hasil;
}

/// Satu baris `v_catatan_maju_ringkas` (CM24). Persen null bila belum 30.
class RingkasCatatan {
  const RingkasCatatan({
    required this.versi,
    required this.jenis,
    required this.sisi,
    required this.tercatat,
    required this.selesai,
    required this.dihentikan,
    this.mulai,
    this.target,
    this.batas,
    this.tidak,
    this.median,
    this.bandingTarget,
    this.bandingBatas,
    this.bandingTidak,
    this.bandingMedian,
  });

  factory RingkasCatatan.fromJson(Map<String, dynamic> json) {
    final p = PembacaJson(tabel, json);
    return RingkasCatatan(
      versi: p.teks('versi'),
      jenis: p.teks('jenis') == 'terkuat'
          ? JenisCatatan.terkuat
          : JenisCatatan.titikBalik,
      sisi: _sisi(p),
      tercatat: p.bulat('tercatat'),
      selesai: p.bulat('selesai'),
      dihentikan: p.bulatOpsional('dihentikan') ?? 0,
      mulai: p.tanggalOpsional('mulai'),
      target: p.desimalOpsional('target'),
      batas: p.desimalOpsional('batas'),
      tidak: p.desimalOpsional('tidak'),
      median: p.desimalOpsional('median'),
      bandingTarget: p.desimalOpsional('banding_target'),
      bandingBatas: p.desimalOpsional('banding_batas'),
      bandingTidak: p.desimalOpsional('banding_tidak'),
      bandingMedian: p.desimalOpsional('banding_median'),
    );
  }

  static const String tabel = 'v_catatan_maju_ringkas';

  static const String kolomSelect =
      'versi, jenis, sisi, tercatat, selesai, dihentikan, mulai, target, '
      'batas, tidak, median, banding_target, banding_batas, banding_tidak, '
      'banding_median';

  final String versi;
  final JenisCatatan jenis;
  final SisiTitik sisi;
  final int tercatat;
  final int selesai;
  final int dihentikan;
  final DateTime? mulai;
  final double? target;
  final double? batas;
  final double? tidak;
  final double? median;
  final double? bandingTarget;
  final double? bandingBatas;
  final double? bandingTidak;
  final double? bandingMedian;
}

/// Satu baris `v_catatan_maju_ketepatan` (CM25).
class KetepatanCatatan {
  const KetepatanCatatan({
    required this.versi,
    required this.angka,
    required this.kelompok,
    required this.jumlah,
    this.ditulis,
    this.nyata,
  });

  factory KetepatanCatatan.fromJson(Map<String, dynamic> json) {
    final p = PembacaJson(tabel, json);
    return KetepatanCatatan(
      versi: p.teks('versi'),
      angka: p.teks('angka'),
      kelompok: p.bulat('kelompok'),
      jumlah: p.bulat('jumlah'),
      ditulis: p.desimalOpsional('ditulis'),
      nyata: p.desimalOpsional('nyata'),
    );
  }

  static const String tabel = 'v_catatan_maju_ketepatan';

  static const String kolomSelect =
      'versi, angka, kelompok, jumlah, ditulis, nyata';

  final String versi;

  /// `saham` atau `gabungan`.
  final String angka;

  /// 1 sampai 4.
  final int kelompok;
  final int jumlah;
  final double? ditulis;
  final double? nyata;
}

/// CM26. Saringan tabel Catatan maju, dikerjakan di kueri.
typedef SaringanCatatan = ({
  LingkupDaftar lingkup,
  JenisCatatan? jenis,
  SisiTitik? sisi,
  StatusSaring status,
});

/// CM7.
enum LingkupDaftar { watchlist, semua, broker }

enum StatusSaring { semua, berjalan, selesai }
