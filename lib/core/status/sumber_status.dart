/// Status kesegaran per sumber data (Harga, ML, Broker, Berita, Analisa
/// Claude) untuk bar status. Murni Dart.
///
/// Semua fungsi di sini USULAN sampai Ikhsan menyetujui (keputusan-implementasi
/// bagian 3). "Hari bursa" berarti Senin sampai Jumat yang bukan libur bursa;
/// kalender libur BEI tercatat untuk 2026 saja (`core/berita/libur_bursa.dart`).
library;

import '../berita/hari_bursa.dart';
import '../format/format_tanggal.dart';
import 'freshness_status.dart';
import 'run_harian.dart';

/// Batas jam (WIB) setelah itu hari bursa hari ini dianggap SUDAH seharusnya
/// punya data. Cron harian mulai 20:00 WIB dan baru selesai sekitar 20:25 WIB,
/// jadi batasnya 21:00 supaya data tidak disebut basi selagi masih diambil
/// (USULAN).
const int jamBatasCronWib = 21;

/// Satu sumber di bar status: status tunggal, tanggal data terbaru, dan
/// keterangan singkat Indonesia ("Yahoo · 17 Nov", "dimatikan").
class SumberStatus {
  /// Membuat status sumber.
  const SumberStatus({
    required this.status,
    this.tanggalData,
    required this.keterangan,
  });

  /// Status tunggal (aturan e).
  final FreshnessStatus status;

  /// Tanggal data terbaru; null bila tidak ada atau tidak berlaku.
  final DateTime? tanggalData;

  /// Keterangan pendek di samping nama sumber. Tidak pernah kosong.
  final String keterangan;

  @override
  bool operator ==(Object other) =>
      other is SumberStatus &&
      other.status == status &&
      other.tanggalData == tanggalData &&
      other.keterangan == keterangan;

  @override
  int get hashCode => Object.hash(status, tanggalData, keterangan);

  @override
  String toString() => 'SumberStatus($status, $tanggalData, $keterangan)';
}

/// "17 Nov" (tanggal singkat tanpa tahun) dari tanggal kalender.
String tanggalSingkat(DateTime tanggal) =>
    '${tanggal.day} ${namaBulanSingkat(tanggal.month)}';

/// "tertinggal 2 hari bursa".
String teksTertinggal(int hari) => 'tertinggal $hari hari bursa';

/// Hari bursa terakhir yang SEHARUSNYA sudah punya data pada [sekarang]
/// (instan; dikonversi ke WIB): hari ini bila hari kerja dan jam WIB sudah
/// mencapai [jamBatasCronWib]; selain itu hari kerja terakhir sebelum hari ini.
/// Akhir pekan dan libur BEI (kalender 2026) tidak pernah jadi hari bursa.
DateTime hariBursaSeharusnya(DateTime sekarang) {
  final wib = sekarang.toUtc().add(const Duration(hours: 7));
  final hariIni = DateTime.utc(wib.year, wib.month, wib.day);
  if (hariKerja(hariIni) && wib.hour >= jamBatasCronWib) return hariIni;
  return hariKerjaTerakhir(hariIni.subtract(const Duration(days: 1)));
}

/// Apakah `ref_date` yang dipegang boleh dijadikan acuan: baris kesegarannya
/// baru diambil dari server HARI INI (tanggal WIB sama dengan [sekarang]) dan
/// pengambilan terakhirnya tidak gagal. `ref_date` dari cache lama (mis. HP
/// tanpa jaringan dua hari) bukan bukti bahwa tidak ada data yang tertinggal.
bool refDateTerpercaya({
  required DateTime sekarang,
  required DateTime? diambil,
  required bool gagal,
}) => !gagal && diambil != null && tanggalWib(diambil) == tanggalWib(sekarang);

/// Hari bursa yang dijadikan acuan "seharusnya sudah ada" (REV5, 9 Des 2026):
/// `ref_date` dari server bila ada dan [terpercaya] (lihat
/// [refDateTerpercaya]), sebab itu tanggal bursa terakhir yang benar-benar
/// punya data; libur yang belum ada di kalender app tidak dianggap tertinggal.
/// Selain itu [hariBursaSeharusnya] dari jam HP sebagai cadangan.
DateTime acuanHariBursa(
  DateTime sekarang,
  DateTime? refDate, {
  bool terpercaya = true,
}) => refDate == null || !terpercaya
    ? hariBursaSeharusnya(sekarang)
    : DateTime.utc(refDate.year, refDate.month, refDate.day);

/// Status sumber Harga untuk satu saham.
///
/// - tidak ada baris atau tanpa `last_date`: [FreshnessStatus.kosong];
/// - status per saham dari [FreshnessStatus.dariViewHarga];
/// - bila per saham segar tetapi `ref_date` sendiri tertinggal dari hari bursa
///   yang seharusnya ([hariBursaSeharusnya] pada [sekarang]): basi (cron
///   harian belum atau tidak berjalan). Selisih akhir pekan bukan basi.
/// [sumber] dipakai di keterangan, mis. "yahoo" menjadi "Yahoo".
SumberStatus statusHarga({
  required String? statusView,
  required bool isMacro,
  required int? lagDays,
  required DateTime? lastDate,
  required DateTime? refDate,
  required DateTime sekarang,
  String? sumber,
}) {
  if (lastDate == null) {
    return const SumberStatus(
      status: FreshnessStatus.kosong,
      keterangan: 'kosong',
    );
  }
  var status = FreshnessStatus.dariViewHarga(
    status: statusView,
    isMacro: isMacro,
    lagDays: lagDays,
  );
  final acuanSendiri = refDate ?? lastDate;
  var tertinggal = selisihHariBursa(lastDate, acuanSendiri);

  // Acuan global: ref_date tertinggal dari hari bursa yang seharusnya.
  final seharusnya = hariBursaSeharusnya(sekarang);
  final tertinggalGlobal = selisihHariBursa(acuanSendiri, seharusnya);
  if (status == FreshnessStatus.segar && tertinggalGlobal > 0 && !isMacro) {
    status = FreshnessStatus.basi;
    tertinggal = selisihHariBursa(lastDate, seharusnya);
  }

  final awal = (sumber == null || sumber.isEmpty)
      ? ''
      : '${sumber[0].toUpperCase()}${sumber.substring(1)} · ';
  final tgl = tanggalSingkat(lastDate);
  final ket = switch (status) {
    FreshnessStatus.basi when tertinggal > 0 =>
      '$awal$tgl · ${teksTertinggal(tertinggal)}',
    FreshnessStatus.basi => '$awal$tgl · basi',
    _ => '$awal$tgl',
  };
  return SumberStatus(status: status, tanggalData: lastDate, keterangan: ket);
}

/// Status sumber ML dari prediksi terbaru satu saham.
///
/// [tanggalPrediksi] = `trade_date`, [dibuatPada] = `created_at` (instan, untuk
/// jam WIB), [refDate] = acuan harga. Tanpa prediksi: kosong. [refDate] belum
/// diketahui: sebagian (ada data, tetapi kesegarannya belum bisa dinilai).
SumberStatus statusMl({
  required DateTime? tanggalPrediksi,
  required DateTime? dibuatPada,
  required DateTime? refDate,
}) {
  if (tanggalPrediksi == null) {
    return const SumberStatus(
      status: FreshnessStatus.kosong,
      keterangan: 'kosong',
    );
  }
  final tgl = tanggalSingkat(tanggalPrediksi);
  final jam = dibuatPada == null
      ? ''
      : ' ${formatWib(dibuatPada).substring(0, 5)}';
  if (refDate == null) {
    return SumberStatus(
      status: FreshnessStatus.sebagian,
      tanggalData: tanggalPrediksi,
      keterangan: '$tgl$jam · acuan belum ada',
    );
  }
  final tertinggal = selisihHariBursa(tanggalPrediksi, refDate);
  if (tertinggal > 0) {
    return SumberStatus(
      status: FreshnessStatus.basi,
      tanggalData: tanggalPrediksi,
      keterangan: '$tgl · ${teksTertinggal(tertinggal)}',
    );
  }
  return SumberStatus(
    status: FreshnessStatus.segar,
    tanggalData: tanggalPrediksi,
    keterangan: '$tgl$jam',
  );
}

/// Status sumber Berita. [status] dari `statusBerita` (konfigurasi fitur);
/// [diambilTerakhir] = waktu pengambilan terbaru (instan) bila ada.
SumberStatus statusSumberBerita({
  required FreshnessStatus status,
  required DateTime? diambilTerakhir,
}) {
  final tgl = diambilTerakhir == null ? null : tanggalWib(diambilTerakhir);
  final ket = switch (status) {
    FreshnessStatus.dimatikan => 'dimatikan',
    FreshnessStatus.kosong => 'kosong',
    FreshnessStatus.sebagian => 'sebagian',
    FreshnessStatus.segar || FreshnessStatus.basi =>
      tgl == null
          ? status.label.toLowerCase()
          : 'diambil ${tanggalSingkat(tgl)}',
  };
  return SumberStatus(status: status, tanggalData: tgl, keterangan: ket);
}

/// Status sumber Analisa Claude dari tanggal analisa terbaru ([terakhir]).
/// Tanpa analisa: kosong. Tertinggal dari [acuan] (hari bursa): basi, dengan
/// keterangan "terakhir 14 Nov".
SumberStatus statusAnalisa({
  required DateTime? terakhir,
  required DateTime? acuan,
}) {
  if (terakhir == null) {
    return const SumberStatus(
      status: FreshnessStatus.kosong,
      keterangan: 'kosong',
    );
  }
  final ket = 'terakhir ${tanggalSingkat(terakhir)}';
  final basi = acuan != null && selisihHariBursa(terakhir, acuan) > 0;
  return SumberStatus(
    status: basi ? FreshnessStatus.basi : FreshnessStatus.segar,
    tanggalData: terakhir,
    keterangan: ket,
  );
}

/// Status sumber "Status swing" (evaluasi sentuhan malam hari, USULAN 3 Des
/// 2026). Memakai enum status data yang sudah ada (aturan e):
/// - tabel terbaca tetapi tanpa baris ([adaBaris] false): kosong;
/// - evaluasi terbaru ([dievaluasiTerakhir], instan) sudah mencakup hari bursa
///   terakhir ([acuan]): segar;
/// - tertinggal satu hari bursa: sebagian; lebih dari itu: basi.
/// Hari bursa dihitung dengan kalender hari bursa yang sudah ada
/// ([selisihHariBursa]). [acuan] belum diketahui atau tanggal evaluasi tidak
/// ada: sebagian (ada data, kesegarannya belum bisa dinilai).
SumberStatus statusSwing({
  required bool adaBaris,
  required DateTime? dievaluasiTerakhir,
  required DateTime? acuan,
}) {
  if (!adaBaris) {
    return const SumberStatus(
      status: FreshnessStatus.kosong,
      keterangan: 'kosong',
    );
  }
  if (dievaluasiTerakhir == null) {
    return const SumberStatus(
      status: FreshnessStatus.sebagian,
      keterangan: 'tanggal evaluasi belum ada',
    );
  }
  final tanggal = tanggalWib(dievaluasiTerakhir);
  final tgl = tanggalSingkat(tanggal);
  if (acuan == null) {
    return SumberStatus(
      status: FreshnessStatus.sebagian,
      tanggalData: tanggal,
      keterangan: 'dievaluasi $tgl · acuan belum ada',
    );
  }
  final tertinggal = selisihHariBursa(tanggal, acuan);
  return switch (tertinggal) {
    0 => SumberStatus(
      status: FreshnessStatus.segar,
      tanggalData: tanggal,
      keterangan: 'dievaluasi $tgl',
    ),
    1 => SumberStatus(
      status: FreshnessStatus.sebagian,
      tanggalData: tanggal,
      keterangan: 'dievaluasi $tgl · ${teksTertinggal(1)}',
    ),
    _ => SumberStatus(
      status: FreshnessStatus.basi,
      tanggalData: tanggal,
      keterangan: 'dievaluasi $tgl · ${teksTertinggal(tertinggal)}',
    ),
  };
}

/// Keterangan generik untuk sumber yang statusnya sudah ditentukan di tempat
/// lain (mis. Broker dari `KeadaanBroker`). [tanggal] opsional.
SumberStatus statusDenganKata({
  required FreshnessStatus status,
  DateTime? tanggal,
  int hariTertinggal = 0,
  String? kata,
}) {
  final ket =
      kata ??
      switch (status) {
        FreshnessStatus.segar =>
          tanggal == null ? 'segar' : tanggalSingkat(tanggal),
        FreshnessStatus.sebagian => 'sebagian',
        FreshnessStatus.basi =>
          hariTertinggal > 0 ? teksTertinggal(hariTertinggal) : 'basi',
        FreshnessStatus.kosong => 'kosong',
        FreshnessStatus.dimatikan => 'dimatikan',
      };
  return SumberStatus(status: status, tanggalData: tanggal, keterangan: ket);
}

/// Label tag harga: "HARGA SEGAR", atau untuk basi yang tertinggal
/// "HARGA BASI · 2 HARI BURSA" (tertinggal N hari bursa, bukan hari kalender).
String labelTagHarga(FreshnessStatus status, {int? hariTertinggal}) {
  if (status == FreshnessStatus.basi &&
      hariTertinggal != null &&
      hariTertinggal > 0) {
    return 'HARGA BASI · $hariTertinggal HARI BURSA';
  }
  return 'HARGA ${status.label}';
}

/// Menambah keterangan penyebab bila status Harga sudah basi dan run harian
/// hari acuan tidak tercatat ([KeadaanRunHarian.gagal]). Status tidak diubah:
/// tanda basi tetap dari tanggal data. Keadaan lain tidak mengubah keterangan.
/// USULAN: kata "run harian gagal" menunggu desain desktop.
SumberStatus tambahKeteranganRunHarian(
  SumberStatus s,
  KeadaanRunHarian? keadaan,
) {
  if (s.status != FreshnessStatus.basi || keadaan != KeadaanRunHarian.gagal) {
    return s;
  }
  return SumberStatus(
    status: s.status,
    tanggalData: s.tanggalData,
    keterangan: '${s.keterangan} · run harian gagal',
  );
}
