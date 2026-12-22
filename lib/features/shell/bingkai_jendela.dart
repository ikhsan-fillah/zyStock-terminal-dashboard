import 'dart:async';

import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import 'logo_zystock.dart';
import 'tombol_jendela.dart';

/// Tinggi bar jendela (piksel logis), sama dengan bar perintah.
const double tinggiBarJendela = 40;

/// Jeda antar percobaan menyembunyikan bilah judul bawaan.
const Duration jedaCobaBilah = Duration(milliseconds: 100);

/// Memanggil [coba] sekali sekarang, lalu tiap [jedaCobaBilah] sampai hasilnya
/// true. Mengembalikan timer yang masih berjalan, atau null bila percobaan
/// pertama sudah berhasil.
Timer? ulangiSampaiBerhasil(bool Function() coba) {
  if (coba()) return null;
  return Timer.periodic(jedaCobaBilah, (timer) {
    if (coba()) timer.cancel();
  });
}

/// Menyembunyikan bilah judul bawaan [jendela]. Mengembalikan true bila sudah
/// tersembunyi.
///
/// Jendela yang belum tampil tidak diubah. Runner menampilkan jendela setelah
/// frame pertama tergambar (`flutter_window.cpp`); mengubah ukuran area klien
/// sebelum itu membuat jendela tidak pernah tampil atau tinggal putih sampai
/// di-minimize lalu dibuka lagi.
bool sembunyikanBilah(Window? jendela) {
  if (jendela == null || !jendela.isVisible) return false;
  jendela.titleBarStyle = TitleBarStyle.hidden;
  return jendela.titleBarStyle == TitleBarStyle.hidden;
}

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
  Timer? _cobaBilah;

  @override
  void initState() {
    super.initState();
    // Bilah bawaan dimatikan setelah jendela tampil, supaya tidak ada dua
    // bilah judul. Di Windows, getCurrent() hanya menemukan jendela yang sedang
    // aktif (GetActiveWindow). Kalau jendela belum tampil atau app tidak aktif
    // (mis. pengguna mengklik jendela lain selagi app dimuat), coba lagi sampai
    // berhasil.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _cobaBilah = ulangiSampaiBerhasil(
        () => sembunyikanBilah(WindowManager.instance.getCurrent()),
      );
    });
  }

  @override
  void dispose() {
    _cobaBilah?.cancel();
    _barShellAda.dispose();
    super.dispose();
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
