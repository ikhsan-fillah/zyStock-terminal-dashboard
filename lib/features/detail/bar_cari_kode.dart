import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/idx/kode_saham.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_text_field.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../shell/perintah_service.dart';
import '../../bersama/saham_terpilih.dart';
import '../utama/data_utama.dart';

/// Baris di atas chart Detail: kolom "Cari kode" + tombol "Buka", dan tab
/// cepat berisi watchlist (IHSG tidak ada: indeks hanya di Utama).
///
/// Aturan buka (PUTUSAN): kode harus 4 huruf; kode yang tidak punya data
/// harga Yahoo di zyStock ditolak dengan [pesanTidakAdaData]. Semua saham yang
/// punya data bisa dibuka, termasuk yang bukan watchlist.
class BarCariKode extends ConsumerStatefulWidget {
  /// Membuat bar pencarian.
  const BarCariKode({super.key});

  @override
  ConsumerState<BarCariKode> createState() => _BarCariKodeState();
}

class _BarCariKodeState extends ConsumerState<BarCariKode> {
  final _teks = TextEditingController();
  String? _galat;
  bool _sibuk = false;

  @override
  void dispose() {
    _teks.dispose();
    super.dispose();
  }

  Future<void> _buka() async {
    if (_sibuk) return;
    final masukan = _teks.text;
    if (masukan.trim().isEmpty) return;
    setState(() => _sibuk = true);
    final hasil = await ref.read(perintahServiceProvider).pilihKode(
          masukan,
          pesanTolakIhsg: pesanDetailHanyaSaham,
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
    final terpilih = ref.watch(sahamTerpilihProvider);
    final watchlist = ref.watch(watchlistProvider).value ?? const [];
    // IHSG tidak ikut: indeks hanya dilihat di Utama.
    final kode = <String>[
      for (final w in watchlist)
        if (!isIndeks(w.ticker)) w.ticker,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            SizedBox(
              width: 220,
              child: ZyTextField(
                label: 'Cari kode',
                controller: _teks,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _buka(),
              ),
            ),
            const SizedBox(width: 8),
            ZyButton(
              label: 'Buka',
              varian: ZyButtonVarian.utama,
              onPressed: _sibuk ? null : _buka,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final k in kode)
                    ZyButton(
                      label: labelKode(k),
                      kecil: true,
                      selected: k == terpilih,
                      semanticLabel: 'Buka ${labelKode(k)}',
                      onPressed: () =>
                          ref.read(sahamTerpilihProvider.notifier).pilih(k),
                    ),
                ],
              ),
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
      ],
    );
  }
}
