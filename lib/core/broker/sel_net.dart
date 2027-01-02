/// Sel hari untuk grafik net broker per hari. Murni Dart, dipakai desktop dan
/// HP.
library;

import '../../data/models/broker_models.dart';
import '../berita/hari_bursa.dart';
import '../status/freshness_status.dart';
import 'cakupan_hari.dart';

/// Satu sel hari pada grafik net per hari.
typedef SelNet = ({DateTime tanggal, NetHarianBroker? data});

/// Menyusun sel untuk [hari] hari bursa berakhir pada [acuan]. Hari tanpa
/// data menjadi sel kosong (bolong), bukan net 0.
List<SelNet> susunSelNet(List<NetHarianBroker> data, DateTime acuan, int hari) {
  final peta = {
    for (final d in data)
      DateTime.utc(d.tanggal.year, d.tanggal.month, d.tanggal.day): d,
  };
  return [
    for (final t in hariBursaTerakhir(acuan, hari)) (tanggal: t, data: peta[t]),
  ];
}

/// Sel yang digambar: mulai dari hari berdata pertama, supaya hari sebelum
/// pengambilan data dimulai tidak menjadi deretan kolom kosong. Hari bolong
/// sesudahnya tetap ada (○). Tanpa satu pun data, semua sel dikembalikan.
/// USULAN (26 Nov 2026).
List<SelNet> selTampil(List<SelNet> sel) {
  final i = sel.indexWhere((s) => s.data != null);
  return i <= 0 ? sel : sel.sublist(i);
}

/// Apakah [s] hari janggal pada grafik yang membaca [janggal] (✕, tidak
/// dihitung). Hari janggal tidak dianggap terisi.
bool selJanggal(SelNet s, bool Function(NetHarianBroker) janggal) =>
    s.data != null && janggal(s.data!);

/// Status panel dari cakupan: kosong, sebagian, atau segar.
FreshnessStatus statusNetPerHari(CakupanHari c) => c.kosong
    ? FreshnessStatus.kosong
    : (c.sebagian ? FreshnessStatus.sebagian : FreshnessStatus.segar);
