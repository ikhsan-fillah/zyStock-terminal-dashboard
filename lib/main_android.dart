/// Titik masuk app HP:
///
/// `flutter build apk -t lib/main_android.dart
///  --dart-define-from-file=env/app.json`
library;

import 'bootstrap.dart';
import 'features/seluler/app_seluler.dart';

/// Bagian yang sama dengan desktop ada di `bootstrap.dart`.
Future<void> main() => jalankanZyStock(app: const ZyStockSeluler());
