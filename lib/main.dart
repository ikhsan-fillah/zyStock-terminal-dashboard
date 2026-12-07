import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'bootstrap.dart';
import 'ui/tema/zy_zoom.dart';

/// Titik masuk desktop. Bagian yang sama dengan HP ada di `bootstrap.dart`;
/// zoom hanya urusan desktop.
Future<void> main() => jalankanZyStock(
      app: const ZyStockApp(),
      overridePlatform: () async {
        // Hanya pilihan zoom (bukan rahasia). Gagal dibaca: pakai bawaan.
        const kunciZoom = 'zoom_tampilan';
        SharedPreferences? preferensi;
        try {
          preferensi = await SharedPreferences.getInstance();
        } catch (_) {
          preferensi = null;
        }
        return [
          zoomAwalProvider.overrideWithValue(
            preferensi?.getDouble(kunciZoom) ?? zoomBawaan,
          ),
          simpanZoomProvider.overrideWithValue(
            (z) => preferensi?.setDouble(kunciZoom, z),
          ),
        ];
      },
    );
