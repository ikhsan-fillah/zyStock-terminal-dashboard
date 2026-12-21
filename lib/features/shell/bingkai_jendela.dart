import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import 'logo_zystock.dart';
import 'tombol_jendela.dart';

/// Tinggi bar jendela (piksel logis), sama dengan bar perintah.
const double tinggiBarJendela = 40;

/// Penanda bahwa app berjalan dalam [BingkaiJendelaZy] (bilah judul bawaan
/// Windows dimatikan). Bar perintah memakainya untuk menggabungkan diri
/// dengan bilah judul (opsi B, PUTUSAN Ikhsan 21 Des 2026) dan memberi tahu
/// bingkai bahwa bar tipis cadangan tidak perlu tampil.
class BingkaiJendelaScope extends InheritedWidget {
  /// Membuat penanda.
  const BingkaiJendelaScope({
    required this.barShellAda,
    required super.child,
    super.key,
  });

  /// True selama bar perintah shell tampil dan memegang tombol jendela.
  final ValueNotifier<bool> barShellAda;

  /// Penanda terdekat, atau null di tes dan di HP (tanpa bingkai).
  static BingkaiJendelaScope? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<BingkaiJendelaScope>();

  @override
  bool updateShouldNotify(BingkaiJendelaScope oldWidget) =>
      barShellAda != oldWidget.barShellAda;
}

/// Bingkai jendela desktop tanpa bilah judul bawaan (window_manager 0.6.0,
/// PUTUSAN Ikhsan 21 Des 2026). Setelah login, bar perintah menjadi bilah
/// judul (logo, perintah, tag data, Keluar, tombol jendela). Di layar yang
/// tidak punya bar perintah (login, galat), [BarJendelaTipis] tampil sebagai
/// gantinya. Isi layar tidak diubah.
///
/// Hanya dipakai di app desktop (lihat `ZyStockApp.bingkaiJendela`). Tes
/// tidak memakainya, karena tidak ada jendela native di sana.
class BingkaiJendelaZy extends StatefulWidget {
  /// Membungkus [child] dengan bingkai jendela.
  const BingkaiJendelaZy({required this.child, super.key});

  /// Isi aplikasi.
  final Widget child;

  @override
  State<BingkaiJendelaZy> createState() => _BingkaiJendelaZyState();
}

class _BingkaiJendelaZyState extends State<BingkaiJendelaZy> {
  final _barShellAda = ValueNotifier<bool>(false);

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
    return BingkaiJendelaScope(
      barShellAda: _barShellAda,
      child: DragToResizeArea(
        child: Column(
          children: [
            ValueListenableBuilder<bool>(
              valueListenable: _barShellAda,
              builder: (context, ada, _) =>
                  ada ? const SizedBox.shrink() : const BarJendelaTipis(),
            ),
            Expanded(child: widget.child),
          ],
        ),
      ),
    );
  }
}

/// Bar jendela 40 px untuk layar tanpa bar perintah: logo, nama, area geser
/// jendela, dan tombol jendela.
class BarJendelaTipis extends StatelessWidget {
  /// Membuat bar tipis.
  const BarJendelaTipis({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: tinggiBarJendela,
      padding: const EdgeInsets.only(left: 12),
      decoration: const BoxDecoration(
        color: ZyColors.bg1,
        border: Border(bottom: BorderSide(color: ZyColors.line)),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Tanpa const: kompilator menolak DragToMoveArea di konteks const,
          // walau penganalisis menganjurkannya.
          // ignore: prefer_const_constructors
          Positioned.fill(
            // ignore: prefer_const_constructors
            child: DragToMoveArea(child: SizedBox.expand()),
          ),
          Row(
            children: [
              const LogoZyStock(),
              const SizedBox(width: 8),
              const Text('zyStock', style: ZyText.judulIsi),
              const SizedBox(width: 6),
              Text('IDX', style: ZyText.isiTabel.copyWith(color: ZyColors.dim)),
              const Spacer(),
              const TombolJendelaZy(),
            ],
          ),
        ],
      ),
    );
  }
}
