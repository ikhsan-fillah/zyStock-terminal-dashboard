/// Pembaca JSON defensif untuk model data.
///
/// Aturan:
/// - Kolom WAJIB (kunci/identitas): harus ada, tidak null, dan bisa dibaca.
///   Kalau tidak, dilempar [ParsingGalat] yang menyebut tabel dan kolomnya.
/// - Kolom OPSIONAL: hilang, null, atau string kosong menjadi null. Nilai yang
///   ADA tetapi tidak bisa dibaca (mis. "abc" untuk angka) tetap [ParsingGalat],
///   bukan diam-diam menjadi null, supaya data rusak tidak lolos.
/// - Kolom ekstra yang tidak dikenal diabaikan.
/// - Galat TIDAK memuat nilai datanya, hanya tabel, kolom, dan alasan.
library;

import 'dart:convert';

import '../../core/format/format_tanggal.dart';

/// Galat parsing satu kolom. Pesan menyebut tabel dan kolom.
class ParsingGalat implements Exception {
  /// Membuat galat untuk [kolom] pada [tabel] dengan [alasan].
  const ParsingGalat(this.tabel, this.kolom, this.alasan);

  /// Tabel atau view asal baris.
  final String tabel;

  /// Nama kolom yang bermasalah.
  final String kolom;

  /// Penjelasan singkat.
  final String alasan;

  @override
  String toString() => 'ParsingGalat: kolom "$kolom" pada $tabel: $alasan';
}

/// Mengubah [v] menjadi double. Menerima int, double, dan String angka
/// ("1234.5"). Mengembalikan null untuk null, string kosong, NaN, tak hingga,
/// dan nilai yang tidak bisa dibaca. Numeric Postgres bisa tiba dalam ketiga
/// bentuk itu.
double? toDoubleOrNull(Object? v) {
  if (v is num) return v.isFinite ? v.toDouble() : null;
  if (v is String) {
    final d = double.tryParse(v.trim());
    return (d != null && d.isFinite) ? d : null;
  }
  return null;
}

/// Mengubah [v] menjadi int. Menerima int, double bulat (10.0), dan String
/// ("10"). Null bila kosong, pecahan (10.5), atau tidak bisa dibaca.
int? toIntOrNull(Object? v) {
  if (v is int) return v;
  if (v is double) return (v.isFinite && v == v.truncateToDouble()) ? v.toInt() : null;
  if (v is String) {
    final t = v.trim();
    return int.tryParse(t) ?? toIntOrNull(double.tryParse(t));
  }
  return null;
}

/// Mengubah [v] menjadi bool. Menerima bool, "true"/"false" (tanpa peduli
/// huruf), dan angka 1/0. Selain itu null.
bool? toBoolOrNull(Object? v) {
  if (v is bool) return v;
  if (v is num) return v == 1 ? true : (v == 0 ? false : null);
  if (v is String) {
    switch (v.trim().toLowerCase()) {
      case 'true':
        return true;
      case 'false':
        return false;
    }
  }
  return null;
}

/// Tanggal kalender dari "2026-11-17" (atau awalan timestamp). Null bila
/// kosong atau tidak valid.
DateTime? toDateOrNull(Object? v) => v is String ? tanggalDariIso(v) : null;

/// Instan waktu dari timestamptz ISO-8601 ("2026-11-18T13:00:00+00:00").
/// Null bila kosong atau tidak valid.
DateTime? toDateTimeOrNull(Object? v) =>
    v is String ? DateTime.tryParse(v.trim()) : null;

bool _kosong(Object? v) => v == null || (v is String && v.trim().isEmpty);

/// Pembaca kolom untuk satu baris JSON dari [tabel].
class PembacaJson {
  /// Membuat pembaca untuk baris [json] dari [tabel].
  const PembacaJson(this.tabel, this.json);

  /// Nama tabel atau view (untuk pesan galat).
  final String tabel;

  /// Baris JSON.
  final Map<String, dynamic> json;

  Never _galat(String kolom, String alasan) =>
      throw ParsingGalat(tabel, kolom, alasan);

  Never _wajib(String kolom) => _galat(
        kolom,
        json.containsKey(kolom)
            ? 'wajib ada tetapi bernilai null atau kosong'
            : 'wajib ada tetapi tidak ada di baris',
      );

  Never _bukan(String kolom, String jenis, Object? v) =>
      _galat(kolom, 'bukan $jenis (tipe ${v.runtimeType})');

  /// Teks wajib. Angka (mis. id numerik) diubah menjadi teks.
  String teks(String kolom) {
    final v = json[kolom];
    if (v == null) _wajib(kolom);
    return v is String ? v : v.toString();
  }

  /// Teks opsional. Hilang atau null menjadi null.
  String? teksOpsional(String kolom) => json[kolom]?.toString();

  /// Angka desimal wajib.
  double desimal(String kolom) {
    final v = json[kolom];
    if (_kosong(v)) _wajib(kolom);
    return toDoubleOrNull(v) ?? _bukan(kolom, 'angka', v);
  }

  /// Angka desimal opsional.
  double? desimalOpsional(String kolom) {
    final v = json[kolom];
    if (_kosong(v)) return null;
    return toDoubleOrNull(v) ?? _bukan(kolom, 'angka', v);
  }

  /// Bilangan bulat wajib.
  int bulat(String kolom) {
    final v = json[kolom];
    if (_kosong(v)) _wajib(kolom);
    return toIntOrNull(v) ?? _bukan(kolom, 'bilangan bulat', v);
  }

  /// Bilangan bulat opsional.
  int? bulatOpsional(String kolom) {
    final v = json[kolom];
    if (_kosong(v)) return null;
    return toIntOrNull(v) ?? _bukan(kolom, 'bilangan bulat', v);
  }

  /// Tanggal kalender wajib (kolom `date`).
  DateTime tanggal(String kolom) {
    final v = json[kolom];
    if (_kosong(v)) _wajib(kolom);
    return toDateOrNull(v) ?? _bukan(kolom, 'tanggal ISO', v);
  }

  /// Tanggal kalender opsional.
  DateTime? tanggalOpsional(String kolom) {
    final v = json[kolom];
    if (_kosong(v)) return null;
    return toDateOrNull(v) ?? _bukan(kolom, 'tanggal ISO', v);
  }

  /// Instan waktu opsional (kolom `timestamptz`).
  DateTime? waktuOpsional(String kolom) {
    final v = json[kolom];
    if (_kosong(v)) return null;
    return toDateTimeOrNull(v) ?? _bukan(kolom, 'waktu ISO', v);
  }

  /// Boolean opsional.
  bool? boolOpsional(String kolom) {
    final v = json[kolom];
    if (_kosong(v)) return null;
    return toBoolOrNull(v) ?? _bukan(kolom, 'boolean', v);
  }

  /// Objek JSON opsional (kolom `jsonb` berisi objek). Teks JSON ikut dibaca.
  Map<String, dynamic>? petaOpsional(String kolom) {
    final v = _dekode(kolom);
    if (v == null) return null;
    if (v is Map) return Map<String, dynamic>.from(v);
    return _bukan(kolom, 'objek JSON', v);
  }

  /// Daftar JSON opsional (kolom `jsonb` berisi larik). Teks JSON ikut dibaca.
  List<dynamic>? daftarOpsional(String kolom) {
    final v = _dekode(kolom);
    if (v == null) return null;
    if (v is List) return v;
    return _bukan(kolom, 'larik JSON', v);
  }

  Object? _dekode(String kolom) {
    final v = json[kolom];
    if (_kosong(v)) return null;
    if (v is String) {
      try {
        return jsonDecode(v);
      } on FormatException {
        _galat(kolom, 'bukan JSON yang valid');
      }
    }
    return v;
  }
}
