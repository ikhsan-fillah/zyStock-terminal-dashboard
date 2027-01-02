import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/status/freshness_status.dart';
import '../../core/watchlist/keadaan_backfill.dart';
import '../../core/watchlist/riwayat.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_text.dart';
import '../utama/data_utama.dart';
import 'data_watchlist.dart';

/// Keadaan saham yang riwayatnya belum cukup (kurang dari [minimumBarRiwayat]
/// bar): menunggu data, tidak ada di Yahoo, atau riwayat pendek. Dipakai di
/// panel chart dan ML.
///
/// Riwayat diambil otomatis oleh job server (sql/022); aplikasi hanya membaca
/// catatannya dan memuat ulang selama menunggu. Bila percobaan habis, tombol
/// menyalin kalimat permintaan backfill sebagai jalan manual (Q4). Aplikasi
/// TIDAK memanggil ingest.
class BelumAdaRiwayat extends ConsumerStatefulWidget {
  /// Membuat keadaan untuk [kode].
  const BelumAdaRiwayat({required this.kode, super.key});

  /// Kode saham, mis. `BBRI`.
  final String kode;

  @override
  ConsumerState<BelumAdaRiwayat> createState() => _BelumAdaRiwayatState();
}

class _BelumAdaRiwayatState extends ConsumerState<BelumAdaRiwayat> {
  bool _tersalin = false;
  String? _galat;

  Future<void> _salin() async {
    try {
      await Clipboard.setData(
        ClipboardData(text: bangunKalimatBackfill(widget.kode)),
      );
      if (!mounted) return;
      setState(() {
        _tersalin = true;
        _galat = null;
      });
    } on PlatformException {
      if (!mounted) return;
      setState(() => _galat = 'Gagal menyalin ke clipboard. Coba lagi.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final kode = widget.kode;
    final catatan = ref.watch(statusBackfillProvider(kode));
    // Jumlah bar ditentukan sama seperti [statusRiwayatProvider].
    final nBars =
        ref.watch(kesegaranProvider(kode)).value?.nBars ??
        ref.watch(barUtamaProvider(kode)).value?.length;

    // Galat muat ulang tidak menghapus catatan yang sudah pernah terbaca.
    if (!catatan.hasValue) {
      return catatan.hasError
          ? _isi(
              const ZyEmptyState(
                judul: 'STATUS BACKFILL GAGAL DIBACA',
                penjelasan:
                    'Catatan pengambilan riwayat tidak bisa dibaca dari '
                    'database.',
                tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
              ),
              denganTombol: true,
            )
          : const Padding(
              padding: EdgeInsets.all(4),
              child: Text('Memuat status backfill…', style: ZyText.catatan),
            );
    }

    final keadaan = keadaanBackfill(
      percobaan: catatan.value?.percobaan,
      nBars: nBars,
    );
    switch (keadaan) {
      case null:
        return const SizedBox.shrink();
      case KeadaanBackfill.menunggu:
        ref.watch(muatUlangBackfillProvider(kode));
        return _isi(
          const ZyEmptyState(
            judul: 'MENUNGGU DATA',
            penjelasan:
                'Riwayat sedang diambil otomatis, biasanya beberapa menit.',
            status: FreshnessStatus.kosong,
          ),
        );
      case KeadaanBackfill.tidakAdaDiYahoo:
        return _isi(
          const ZyEmptyState(
            judul: 'TIDAK ADA DATA DI YAHOO',
            penjelasan: 'Periksa kodenya. Keluarkan dari watchlist bila salah.',
            status: FreshnessStatus.kosong,
          ),
          denganTombol: true,
        );
      case KeadaanBackfill.riwayatPendek:
        return _isi(
          ZyEmptyState(
            judul: 'RIWAYAT PENDEK',
            penjelasan: 'Saham ini baru punya $nBars bar (misalnya IPO baru).',
            status: FreshnessStatus.sebagian,
          ),
          denganTombol: true,
        );
    }
  }

  Widget _isi(Widget kotak, {bool denganTombol = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        kotak,
        if (denganTombol) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: ZyButton(
              label: _tersalin ? 'Tersalin ✓' : 'Salin permintaan backfill',
              semanticLabel:
                  'Salin permintaan backfill riwayat ${widget.kode} ke '
                  'clipboard',
              onPressed: _salin,
            ),
          ),
          if (_galat != null) ...[
            const SizedBox(height: 4),
            Text(_galat!, style: ZyText.catatan),
          ],
        ],
      ],
    );
  }
}
