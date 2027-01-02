import 'dart:math' as math;
import 'dart:ui' show Size;

import '../../../core/chart/garis_jenuh.dart';
import '../../../core/chart/peta_koordinat.dart';
import '../../../core/chart/rentang_chart.dart';
import '../../../core/chart/tata_letak_chart.dart';
import '../../../core/indikator/gap_harga.dart';
import '../../../core/indikator/sr_fibo.dart';
import '../../../core/pemindai/jenuh_bawah.dart' show KondisiJenuh;
import 'data_chart.dart';

export '../../../core/indikator/sr_fibo.dart' show maksLevelSrChart;

/// Lebar kolom label harga di kanan plot (artboard: 64 px).
const double lebarSumbuHarga = 64;

/// Jumlah garis grid harga.
const int barisGridHarga = 6;

/// Banyak gap per sisi harga yang digambar di chart (USULAN v3b: lebih longgar
/// daripada prompt, yang hanya memakai 3 di bawah dan 2 di atas).
const int maksGapDibawahChart = 5;

/// Lihat [maksGapDibawahChart]; sisi atas harga.
const int maksGapDiatasChart = 3;

/// JB14. Jarak pusat label support dari pusat label harga terakhir.
const double _jarakTagJenuh = 15;

/// Potongan garis support yang tampil di jendela.
typedef GarisJenuhTampil = ({double x1, double x2, double y});

/// Penanda kondisi di hari mulainya; [x] dan [y] = pusat simbol.
typedef TandaJenuhTampil = ({double x, double y, KondisiJenuh kondisi});

/// Label harga support di sumbu kanan: [y] = pusat kotak, [yGaris] = tinggi
/// garisnya.
typedef TagJenuhTampil = ({double y, double yGaris, double harga});

/// S/R satu jendela chart: [jumlah] bar mulai [awal]. Acuan = close bar
/// terakhir jendela. Dipakai gambar dan data chat (CH8), jadi aturannya satu.
HasilSr srJendelaChart(
  DataChart data, {
  required int awal,
  required int jumlah,
}) {
  // Hari ini tidak ikut: S/R dari harga penutupan.
  final akhir = math.min(awal + jumlah, data.jumlahTutup);
  final bar = data.bar.sublist(awal, math.max(awal, akhir));
  return hitungSupportResist(
    [for (final b in bar) b.high!],
    [for (final b in bar) b.low!],
    bar.isEmpty ? null : bar.last.close,
    riwayat: bar.length,
    maksLevel: maksLevelSrChart,
    sertakanRentang: true,
  );
}

/// Satu jendela chart yang siap digambar: data, potongan bar, tata letak, dan
/// semua objek peta koordinat. Painter DAN hit-test hover memakai objek ini
/// yang sama, jadi gambar dan penunjuk tidak pernah berbeda.
///
/// Nilai tak berubah. Dua scene yang sama (data identik, jendela, konfigurasi,
/// ukuran) dianggap sama, jadi painter tidak menggambar ulang tanpa sebab.
class SceneChart {
  SceneChart._({
    required this.data,
    required this.awal,
    required this.jumlah,
    required this.konfig,
    required this.ukuran,
    required this.lebarPlot,
    required this.tata,
    required this.petaX,
    required this.petaHarga,
    required this.petaRsi,
    required this.petaMacd,
    required this.maksVolume,
    required this.sr,
    required this.fibo,
    required this.gap,
    required this.jenuh,
  });

  /// Membuat scene untuk [data] pada [rentang] dan [ukuran] kanvas.
  factory SceneChart.buat({
    required DataChart data,
    required RentangChart rentang,
    required KonfigChart konfig,
    required Size ukuran,
    int? jumlahBar,
    int geser = 0,
    List<double> ikutRentang = const [],
    // JB14. Hanya chart Detail yang mengisinya; support tidak ikut menentukan
    // rentang sumbu.
    JenuhChart? jenuh,
  }) {
    // [jumlahBar] (zoom Detail, N3) menggantikan [rentang] bila diisi. [geser]
    // (chart HP) = banyak bar terbaru yang disembunyikan di kanan, hanya
    // berlaku bersama [jumlahBar].
    final akhirJendela = math.max<int>(
      0,
      data.jumlah - math.max<int>(0, geser),
    );
    final j = jumlahBar == null
        ? rentang.jendela(data.jumlah)
        : (
            awal: math.max(0, akhirJendela - jumlahBar),
            jumlah: math.min(jumlahBar, akhirJendela),
          );
    final lebarPlot = math.max(0.0, ukuran.width - lebarSumbuHarga);
    final tata = TataLetakChart.hitung(
      tinggi: ukuran.height,
      volume: konfig.volume,
      rsi: konfig.rsi,
      macd: konfig.macd,
    );
    final petaX = PetaX(lebar: lebarPlot, jumlah: j.jumlah);

    // Rentang harga: high dan low, ditambah garis yang ikut digambar supaya
    // tidak terpotong.
    var tinggi = double.negativeInfinity;
    var rendah = double.infinity;
    var maksVolume = 0;
    var maksMacd = 0.0;
    void lihat(List<double?> deret, int i) {
      final v = deret[i];
      if (v == null) return;
      if (v > tinggi) tinggi = v;
      if (v < rendah) rendah = v;
    }

    for (var i = j.awal; i < j.awal + j.jumlah; i++) {
      final b = data.bar[i];
      if (b.high! > tinggi) tinggi = b.high!;
      if (b.low! < rendah) rendah = b.low!;
      if (konfig.ma20) lihat(data.ma20, i);
      if (konfig.ma50) lihat(data.ma50, i);
      if (konfig.bollinger) {
        lihat(data.bollingerAtas, i);
        lihat(data.bollingerBawah, i);
      }
      final v = b.volume;
      if (v != null && v > maksVolume) maksVolume = v;
      for (final deret in [
        data.macdGaris,
        data.macdSinyal,
        data.macdHistogram,
      ]) {
        final n = deret[i];
        if (n != null && n.abs() > maksMacd) maksMacd = n.abs();
      }
    }
    if (j.jumlah == 0) {
      tinggi = 1;
      rendah = 0;
    } else {
      // Garis tambahan (level swing di HP) yang harus ikut terlihat.
      for (final v in ikutRentang) {
        if (v > tinggi) tinggi = v;
        if (v < rendah) rendah = v;
      }
    }

    final petaHarga = PetaHarga.dengan(
      atas: tata.harga.atas,
      tinggi: tata.harga.tinggi,
      tertinggi: tinggi,
      terendah: rendah,
    );
    // S/R dan Fibo dihitung dari jendela yang terlihat (USULAN, 23 Nov 2026:
    // S/R mengikuti zoom seperti Fibo). Acuan = close bar terakhir jendela.
    HasilSr? sr;
    HasilFibo? fibo;
    if (j.jumlah > 0 && (konfig.sr || konfig.fibo)) {
      final tinggiBar = [for (final b in data.bar) b.high!];
      final rendahBar = [for (final b in data.bar) b.low!];
      if (konfig.sr) {
        sr = srJendelaChart(data, awal: j.awal, jumlah: j.jumlah);
      }
      final akhirFibo = math.min(j.awal + j.jumlah, data.jumlahTutup);
      if (konfig.fibo && akhirFibo > j.awal) {
        fibo = hitungFibo(
          tinggiBar.sublist(j.awal, akhirFibo),
          rendahBar.sublist(j.awal, akhirFibo),
          riwayat: akhirFibo - j.awal,
        );
      }
    }
    // Gap yang belum tertutup SAMPAI bar terakhir jendela. Bila jendela
    // berhenti sebelum bar terakhir data (geser), gap dihitung ulang dari bar
    // sampai ujung jendela supaya tidak memakai masa depan.
    List<GapHarga>? gap;
    if (j.jumlah > 0 && konfig.gap) {
      final akhir = math.min(j.awal + j.jumlah, data.jumlahTutup);
      final semua = akhir == data.jumlahTutup
          ? data.gap
          : cariGapHarga(
              tanggal: [for (final b in data.bar.take(akhir)) b.tradeDate],
              buka: [for (final b in data.bar.take(akhir)) b.open!],
              tinggi: [for (final b in data.bar.take(akhir)) b.high!],
              rendah: [for (final b in data.bar.take(akhir)) b.low!],
              tutup: [for (final b in data.bar.take(akhir)) b.close!],
            );
      final pilihan = pilihGapTerdekat(
        semua,
        data.bar[akhir - 1].close!,
        maksDibawah: maksGapDibawahChart,
        maksDiatas: maksGapDiatasChart,
      );
      gap = [...pilihan.dibawah, ...pilihan.diatas];
    }
    final areaRsi = tata.rsi;
    final areaMacd = tata.macd;
    return SceneChart._(
      data: data,
      awal: j.awal,
      jumlah: j.jumlah,
      konfig: konfig,
      ukuran: ukuran,
      lebarPlot: lebarPlot,
      tata: tata,
      petaX: petaX,
      petaHarga: petaHarga,
      petaRsi: areaRsi == null
          ? null
          : PetaHarga(
              atas: areaRsi.atas,
              tinggi: areaRsi.tinggi,
              tertinggi: 100,
              terendah: 0,
            ),
      petaMacd: areaMacd == null
          ? null
          : PetaSimetris(
              atas: areaMacd.atas,
              tinggi: areaMacd.tinggi,
              maksMutlak: maksMacd,
            ),
      maksVolume: maksVolume,
      sr: sr,
      fibo: fibo,
      gap: gap,
      jenuh: jenuh,
    );
  }

  /// Seluruh data (semua bar dan indikator).
  final DataChart data;

  /// Indeks bar pertama jendela di [data].
  final int awal;

  /// Jumlah bar di jendela.
  final int jumlah;

  /// Indikator yang menyala.
  final KonfigChart konfig;

  /// Ukuran kanvas.
  final Size ukuran;

  /// Lebar plot tanpa kolom label harga.
  final double lebarPlot;

  /// Pembagian tinggi area.
  final TataLetakChart tata;

  /// Indeks bar (relatif jendela) ke x.
  final PetaX petaX;

  /// Harga ke y di area harga.
  final PetaHarga petaHarga;

  /// RSI (0 sampai 100) ke y; null bila RSI mati.
  final PetaHarga? petaRsi;

  /// MACD ke y; null bila MACD mati.
  final PetaSimetris? petaMacd;

  /// Volume terbesar di jendela, dalam lembar. Nol bila tidak ada.
  final int maksVolume;

  /// Support dan resist pivot (riwayat penuh); null bila S/R mati.
  final HasilSr? sr;

  /// Fibonacci atas jendela terlihat; indeks bar RELATIF jendela. Null bila
  /// mati atau tidak ada gerakan.
  final HasilFibo? fibo;

  /// Gap terdekat yang belum tertutup (indeks di [data], bukan relatif
  /// jendela); null bila tombol Gap mati.
  final List<GapHarga>? gap;

  /// JB14. Garis support dan penanda jenuh bawah; null = tidak ditampilkan.
  final JenuhChart? jenuh;

  /// Kolom hari ini di jendela (indeks jendela), null bila tidak ada.
  int? get kolomHariIni =>
      data.adaHariIni && jumlah > 0 && awal + jumlah == data.jumlah
      ? jumlah - 1
      : null;

  /// Indeks di [data] untuk indeks jendela [i].
  int global(int i) => awal + i;

  bool _dalamSumbu(double harga) =>
      harga >= petaHarga.terendah && harga <= petaHarga.tertinggi;

  /// Pusat kotak label harga terakhir jendela ([jumlah] harus > 0).
  double get yTagHargaTerakhir {
    final a = tata.harga;
    return petaHarga
        .y(data.bar[awal + jumlah - 1].close!)
        .clamp(a.atas + 8, a.bawah - 8);
  }

  /// JB14. Potongan garis support yang tampil. Support di luar rentang sumbu
  /// tidak digambar.
  List<GarisJenuhTampil> get garisJenuh {
    final akhir = awal + jumlah - 1;
    return [
      for (final g in jenuh?.garis ?? const <GarisSupportJenuh>[])
        if (g.akhir >= awal && g.awal <= akhir && _dalamSumbu(g.support))
          (
            x1: (math.max(g.awal, awal) - awal) * petaX.slot,
            x2: (math.min(g.akhir, akhir) - awal + 1) * petaX.slot,
            y: petaHarga.y(g.support),
          ),
    ];
  }

  /// JB14. Penanda di jendela: Berbalik di atas candle, Pantau dan Batal di
  /// bawah candle dan garis support.
  List<TandaJenuhTampil> get tandaJenuh {
    final a = tata.harga;
    double y(TandaJenuhBar t) {
      final b = data.bar[t.indeks];
      if (t.kondisi == KondisiJenuh.berbalik) {
        return math.max(a.atas + 8, petaHarga.y(b.high!) - 12);
      }
      var dasar = petaHarga.y(b.low!);
      final s = t.support;
      if (s != null && _dalamSumbu(s)) dasar = math.max(dasar, petaHarga.y(s));
      return math.min(a.bawah - 8, dasar + 12);
    }

    return [
      for (final t in jenuh?.tanda ?? const <TandaJenuhBar>[])
        if (t.indeks >= awal && t.indeks < awal + jumlah)
          (x: petaX.xTengah(t.indeks - awal), y: y(t), kondisi: t.kondisi),
    ];
  }

  /// JB14. Label harga garis yang masih berlaku, digeser supaya tidak menimpa
  /// label harga terakhir. Null bila garisnya tidak ada di jendela atau di
  /// luar rentang sumbu.
  TagJenuhTampil? get tagJenuh {
    final semua = jenuh?.garis;
    if (semua == null || semua.isEmpty || jumlah == 0) return null;
    final g = semua.last;
    if (!g.berlaku || awal + jumlah != data.jumlah) return null;
    if (!_dalamSumbu(g.support)) return null;
    final a = tata.harga;
    final atas = a.atas + 7;
    final bawah = a.bawah - 7;
    final yGaris = petaHarga.y(g.support);
    var y = yGaris.clamp(atas, bawah);
    final tutup = yTagHargaTerakhir;
    if ((y - tutup).abs() < _jarakTagJenuh) {
      final keBawah = tutup + _jarakTagJenuh;
      final keAtas = tutup - _jarakTagJenuh;
      // Sisi garisnya dulu; bila keluar area, sisi sebaliknya.
      y = (yGaris >= tutup && keBawah <= bawah) || keAtas < atas
          ? keBawah
          : keAtas;
    }
    return (y: y, yGaris: yGaris, harga: g.support);
  }

  /// Koordinat y batang volume [lembar] di area volume (dasar di bawah).
  double yVolume(int lembar) {
    final a = tata.volume!;
    if (maksVolume <= 0) return a.bawah;
    return a.bawah - (lembar / maksVolume).clamp(0.0, 1.0) * a.tinggi;
  }

  @override
  bool operator ==(Object other) =>
      other is SceneChart &&
      identical(other.data, data) &&
      other.awal == awal &&
      other.jumlah == jumlah &&
      other.konfig == konfig &&
      other.ukuran == ukuran &&
      identical(other.jenuh, jenuh) &&
      other.petaHarga.tertinggi == petaHarga.tertinggi &&
      other.petaHarga.terendah == petaHarga.terendah;

  @override
  int get hashCode =>
      Object.hash(identityHashCode(data), awal, jumlah, konfig, ukuran);
}
