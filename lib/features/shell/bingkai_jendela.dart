import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import '../../ui/tema/zy_text.dart';

/// Bingkai jendela desktop dengan bilah judul sendiri (window_manager 0.6.0,
/// PUTUSAN Ikhsan 21 Des 2026). Bilah judul bawaan Windows dimatikan, lalu
/// [WindowCaption] dipasang di atas isi. Isi layar tidak diubah.
///
/// Hanya dipakai di app desktop (lihat `ZyStockApp.bingkaiJendela`). Tes
/// tidak memakainya, karena tidak ada jendela native di sana.
class BingkaiJendelaZy extends StatefulWidget {
  /// Membungkus [child] dengan bilah judul.
  const BingkaiJendelaZy({required this.child, super.key});

  /// Isi aplikasi di bawah bilah judul.
  final Widget child;

  @override
  State<BingkaiJendelaZy> createState() => _BingkaiJendelaZyState();
}

class _BingkaiJendelaZyState extends State<BingkaiJendelaZy> {
  @override
  void initState() {
    super.initState();
    // Jendela native sudah ada sebelum frame pertama. Bilah bawaan dimatikan
    // setelah frame pertama supaya tidak ada dua bilah judul.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WindowManager.instance.getCurrent()?.titleBarStyle = TitleBarStyle.hidden;
    });
  }

  @override
  Widget build(BuildContext context) {
    return DragToResizeArea(
      child: Column(
        children: [
          WindowCaption(
            brightness: Theme.of(context).brightness,
            title: const Text(
              'zyStock',
              style: TextStyle(
                fontFamily: ZyText.sans,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(child: widget.child),
        ],
      ),
    );
  }
}
