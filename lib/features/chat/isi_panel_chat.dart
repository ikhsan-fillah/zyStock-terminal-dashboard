/// Isi panel yang belum ada di data saham, untuk tombol "Tanya".
///
/// Hanya panel Status data hari ini (IHSG) yang punya tombol "Tanya" sendiri;
/// teknikal, broker, dan skor ML sudah ikut di data saham.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/chat/panel_chat.dart';
import '../../core/idx/kode_saham.dart';
import '../ihsg/data_pasar.dart';
import '../utama/data_utama.dart';

/// Pembaca isi panel; tes menimpanya.
final isiPanelChatProvider =
    Provider<Future<String?> Function(PanelChat panel)>(
      (ref) => (panel) async {
        await ref.read(kesegaranProvider(kodeIhsgYahoo).future);
        final baris = ref.read(statusDataIhsgProvider).value;
        if (baris == null || baris.isEmpty) return null;
        return [
          'Isi panel ${panel.nama}:',
          for (final b in baris)
            '- ${b.sumber}: ${b.status.status.label}, ${b.status.keterangan}',
        ].join('\n');
      },
    );
