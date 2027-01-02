/// Rasio fundamental turunan (D5). Murni Dart.
///
/// Dihitung app dari penutupan terakhir `price_history` dan angka per saham di
/// `fundamental_snapshot` (PUTUSAN 25 Nov 2026). Semua mengembalikan null bila
/// tidak bisa dihitung (ditulis "-", bukan 0). Persen berupa pecahan 0-1.
library;

bool _ada(double? x) => x != null && x.isFinite;

bool _positif(double? x) => _ada(x) && x! > 0;

/// PER = close / EPS TTM, hanya bila keduanya positif.
double? hitungPer(double? close, double? epsTtm) =>
    _positif(close) && _positif(epsTtm) ? close! / epsTtm! : null;

/// PBV = close / nilai buku per saham, hanya bila keduanya positif.
double? hitungPbv(double? close, double? nilaiBukuPerSaham) =>
    _positif(close) && _positif(nilaiBukuPerSaham)
    ? close! / nilaiBukuPerSaham!
    : null;

/// Yield dividen = dividen TTM / close (pecahan). Dividen 0 menghasilkan 0
/// sungguhan; dividen tidak ada menghasilkan null.
double? hitungYield(double? close, double? dividenTtm) =>
    _positif(close) && _ada(dividenTtm) ? dividenTtm! / close! : null;

/// Kapitalisasi pasar = close x saham beredar (rupiah penuh).
double? hitungKapitalisasi(double? close, double? sahamBeredar) =>
    _positif(close) && _positif(sahamBeredar) ? close! * sahamBeredar! : null;

/// Margin laba bersih = laba bersih / pendapatan (pecahan), hanya bila keduanya
/// ada dan pendapatan positif. Laba negatif menghasilkan margin negatif.
double? hitungMargin(double? labaBersih, double? pendapatan) =>
    _ada(labaBersih) && _positif(pendapatan)
    ? labaBersih! / pendapatan!
    : null;
