/// Hitungan empat grafik net per hari (TB3 dan TB4). Murni Dart.
library;

import 'dart:math' as math;

import '../../data/models/broker_models.dart';
import 'sel_net.dart';

/// Satu grafik: nilai yang dibaca dan kapan harinya janggal untuk grafik itu.
typedef GrafikNet = ({
  double? Function(NetHarianBroker) nilai,
  bool Function(NetHarianBroker) janggal,
});

/// Nilai [g] pada hari [s]; null bila bolong, janggal, atau kolomnya kosong.
/// Nol sungguhan tetap 0.
double? nilaiSelNet(SelNet s, GrafikNet g) =>
    s.data == null || selJanggal(s, g.janggal) ? null : g.nilai(s.data!);

/// TB3. Skala bersama grafik sebaris: |nilai| terbesar dari semua [grafik],
/// dibulatkan ke atas. Grafik yang kosong tidak ikut. 0 bila tidak ada nilai
/// selain nol.
double skalaBarisNet(List<SelNet> sel, List<GrafikNet> grafik) {
  var maks = 0.0;
  for (final g in grafik) {
    for (final s in sel) {
      final v = nilaiSelNet(s, g);
      if (v != null) maks = math.max(maks, v.abs());
    }
  }
  return bulatkanSkala(maks);
}

/// Angka sumbu yang enak dibaca: 1, 2, 2,5, 5, atau 10 kali pangkat sepuluh,
/// tidak kurang dari [maks]. 0 tetap 0. USULAN (kanvas 9c).
double bulatkanSkala(double maks) {
  if (maks <= 0) return 0;
  final pangkat = math.pow(10, (math.log(maks) / math.ln10).floor()).toDouble();
  for (final q in const [1.0, 2.0, 2.5, 5.0]) {
    if (q * pangkat >= maks * (1 - 1e-9)) return q * pangkat;
  }
  return 10 * pangkat;
}

/// TB4. Indeks hari yang disorot: [pilih] bila masih ada di [sel], selain itu
/// hari terakhir. Null bila tidak ada hari.
int? indeksSorot(List<SelNet> sel, DateTime? pilih) {
  if (sel.isEmpty) return null;
  final i = sel.indexWhere((s) => s.tanggal == pilih);
  return i < 0 ? sel.length - 1 : i;
}

/// TB4. Hari sesudah sorot digeser [arah] hari (−1 kiri, +1 kanan), berhenti di
/// ujung. Null bila tidak ada hari.
DateTime? geserSorot(List<SelNet> sel, DateTime? pilih, int arah) {
  final i = indeksSorot(sel, pilih);
  if (i == null) return null;
  return sel[(i + arah).clamp(0, sel.length - 1)].tanggal;
}
