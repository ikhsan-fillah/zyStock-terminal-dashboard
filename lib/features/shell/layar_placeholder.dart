import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/versi_build.dart';
import '../../data/repositories/providers.dart';
import '../../ui/komponen/zy_button.dart';
import 'rute.dart';

/// Layar placeholder P1: judul, versi Flutter, dan mode data.
class LayarPlaceholder extends ConsumerWidget {
  /// Membuat layar placeholder.
  const LayarPlaceholder({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(repositoriSumberDataProvider).mode;
    final teks = Theme.of(context).textTheme;
    return Scaffold(
      body: Center(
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
              ZyButton(
                label: 'Buka galeri sistem desain (debug)',
                onPressed: () => context.go(rutGaleri),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
