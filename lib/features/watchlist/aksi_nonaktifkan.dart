import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/idx/kode_saham.dart';
import '../../data/repositories/providers.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../shell/saham_terpilih.dart';
import '../utama/data_utama.dart';
import 'tambah_watchlist.dart';

/// Aksi mengeluarkan saham terpilih dari watchlist, dengan konfirmasi satu
/// klik. "Keluarkan" = menonaktifkan baris (`is_active = false`), bukan
/// menghapus; riwayat tetap utuh dan cron berhenti meng-ingest.
class AksiNonaktifkan extends ConsumerStatefulWidget {
  /// Membuat aksi untuk [kode] (saham dari tabel watchlist, bukan IHSG).
  const AksiNonaktifkan({required this.kode, super.key});

  /// Kode yang akan dinonaktifkan.
  final String kode;

  @override
  ConsumerState<AksiNonaktifkan> createState() => _AksiNonaktifkanState();
}

class _AksiNonaktifkanState extends ConsumerState<AksiNonaktifkan> {
  bool _konfirmasi = false;
  bool _sibuk = false;
  String? _galat;

  @override
  void didUpdateWidget(AksiNonaktifkan lama) {
    super.didUpdateWidget(lama);
    // Ganti saham terpilih: konfirmasi lama tidak berlaku untuk kode baru.
    if (lama.kode != widget.kode) {
      _konfirmasi = false;
      _galat = null;
    }
  }

  Future<void> _nonaktifkan() async {
    if (_sibuk) return;
    final kode = widget.kode;
    final repo = ref.read(watchlistRepositoryProvider);
    setState(() {
      _sibuk = true;
      _galat = null;
    });
    try {
      await repo.nonaktifkan(kode);
      if (!mounted) return;
      ref.invalidate(watchlistProvider);
      if (ref.read(sahamTerpilihProvider) == kode) {
        ref.read(sahamTerpilihProvider.notifier).pilih(kodeIhsgYahoo);
      }
      setState(() {
        _sibuk = false;
        _konfirmasi = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _galat = pesanGalatTulis(e);
        _sibuk = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final kode = widget.kode;
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!_konfirmasi)
            Align(
              alignment: Alignment.centerLeft,
              child: ZyButton(
                label: 'Keluarkan $kode',
                kecil: true,
                semanticLabel: 'Keluarkan $kode dari watchlist',
                onPressed: () => setState(() => _konfirmasi = true),
              ),
            )
          else ...[
            Text(
              'Keluarkan $kode dari watchlist? Riwayat tetap tersimpan; '
              'pengambilan data harian berhenti.',
              style: ZyText.catatan,
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                ZyButton(
                  label: _sibuk ? 'Memproses…' : 'Ya, keluarkan',
                  varian: ZyButtonVarian.utama,
                  kecil: true,
                  onPressed: _sibuk ? null : _nonaktifkan,
                ),
                const SizedBox(width: 6),
                ZyButton(
                  label: 'Batal',
                  kecil: true,
                  onPressed: _sibuk
                      ? null
                      : () => setState(() => _konfirmasi = false),
                ),
              ],
            ),
          ],
          if (_galat != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  '✕ $_galat',
                  style: ZyText.catatan.copyWith(color: ZyColors.down),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
