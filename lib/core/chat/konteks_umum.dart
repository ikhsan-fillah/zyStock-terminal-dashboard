/// Chat umum (CH8c): data apa yang dibutuhkan sebuah pertanyaan. Murni Dart.
///
/// Aturannya sengaja sederhana dan bisa ditebak: app yang memilih data dari
/// kode dan kata di pertanyaan. Claude tidak membuka database sendiri.
library;

import '../idx/kode_saham.dart';
import 'konstanta_chat.dart';

final _token = RegExp(r'(?<![A-Za-z0-9])[A-Za-z]{4}(?![A-Za-z0-9])');

/// Kode yang juga kata sehari-hari; hanya dikenali bila ditulis huruf besar.
const Set<String> _kataUmum = {
  'ASLI',
  'BABY',
  'BAIK',
  'BELI',
  'BISA',
  'BOLA',
  'CUAN',
  'DATA',
  'FILM',
  'GOOD',
  'HOME',
  'JUAL',
  'KAYA',
  'KOTA',
  'LABA',
  'LAND',
  'MAMI',
  'NAIK',
  'NICE',
  'RUGI',
  'SAMA',
  'UANG',
};

final _sebutPasar = RegExp(r'\b(ihsg|market|pasar)\b', caseSensitive: false);

/// Kode yang disebut di [teks], urut kemunculan, tanpa [kecuali] (saham yang
/// sedang dibuka). Kode di [watchlist] dikenali dengan huruf apa pun; kode lain
/// di [dikenal] harus huruf besar. IHSG ditaruh paling depan dan tidak dihitung
/// ke batas [maksSahamDisebut].
List<String> kodeDisebut(
  String teks, {
  required Set<String> dikenal,
  required Set<String> watchlist,
  required String kecuali,
}) {
  final hasil = <String>{};
  for (final m in _token.allMatches(teks)) {
    final asli = m[0]!;
    final kode = asli.toUpperCase();
    final besar = asli == kode;
    if (kode == kecuali || kode == 'IHSG') continue;
    final cocok = watchlist.contains(kode)
        ? besar || !_kataUmum.contains(kode)
        : besar && dikenal.contains(kode);
    if (cocok) hasil.add(kode);
  }
  return [
    if (kecuali != kodeIhsgYahoo && _sebutPasar.hasMatch(teks)) kodeIhsgYahoo,
    ...hasil.take(maksSahamDisebut),
  ];
}

final _pasar = RegExp(
  r'\b(watchlist|saham (apa|mana)|pasar|market|rekomendasi)\b',
  caseSensitive: false,
);

/// Pertanyaan soal pasar atau watchlist: ringkasan watchlist ikut dikirim.
bool tanyaPasar(String teks) => _pasar.hasMatch(teks);

final _fundamental = RegExp(
  r'\b(pbv\b|roe\b|der\b|eps\b|fundamental|valuasi|murah|mahal|laba|rugi|'
  r'pendapatan|dividen|kuartal|utang|pemegang saham|kepemilikan|free float)',
  caseSensitive: false,
);

/// "PER" hanya huruf besar: "per lembar" bukan pertanyaan valuasi.
final _per = RegExp(r'\bPER\b');

/// Pertanyaan soal fundamental atau valuasi.
bool tanyaFundamental(String teks) =>
    _fundamental.hasMatch(teks) || _per.hasMatch(teks);
