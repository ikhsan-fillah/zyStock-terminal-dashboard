/// Peringatan saat aplikasi ditutup ketika analisa versi B berjalan (B5 butir
/// 3, G12).
///
/// USULAN (laporan B0 bagian 5 nomor 6): memakai
/// `AppLifecycleListener.onExitRequested` bawaan Flutter, tanpa paket baru.
/// PERLU DICEK: perilaku tombol tutup jendela pada `.exe` sungguhan diuji di
/// B6. Proses yang dimatikan paksa (mis. Task Manager) tidak melewati sini.
library;

import 'dart:ui' show AppExitResponse;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../ui/komponen/zy_button.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import 'analisa_b_notifier.dart';
import 'analisa_naik_notifier.dart';
import 'keadaan_analisa_b.dart';
import 'keadaan_analisa_naik.dart';
import 'kunci_batch_analisa_b.dart';

/// Menahan permintaan keluar selama analisa berjalan.
class PenjagaKeluarAnalisaB extends ConsumerStatefulWidget {
  /// Membuat penjaga. [konteksDialog] memberi konteks di bawah Navigator;
  /// bila tidak diisi dipakai konteks widget ini.
  const PenjagaKeluarAnalisaB({
    required this.child,
    this.konteksDialog,
    this.sebelumKeluar,
    super.key,
  });

  /// Isi aplikasi.
  final Widget child;

  /// Konteks untuk menampilkan dialog.
  final BuildContext? Function()? konteksDialog;

  /// Dipanggil hanya sesudah keluar app dipastikan, mis. menghentikan chat
  /// (CH5). Tidak dipanggil bila pengguna batal keluar.
  final Future<void> Function()? sebelumKeluar;

  @override
  ConsumerState<PenjagaKeluarAnalisaB> createState() =>
      _PenjagaKeluarAnalisaBState();
}

class _PenjagaKeluarAnalisaBState extends ConsumerState<PenjagaKeluarAnalisaB> {
  late final AppLifecycleListener _pendengar;
  bool _menanya = false;

  @override
  void initState() {
    super.initState();
    _pendengar = AppLifecycleListener(onExitRequested: _mintaKeluar);
  }

  @override
  void dispose() {
    _pendengar.dispose();
    super.dispose();
  }

  Future<AppExitResponse> _keluar() async {
    try {
      await widget.sebelumKeluar?.call();
    } on Object {
      // Pengguna sudah memilih keluar; gagal membereskan tidak menahannya.
    }
    return AppExitResponse.exit;
  }

  Future<AppExitResponse> _mintaKeluar() async {
    // Analisa tunggal berjalan, putaran naik tinggi berjalan (termasuk jeda
    // antar saham), atau hasil putaran menunggu dipilih (akan terbuang).
    final naik = ref.read(analisaNaikProvider);
    final hasilMenunggu = naik is NaikHasil && naik.fase == FaseNaik.memilih;
    // Memilih kandidat memegang kunci batch tetapi belum menjalankan apa pun
    // dan tidak ada yang terbuang, jadi tidak dihitung berjalan.
    final berjalan =
        ref.read(analisaBProvider) is AnalisaBBerjalan ||
        (ref.read(kunciBatchAnalisaBProvider) && naik is! NaikPilih);
    if (!berjalan && !hasilMenunggu) return _keluar();
    // Tombol tutup ditekan lagi selagi dialog terbuka: tetap menunggu.
    if (_menanya) return AppExitResponse.cancel;
    final konteks = widget.konteksDialog == null
        ? context
        : widget.konteksDialog!();
    // Tanpa tempat bertanya, analisa tidak dibatalkan tanpa persetujuan.
    if (konteks == null || !konteks.mounted) return AppExitResponse.cancel;
    final alur = ref.read(analisaBProvider.notifier);
    _menanya = true;
    try {
      final keluar = await showDialog<bool>(
        context: konteks,
        barrierDismissible: false,
        builder: (_) =>
            _DialogKeluar(hasilMenunggu: berjalan ? null : naik.mode),
      );
      if (keluar != true) return AppExitResponse.cancel;
      try {
        // G12: bunuh proses claude; hasil yang dibatalkan tidak disimpan.
        ref.read(analisaNaikProvider.notifier).batal();
        await alur.hentikanSemua();
      } on Object {
        // Pengguna sudah memilih keluar; gagal menghentikan tidak menahannya.
      }
      return await _keluar();
    } finally {
      _menanya = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _DialogKeluar extends StatelessWidget {
  const _DialogKeluar({this.hasilMenunggu});

  /// Terisi bila tidak ada analisa berjalan, hanya hasil putaran ini yang belum
  /// dipilih dan akan terbuang.
  final ModePutaran? hasilMenunggu;

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: ZyColors.bg1,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(6),
      side: const BorderSide(color: ZyColors.lineControl),
    ),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Keluar dari zyStock?', style: ZyText.judulIsi),
            const SizedBox(height: 8),
            Text(switch (hasilMenunggu) {
              ModePutaran.naik =>
                'Hasil analisa naik tinggi belum disimpan; keluar akan '
                    'membuangnya.',
              ModePutaran.keputusan =>
                'Hasil Keputusan Claude belum disimpan; keluar akan '
                    'membuangnya.',
              null => 'Analisa sedang berjalan; keluar akan membatalkannya.',
            }, style: ZyText.isiTabel),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ZyButton(
                  label: 'Keluar',
                  onPressed: () => Navigator.of(context).pop(true),
                ),
                const SizedBox(width: 8),
                ZyButton(
                  label: 'Tetap buka',
                  varian: ZyButtonVarian.utama,
                  onPressed: () => Navigator.of(context).pop(false),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
