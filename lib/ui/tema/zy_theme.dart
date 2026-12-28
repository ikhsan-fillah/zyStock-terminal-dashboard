/// ThemeData gelap zyStock yang memakai ZyColors dan ZyText.
library;

import 'package:flutter/material.dart';

import 'zy_colors.dart';
import 'zy_text.dart';

/// Membangun tema gelap zyStock.
///
/// Ripple dan overlay dimatikan. Fokus keyboard digambar oleh komponen
/// (cincin aksen 2 px), bukan oleh tema Material.
ThemeData buatTemaZy() {
  const skema = ColorScheme.dark(
    primary: ZyColors.accent,
    onPrimary: ZyColors.bg0,
    secondary: ZyColors.ml,
    onSecondary: ZyColors.bg0,
    surface: ZyColors.panel,
    onSurface: ZyColors.text,
    error: ZyColors.down,
    onError: ZyColors.bg0,
    outline: ZyColors.lineControl,
    outlineVariant: ZyColors.line,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: skema,
    fontFamily: ZyText.sans,
    fontFamilyFallback: ZyText.cadangan,
    scaffoldBackgroundColor: ZyColors.bg0,
    canvasColor: ZyColors.bg0,
    dividerColor: ZyColors.line,
    visualDensity: VisualDensity.compact,
    splashFactory: NoSplash.splashFactory,
    splashColor: Colors.transparent,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    focusColor: Colors.transparent,
    // Kanvas desain tanpa jarak huruf tambahan; tanpa nilai 0 di sini
    // Material menambahkan 0,25 px ke setiap teks.
    textTheme: TextTheme(
      displayMedium: ZyText.judulBesar.copyWith(letterSpacing: 0),
      headlineSmall: const TextStyle(
        fontFamily: ZyText.sans,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: ZyColors.text,
        letterSpacing: 0,
      ),
      titleMedium: ZyText.judulIsi.copyWith(letterSpacing: 0),
      bodyLarge: ZyText.judulIsi.copyWith(letterSpacing: 0),
      bodyMedium: ZyText.isiTabel.copyWith(letterSpacing: 0),
      bodySmall: ZyText.catatan.copyWith(letterSpacing: 0),
      labelSmall: ZyText.tag,
    ),
    scrollbarTheme: const ScrollbarThemeData(
      thumbVisibility: WidgetStatePropertyAll(false),
      trackVisibility: WidgetStatePropertyAll(false),
      thickness: WidgetStatePropertyAll(0),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: ZyColors.accent,
      selectionColor: ZyColors.accent.withValues(alpha: 0.3),
    ),
  );
}
