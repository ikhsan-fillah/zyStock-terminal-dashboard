import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/versi_build.dart';
import '../../data/repositories/providers.dart';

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
          ],
        ),
      ),
    );
  }
}
