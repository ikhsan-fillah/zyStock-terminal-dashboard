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
    textTheme: const TextTheme(
      displayMedium: ZyText.judulBesar,
      headlineSmall: TextStyle(
        fontFamily: ZyText.sans,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: ZyColors.text,
      ),
      titleMedium: ZyText.judulIsi,
      bodyLarge: ZyText.judulIsi,
      bodyMedium: ZyText.isiTabel,
      bodySmall: ZyText.catatan,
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
