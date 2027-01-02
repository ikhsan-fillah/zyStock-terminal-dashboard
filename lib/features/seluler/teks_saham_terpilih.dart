/// Kode saham terpilih untuk kepala tab Detail dan Analisa.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/saham_terpilih.dart';
import '../../core/idx/kode_saham.dart';

/// Kode saham terpilih, atau "-" selama yang terpilih masih indeks (belum ada
/// saham yang dibuka; IHSG tidak punya halaman Detail).
String teksSahamTerpilih(WidgetRef ref) {
  final kode = ref.watch(sahamTerpilihProvider);
  return isIndeks(kode) ? '-' : kode;
}
