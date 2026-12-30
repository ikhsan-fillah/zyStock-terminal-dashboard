/// G10. Donat hasil di Jurnal HP (DN1 sampai DN5). Hitungannya di
/// `lib/core/seluler/donat_jurnal.dart`.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:motor/motor.dart';

import '../../core/seluler/donat_jurnal.dart';
import '../../core/swing/jurnal/ringkasan_jurnal.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/gerak_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'gerak_getar.dart';
import 'komponen_ihsg.dart';

/// Warna irisan (DN2).
const _warna = {
  IrisDonat.tpKena: WarnaSeluler.naik,
  IrisDonat.slKena: WarnaSeluler.turun,
  IrisDonat.batal: WarnaSeluler.kunyit,
  IrisDonat.terlewat: WarnaSeluler.lavender,
  IrisDonat.kedaluwarsa: WarnaSeluler.teks3,
  IrisDonat.ambigu: WarnaSeluler.petaTeksDatar,
};

/// Lebar kanvas acuan; jari-jari DN3 dihitung terhadap ini.
const double _kanvas = 260;

/// Bagian "Hasil N analisa": donat, angka tengah, dan legenda.
class DonatJurnalHp extends ConsumerStatefulWidget {
  /// Membuat bagian.
  const DonatJurnalHp(this.ringkasan, {super.key});

  /// Ringkasan menurut saringan Jurnal yang aktif (DN1).
  final RingkasanJurnal ringkasan;

  @override
  ConsumerState<DonatJurnalHp> createState() => _DonatState();
}

class _DonatState extends ConsumerState<DonatJurnalHp>
    with TickerProviderStateMixin {
  late List<Irisan> _iris;
  int? _pilihan;
  late final List<SingleMotionController> _keluar;
  late final SingleMotionController _angka;
  bool _penuh = true;

  int _jumlah(int? i) => i == null ? 0 : _iris[i].jumlah;

  @override
  void initState() {
    super.initState();
    _iris = irisanDonat(widget.ringkasan);
    _pilihan = pilihanSah(_iris, null);
    // Pembukaan pertama: irisan sudah keluar, tanpa getar (DN4).
    _keluar = [
      for (var i = 0; i < IrisDonat.values.length; i++)
        SingleMotionController(
          motion: PegasSeluler.lentur,
          vsync: this,
          initialValue: i == _pilihan ? 1 : 0,
        ),
    ];
    _angka = SingleMotionController(
      motion: PegasSeluler.angka,
      vsync: this,
      initialValue: _jumlah(_pilihan).toDouble(),
    );
  }

  @override
  void didUpdateWidget(DonatJurnalHp lama) {
    super.didUpdateWidget(lama);
    _iris = irisanDonat(widget.ringkasan);
    _pasangPilihan(pilihanSah(_iris, _pilihan));
  }

  @override
  void dispose() {
    for (final c in _keluar) {
      c.dispose();
    }
    _angka.dispose();
    super.dispose();
  }

  void _pasangPilihan(int? i) {
    _pilihan = i;
    for (final (k, c) in _keluar.indexed) {
      final tujuan = k == i ? 1.0 : 0.0;
      if (_penuh) {
        c.animateTo(tujuan);
      } else {
        c.value = tujuan;
      }
    }
    final jumlah = _jumlah(i).toDouble();
    if (_penuh) {
      _angka.animateTo(jumlah);
    } else {
      _angka.value = jumlah;
    }
  }

  /// DN4: getar hanya saat irisan berganti; irisan nol tidak bisa dipilih.
  void _pilih(int? i) {
    if (i == null || i == _pilihan || _iris[i].jumlah == 0) return;
    setState(() => _pasangPilihan(i));
    ref.read(getarProvider)(JenisGetar.pilih);
  }

  @override
  Widget build(BuildContext context) {
    _penuh = gerakPenuh(context, ref);
    if (widget.ringkasan.total == 0) return const SizedBox.shrink();
    // DN5.
    if (_iris.isEmpty) {
      return const KartuKeadaan('Belum ada analisa selesai.');
    }
    final selesai = _iris.fold(0, (a, s) => a + s.jumlah);
    final terpilih = _iris[_pilihan!];
    final ucapan = [
      for (final s in _iris)
        if (s.jumlah > 0) '${s.jenis.nama} ${s.jumlah}',
    ].join(', ');

    return BagianIhsg(
      judul: 'Hasil $selesai analisa',
      keterangan: 'ketuk atau geser jari',
      child: KartuSeluler(
        child: Column(
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 290),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: LayoutBuilder(
                    builder: (context, batas) => _donat(
                      batas.maxWidth,
                      terpilih,
                      'Donat hasil $selesai analisa selesai: $ucapan.',
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            _legenda(),
          ],
        ),
      ),
    );
  }

  Widget _donat(double lebar, Irisan terpilih, String ucapan) {
    final skala = lebar / _kanvas;
    void sentuh(Offset p) {
      final d = p - Offset(lebar / 2, lebar / 2);
      if (d.distance > lebar / 2) return;
      _pilih(irisDiSudut(_iris, d.dx, d.dy, lebar));
    }

    return Semantics(
      container: true,
      image: true,
      label: ucapan,
      // Pilihan dibacakan lewat tombol legenda.
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('donat'),
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) => sentuh(d.localPosition),
        // Hanya geser mendatar yang direbut, supaya geser tegak tetap
        // menggulir; sesudah direbut jari bebas memutar.
        onHorizontalDragStart: (d) => sentuh(d.localPosition),
        onHorizontalDragUpdate: (d) => sentuh(d.localPosition),
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: Listenable.merge(_keluar),
                builder: (context, _) => CustomPaint(
                  painter: PelukisDonat(_iris, [
                    for (final c in _keluar) c.value,
                  ]),
                ),
              ),
            ),
            Center(
              child: SizedBox(
                width: 130 * skala,
                height: 110 * skala,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedBuilder(
                        animation: _angka,
                        builder: (context, _) => Text(
                          '${_angka.value.round()}',
                          style: HurufSeluler.judul(60),
                        ),
                      ),
                      Text(
                        '${terpilih.jenis.nama}, ${terpilih.persen}%',
                        style: HurufSeluler.isi(
                          14,
                          berat: FontWeight.w600,
                          warna: WarnaSeluler.teks2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legenda() => LayoutBuilder(
    builder: (context, batas) {
      final kolom = teksBesar(context) ? 1 : 2;
      final lebar = (batas.maxWidth - 12 * (kolom - 1)) / kolom;
      return Wrap(
        spacing: 12,
        runSpacing: 4,
        children: [
          for (final (i, s) in _iris.indexed)
            SizedBox(width: lebar, child: _butir(i, s)),
        ],
      );
    },
  );

  Widget _butir(int i, Irisan s) {
    final dipilih = i == _pilihan;
    final gaya = HurufSeluler.isi(
      14,
      berat: FontWeight.w600,
      warna: dipilih ? WarnaSeluler.teks : WarnaSeluler.teks2,
    );
    return Semantics(
      container: true,
      button: true,
      selected: dipilih,
      label: '${s.jenis.nama}, ${s.jumlah}',
      excludeSemantics: true,
      onTap: () => _pilih(i),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _pilih(i),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: BentukSeluler.sentuhMinimum,
          ),
          child: Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: _warna[s.jenis],
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(s.jenis.nama, style: gaya)),
              Text('${s.jumlah}', style: gaya),
            ],
          ),
        ),
      ),
    );
  }
}

/// DN3: cincin 112/72, celah 0,025 rad, irisan terpilih keluar 11.
class PelukisDonat extends CustomPainter {
  /// Membuat pelukis. [keluar] 0 sampai 1 per irisan.
  const PelukisDonat(this.iris, this.keluar);

  /// Irisan.
  final List<Irisan> iris;

  /// Seberapa jauh tiap irisan sudah keluar.
  final List<double> keluar;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.width / _kanvas);
    const luar = Rect.fromLTRB(-112, -112, 112, 112);
    const dalam = Rect.fromLTRB(-72, -72, 72, 72);
    for (final (i, s) in iris.indexed) {
      if (s.jumlah == 0) continue;
      final x = keluar[i];
      final cat = Paint()
        ..color = _warna[s.jenis]!.withValues(
          alpha: 0.62 + 0.38 * x.clamp(0, 1),
        );
      if (s.sampai - s.dari > 359.9) {
        canvas.drawPath(
          Path()
            ..fillType = PathFillType.evenOdd
            ..addOval(luar)
            ..addOval(dalam),
          cat,
        );
        continue;
      }
      final a = s.dari * math.pi / 180 + 0.0125;
      final sapu = math.max(0.0, (s.sampai - s.dari) * math.pi / 180 - 0.025);
      final tengah = a + sapu / 2;
      canvas.save();
      canvas.translate(math.cos(tengah) * 11 * x, math.sin(tengah) * 11 * x);
      canvas.drawPath(
        Path()
          ..arcTo(luar, a, sapu, true)
          ..arcTo(dalam, a + sapu, -sapu, false)
          ..close(),
        cat,
      );
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(PelukisDonat lama) => true;
}
