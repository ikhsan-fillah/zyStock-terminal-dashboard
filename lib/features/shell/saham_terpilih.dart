import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/idx/kode_saham.dart';

/// Saham yang sedang dipilih. Awalnya IHSG ([kodeIhsgYahoo], tampil "IHSG").
/// Semua panel di Utama mengikuti saham terpilih (PUTUSAN).
class SahamTerpilihNotifier extends Notifier<String> {
  @override
  String build() => kodeIhsgYahoo;

  /// Mengganti saham terpilih. [kode] diasumsikan sudah divalidasi.
  void pilih(String kode) => state = kode;
}

/// Kode saham terpilih.
final sahamTerpilihProvider =
    NotifierProvider<SahamTerpilihNotifier, String>(SahamTerpilihNotifier.new);
