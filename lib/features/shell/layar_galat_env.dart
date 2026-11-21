import 'package:flutter/material.dart';

/// Layar galat saat konfigurasi atau koneksi awal bermasalah. Hanya
/// menampilkan NAMA variabel yang bermasalah, tidak pernah nilainya.
class LayarGalatEnv extends StatelessWidget {
  /// Membuat layar galat untuk daftar [masalah] (nama variabel).
  const LayarGalatEnv({
    required this.masalah,
    this.judul = 'env/app.json belum diisi',
    this.petunjuk,
    super.key,
  });

  /// Nama variabel yang kosong atau tidak valid.
  final List<String> masalah;

  /// Judul galat.
  final String judul;

  /// Petunjuk perbaikan; bawaannya cara mengisi env/app.json.
  final String? petunjuk;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('zyStock', style: teks.displayMedium),
              const SizedBox(height: 16),
              Text(judul, style: teks.headlineSmall),
              if (masalah.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text('Yang bermasalah:'),
                for (final nama in masalah) Text('•  $nama'),
              ],
              const SizedBox(height: 12),
              Text(
                petunjuk ??
                    'Salin env/app.example.json menjadi env/app.json, isi URL '
                        'dan kunci publishable Supabase, lalu jalankan dengan:\n'
                        'flutter run -d windows --dart-define-from-file=env/app.json',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
