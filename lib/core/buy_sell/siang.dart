/// Lapisan siang BUY SELL (SG4, SG5, SG9, HS10 sampai HS13). Murni Dart, tanpa
/// jam komputer: hari ini menjadi masukan. Acuannya
/// `docs/2026-12-29/buy-sell/skrip/contoh_siang.py`.
///
/// Persen tidak pernah dihitung dari bar hari ini; kepastian tetap dari
/// penutupan.
library;

import '../../data/models/harga_siang.dart';
import '../../data/models/price_bar.dart';
import '../idx/kode_saham.dart';
import '../indikator/indikator.dart';
import '../status/freshness_status.dart';
import 'indikator_buy_sell.dart';
import 'saham_terkuat.dart';
import 'titik_balik.dart';

/// Bar penutupan dan bar penutupan ditambah hari ini.
typedef BarSiang = ({
  List<PriceBar> penutupan,
  List<PriceBar> semua,
  bool adaHariIni,
});

/// SG4, SG5, SG9. Bar sesudah [refDate] selalu dibuang; bar hari ini dari
/// [harga] hanya bila memenuhi syarat. Tanpa [refDate] tidak bisa diketahui
/// mana yang selesai, jadi bar dibiarkan dan tidak ada bar tambahan.
BarSiang gabungBarSiang({
  required List<PriceBar> bar,
  required DateTime? refDate,
  required HargaSiang? harga,
  required DateTime hariIni,
  FreshnessStatus? status,
}) {
  final batas = refDate == null ? null : kunciHari(refDate);
  final penutupan = [
    for (final b in bar)
      if (batas == null || kunciHari(b.tradeDate) <= batas) b,
  ];
  final pakai =
      harga != null &&
      batas != null &&
      !harga.janggal &&
      kunciHari(harga.tanggal) == kunciHari(hariIni) &&
      batas < kunciHari(hariIni) &&
      status != FreshnessStatus.kosong &&
      status != FreshnessStatus.dimatikan;
  return (
    penutupan: penutupan,
    semua: !pakai
        ? penutupan
        : [
            ...penutupan,
            PriceBar(
              ticker: harga.kode,
              tradeDate: harga.tanggal,
              open: harga.buka,
              high: harga.tinggi,
              low: harga.rendah,
              close: harga.harga,
              // LS2. Volume IHSG dari Yahoo tidak dipakai.
              volume: harga.kode == kodeIhsgYahoo ? null : harga.volume,
              source: 'yahoo',
              fetchedAt: harga.diambil,
            ),
          ],
    adaHariIni: pakai,
  );
}

/// SG5. Ubah dari server; null ("-") tanpa tutup kemarin.
double? ubahSiang(HargaSiang harga) =>
    harga.tutupKemarin == null ? null : harga.persen;

/// Satu tanda sementara: titik baru hari ini, atau calon tadi malam.
class TandaSiang {
  const TandaSiang({
    required this.sisi,
    required this.indeks,
    required this.tanggalTitik,
    required this.hargaTitik,
    required this.baru,
    required this.gugur,
    required this.cek,
    required this.titik,
    required this.bertahan,
    this.jamGugur,
    this.jarak,
    this.atr,
    this.semalam,
  });

  final SisiTitik sisi;

  /// Indeks di bar penutupan sesudah BT1.
  final int indeks;

  final DateTime tanggalTitik;
  final double hargaTitik;

  /// HS10. Tanda baru hari ini (tanpa persen, HS12).
  final bool baru;

  /// HS11.
  final bool gugur;

  /// "HH.MM" WIB potret pertama yang menembus; null = "-".
  final String? jamGugur;

  /// HS13h. Jarak dalam gerak wajar.
  final double? jarak;

  /// ATR14 penutupan terakhir.
  final double? atr;

  /// HS13i. BS7 sampai bar hari ini.
  final CekCalon cek;

  /// "Dari [titik] titik saham ini, [bertahan] bertahan".
  final int titik;
  final int bertahan;

  /// HS12. Potensi tadi malam (calon lama saja).
  final NilaiPeluang? semalam;
}

String _jamWib(DateTime t) {
  final w = t.toUtc().add(const Duration(hours: 7));
  return '${w.hour.toString().padLeft(2, '0')}.'
      '${w.minute.toString().padLeft(2, '0')}';
}

/// HS10 sampai HS13. Kosong bila tidak ada bar hari ini. Urutan: tanda baru,
/// lalu calon tadi malam.
List<TandaSiang> tandaSiang({
  required List<PriceBar> bar,
  required DateTime? refDate,
  required HargaSiang? harga,
  required List<PotretSiang> potret,
  required DateTime hariIni,
  FreshnessStatus? status,
}) {
  final g = gabungBarSiang(
    bar: bar,
    refDate: refDate,
    harga: harga,
    hariIni: hariIni,
    status: status,
  );
  if (!g.adaHariIni) return const [];
  final malam = hitungTitikBalik(g.penutupan);
  if (malam.titik == null) return const [];
  final b = malam.bar;
  final n = b.length;
  final semua = [...b, g.semua.last];
  final tutup = b.last.close!;
  final atr = atrWilder(
    [for (final x in b) x.high!],
    [for (final x in b) x.low!],
    [for (final x in b) x.close!],
  ).last;
  final hari = [
    for (final p in potret)
      if (p.kode == harga!.kode &&
          kunciHari(p.waktuHarga.toUtc().add(const Duration(hours: 7))) ==
              kunciHari(hariIni))
        p,
  ]..sort((x, y) => x.waktuHarga.compareTo(y.waktuHarga));

  // HS10. Bar bayangan datar, lalu BS2; hanya bar penutupan terakhir.
  final baru = cariTitik(
    [for (final x in b) x.high!, tutup],
    [for (final x in b) x.low!, tutup],
  ).where((t) => t.$1 == n - 1);
  final calon = [
    for (final (i, sisi) in baru) (i: i, sisi: sisi, semalam: null),
    for (final t in malam.titik!)
      if (!t.pasti) (i: t.indeks, sisi: t.sisi, semalam: t.sekarang),
  ];

  final hasil = <TandaSiang>[];
  for (final c in calon) {
    final buy = c.sisi == SisiTitik.buy;
    final titik = buy ? b[c.i].low! : b[c.i].high!;
    bool tembus(double rendah, double tinggi) =>
        buy ? rendah < titik : tinggi > titik;
    final lama = c.semalam != null;
    // HS11 (U). Tanda baru yang ditembus sejak harga pertama tidak tampil.
    if (!lama &&
        hari.isNotEmpty &&
        tembus(hari.first.rendah, hari.first.tinggi)) {
      continue;
    }
    final gugur = tembus(harga!.rendah, harga.tinggi);
    String? jam;
    if (gugur) {
      for (final p in hari) {
        if (tembus(p.rendah, p.tinggi)) {
          jam = _jamWib(p.waktuHarga);
          break;
        }
      }
    }
    final rekam = rekamTitik(b, c.sisi, n - 1);
    hasil.add(
      TandaSiang(
        sisi: c.sisi,
        indeks: c.i,
        tanggalTitik: b[c.i].tradeDate,
        hargaTitik: titik,
        baru: !lama,
        gugur: gugur,
        jamGugur: jam,
        jarak: atr == null || atr == 0
            ? null
            : (harga.harga - titik) / atr * (buy ? 1 : -1),
        atr: atr,
        cek: cekCalon(semua, c.i, c.sisi),
        titik: rekam.titik,
        bertahan: rekam.bertahan,
        semalam: c.semalam,
      ),
    );
  }
  return hasil;
}

/// HS13a, HS13b (U). SELL Saham terkuat yang lahir di bar hari ini. BUY tidak
/// punya versi sementara.
bool sellTerkuatSementara({
  required List<PriceBar> bar,
  required DateTime? refDate,
  required HargaSiang? harga,
  required Map<DateTime, double> peringkat,
  required DateTime hariIni,
  FreshnessStatus? status,
}) {
  final g = gabungBarSiang(
    bar: bar,
    refDate: refDate,
    harga: harga,
    hariIni: hariIni,
    status: status,
  );
  if (!g.adaHariIni) return false;
  final semua = [...potongBarBuySell(g.penutupan).bar, g.semua.last];
  final hasil = terkuatDariBar(semua, peringkat);
  return hasil != null && hasil.sell.contains(semua.length - 1);
}

/// HS13d, HS13e. Nilai indikator di bar terakhir.
typedef IndikatorSiang = ({
  double? rsi14,
  double? ma20,
  double? ma50,
  double? stochK,
  double? stochD,
  double? macd,
  double? sinyal,
  double? histogram,
  double? bollingerAtas,
  double? bollingerBawah,
  double? atr14,
});

/// Dihitung dari [bar] apa adanya; beri `BarSiang.semua` untuk angka siang.
IndikatorSiang indikatorSiang(List<PriceBar> bar) {
  final c = [for (final b in bar) b.close!];
  final s = stochBulat(c);
  final m = macd(c);
  final bb = bollinger(c);
  return (
    rsi14: rsiWilder(c).lastOrNull,
    ma20: sma(c, 20).lastOrNull,
    ma50: sma(c, 50).lastOrNull,
    stochK: s.k.lastOrNull,
    stochD: s.d.lastOrNull,
    macd: m.garis.lastOrNull,
    sinyal: m.sinyal.lastOrNull,
    histogram: m.histogram.lastOrNull,
    bollingerAtas: bb.atas.lastOrNull,
    bollingerBawah: bb.bawah.lastOrNull,
    atr14: atrWilder(
      [for (final b in bar) b.high!],
      [for (final b in bar) b.low!],
      c,
    ).lastOrNull,
  );
}
