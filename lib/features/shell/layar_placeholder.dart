import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/config/versi_build.dart';
import '../../data/repositories/providers.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import 'auth_provider.dart';
import 'rute.dart';

/// Layar placeholder: judul, versi Flutter, dan mode data, dengan bar atas
/// sementara (tag mode contoh dan tombol Keluar). Bar atas sebenarnya dan
/// shell dipasang di P6.
class LayarPlaceholder extends ConsumerWidget {
  /// Membuat layar placeholder.
  const LayarPlaceholder({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(repositoriSumberDataProvider).mode;
    final teks = Theme.of(context).textTheme;
    return Scaffold(
      body: Column(
        children: [
          _BarAtas(mode: mode),
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('zyStock', style: teks.displayMedium),
                  const SizedBox(height: 16),
                  Text('Versi Flutter: $versiFlutter (Dart $versiDart)'),
                  const SizedBox(height: 4),
                  Text('Mode data: ${mode.label}'),
                  if (kDebugMode) ...[
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ZyButton(
                          label: 'Galeri sistem desain (debug)',
                          onPressed: () => context.go(rutGaleri),
                        ),
                        ZyButton(
                          label: 'Cek koneksi (debug)',
                          onPressed: () => context.go(rutCek),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BarAtas extends ConsumerWidget {
  const _BarAtas({required this.mode});

  final ModeData mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        color: ZyColors.bg1,
        border: Border(bottom: BorderSide(color: ZyColors.line)),
      ),
      child: Row(
        children: [
          const Text('zyStock', style: ZyText.judulIsi),
          const SizedBox(width: 6),
          Text('IDX', style: ZyText.isiTabel.copyWith(color: ZyColors.dim)),
          const Spacer(),
          if (mode == ModeData.sample)
            const ZyTag(ZyTagVarian.sebagian, label: 'DATA CONTOH · MOCKUP')
          else
            ZyButton(
              label: 'Keluar',
              kecil: true,
              // Placeholder; dipasang penuh di P6.
              onPressed: () => ref.read(authProvider.notifier).keluar(),
            ),
        ],
      ),
    );
  }
}
