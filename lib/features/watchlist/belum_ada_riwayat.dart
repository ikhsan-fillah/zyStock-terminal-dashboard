import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/status/freshness_status.dart';
import '../../core/watchlist/riwayat.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/tema/zy_text.dart';

/// Keadaan "BELUM ADA RIWAYAT" untuk saham watchlist yang barunya ditambahkan
/// (kurang dari [minimumBarRiwayat] bar). Dipakai di panel chart dan ML.
/// Aplikasi tidak menebak data; tombol hanya menyalin kalimat permintaan
/// backfill untuk dibawa ke thread ML (Q4). Aplikasi TIDAK memanggil ingest.
class BelumAdaRiwayat extends StatefulWidget {
  /// Membuat keadaan untuk [kode].
  const BelumAdaRiwayat({required this.kode, super.key});

  /// Kode saham, mis. `BBRI`.
  final String kode;

  @override
  State<BelumAdaRiwayat> createState() => _BelumAdaRiwayatState();
}

class _BelumAdaRiwayatState extends State<BelumAdaRiwayat> {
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ZyEmptyState(
          judul: 'BELUM ADA RIWAYAT · ${widget.kode}',
          penjelasan:
              '${widget.kode} baru ditambahkan. Chart dan prediksi ML '
              'belum bisa ditampilkan. Aplikasi tidak menebak data yang belum '
              'ada.',
          status: FreshnessStatus.kosong,
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: ZyButton(
            label: _tersalin ? 'Tersalin ✓' : 'Salin permintaan backfill',
            semanticLabel:
                'Salin permintaan backfill riwayat ${widget.kode} ke clipboard',
            onPressed: _salin,
          ),
        ),
        if (_galat != null) ...[
          const SizedBox(height: 4),
          Text(_galat!, style: ZyText.catatan),
        ],
      ],
    );
  }
}
