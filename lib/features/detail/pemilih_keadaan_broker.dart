import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/broker/keadaan_broker.dart';
import '../../data/repositories/providers.dart';
import '../../ui/komponen/zy_toggle_group.dart';
import '../../ui/tema/zy_text.dart';

/// Pemilih keadaan broker untuk mode sample di build debug: memaksa data
/// contoh broker menjadi salah satu dari lima keadaan supaya semuanya bisa
/// dilihat tanpa data nyata. Tidak tampil di mode live dan tidak tampil di
/// build rilis; tidak mengubah apa pun di database.
class PemilihKeadaanBroker extends ConsumerWidget {
  /// Membuat pemilih.
  const PemilihKeadaanBroker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paksa = ref.watch(keadaanBrokerContohProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Keadaan broker (debug, data contoh)', style: ZyText.catatan),
        const SizedBox(height: 2),
        ZyToggleGroup<KeadaanBroker>(
          kecil: true,
          value: paksa ?? KeadaanBroker.lengkap,
          onChanged: (k) =>
              ref.read(keadaanBrokerContohProvider.notifier).paksa(k),
          items: [
            for (final k in KeadaanBroker.values) ZyToggleItem(k, _label(k)),
          ],
        ),
      ],
    );
  }

  static String _label(KeadaanBroker k) => switch (k) {
        KeadaanBroker.lengkap => 'Lengkap',
        KeadaanBroker.sebagian => 'Sebagian',
        KeadaanBroker.basi => 'Basi',
        KeadaanBroker.kosong => 'Kosong',
        KeadaanBroker.bukanWatchlist => 'Bukan WL',
      };
}
