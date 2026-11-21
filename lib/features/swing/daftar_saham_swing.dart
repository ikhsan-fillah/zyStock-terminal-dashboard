import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/idx/kode_saham.dart';
import '../../core/swing/permintaan.dart';
import '../../core/swing/umur_analisa.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_focusable.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/komponen/zy_text_field.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../shell/perintah_service.dart';
import '../shell/rute.dart';
import '../shell/saham_terpilih.dart';
import '../utama/data_utama.dart';
import 'data_swing.dart';
import 'format_swing.dart';

/// Daftar kode di kolom kiri: watchlist aktif, lalu saham lain yang sudah
/// punya analisa, lalu saham terpilih bila belum ada di daftar. IHSG tidak
/// ikut (indeks). Urutan tetap, tanpa duplikat.
final daftarSahamSwingProvider = Provider<List<String>>((ref) {
  final hasil = <String>[];
  void tambah(String kode) {
    if (!isIndeks(kode) && !hasil.contains(kode)) hasil.add(kode);
  }

  for (final w in ref.watch(watchlistProvider).value ?? const []) {
    tambah(w.ticker);
  }
  final lain = <String>[
    for (final a in ref.watch(swingSemuaProvider).value ?? const []) a.ticker,
  ]..sort();
  lain.forEach(tambah);
  tambah(ref.watch(sahamTerpilihProvider));
  return hasil;
});

/// Kolom kiri Analisa swing: kolom cari + tombol "Pilih", lalu daftar saham
/// (kode, umur analisa, tag).
///
/// "Pilih" membuka kode yang diketik dengan aturan saham (PUTUSAN): 4 huruf
/// dan harus punya data harga di zyStock; selain itu ditolak.
class DaftarSahamSwing extends ConsumerStatefulWidget {
  /// Membuat daftar.
  const DaftarSahamSwing({super.key});

  @override
  ConsumerState<DaftarSahamSwing> createState() => _DaftarSahamSwingState();
}

class _DaftarSahamSwingState extends ConsumerState<DaftarSahamSwing> {
  final _teks = TextEditingController();
  String? _galat;
  bool _sibuk = false;

  @override
  void dispose() {
    _teks.dispose();
    super.dispose();
  }

  Future<void> _pilih() async {
    if (_sibuk) return;
    final masukan = _teks.text;
    if (masukan.trim().isEmpty) return;
    setState(() => _sibuk = true);
    final hasil = await ref.read(perintahServiceProvider).pilihKode(
          masukan,
          rute: rutSwing,
          pesanTanpaData: pesanBelumBisaDianalisa,
          pesanTolakIhsg: pesanIndeksBukanSaham,
        );
    if (!mounted) return;
    switch (hasil) {
      case PerintahBerhasil():
        setState(() {
          _galat = null;
          _sibuk = false;
        });
        _teks.clear();
      case PerintahGagal(:final pesan):
        setState(() {
          _galat = pesan;
          _sibuk = false;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final semua = ref.watch(daftarSahamSwingProvider);
    final saring = _teks.text.trim().toUpperCase();
    final tampil = [
      for (final k in semua)
        if (saring.isEmpty || k.startsWith(saring)) k,
    ];
    return ZyPanel(
      judul: 'Saham',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: ZyTextField(
                  label: 'Cari kode',
                  controller: _teks,
                  textInputAction: TextInputAction.search,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _pilih(),
                ),
              ),
              const SizedBox(width: 6),
              ZyButton(
                label: 'Pilih',
                varian: ZyButtonVarian.utama,
                onPressed: _sibuk ? null : _pilih,
              ),
            ],
          ),
          if (_galat != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'GALAT  $_galat',
                style: ZyText.catatan.copyWith(color: ZyColors.tagNegFg),
              ),
            ),
          const SizedBox(height: 8),
          const _HeaderDaftar(),
          if (tampil.isEmpty)
            const Padding(
              padding: EdgeInsets.all(8),
              child: Text(
                'Tidak ada kode di daftar yang cocok. Tekan Pilih untuk '
                'membuka kode yang diketik.',
                style: ZyText.catatan,
              ),
            )
          else
            for (final k in tampil) _BarisSaham(kode: k),
        ],
      ),
    );
  }
}

class _HeaderDaftar extends StatelessWidget {
  const _HeaderDaftar();

  @override
  Widget build(BuildContext context) => Container(
        height: 22,
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: ZyColors.line)),
        ),
        child: const Row(
          children: [
            Expanded(flex: 4, child: Text('Kode', style: ZyText.catatan)),
            Expanded(flex: 6, child: Text('Umur analisa', style: ZyText.catatan)),
            Expanded(flex: 7, child: Text('Tag', style: ZyText.catatan)),
          ],
        ),
      );
}

class _BarisSaham extends ConsumerWidget {
  const _BarisSaham({required this.kode});

  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final terpilih = ref.watch(sahamTerpilihProvider) == kode;
    final analisa = ref.watch(swingTerbaruProvider(kode)).value;
    String umurTeks = '-';
    if (analisa != null) {
      final bar = ref.watch(barUtamaProvider(kode)).value;
      if (bar != null && bar.isNotEmpty) {
        final umur = hitungUmurAnalisa(
          tanggalAnalisa: analisa.tanggal,
          bar: [
            for (final b in bar)
              if (b.close != null) (tanggal: b.tradeDate, close: b.close!),
          ],
        );
        if (umur != null) {
          umurTeks = umur.hariBursa == 0 ? 'hari ini' : '${umur.hariBursa} hr bursa';
        }
      }
    }
    final tag = analisa == null
        ? const ZyTag(ZyTagVarian.kosong, label: 'BELUM ADA')
        : TagHasilSwing(analisa.hasil);
    return ZyFocusable(
      selected: terpilih,
      radius: 3,
      semanticLabel: 'Saham $kode${terpilih ? ', terpilih' : ''}, umur analisa '
          '$umurTeks',
      onTap: () => ref.read(sahamTerpilihProvider.notifier).pilih(kode),
      builder: (context, hover, fokus) => Container(
        height: 28,
        decoration: BoxDecoration(
          color: terpilih
              ? ZyColors.rowSel
              : (hover ? ZyColors.panel : Colors.transparent),
          border: const Border(bottom: BorderSide(color: ZyColors.rowLine)),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 4,
              child: Text(
                kode,
                style: ZyText.isiTabelAngka.copyWith(
                  fontWeight: terpilih ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            Expanded(
              flex: 6,
              child: Text(
                umurTeks,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.clip,
                style: ZyText.isiTabelRapat.copyWith(color: ZyColors.dim),
              ),
            ),
            Expanded(
              flex: 7,
              child: Align(alignment: Alignment.centerLeft, child: tag),
            ),
          ],
        ),
      ),
    );
  }
}
