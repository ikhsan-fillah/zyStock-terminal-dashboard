/// Nada batang histogram MACD (WI3, WI4). Dart murni.
library;

/// Empat nada batang: sisi nol (naik/turun) dan arah geraknya (kuat/pudar).
enum NadaHistogram { naikKuat, naikPudar, turunKuat, turunPudar }

/// WI4. Kuat bila batang membesar menjauhi nol dibanding hari bursa
/// [sebelumnya], atau bila tidak ada nilai sebelumnya. Nilai yang sama persis
/// dihitung pudar. Nol termasuk sisi atas.
NadaHistogram nadaHistogram(double nilai, double? sebelumnya) {
  final naik = nilai >= 0;
  final kuat =
      sebelumnya == null || (naik ? nilai > sebelumnya : nilai < sebelumnya);
  if (naik) return kuat ? NadaHistogram.naikKuat : NadaHistogram.naikPudar;
  return kuat ? NadaHistogram.turunKuat : NadaHistogram.turunPudar;
}
