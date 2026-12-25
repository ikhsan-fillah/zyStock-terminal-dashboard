/// Penjelasan istilah (UX4b): ikon info di samping label teknis dan lembar
/// bawah berisi penjelasannya. Istilah yang diketuk terbuka di atas; istilah
/// lain bisa dibuka dan ditutup di bawahnya. Teks statis dari `istilah.dart`.
library;

import 'package:flutter/material.dart';

import '../../core/pemindai/jenuh_bawah.dart';
import '../../core/seluler/istilah.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/penanda_jenuh_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';

/// Membuka lembar penjelasan dengan [istilah] di atas.
Future<void> tampilkanIstilah(BuildContext context, Istilah istilah) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: WarnaSeluler.permukaan,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(BentukSeluler.radiusHero),
        ),
      ),
      builder: (_) => LembarIstilah(awal: istilah),
    );

/// Ikon info untuk satu [istilah]; target sentuh 48 dp. Menuliskan arti di
/// pembaca layar: "Penjelasan" lalu judul istilah.
class TombolInfoIstilah extends StatelessWidget {
  /// Membuat tombol.
  const TombolInfoIstilah(
    this.istilah, {
    this.warna = WarnaSeluler.teks3,
    this.ikon = JenisIkon.info,
    super.key,
  });

  /// Ikon tombol; "?" untuk HJ14.
  final JenisIkon ikon;

  /// Istilah yang dijelaskan.
  final Istilah istilah;

  /// Warna ikon.
  final Color warna;

  @override
  Widget build(BuildContext context) {
    void buka() => tampilkanIstilah(context, istilah);
    return Semantics(
      container: true,
      button: true,
      label: 'Penjelasan ${istilah.judul}',
      excludeSemantics: true,
      onTap: buka,
      child: SizedBox.square(
        dimension: BentukSeluler.sentuhMinimum,
        child: InkResponse(
          onTap: buka,
          radius: 24,
          child: Center(
            child: IkonSeluler(ikon, ukuran: 20, warna: warna),
          ),
        ),
      ),
    );
  }
}

/// Menempelkan ikon info di pojok kanan atas [child]. Dipakai pada kartu yang
/// semantiknya sudah digabung: tombolnya tetap terbaca sendiri karena berada di
/// luar [child].
class DenganInfoIstilah extends StatelessWidget {
  /// Membuat pembungkus.
  const DenganInfoIstilah({
    required this.istilah,
    required this.child,
    super.key,
  });

  /// Istilah yang dijelaskan.
  final Istilah istilah;

  /// Kartu yang dibungkus.
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    children: [
      child,
      Positioned(top: 0, right: 0, child: TombolInfoIstilah(istilah)),
    ],
  );
}

/// Baris pil kecil: nama istilah dan ikon info, tiap pil membuka lembar. Untuk
/// bagian yang memakai istilah tetapi tidak punya satu label tunggal.
class BarisIstilah extends StatelessWidget {
  /// Membuat baris.
  const BarisIstilah(this.istilah, {super.key});

  /// Istilah yang ditampilkan.
  final List<Istilah> istilah;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 4,
    children: [
      for (final i in istilah)
        Semantics(
          button: true,
          label: 'Penjelasan ${i.judul}',
          excludeSemantics: true,
          onTap: () => tampilkanIstilah(context, i),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: BentukSeluler.sentuhMinimum,
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: () => tampilkanIstilah(context, i),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        i.judul,
                        style: HurufSeluler.isi(
                          13,
                          berat: FontWeight.w700,
                          warna: WarnaSeluler.teks2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const IkonSeluler(
                      JenisIkon.info,
                      ukuran: 18,
                      warna: WarnaSeluler.teks3,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

/// Isi lembar penjelasan.
class LembarIstilah extends StatefulWidget {
  /// Membuat lembar. [awal] tampil di atas.
  const LembarIstilah({required this.awal, super.key});

  /// Istilah yang tampil di atas.
  final Istilah awal;

  @override
  State<LembarIstilah> createState() => _LembarIstilahState();
}

class _LembarIstilahState extends State<LembarIstilah> {
  late final Istilah _atas = widget.awal;
  final Set<Istilah> _terbuka = {};

  @override
  Widget build(BuildContext context) {
    final lain = [
      for (final i in Istilah.values)
        if (i != _atas) i,
    ];
    final tinggiMaks = MediaQuery.sizeOf(context).height * 0.9;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: tinggiMaks),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          BentukSeluler.tepi,
          12,
          BentukSeluler.tepi,
          28,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: WarnaSeluler.permukaan3,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _Atas(_atas),
            const SizedBox(height: 20),
            Semantics(
              header: true,
              child: Text(
                'Istilah lain',
                style: HurufSeluler.judul(20, berat: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 12),
            Material(
              color: WarnaSeluler.dasar,
              borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var n = 0; n < lain.length; n++) ...[
                    if (n > 0)
                      const Divider(height: 1, color: WarnaSeluler.garis),
                    _BarisLain(
                      lain[n],
                      terbuka: _terbuka.contains(lain[n]),
                      onTekan: () => setState(() {
                        if (!_terbuka.remove(lain[n])) _terbuka.add(lain[n]);
                      }),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bagian atas: istilah yang dipilih, lengkap dengan penjelasan.
class _Atas extends StatelessWidget {
  const _Atas(this.istilah);

  final Istilah istilah;

  @override
  Widget build(BuildContext context) {
    final zona = istilah.zona;
    final catatan = istilah.catatan;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  istilah.judul,
                  style: HurufSeluler.judul(24, berat: FontWeight.w700),
                ),
              ),
            ),
            Semantics(
              button: true,
              label: 'Tutup',
              excludeSemantics: true,
              onTap: () => Navigator.of(context).maybePop(),
              child: SizedBox.square(
                dimension: BentukSeluler.sentuhMinimum,
                child: Material(
                  color: WarnaSeluler.permukaan2,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: const Center(
                      child: IkonSeluler(
                        JenisIkon.silang,
                        ukuran: 22,
                        warna: WarnaSeluler.teks,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(istilah.penjelasan, style: HurufSeluler.isi(16)),
        if (istilah.kondisiJenuh.isNotEmpty) ...[
          const SizedBox(height: 14),
          _ArtiKondisi(istilah.kondisiJenuh),
        ],
        if (istilah.kotak case final k?) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: WarnaSeluler.permukaan2,
              borderRadius: BorderRadius.circular(BentukSeluler.radiusDalam),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  k.judul,
                  style: HurufSeluler.isi(15, berat: FontWeight.w800),
                ),
                Text(
                  k.isi,
                  style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
                ),
              ],
            ),
          ),
        ],
        if (istilah.peringatan case final teks?) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: WarnaSeluler.lavender,
              borderRadius: BorderRadius.circular(BentukSeluler.radiusDalam),
            ),
            child: Text(
              teks,
              style: HurufSeluler.isi(
                15,
                berat: FontWeight.w800,
                warna: WarnaSeluler.dasar,
              ),
            ),
          ),
        ],
        if (zona.isNotEmpty) ...[
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var n = 0; n < zona.length; n++) ...[
                if (n > 0) const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: WarnaSeluler.permukaan2,
                      borderRadius: BorderRadius.circular(
                        BentukSeluler.radiusDalam,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(zona[n].nilai, style: HurufSeluler.judul(18)),
                        Text(
                          zona[n].kata,
                          style: HurufSeluler.isi(
                            13,
                            berat: FontWeight.w600,
                            warna: WarnaSeluler.teks2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
        if (catatan != null) ...[
          const SizedBox(height: 12),
          Text(catatan, style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3)),
        ],
      ],
    );
  }
}

/// HJ14. Ikon, kata, dan arti tiap kondisi.
class _ArtiKondisi extends StatelessWidget {
  const _ArtiKondisi(this.isi);

  final List<({KondisiJenuh kondisi, String arti})> isi;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: WarnaSeluler.dasar,
      borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
    ),
    child: Column(
      children: [
        for (final (n, e) in isi.indexed) ...[
          if (n > 0) const Divider(height: 1, color: WarnaSeluler.garis),
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IkonJenuh(e.kondisi, ukuran: 28),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e.kondisi.kata,
                          style: HurufSeluler.isi(
                            16,
                            berat: FontWeight.w800,
                            warna: e.kondisi.warnaHp,
                          ),
                        ),
                        Text(
                          e.arti,
                          style: HurufSeluler.isi(
                            15,
                            warna: WarnaSeluler.teks2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

/// Satu istilah lain: judul yang bisa dibuka dan ditutup.
class _BarisLain extends StatelessWidget {
  const _BarisLain(
    this.istilah, {
    required this.terbuka,
    required this.onTekan,
  });

  final Istilah istilah;
  final bool terbuka;
  final VoidCallback onTekan;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        button: true,
        expanded: terbuka,
        label: istilah.judul,
        excludeSemantics: true,
        onTap: onTekan,
        child: InkWell(
          onTap: onTekan,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      istilah.judul,
                      style: HurufSeluler.isi(16, berat: FontWeight.w700),
                    ),
                  ),
                  // Panah kiri diputar: bawah saat tertutup, atas saat terbuka.
                  RotatedBox(
                    quarterTurns: terbuka ? 1 : 3,
                    child: const IkonSeluler(
                      JenisIkon.kembali,
                      ukuran: 18,
                      warna: WarnaSeluler.teks3,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      if (terbuka)
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
          child: Text(
            [
              istilah.penjelasan,
              for (final e in istilah.kondisiJenuh)
                '${e.kondisi.kata}: ${e.arti}',
              if (istilah.kotak case final k?) '${k.judul}: ${k.isi}',
              ?istilah.peringatan,
              ?istilah.catatan,
            ].join(' '),
            style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
          ),
        ),
    ],
  );
}
