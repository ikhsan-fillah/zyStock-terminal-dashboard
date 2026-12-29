/// Pemilih saham di bawah bar saham (DD37 sampai DD39). IHSG tidak pernah ada
/// di daftar (DD38, PUTUSAN Ikhsan 28 Des).
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/format_angka.dart';
import '../../core/idx/kode_saham.dart';
import '../../ui/komponen/zy_focusable.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../ihsg/data_pemindai.dart' show barisPemindaiProvider;
import '../ihsg/panel_pemindai.dart' show teksPersenArah, warnaArah;
import '../watchlist/data_universe.dart';
import 'data_bar_saham.dart';

/// Ukuran pemilih (kanvas 02b).
abstract final class UkuranPemilihSaham {
  /// Lebar panel.
  static const double lebar = 338;

  /// Tinggi panel.
  static const double tinggi = 393;

  /// Tinggi satu baris.
  static const double tinggiBaris = 30;

  /// Lebar kolom ubah harian di baris.
  static const double lebarUbah = 92;
}

/// DD39. Teks bila saringan tidak menemukan apa pun.
const String pesanKodeBelumAda = 'Kode ini belum ada di zyStock.';

/// Panel pemilih: kolom cari dan daftar saham urut abjad.
class PanelPemilihSaham extends ConsumerStatefulWidget {
  /// Membuat panel. [terpilih] disorot saat dibuka.
  const PanelPemilihSaham({
    required this.terpilih,
    required this.onPilih,
    required this.onTutup,
    super.key,
  });

  /// Saham yang sedang dipakai halaman; null bila belum ada.
  final String? terpilih;

  /// Saham dipilih (klik atau Enter).
  final ValueChanged<String> onPilih;

  /// Esc ditekan.
  final VoidCallback onTutup;

  @override
  ConsumerState<PanelPemilihSaham> createState() => _PanelPemilihSahamState();
}

class _PanelPemilihSahamState extends ConsumerState<PanelPemilihSaham> {
  final _cari = TextEditingController();
  final _gulir = ScrollController();
  final _fokusCari = FocusNode(debugLabel: 'cari-pemilih-saham');

  /// Indeks baris yang disorot; null = ikuti saham terpilih.
  int? _sorot;
  bool _sudahMenggulir = false;

  @override
  void initState() {
    super.initState();
    // DD39. autofocus tidak merebut fokus dari tombol kode yang baru ditekan,
    // jadi diminta sendiri setelah panel terpasang.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _fokusCari.requestFocus();
    });
  }

  @override
  void dispose() {
    _fokusCari.dispose();
    _cari.dispose();
    _gulir.dispose();
    super.dispose();
  }

  List<String> _saring(List<String> semua) {
    final q = _cari.text.trim().toUpperCase();
    return q.isEmpty
        ? semua
        : [
            for (final k in semua)
              if (k.contains(q)) k,
          ];
  }

  /// Menggulir sampai baris [i] terlihat.
  void _lihat(int i) {
    if (!_gulir.hasClients) return;
    const t = UkuranPemilihSaham.tinggiBaris;
    final p = _gulir.position;
    final atas = i * t;
    final bawah = atas + t;
    if (atas < p.pixels) {
      _gulir.jumpTo(atas);
    } else if (bawah > p.pixels + p.viewportDimension) {
      _gulir.jumpTo(bawah - p.viewportDimension);
    }
  }

  @override
  Widget build(BuildContext context) {
    final universe = ref.watch(daftarUniverseProvider);
    // DD38: indeks tidak pernah masuk daftar.
    final semua = <String>[
      for (final u in universe.value ?? const [])
        if (!isIndeks(u.kode)) u.kode,
    ];
    final tampil = _saring(semua);
    final awal = widget.terpilih == null ? 0 : tampil.indexOf(widget.terpilih!);
    final sorot = tampil.isEmpty
        ? -1
        : (_sorot ?? (awal < 0 ? 0 : awal)).clamp(0, tampil.length - 1);
    if (!_sudahMenggulir && tampil.isNotEmpty) {
      _sudahMenggulir = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _lihat(sorot);
      });
    }

    void pindah(int arah) {
      if (tampil.isEmpty) return;
      final ke = (sorot + arah).clamp(0, tampil.length - 1);
      setState(() => _sorot = ke);
      _lihat(ke);
    }

    void pilih() {
      if (sorot >= 0) widget.onPilih(tampil[sorot]);
    }

    const sisi = BorderSide(color: ZyColors.beritaBatang);
    return Focus(
      canRequestFocus: false,
      onKeyEvent: (_, e) {
        if (e is KeyUpEvent) return KeyEventResult.ignored;
        switch (e.logicalKey) {
          case LogicalKeyboardKey.arrowDown:
            pindah(1);
          case LogicalKeyboardKey.arrowUp:
            pindah(-1);
          case LogicalKeyboardKey.enter:
          case LogicalKeyboardKey.numpadEnter:
            pilih();
          case LogicalKeyboardKey.escape:
            widget.onTutup();
          default:
            return KeyEventResult.ignored;
        }
        return KeyEventResult.handled;
      },
      child: Container(
        key: const Key('dd-saham-pemilih'),
        width: UkuranPemilihSaham.lebar,
        height: UkuranPemilihSaham.tinggi,
        decoration: const BoxDecoration(
          color: ZyColors.bg1,
          border: Border(left: sisi, right: sisi, bottom: sisi),
          boxShadow: [
            BoxShadow(
              offset: Offset(0, 18),
              blurRadius: 40,
              color: ZyColors.bayanganMenu,
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Container(
                  key: const Key('dd-saham-cari'),
                  height: 30,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  alignment: Alignment.centerLeft,
                  decoration: BoxDecoration(
                    color: ZyColors.bg0,
                    border: Border.all(color: ZyColors.lineControl),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: TextField(
                    controller: _cari,
                    focusNode: _fokusCari,
                    style: ZyText.isiPemilih,
                    cursorColor: ZyColors.accent,
                    decoration: InputDecoration.collapsed(
                      hintText: 'Cari kode, mis. ADRO',
                      hintStyle: ZyText.isiPemilih.copyWith(
                        color: ZyColors.dim,
                      ),
                    ),
                    onChanged: (_) => setState(() {
                      // Saringan baru: sorot kembali ke baris teratas.
                      _sorot = _cari.text.trim().isEmpty ? null : 0;
                      if (_gulir.hasClients) _gulir.jumpTo(0);
                    }),
                    onSubmitted: (_) => pilih(),
                  ),
                ),
              ),
              Expanded(
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: ZyColors.line)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: _isiDaftar(universe, tampil, sorot),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _isiDaftar(
    AsyncValue<Object?> universe,
    List<String> tampil,
    int sorot,
  ) {
    Widget pesan(String teks) => Padding(
      padding: const EdgeInsets.all(14),
      child: Align(
        alignment: Alignment.topLeft,
        child: Text(teks, style: ZyText.keterangan),
      ),
    );
    if (!universe.hasValue) {
      return pesan(
        universe.hasError ? 'Daftar saham gagal dibaca.' : 'Memuat…',
      );
    }
    if (tampil.isEmpty) return pesan(pesanKodeBelumAda);
    final harian = {
      for (final b in ref.watch(barisPemindaiProvider).value ?? const [])
        b.kode: b,
    };
    return ListView.builder(
      controller: _gulir,
      padding: EdgeInsets.zero,
      itemExtent: UkuranPemilihSaham.tinggiBaris,
      itemCount: tampil.length,
      itemBuilder: (context, i) {
        final kode = tampil[i];
        final b = harian[kode];
        // LB2: harga yang sama dengan bar saham.
        return Consumer(
          builder: (context, ref, _) {
            final t = ref.watch(hargaTampilProvider(kode));
            final nilai = t.siang ? t.harga : b?.tutup;
            final persen = t.siang ? t.ubah : b?.ubahPct;
            final tutup = nilai == null
                ? teksKosong
                : formatHargaKode(kode, nilai);
            final ubah = teksPersenArah(persen);
            return ZyFocusable(
              key: ValueKey('pilih-$kode'),
              semanticLabel: '$kode, $tutup, $ubah',
              selected: i == sorot,
              radius: 0,
              onTap: () => widget.onPilih(kode),
              builder: (context, hover, fokus) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: i == sorot || hover ? ZyColors.rowSel : null,
                  border: const Border(
                    bottom: BorderSide(color: ZyColors.rowLine),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        kode,
                        maxLines: 1,
                        style: ZyText.isiPemilih.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(tutup, style: ZyText.isiPemilih),
                    SizedBox(
                      width: UkuranPemilihSaham.lebarUbah,
                      child: Text(
                        ubah,
                        maxLines: 1,
                        textAlign: TextAlign.right,
                        style: ZyText.isiPemilih.copyWith(
                          color: warnaArah(persen),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
