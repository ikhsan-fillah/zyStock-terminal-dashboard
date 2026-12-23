/// Isi panel yang belum ada di data saham, untuk tombol "Tanya".
///
/// Teknikal, Broker summary, dan Skor ML sudah ikut di data saham; hanya
/// Status data hari ini yang perlu ditambahkan.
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
        if (panel != PanelChat.statusData) return null;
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
