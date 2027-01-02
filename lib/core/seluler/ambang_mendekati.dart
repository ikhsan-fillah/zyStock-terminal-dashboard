/// G11. Ambang "mendekati level" di app HP (JR7, JR8). Dart murni.
///
/// Penanda `swing_status.mendekati_level` dihitung server dengan ambang tetap
/// 2% (sql/012). Ambang pilihan pengguna hanya berlaku di HP.
library;

import '../format/format_angka.dart';

/// Bawaan, sama dengan server.
const double ambangBawaan = 2;

/// Batas pilihan (USULAN JR7).
const double ambangMin = 1, ambangMaks = 5, ambangLangkah = 0.5;

/// Nilai tersimpan; yang tidak sah dibaca sebagai bawaan.
double ambangDari(Object? nilai) {
  if (nilai is! num) return ambangBawaan;
  final a = nilai.toDouble();
  final sah = a >= ambangMin && a <= ambangMaks && (a / ambangLangkah) % 1 == 0;
  return sah ? a : ambangBawaan;
}

/// "2%" atau "2,5%".
String teksAmbang(double ambang) =>
    '${formatDesimal(ambang, ambang == ambang.roundToDouble() ? 0 : 1)}%';

/// Apakah jarak [persen] masuk [ambang]. Tanpa jarak: tidak.
bool dalamAmbang(double? persen, double ambang) =>
    persen != null && persen <= ambang + 1e-9;

/// JR8. Satu-satunya penentu "mendekati level". Di ambang bawaan hasilnya
/// persis penanda server; ambang lebih longgar menambah, lebih ketat
/// mengurangi, sehingga hasilnya tidak pernah bolak-balik antar ambang.
/// [persen] dari `levelTerdekat`.
bool mendekatiAmbang({
  required bool penanda,
  required double? persen,
  required double ambang,
}) {
  if (ambang == ambangBawaan) return penanda;
  return ambang > ambangBawaan
      ? penanda || dalamAmbang(persen, ambang)
      : penanda && dalamAmbang(persen, ambang);
}
