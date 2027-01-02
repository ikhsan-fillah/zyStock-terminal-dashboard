/// Riwayat chat di HP (CP23 sampai CP27, GB2, GB5).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/chat/teks_tampilan_chat.dart';
import '../../core/chat_hp/tampilan_chat_hp.dart';
import '../../core/format/format_angka.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'data_chat_hp.dart';
import 'geser_baris_hp.dart';
import 'isi_chat_hp.dart';
import 'komponen_ihsg.dart' show teksBesar;
import 'lembar_seluler.dart';
import 'pesan_seluler.dart';
import 'rute_seluler.dart';

const String _gagalHapus = 'Chat tidak terhapus. Coba lagi.';

/// Layar Riwayat. Saat ditutup mengembalikan id chat yang dipilih.
class LayarRiwayatChatHp extends ConsumerStatefulWidget {
  /// Membuat layar.
  const LayarRiwayatChatHp({super.key});

  @override
  ConsumerState<LayarRiwayatChatHp> createState() => _RiwayatState();
}

class _RiwayatState extends ConsumerState<LayarRiwayatChatHp> {
  late final ChatHpNotifier _chat;

  /// Kode yang disaring; null berarti "Semua".
  String? _saring;

  @override
  void initState() {
    super.initState();
    _chat = ref.read(chatHpHpProvider.notifier)..layarDibuka();
  }

  @override
  void dispose() {
    _chat.layarDitutup();
    super.dispose();
  }

  void _kembali([String? chatId]) =>
      context.canPop() ? context.pop(chatId) : context.go(rutChatSeluler);

  void _hapus(String id) {
    // Diambil sekarang: pesan dan urungkan tetap ada walau layar ditutup.
    final pesan = PesanSeluler.dari(context);
    final chat = _chat;
    chat.hapusChat(id, onGagal: () => pesan.tampilkan(_gagalHapus));
    pesan.tampilkan(
      'Chat dihapus',
      aksi: 'Urungkan',
      onAksi: () => chat.urungkanHapus(id),
    );
  }

  Future<void> _hapusSemua(int jumlah) async {
    final pesan = PesanSeluler.dari(context);
    final jadi = await bukaLembarSeluler<bool>(
      context,
      builder: (_) => _LembarHapusSemua(jumlah),
    );
    if (jadi != true) return;
    await _chat.hapusSemua(onGagal: () => pesan.tampilkan(_gagalHapus));
  }

  @override
  Widget build(BuildContext context) {
    final keadaan = ref.watch(chatHpHpProvider);
    final baris = susunRiwayatHp(keadaan.daftar);
    final kode = <String>{for (final b in baris) b.kode};
    // Kode yang sudah tidak ada barisnya kembali ke "Semua".
    final saring = kode.contains(_saring) ? _saring : null;
    final tampil = [
      for (final b in baris)
        if (saring == null || b.kode == saring) b,
    ];
    final catatan = HurufSeluler.isi(13, warna: WarnaSeluler.teks3);

    Widget chip(String label, String? nilai) => ChipPil(
      label: label,
      semantik: 'Saring $label',
      terpilih: saring == nilai,
      latarTerpilih: WarnaSeluler.teks,
      onTekan: () => setState(() => _saring = nilai),
    );

    return Scaffold(
      backgroundColor: WarnaSeluler.dasar,
      body: SafeArea(
        child: Column(
          children: [
            _kepala(baris.length),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                children: [
                  if (keadaan.offline) ...[
                    const KartuKeadaanChatHp(
                      judul: 'HP sedang offline',
                      isi:
                          'Chat lama tetap bisa dibaca. Pertanyaan baru bisa '
                          'dikirim setelah HP tersambung lagi.',
                    ),
                    const SizedBox(height: 18),
                  ],
                  if (baris.isEmpty)
                    _kosong()
                  else ...[
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        chip('Semua', null),
                        for (final k in kode) chip(labelKodeChat(k), k),
                      ],
                    ),
                    const SizedBox(height: 18),
                    for (final b in tampil)
                      GeserBaris(
                        key: ValueKey(b.chatId),
                        label: 'Hapus',
                        ikon: JenisIkon.sampah,
                        warnaJadi: WarnaSeluler.turun,
                        keluar: true,
                        onJadi: () => _hapus(b.chatId),
                        child: _BarisRiwayat(
                          b,
                          onBuka: () => _kembali(b.chatId),
                          onHapus: () => _hapus(b.chatId),
                        ),
                      ),
                    const SizedBox(height: 18),
                    Text(
                      'Geser baris ke kiri atau ketuk ikon hapus. Chat baru '
                      'terhapus dari server setelah tombol Urungkan hilang, '
                      '5 detik.',
                      style: catatan,
                    ),
                  ],
                  const SizedBox(height: 18),
                  Text(
                    'Chat dari HP juga muncul di riwayat laptop. Chat yang '
                    'dibuat di laptop tidak dikirim ke HP. Chat di HP dihapus '
                    'otomatis 30 hari sejak pertanyaan terakhirnya.', // (U)
                    style: catatan,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kepala(int jumlah) {
    final skala = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Row(
        children: [
          TombolBulat(
            ikon: JenisIkon.kembali,
            label: 'Kembali ke chat',
            latar: Colors.transparent,
            onTekan: _kembali,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                'Riwayat',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textScaler: skala,
                style: HurufSeluler.judul(28, warna: WarnaSeluler.teks),
              ),
            ),
          ),
          if (jumlah > 0)
            TextButton(
              onPressed: () => unawaited(_hapusSemua(jumlah)),
              style: TextButton.styleFrom(
                foregroundColor: WarnaSeluler.turun,
                minimumSize: const Size.square(BentukSeluler.sentuhMinimum),
              ),
              child: Text(
                'Hapus semua',
                textScaler: skala,
                style: HurufSeluler.isi(14, berat: FontWeight.w700),
              ),
            ),
        ],
      ),
    );
  }

  Widget _kosong() => Padding(
    padding: const EdgeInsets.fromLTRB(4, 40, 4, 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Belum ada chat',
          style: HurufSeluler.judul(36, warna: WarnaSeluler.teks, tinggi: 1),
        ),
        const SizedBox(height: 16),
        Text(
          'Pertanyaan yang kamu kirim dari HP tersimpan di sini.',
          style: HurufSeluler.isi(16, warna: WarnaSeluler.teks2),
        ),
        const SizedBox(height: 16),
        TombolPil(
          label: 'Tanya Claude',
          latar: WarnaSeluler.ungu,
          onTekan: _kembali,
        ),
      ],
    ),
  );
}

/// Satu chat di daftar: kode, pertanyaan, keterangan, dan ikon hapus (GB5).
class _BarisRiwayat extends StatelessWidget {
  const _BarisRiwayat(
    this.baris, {
    required this.onBuka,
    required this.onHapus,
  });

  final BarisRiwayatHp baris;
  final VoidCallback onBuka;
  final VoidCallback onHapus;

  @override
  Widget build(BuildContext context) {
    final umum = baris.kode == kodeChatUmum;
    final kode = Text(
      labelKodeChat(baris.kode),
      style: HurufSeluler.judul(
        22,
        warna: umum ? WarnaSeluler.teks2 : WarnaSeluler.teks,
        tinggi: 1.2,
      ),
    );
    final isi = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          baris.judul,
          maxLines: teksBesar(context) ? 4 : 2,
          overflow: TextOverflow.ellipsis,
          style: HurufSeluler.isi(
            16,
            berat: FontWeight.w700,
            warna: WarnaSeluler.teks,
            tinggi: 1.35,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          baris.rincian.isEmpty ? teksKosong : baris.rincian,
          style: HurufSeluler.isi(
            13,
            berat: FontWeight.w600,
            warna: baris.aktif ? WarnaSeluler.unguTerang : WarnaSeluler.teks3,
          ),
        ),
      ],
    );
    return Container(
      // Berlatar penuh supaya panel geser tidak tembus.
      color: WarnaSeluler.dasar,
      child: Container(
        constraints: const BoxConstraints(minHeight: 92),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: WarnaSeluler.garis)),
        ),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: onBuka,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(4, 14, 0, 14),
                  child: teksBesar(context)
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [kode, isi],
                        )
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 82,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: kode,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(child: isi),
                          ],
                        ),
                ),
              ),
            ),
            TombolBulat(
              ikon: JenisIkon.sampah,
              label: 'Hapus chat ${baris.judul}',
              latar: Colors.transparent,
              onTekan: onHapus,
            ),
          ],
        ),
      ),
    );
  }
}

/// CP25: konfirmasi "Hapus semua".
class _LembarHapusSemua extends StatelessWidget {
  const _LembarHapusSemua(this.jumlah);

  final int jumlah;

  Widget _batal(BuildContext context) => TombolPil(
    label: 'Batal',
    latar: WarnaSeluler.permukaan3,
    teks: WarnaSeluler.teks,
    lebarPenuh: true,
    onTekan: () => Navigator.of(context).pop(false),
  );

  Widget _ya(BuildContext context) => TombolPil(
    label: 'Hapus',
    latar: WarnaSeluler.turun,
    lebarPenuh: true,
    onTekan: () => Navigator.of(context).pop(true),
  );

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Hapus ${formatInt(jumlah)} chat?',
            style: HurufSeluler.judul(24, warna: WarnaSeluler.teks),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Terhapus dari HP dan server, tidak bisa dikembalikan. Salinan di '
          'laptop tetap ada.',
          style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
        ),
        const SizedBox(height: 16),
        // Berdampingan seperti artboard; teks sistem besar: ditumpuk.
        if (teksBesar(context)) ...[
          _batal(context),
          const SizedBox(height: 10),
          _ya(context),
        ] else
          Row(
            children: [
              Expanded(child: _batal(context)),
              const SizedBox(width: 10),
              Expanded(child: _ya(context)),
            ],
          ),
      ],
    ),
  );
}
