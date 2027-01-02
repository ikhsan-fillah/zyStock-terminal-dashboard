/// Tombol "Buka Detail saham" di bawah kartu (CM11).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/saham_terpilih.dart';
import '../../ui/komponen/zy_button.dart';
import '../shell/rute.dart';

class TombolBukaDetail extends ConsumerWidget {
  const TombolBukaDetail(this.kode, {super.key});

  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ZyButton(
    key: const Key('cm-buka-detail'),
    label: 'Buka Detail saham $kode',
    varian: ZyButtonVarian.utama,
    onPressed: () {
      ref.read(sahamTerpilihProvider.notifier).pilih(kode);
      context.go(rutDetail);
    },
  );
}
