/// Tab Analisa. Isinya dikerjakan di A9.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/saham_terpilih.dart';
import '../../core/idx/kode_saham.dart';
import 'halaman_tab.dart';
import 'teks_saham_terpilih.dart';

/// Tab Analisa.
class LayarAnalisaSeluler extends ConsumerStatefulWidget {
  /// Membuat tab. [kode] datang dari `/analisa?kode=BBCA` (R2).
  const LayarAnalisaSeluler({this.kode, super.key});

  /// Saham yang diminta rute.
  final String? kode;

  @override
  ConsumerState<LayarAnalisaSeluler> createState() =>
      _LayarAnalisaSelulerState();
}

class _LayarAnalisaSelulerState extends ConsumerState<LayarAnalisaSeluler> {
  @override
  void initState() {
    super.initState();
    _pilih();
  }

  @override
  void didUpdateWidget(LayarAnalisaSeluler lama) {
    super.didUpdateWidget(lama);
    if (lama.kode != widget.kode) _pilih();
  }

  /// Ditunda satu frame: provider tidak boleh diubah selagi membangun.
  void _pilih() {
    final hasil = validasiKode(widget.kode ?? '');
    if (hasil is! KodeValid) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(sahamTerpilihProvider.notifier).pilih(hasil.kode);
    });
  }

  @override
  Widget build(BuildContext context) => HalamanTab(
    judul: 'Analisa',
    keterangan: teksSahamTerpilih(ref),
    bagian: const [
      KartuBelumDikerjakan('Isi tab Analisa dikerjakan di tahap A9.'),
    ],
  );
}
