import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/saham_terpilih.dart';
import '../shell/rute.dart';

/// Membuka halaman Detail saham dengan [kode] terpilih (desktop).
void bukaDetailSaham(BuildContext context, WidgetRef ref, String kode) {
  ref.read(sahamTerpilihProvider.notifier).pilih(kode);
  GoRouter.maybeOf(context)?.go(rutDetail);
}
