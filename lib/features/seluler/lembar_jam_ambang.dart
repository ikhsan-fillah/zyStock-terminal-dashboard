/// G11. Dua lembar Pengaturan: roda jam ringkasan (JR1, JR4, JR5) dan
/// penggeser ambang mendekati level (JR7, JR9).
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:motor/motor.dart';

import '../../core/format/format_angka.dart';
import '../../core/seluler/ambang_mendekati.dart';
import '../../core/seluler/gerak.dart';
import '../../core/seluler/jadwal_ringkasan.dart';
import '../../core/swing/status_sentuh.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/gerak_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'data_analisa_hp.dart';
import 'data_detail.dart' show dataDetailProvider;
import 'gerak_getar.dart';
import 'keadaan_notifikasi.dart';
import 'lembar_seluler.dart';

/// Membuka lembar "Jam ringkasan malam".
Future<void> bukaLembarJam(BuildContext context) =>
    bukaLembarSeluler<void>(context, builder: (_) => const _LembarJam());

/// Membuka lembar "Mendekati level".
Future<void> bukaLembarAmbang(BuildContext context) =>
    bukaLembarSeluler<void>(context, builder: (_) => const _LembarAmbang());

/// Kepala, isi, dan tombol Simpan.
class _Kerangka extends StatelessWidget {
  const _Kerangka({
    required this.judul,
    required this.isi,
    required this.onSimpan,
  });

  final String judul;
  final List<Widget> isi;
  final VoidCallback onSimpan;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(judul, style: HurufSeluler.judul(26)),
              ),
            ),
            const SizedBox(width: 12),
            const TombolTutupLembar(),
          ],
        ),
        const SizedBox(height: 18),
        ...isi,
        const SizedBox(height: 18),
        TombolPil(
          label: 'Simpan',
          lebarPenuh: true,
          tinggi: 56,
          onTekan: onSimpan,
        ),
      ],
    ),
  );
}

class _LembarJam extends ConsumerStatefulWidget {
  const _LembarJam();

  @override
  ConsumerState<_LembarJam> createState() => _LembarJamState();
}

class _LembarJamState extends ConsumerState<_LembarJam> {
  /// Baru tersimpan saat Simpan ditekan (JR5).
  late int _menit = ref.read(notifikasiProvider).jamRingkasan;

  @override
  Widget build(BuildContext context) => _Kerangka(
    judul: 'Jam ringkasan malam',
    isi: [
      RodaJam(menit: _menit, onUbah: (m) => setState(() => _menit = m)),
      const SizedBox(height: 14),
      Text(
        'Paling awal ${teksJam(menitMulaiPeriksa)} WIB, karena status swing '
        'baru dihitung 21.30. Kalau data belum siap, ditunggu sampai '
        '${teksJam(menitBatas(_menit))} WIB.',
        style: HurufSeluler.isi(13, warna: WarnaSeluler.teks2),
      ),
    ],
    onSimpan: () async {
      final navigator = Navigator.of(context);
      await ref.read(notifikasiProvider.notifier).aturJam(_menit);
      navigator.pop();
    },
  );
}

/// Butir roda, termasuk tiga yang redup sebelum 21.45.
final List<int> _butirRoda = [
  for (var m = 21 * 60; m <= pilihanJamRingkasan.last; m += 15) m,
];

/// Butir pertama yang bisa dipilih.
final int _awal = _butirRoda.indexOf(menitMulaiPeriksa);

const double _tinggiRoda = 180, _tinggiButir = 48;

/// Roda jam (JR4): berhenti di butir terdekat menurut posisi dan kecepatan,
/// tidak bisa sebelum 21.45.
class RodaJam extends ConsumerStatefulWidget {
  /// Membuat roda.
  const RodaJam({required this.menit, required this.onUbah, super.key});

  /// Jam terpilih, menit sejak tengah malam.
  final int menit;

  /// Dipanggil saat butir berganti.
  final ValueChanged<int> onUbah;

  @override
  ConsumerState<RodaJam> createState() => _RodaState();
}

class _RodaState extends ConsumerState<RodaJam>
    with SingleTickerProviderStateMixin {
  late final SingleMotionController _posisi;
  late int _pilih = _butirRoda.indexOf(widget.menit);
  double _mulai = 0, _geser = 0;
  bool _penuh = true;

  int get _akhir => _butirRoda.length - 1;

  @override
  void initState() {
    super.initState();
    _posisi = SingleMotionController(
      motion: PegasSeluler.lembar,
      vsync: this,
      initialValue: _pilih.toDouble(),
    );
  }

  @override
  void dispose() {
    _posisi.dispose();
    super.dispose();
  }

  /// Satu getar tiap butir berganti, dari masukan (bukan per frame).
  void _tetapkan(int n) {
    if (n == _pilih) return;
    _pilih = n;
    ref.read(getarProvider)(JenisGetar.pilih);
    widget.onUbah(_butirRoda[n]);
  }

  void _ke(int n, [double? kecepatan]) {
    _tetapkan(n);
    if (_penuh) {
      _posisi.animateTo(n.toDouble(), withVelocity: kecepatan);
    } else {
      _posisi.value = n.toDouble();
    }
  }

  void _seret(double dy) {
    _geser += dy;
    var x = _mulai - _geser / _tinggiButir;
    if (x < _awal) {
      x = _awal + karet((x - _awal) * _tinggiButir, 60) / _tinggiButir;
    } else if (x > _akhir) {
      x = _akhir + karet((x - _akhir) * _tinggiButir, 60) / _tinggiButir;
    }
    _posisi.value = x;
    _tetapkan(x.round().clamp(_awal, _akhir));
  }

  void _lepas(double v) {
    final x = _posisi.value - v / _tinggiButir * 0.16;
    _ke(x.round().clamp(_awal, _akhir), -v / _tinggiButir);
  }

  @override
  Widget build(BuildContext context) {
    _penuh = gerakPenuh(context, ref);
    final naik = math.min(_pilih + 1, _akhir);
    final turun = math.max(_pilih - 1, _awal);
    String ucap(int n) => '${teksJam(_butirRoda[n])} WIB';
    return Semantics(
      container: true,
      slider: true,
      label: 'Jam ringkasan malam',
      value: ucap(_pilih),
      increasedValue: ucap(naik),
      decreasedValue: ucap(turun),
      onIncrease: () => _ke(naik),
      onDecrease: () => _ke(turun),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragStart: (_) {
          _posisi.stop();
          _mulai = _posisi.value;
          _geser = 0;
        },
        onVerticalDragUpdate: (d) => _seret(d.delta.dy),
        onVerticalDragEnd: (d) => _lepas(d.velocity.pixelsPerSecond.dy),
        onVerticalDragCancel: () => _ke(_pilih),
        child: Container(
          height: _tinggiRoda,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: WarnaSeluler.permukaan2,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Stack(
            children: [
              Positioned(
                left: 12,
                right: 12,
                top: (_tinggiRoda - _tinggiButir) / 2,
                height: _tinggiButir,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: WarnaSeluler.permukaan3,
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
              Positioned.fill(
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (r) {
                    // Hanya alfanya yang dipakai: memudar di atas dan bawah.
                    const pekat = WarnaSeluler.dasar;
                    final kosong = pekat.withValues(alpha: 0);
                    return LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [kosong, pekat, pekat, kosong],
                      stops: const [0, 0.32, 0.68, 1],
                    ).createShader(r);
                  },
                  child: AnimatedBuilder(
                    animation: _posisi,
                    builder: (context, _) => Stack(
                      children: [
                        for (var i = 0; i < _butirRoda.length; i++)
                          if ((i - _posisi.value).abs() <= 3) _butir(i),
                      ],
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

  Widget _butir(int i) {
    final d = i - _posisi.value;
    final t = jepit(d.abs() / 2.4, 0, 1);
    final turun = math.sin(jepit(d / 3.2, -1, 1) * math.pi / 2) * 92;
    final redup = i < _awal;
    return Positioned(
      left: 0,
      right: 0,
      top: (_tinggiRoda - _tinggiButir) / 2 + turun,
      height: _tinggiButir,
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.diagonal3Values(1 - t * 0.35, 1 - t * 0.5, 1),
        child: Center(
          // Teks besar dikecilkan supaya muat di butir 48 px.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              teksJam(_butirRoda[i]),
              style: HurufSeluler.judul(
                27,
                berat: FontWeight.w700,
                warna: redup
                    ? WarnaSeluler.teks3.withValues(alpha: 0.5)
                    : WarnaSeluler.teks,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LembarAmbang extends ConsumerStatefulWidget {
  const _LembarAmbang();

  @override
  ConsumerState<_LembarAmbang> createState() => _LembarAmbangState();
}

class _LembarAmbangState extends ConsumerState<_LembarAmbang> {
  late double _nilai = ref.read(ambangMendekatiProvider);

  /// JR9: dampak dari data asli; belum ada data: "-".
  String _dampak() {
    final daftar = ref.watch(daftarAnalisaHpProvider).value;
    if (daftar == null || !daftar.statusTerbaca) return teksKosong;
    final terbuka = [
      for (final b in [...daftar.perlu, ...daftar.berjalan])
        if (const [
          StatusSentuh.menungguEntry,
          StatusSentuh.entryTersentuh,
          StatusSentuh.tp1Tersentuh,
        ].contains(b.baris?.status))
          b,
    ];
    final ada = <String>{};
    final masuk = <String>{};
    for (final b in terbuka) {
      final kode = b.analisa.ticker;
      final tutup = tutupDari(ref.watch(dataDetailProvider(kode)).value?.data);
      if (jarakMendesak(b, tutup) == null) continue;
      ada.add(kode);
      if (barisMendekati(b, tutup, _nilai)) masuk.add(kode);
    }
    if (terbuka.isNotEmpty && ada.isEmpty) return teksKosong;
    return '${masuk.length} dari ${ada.length} saham berjalan masuk.';
  }

  @override
  Widget build(BuildContext context) => _Kerangka(
    judul: 'Mendekati level',
    isi: [
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          '${formatDesimal(_nilai, 1)}%',
          style: HurufSeluler.judul(52),
        ),
      ),
      const SizedBox(height: 10),
      PenggeserAmbang(nilai: _nilai, onUbah: (v) => setState(() => _nilai = v)),
      const SizedBox(height: 8),
      Text(_dampak(), style: HurufSeluler.isi(13, warna: WarnaSeluler.teks2)),
    ],
    onSimpan: () async {
      final navigator = Navigator.of(context);
      await ref.read(notifikasiProvider.notifier).aturAmbang(_nilai);
      navigator.pop();
    },
  );
}

/// Penggeser 1% sampai 5%, langkah 0,5.
class PenggeserAmbang extends ConsumerStatefulWidget {
  /// Membuat penggeser.
  const PenggeserAmbang({required this.nilai, required this.onUbah, super.key});

  /// Persen terpilih.
  final double nilai;

  /// Dipanggil saat nilai berganti.
  final ValueChanged<double> onUbah;

  @override
  ConsumerState<PenggeserAmbang> createState() => _PenggeserState();
}

class _PenggeserState extends ConsumerState<PenggeserAmbang>
    with SingleTickerProviderStateMixin {
  /// Posisi kenop dalam satuan persen.
  late final SingleMotionController _posisi;
  late double _pilih = widget.nilai;
  double _mulai = 0, _geser = 0;
  bool _penuh = true;

  static const double _rentang = ambangMaks - ambangMin;

  @override
  void initState() {
    super.initState();
    _posisi = SingleMotionController(
      motion: PegasSeluler.kembali,
      vsync: this,
      initialValue: widget.nilai,
    );
  }

  @override
  void dispose() {
    _posisi.dispose();
    super.dispose();
  }

  double _bulat(double v) => ((v / ambangLangkah).round() * ambangLangkah)
      .clamp(ambangMin, ambangMaks);

  void _tetapkan(double v) {
    if (v == _pilih) return;
    _pilih = v;
    ref.read(getarProvider)(JenisGetar.pilih);
    widget.onUbah(v);
  }

  void _ke(double v, [double? kecepatan]) {
    _tetapkan(v);
    if (_penuh) {
      _posisi.animateTo(v, withVelocity: kecepatan);
    } else {
      _posisi.value = v;
    }
  }

  @override
  Widget build(BuildContext context) {
    _penuh = gerakPenuh(context, ref);
    final naik = _bulat(_pilih + ambangLangkah);
    final turun = _bulat(_pilih - ambangLangkah);
    String ucap(double v) => '${formatDesimal(v, 1)} persen';
    return Semantics(
      container: true,
      slider: true,
      label: 'Ambang mendekati level',
      value: ucap(_pilih),
      increasedValue: ucap(naik),
      decreasedValue: ucap(turun),
      onIncrease: () => _ke(naik),
      onDecrease: () => _ke(turun),
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, batas) {
          final lebar = batas.maxWidth;
          final jalur = lebar - 36;
          double px(double v) => 18 + (v - ambangMin) / _rentang * jalur;
          double nilai(double x) =>
              _bulat(ambangMin + (x - 18) / jalur * _rentang);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => _ke(nilai(d.localPosition.dx)),
            onHorizontalDragStart: (_) {
              _posisi.stop();
              _mulai = px(_posisi.value);
              _geser = 0;
            },
            onHorizontalDragUpdate: (d) {
              _geser += d.delta.dx;
              var x = _mulai + _geser;
              if (x < 18) x = 18 + karet(x - 18, 14);
              if (x > lebar - 18) x = lebar - 18 + karet(x - lebar + 18, 18);
              _posisi.value = ambangMin + (x - 18) / jalur * _rentang;
              _tetapkan(nilai(x));
            },
            onHorizontalDragEnd: (d) =>
                _ke(_pilih, d.velocity.pixelsPerSecond.dx / jalur * _rentang),
            child: SizedBox(
              height: BentukSeluler.sentuhMinimum + 4,
              child: AnimatedBuilder(
                animation: _posisi,
                builder: (context, _) {
                  final x = px(_posisi.value);
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _batang(0, lebar, WarnaSeluler.permukaan3),
                      _batang(0, math.max(16, x), WarnaSeluler.lavender),
                      Positioned(
                        left: x - 18,
                        top: 6,
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: WarnaSeluler.teks,
                            border: Border.all(
                              color: WarnaSeluler.lavender,
                              width: 6,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _batang(double kiri, double lebar, Color warna) => Positioned(
    left: kiri,
    top: 16,
    width: lebar,
    height: 16,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: warna,
        borderRadius: BorderRadius.circular(8),
      ),
    ),
  );
}
