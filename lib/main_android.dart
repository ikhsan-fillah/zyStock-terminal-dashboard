/// Titik masuk app HP:
///
/// `flutter build apk -t lib/main_android.dart
///  --dart-define-from-file=env/app.json`
library;

import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'bootstrap.dart';
import 'data/seluler/cache_json.dart';
import 'data/seluler/pengaturan_seluler.dart';
import 'data/seluler/providers_seluler.dart';
import 'features/seluler/app_seluler.dart';

/// Bagian yang sama dengan desktop ada di `bootstrap.dart`; HP menambah
/// pengaturan dan cache.
Future<void> main() => jalankanZyStock(
  app: const ZyStockSeluler(),
  overridePlatform: () async {
    // Gagal menyiapkan penyimpanan: app tetap jalan tanpa cache.
    CacheJson? cache;
    PengaturanSeluler? pengaturan;
    try {
      final folder = await getApplicationSupportDirectory();
      cache = CacheJson(Directory('${folder.path}/cache_data'));
    } catch (_) {
      cache = null;
    }
    try {
      pengaturan = await PengaturanSeluler.buka();
    } catch (_) {
      pengaturan = null;
    }
    return overridePenyimpanan(cache: cache, pengaturan: pengaturan);
  },
);
