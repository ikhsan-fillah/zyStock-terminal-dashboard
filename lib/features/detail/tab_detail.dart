/// Bilah tab dan isi tab di bawah chart Detail (revisi 25 Nov 2026, D1):
/// Broker, Analisa, Fundamental, dan Teknikal saham (1 Des 2026). Hanya satu isi tab yang dibangun pada satu
/// waktu, dan pergantian tab tidak membangun ulang baris chart di atasnya.
library;

import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'baris_sama_tinggi.dart';
import '../../ui/komponen/zy_focusable.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../berita/panel_berita.dart';
import '../fundamental/ringkas_fundamental.dart';
import '../fundamental/ringkas_profil.dart';
import '../swing/panel_swing_ringkas.dart';
import '../teknikal_saham/tampilan/halaman_teknikal_saham.dart';
import 'broker/panel_big_ritel.dart';
import 'broker/panel_net_per_hari.dart';
import 'broker_flow/panel_broker_flow.dart';
import 'panel_ml_riwayat.dart';
import '../ml_kalibrasi/panel_kalibrasi.dart';

/// Tab di bawah chart Detail, urut dari kiri.
enum TabDetail {
  /// Broker (tab bawaan).
  broker(
    'Broker',
    'Big player vs ritel, net per hari, dan broker flow net kumulatif',
  ),

  /// Analisa swing, ML, berita.
  analisa('Analisa', 'Analisa swing Claude, riwayat ML, dan berita'),

  /// Ringkasan fundamental.
  fundamental('Fundamental', 'Ringkasan fundamental dan profil pemegang saham'),

  /// Kondisi teknikal otomatis dari sembilan kategori (1 Des 2026).
  teknikalSaham(
    'Teknikal saham',
    'Kondisi teknikal otomatis dari harga harian, edukatif',
  );

  const TabDetail(this.label, this.petunjuk);

  /// Label tombol tab.
  final String label;

  /// Petunjuk satu baris di kanan bilah tab.
  final String petunjuk;
}

/// Tab Detail terpilih. USULAN: mengganti saham tidak mengubah tab, dan tab
/// tidak disimpan antar sesi aplikasi (belum diputuskan Ikhsan).
class TabDetailNotifier extends Notifier<TabDetail> {
  @override
  TabDetail build() => TabDetail.broker;

  /// Mengganti tab.
  void pilih(TabDetail tab) => state = tab;
}

/// Tab Detail terpilih.
final tabDetailProvider = NotifierProvider<TabDetailNotifier, TabDetail>(
  TabDetailNotifier.new,
);

/// Ukuran area tab (kanvas 25 Nov 2026), piksel logis.
abstract final class UkuranTabDetail {
  /// Tinggi bilah tab.
  static const double tinggiBilah = 30;

  /// Tinggi terkecil isi tab. Tab yang isinya lebih panjang tumbuh melewatinya
  /// (3 Des 2026); panel yang dirancang mengisi tinggi memakai angka ini.
  static const double tinggiArea = 420;

  /// Jarak antarpanel dan antara bilah dengan isi.
  static const double jarak = 6;

  /// Lebar terkecil panel Big player vs ritel (tab Broker).
  static const double lebarBigRitel = 392;

  /// Lebar terbesar panel Big player vs ritel. USULAN (26 Nov 2026).
  static const double lebarBigRitelMaks = 620;

  /// Lebar terbesar panel Net per hari, supaya bar harian tidak berjauhan
  /// (permintaan Ikhsan 26 Nov 2026; angkanya USULAN). Pada 1280 panel ini
  /// tetap sekitar 264 px (diterima Ikhsan 25 Nov 2026).
  static const double lebarNetMaks = 460;

  /// Lebar terkecil panel Broker flow.
  static const double lebarFlow = 600;

  /// Lebar panel Analisa swing (tab Analisa).
  static const double lebarSwing = 480;

  /// Lebar panel ML riwayat (tab Analisa).
  static const double lebarMl = 420;

  /// Lebar panel Profil ringkas (tab Fundamental).
  static const double lebarProfil = 560;
}

/// Bilah tiga tab dengan petunjuk di kanan. Panah kiri/kanan berpindah tab bila
/// fokus ada di bilah (pola tablist, USULAN).
class BilahTabDetail extends ConsumerStatefulWidget {
  /// Membuat bilah tab.
  const BilahTabDetail({super.key});

  @override
  ConsumerState<BilahTabDetail> createState() => _BilahTabDetailState();
}

class _BilahTabDetailState extends ConsumerState<BilahTabDetail> {
  final List<FocusNode> _fokus = [
    for (final t in TabDetail.values) FocusNode(debugLabel: 'tab ${t.label}'),
  ];

  @override
  void dispose() {
    for (final f in _fokus) {
      f.dispose();
    }
    super.dispose();
  }

  /// Pindah [arah] langkah dari tab yang berfokus, berputar di ujung.
  void _geser(int arah) {
    final berfokus = _fokus.indexWhere((f) => f.hasFocus);
    final dari = berfokus >= 0 ? berfokus : ref.read(tabDetailProvider).index;
    final ke = (dari + arah) % TabDetail.values.length;
    ref.read(tabDetailProvider.notifier).pilih(TabDetail.values[ke]);
    _fokus[ke].requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final aktif = ref.watch(tabDetailProvider);
    return Container(
      height: UkuranTabDetail.tinggiBilah,
      decoration: const BoxDecoration(
        color: ZyColors.bg1,
        border: Border(bottom: BorderSide(color: ZyColors.line)),
      ),
      child: Row(
        children: [
          CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
                  _geser(-1),
              const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
                  _geser(1),
            },
            child: Semantics(
              container: true,
              explicitChildNodes: true,
              role: SemanticsRole.tabBar,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final t in TabDetail.values)
                    _TombolTab(
                      tab: t,
                      aktif: t == aktif,
                      fokus: _fokus[t.index],
                      onTap: () {
                        // Klik juga memberi fokus supaya panah langsung jalan.
                        _fokus[t.index].requestFocus();
                        ref.read(tabDetailProvider.notifier).pilih(t);
                      },
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              aktif.petunjuk,
              key: const ValueKey('petunjuk-tab-detail'),
              textAlign: TextAlign.right,
              softWrap: false,
              overflow: TextOverflow.clip,
              style: ZyText.catatan,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }
}

class _TombolTab extends StatelessWidget {
  const _TombolTab({
    required this.tab,
    required this.aktif,
    required this.fokus,
    required this.onTap,
  });

  final TabDetail tab;
  final bool aktif;
  final FocusNode fokus;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ZyFocusable(
      selected: aktif,
      peran: SemanticsRole.tab,
      focusNode: fokus,
      radius: 0,
      onTap: onTap,
      builder: (context, hover, _) => Container(
        height: UkuranTabDetail.tinggiBilah - 1,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: hover && !aktif ? ZyColors.rowSel : null,
          border: Border(
            bottom: BorderSide(
              color: aktif ? ZyColors.accent : ZyColors.bg1,
              width: 2,
            ),
          ),
        ),
        child: Text(
          tab.label,
          style: ZyText.isiTabel.copyWith(
            color: aktif ? ZyColors.text : ZyColors.dim,
            fontWeight: aktif ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

/// Isi tab terpilih. Tinggi tiap tab mengikuti isinya sendiri (permintaan
/// Ikhsan 3 Des 2026: panel yang isinya banyak tampil penuh, tidak dibatasi
/// satu tinggi yang sama), tetapi tidak di bawah [UkuranTabDetail.tinggiArea];
/// panel sebaris disamakan dengan yang tertinggi dan halaman Detail yang
/// menggulir.
class AreaTabDetail extends ConsumerWidget {
  /// Membuat area tab.
  const AreaTabDetail({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(tabDetailProvider)) {
      TabDetail.broker => const _TabBroker(),
      TabDetail.analisa => const _TabAnalisa(),
      TabDetail.fundamental => const _TabFundamental(),
      TabDetail.teknikalSaham => const HalamanTeknikalSaham(),
    };
  }
}

/// Lebar tiga panel tab Broker untuk area selebar [total]. Net per hari dibatasi
/// [UkuranTabDetail.lebarNetMaks]; kelebihannya dibagi ke Big player vs ritel
/// (separuh, sampai batasnya) dan Broker flow (sisanya).
({double bigRitel, double net, double flow}) lebarTabBroker(double total) {
  const bigMin = UkuranTabDetail.lebarBigRitel;
  const flowMin = UkuranTabDetail.lebarFlow;
  const netMaks = UkuranTabDetail.lebarNetMaks;
  final isi = total - 2 * UkuranTabDetail.jarak;
  final sisaNet = isi - bigMin - flowMin;
  if (sisaNet <= netMaks) {
    return (bigRitel: bigMin, net: sisaNet < 0 ? 0 : sisaNet, flow: flowMin);
  }
  final big = (bigMin + (sisaNet - netMaks) * 0.5).clamp(
    bigMin,
    UkuranTabDetail.lebarBigRitelMaks,
  );
  return (bigRitel: big, net: netMaks, flow: isi - big - netMaks);
}

class _TabBroker extends StatelessWidget {
  const _TabBroker();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, batas) {
        final lebar = lebarTabBroker(batas.maxWidth);
        // Net per hari mengisi sisa lebar supaya jendela sempit tidak overflow.
        // Keempat grafiknya ditampilkan penuh (tinggi mengikuti isi).
        return BarisSamaTinggi(
          jarak: UkuranTabDetail.jarak,
          tinggiMinimum: UkuranTabDetail.tinggiArea,
          lebar: [lebar.bigRitel, null, lebar.flow],
          children: const [
            PanelBigRitel(),
            PanelNetPerHari(),
            PanelBrokerFlow(),
          ],
        );
      },
    );
  }
}

class _TabAnalisa extends StatelessWidget {
  const _TabAnalisa();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BarisSamaTinggi(
          jarak: UkuranTabDetail.jarak,
          tinggiMinimum: UkuranTabDetail.tinggiArea,
          lebar: [UkuranTabDetail.lebarSwing, UkuranTabDetail.lebarMl, null],
          children: [PanelSwingRingkas(), PanelMlRiwayat(), PanelBerita()],
        ),
        SizedBox(height: UkuranTabDetail.jarak),
        _BarisKalibrasi(),
      ],
    );
  }
}

/// Panel kalibrasi skor ML tepat di bawah kolom riwayat prediksi (permintaan
/// Ikhsan 6 Des 2026: Detail saham, di bawah PanelMlRiwayat). Ukuran LINTAS
/// SAHAM, tidak mengikuti saham terpilih. Sengaja di luar [BarisSamaTinggi]:
/// isinya berubah tinggi saat data selesai dimuat, dan anak baris itu diberi
/// tinggi tegas sehingga pertumbuhannya tidak dikabarkan ke induk.
class _BarisKalibrasi extends StatelessWidget {
  const _BarisKalibrasi();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(
        left: UkuranTabDetail.lebarSwing + UkuranTabDetail.jarak,
      ),
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: UkuranTabDetail.lebarMl,
          child: PanelKalibrasiMl(),
        ),
      ),
    );
  }
}

class _TabFundamental extends StatelessWidget {
  const _TabFundamental();

  @override
  Widget build(BuildContext context) {
    return const BarisSamaTinggi(
      jarak: UkuranTabDetail.jarak,
      tinggiMinimum: UkuranTabDetail.tinggiArea,
      lebar: [null, UkuranTabDetail.lebarProfil],
      children: [RingkasFundamental(), RingkasProfil()],
    );
  }
}
