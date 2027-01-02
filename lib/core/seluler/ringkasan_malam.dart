/// Penyusun ringkasan malam. Murni Dart: masukan sudah berupa angka dan status
/// dari server; tidak ada ambang 2% atau status yang dihitung di sini.
///
/// Aturan d: bagian yang tidak bisa dihitung (data belum masuk, atau belum ada
/// catatan pembanding) bernilai null dan ditulis "-"; daftar kosong berarti
/// sudah dihitung dan memang 0. Bagian yang saklarnya mati tidak disimpan.
library;

import 'ambang_mendekati.dart';
import '../format/format_tanggal.dart';
import '../status/freshness_status.dart';
import '../swing/status_sentuh.dart';

/// Batas bar bursa sebelum entry (parameter `p_batas_bar` fungsi server,
/// USULAN). Hanya dipakai untuk "akan kedaluwarsa besok".
const int batasBarSebelumEntry = 10;

/// Paling banyak ringkasan yang disimpan di HP (R3).
const int maksRingkasanTersimpan = 10;

/// Bagian ringkasan yang bisa dimatikan di Pengaturan.
enum BagianRingkasan {
  /// Status level swing yang berubah.
  status,

  /// Mendekati level (dari server).
  mendekati,

  /// Analisa yang kedaluwarsa pada bar berikutnya.
  kedaluwarsaBesok,

  /// BIG atau RITEL berubah jadi konsisten.
  bigRitel,

  /// Perhatian baru.
  perhatian,

  /// Analisa baru tersimpan (bawaan mati).
  analisaBaru,

  /// Kesegaran data.
  kesegaran,
}

/// Satu analisa yang dipantau.
class AnalisaPantau {
  /// Membuat analisa pantau.
  const AnalisaPantau({
    required this.id,
    required this.kode,
    this.status,
    this.mendekati = false,
    this.tutup,
    this.zonaBawah,
    this.zonaAtas,
    this.sl,
    this.tp1,
    this.tp2,
    this.tp1SudahTersentuh = false,
    this.barSetelahAcuan,
    this.digantikan = false,
    this.keluarAntrean = false,
  });

  /// Salinan dengan penanda mendekati menurut ambang pilihan (JR8).
  AnalisaPantau denganMendekati(bool nilai) => AnalisaPantau(
    id: id,
    kode: kode,
    status: status,
    mendekati: nilai,
    tutup: tutup,
    zonaBawah: zonaBawah,
    zonaAtas: zonaAtas,
    sl: sl,
    tp1: tp1,
    tp2: tp2,
    tp1SudahTersentuh: tp1SudahTersentuh,
    barSetelahAcuan: barSetelahAcuan,
    digantikan: digantikan,
    keluarAntrean: keluarAntrean,
  );

  /// `swing_analisa.id`.
  final String id;

  /// Kode saham.
  final String kode;

  /// Status server; null bila belum ada baris `swing_status`.
  final StatusSentuh? status;

  /// `swing_status.mendekati_level` apa adanya.
  final bool mendekati;

  /// Harga tutup pada tanggal data, bila diketahui.
  final double? tutup;

  /// Level analisa.
  final double? zonaBawah, zonaAtas, sl, tp1, tp2;

  /// TP1 sudah pernah tersentuh (target berikutnya TP2).
  final bool tp1SudahTersentuh;

  /// Jumlah bar harga sesudah tanggal acuan; null bila tidak diketahui.
  final int? barSetelahAcuan;

  /// Sudah digantikan analisa lain: tidak ikut dipantau.
  final bool digantikan;

  /// Tidak lagi di "Perlu keputusan": ditutup server sesudah TP2 atau SL, atau
  /// 3 hari bursa tanpa analisa baru.
  final bool keluarAntrean;

  /// Masih menuntut keputusan.
  bool get perluKeputusan =>
      (status?.menuntutKeputusan ?? false) && !keluarAntrean;
}

/// Arah konsisten kelompok broker menurut server.
enum ArahKelompok {
  /// Konsisten akumulasi.
  akum,

  /// Konsisten distribusi.
  dist,

  /// Tidak konsisten.
  tidak,
}

/// Perhatian harian yang bisa muncul sebagai "baru".
enum JenisPerhatianBaru {
  /// Stoch RSI di atas 95.
  stochAtas('Stoch RSI di atas 95'),

  /// Stoch RSI di bawah 5.
  stochBawah('Stoch RSI di bawah 5'),

  /// Naik 4% atau lebih.
  naik4('naik 4% atau lebih'),

  /// Turun 4% atau lebih.
  turun4('turun 4% atau lebih');

  const JenisPerhatianBaru(this.teks);

  /// Teks tampil.
  final String teks;
}

/// Keadaan satu saham watchlist pada tanggal data.
class SahamPantau {
  /// Membuat saham pantau.
  const SahamPantau({
    required this.kode,
    this.adaB = false,
    this.angkaTerbaru = false,
    this.brokerMasuk = false,
    this.big = ArahKelompok.tidak,
    this.ritel = ArahKelompok.tidak,
    this.perhatian = const {},
  });

  /// Kode saham.
  final String kode;

  /// Saham B (`watchlist.broker_collect`).
  final bool adaB;

  /// Baris `v_orbit_harian` hari ke-0 bertanggal tanggal data.
  final bool angkaTerbaru;

  /// Broker tanggal data sudah tertangkap.
  final bool brokerMasuk;

  /// Arah BIG dan RITEL menurut server.
  final ArahKelompok big, ritel;

  /// Perhatian pada tanggal data.
  final Set<JenisPerhatianBaru> perhatian;
}

/// Catatan keadaan malam sebelumnya, disimpan di HP sebagai pembanding.
class KeadaanMalam {
  /// Membuat catatan.
  const KeadaanMalam({
    this.status = const {},
    this.idAnalisa = const {},
    this.big = const {},
    this.ritel = const {},
    this.perhatian = const {},
  });

  /// Membaca dari JSON. Isi yang tidak dikenal diabaikan.
  factory KeadaanMalam.dariJson(Map<String, dynamic> j) {
    Map<String, T> peta<T>(Object? v, T? Function(Object?) ubah) {
      if (v is! Map) return {};
      final hasil = <String, T>{};
      v.forEach((k, isi) {
        final u = ubah(isi);
        if (k is String && u != null) hasil[k] = u;
      });
      return hasil;
    }

    ArahKelompok? arah(Object? v) =>
        ArahKelompok.values.where((a) => a.name == v).firstOrNull;

    return KeadaanMalam(
      status: peta(j['status'], (v) => v is String ? v : null),
      idAnalisa: {
        for (final v in (j['idAnalisa'] as List?) ?? const [])
          if (v is String) v,
      },
      big: peta(j['big'], arah),
      ritel: peta(j['ritel'], arah),
      perhatian: peta(
        j['perhatian'],
        (v) => v is List
            ? {
                for (final n in v)
                  ?JenisPerhatianBaru.values
                      .where((p) => p.name == n)
                      .firstOrNull,
              }
            : null,
      ),
    );
  }

  /// Status per id analisa (teks database).
  final Map<String, String> status;

  /// Id analisa yang sudah pernah terlihat.
  final Set<String> idAnalisa;

  /// Arah BIG dan RITEL per saham.
  final Map<String, ArahKelompok> big, ritel;

  /// Perhatian per saham.
  final Map<String, Set<JenisPerhatianBaru>> perhatian;

  /// Bentuk JSON.
  Map<String, dynamic> keJson() => {
    'status': status,
    'idAnalisa': idAnalisa.toList(),
    'big': {for (final e in big.entries) e.key: e.value.name},
    'ritel': {for (final e in ritel.entries) e.key: e.value.name},
    'perhatian': {
      for (final e in perhatian.entries)
        e.key: [for (final p in e.value) p.name],
    },
  };
}

/// Kesegaran data pada tanggal ringkasan.
class KesegaranRingkasan {
  /// Membuat kesegaran.
  const KesegaranRingkasan({
    required this.harga,
    required this.ihsgMasuk,
    required this.statusSwing,
    required this.brokerMasuk,
    required this.brokerTotal,
    this.angkaMasuk = true,
  });

  /// Membaca dari JSON.
  factory KesegaranRingkasan.dariJson(Map<String, dynamic> j) =>
      KesegaranRingkasan(
        harga: _status(j['harga']),
        ihsgMasuk: j['ihsgMasuk'] == true,
        statusSwing: _status(j['statusSwing']),
        brokerMasuk: j['brokerMasuk'] is int ? j['brokerMasuk'] as int : null,
        brokerTotal: j['brokerTotal'] is int ? j['brokerTotal'] as int : 0,
        angkaMasuk: j['angkaMasuk'] != false,
      );

  static FreshnessStatus _status(Object? v) =>
      FreshnessStatus.values.where((s) => s.name == v).firstOrNull ??
      FreshnessStatus.kosong;

  /// Harga saham yang dipantau.
  final FreshnessStatus harga;

  /// IHSG tanggal data sudah masuk.
  final bool ihsgMasuk;

  /// Evaluasi status swing.
  final FreshnessStatus statusSwing;

  /// Saham B yang brokernya sudah masuk; null bila tidak terbaca.
  final int? brokerMasuk;

  /// Jumlah saham B.
  final int brokerTotal;

  /// Angka harian (Perhatian, BIG, RITEL) tanggal data sudah terbaca.
  final bool angkaMasuk;

  /// Status broker.
  FreshnessStatus get broker {
    if (brokerTotal == 0) return FreshnessStatus.kosong;
    final n = brokerMasuk;
    if (n == null || n == 0) return FreshnessStatus.basi;
    return n < brokerTotal ? FreshnessStatus.sebagian : FreshnessStatus.segar;
  }

  /// Harga yang dipantau belum seluruhnya masuk.
  bool get hargaBelumLengkap =>
      !ihsgMasuk ||
      harga == FreshnessStatus.basi ||
      harga == FreshnessStatus.sebagian;

  /// Evaluasi status belum mencakup semua analisa berjalan.
  bool get statusBelumLengkap =>
      statusSwing == FreshnessStatus.basi ||
      statusSwing == FreshnessStatus.sebagian;

  /// Data yang ditunggu sampai 22.15: harga, evaluasi swing, broker, dan
  /// angka harian.
  bool get dataUtamaMasuk =>
      !hargaBelumLengkap &&
      !statusBelumLengkap &&
      angkaMasuk &&
      (brokerTotal == 0 || brokerMasuk == brokerTotal);

  /// Bentuk JSON.
  Map<String, dynamic> keJson() => {
    'harga': harga.name,
    'ihsgMasuk': ihsgMasuk,
    'statusSwing': statusSwing.name,
    'brokerMasuk': brokerMasuk,
    'brokerTotal': brokerTotal,
    'angkaMasuk': angkaMasuk,
  };
}

/// Satu baris isi ringkasan.
class ButirRingkasan {
  /// Membuat butir.
  const ButirRingkasan({
    required this.kode,
    this.dari,
    this.ke,
    this.perluKeputusan = false,
    this.tutup,
    this.persen,
    this.level,
    this.nilaiLevel,
    this.kelompok,
    this.arah,
    this.perhatian,
  });

  /// Membaca dari JSON; null bila tanpa kode.
  static ButirRingkasan? dariJson(Object? j) {
    if (j is! Map || j['kode'] is! String) return null;
    StatusSentuh? status(Object? v) =>
        StatusSentuh.values.where((s) => s.name == v).firstOrNull;
    double? angka(Object? v) => v is num ? v.toDouble() : null;
    return ButirRingkasan(
      kode: j['kode'] as String,
      dari: status(j['dari']),
      ke: status(j['ke']),
      perluKeputusan: j['perluKeputusan'] == true,
      tutup: angka(j['tutup']),
      persen: angka(j['persen']),
      level: j['level'] is String ? j['level'] as String : null,
      nilaiLevel: angka(j['nilaiLevel']),
      kelompok: j['kelompok'] is String ? j['kelompok'] as String : null,
      arah: ArahKelompok.values.where((a) => a.name == j['arah']).firstOrNull,
      perhatian: JenisPerhatianBaru.values
          .where((p) => p.name == j['perhatian'])
          .firstOrNull,
    );
  }

  /// Kode saham.
  final String kode;

  /// Status sebelum dan sesudah.
  final StatusSentuh? dari, ke;

  /// Status baru menuntut keputusan.
  final bool perluKeputusan;

  /// Harga tutup, jarak ke level (persen), nama level, dan nilainya.
  final double? tutup, persen;

  /// Nama level: "Zona entry", "SL", "TP1", atau "TP2".
  final String? level;

  /// Nilai level.
  final double? nilaiLevel;

  /// "BIG" atau "RITEL".
  final String? kelompok;

  /// Arah baru kelompok.
  final ArahKelompok? arah;

  /// Perhatian baru.
  final JenisPerhatianBaru? perhatian;

  /// Bentuk JSON.
  Map<String, dynamic> keJson() => {
    'kode': kode,
    'dari': ?dari?.name,
    'ke': ?ke?.name,
    if (perluKeputusan) 'perluKeputusan': true,
    'tutup': ?tutup,
    'persen': ?persen,
    'level': ?level,
    'nilaiLevel': ?nilaiLevel,
    'kelompok': ?kelompok,
    'arah': ?arah?.name,
    'perhatian': ?perhatian?.name,
  };
}

/// Satu ringkasan malam yang disimpan.
class RingkasanMalam {
  /// Membuat ringkasan.
  const RingkasanMalam({
    required this.tanggal,
    required this.disusunPada,
    required this.bagian,
    required this.jumlahPerluKeputusan,
    required this.kesegaran,
    this.tampilKesegaran = true,
    this.ambang = ambangBawaan,
  });

  /// Membaca dari JSON; null bila rusak.
  static RingkasanMalam? dariJson(Object? j) {
    if (j is! Map) return null;
    final iso = j['tanggal'];
    final tanggal = iso is String ? tanggalDariIso(iso) : null;
    final waktu = j['disusunPada'];
    final disusun = waktu is String ? DateTime.tryParse(waktu) : null;
    final kesegaran = j['kesegaran'];
    final bagian = j['bagian'];
    if (tanggal == null ||
        disusun == null ||
        kesegaran is! Map ||
        bagian is! Map) {
      return null;
    }
    final isi = <BagianRingkasan, List<ButirRingkasan>?>{};
    for (final b in BagianRingkasan.values) {
      if (!bagian.containsKey(b.name)) continue;
      final daftar = bagian[b.name];
      isi[b] = daftar is List
          ? [for (final x in daftar) ?ButirRingkasan.dariJson(x)]
          : null;
    }
    final n = j['jumlahPerluKeputusan'];
    return RingkasanMalam(
      tanggal: tanggal,
      disusunPada: disusun.toUtc(),
      bagian: isi,
      jumlahPerluKeputusan: n is int ? n : null,
      kesegaran: KesegaranRingkasan.dariJson(
        Map<String, dynamic>.from(kesegaran),
      ),
      tampilKesegaran: j['tampilKesegaran'] != false,
      ambang: ambangDari(j['ambang']),
    );
  }

  /// Tanggal bursa data.
  final DateTime tanggal;

  /// Waktu disusun (UTC).
  final DateTime disusunPada;

  /// Isi per bagian. Kunci tidak ada = saklar mati; nilai null = tidak bisa
  /// dihitung ("-"); daftar kosong = 0.
  final Map<BagianRingkasan, List<ButirRingkasan>?> bagian;

  /// Analisa yang menunggu keputusan; null bila status belum dievaluasi.
  final int? jumlahPerluKeputusan;

  /// Kesegaran data. Selalu dihitung: dipakai untuk "belum masuk".
  final KesegaranRingkasan kesegaran;

  /// Saklar "Kesegaran data" saat disusun.
  final bool tampilKesegaran;

  /// Ambang "mendekati level" saat disusun (JR9).
  final double ambang;

  /// Jumlah hal di judul "N hal perlu dilihat" (artboard 9): tiap soal level,
  /// ditambah satu per saham yang punya perhatian baru (PUTUSAN 14 Des 2026).
  int get jumlahHal =>
      [
        BagianRingkasan.status,
        BagianRingkasan.mendekati,
        BagianRingkasan.kedaluwarsaBesok,
      ].fold(0, (n, b) => n + (bagian[b]?.length ?? 0)) +
      {
        for (final b
            in bagian[BagianRingkasan.perhatian] ?? const <ButirRingkasan>[])
          b.kode,
      }.length;

  /// Bentuk JSON.
  Map<String, dynamic> keJson() => {
    'tanggal': tanggal.toIso8601String().substring(0, 10),
    'disusunPada': disusunPada.toUtc().toIso8601String(),
    'bagian': {
      for (final e in bagian.entries)
        e.key.name: e.value == null
            ? null
            : [for (final b in e.value!) b.keJson()],
    },
    'jumlahPerluKeputusan': jumlahPerluKeputusan,
    'kesegaran': kesegaran.keJson(),
    if (ambang != ambangBawaan) 'ambang': ambang,
    'tampilKesegaran': tampilKesegaran,
  };
}

/// Level terdekat dari harga tutup [a], atau null bila statusnya tidak punya
/// level yang diukur. Dipakai ringkasan malam dan strip swing di Detail.
({String nama, double nilai, double persen})? levelTerdekat(AnalisaPantau a) {
  final tutup = a.tutup;
  if (tutup == null || tutup <= 0) return null;
  // Level yang sama dengan yang diukur server (sql/012); hanya untuk ditulis.
  final calon = switch (a.status) {
    StatusSentuh.menungguEntry => [
      ('Zona entry', a.zonaAtas),
      ('Zona entry', a.zonaBawah),
    ],
    StatusSentuh.entryTersentuh || StatusSentuh.tp1Tersentuh => [
      a.tp1SudahTersentuh ? ('TP2', a.tp2) : ('TP1', a.tp1),
      ('SL', a.sl),
    ],
    _ => const <(String, double?)>[],
  };
  ({String nama, double nilai, double persen})? hasil;
  for (final (nama, nilai) in calon) {
    if (nilai == null) continue;
    final persen = (tutup - nilai).abs() / tutup * 100;
    if (hasil == null || persen < hasil.persen) {
      hasil = (nama: nama, nilai: nilai, persen: persen);
    }
  }
  return hasil;
}

/// Menyusun ringkasan tanggal [tanggal] dan catatan pembanding berikutnya.
///
/// [sebelum] null berarti ringkasan pertama: perubahan tidak bisa dihitung.
/// Saham di [dibisukan] tidak muncul di ringkasan, tetapi catatannya tetap
/// diperbarui supaya tidak membanjir saat dibunyikan lagi.
({RingkasanMalam ringkasan, KeadaanMalam keadaan}) susunRingkasan({
  required DateTime tanggal,
  required DateTime disusunPada,
  required List<AnalisaPantau> analisa,
  required List<SahamPantau> saham,
  required KesegaranRingkasan kesegaran,
  required Set<BagianRingkasan> aktif,
  Set<String> dibisukan = const {},
  KeadaanMalam? sebelum,
  double ambang = ambangBawaan,
}) {
  final statusDinilai = kesegaran.statusSwing != FreshnessStatus.basi;
  final berubah = <ButirRingkasan>[];
  final dekat = <ButirRingkasan>[];
  final besok = <ButirRingkasan>[];
  final baru = <ButirRingkasan>[];
  var perluKeputusan = 0;
  var umurTidakDiketahui = false;

  final statusBaru = <String, String>{...?sebelum?.status};
  final idBaru = <String>{...?sebelum?.idAnalisa};

  for (final a in analisa) {
    final belumPernah = sebelum != null && !sebelum.idAnalisa.contains(a.id);
    idBaru.add(a.id);
    final status = a.status;
    final teks = status?.teksDb;
    final lama = sebelum?.status[a.id];
    // Ringkasan pertama mencatat garis dasar walau evaluasinya basi, supaya
    // status lama tidak dilaporkan sebagai perubahan malam berikutnya.
    if ((statusDinilai || sebelum == null) && teks != null) {
      statusBaru[a.id] = teks;
    }
    if (a.digantikan || dibisukan.contains(a.kode)) continue;

    if (belumPernah) baru.add(ButirRingkasan(kode: a.kode));
    if (!statusDinilai || status == null || teks == null) continue;

    if (a.perluKeputusan) perluKeputusan++;
    if (sebelum != null) {
      // Analisa yang belum tercatat dianggap berangkat dari menunggu.
      final dari = lama == null
          ? StatusSentuh.menungguEntry
          : StatusSentuh.dariTeks(lama);
      if (dari != status) {
        berubah.add(
          ButirRingkasan(
            kode: a.kode,
            dari: dari,
            ke: status,
            perluKeputusan: a.perluKeputusan,
          ),
        );
      }
    }
    if (a.mendekati) {
      final level = levelTerdekat(a);
      dekat.add(
        ButirRingkasan(
          kode: a.kode,
          ke: status,
          tutup: a.tutup,
          persen: level?.persen,
          level: level?.nama,
          nilaiLevel: level?.nilai,
        ),
      );
    }
    // Server menutup pada bar ke-10: setelah 9 bar, bar berikutnya penentu.
    if (status == StatusSentuh.menungguEntry) {
      if (a.barSetelahAcuan == null) umurTidakDiketahui = true;
      if (a.barSetelahAcuan == batasBarSebelumEntry - 1) {
        besok.add(ButirRingkasan(kode: a.kode));
      }
    }
  }

  final big = <String, ArahKelompok>{...?sebelum?.big};
  final ritel = <String, ArahKelompok>{...?sebelum?.ritel};
  final perhatian = <String, Set<JenisPerhatianBaru>>{...?sebelum?.perhatian};
  final brokerBerubah = <ButirRingkasan>[];
  final perhatianBaru = <ButirRingkasan>[];

  for (final s in saham) {
    final diam = dibisukan.contains(s.kode);
    if (s.adaB && s.angkaTerbaru && s.brokerMasuk) {
      void banding(
        String nama,
        ArahKelompok kini,
        Map<String, ArahKelompok> m,
      ) {
        final lalu = m[s.kode];
        m[s.kode] = kini;
        if (diam || lalu == null || lalu == kini) return;
        if (kini == ArahKelompok.tidak) return;
        brokerBerubah.add(
          ButirRingkasan(kode: s.kode, kelompok: nama, arah: kini),
        );
      }

      banding('BIG', s.big, big);
      banding('RITEL', s.ritel, ritel);
    }
    if (s.angkaTerbaru) {
      final lalu = perhatian[s.kode];
      perhatian[s.kode] = s.perhatian;
      if (diam || lalu == null) continue;
      for (final p in s.perhatian.difference(lalu)) {
        perhatianBaru.add(ButirRingkasan(kode: s.kode, perhatian: p));
      }
    }
  }

  // Tanpa satu pun data tanggal itu (atau tanpa saham B), "0" akan
  // menyesatkan: tulis "-". Hal yang sama bila evaluasi status belum lengkap
  // dan daftarnya kosong.
  final lengkap = kesegaran.statusSwing != FreshnessStatus.sebagian;
  List<ButirRingkasan>? hasilStatus(List<ButirRingkasan> daftar, bool utuh) =>
      statusDinilai && (daftar.isNotEmpty || utuh) ? daftar : null;
  final brokerDinilai =
      sebelum != null &&
      saham.any((s) => s.adaB && s.angkaTerbaru && s.brokerMasuk);
  final perhatianDinilai =
      sebelum != null && (saham.isEmpty || saham.any((s) => s.angkaTerbaru));

  final semua = <BagianRingkasan, List<ButirRingkasan>?>{
    BagianRingkasan.status: sebelum != null
        ? hasilStatus(berubah, lengkap)
        : null,
    BagianRingkasan.mendekati: hasilStatus(dekat, lengkap),
    BagianRingkasan.kedaluwarsaBesok: hasilStatus(
      besok,
      lengkap && !umurTidakDiketahui,
    ),
    BagianRingkasan.bigRitel: brokerDinilai ? brokerBerubah : null,
    BagianRingkasan.perhatian: perhatianDinilai ? perhatianBaru : null,
    BagianRingkasan.analisaBaru: sebelum != null ? baru : null,
  };

  return (
    ringkasan: RingkasanMalam(
      ambang: ambang,
      tanggal: tanggal,
      disusunPada: disusunPada.toUtc(),
      bagian: {
        for (final e in semua.entries)
          if (aktif.contains(e.key)) e.key: e.value,
      },
      jumlahPerluKeputusan: statusDinilai ? perluKeputusan : null,
      kesegaran: kesegaran,
      tampilKesegaran: aktif.contains(BagianRingkasan.kesegaran),
    ),
    keadaan: KeadaanMalam(
      status: statusBaru,
      idAnalisa: idBaru,
      big: big,
      ritel: ritel,
      perhatian: perhatian,
    ),
  );
}

/// Menambah [baru] di depan [lama], satu per tanggal, paling banyak
/// [maksRingkasanTersimpan].
List<RingkasanMalam> tambahRiwayat(
  List<RingkasanMalam> lama,
  RingkasanMalam baru,
) {
  final hasil = [
    baru,
    for (final r in lama)
      if (r.tanggal != baru.tanggal) r,
  ]..sort((a, b) => b.tanggal.compareTo(a.tanggal));
  return hasil.take(maksRingkasanTersimpan).toList();
}
