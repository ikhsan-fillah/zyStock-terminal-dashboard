/// Validasi isi `structured_output` analisa swing versi B (G14). Murni Dart.
///
/// Mengembalikan hasil bertipe ([ValidasiLolos] atau [ValidasiGagal] dengan
/// DAFTAR alasan), tidak melempar exception untuk isi yang salah. Semua butir
/// G14 diperiksa dan semua alasan dikumpulkan; hasil yang gagal tidak boleh
/// disimpan (penyebab tampil: `PenyebabGagal.periksa`).
///
/// Butir:
/// 1. level (`sl`, `zona_bawah`, `zona_atas`, `tp1`, `tp2`, `level_batal`)
///    kelipatan tick IDX menurut harganya masing-masing. PERLU DICEK: tabel
///    tick (`lib/core/idx/tick_size.dart`) belum diverifikasi resmi (Q11).
/// 2. `sl < zona_bawah <= zona_atas < tp1 < tp2`, semuanya > 0.
/// 3. `keyakinan` bilangan bulat 1-5; `arah`, `bias`, `sumber` sah.
/// 4. `argumen` 2-5 butir, teks tidak kosong, minimal satu `teknikal`.
/// 5. `level_batal` null, atau > 0, sesuai tick, dan <= `zona_bawah`
///    (PUTUSAN Ikhsan 16 Des 2026: boleh sama dengan dasar zona).
/// 6. `bias = naik` hanya bila `arah = naik`.
/// 7. USULAN G14: arah dicek ulang dengan aturan MA20 ([arahMenurutMa20]).
///    AKTIF hanya bila `ambangSidewaysMa20` diberikan; null = NONAKTIF karena
///    ambang sideways belum ditetapkan Ikhsan (jawaban bawaan 2; tidak ada
///    angka karangan).
/// 8. USULAN G14: zona entry dalam +-15% harga tutup acuan ([batasZonaDariTutup]).
library;

import '../../format/format_angka.dart';
import '../../idx/tick_size.dart';

/// Batas jarak zona entry dari harga tutup acuan (pecahan). USULAN G14.
const double batasZonaDariTutup = 0.15;

/// Level yang dibulatkan ke fraksi IDX sebelum pemeriksaan (pilihan Ikhsan,
/// 20 Des 2026). Tidak termasuk `arah`, `keyakinan`, atau argumen.
const List<String> namaLevelFraksi = [
  'sl',
  'zona_bawah',
  'zona_atas',
  'tp1',
  'tp2',
  'level_batal',
];

/// Nilai `arah` yang sah (CHECK database).
const Set<String> nilaiArahSah = {'naik', 'sideways', 'turun'};

/// Nilai `bias` yang sah (CHECK database).
const Set<String> nilaiBiasSah = {'naik', 'menunggu_konfirmasi'};

/// Nilai `sumber` argumen yang sah (skema JSON).
const Set<String> nilaiSumberSah = {'teknikal', 'ml', 'broker', 'konteks'};

/// Jumlah argumen minimum dan maksimum (skema JSON).
const int argumenMinimum = 2;

/// Jumlah argumen maksimum.
const int argumenMaksimum = 5;

/// Kode alasan validasi gagal.
enum KodeAlasanValidasi {
  /// Hasil bukan objek JSON, atau kolom wajib tidak ada.
  bentukSalah,

  /// `arah` bukan naik, sideways, atau turun.
  arahTakSah,

  /// `bias` bukan naik atau menunggu_konfirmasi.
  biasTakSah,

  /// Satu level bukan angka berhingga.
  levelBukanAngka,

  /// Satu level tidak positif.
  levelTakPositif,

  /// Satu level bukan kelipatan tick.
  levelBukanTick,

  /// Urutan `sl < zona_bawah <= zona_atas < tp1 < tp2` dilanggar.
  urutanLevel,

  /// `keyakinan` bukan bilangan bulat 1-5.
  keyakinanTakSah,

  /// Jumlah argumen di luar 2-5.
  argumenJumlah,

  /// Satu argumen rusak (bukan objek, `sumber` tak sah, teks kosong).
  argumenButirTakSah,

  /// Tidak ada argumen bersumber teknikal.
  argumenTanpaTeknikal,

  /// `level_batal` bukan angka, atau tidak positif.
  levelBatalTakSah,

  /// `level_batal` bukan kelipatan tick.
  levelBatalBukanTick,

  /// `level_batal` di atas `zona_bawah`.
  levelBatalTakDiBawahZona,

  /// `bias = naik` tetapi `arah` bukan naik.
  biasNaikTanpaArahNaik,

  /// `syarat_batal` bukan teks.
  syaratBatalTakSah,

  /// `arah` tidak cocok dengan aturan MA20 (USULAN, aktif bila ambang ada).
  arahTakCocokMa20,

  /// Zona entry lebih jauh dari batas dari harga tutup acuan (USULAN).
  zonaJauhDariTutup,

  /// Harga tutup acuan tidak valid sehingga zona tidak bisa diperiksa.
  tutupAcuanTakValid,
}

/// Satu alasan gagal.
class AlasanValidasi {
  /// Membuat alasan.
  const AlasanValidasi(this.kode, this.teks);

  /// Kode untuk tes dan pemetaan.
  final KodeAlasanValidasi kode;

  /// Kalimat Indonesia untuk log dan rincian.
  final String teks;

  @override
  String toString() => '${kode.name}: $teks';
}

/// Satu butir argumen yang sudah lolos.
class ArgumenB {
  /// Membuat argumen.
  const ArgumenB({required this.sumber, required this.teks});

  /// teknikal, ml, broker, atau konteks.
  final String sumber;

  /// Teks tidak kosong.
  final String teks;
}

/// Rencana yang lolos validasi, bertipe. Level sudah bilangan bulat.
class RencanaAnalisaB {
  /// Membuat rencana.
  const RencanaAnalisaB({
    required this.arah,
    required this.bias,
    required this.zonaBawah,
    required this.zonaAtas,
    required this.sl,
    required this.tp1,
    required this.tp2,
    required this.keyakinan,
    required this.argumen,
    required this.syaratBatal,
    required this.levelBatal,
  });

  /// naik, sideways, atau turun.
  final String arah;

  /// naik atau menunggu_konfirmasi.
  final String bias;

  /// Batas bawah zona entry.
  final int zonaBawah;

  /// Batas atas zona entry.
  final int zonaAtas;

  /// Stop loss.
  final int sl;

  /// Target 1.
  final int tp1;

  /// Target 2.
  final int tp2;

  /// 1-5.
  final int keyakinan;

  /// 2-5 butir.
  final List<ArgumenB> argumen;

  /// Syarat batal (boleh kosong; ditampilkan "-" oleh UI).
  final String syaratBatal;

  /// Level batal; null bila tidak ada.
  final int? levelBatal;
}

/// Hasil [validasiHasilB].
sealed class HasilValidasiB {
  const HasilValidasiB();
}

/// Semua butir lolos.
final class ValidasiLolos extends HasilValidasiB {
  /// Membuat hasil lolos.
  const ValidasiLolos(this.rencana, {this.pembulatan = const []});

  /// Rencana bertipe.
  final RencanaAnalisaB rencana;

  /// Level yang dibulatkan ke fraksi IDX sebelum diperiksa (kosong bila tidak
  /// ada). Dicatat di rincian hasil.
  final List<PembulatanFraksi> pembulatan;
}

/// Ada butir yang gagal; [alasan] tidak pernah kosong.
final class ValidasiGagal extends HasilValidasiB {
  /// Membuat hasil gagal.
  const ValidasiGagal(this.alasan, {this.pembulatan = const []});

  /// Semua alasan yang ditemukan.
  final List<AlasanValidasi> alasan;

  /// Level yang sempat dibulatkan ke fraksi IDX sebelum pemeriksaan gagal.
  final List<PembulatanFraksi> pembulatan;

  /// Kode alasan, untuk tes.
  Set<KodeAlasanValidasi> get kode => {for (final a in alasan) a.kode};
}

/// Arah menurut aturan MA20 dari prompt sistem (USULAN G14):
/// - naik: [tutup] di atas [ma20] DAN kemiringan MA20 lebih dari [ambang];
/// - turun: [tutup] di bawah [ma20] DAN kemiringan kurang dari -[ambang];
/// - sideways: selain itu.
///
/// Kemiringan = `ma20 / ma20LimaBarSebelumnya - 1` (pecahan). [ambang] 0
/// sama persis dengan aturan di prompt sistem ("lebih tinggi/rendah daripada
/// 5 bar sebelumnya"). App memakai `ambangSidewaysMa20AnalisaB`. Null bila
/// masukan tidak bermakna (MA20 sebelumnya tidak positif atau bukan angka).
String? arahMenurutMa20({
  required double tutup,
  required double ma20,
  required double ma20LimaBarSebelumnya,
  required double ambang,
}) {
  if (!tutup.isFinite ||
      !ma20.isFinite ||
      !ma20LimaBarSebelumnya.isFinite ||
      ma20LimaBarSebelumnya <= 0) {
    return null;
  }
  final miring = ma20 / ma20LimaBarSebelumnya - 1;
  if (tutup > ma20 && miring > ambang) return 'naik';
  if (tutup < ma20 && miring < -ambang) return 'turun';
  return 'sideways';
}

/// Pembulatan yang sama dengan `formatDesimal(x, 2)` di prompt.
double _duaDesimal(double x) => double.parse(x.toStringAsFixed(2));

/// Memeriksa [structuredOutput] (hasil decode JSON).
///
/// - [tutupAcuan]: harga tutup pada tanggal acuan (untuk zona +-15%).
/// - [ma20], [ma20LimaBarSebelumnya], [ambangSidewaysMa20]: pemeriksaan arah
///   MA20 AKTIF hanya bila ketiganya non-null. Kedua MA20 dibulatkan 2 desimal
///   dulu, sama dengan angka yang dibaca model di prompt (USULAN).
HasilValidasiB validasiHasilB(
  Object? structuredOutput, {
  required double tutupAcuan,
  double? ma20,
  double? ma20LimaBarSebelumnya,
  double? ambangSidewaysMa20,
}) {
  // G14
  final alasan = <AlasanValidasi>[];
  void gagal(KodeAlasanValidasi kode, String teks) =>
      alasan.add(AlasanValidasi(kode, teks));

  if (structuredOutput is! Map) {
    return const ValidasiGagal([
      AlasanValidasi(KodeAlasanValidasi.bentukSalah, 'Hasil bukan objek JSON.'),
    ]);
  }
  // Pembulatan ke fraksi IDX (pilihan Ikhsan, 20 Des 2026): level yang meleset
  // kurang dari satu fraksi dibulatkan ke terdekat SEBELUM pemeriksaan lain.
  // Salinan, supaya masukan tidak berubah. Semua pemeriksaan di bawah
  // berjalan seperti biasa pada angka yang sudah dibulatkan.
  final s = Map<dynamic, dynamic>.of(structuredOutput);
  final pembulatan = <PembulatanFraksi>[];
  for (final k in namaLevelFraksi) {
    final catatan = bulatkanSatuFraksi(k, s[k] is num ? s[k] as num : null);
    if (catatan != null) {
      s[k] = catatan.hasil;
      pembulatan.add(catatan);
    }
  }

  // arah, bias.
  final arah = s['arah'];
  final arahSah = arah is String && nilaiArahSah.contains(arah);
  if (!arahSah) {
    gagal(KodeAlasanValidasi.arahTakSah, 'arah "$arah" tidak sah.');
  }
  final bias = s['bias'];
  final biasSah = bias is String && nilaiBiasSah.contains(bias);
  if (!biasSah) {
    gagal(KodeAlasanValidasi.biasTakSah, 'bias "$bias" tidak sah.');
  }
  // Aturan format swing_analisa: bias naik hanya bila arah naik.
  if (arahSah && biasSah && bias == 'naik' && arah != 'naik') {
    gagal(
      KodeAlasanValidasi.biasNaikTanpaArahNaik,
      'bias naik hanya boleh bila arah naik (arah: $arah).',
    );
  }

  // Level wajib: angka, positif, kelipatan tick.
  const namaLevel = ['sl', 'zona_bawah', 'zona_atas', 'tp1', 'tp2'];
  final level = <String, double>{};
  for (final k in namaLevel) {
    final v = s[k];
    if (v is! num || !v.isFinite) {
      gagal(KodeAlasanValidasi.levelBukanAngka, '$k bukan angka.');
      continue;
    }
    if (v <= 0) {
      gagal(KodeAlasanValidasi.levelTakPositif, '$k harus lebih dari 0.');
      continue;
    }
    if (!kelipatanTick(v)) {
      gagal(
        KodeAlasanValidasi.levelBukanTick,
        '$k $v bukan kelipatan tick ${tickSize(v)}.',
      );
    }
    level[k] = v.toDouble();
  }

  // Urutan.
  if (level.length == namaLevel.length) {
    final sl = level['sl']!;
    final zb = level['zona_bawah']!;
    final za = level['zona_atas']!;
    final t1 = level['tp1']!;
    final t2 = level['tp2']!;
    if (!(sl < zb && zb <= za && za < t1 && t1 < t2)) {
      gagal(
        KodeAlasanValidasi.urutanLevel,
        'Urutan harus sl < zona_bawah <= zona_atas < tp1 < tp2 '
        '(sl $sl, zona $zb-$za, tp1 $t1, tp2 $t2).',
      );
    }
  }

  // Keyakinan.
  final ky = s['keyakinan'];
  final kyInt = ky is int
      ? ky
      : (ky is double && ky.isFinite && ky == ky.roundToDouble()
            ? ky.toInt()
            : null);
  if (kyInt == null || kyInt < 1 || kyInt > 5) {
    gagal(
      KodeAlasanValidasi.keyakinanTakSah,
      'keyakinan "$ky" bukan bilangan bulat 1 sampai 5.',
    );
  }

  // Argumen.
  final argumen = <ArgumenB>[];
  final arg = s['argumen'];
  if (arg is! List) {
    gagal(KodeAlasanValidasi.argumenJumlah, 'argumen bukan daftar.');
  } else {
    if (arg.length < argumenMinimum || arg.length > argumenMaksimum) {
      gagal(
        KodeAlasanValidasi.argumenJumlah,
        'argumen ${arg.length} butir; harus $argumenMinimum sampai '
        '$argumenMaksimum.',
      );
    }
    for (var i = 0; i < arg.length; i++) {
      final a = arg[i];
      if (a is! Map) {
        gagal(
          KodeAlasanValidasi.argumenButirTakSah,
          'argumen ke-${i + 1} bukan objek.',
        );
        continue;
      }
      final sumber = a['sumber'];
      final teks = a['teks'];
      if (sumber is! String || !nilaiSumberSah.contains(sumber)) {
        gagal(
          KodeAlasanValidasi.argumenButirTakSah,
          'argumen ke-${i + 1}: sumber "$sumber" tidak sah.',
        );
        continue;
      }
      if (teks is! String || teks.trim().isEmpty) {
        gagal(
          KodeAlasanValidasi.argumenButirTakSah,
          'argumen ke-${i + 1}: teks kosong.',
        );
        continue;
      }
      argumen.add(ArgumenB(sumber: sumber, teks: teks));
    }
    if (!argumen.any((a) => a.sumber == 'teknikal')) {
      gagal(
        KodeAlasanValidasi.argumenTanpaTeknikal,
        'Tidak ada argumen bersumber teknikal.',
      );
    }
  }

  // Syarat batal: kolom wajib di skema, harus teks (boleh kosong).
  final syarat = s['syarat_batal'];
  if (syarat is! String) {
    gagal(KodeAlasanValidasi.syaratBatalTakSah, 'syarat_batal bukan teks.');
  }

  // level_batal: null, atau > 0, tick, dan <= zona_bawah (PUTUSAN 16 Des 2026).
  double? levelBatal;
  if (!s.containsKey('level_batal')) {
    gagal(KodeAlasanValidasi.bentukSalah, 'level_batal tidak ada.');
  } else if (s['level_batal'] != null) {
    final lb = s['level_batal'];
    if (lb is! num || !lb.isFinite || lb <= 0) {
      gagal(
        KodeAlasanValidasi.levelBatalTakSah,
        'level_batal "$lb" harus angka lebih dari 0 atau null.',
      );
    } else {
      levelBatal = lb.toDouble();
      if (!kelipatanTick(lb)) {
        gagal(
          KodeAlasanValidasi.levelBatalBukanTick,
          'level_batal $lb bukan kelipatan tick ${tickSize(lb)}.',
        );
      }
      final zb = level['zona_bawah'];
      if (zb != null && lb > zb) {
        gagal(
          KodeAlasanValidasi.levelBatalTakDiBawahZona,
          'level_batal $lb tidak boleh di atas zona_bawah $zb.',
        );
      }
    }
  }

  // USULAN G14: arah menurut aturan MA20, aktif hanya bila ambang diberikan.
  if (arahSah &&
      ambangSidewaysMa20 != null &&
      ma20 != null &&
      ma20LimaBarSebelumnya != null) {
    final rata = _duaDesimal(ma20);
    final rataLalu = _duaDesimal(ma20LimaBarSebelumnya);
    final dugaan = arahMenurutMa20(
      tutup: tutupAcuan,
      ma20: rata,
      ma20LimaBarSebelumnya: rataLalu,
      ambang: ambangSidewaysMa20,
    );
    if (dugaan != null && dugaan != arah) {
      gagal(
        KodeAlasanValidasi.arahTakCocokMa20,
        'Arah dari Claude: $arah; menurut aturan MA20: $dugaan '
        '(tutup ${formatHarga(tutupAcuan)}, MA20 ${formatDesimal(rata, 2)}, '
        '5 bar sebelumnya ${formatDesimal(rataLalu, 2)}).',
      );
    }
  }

  // USULAN G14: zona dalam +-15% harga tutup acuan.
  if (!tutupAcuan.isFinite || tutupAcuan <= 0) {
    gagal(
      KodeAlasanValidasi.tutupAcuanTakValid,
      'Harga tutup acuan tidak valid; zona tidak bisa diperiksa.',
    );
  } else {
    final bawah = tutupAcuan * (1 - batasZonaDariTutup);
    final atas = tutupAcuan * (1 + batasZonaDariTutup);
    for (final k in const ['zona_bawah', 'zona_atas']) {
      final v = level[k];
      if (v != null && (v < bawah - 1e-9 || v > atas + 1e-9)) {
        gagal(
          KodeAlasanValidasi.zonaJauhDariTutup,
          '$k $v di luar +-${(batasZonaDariTutup * 100).round()}% harga tutup '
          'acuan $tutupAcuan.',
        );
      }
    }
  }

  if (alasan.isNotEmpty) {
    return ValidasiGagal(
      List.unmodifiable(alasan),
      pembulatan: List.unmodifiable(pembulatan),
    );
  }
  return ValidasiLolos(
    RencanaAnalisaB(
      arah: arah as String,
      bias: bias as String,
      zonaBawah: level['zona_bawah']!.toInt(),
      zonaAtas: level['zona_atas']!.toInt(),
      sl: level['sl']!.toInt(),
      tp1: level['tp1']!.toInt(),
      tp2: level['tp2']!.toInt(),
      keyakinan: kyInt!,
      argumen: List.unmodifiable(argumen),
      syaratBatal: syarat as String,
      levelBatal: levelBatal?.toInt(),
    ),
    pembulatan: List.unmodifiable(pembulatan),
  );
}

/// Kalimat rincian untuk level yang dibulatkan ke fraksi, satu kalimat per
/// level. Kosong bila tidak ada yang dibulatkan.
List<String> teksPembulatanFraksi(List<PembulatanFraksi> daftar) => [
  for (final p in daftar)
    '${p.nama} ${formatDesimal(p.asli, 2)} dibulatkan ke '
        '${formatHarga(p.hasil)} (fraksi ${p.tick}).',
];
