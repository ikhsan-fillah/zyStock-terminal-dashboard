/// Cek angka jawaban chat terhadap data yang dikirim (CH9). Murni Dart,
/// mengikuti docs/2026-12-23/chat-desktop/contoh/cek_angka.dart.
///
/// Ini hanya memeriksa apakah angkanya ADA di data, bukan apakah jawabannya
/// benar.
library;

// CH9: polanya sama persis dengan contoh/cek_angka.dart.
final _angka = RegExp(
  r'(?<![\w.,])[−+-]?(?:\d{1,3}(?:\.\d{3})+(?:,\d+)?|\d+,\d+|\d{2,3})(?![\w]|[.,]\d)',
);

/// Kata sesudah bilangan bulat kecil yang membuatnya bukan harga.
final _satuan = RegExp(
  r'^\s*(?:%|x\b|hari|bar\b|sentuhan|menit|jam|kata|saham|broker|periode|kali|minggu|'
  r'bulan|tahun|lot|jan|feb|mar|apr|mei|jun|jul|agu|sep|okt|nov|des)',
  caseSensitive: false,
);

/// Kata sebelum bilangan bulat kecil yang membuatnya bukan harga.
final _sebelum = RegExp(
  r'(?:rsi|macd|ma|ema|vma|stoch|bollinger|tanggal|per)\s*$',
  caseSensitive: false,
);

double _nilai(String s) => double.parse(
  s.replaceAll(RegExp('[−+-]'), '').replaceAll('.', '').replaceAll(',', '.'),
);

int _desimal(String s) => s.contains(',') ? s.split(',').last.length : 0;

/// Data pembanding.
class DataCek {
  /// Membuat data.
  const DataCek({
    required this.teks,
    required this.tutup,
    required this.level,
    this.kolom = const {},
  });

  /// Seluruh teks data yang pernah dikirim di chat ini, ditambah angka yang
  /// ditulis pengguna sendiri.
  final String teks;

  /// Harga tutup pada tanggal acuan.
  final double tutup;

  /// S1, R1, dan seterusnya, sesudah dibulatkan ke fraksi. Cocok harus tepat.
  final Map<String, double> level;

  /// MA20, MA50, RSI: semua nilai yang dikirim untuk label itu.
  final Map<String, List<double>> kolom;
}

/// Angka di [jawaban] yang perlu ditandai "?", urut kemunculan, tanpa ganda.
List<String> angkaPerluDicek(String jawaban, DataCek d) {
  final v = {for (final m in _angka.allMatches(d.teks)) _nilai(m[0]!)};
  final hasil = <String>{};
  for (final m in _angka.allMatches(jawaban)) {
    final s = m[0]!, a = _nilai(s), n = _desimal(s);
    final sesudah = jawaban.substring(m.end);
    final sebelum = jawaban.substring(0, m.start);
    final bulatKecil = !s.contains('.') && !s.contains(',');
    // Bilangan bulat di bawah 1.000 hanya dianggap harga bila harga sahamnya
    // sendiri di bawah 1.000.
    if (bulatKecil &&
        (d.tutup >= 1000 ||
            a < 50 ||
            _satuan.hasMatch(sesudah) ||
            _sebelum.hasMatch(sebelum))) {
      continue;
    }
    bool sama(double x) => x.abs().toStringAsFixed(n) == a.toStringAsFixed(n);
    final persen = sesudah.trimLeft().startsWith('%');
    final ada =
        v.any(sama) ||
        (persen &&
            (v.where((x) => x <= 1).any((x) => sama(x * 100)) ||
                d.level.values.any((l) => sama((l / d.tutup - 1) * 100))));
    if (!ada) hasil.add(s);
  }
  // Cek berpasangan: "S1 5.425", "S1 di 5.425", "MA20 (5.880)".
  final label = {...d.level.keys, ...d.kolom.keys}.map(RegExp.escape).join('|');
  if (label.isNotEmpty) {
    final pasang = RegExp(
      '\\b($label)\\b\\s*(?:di|sekitar|=|:)?\\s*\\(?(${_angka.pattern})',
    );
    for (final m in pasang.allMatches(jawaban)) {
      final k = m[1]!, s = m[2]!, a = _nilai(s), n = _desimal(s);
      // "RSI 14" adalah nama indikator, bukan nilainya.
      if (k == 'RSI' && s == '14') continue;
      // Label yang sama bisa milik saham lain yang ikut dikirim (CH8c).
      final calon = [?d.level[k], ...?d.kolom[k]];
      if (!calon.any(
        (x) => x.abs().toStringAsFixed(n) == a.toStringAsFixed(n),
      )) {
        hasil.add(s);
      }
    }
  }
  return hasil.toList();
}
