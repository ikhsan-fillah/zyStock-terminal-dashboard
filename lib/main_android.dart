/// Titik masuk app HP:
///
/// `flutter build apk -t lib/main_android.dart
///  --dart-define-from-file=env/app.json`
library;

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'bootstrap.dart';
import 'core/config/app_config.dart';
import 'data/seluler/pengaturan_seluler.dart';
import 'data/seluler/pengirim_notifikasi.dart';
import 'data/seluler/providers_seluler.dart';
import 'data/seluler/sesi_latar.dart';
import 'data/seluler/sistem_android.dart';
import 'data/seluler/tugas_latar.dart';
import 'features/seluler/app_seluler.dart';
import 'features/swing/data_swing.dart' show selangSwingProvider;

/// Bagian yang sama dengan desktop ada di `bootstrap.dart`; HP menambah
/// pengaturan, cache, notifikasi, dan pekerjaan latar.
Future<void> main() => jalankanZyStock(
  app: const ZyStockSeluler(),
  overridePlatform: () async {
    // Gagal menyiapkan penyimpanan: app tetap jalan tanpa cache.
    BerkasSeluler? berkas;
    PengaturanSeluler? pengaturan;
    try {
      berkas = BerkasSeluler(await getApplicationSupportDirectory());
    } catch (_) {
      berkas = null;
    }
    try {
      pengaturan = await PengaturanSeluler.buka();
    } catch (_) {
      pengaturan = null;
    }
    return [
      ...overridePenyimpanan(cache: berkas?.cache, pengaturan: pengaturan),
      ..._overrideNotifikasi(berkas),
      // HP tidak membaca ulang swing tiap 30 detik (PUTUSAN 8 Des 2026).
      selangSwingProvider.overrideWithValue(null),
    ];
  },
);

List<Override> _overrideNotifikasi(BerkasSeluler? berkas) {
  final config = AppConfig.dariLingkungan();
  return [
    berkasSelulerProvider.overrideWithValue(berkas),
    pengirimNotifikasiProvider.overrideWithValue(PengirimNotifikasiAndroid()),
    penjadwalLatarProvider.overrideWithValue(PenjadwalWorkManager()),
    sistemHpProvider.overrideWithValue(const SistemAndroid()),
    dengarLatarProvider.overrideWithValue(dengarkanIsolateLatar),
    if (config.siap && config.mode == ModeData.live)
      pakaiSesiLatarProvider.overrideWithValue(
        () => pakaiSesiTersimpan(Supabase.instance.client, config),
      ),
  ];
}
