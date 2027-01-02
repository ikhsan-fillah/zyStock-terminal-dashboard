/// Data untuk kurva ekuitas dan histogram R. Murni Dart.
library;

import 'baris_jurnal.dart';

/// Satu titik kurva ekuitas.
class TitikEkuitas {
  /// Membuat titik.
  const TitikEkuitas({
    required this.tanggal,
    required this.ticker,
    required this.r,
    required this.kumulatif,
  });

  /// Tanggal status.
  final DateTime tanggal;

  /// Kode saham.
  final String ticker;

  /// R baris ini.
  final double r;

  /// Jumlah R sampai titik ini.
  final double kumulatif;
}

/// Jumlah kumulatif R menurut urutan tanggal status (lalu kode, lalu tanggal
/// analisa, supaya urutannya tetap). Hanya baris yang punya R DAN tanggal
/// status; baris tanpa tanggal tidak bisa diurutkan.
List<TitikEkuitas> kurvaEkuitas(Iterable<BarisJurnal> baris) {
  final ikut = [
    for (final b in baris)
      if (b.r != null && b.tanggalStatus != null) b,
  ]..sort((a, b) {
      var t = a.tanggalStatus!.compareTo(b.tanggalStatus!);
      if (t != 0) return t;
      t = a.ticker.compareTo(b.ticker);
      return t != 0 ? t : a.tanggal.compareTo(b.tanggal);
    });
  var jumlah = 0.0;
  return [
    for (final b in ikut)
      TitikEkuitas(
        tanggal: b.tanggalStatus!,
        ticker: b.ticker,
        r: b.r!,
        kumulatif: jumlah += b.r!,
      ),
  ];
}

/// Tabung histogram R: lima tabung seperti artboard 3c (dipilih Ikhsan 4 Des
/// 2026). Batas atas ikut tabungnya. Nilai di antara −1 dan 0 tidak terjadi
/// pada level yang wajar (target selalu di atas entry); bila terjadi, masuk
/// "0 sampai 1".
enum TabungR {
  /// R = −1 (kena SL).
  sl('−1,0 (SL)'),

  /// Di atas −1 sampai 1.
  nolSatu('0 sampai 1'),

  /// Di atas 1 sampai 2.
  satuDua('1 sampai 2'),

  /// Di atas 2 sampai 3.
  duaTiga('2 sampai 3'),

  /// Di atas 3.
  lebihTiga('lebih dari 3');

  const TabungR(this.label);

  /// Label sumbu.
  final String label;

  /// Tabung untuk [r]. Dibulatkan 6 desimal supaya galat pecahan biner tidak
  /// menggeser nilai tepat di batas.
  static TabungR dari(double r) {
    final x = (r * 1e6).roundToDouble() / 1e6;
    if (x <= -1) return TabungR.sl;
    if (x <= 1) return TabungR.nolSatu;
    if (x <= 2) return TabungR.satuDua;
    if (x <= 3) return TabungR.duaTiga;
    return TabungR.lebihTiga;
  }
}

/// Cacah R per tabung; selalu berisi kelima tabung.
Map<TabungR, int> histogramR(Iterable<BarisJurnal> baris) {
  final hasil = {for (final t in TabungR.values) t: 0};
  for (final b in baris) {
    final r = b.r;
    if (r == null) continue;
    final t = TabungR.dari(r);
    hasil[t] = hasil[t]! + 1;
  }
  return hasil;
}
