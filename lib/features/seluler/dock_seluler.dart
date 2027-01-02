/// Dock mengambang tiga tab (DK1, DK2). Pindah tab hanya lewat dock, tidak
/// dengan geser (R18).
library;

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:motor/motor.dart';

import '../../core/seluler/lencana_tab.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/gerak_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'gulir_tab.dart' show tabAnalisa;

/// Satu tab di dock, berurutan sesuai cabang router.
const List<({String nama, JenisIkon ikon})> tabSeluler = [
  (nama: 'IHSG', ikon: JenisIkon.tabIhsg),
  (nama: 'Detail', ikon: JenisIkon.tabDetail),
  (nama: 'Analisa', ikon: JenisIkon.tabAnalisa),
];

/// Kunci badan dock (bagian berkaca).
const Key kunciBadanDock = Key('badan-dock');

/// Kunci pil lavender.
const Key kunciPilDock = Key('pil-dock');

/// Kunci badge perlu keputusan.
const Key kunciLencanaDock = Key('lencana-dock');

// DK1.
const double _sudut = 36,
    _jarakIsi = 7,
    _sudutPil = 29,
    _ikon = 22,
    _sela = 3,
    _ruangLabel = 8;

/// Sisi tombol kanan (DK2).
const double sisiTombolDock = 72;

/// Dock. Bila label tidak muat (teks sistem besar), hanya ikon yang tampil;
/// namanya tetap dibacakan pembaca layar.
class DockSeluler extends StatefulWidget {
  /// Membuat dock.
  const DockSeluler({
    required this.aktif,
    required this.onPilih,
    this.perluKeputusanAnalisa,
    this.gerak = true,
    this.tombolKanan,
    this.kunciAnalisa,
    this.pantulAnalisa = 0,
    super.key,
  });

  /// Indeks tab aktif.
  final int aktif;

  /// Dipanggil saat sebuah tab diketuk.
  final ValueChanged<int> onPilih;

  /// Banyak analisa yang perlu keputusan, untuk badge di tab Analisa. Null
  /// bila belum terbaca; 0 dan null sama-sama tanpa badge.
  final int? perluKeputusanAnalisa;

  /// Sakelar "Gerak penuh"; pengaturan sistem diperiksa di sini juga (GD6).
  final bool gerak;

  /// Tombol bulat di kanan dock (tombol Tanya, tahap C3). Null berarti dock
  /// selebar layar (DK4).
  final Widget? tombolKanan;

  /// Kunci tombol tab Analisa, sasaran keping terbang (TG2).
  final Key? kunciAnalisa;

  /// Bertambah tiap keping tiba: tab Analisa memantul (TG3).
  final int pantulAnalisa;

  @override
  State<DockSeluler> createState() => _DockState();
}

class _DockState extends State<DockSeluler>
    with SingleTickerProviderStateMixin {
  /// Posisi pil dalam satuan tab (0 sampai 2).
  late final AnimationController _pil = AnimationController.unbounded(
    vsync: this,
    value: widget.aktif.toDouble(),
  );

  @override
  void didUpdateWidget(DockSeluler lama) {
    super.didUpdateWidget(lama);
    if (lama.aktif == widget.aktif) return;
    final tujuan = widget.aktif.toDouble();
    if (widget.gerak && !MediaQuery.disableAnimationsOf(context)) {
      // GD2: dari posisi dan kecepatan saat ini, jadi boleh dipotong.
      _pil.animateWith(
        PegasSeluler.kembali.createSimulation(
          start: _pil.value,
          end: tujuan,
          velocity: _pil.velocity,
        ),
      );
    } else {
      _pil.value = tujuan;
    }
  }

  @override
  void dispose() {
    _pil.dispose();
    super.dispose();
  }

  static TextStyle _gaya(Color warna) =>
      HurufSeluler.isi(13, berat: FontWeight.w700, warna: warna, tinggi: 1);

  /// Apakah ketiga label muat di bawah ikon pada item [lebar] x [tinggi].
  bool _labelMuat(BuildContext context, double lebar, double tinggi) {
    final skala = MediaQuery.textScalerOf(context);
    final arah = Directionality.of(context);
    for (final t in tabSeluler) {
      final pelukis = TextPainter(
        text: TextSpan(text: t.nama, style: _gaya(WarnaSeluler.teks)),
        textScaler: skala,
        textDirection: arah,
        maxLines: 1,
      )..layout();
      // Ujung pil membulat, jadi label perlu ruang di kiri dan kanan.
      final muat =
          pelukis.width + 2 * _ruangLabel <= lebar &&
          _ikon + _sela + pelukis.height <= tinggi;
      pelukis.dispose();
      if (!muat) return false;
    }
    return true;
  }

  Widget _isi(BuildContext context) => LayoutBuilder(
    builder: (context, batas) {
      final lebar = batas.maxWidth / tabSeluler.length;
      final pakaiLabel = _labelMuat(context, lebar, batas.maxHeight);
      return Stack(
        children: [
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: lebar,
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _pil,
                builder: (context, child) => Transform.translate(
                  offset: Offset(_pil.value * lebar, 0),
                  child: child,
                ),
                child: const DecoratedBox(
                  key: kunciPilDock,
                  decoration: BoxDecoration(
                    color: WarnaSeluler.lavender,
                    borderRadius: BorderRadius.all(Radius.circular(_sudutPil)),
                  ),
                ),
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < tabSeluler.length; i++)
                Expanded(
                  key: i == tabAnalisa ? widget.kunciAnalisa : null,
                  child: _Memantul(
                    hitung: i == tabAnalisa ? widget.pantulAnalisa : 0,
                    child: _Tombol(
                      nama: tabSeluler[i].nama,
                      ikon: tabSeluler[i].ikon,
                      aktif: i == widget.aktif,
                      pakaiLabel: pakaiLabel,
                      lencana: i == tabAnalisa
                          ? widget.perluKeputusanAnalisa
                          : null,
                      onTekan: () => widget.onPilih(i),
                    ),
                  ),
                ),
            ],
          ),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    const bentuk = BorderRadius.all(Radius.circular(_sudut));
    final badan = DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: bentuk,
        boxShadow: [
          BoxShadow(
            color: WarnaSeluler.bayanganKaca,
            blurRadius: 30,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: bentuk,
        // TT3: kaca hanya sebesar dock.
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Material(
            key: kunciBadanDock,
            color: WarnaSeluler.kaca,
            shape: const RoundedRectangleBorder(
              borderRadius: bentuk,
              side: BorderSide(color: WarnaSeluler.tepiKaca),
            ),
            child: SizedBox(
              height: BentukSeluler.tinggiDock,
              child: Padding(
                padding: const EdgeInsets.all(_jarakIsi),
                child: _isi(context),
              ),
            ),
          ),
        ),
      ),
    );
    final kanan = widget.tombolKanan;
    if (kanan == null) return badan;
    return Row(
      children: [
        Expanded(child: badan),
        const SizedBox(width: 8),
        SizedBox.square(dimension: sisiTombolDock, child: kanan),
      ],
    );
  }
}

/// Membesar sebentar tiap [hitung] bertambah (TG3).
class _Memantul extends StatefulWidget {
  const _Memantul({required this.hitung, required this.child});

  final int hitung;
  final Widget child;

  @override
  State<_Memantul> createState() => _MemantulState();
}

class _MemantulState extends State<_Memantul>
    with SingleTickerProviderStateMixin {
  late final SingleMotionController _skala = SingleMotionController(
    motion: PegasSeluler.pantulTab,
    vsync: this,
    initialValue: 1,
  );

  @override
  void didUpdateWidget(_Memantul lama) {
    super.didUpdateWidget(lama);
    if (widget.hitung > lama.hitung) {
      _skala.animateTo(1, withVelocity: PegasSeluler.kecepatanAwalPantulTab);
    }
  }

  @override
  void dispose() {
    _skala.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _skala,
    child: widget.child,
    builder: (context, child) =>
        Transform.scale(scale: _skala.value, child: child),
  );
}

class _Tombol extends StatelessWidget {
  const _Tombol({
    required this.nama,
    required this.ikon,
    required this.aktif,
    required this.pakaiLabel,
    required this.onTekan,
    this.lencana,
  });

  final String nama;
  final JenisIkon ikon;
  final bool aktif;
  final bool pakaiLabel;
  final VoidCallback onTekan;
  final int? lencana;

  @override
  Widget build(BuildContext context) {
    final warna = aktif ? WarnaSeluler.dasar : WarnaSeluler.teks2;
    final teks = teksLencana(lencana);
    return Semantics(
      container: true,
      button: true,
      selected: aktif,
      label: labelTab(nama, lencana),
      excludeSemantics: true,
      onTap: onTekan,
      child: InkWell(
        borderRadius: BorderRadius.circular(_sudutPil),
        onTap: onTekan,
        child: LayoutBuilder(
          builder: (context, batas) => Stack(
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IkonSeluler(ikon, ukuran: _ikon, warna: warna),
                    if (pakaiLabel) ...[
                      const SizedBox(height: _sela),
                      Text(nama, style: _DockState._gaya(warna), maxLines: 1),
                    ],
                  ],
                ),
              ),
              // Badge di kanan atas ikon. Teksnya tidak ikut skala sistem;
              // jumlahnya dibacakan lewat label tab.
              if (teks != null)
                Positioned(
                  top: 0,
                  left: batas.maxWidth / 2 + 8,
                  child: Container(
                    key: kunciLencanaDock,
                    constraints: const BoxConstraints(
                      minWidth: 20,
                      minHeight: 20,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: WarnaSeluler.kunyit,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      teks,
                      textScaler: TextScaler.noScaling,
                      style: HurufSeluler.isi(
                        12,
                        berat: FontWeight.w700,
                        warna: WarnaSeluler.dasar,
                        tinggi: 1.1,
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
}
