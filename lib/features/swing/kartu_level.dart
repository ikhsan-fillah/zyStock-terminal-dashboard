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

/// Lebar minimum agar sel rencana berjajar satu baris (kanvas 07: 794). Di
/// bawahnya angka di sel Zona entry dan R : R terpotong, jadi sel dibungkus.
const double _lebarLebar = 750;

/// Kolom kiri kartu keputusan: "Keputusan Claude", arah (▲ UP TREND, ◆
/// SIDEWAYS, ▼ DOWN TREND), tingkat keyakinan ("Sedang–tinggi · 4/5"), dan 5
/// segmen. Nilai dilaporkan Claude sendiri dan
/// belum terkalibrasi; yang kosong ditulis "-".
class KolomKeputusan extends StatelessWidget {
  /// Membuat kolom untuk [arah] dan [keyakinan] (1 sampai 5, null = tidak
  /// ada).
  const KolomKeputusan({
    required this.arah,
    required this.keyakinan,
    super.key,
  });

  /// Arah tren analisa; null ditulis "-" (aturan d). `bias` lama tidak dipakai
  /// untuk tampilan.
  final ArahSwing? arah;

  /// Tingkat keyakinan.
  final int? keyakinan;

  @override
  Widget build(BuildContext context) {
    final k = keyakinan;
    final ada = k != null && k >= 1 && k <= jumlahTingkatKeyakinan;
    final teksKeyakinan = ada
        ? '${labelKeyakinan(k)} · $k/$jumlahTingkatKeyakinan'
        : teksKosong;
    final a = arah;
    final teksArah = a == null ? teksKosong : '${a.simbol} ${a.label}';
    return Semantics(
      container: true,
      label: 'Keputusan Claude: arah $teksArah, keyakinan $teksKeyakinan',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Arah', style: _gayaLabel),
          const SizedBox(height: 7),
          Text(
            teksArah,
            style: ZyText.isiTabel.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: a == null ? ZyColors.mute : warnaArah(a),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            teksKeyakinan,
            style: ZyText.isiTabel.copyWith(
              fontSize: 11.5,
              color: ZyColors.textBright,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: 110,
            child: Row(
              children: [
                for (var i = 1; i <= jumlahTingkatKeyakinan; i++) ...[
                  if (i > 1) const SizedBox(width: 2.5),
                  Expanded(
                    child: Container(
                      height: 5,
                      color: ada && i <= k ? ZyColors.accent : ZyColors.line,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

final TextStyle _gayaLabel = ZyText.catatan.copyWith(
  fontSize: 11.5,
  color: ZyColors.dim,
);

/// Satu sel rencana: label kecil di atas, isi di bawah.
class _SelLevel extends StatelessWidget {
  const _SelLevel({required this.label, required this.isi});

  final String label;
  final Widget isi;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          style: _gayaLabel,
        ),
        const SizedBox(height: 6),
        isi,
      ],
    );
  }
}

/// Kotak nilai hanya-baca (level yang belum lengkap).
class _KotakNilai extends StatelessWidget {
  const _KotakNilai(this.teks, {this.warna = ZyColors.text});

  final String teks;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: ZyColors.bg0,
        border: Border.all(color: ZyColors.lineControl),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        teks,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.clip,
        style: ZyText.isiTabelAngka.copyWith(
          color: warna,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

/// DD78. Sel rencana: Arah, Zona entry, Stop loss, TP 1, TP 2, R : R. Lebar
/// cukup: satu baris bergaris pemisah (kanvas 07); sempit: dibungkus.
Widget _susunKartu({
  required Widget kiri,
  required Widget zona,
  required Widget stop,
  required Widget tp1,
  required Widget tp2,
  required Widget rr,
}) {
  return Container(
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: ZyColors.line)),
    ),
    child: LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth >= _lebarLebar) {
          final sel = [kiri, zona, stop, tp1, tp2, rr];
          const bagian = [170, 172, 101, 101, 101, 147];
          return ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 107),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < sel.length; i++)
                    Expanded(
                      flex: bagian[i],
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                        decoration: BoxDecoration(
                          border: i == 0
                              ? null
                              : const Border(
                                  left: BorderSide(color: ZyColors.rowLine),
                                ),
                        ),
                        child: sel[i],
                      ),
                    ),
                ],
              ),
            ),
          );
        }
        final lebar = (c.maxWidth - 28 - 16) / 3;
        return Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              kiri,
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  SizedBox(width: lebar * 2 + 8, child: zona),
                  SizedBox(width: lebar, child: stop),
                  SizedBox(width: lebar, child: tp1),
                  SizedBox(width: lebar, child: tp2),
                  SizedBox(width: lebar * 2 + 8, child: rr),
                ],
              ),
            ],
          ),
        );
      },
    ),
  );
}

/// Kartu keputusan yang bisa diubah: bias dan keyakinan di kiri; Zona entry
/// (dua kolom), Stop loss, TP 1, TP 2 yang bisa diubah, dan R : R (TP1 / TP2)
/// yang ikut berubah di kanan. Bila angka berbeda dari saran Claude muncul tag
/// DISESUAIKAN dan tombol "Setel ulang ke saran Claude" di bawah kartu.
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

  /// Kolom isian satu level; label tampak ada di [_SelLevel], label di sini
  /// hanya untuk Semantics. Pesan galat muncul di bawah kolom.
  Widget _isian(int i, Color warna) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      ZyTextField(
        label: _nama[i],
        labelTampak: false,
        tinggi: 32,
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
    final gayaRr = ZyText.isiTabelAngka.copyWith(
      fontSize: 13,
      fontWeight: FontWeight.w500,
    );
    final Widget rrIsi = Padding(
      padding: const EdgeInsets.only(top: 7),
      child: switch (rr) {
        RRValid() => Wrap(
          spacing: 7,
          children: [
            Text('1:${formatDesimal(rr.rr1, 1)}', style: gayaRr),
            Text('/', style: gayaRr.copyWith(color: ZyColors.dim)),
            Text('1:${formatDesimal(rr.rr2, 1)}', style: gayaRr),
          ],
        ),
        RRGalat(:final pesan) => Text(
          pesan,
          style: ZyText.isiTabelRapat.copyWith(color: ZyColors.tagNegFg),
        ),
      },
    );

    final kartu = _susunKartu(
      kiri: KolomKeputusan(
        arah: widget.analisa.arah,
        keyakinan: widget.analisa.keyakinan,
      ),
      zona: _SelLevel(
        label: 'Zona entry',
        isi: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _isian(0, ZyColors.accent)),
            const Padding(
              padding: EdgeInsets.fromLTRB(5, 8, 5, 0),
              child: Text('–', style: ZyText.catatan),
            ),
            Expanded(child: _isian(1, ZyColors.accent)),
          ],
        ),
      ),
      stop: _SelLevel(label: 'Stop loss', isi: _isian(2, ZyColors.tagNegFg)),
      tp1: _SelLevel(label: 'TP 1', isi: _isian(3, ZyColors.up)),
      tp2: _SelLevel(label: 'TP 2', isi: _isian(4, ZyColors.up)),
      rr: Semantics(
        container: true,
        label: 'R : R TP1 / TP2: ${teksRR(rr)}',
        excludeSemantics: true,
        child: _SelLevel(label: 'R : R ke TP 1 / TP 2', isi: rrIsi),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        kartu,
        if (berubah)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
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
          ),
      ],
    );
  }
}

/// Kartu keputusan yang sama dengan [KartuLevel] tetapi hanya baca, untuk
/// analisa yang levelnya belum lengkap. Nilai yang tidak ada ditulis "-"; R : R
/// tidak dihitung dan juga "-". Level tidak pernah diambil dari teks.
class BarisLevelKosong extends StatelessWidget {
  /// Membuat kartu untuk [analisa].
  const BarisLevelKosong({required this.analisa, super.key});

  /// Analisa dengan level yang belum lengkap.
  final SwingAnalisa analisa;

  @override
  Widget build(BuildContext context) {
    Widget sel(String label, Widget nilai) =>
        _SelLevel(label: label, isi: nilai);
    Widget angka(double? v, Color warna) =>
        _KotakNilai(teksLevel(v), warna: warna);
    return Semantics(
      container: true,
      label: 'Level belum lengkap, R : R tidak dihitung',
      child: _susunKartu(
        kiri: KolomKeputusan(
          arah: analisa.arah,
          keyakinan: analisa.keyakinan,
        ),
        zona: sel(
          'Zona entry',
          Row(
            children: [
              Expanded(child: angka(analisa.zonaBawah, ZyColors.accent)),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Text('–', style: ZyText.catatan),
              ),
              Expanded(child: angka(analisa.zonaAtas, ZyColors.accent)),
            ],
          ),
        ),
        stop: sel('Stop loss', angka(analisa.sl, ZyColors.down)),
        tp1: sel('TP 1', angka(analisa.tp1, ZyColors.up)),
        tp2: sel('TP 2', angka(analisa.tp2, ZyColors.up)),
        rr: sel('R : R ke TP 1 / TP 2', const _KotakNilai(teksKosong)),
      ),
    );
  }
}
