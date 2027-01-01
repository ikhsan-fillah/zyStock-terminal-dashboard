/// Pekerjaan berkala WorkManager (K7): tiap 15 menit (batas minimum Android,
/// PUTUSAN 14 Des 2026), hanya saat ada jaringan. Di luar jam ringkasan
/// pemeriksaan berhenti sebelum membuka sesi. Tanpa alarm presisi; jam kirim
/// bisa bergeser karena penghemat baterai.
library;

import 'dart:io';
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:workmanager/workmanager.dart';

import '../../core/config/app_config.dart';
import 'cache_json.dart';
import 'catatan_galat.dart';
import 'pantau_analisa.dart';
import 'pemeriksa_bursa.dart';
import 'penanda_keluar.dart';
import 'pengaturan_seluler.dart';
import 'pengirim_notifikasi.dart';
import 'pemeriksa_malam.dart';
import 'sesi_latar.dart';

const String _tugasBerkala = 'zystock.ringkasan_malam';
const String _tugasUji = 'zystock.uji_ringkasan';
const String _tugasAnalisa = 'zystock.analisa';

/// Berkas di folder dukungan app yang dipakai app dan isolate latar.
class BerkasSeluler {
  /// Membuat dari [folder] dukungan app.
  BerkasSeluler(Directory folder)
    : cache = CacheJson(Directory('${folder.path}/cache_data')),
      penanda = PenandaKeluar(File('${folder.path}/penanda_keluar')),
      catatan = CatatanGalat(File('${folder.path}/catatan_galat.txt'));

  /// Cache data.
  final CacheJson cache;

  /// Penanda keluar akun.
  final PenandaKeluar penanda;

  /// Log galat.
  final CatatanGalat catatan;
}

/// Titik masuk isolate latar.
@pragma('vm:entry-point')
void pengarahTugasLatar() {
  Workmanager().executeTask((tugas, _) async {
    CatatanGalat? catatan;
    try {
      WidgetsFlutterBinding.ensureInitialized();
      DartPluginRegistrant.ensureInitialized();
      final berkas = BerkasSeluler(await getApplicationSupportDirectory());
      catatan = berkas.catatan;
      final config = AppConfig.dariLingkungan();
      if (tugas == _tugasAnalisa) {
        // False = masih berjalan: WorkManager mengulang dengan jeda.
        final tuntas = await pantauAnalisaLatar(
          pengaturan: await PengaturanSeluler.buka(),
          notifikasi: PengirimNotifikasiAndroid(),
          bukaSesi: () => bukaSesiLatar(config),
          sekarang: DateTime.now(),
        );
        beriTahuIsolateUtama();
        return tuntas;
      }
      final pengaturan = await PengaturanSeluler.buka();
      final notifikasi = PengirimNotifikasiAndroid();
      var beres = false;
      try {
        final hasil = await PemeriksaMalam(
          pengaturan: pengaturan,
          cache: berkas.cache,
          penanda: berkas.penanda,
          catatan: berkas.catatan,
          notifikasi: notifikasi,
          bukaSesi: () => bukaSesiLatar(config),
        ).jalankan(uji: tugas == _tugasUji);
        beres = tugas == _tugasUji || !hasil.perluDiulang;
      } on Object catch (e) {
        catatan.catat('tugas latar', e, waktu: DateTime.now());
      }
      // Jam bursa hanya di tugas berkala; hasilnya tidak memengaruhi ulang.
      if (tugas == _tugasBerkala) {
        await PemeriksaBursa(
          pengaturan: pengaturan,
          penanda: berkas.penanda,
          catatan: berkas.catatan,
          notifikasi: notifikasi,
          bukaSesi: () => bukaSesiLatar(config),
        ).jalankan();
      }
      beriTahuIsolateUtama();
      return beres;
    } on Object catch (e) {
      catatan?.catat('tugas latar', e, waktu: DateTime.now());
      return false;
    }
  });
}

/// Mengatur pekerjaan berkala.
abstract interface class PenjadwalLatar {
  /// Mendaftarkan (atau memperbarui) pekerjaan berkala.
  Future<void> jadwalkan();

  /// Membatalkan pekerjaan.
  Future<void> batalkan();

  /// Menjalankan satu pemeriksaan uji di isolate latar (build debug).
  Future<void> ujiSekarang();

  /// Memeriksa permintaan analisa beberapa menit lagi, walau app ditutup.
  Future<void> pantauAnalisa();

  /// Membatalkan pemeriksaan analisa.
  Future<void> batalkanPantauAnalisa();
}

/// Implementasi WorkManager.
class PenjadwalWorkManager implements PenjadwalLatar {
  /// Membuat penjadwal.
  PenjadwalWorkManager();

  static final Constraints _adaJaringan = Constraints(
    networkType: NetworkType.connected,
  );

  Future<void>? _siap;

  Future<void> _siapkan() =>
      _siap ??= Workmanager().initialize(pengarahTugasLatar);

  @override
  Future<void> jadwalkan() async {
    await _siapkan();
    await Workmanager().registerPeriodicTask(
      _tugasBerkala,
      _tugasBerkala,
      frequency: const Duration(minutes: 15),
      constraints: _adaJaringan,
      existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
    );
  }

  @override
  Future<void> batalkan() async {
    await _siapkan();
    await Workmanager().cancelByUniqueName(_tugasBerkala);
  }

  @override
  Future<void> pantauAnalisa() async {
    await _siapkan();
    await Workmanager().registerOneOffTask(
      _tugasAnalisa,
      _tugasAnalisa,
      initialDelay: const Duration(minutes: 3),
      constraints: _adaJaringan,
      existingWorkPolicy: ExistingWorkPolicy.replace,
      backoffPolicy: BackoffPolicy.linear,
      backoffPolicyDelay: const Duration(minutes: 1),
    );
  }

  @override
  Future<void> batalkanPantauAnalisa() async {
    await _siapkan();
    await Workmanager().cancelByUniqueName(_tugasAnalisa);
  }

  @override
  Future<void> ujiSekarang() async {
    await _siapkan();
    await Workmanager().registerOneOffTask(
      _tugasUji,
      _tugasUji,
      constraints: _adaJaringan,
    );
  }
}
