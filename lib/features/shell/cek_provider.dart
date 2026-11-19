import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/hasil_cek.dart';
import '../../data/repositories/providers.dart';

/// Menjalankan smoke test koneksi sekali. Tanpa pengulangan otomatis: galat
/// ditampilkan apa adanya, tidak dicoba terus ke server.
final cekKoneksiProvider = FutureProvider.autoDispose<HasilCek>(
  (ref) => ref.read(repositoriCekKoneksiProvider).jalankan(),
  retry: (_, _) => null,
);
