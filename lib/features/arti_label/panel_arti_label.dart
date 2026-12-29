/// Panel Arti label 440 px di kanan, di atas halaman (DD44, DD47, kanvas 04,
/// 04b, 04c). Halaman di belakangnya tetap bisa dipakai.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/saham/arti_label.dart';
import '../../ui/komponen/zy_focusable.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_scroll_behavior.dart';
import '../../ui/tema/zy_text.dart';
import '../buy_sell/data_calon.dart';
import '../detail/tab_detail.dart';
import '../ihsg/data_pemindai.dart' show mintaPemindaiProvider;
import '../shell/rute.dart';
import '../swing/jurnal/bar_sub_tab_swing.dart';
import '../teknikal/data_teknikal.dart';
import '../teknikal/model_contoh.dart';
import 'data_arti_label.dart';

/// Ukuran panel (kanvas 04).
abstract final class UkuranArtiLabel {
  /// Lebar panel.
  static const double lebar = 440;

  /// Tinggi baris judul.
  static const double tinggiJudul = 44;

  /// Tinggi baris tab, termasuk garis bawahnya.
  static const double tinggiTab = 35;
}

const _isi = TextStyle(
  fontFamily: ZyText.sans,
  fontFamilyFallback: ZyText.cadangan,
  fontSize: 12.5,
  height: 1.5,
  color: ZyColors.textBright,
);

/// Warna tag contoh.
({Color latar, Color teks, Color? garis}) _warnaTag(GayaTagArti g) =>
    switch (g) {
      GayaTagArti.naik => (
        latar: ZyColors.tagSegarBg,
        teks: ZyColors.up,
        garis: null,
      ),
      GayaTagArti.turun => (
        latar: ZyColors.tagNegBg,
        teks: ZyColors.tagNegFg,
        garis: null,
      ),
      GayaTagArti.peringatan => (
        latar: ZyColors.tagSebagianBg,
        teks: ZyColors.warn,
        garis: null,
      ),
      GayaTagArti.netral => (
        latar: ZyColors.tagInfoBg,
        teks: ZyColors.textBright,
        garis: null,
      ),
      GayaTagArti.biru => (
        latar: ZyColors.jenuhBerbalikBg,
        teks: ZyColors.accent,
        garis: null,
      ),
      GayaTagArti.bingkai => (
        latar: Colors.transparent,
        teks: ZyColors.dim,
        garis: ZyColors.beritaBatang,
      ),
      GayaTagArti.tandaB => (
        latar: ZyColors.tagSebagianBg,
        teks: ZyColors.warn,
        garis: ZyColors.warn,
      ),
      GayaTagArti.naikTegas => (
        latar: ZyColors.tagSegarBg,
        teks: ZyColors.up,
        garis: ZyColors.up,
      ),
      GayaTagArti.turunTegas => (
        latar: ZyColors.tagNegBg,
        teks: ZyColors.tagNegFg,
        garis: ZyColors.tagNegFg,
      ),
      GayaTagArti.naikGaris => (
        latar: Colors.transparent,
        teks: ZyColors.up,
        garis: ZyColors.up,
      ),
      GayaTagArti.turunGaris => (
        latar: Colors.transparent,
        teks: ZyColors.tagNegFg,
        garis: ZyColors.tagNegFg,
      ),
    };

/// Isi panel. Dipasang shell hanya saat terbuka.
class PanelArtiLabel extends ConsumerStatefulWidget {
  /// Membuat panel.
  const PanelArtiLabel({super.key});

  @override
  ConsumerState<PanelArtiLabel> createState() => _PanelArtiLabelState();
}

class _PanelArtiLabelState extends ConsumerState<PanelArtiLabel> {
  final _fokus = FocusScopeNode(debugLabel: 'arti label');
  final _gulir = ScrollController();
  final _kunci = <String, GlobalKey>{};

  @override
  void initState() {
    super.initState();
    ref.listenManual(
      artiLabelProvider,
      (_, terbuka) => _tampilkan(terbuka),
      fireImmediately: true,
    );
    // Fokus masuk ke panel supaya Esc sampai ke pintasan di shell.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _fokus.requestFocus();
    });
  }

  @override
  void dispose() {
    _fokus.dispose();
    _gulir.dispose();
    super.dispose();
  }

  /// Menggulir ke entri yang diminta, atau ke atas bila tanpa entri.
  void _tampilkan(ArtiLabelTerbuka? terbuka) {
    if (terbuka == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final entri = _kunci[terbuka.entri]?.currentContext;
      if (entri != null) {
        Scrollable.ensureVisible(entri);
      } else if (_gulir.hasClients) {
        _gulir.jumpTo(0);
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  /// DD47. Membuka tempat label, lalu menutup panel supaya tempatnya terlihat
  /// (USULAN).
  void _buka(TujuanArti tujuan) {
    final wadah = ProviderScope.containerOf(context, listen: false);
    final router = GoRouter.of(context);
    wadah.read(artiLabelProvider.notifier).tutup();

    void sesudah(VoidCallback kerja) {
      WidgetsBinding.instance.addPostFrameCallback((_) => kerja());
      WidgetsBinding.instance.ensureVisualUpdate();
    }

    void keDetail(TabDetail tab) {
      router.go(rutDetail);
      sesudah(() {
        wadah.read(tabDetailProvider.notifier).pilih(tab);
        sesudah(() => wadah.read(mintaTampilTabProvider.notifier).minta());
      });
    }

    void keSwing(SubTabSwing tab) {
      router.go(rutSwing);
      sesudah(() => wadah.read(mintaSubTabSwingProvider.notifier).minta(tab));
    }

    switch (tujuan) {
      case TujuanArti.teknikalDetail:
        router.go(rutDetail);
        sesudah(() => wadah.read(mintaTeknikalProvider.notifier).minta());
      case TujuanArti.brokerDetail:
        keDetail(TabDetail.broker);
      case TujuanArti.jenuhDetail:
        keDetail(TabDetail.jenuhBawah);
      case TujuanArti.analisaDetail:
        keDetail(TabDetail.analisa);
      case TujuanArti.buySellDetail:
        keDetail(TabDetail.buySell);
      case TujuanArti.calonHariIni:
        router.go(rutBuySell);
        sesudah(
          () => wadah
              .read(subTabBuySellProvider.notifier)
              .pilih(SubTabBuySell.calon),
        );
      case TujuanArti.pemindaiIhsg:
        router.go(rutIhsg);
        sesudah(() => wadah.read(mintaPemindaiProvider.notifier).minta());
      case TujuanArti.analisaSwing:
        keSwing(SubTabSwing.analisa);
      case TujuanArti.jurnalSwing:
        keSwing(SubTabSwing.jurnal);
      case TujuanArti.stochRsi:
        wadah
            .read(subTabTeknikalProvider.notifier)
            .pilih(SubTabTeknikal.stochRsi);
        router.go(rutTeknikal);
    }
  }

  @override
  Widget build(BuildContext context) {
    final terbuka = ref.watch(artiLabelProvider);
    if (terbuka == null) return const SizedBox.shrink();
    const sisi = BorderSide(color: ZyColors.beritaBatang);
    return FocusScope(
      node: _fokus,
      child: Container(
        key: const Key('dd-arti-panel'),
        width: UkuranArtiLabel.lebar,
        decoration: const BoxDecoration(
          color: ZyColors.bg1,
          border: Border(left: sisi, right: sisi, bottom: sisi),
          boxShadow: [
            BoxShadow(
              offset: Offset(-14, 18),
              blurRadius: 40,
              color: ZyColors.bayanganMenu,
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _judul(),
              _tab(terbuka.tab),
              Flexible(
                child: ScrollConfiguration(
                  // Bilahnya digambar di dalam bantalan kanan 16 px, supaya
                  // lebar teks tetap seperti kanvas dan tidak tertimpa.
                  behavior: ScrollConfiguration.of(context)
                      .copyWith(scrollbars: false),
                  child: ZyScrollBehavior.bilah(
                    _gulir,
                    SingleChildScrollView(
                      key: ValueKey(terbuka.tab),
                      controller: _gulir,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final e in entriArti[terbuka.tab]!) _entri(e),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _judul() => SizedBox(
    height: UkuranArtiLabel.tinggiJudul,
    child: Padding(
      padding: const EdgeInsets.only(left: 16, right: 11),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                judulArtiLabel,
                style: _isi.copyWith(
                  fontSize: 15,
                  height: 1.25,
                  fontWeight: FontWeight.w600,
                  color: ZyColors.text,
                ),
              ),
            ),
          ),
          ZyFocusable(
            key: const Key('dd-arti-tutup'),
            semanticLabel: 'Tutup Arti label',
            onTap: () => ref.read(artiLabelProvider.notifier).tutup(),
            builder: (context, hover, fokus) => SizedBox.square(
              dimension: 22,
              child: CustomPaint(painter: _Silang(hover)),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _tab(TabArti aktif) => Container(
    key: const Key('dd-arti-baris-tab'),
    height: UkuranArtiLabel.tinggiTab,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: ZyColors.line)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final t in TabArti.values) ...[
          if (t != TabArti.label) const SizedBox(width: 22),
          ZyFocusable(
            key: Key('dd-arti-tab-${t.name}'),
            selected: t == aktif,
            radius: 0,
            onTap: () => ref.read(artiLabelProvider.notifier).pilihTab(t),
            builder: (context, hover, fokus) => Container(
              padding: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: t == aktif ? ZyColors.accent : Colors.transparent,
                    width: 2,
                  ),
                ),
              ),
              child: Text(
                t.nama,
                style: _isi.copyWith(
                  height: 1.28,
                  fontWeight: t == aktif ? FontWeight.w600 : FontWeight.w400,
                  color: t == aktif || hover ? ZyColors.text : ZyColors.dim,
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );

  Widget _entri(EntriArti e) {
    final lihat = e.lihat;
    return Container(
      key: _kunci.putIfAbsent(e.id, GlobalKey.new),
      child: Container(
        key: Key('dd-arti-${e.id}'),
        // Tautan bertarget 20 px mengelilingi teks 16 px: jarak atas dan
        // bawahnya dikurangi 2 px supaya teksnya tetap di tempat kanvas.
        padding: EdgeInsets.fromLTRB(16, 13, 16, lihat == null ? 12 : 10),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Text(
                    e.judul,
                    style: _isi.copyWith(
                      fontSize: 13,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                      color: ZyColors.text,
                    ),
                  ),
                ),
                for (final t in e.tag) _Tag(t),
              ],
            ),
            const SizedBox(height: 7),
            _Paragraf(e.isi, _isi),
            if (e.catatan case final c?) ...[
              const SizedBox(height: 3),
              _Paragraf(c, _isi.copyWith(color: ZyColors.dim)),
            ],
            if (lihat != null) ...[
              const SizedBox(height: 4),
              ZyFocusable(
                key: Key('dd-arti-lihat-${e.id}'),
                semanticLabel: '$awalanLihatDi ${lihat.teks}',
                onTap: () => _buka(lihat.tujuan),
                builder: (context, hover, fokus) => Align(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Text(
                    '$awalanLihatDi ${lihat.teks}',
                    style: _isi.copyWith(
                      height: 1.28,
                      color: ZyColors.accent,
                      decoration: hover ? TextDecoration.underline : null,
                      decorationColor: ZyColors.accent,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Paragraf setinggi tepat jumlah baris × tinggi baris. Flutter membulatkan
/// tinggi paragraf ke atas; selisihnya menumpuk ke entri di bawahnya.
class _Paragraf extends StatelessWidget {
  const _Paragraf(this.teks, this.gaya);

  final String teks;
  final TextStyle gaya;

  @override
  Widget build(BuildContext context) {
    final skala = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, batas) {
        final pelukis = TextPainter(
          text: TextSpan(
            text: teks,
            style: DefaultTextStyle.of(context).style.merge(gaya),
          ),
          textDirection: TextDirection.ltr,
          textScaler: skala,
        )..layout(maxWidth: batas.maxWidth);
        final baris = pelukis.computeLineMetrics().length;
        pelukis.dispose();
        return SizedBox(
          width: batas.maxWidth,
          height: baris * skala.scale(gaya.fontSize!) * gaya.height!,
          child: Text(teks, style: gaya),
        );
      },
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.tag);

  final TagArti tag;

  @override
  Widget build(BuildContext context) {
    final w = _warnaTag(tag.gaya);
    return Container(
      height: 19,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: w.latar,
        borderRadius: BorderRadius.circular(2),
        border: w.garis == null ? null : Border.all(color: w.garis!),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            tag.teks,
            maxLines: 1,
            softWrap: false,
            style: _isi.copyWith(
              fontSize: 11,
              height: 1.27,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.44,
              color: w.teks,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tanda × 14×14.
class _Silang extends CustomPainter {
  const _Silang(this.hover);

  final bool hover;

  @override
  void paint(Canvas canvas, Size size) {
    final cat = Paint()
      ..color = hover ? ZyColors.text : ZyColors.textBright
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final r = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: 12,
      height: 12,
    );
    canvas
      ..drawLine(r.topLeft, r.bottomRight, cat)
      ..drawLine(r.topRight, r.bottomLeft, cat);
  }

  @override
  bool shouldRepaint(_Silang lama) => lama.hover != hover;
}
