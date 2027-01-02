/// H4: kondisi jenuh bawah ringkas untuk pil di bawah harga dan garis support
/// di chart Detail HP (HJ3).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_status.dart' show waktuSekarangProvider;
import '../../core/berita/hari_bursa.dart';
import '../../core/chart/garis_jenuh.dart';
import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/pemindai/jenuh_bawah.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart';
import '../detail/jenuh_bawah/data_jenuh_bawah.dart';
import '../detail/jenuh_bawah/model_tab_jenuh.dart';
import '../ihsg/data_pemindai.dart' show barisPemindaiProvider;
import 'data_teknikal_hp.dart';

/// Kondisi ringkas satu saham. [hari] null bila sumbernya server (tanpa
/// riwayat per hari).
typedef RingkasJenuhHp = ({
  KondisiJenuh? kondisi,
  String teks,
  double? support,
  List<HariJenuh>? hari,
  DateTime? mulai,
  DateTime tanggal,
});

/// HJ3: dari hasil app bila sudah ada, selain itu dari server. Tidak memicu
/// unduhan 1.300 bar. Null untuk IHSG, fitur dimatikan, atau tanpa data.
final ringkasJenuhHpProvider = Provider.family<RingkasJenuhHp?, String>((
  ref,
  kode,
) {
  if (isIndeks(kode) || ref.watch(jenuhBawahDimatikanProvider)) return null;
  // Dipantau juga supaya pil dihitung ulang saat bagian dibuka.
  final dipilih = ref.watch(bagianDetailProvider) == BagianDetail.jenuh;
  final app = hasilJenuhBawahProvider(kode);
  final sudahAda = ref.watch(app.exists);
  final hasil = dipilih || sudahAda ? ref.watch(app).value : null;
  final hariBursa = hariBursaSeharusnya(ref.watch(waktuSekarangProvider));
  final h = hasil?.terakhir;
  if (h != null) {
    final basi =
        statusJenuh(hasil!, hariBursaTerakhir: hariBursa) ==
        FreshnessStatus.basi;
    return (
      kondisi: h.kondisi,
      teks: teksSejakJenuh(h, basi: basi, diperbarui: pantauDiperbarui(hasil)),
      support: h.support,
      hari: hasil.hari,
      mulai: h.mulai,
      tanggal: h.tanggal,
    );
  }
  // JB17 (tanggal harus sama dengan angka harian) sudah diterapkan di daftar.
  final j = ref
      .watch(barisPemindaiProvider)
      .value
      ?.where((b) => b.kode == kode)
      .firstOrNull
      ?.jenuh;
  final k = j?.kondisi;
  final tanggal = j?.tanggal;
  if (j == null || k == null || tanggal == null) return null;
  return (
    kondisi: k,
    teks: teksUmurServer(
      k,
      umur: j.umurBar,
      mulai: j.mulai,
      tanggal: tanggal,
      hariBursa: hariBursa,
    ),
    support: j.support,
    hari: null,
    mulai: j.mulai,
    tanggal: tanggal,
  );
});

/// Kondisi satu saham untuk kartu watchlist.
typedef KondisiKartuHp = ({KondisiJenuh kondisi, int? umur});

/// HJ13. Null = tanpa kondisi, belum dihitung, atau dimatikan.
final kondisiKartuHpProvider = Provider.family<KondisiKartuHp?, String>((
  ref,
  kode,
) {
  if (ref.watch(jenuhBawahDimatikanProvider)) return null;
  final j = ref
      .watch(barisPemindaiProvider)
      .value
      ?.where((b) => b.kode == kode)
      .firstOrNull
      ?.jenuh;
  final k = j?.kondisi;
  return k == null ? null : (kondisi: k, umur: j?.umurBar);
});

/// Umur kondisi dari angka server. Server tidak menyimpan apakah Pantau umur 0
/// itu pembaruan, jadi kata "mulai" tidak dipakai untuknya; [sebutMulai]
/// menambahkannya untuk Berbalik dan Batal (dipakai di daftar).
String teksUmurServer(
  KondisiJenuh k, {
  required int? umur,
  required DateTime? mulai,
  required DateTime tanggal,
  required DateTime hariBursa,
  bool sebutMulai = false,
}) {
  if (umur != null && umur > 0) return teksUmurJenuh(k, umur);
  final awalan = sebutMulai && k != KondisiJenuh.pantau ? 'mulai ' : '';
  if (selisihHariBursa(tanggal, hariBursa) < 1) return '${awalan}hari ini';
  return mulai == null ? teksKosong : '$awalan${formatTanggal(mulai)}';
}

/// Garis support untuk chart dengan bar [tanggalBar] (terlama dulu).
JenuhChart? jenuhChartHp(RingkasJenuhHp? r, List<DateTime> tanggalBar) {
  if (r == null) return null;
  final hari = r.hari;
  if (hari != null) return JenuhChart.susun(hari, tanggalBar);
  final mulai = r.mulai, support = r.support;
  if (mulai == null || support == null) return null;
  return JenuhChart.satu(
    mulai: mulai,
    sampai: r.tanggal,
    support: support,
    tanggalBar: tanggalBar,
  );
}
