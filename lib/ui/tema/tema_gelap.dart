/// Tema gelap sementara. Token desain sebenarnya diterjemahkan di P2.
library;

import 'package:flutter/material.dart';

/// Tema gelap minimal untuk placeholder P1.
ThemeData buatTemaGelap() {
  const latar = Color(0xFF0E1116);
  return ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: latar,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF4C8DFF),
      brightness: Brightness.dark,
      surface: latar,
    ),
    useMaterial3: true,
  );
}
