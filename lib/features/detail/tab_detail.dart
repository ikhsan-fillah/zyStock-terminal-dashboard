/// Bilah tab dan isi tab di bawah chart Detail (revisi 25 Nov 2026, D1):
/// Broker, Analisa, Fundamental, Teknikal saham (1 Des 2026), dan Jenuh bawah
/// (JB12), dan BUY SELL (IN2). Hanya satu isi tab yang dibangun pada satu
/// waktu, dan pergantian tab tidak membangun ulang baris chart di atasnya.
library;

import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/saham_terpilih.dart';
import '../../core/pemindai/jenuh_bawah.dart';
import '../../ui/komponen/penanda_jenuh.dart';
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
import 'buy_sell/tab_buy_sell.dart';
import 'jenuh_bawah/data_jenuh_bawah.dart';
import 'jenuh_bawah/tab_jenuh_bawah.dart';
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
  ),

  /// JB12. Kondisi jenuh bawah. Labelnya diberi simbol bila ada kondisi.
  jenuhBawah(
    'Jenuh bawah',
    // DD68.
    'StochRSI dan MACD jenuh bawah di dekat support, bukan sinyal beli',
  ),

  /// IN2, LB10. Tab keenam.
  buySell('BUY SELL', 'Calon dasar dan puncak, potensi awal, dan cara membacanya');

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

/// JB15. Naik tiap kali tab diminta tampil (tag di samping harga), supaya
/// bilah tab digulirkan ke layar.
class MintaTampilTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  /// Meminta bilah tab ditampilkan.
  void minta() => state++;
}

/// Permintaan menampilkan bilah tab.
final mintaTampilTabProvider = NotifierProvider<MintaTampilTabNotifier, int>(
  MintaTampilTabNotifier.new,
);

/// DD65. Tab panel kanan baris 1.
enum TabKanan {
  /// Sinyal dan indikator (bawaan).
  teknikal('Teknikal'),

  /// Broker summary.
  broker('Broker summary');

  const TabKanan(this.label);

  /// Label tab.
  final String label;
}

/// DD65. Tab panel kanan; diingat selama app terbuka.
class TabKananNotifier extends Notifier<TabKanan> {
  @override
  TabKanan build() => TabKanan.teknikal;

  /// Mengganti tab.
  void pilih(TabKanan tab) => state = tab;
}

/// Tab panel kanan terpilih.
final tabKananProvider = NotifierProvider<TabKananNotifier, TabKanan>(
  TabKananNotifier.new,
);

/// DD61. Chart diperbesar (baris 1 bertambah tinggi); diingat selama app
/// terbuka.
class ChartBesarNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  /// Perbesar atau kecilkan.
  void balik() => state = !state;
}

/// Apakah chart Detail sedang diperbesar.
final chartBesarProvider = NotifierProvider<ChartBesarNotifier, bool>(
  ChartBesarNotifier.new,
);

/// DD35. Membuka tab Teknikal di panel kanan (sel Sinyal bar saham). Naik tiap
/// kali diminta supaya panel juga digulirkan ke layar.
class MintaTeknikalNotifier extends Notifier<int> {
  @override
  int build() => 0;

  /// Meminta tab Teknikal ditampilkan.
  void minta() {
    ref.read(tabKananProvider.notifier).pilih(TabKanan.teknikal);
    state++;
  }
}

/// Permintaan menampilkan panel Teknikal.
final mintaTeknikalProvider = NotifierProvider<MintaTeknikalNotifier, int>(
  MintaTeknikalNotifier.new,
);

/// Ukuran area tab (kanvas 25 Nov 2026), piksel logis.
abstract final class UkuranTabDetail {
  /// DD67. Tinggi bilah tab, termasuk garis tepinya.
  static const double tinggiBilah = 38;

  /// Tinggi terkecil isi tab. Tab yang isinya lebih panjang tumbuh melewatinya
  /// (3 Des 2026); panel yang dirancang mengisi tinggi memakai angka ini.
  static const double tinggiArea = 420;

  /// Jarak antarpanel dan antara bilah dengan isi.
  static const double jarak = 6;

  /// TB1. Lebar panel Big player vs ritel (tab Broker). USULAN.
  static const double lebarBigRitel = 500;

  /// TB1. Batas bawah bila Broker flow butuh tempat. Pada lebar terkecil shell
  /// (1.080 px) panel ini masih sekitar 454 px, jadi tidak tercapai di app.
  static const double lebarBigRitelMin = 392;

  /// Lebar terkecil panel Broker flow.
  static const double lebarFlow = 600;

  /// Lebar panel Analisa swing (tab Analisa).
  static const double lebarSwing = 480;

  /// Lebar panel ML riwayat (tab Analisa).
  static const double lebarMl = 420;

  /// Lebar terkecil panel Berita (tab Analisa); di bawahnya dua panel lain
  /// menyempit sebanding. USULAN.
  static const double lebarBeritaMin = 320;

  /// Lebar panel Profil ringkas (tab Fundamental).
  static const double lebarProfil = 560;
}

/// Bilah tab dengan petunjuk di kanan. Panah kiri/kanan berpindah tab bila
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
    // JB12. Simbol di label tab bila ada kondisi.
    final kode = ref.watch(sahamTerpilihProvider);
    final kondisi = ref
        .watch(hasilJenuhBawahProvider(kode))
        .value
        ?.terakhir
        ?.kondisi;
    ref.listen(mintaTampilTabProvider, (_, _) {
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 200),
      );
    });
    return Container(
      height: UkuranTabDetail.tinggiBilah,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: ZyColors.panel,
        border: Border.all(color: ZyColors.line),
        borderRadius: BorderRadius.circular(3),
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
                      kondisi: t == TabDetail.jenuhBawah ? kondisi : null,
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
    this.kondisi,
  });

  final TabDetail tab;
  final bool aktif;
  final FocusNode fokus;
  final VoidCallback onTap;

  /// JB12. Kondisi jenuh bawah (hanya tab itu).
  final KondisiJenuh? kondisi;

  @override
  Widget build(BuildContext context) {
    final k = kondisi;
    return ZyFocusable(
      selected: aktif,
      peran: SemanticsRole.tab,
      focusNode: fokus,
      radius: 0,
      onTap: onTap,
      builder: (context, hover, _) => Container(
        height: UkuranTabDetail.tinggiBilah - 2,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: hover && !aktif ? ZyColors.rowSel : null,
          border: Border(
            bottom: BorderSide(
              color: aktif ? ZyColors.accent : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: _label(k),
      ),
    );
  }

  Widget _label(KondisiJenuh? k) {
    final teks = Text(
      k == null ? tab.label : '${k.simbol} ${tab.label}',
      // JB10. Simbol selalu berkata bagi pembaca layar.
      semanticsLabel: k == null ? null : '${tab.label}, ${k.kata}',
      style: ZyText.isiTabel.copyWith(
        fontSize: 13,
        color: aktif ? ZyColors.text : ZyColors.dim,
        fontWeight: aktif ? FontWeight.w600 : FontWeight.w500,
      ),
    );
    // Tooltip di dalam tombol: anak TabBar harus berperan tab.
    return k == null
        ? teks
        : Tooltip(message: k.kata, excludeFromSemantics: true, child: teks);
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
      TabDetail.jenuhBawah => const TabJenuhBawah(),
      TabDetail.buySell => const TabBuySell(),
    };
  }
}

/// TB1. Lebar panel Big player vs ritel untuk area selebar [total]:
/// [UkuranTabDetail.lebarBigRitel], menyempit hanya bila Broker flow tidak lagi
/// mendapat [UkuranTabDetail.lebarFlow].
double lebarBigRitelTabBroker(double total) =>
    (total - UkuranTabDetail.jarak - UkuranTabDetail.lebarFlow).clamp(
      UkuranTabDetail.lebarBigRitelMin,
      UkuranTabDetail.lebarBigRitel,
    );

/// TB1. Baris atas: Big player vs ritel dan Broker flow (TB8: isinya tidak
/// berubah). Baris bawah: Net per hari selebar area.
class _TabBroker extends StatelessWidget {
  const _TabBroker();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, batas) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BarisSamaTinggi(
            jarak: UkuranTabDetail.jarak,
            tinggiMinimum: UkuranTabDetail.tinggiArea,
            lebar: [lebarBigRitelTabBroker(batas.maxWidth), null],
            children: const [PanelBigRitel(), PanelBrokerFlow()],
          ),
          const SizedBox(height: UkuranTabDetail.jarak),
          const PanelNetPerHari(),
        ],
      ),
    );
  }
}

/// DD70. Lebar panel Analisa swing dan ML untuk area selebar [total]: 480 dan
/// 420, menyempit sebanding bila Berita tidak lagi mendapat
/// [UkuranTabDetail.lebarBeritaMin].
(double, double) lebarTabAnalisa(double total) {
  const tetap = UkuranTabDetail.lebarSwing + UkuranTabDetail.lebarMl;
  final sisa =
      total - UkuranTabDetail.lebarBeritaMin - 2 * UkuranTabDetail.jarak;
  final skala = sisa >= tetap ? 1.0 : sisa / tetap;
  return (
    UkuranTabDetail.lebarSwing * skala,
    UkuranTabDetail.lebarMl * skala,
  );
}

class _TabAnalisa extends StatelessWidget {
  const _TabAnalisa();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, batas) {
        final (swing, ml) = lebarTabAnalisa(batas.maxWidth);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BarisSamaTinggi(
              jarak: UkuranTabDetail.jarak,
              tinggiMinimum: UkuranTabDetail.tinggiArea,
              lebar: [swing, ml, null],
              children: const [
                PanelSwingRingkas(),
                PanelMlRiwayat(),
                PanelBerita(),
              ],
            ),
            const SizedBox(height: UkuranTabDetail.jarak),
            _BarisKalibrasi(kiri: swing, lebar: ml),
          ],
        );
      },
    );
  }
}

/// Panel kalibrasi skor ML tepat di bawah kolom riwayat prediksi (permintaan
/// Ikhsan 6 Des 2026: Detail saham, di bawah PanelMlRiwayat). Ukuran LINTAS
/// SAHAM, tidak mengikuti saham terpilih. Sengaja di luar [BarisSamaTinggi]:
/// isinya berubah tinggi saat data selesai dimuat, dan anak baris itu diberi
/// tinggi tegas sehingga pertumbuhannya tidak dikabarkan ke induk.
class _BarisKalibrasi extends StatelessWidget {
  const _BarisKalibrasi({required this.kiri, required this.lebar});

  /// Lebar kolom Analisa swing di kirinya.
  final double kiri;

  /// Lebar kolom ML.
  final double lebar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: kiri + UkuranTabDetail.jarak),
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: lebar, child: const PanelKalibrasiMl()),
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
