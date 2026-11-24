import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/format_angka.dart';
import '../../core/format/urai_angka.dart';
import '../../core/swing/hitung_rr.dart';
import '../../core/swing/istilah_swing.dart';
import '../../core/swing/rencana_level.dart';
import '../../data/models/swing_analisa.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_text_field.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import 'data_swing.dart';
import 'format_swing.dart';

/// Pesan bila isian level bukan angka.
const String pesanAngkaSaja = 'Angka saja, mis. 9.450 atau 9450,5';

/// Teks R:R untuk tampilan: hasil [HasilRR] valid menjadi "1:1,5 / 1:2,5",
/// galat menjadi pesannya ("SL harus di bawah entry").
String teksRR(HasilRR rr) => switch (rr) {
  RRValid() => rr.teks,
  RRGalat(:final pesan) => pesan,
};

/// Kartu "Keyakinan Claude": 5 segmen dan "Sedang · 3/5". Nilai dilaporkan
/// Claude sendiri dan belum terkalibrasi.
class KartuKeyakinan extends StatelessWidget {
  /// Membuat kartu untuk tingkat [keyakinan] (1 sampai 5, null = tidak ada).
  const KartuKeyakinan({required this.keyakinan, super.key});

  /// Tingkat keyakinan.
  final int? keyakinan;

  @override
  Widget build(BuildContext context) {
    final k = keyakinan;
    final ada = k != null && k >= 1 && k <= jumlahTingkatKeyakinan;
    final teks = ada
        ? '${labelKeyakinan(k)} · $k/$jumlahTingkatKeyakinan'
        : teksKosong;
    return Semantics(
      container: true,
      label: 'Keyakinan Claude: $teks',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: _kotak(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Keyakinan Claude', style: ZyText.catatan),
            const SizedBox(height: 4),
            Text(teks, style: ZyText.judulIsi),
            const SizedBox(height: 6),
            Row(
              children: [
                for (var i = 1; i <= jumlahTingkatKeyakinan; i++) ...[
                  if (i > 1) const SizedBox(width: 3),
                  Expanded(
                    child: Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: ada && i <= k ? ZyColors.accent : ZyColors.line,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

BoxDecoration _kotak() => BoxDecoration(
  color: ZyColors.bg0,
  border: Border.all(color: ZyColors.line),
  borderRadius: BorderRadius.circular(4),
);

/// Kartu level yang bisa diubah: Zona entry (dua kolom), Stop loss, TP 1, TP 2,
/// dan R : R (TP1 / TP2) yang ikut berubah. Bila angka berbeda dari saran
/// Claude muncul tag DISESUAIKAN dan tombol "Setel ulang ke saran Claude".
/// Perubahan hanya di memori aplikasi (Q6).
class KartuLevel extends ConsumerStatefulWidget {
  /// Membuat kartu untuk [analisa] (levelnya harus lengkap, lihat
  /// [SwingAnalisa.saran]).
  const KartuLevel({required this.analisa, super.key});

  /// Analisa yang levelnya ditampilkan.
  final SwingAnalisa analisa;

  @override
  ConsumerState<KartuLevel> createState() => _KartuLevelState();
}

class _KartuLevelState extends ConsumerState<KartuLevel> {
  static const _nama = [
    'Zona entry bawah',
    'Zona entry atas',
    'Stop loss',
    'TP 1',
    'TP 2',
  ];

  final List<TextEditingController> _kontrol = List.generate(
    5,
    (_) => TextEditingController(),
  );
  final List<double?> _nilai = List.filled(5, null);

  @override
  void initState() {
    super.initState();
    final awal = levelEfektif(
      ref.read(levelDisesuaikanProvider),
      widget.analisa,
    )!;
    _isi(awal);
  }

  @override
  void didUpdateWidget(KartuLevel lama) {
    super.didUpdateWidget(lama);
    if (lama.analisa.kunci != widget.analisa.kunci) {
      _isi(levelEfektif(ref.read(levelDisesuaikanProvider), widget.analisa)!);
    }
  }

  @override
  void dispose() {
    for (final k in _kontrol) {
      k.dispose();
    }
    super.dispose();
  }

  void _isi(RencanaLevel r) {
    final semua = [r.zonaBawah, r.zonaAtas, r.sl, r.tp1, r.tp2];
    for (var i = 0; i < 5; i++) {
      _kontrol[i].text = teksLevel(semua[i]);
      _nilai[i] = semua[i];
    }
  }

  void _berubah() {
    setState(() {
      for (var i = 0; i < 5; i++) {
        _nilai[i] = uraiAngka(_kontrol[i].text);
      }
    });
    if (_nilai.every((n) => n != null)) {
      ref
          .read(levelDisesuaikanProvider.notifier)
          .atur(
            widget.analisa,
            RencanaLevel(
              zonaBawah: _nilai[0]!,
              zonaAtas: _nilai[1]!,
              sl: _nilai[2]!,
              tp1: _nilai[3]!,
              tp2: _nilai[4]!,
            ),
          );
    }
  }

  void _setelUlang() {
    ref.read(levelDisesuaikanProvider.notifier).setelUlang(widget.analisa);
    setState(() => _isi(widget.analisa.saran!));
  }

  @override
  Widget build(BuildContext context) {
    final saran = widget.analisa.saran!;
    final berubah = disesuaikan(
      saran,
      levelEfektif(ref.watch(levelDisesuaikanProvider), widget.analisa),
    );
    final rr = hitungRR(
      zonaBawah: _nilai[0] ?? double.nan,
      zonaAtas: _nilai[1] ?? double.nan,
      sl: _nilai[2] ?? double.nan,
      tp1: _nilai[3] ?? double.nan,
      tp2: _nilai[4] ?? double.nan,
    );
    final rrGalat = rr is RRGalat;

    Widget isian(int i, Color warna, {bool labelTampak = true}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ZyTextField(
          label: _nama[i],
          labelTampak: labelTampak,
          warnaTeks: warna,
          controller: _kontrol[i],
          onChanged: (_) => _berubah(),
        ),
        if (_nilai[i] == null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              pesanAngkaSaja,
              style: ZyText.catatan.copyWith(color: ZyColors.tagNegFg),
            ),
          ),
      ],
    );

    Widget sel(Widget isi) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: _kotak(),
      child: isi,
    );

    final zona = sel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Zona entry', style: ZyText.catatan),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: isian(0, ZyColors.accent, labelTampak: false)),
              const Padding(
                padding: EdgeInsets.fromLTRB(4, 6, 4, 0),
                child: Text('–', style: ZyText.catatan),
              ),
              Expanded(child: isian(1, ZyColors.accent, labelTampak: false)),
            ],
          ),
        ],
      ),
    );
    final stop = sel(isian(2, ZyColors.down));
    final t1 = sel(isian(3, ZyColors.up));
    final t2 = sel(isian(4, ZyColors.tp2));
    final rrSel = sel(
      Semantics(
        container: true,
        label: 'R : R TP1 / TP2: ${teksRR(rr)}',
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('R : R (TP1 / TP2)', style: ZyText.catatan),
            const SizedBox(height: 8),
            Text(
              teksRR(rr),
              style: ZyText.isiTabelAngka.copyWith(
                fontWeight: FontWeight.w600,
                color: rrGalat ? ZyColors.tagNegFg : ZyColors.text,
              ),
            ),
          ],
        ),
      ),
    );
    final keyakinan = KartuKeyakinan(keyakinan: widget.analisa.keyakinan);

    final baris = susunEnamKotak(
      keyakinan: keyakinan,
      zona: zona,
      stop: stop,
      tp1: t1,
      tp2: t2,
      rr: rrSel,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        baris,
        if (berubah) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              const TagDisesuaikan(),
              const SizedBox(width: 8),
              ZyButton(
                label: 'Setel ulang ke saran Claude',
                kecil: true,
                onPressed: _setelUlang,
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Menyusun enam kotak (keyakinan, zona entry, stop loss, TP 1, TP 2, R : R)
/// seperti desain: satu baris bila lebar cukup, selain itu dibungkus. Lebar
/// kolom tengah menyusut di jendela kecil.
Widget susunEnamKotak({
  required Widget keyakinan,
  required Widget zona,
  required Widget stop,
  required Widget tp1,
  required Widget tp2,
  required Widget rr,
}) {
  return LayoutBuilder(
    builder: (context, c) {
      if (c.maxWidth >= 640) {
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 12, child: keyakinan),
              const SizedBox(width: 6),
              Expanded(flex: 18, child: zona),
              const SizedBox(width: 6),
              Expanded(flex: 10, child: stop),
              const SizedBox(width: 6),
              Expanded(flex: 10, child: tp1),
              const SizedBox(width: 6),
              Expanded(flex: 10, child: tp2),
              const SizedBox(width: 6),
              Expanded(flex: 12, child: rr),
            ],
          ),
        );
      }
      final lebar = (c.maxWidth - 12) / 3;
      return Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          SizedBox(width: lebar, child: keyakinan),
          SizedBox(width: lebar * 2 + 6, child: zona),
          SizedBox(width: lebar, child: stop),
          SizedBox(width: lebar, child: tp1),
          SizedBox(width: lebar, child: tp2),
          SizedBox(width: lebar, child: rr),
        ],
      );
    },
  );
}

/// Enam kotak yang sama dengan [KartuLevel] tetapi hanya baca, untuk analisa
/// yang levelnya belum lengkap (mis. hanya teks `analysis_result`). Nilai yang
/// tidak ada ditulis "-"; R : R tidak dihitung dan juga "-". Level tidak
/// pernah diambil dari teks catatan.
class BarisLevelKosong extends StatelessWidget {
  /// Membuat baris untuk [analisa].
  const BarisLevelKosong({required this.analisa, super.key});

  /// Analisa dengan level yang belum lengkap.
  final SwingAnalisa analisa;

  @override
  Widget build(BuildContext context) {
    Widget sel(String label, Widget nilai) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: _kotak(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: ZyText.catatan),
          const SizedBox(height: 8),
          nilai,
        ],
      ),
    );
    Widget angka(double? v, Color warna) =>
        Text(teksLevel(v), style: ZyText.angkaKunci.copyWith(color: warna));
    return Semantics(
      container: true,
      label: 'Level belum lengkap, R : R tidak dihitung',
      child: susunEnamKotak(
        keyakinan: KartuKeyakinan(keyakinan: analisa.keyakinan),
        zona: sel(
          'Zona entry',
          Text(
            '${teksLevel(analisa.zonaBawah)} – ${teksLevel(analisa.zonaAtas)}',
            style: ZyText.angkaKunci.copyWith(color: ZyColors.accent),
          ),
        ),
        stop: sel('Stop loss', angka(analisa.sl, ZyColors.down)),
        tp1: sel('TP 1', angka(analisa.tp1, ZyColors.up)),
        tp2: sel('TP 2', angka(analisa.tp2, ZyColors.tp2)),
        rr: sel(
          'R : R (TP1 / TP2)',
          const Text(teksKosong, style: ZyText.angkaKunci),
        ),
      ),
    );
  }
}
