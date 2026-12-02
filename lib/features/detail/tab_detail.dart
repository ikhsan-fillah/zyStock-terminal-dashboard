/// Bilah tab dan isi tab di bawah chart Detail (revisi 25 Nov 2026, D1):
/// Broker, Analisa, Fundamental, dan Teknikal saham (1 Des 2026). Hanya satu isi tab yang dibangun pada satu
/// waktu, dan pergantian tab tidak membangun ulang baris chart di atasnya.
library;

import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

  /// Tinggi isi tab.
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

/// Isi tab terpilih. Broker, Analisa, dan Fundamental setinggi
/// [UkuranTabDetail.tinggiArea] dan panelnya menggulir di dalam dirinya
/// sendiri. Teknikal saham mengikuti panjang isinya (permintaan Ikhsan
/// 3 Des 2026: sembilan kartu sulit dianalisa bila dibatasi 420 px); halaman
/// Detail yang menggulir.
class AreaTabDetail extends ConsumerWidget {
  /// Membuat area tab.
  const AreaTabDetail({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(tabDetailProvider)) {
      TabDetail.teknikalSaham => const HalamanTeknikalSaham(),
      final tab => SizedBox(
        height: UkuranTabDetail.tinggiArea,
        child: switch (tab) {
          TabDetail.broker => const _TabBroker(),
          TabDetail.analisa => const _TabAnalisa(),
          _ => const _TabFundamental(),
        },
      ),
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
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: lebar.bigRitel, child: const PanelBigRitel()),
            const SizedBox(width: UkuranTabDetail.jarak),
            // Empat grafik tidak muat di 420: digulir di dalam panel (Ikhsan
            // 25 Nov 2026). Expanded supaya jendela sempit tidak overflow.
            const Expanded(child: PanelNetPerHari()),
            const SizedBox(width: UkuranTabDetail.jarak),
            SizedBox(width: lebar.flow, child: const PanelBrokerFlow()),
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
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(width: UkuranTabDetail.lebarSwing, child: PanelSwingRingkas()),
        SizedBox(width: UkuranTabDetail.jarak),
        SizedBox(width: UkuranTabDetail.lebarMl, child: PanelMlRiwayat()),
        SizedBox(width: UkuranTabDetail.jarak),
        Expanded(child: PanelBerita()),
      ],
    );
  }
}

class _TabFundamental extends StatelessWidget {
  const _TabFundamental();

  @override
  Widget build(BuildContext context) {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: RingkasFundamental()),
        SizedBox(width: UkuranTabDetail.jarak),
        SizedBox(width: UkuranTabDetail.lebarProfil, child: RingkasProfil()),
      ],
    );
  }
}
