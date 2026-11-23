/// Sinyal arah otomatis per saham (4o, PUTUSAN Ikhsan 22 Nov). Tanpa Flutter.
///
/// Sinyal adalah deskripsi kondisi saat ini, BUKAN prediksi dan BUKAN saran;
/// aturan skor belum di-backtest. Per K3 angka dihitung di server (tabel
/// `sinyal_harian`, draf `sql/004_angka_harian_fitur_tambahan.sql`); app hanya
/// membaca dan menampilkan. Nilai yang tidak terhitung adalah null dan
/// ditulis "-" (aturan d), tidak pernah 0.
library;

import '../format/format_angka.dart' show teksKosong;

/// Label sinyal. Kosakata mengikuti kolom `sinyal` pada view `v_orbit_harian`
/// (kontrak PR #3 thread ML, 23 Nov 2026): huruf kecil `naik`, `netral`, `turun`.
enum LabelSinyal {
  /// Skor/maks di atas atau sama dengan +0,5.
  naik('NAIK', '↗'),

  /// Di antara keduanya.
  netral('NETRAL', '→'),

  /// Skor/maks di bawah atau sama dengan −0,5.
  turun('TURUN', '↘');

  const LabelSinyal(this.kata, this.simbol);

  /// Kata pada data dan di layar.
  final String kata;

  /// Simbol arah (bukan satu-satunya penanda: kata dan skor selalu ikut).
  final String simbol;

  /// Label dari teks server (huruf kecil, persis nilai kontrak); null untuk
  /// null atau nilai di luar daftar.
  static LabelSinyal? dari(Object? teks) {
    for (final l in values) {
      if (l.name == teks) return l;
    }
    return null;
  }
}

/// Satu komponen skor: nama pendek, arti, dan nilainya (−1, 0, 1; null = tidak
/// terhitung).
typedef KomponenSinyal = ({String kode, String arti, int? nilai});

/// Sinyal satu saham pada satu tanggal.
class SinyalSaham {
  /// Membuat sinyal. Semua komponen boleh null (tidak terhitung).
  const SinyalSaham({
    this.label,
    this.skor,
    this.maks,
    this.adaBroker,
    this.c20,
    this.m2050,
    this.kd,
    this.ms,
    this.m0,
    this.vc,
    this.cb,
    this.cr,
  });

  /// Label NAIK, NETRAL, atau TURUN; null bila belum terhitung.
  final LabelSinyal? label;

  /// Jumlah komponen (−maks sampai +maks).
  final int? skor;

  /// Jumlah komponen yang ada (6 tanpa broker, 7 atau 8 dengan broker).
  final int? maks;

  /// Komponen broker ikut dihitung; null = tidak diketahui.
  final bool? adaBroker;

  /// Harga terhadap MA20.
  final int? c20;

  /// MA20 terhadap MA50.
  final int? m2050;

  /// Stoch RSI %K terhadap %D.
  final int? kd;

  /// MACD terhadap garis sinyal.
  final int? ms;

  /// MACD terhadap nol.
  final int? m0;

  /// Volume di atas rata-rata 20 hari, searah ubah harian.
  final int? vc;

  /// Komponen broker BIG: +1 konsisten akumulasi, −1 konsisten distribusi.
  /// Ada hanya pada hari terbaru dan bila broker 7D dan 1M lengkap; selain itu
  /// null (tidak ikut [maks]).
  final int? cb;

  /// Komponen broker RITEL: −1 konsisten akumulasi, +1 konsisten distribusi.
  /// Aturan ketersediaan sama dengan [cb].
  final int? cr;

  /// Apakah sinyal bisa ditampilkan: label, skor, dan maks semuanya ada.
  bool get terhitung => label != null && skor != null && maks != null;

  /// Skor dibagi maks (−1 sampai +1); null bila belum terhitung atau maks nol.
  double? get rasio => terhitung && maks! > 0 ? skor! / maks! : null;

  /// Teks tabel: `↗ NAIK +4/6`, `→ NETRAL 0/6`, `↘ TURUN −4/7`; "-" bila belum
  /// terhitung.
  String get teks => terhitung
      ? '${label!.simbol} ${label!.kata} ${teksSkor(skor!)}/$maks'
      : teksKosong;

  /// Komponen berurutan seperti pada 4o, untuk tooltip. CB dan CR hanya bila
  /// ada (broker lengkap).
  List<KomponenSinyal> get komponen => [
    (kode: 'C20', arti: 'Harga vs MA20', nilai: c20),
    (kode: 'M2050', arti: 'MA20 vs MA50', nilai: m2050),
    (kode: 'KD', arti: 'Stoch RSI %K vs %D', nilai: kd),
    (kode: 'MS', arti: 'MACD vs garis sinyal', nilai: ms),
    (kode: 'M0', arti: 'MACD vs nol', nilai: m0),
    (kode: 'VC', arti: 'Volume vs rata-rata 20 hari', nilai: vc),
    if (cb != null) (kode: 'CB', arti: 'Broker BIG konsisten', nilai: cb),
    if (cr != null) (kode: 'CR', arti: 'Broker RITEL konsisten', nilai: cr),
  ];

  /// Keterangan broker untuk tooltip.
  String get teksBroker => switch (adaBroker) {
    true => 'Termasuk broker',
    false => 'Tanpa broker',
    null => 'Broker: $teksKosong',
  };

  /// Teks tooltip: tiap komponen, keterangan broker, dan penafian.
  String get tooltip => [
    for (final k in komponen) '${k.kode} ${teksKomponen(k.nilai)} · ${k.arti}',
    teksBroker,
    'belum di-backtest, bukan prediksi',
  ].join('\n');
}

/// Skor bertanda: `+4`, `−4` (U+2212), dan `0` untuk nol sungguhan.
String teksSkor(int skor) => skor > 0
    ? '+$skor'
    : skor < 0
    ? '−${-skor}'
    : '0';

/// Nilai komponen: `+1`, `0`, `−1`; "-" bila tidak terhitung.
String teksKomponen(int? nilai) => nilai == null ? teksKosong : teksSkor(nilai);

/// Menghitung sinyal dari angka satu hari memakai aturan 4o. HANYA untuk data
/// contoh (mode sample) dan uji; di mode live angka berasal dari server (K3).
/// Komponen yang masukannya null menjadi null dan tidak ikut [SinyalSaham.maks].
/// Tanpa komponen broker. Ambang label ±0,5 (USULAN, belum di-backtest).
SinyalSaham hitungSinyalContoh({
  double? tutup,
  double? ma20,
  double? ma50,
  double? stochK,
  double? stochD,
  double? macd,
  double? macdSinyal,
  double? volumeRasio,
  double? ubahPct,
}) {
  int? tanda(double? a, double? b) {
    if (a == null || b == null || !a.isFinite || !b.isFinite) return null;
    return a > b ? 1 : (a < b ? -1 : 0);
  }

  int? vc;
  if (volumeRasio != null && ubahPct != null) {
    vc = volumeRasio >= 1 ? (ubahPct > 0 ? 1 : (ubahPct < 0 ? -1 : 0)) : 0;
  }
  final c20 = tanda(tutup, ma20);
  final m2050 = tanda(ma20, ma50);
  final kd = tanda(stochK, stochD);
  final ms = tanda(macd, macdSinyal);
  final m0 = tanda(macd, 0);
  final ada = [c20, m2050, kd, ms, m0, vc].whereType<int>().toList();
  if (ada.isEmpty) return const SinyalSaham();
  final skor = ada.fold<int>(0, (a, b) => a + b);
  final r = skor / ada.length;
  return SinyalSaham(
    label: r >= 0.5
        ? LabelSinyal.naik
        : (r <= -0.5 ? LabelSinyal.turun : LabelSinyal.netral),
    skor: skor,
    maks: ada.length,
    adaBroker: false,
    c20: c20,
    m2050: m2050,
    kd: kd,
    ms: ms,
    m0: m0,
    vc: vc,
  );
}
