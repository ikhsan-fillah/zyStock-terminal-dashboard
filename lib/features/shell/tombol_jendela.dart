import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

/// Tombol perkecil, perbesar atau pulihkan, dan tutup untuk bilah judul
/// sendiri (window_manager 0.6.0). Tinggi mengikuti bar tempatnya, 40 piksel.
///
/// Tombol perbesar dibungkus [MaximizeButtonArea] supaya Windows 11 tetap
/// membuka pilihan tata letak jendela (snap layouts) di atasnya.
class TombolJendelaZy extends StatefulWidget {
  /// Membuat tiga tombol jendela.
  const TombolJendelaZy({super.key});

  /// Tinggi tombol, sama dengan bar perintah.
  static const double tinggi = 40;

  @override
  State<TombolJendelaZy> createState() => _TombolJendelaZyState();
}

class _TombolJendelaZyState extends State<TombolJendelaZy> {
  ListenerId? _pendengar;
  bool _maksimum = false;

  Window? get _jendela => WindowManager.instance.getCurrent();

  @override
  void initState() {
    super.initState();
    _maksimum = _jendela?.isMaximized ?? false;
    _pendengar = WindowManager.instance.addListener((event) {
      switch (event) {
        case WindowMaximizedEvent():
        case WindowRestoredEvent():
          final maksimum = _jendela?.isMaximized ?? false;
          if (maksimum != _maksimum && mounted) {
            setState(() => _maksimum = maksimum);
          }
        default:
          break;
      }
    });
  }

  @override
  void dispose() {
    final pendengar = _pendengar;
    if (pendengar != null) WindowManager.instance.removeListener(pendengar);
    super.dispose();
  }

  void _perkecil() {
    final jendela = _jendela;
    if (jendela == null) return;
    if (jendela.isMinimized) {
      jendela.restore();
    } else {
      jendela.minimize();
    }
  }

  @override
  Widget build(BuildContext context) {
    const gelap = Brightness.dark;
    return SizedBox(
      height: TombolJendelaZy.tinggi,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            button: true,
            label: 'Perkecil jendela',
            excludeSemantics: true,
            child: WindowCaptionButton.minimize(
              brightness: gelap,
              onPressed: _perkecil,
            ),
          ),
          MaximizeButtonArea(
            child: Semantics(
              button: true,
              label: _maksimum ? 'Pulihkan jendela' : 'Perbesar jendela',
              excludeSemantics: true,
              child: _maksimum
                  ? WindowCaptionButton.unmaximize(
                      brightness: gelap,
                      onPressed: () => _jendela?.unmaximize(),
                    )
                  : WindowCaptionButton.maximize(
                      brightness: gelap,
                      onPressed: () => _jendela?.maximize(),
                    ),
            ),
          ),
          Semantics(
            button: true,
            label: 'Tutup jendela',
            excludeSemantics: true,
            child: WindowCaptionButton.close(
              brightness: gelap,
              onPressed: () => _jendela?.close(),
            ),
          ),
        ],
      ),
    );
  }
}
