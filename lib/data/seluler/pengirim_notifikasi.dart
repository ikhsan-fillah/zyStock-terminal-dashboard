/// Notifikasi lokal (tanpa Firebase, K7). Satu kanal per jenis.
library;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../core/seluler/notifikasi_bursa.dart';
import '../../core/seluler/ringkasan_malam.dart';
import '../../core/seluler/teks_ringkasan.dart';

/// Yang diminta pengguna lewat notifikasi.
sealed class TujuanNotifikasi {
  const TujuanNotifikasi();
}

/// Buka Ringkasan malam.
class BukaRingkasan extends TujuanNotifikasi {
  /// Membuat tujuan.
  const BukaRingkasan();
}

/// Bisukan [kode], lalu buka Ringkasan malam.
class BisukanSaham extends TujuanNotifikasi {
  /// Membuat tujuan.
  const BisukanSaham(this.kode);

  /// Kode saham.
  final String kode;
}

/// Notifikasi analisa otomatis [kode] ditekan.
class BukaAnalisa extends TujuanNotifikasi {
  /// Membuat tujuan.
  const BukaAnalisa(this.kode);

  /// Kode saham.
  final String kode;
}

/// Notifikasi jam bursa ditekan (MN9).
class BukaBergerak extends TujuanNotifikasi {
  const BukaBergerak();
}

/// Notifikasi sesi berakhir ditekan.
class BukaMasuk extends TujuanNotifikasi {
  /// Membuat tujuan.
  const BukaMasuk();
}

const String _muatanRingkasan = 'ringkasan';
const String _muatanMasuk = 'masuk';
const String _muatanBergerak = 'bergerak';
const String _aksiBuka = 'buka';
const String _awalanBisu = 'bisu:';
const String _awalanAnalisa = 'analisa:';

/// Menerjemahkan ketukan notifikasi; null bila muatannya tidak dikenal.
TujuanNotifikasi? tujuanDari(String? muatan, String? aksi) {
  if (muatan == _muatanMasuk) return const BukaMasuk();
  if (muatan == _muatanBergerak) return const BukaBergerak();
  if (muatan != null && muatan.startsWith(_awalanAnalisa)) {
    final kode = muatan.substring(_awalanAnalisa.length);
    return RegExp(r'^[A-Z]{4}$').hasMatch(kode) ? BukaAnalisa(kode) : null;
  }
  if (muatan != _muatanRingkasan) return null;
  if (aksi != null && aksi.startsWith(_awalanBisu)) {
    final kode = aksi.substring(_awalanBisu.length);
    if (RegExp(r'^[A-Z]{4}$').hasMatch(kode)) return BisukanSaham(kode);
  }
  return const BukaRingkasan();
}

/// Kirim dan atur notifikasi.
abstract interface class PengirimNotifikasi {
  /// Apakah notifikasi app diizinkan sistem.
  Future<bool> diizinkan();

  /// Meminta izin (Android 13 ke atas). True bila diizinkan.
  Future<bool> mintaIzin();

  /// Membuka pengaturan notifikasi app di Android.
  Future<void> bukaPengaturan();

  /// Notifikasi ringkasan malam. [uji] menandai judulnya sebagai uji.
  Future<void> ringkasan(RingkasanMalam r, {bool uji = false});

  /// Notifikasi sesi berakhir.
  Future<void> masukUlang();

  /// Notifikasi jam bursa (MN9). Id tetap: yang baru mengganti yang lama.
  Future<void> bursa(NotifikasiBursa n);

  /// Notifikasi hasil analisa otomatis [kode]. Satu per saham.
  Future<void> analisa(
    String kode, {
    required String judul,
    required String isi,
  });

  /// Menghapus notifikasi yang masih tampil (keluar akun).
  Future<void> hapusSemua();

  /// Mendengarkan ketukan, dan mengembalikan ketukan yang membuka app.
  Future<TujuanNotifikasi?> dengarkan(
    void Function(TujuanNotifikasi) saatDitekan,
  );
}

/// Implementasi dengan `flutter_local_notifications`.
class PengirimNotifikasiAndroid implements PengirimNotifikasi {
  /// Membuat pengirim.
  PengirimNotifikasiAndroid([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  bool _awalDipakai = false;

  static const int _idRingkasan = 1;
  static const int _idMasuk = 2;
  static const int _idBursa = 3;

  static const AndroidNotificationChannel _kanalBursa =
      AndroidNotificationChannel(
        'jam_bursa',
        'Jam bursa',
        description: 'Saham Watchlist yang bergerak saat bursa buka.',
        importance: Importance.defaultImportance,
        showBadge: true,
      );
  static const String _ikon = 'ic_notifikasi';

  static const AndroidNotificationChannel _kanalRingkasan =
      AndroidNotificationChannel(
        'ringkasan_malam',
        'Ringkasan malam',
        description:
            'Satu notifikasi per hari bursa, sesudah jam ringkasan pilihanmu.',
        importance: Importance.defaultImportance,
        // Titik di ikon app dari launcher (Android 8+): jangan dimatikan.
        showBadge: true,
      );

  static const AndroidNotificationChannel _kanalSesi =
      AndroidNotificationChannel(
        'sesi_login',
        'Sesi login',
        description: 'Pemberitahuan bila harus masuk ulang.',
        importance: Importance.defaultImportance,
        showBadge: true,
      );

  static const AndroidNotificationChannel _kanalAnalisa =
      AndroidNotificationChannel(
        'analisa_otomatis',
        'Analisa Claude',
        description: 'Saat permintaan analisa selesai atau gagal.',
        importance: Importance.high,
        showBadge: true,
      );

  /// Id tetap per saham, jauh dari id lain: 4 huruf sebagai bilangan basis 26.
  static int _idAnalisa(String kode) =>
      kode.codeUnits.fold(0, (n, c) => n * 26 + (c - 65) % 26) + 1000;

  final FlutterLocalNotificationsPlugin _plugin;
  void Function(TujuanNotifikasi)? _saatDitekan;
  Future<void>? _siap;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  Future<void> _siapkan() => _siap ??= () async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(_ikon),
      ),
      onDidReceiveNotificationResponse: (r) {
        final tujuan = tujuanDari(r.payload, r.actionId);
        if (tujuan != null) _saatDitekan?.call(tujuan);
      },
    );
    await _android?.createNotificationChannel(_kanalRingkasan);
    await _android?.createNotificationChannel(_kanalSesi);
    await _android?.createNotificationChannel(_kanalAnalisa);
    await _android?.createNotificationChannel(_kanalBursa);
  }();

  @override
  Future<bool> diizinkan() async {
    await _siapkan();
    return await _android?.areNotificationsEnabled() ?? false;
  }

  @override
  Future<bool> mintaIzin() async {
    await _siapkan();
    await _android?.requestNotificationsPermission();
    return diizinkan();
  }

  @override
  Future<void> bukaPengaturan() async {
    await _siapkan();
    await _android?.openAppNotificationSettings();
  }

  @override
  Future<void> ringkasan(RingkasanMalam r, {bool uji = false}) async {
    await _siapkan();
    final teks = teksNotifikasi(r);
    final judul = uji ? 'Uji · ${teks.judul}' : teks.judul;
    final bisu = [
      ...?r.bagian[BagianRingkasan.status],
      ...?r.bagian[BagianRingkasan.mendekati],
    ].firstOrNull?.kode;
    await _plugin.show(
      id: _idRingkasan,
      title: judul,
      body: teks.singkat,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _kanalRingkasan.id,
          _kanalRingkasan.name,
          channelDescription: _kanalRingkasan.description,
          styleInformation: BigTextStyleInformation(
            teks.panjang,
            contentTitle: judul,
          ),
          actions: [
            const AndroidNotificationAction(
              _aksiBuka,
              'Buka ringkasan',
              showsUserInterface: true,
            ),
            if (bisu != null)
              AndroidNotificationAction(
                '$_awalanBisu$bisu',
                'Bisukan $bisu',
                showsUserInterface: true,
              ),
          ],
        ),
      ),
      payload: _muatanRingkasan,
    );
  }

  @override
  Future<void> masukUlang() async {
    await _siapkan();
    await _plugin.show(
      id: _idMasuk,
      title: 'Masuk ulang untuk melanjutkan ringkasan',
      body: 'Sesi login berakhir. Ringkasan berikutnya butuh login.',
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _kanalSesi.id,
          _kanalSesi.name,
          channelDescription: _kanalSesi.description,
        ),
      ),
      payload: _muatanMasuk,
    );
  }

  @override
  Future<void> bursa(NotifikasiBursa n) async {
    await _siapkan();
    final isi = n.baris.join('\n');
    await _plugin.show(
      id: _idBursa,
      title: n.judul,
      body: n.baris.firstOrNull ?? '',
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _kanalBursa.id,
          _kanalBursa.name,
          channelDescription: _kanalBursa.description,
          styleInformation: BigTextStyleInformation(
            isi,
            contentTitle: n.judul,
          ),
        ),
      ),
      payload: _muatanBergerak,
    );
  }

  @override
  Future<void> analisa(
    String kode, {
    required String judul,
    required String isi,
  }) async {
    await _siapkan();
    await _plugin.show(
      id: _idAnalisa(kode),
      title: judul,
      body: isi,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _kanalAnalisa.id,
          _kanalAnalisa.name,
          channelDescription: _kanalAnalisa.description,
          importance: Importance.high,
          priority: Priority.high,
          onlyAlertOnce: true,
          styleInformation: BigTextStyleInformation(isi, contentTitle: judul),
        ),
      ),
      payload: '$_awalanAnalisa$kode',
    );
  }

  @override
  Future<void> hapusSemua() async {
    await _siapkan();
    await _plugin.cancelAll();
  }

  @override
  Future<TujuanNotifikasi?> dengarkan(
    void Function(TujuanNotifikasi) saatDitekan,
  ) async {
    _saatDitekan = saatDitekan;
    await _siapkan();
    // Android terus mengembalikan intent yang sama selama Activity hidup:
    // pakai sekali saja, supaya "Bisukan" tidak terulang sesudah masuk lagi.
    if (_awalDipakai) return null;
    _awalDipakai = true;
    final awal = await _plugin.getNotificationAppLaunchDetails();
    if (awal == null || !awal.didNotificationLaunchApp) return null;
    final r = awal.notificationResponse;
    return tujuanDari(r?.payload, r?.actionId);
  }
}
