import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/providers.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_text_field.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../../bersama/saham_terpilih.dart';
import '../utama/data_utama.dart';
import 'tambah_watchlist.dart';

/// Kolom input kode untuk menambah saham ke watchlist (tombol "+ Tambah").
/// Menampilkan pesan galat (validasi, jaringan, RLS) di bawah kolom. Setelah
/// berhasil, daftar dimuat ulang, saham baru dipilih, dan [onSelesai] dipanggil.
class FormTambahWatchlist extends ConsumerStatefulWidget {
  /// Membuat form. [onSelesai] menutup form (berhasil atau dibatalkan).
  const FormTambahWatchlist({
    required this.onSelesai,
    this.syaratRiwayatCukup = false,
    super.key,
  });

  /// Detail (N4): kode yang masih backfill ditolak.
  final bool syaratRiwayatCukup;

  /// Dipanggil saat form harus ditutup.
  final VoidCallback onSelesai;

  @override
  ConsumerState<FormTambahWatchlist> createState() => _FormTambahState();
}

class _FormTambahState extends ConsumerState<FormTambahWatchlist> {
  final _pengendali = TextEditingController();
  String? _galat;
  bool _sibuk = false;

  @override
  void dispose() {
    _pengendali.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    if (_sibuk) return;
    // Semua yang butuh `ref` diambil sebelum await.
    final aktif = ref.read(watchlistProvider).value ?? const [];
    final harga = ref.read(hargaRepositoryProvider);
    final watchlist = ref.read(watchlistRepositoryProvider);
    setState(() {
      _sibuk = true;
      _galat = null;
    });
    try {
      final hasil = await tambahKeWatchlist(
        _pengendali.text,
        aktif: aktif,
        harga: harga,
        watchlist: watchlist,
        syaratRiwayatCukup: widget.syaratRiwayatCukup,
      );
      if (!mounted) return;
      switch (hasil) {
        case TambahBerhasil(:final kode):
          ref.invalidate(watchlistProvider);
          ref.read(sahamTerpilihProvider.notifier).pilih(kode);
          widget.onSelesai();
        case TambahDitolak(:final pesan):
          setState(() {
            _galat = pesan;
            _sibuk = false;
          });
      }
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ZyTextField(
            label: 'Kode saham (4 huruf)',
            controller: _pengendali,
            autofocus: true,
            enabled: !_sibuk,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _kirim(),
            onChanged: (_) {
              if (_galat != null) setState(() => _galat = null);
            },
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              ZyButton(
                label: _sibuk ? 'Memeriksa…' : 'Tambah',
                varian: ZyButtonVarian.utama,
                kecil: true,
                onPressed: _sibuk ? null : _kirim,
              ),
              const SizedBox(width: 6),
              ZyButton(
                label: 'Batal',
                kecil: true,
                onPressed: _sibuk ? null : widget.onSelesai,
              ),
            ],
          ),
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
