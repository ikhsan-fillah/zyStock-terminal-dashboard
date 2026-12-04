import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/format_angka.dart';
import '../../../ui/tema/zy_text.dart';
import 'data_jurnal.dart';

/// Isi sub tab "Jurnal dan evaluasi" (artboard 3c).
class LayarJurnal extends ConsumerWidget {
  /// Membuat layar. [onBukaAnalisa] dipanggil setelah saham dipilih dari
  /// sebuah baris, untuk pindah ke sub tab Analisa.
  const LayarJurnal({required this.onBukaAnalisa, super.key});

  /// Pindah ke sub tab Analisa.
  final VoidCallback onBukaAnalisa;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(jurnalProvider).value;
    return Center(
      child: Text(
        data == null ? teksKosong : '${formatInt(data.baris.length)} analisa',
        style: ZyText.catatan,
      ),
    );
  }
}
