/// Kondisi "Jenuh bawah" (JB1 sampai JB9). Murni Dart.
///
/// Rumus dan urutannya sama dengan `025_kondisi_jenuh_harian.sql`; keduanya
/// diuji dengan contoh yang sama (JB9). Mengubah satu ambang berarti mengubah
/// keduanya dan membuat ulang contohnya.
///
/// Ini kondisi, bukan sinyal beli. Semua ambang di bawah adalah USULAN yang
/// belum terbukti.
library;

import 'dart:math' as math;

import '../../data/models/price_bar.dart';
import '../indikator/indikator.dart';

/// JB1. Bar terbaru yang dipakai, sama dengan server.
const int barDipakaiJenuh = 1300;

/// JB2. Bar terkecil supaya kondisi bisa dihitung. USULAN.
const int minimalBarJenuh = 286;

/// JB6. Indeks bar pertama yang masuk urutan (bar ke-261). USULAN.
const int indeksAwalUrutan = 260;

/// JB2. Banyak perubahan tutup harian terakhir yang diperiksa. USULAN.
const int jendelaLonjakan = 25;

/// JB2. Perubahan tutup harian di atas ini dianggap aksi korporasi. USULAN.
const double batasLonjakan = 0.36;

/// JB4. `%K` di bawah ini = jenuh. USULAN.
const double batasStochJenuh = 20;

/// JB3. Jendela persentil histogram. USULAN.
const int jendelaPersentil = 252;

/// JB3. Persentil histogram yang dipakai (0,1 = p10). USULAN.
const double persentilHistogram = 0.1;

/// JB3. Jendela low terendah (support). USULAN.
const int jendelaSupport = 20;

/// JB4. Tutup paling jauh di atas support (1,03 = 3%). USULAN.
const double batasDekatSupport = 1.03;

/// JB3. Jendela rata-rata volume dan nilai transaksi. USULAN.
const int jendelaVolume = 20;

/// JB5. Volume harus lebih dari rata-rata dikali ini. USULAN.
const double faktorVolume = 1.2;

/// JB6. Pantau hilang bila umurnya lebih dari ini (bar). USULAN.
const int masaPantau = 5;

/// JB6. Berbalik hilang bila umurnya sudah sebanyak ini (bar). USULAN.
const int masaBerbalik = 5;

/// JB8. Tutup di bawah ini diberi catatan. USULAN.
const double hargaKecilJenuh = 100;

/// JB8. Rata-rata nilai transaksi (rupiah) di bawah ini = sepi. USULAN.
const double nilaiSepiJenuh = 5e9;

/// Kondisi pada satu bar.
enum KondisiJenuh {
  /// Jenuh bawah dan dekat support, belum berbalik.
  pantau,

  /// Tiga syarat berbalik terpenuhi.
  berbalik,

  /// Tutup menembus support yang terkunci.
  batal;

  /// JB10 dan HJ1. Kata yang sama di desktop dan HP.
  String get kata => switch (this) {
    pantau => 'Pantau',
    berbalik => 'Berbalik',
    batal => 'Batal',
  };
}

/// JB2. Mengapa kondisi belum dihitung.
enum AlasanBelumDihitung {
  /// Bar kurang dari [minimalBarJenuh].
  kurangData,

  /// Ada perubahan tutup yang tidak wajar di [jendelaLonjakan] bar terakhir.
  lonjakanHarga,
}

/// JB4. Tiga syarat Pantau pada satu bar.
class SyaratPantau {
  /// Membuat hasil tiga syarat.
  const SyaratPantau({
    required this.stoch,
    required this.histogram,
    required this.support,
  });

  /// `%K` < 20.
  final bool stoch;

  /// Histogram negatif dan di bawah p10 miliknya.
  final bool histogram;

  /// Tutup antara support dan 3% di atasnya.
  final bool support;

  /// Ketiganya terpenuhi.
  bool get semua => stoch && histogram && support;
}

/// JB5. Tiga syarat berbalik pada satu bar.
class SyaratBerbalik {
  /// Membuat hasil tiga syarat.
  const SyaratBerbalik({
    required this.momentum,
    required this.harga,
    required this.volume,
  });

  /// Histogram naik dua kali berturut-turut.
  final bool momentum;

  /// Tutup di atas high hari sebelumnya.
  final bool harga;

  /// Volume di atas 1,2 kali rata-rata.
  final bool volume;

  /// Banyaknya yang terpenuhi (0 sampai 3).
  int get terpenuhi => (momentum ? 1 : 0) + (harga ? 1 : 0) + (volume ? 1 : 0);

  /// Ketiganya terpenuhi.
  bool get semua => momentum && harga && volume;
}

/// Angka di balik syarat pada satu bar, untuk ditampilkan. Null = tidak ada.
class NilaiJenuh {
  /// Membuat kumpulan angka.
  const NilaiJenuh({
    required this.tutup,
    required this.stochK,
    required this.hist,
    required this.hist1,
    required this.hist2,
    required this.hn,
    required this.p10,
    required this.supportCalon,
    required this.highSebelum,
    required this.volume,
    required this.volumeRata,
  });

  /// Tutup bar ini.
  final double tutup;

  /// Stoch RSI `%K`.
  final double? stochK;

  /// Histogram MACD bar ini, sebelumnya, dan dua bar sebelumnya.
  final double? hist, hist1, hist2;

  /// Histogram sebagai persen dari tutup.
  final double? hn;

  /// Persentil 10 [hn] pada 252 bar sebelumnya.
  final double? p10;

  /// Low terendah 20 bar sebelumnya.
  final double? supportCalon;

  /// High bar sebelumnya.
  final double? highSebelum;

  /// Volume bar ini (lembar).
  final int? volume;

  /// Rata-rata volume 20 bar sebelumnya.
  final double? volumeRata;
}

/// JB7. Hasil satu bar.
class HariJenuh {
  /// Membuat hasil satu bar.
  const HariJenuh({
    required this.tanggal,
    required this.tutup,
    required this.kondisi,
    required this.mulai,
    required this.umurBar,
    required this.support,
    required this.tanggalPantau,
    required this.syaratPantau,
    required this.syaratBerbalik,
    required this.nilai,
    required this.nilaiPantau,
    required this.nilaiBerbalik,
    required this.nilaiRata20,
  });

  /// Tanggal bar.
  final DateTime tanggal;

  /// Tutup bar.
  final double tutup;

  /// Kondisi; null bila tidak ada.
  final KondisiJenuh? kondisi;

  /// Tanggal Pantau terakhir, Berbalik, atau Batal.
  final DateTime? mulai;

  /// Banyak bar sejak [mulai]; 0 = bar ini.
  final int? umurBar;

  /// Support terkunci.
  final double? support;

  /// Hari Pantau terpenuhi untuk kondisi Pantau atau Berbalik.
  final DateTime? tanggalPantau;

  /// Syarat Pantau pada bar ini.
  final SyaratPantau syaratPantau;

  /// Syarat berbalik; saat Berbalik dibekukan pada hari berbalik (JB7).
  final SyaratBerbalik syaratBerbalik;

  /// Angka pada bar ini.
  final NilaiJenuh nilai;

  /// JB12. Angka pada hari Pantau terpenuhi; null bila tanpa Pantau atau
  /// Berbalik. Ikut dibawa karena hari itu bisa sebelum bar pertama [HasilJenuh.hari].
  final NilaiJenuh? nilaiPantau;

  /// JB12. Angka di balik [syaratBerbalik]: hari berbalik saat Berbalik, selain
  /// itu bar ini.
  final NilaiJenuh nilaiBerbalik;

  /// Rata-rata tutup x volume (rupiah) 20 bar berakhir di bar ini.
  final double? nilaiRata20;
}

/// Hasil satu saham.
class HasilJenuh {
  /// Membuat hasil.
  const HasilJenuh({
    required this.jumlahBar,
    required this.alasan,
    required this.hari,
  });

  /// Bar lengkap yang dipakai (sesudah JB1).
  final int jumlahBar;

  /// Null bila terhitung.
  final AlasanBelumDihitung? alasan;

  /// Hasil per bar mulai bar ke-[minimalBarJenuh], terlama dulu. Kosong bila
  /// belum dihitung.
  final List<HariJenuh> hari;

  /// Bar terakhir, atau null bila belum dihitung.
  HariJenuh? get terakhir => hari.isEmpty ? null : hari.last;
}

/// Masukan urutan JB6 untuk satu bar: tutup, apakah syarat Pantau dan syarat
/// berbalik terpenuhi semua, dan support calon.
typedef MasukanUrutan = ({
  double tutup,
  bool pantau,
  bool berbalik,
  double? support,
});

/// Keluaran urutan JB6 untuk satu bar. [mulai] dan [pantau] adalah indeks pada
/// daftar masukan.
typedef LangkahUrutan = ({
  KondisiJenuh? kondisi,
  int? mulai,
  int? pantau,
  double? support,
});

/// JB6. Menjalankan Pantau, Berbalik, dan Batal bar demi bar. Urutan langkahnya
/// tidak boleh ditukar.
List<LangkahUrutan> urutanJenuh(List<MasukanUrutan> masukan) {
  int? pantau;
  int? balik;
  int? asalBalik;
  double? s;
  final hasil = <LangkahUrutan>[];
  for (var t = 0; t < masukan.length; t++) {
    final m = masukan[t];
    // 1. Yang sedang berlaku: Batal, atau kedaluwarsa.
    var batal = false;
    if (pantau != null || balik != null) {
      if (m.tutup < s!) {
        batal = true;
        pantau = null;
        balik = null;
      } else if (pantau != null && t - pantau > masaPantau) {
        pantau = null;
      } else if (balik != null && t - balik >= masaBerbalik) {
        balik = null;
      }
    }
    // 2. Pantau yang berlaku menjadi Berbalik.
    if (pantau != null && m.berbalik) {
      balik = t;
      asalBalik = pantau;
      pantau = null;
    }
    // 3. Pantau baru atau diperbarui.
    if (balik == null && !batal && m.pantau) {
      pantau = t;
      s = m.support;
    }
    // 4. Kondisi hari ini.
    hasil.add(
      batal
          ? (kondisi: KondisiJenuh.batal, mulai: t, pantau: null, support: s)
          : balik != null
          ? (
              kondisi: KondisiJenuh.berbalik,
              mulai: balik,
              pantau: asalBalik,
              support: s,
            )
          : pantau != null
          ? (
              kondisi: KondisiJenuh.pantau,
              mulai: pantau,
              pantau: pantau,
              support: s,
            )
          : (kondisi: null, mulai: null, pantau: null, support: null),
    );
  }
  return hasil;
}

/// JB8. Catatan di samping saham; bukan saringan. Null = tanpa catatan.
String? catatanJenuh(double tutup, double? nilaiRata20) {
  if (tutup < hargaKecilJenuh) return 'Harga di bawah 100';
  if (nilaiRata20 != null && nilaiRata20 < nilaiSepiJenuh) {
    return 'Sepi transaksi';
  }
  return null;
}

/// Menghitung kondisi jenuh bawah dari [bar] (terlama dulu).
HasilJenuh hitungJenuhBawah(List<PriceBar> bar) {
  // JB1. Potong ke 1.300 terbaru, baru buang yang OHLC-nya tidak lengkap.
  final b = [
    for (final x in bar.skip(math.max(0, bar.length - barDipakaiJenuh)))
      if (x.lengkap) x,
  ];
  final n = b.length;
  HasilJenuh belum(AlasanBelumDihitung alasan) =>
      HasilJenuh(jumlahBar: n, alasan: alasan, hari: const []);
  // JB2.
  if (n < minimalBarJenuh) return belum(AlasanBelumDihitung.kurangData);
  final tutup = [for (final x in b) x.close!];
  for (var i = n - jendelaLonjakan; i < n; i++) {
    final lalu = tutup[i - 1];
    if (lalu <= 0 || (tutup[i] / lalu - 1).abs() > batasLonjakan) {
      return belum(AlasanBelumDihitung.lonjakanHarga);
    }
  }

  // JB3. Angka dasar dari fungsi indikator yang ada.
  final k = stochRsi(tutup).k;
  final hist = macd(tutup).histogram;
  final hn = [
    for (var i = 0; i < n; i++)
      hist[i] == null || tutup[i] <= 0 ? null : hist[i]! / tutup[i] * 100,
  ];

  final nilai = <NilaiJenuh>[];
  final pantau = <SyaratPantau>[];
  final balik = <SyaratBerbalik>[];
  for (var t = indeksAwalUrutan; t < n; t++) {
    final support = [for (var i = t - jendelaSupport; i < t; i++) b[i].low!]
        .reduce(math.min);
    final volumeRata = _rata([
      for (var i = t - jendelaVolume; i < t; i++) b[i].volume?.toDouble(),
    ]);
    final v = NilaiJenuh(
      tutup: tutup[t],
      stochK: k[t],
      hist: hist[t],
      hist1: hist[t - 1],
      hist2: hist[t - 2],
      hn: hn[t],
      p10: _persentil(
        hn.sublist(math.max(0, t - jendelaPersentil), t),
        persentilHistogram,
      ),
      supportCalon: support,
      highSebelum: b[t - 1].high,
      volume: b[t].volume,
      volumeRata: volumeRata,
    );
    nilai.add(v);
    // JB4.
    pantau.add(
      SyaratPantau(
        stoch: v.stochK != null && v.stochK! < batasStochJenuh,
        histogram:
            v.hist != null &&
            v.hist! < 0 &&
            v.hn != null &&
            v.p10 != null &&
            v.hn! <= v.p10!,
        support: tutup[t] >= support && tutup[t] <= support * batasDekatSupport,
      ),
    );
    // JB5. Angka null = syarat tidak terpenuhi.
    balik.add(
      SyaratBerbalik(
        momentum:
            v.hist != null &&
            v.hist1 != null &&
            v.hist2 != null &&
            v.hist! > v.hist1! &&
            v.hist1! > v.hist2!,
        harga: tutup[t] > v.highSebelum!,
        volume:
            v.volume != null &&
            volumeRata != null &&
            v.volume! > faktorVolume * volumeRata,
      ),
    );
  }

  final urutan = urutanJenuh([
    for (var i = 0; i < nilai.length; i++)
      (
        tutup: tutup[indeksAwalUrutan + i],
        pantau: pantau[i].semua,
        berbalik: balik[i].semua,
        support: nilai[i].supportCalon,
      ),
  ]);

  DateTime? tanggalPada(int? i) =>
      i == null ? null : b[indeksAwalUrutan + i].tradeDate;
  final hari = <HariJenuh>[];
  for (var t = minimalBarJenuh - 1; t < n; t++) {
    final i = t - indeksAwalUrutan;
    final u = urutan[i];
    final mulai = u.mulai;
    final asal = u.pantau;
    // JB7. Saat Berbalik, syarat dan angkanya dibekukan pada hari berbalik.
    final j = u.kondisi == KondisiJenuh.berbalik ? mulai! : i;
    hari.add(
      HariJenuh(
        tanggal: b[t].tradeDate,
        tutup: tutup[t],
        kondisi: u.kondisi,
        mulai: tanggalPada(mulai),
        umurBar: mulai == null ? null : i - mulai,
        support: u.support,
        tanggalPantau: tanggalPada(u.pantau),
        syaratPantau: pantau[i],
        syaratBerbalik: balik[j],
        nilai: nilai[i],
        nilaiPantau: asal == null ? null : nilai[asal],
        nilaiBerbalik: nilai[j],
        nilaiRata20: _rata([
          for (var x = t - jendelaVolume + 1; x <= t; x++)
            b[x].volume == null ? null : tutup[x] * b[x].volume!,
        ]),
      ),
    );
  }
  return HasilJenuh(jumlahBar: n, alasan: null, hari: hari);
}

/// Rata-rata; null bila ada satu pun nilai yang tidak ada.
double? _rata(List<double?> x) {
  var jumlah = 0.0;
  for (final v in x) {
    if (v == null) return null;
    jumlah += v;
  }
  return jumlah / x.length;
}

/// JB3. Persentil [p] dengan interpolasi linear pada data terurut. Null bila
/// jendelanya tidak penuh atau memuat null.
double? _persentil(List<double?> jendela, double p) {
  if (jendela.length < jendelaPersentil || jendela.contains(null)) return null;
  final x = [for (final v in jendela) v!]..sort();
  final posisi = p * (x.length - 1);
  final bawah = posisi.floor();
  final atas = math.min(bawah + 1, x.length - 1);
  return x[bawah] + (posisi - bawah) * (x[atas] - x[bawah]);
}
