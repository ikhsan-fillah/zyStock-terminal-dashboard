/// Dock pil mengambang tiga tab. Pindah tab hanya lewat dock, tidak dengan
/// geser (R18).
library;

import 'package:flutter/material.dart';

import '../../core/seluler/lencana_tab.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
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

/// Dock. Bila label tidak muat (teks sistem besar), hanya ikon yang tampil
/// seperti di artboard 17; namanya tetap dibacakan pembaca layar.
class DockSeluler extends StatelessWidget {
  /// Membuat dock.
  const DockSeluler({
    required this.aktif,
    required this.onPilih,
    this.perluKeputusanAnalisa,
    super.key,
  });

  /// Indeks tab aktif.
  final int aktif;

  /// Dipanggil saat sebuah tab diketuk.
  final ValueChanged<int> onPilih;

  /// Banyak analisa yang perlu keputusan, untuk badge di tab Analisa. Null
  /// bila belum terbaca; 0 dan null sama-sama tanpa badge.
  final int? perluKeputusanAnalisa;

  static const double _isi = 8;
  static const double _sela = 6;
  static const double _ikon = 22;

  static TextStyle _gaya(Color warna) =>
      HurufSeluler.isi(14, berat: FontWeight.w700, warna: warna, tinggi: 1.2);

  /// Apakah ketiga label muat berdampingan dengan ikon pada lebar [lebarItem].
  bool _labelMuat(BuildContext context, double lebarItem) {
    final skala = MediaQuery.textScalerOf(context);
    final arah = Directionality.of(context);
    for (final t in tabSeluler) {
      final pelukis = TextPainter(
        text: TextSpan(text: t.nama, style: _gaya(WarnaSeluler.teks)),
        textScaler: skala,
        textDirection: arah,
        maxLines: 1,
      )..layout();
      final butuh = _ikon + 8 + pelukis.width + 4;
      pelukis.dispose();
      if (butuh > lebarItem) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: BentukSeluler.tinggiDock),
    padding: const EdgeInsets.all(_isi),
    decoration: const BoxDecoration(
      color: WarnaSeluler.dock,
      borderRadius: BorderRadius.all(Radius.circular(36)),
      boxShadow: [
        BoxShadow(
          color: WarnaSeluler.bayanganDock,
          blurRadius: 40,
          offset: Offset(0, 18),
        ),
      ],
    ),
    child: LayoutBuilder(
      builder: (context, batas) {
        final lebarItem =
            (batas.maxWidth - _sela * (tabSeluler.length - 1)) /
            tabSeluler.length;
        final pakaiLabel = _labelMuat(context, lebarItem);
        return Row(
          children: [
            for (var i = 0; i < tabSeluler.length; i++) ...[
              if (i > 0) const SizedBox(width: _sela),
              Expanded(
                child: _Tombol(
                  nama: tabSeluler[i].nama,
                  ikon: tabSeluler[i].ikon,
                  aktif: i == aktif,
                  pakaiLabel: pakaiLabel,
                  lencana: i == tabAnalisa ? perluKeputusanAnalisa : null,
                  onTekan: () => onPilih(i),
                ),
              ),
            ],
          ],
        );
      },
    ),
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
    return Semantics(
      container: true,
      button: true,
      selected: aktif,
      label: labelTab(nama, lencana),
      excludeSemantics: true,
      onTap: onTekan,
      child: Material(
        color: aktif ? WarnaSeluler.lavender : Colors.transparent,
        borderRadius: BorderRadius.circular(28),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTekan,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _IkonBerlencana(
                  ikon: ikon,
                  warna: warna,
                  teks: teksLencana(lencana),
                ),
                if (pakaiLabel) ...[
                  const SizedBox(width: 8),
                  Text(nama, style: DockSeluler._gaya(warna)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Ikon tab dengan badge kunyit di pojok kanan atas. Teks badge tidak ikut
/// skala teks sistem (ruangnya kecil); jumlahnya dibacakan lewat label tab.
class _IkonBerlencana extends StatelessWidget {
  const _IkonBerlencana({
    required this.ikon,
    required this.warna,
    required this.teks,
  });

  final JenisIkon ikon;
  final Color warna;
  final String? teks;

  @override
  Widget build(BuildContext context) {
    final gambar = IkonSeluler(ikon, warna: warna);
    if (teks == null) return gambar;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        gambar,
        Positioned(
          top: -7,
          right: -11,
          child: Container(
            constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: WarnaSeluler.kunyit,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: WarnaSeluler.dasar, width: 2),
            ),
            child: Text(
              teks!,
              textScaler: TextScaler.noScaling,
              style: HurufSeluler.isi(
                11,
                berat: FontWeight.w800,
                warna: WarnaSeluler.dasar,
                tinggi: 1.1,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
