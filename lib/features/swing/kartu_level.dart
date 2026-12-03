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

/// Lebar minimum agar kartu keputusan memakai tata letak lebar (kolom kiri
/// "Keputusan Claude" di samping lima kotak level).
///
/// Di bawah ini lima kotak terlalu sempit: pada 640 angka seperti "5.475" dan
/// "1:1,6" terpotong di kotak Zona entry dan R : R (lihat tangkapan layar
/// Ikhsan 24 Nov 2026). Perkiraan kebutuhan: kolom kiri 160 + dua celah 24 +
/// padding kartu 20 + lima kotak sekitar 625 + celah 24 = sekitar 855.
const double _lebarLebar = 880;

/// Lebar kolom kiri kartu keputusan.
const double _lebarKiri = 160;

BoxDecoration _kotakKartu() => BoxDecoration(
  color: ZyColors.bg0,
  border: Border.all(color: ZyColors.lineControl),
  borderRadius: BorderRadius.circular(4),
);

BoxDecoration _kotakSel() => BoxDecoration(
  color: ZyColors.bg1,
  border: Border.all(color: ZyColors.line),
  borderRadius: BorderRadius.circular(3),
);

/// Kolom kiri kartu keputusan: "Keputusan Claude", arah (▲ UP TREND, ◆
/// SIDEWAYS, ▼ DOWN TREND), tingkat keyakinan ("Sedang–tinggi · 4/5"), dan 5
/// segmen. Nilai dilaporkan Claude sendiri dan
/// belum terkalibrasi; yang kosong ditulis "-".
class KolomKeputusan extends StatelessWidget {
  /// Membuat kolom untuk [arah] dan [keyakinan] (1 sampai 5, null = tidak
  /// ada). [bias] hanya fallback sementara selama [arah] null.
  const KolomKeputusan({
    required this.arah,
    required this.bias,
    required this.keyakinan,
    super.key,
  });

  /// Arah tren analisa, null bila tidak tercatat.
  final ArahSwing? arah;

  /// Bias analisa. USULAN: hapus fallback bias di Tahap B. Dipakai hanya bila
  /// [arah] null, supaya app live tidak mundur selama `arah` belum dibaca dari
  /// database; setelah itu arah null ditulis "-" (aturan d).
  final BiasSwing? bias;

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
    final b = bias;
    final String jenis;
    final String teksBias;
    final Color warnaBias;
    if (a != null) {
      jenis = 'arah';
      teksBias = '${a.simbol} ${a.label}';
      warnaBias = warnaArah(a);
    } else {
      // Fallback sementara ke bias (USULAN, lihat [bias]).
      jenis = 'bias';
      teksBias = b == null ? teksKosong : '${b.simbol} ${b.label}';
      warnaBias = switch (b) {
        BiasSwing.naik => ZyColors.up,
        BiasSwing.menungguKonfirmasi => ZyColors.textBright,
        null => ZyColors.mute,
      };
    }
    return Semantics(
      container: true,
      label: 'Keputusan Claude: $jenis $teksBias, keyakinan $teksKeyakinan',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Keputusan Claude', style: ZyText.catatan),
          const SizedBox(height: 6),
          Text(
            teksBias,
            style: ZyText.isiTabel.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: warnaBias,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            teksKeyakinan,
            style: ZyText.isiTabelAngka.copyWith(color: ZyColors.text),
          ),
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
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Satu sel level: label kecil di atas, isi di bawah, berlatar kotak.
class _SelLevel extends StatelessWidget {
  const _SelLevel({required this.label, required this.isi});

  final String label;
  final Widget isi;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: _kotakSel(),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: ZyText.catatan.copyWith(fontSize: 11)),
          const SizedBox(height: 6),
          isi,
        ],
      ),
    );
  }
}

/// Kotak nilai hanya-baca (dua kotak R : R, atau level kosong).
class _KotakNilai extends StatelessWidget {
  const _KotakNilai(this.teks, {this.warna = ZyColors.text});

  final String teks;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 8),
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
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Menyusun kartu keputusan gaya kanvas: kolom kiri "Keputusan Claude" dan di
/// kanannya lima sel (zona entry, stop loss, TP 1, TP 2, R : R). Lebar cukup:
/// satu baris, kolom kiri dipisah garis. Sempit: kolom kiri di atas, sel
/// dibungkus.
Widget _susunKartu({
  required Widget kiri,
  required Widget zona,
  required Widget stop,
  required Widget tp1,
  required Widget tp2,
  required Widget rr,
}) {
  return Container(
    padding: const EdgeInsets.all(10),
    decoration: _kotakKartu(),
    child: LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth >= _lebarLebar) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: _lebarKiri,
                  padding: const EdgeInsets.only(right: 12),
                  decoration: const BoxDecoration(
                    border: Border(right: BorderSide(color: ZyColors.line)),
                  ),
                  child: kiri,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 18, child: zona),
                      const SizedBox(width: 6),
                      Expanded(flex: 10, child: stop),
                      const SizedBox(width: 6),
                      Expanded(flex: 10, child: tp1),
                      const SizedBox(width: 6),
                      Expanded(flex: 10, child: tp2),
                      const SizedBox(width: 6),
                      Expanded(flex: 17, child: rr),
                    ],
                  ),
                ),
              ],
            ),
          );
        }
        final lebar = (c.maxWidth - 12) / 3;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            kiri,
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                SizedBox(width: lebar * 2 + 6, child: zona),
                SizedBox(width: lebar, child: stop),
                SizedBox(width: lebar, child: tp1),
                SizedBox(width: lebar, child: tp2),
                SizedBox(width: lebar * 2 + 6, child: rr),
              ],
            ),
          ],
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
        tinggi: 34,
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
    final Widget rrIsi = switch (rr) {
      RRValid() => Row(
        children: [
          Expanded(child: _KotakNilai('1:${formatDesimal(rr.rr1, 1)}')),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Text('/', style: ZyText.catatan),
          ),
          Expanded(child: _KotakNilai('1:${formatDesimal(rr.rr2, 1)}')),
        ],
      ),
      RRGalat(:final pesan) => Text(
        pesan,
        style: ZyText.isiTabelRapat.copyWith(color: ZyColors.tagNegFg),
      ),
    };

    final kartu = _susunKartu(
      kiri: KolomKeputusan(
        arah: widget.analisa.arah,
        bias: widget.analisa.bias,
        keyakinan: widget.analisa.keyakinan,
      ),
      zona: _SelLevel(
        label: 'Zona entry',
        isi: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _isian(0, ZyColors.accent)),
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 8, 4, 0),
              child: Text('–', style: ZyText.catatan),
            ),
            Expanded(child: _isian(1, ZyColors.accent)),
          ],
        ),
      ),
      stop: _SelLevel(label: 'Stop loss', isi: _isian(2, ZyColors.down)),
      tp1: _SelLevel(label: 'TP 1', isi: _isian(3, ZyColors.up)),
      tp2: _SelLevel(label: 'TP 2', isi: _isian(4, ZyColors.up)),
      rr: Semantics(
        container: true,
        label: 'R : R TP1 / TP2: ${teksRR(rr)}',
        excludeSemantics: true,
        child: _SelLevel(label: 'R : R (TP1 / TP2)', isi: rrIsi),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        kartu,
        if (berubah) ...[
          const SizedBox(height: 8),
          Row(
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
        ],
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
          bias: analisa.bias,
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
        rr: sel('R : R (TP1 / TP2)', const _KotakNilai(teksKosong)),
      ),
    );
  }
}
