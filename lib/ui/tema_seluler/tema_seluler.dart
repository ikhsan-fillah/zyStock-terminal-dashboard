/// `ThemeData` app HP dan perilaku gulirnya.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'huruf_seluler.dart';
import 'warna_seluler.dart';

/// Bilah status dan navigasi sistem di atas latar gelap.
const SystemUiOverlayStyle gayaSistemSeluler = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarColor: WarnaSeluler.dasar,
  systemNavigationBarIconBrightness: Brightness.light,
);

/// Perilaku gulir HP: scrollbar disembunyikan (CLAUDE.md aturan h), efek
/// ujung gulir bawaan Android tetap ada.
class PerilakuGulirSeluler extends MaterialScrollBehavior {
  /// Membuat perilaku gulir.
  const PerilakuGulirSeluler();

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}

/// Tema gelap app HP (K6: gelap saja).
ThemeData buatTemaSeluler() {
  final skema = const ColorScheme.dark().copyWith(
    primary: WarnaSeluler.lavender,
    onPrimary: WarnaSeluler.dasar,
    secondary: WarnaSeluler.kunyit,
    onSecondary: WarnaSeluler.dasar,
    surface: WarnaSeluler.dasar,
    onSurface: WarnaSeluler.teks,
    surfaceContainerHighest: WarnaSeluler.permukaan2,
    error: WarnaSeluler.turun,
    onError: WarnaSeluler.dasar,
    outline: WarnaSeluler.garis,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: skema,
    scaffoldBackgroundColor: WarnaSeluler.dasar,
    canvasColor: WarnaSeluler.dasar,
    fontFamily: HurufSeluler.keluargaIsi,
    textTheme: TextTheme(
      bodyLarge: HurufSeluler.isi(17, warna: WarnaSeluler.teks),
      bodyMedium: HurufSeluler.isi(15, warna: WarnaSeluler.teks),
      bodySmall: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: WarnaSeluler.lavender,
      selectionColor: WarnaSeluler.permukaan3,
      selectionHandleColor: WarnaSeluler.lavender,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: WarnaSeluler.permukaan,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: WarnaSeluler.lavender,
      refreshBackgroundColor: WarnaSeluler.permukaan2,
    ),
  );
}
