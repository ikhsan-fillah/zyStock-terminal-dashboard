import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/versi_build.dart';
import '../../core/status/freshness_status.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../../bersama/data_status.dart';
import 'baris_susut.dart';
import 'item_claude_code.dart';

/// Bar status 28 px (DD28): tujuh sumber (Harga siang, Harga, ML, Broker, Berita, Analisa
/// Claude, Status swing), lalu status alat Claude Code (B5, selalu tampil) dan
/// versi di ujung kanan.
///
/// Tiap sumber: nama, simbol bentuk (● ◐ ◔ ○), kata status, dan keterangan.
/// Statusnya dari provider per sumber di `data_status.dart` (P14); memuat dan
/// galat tetap terlihat, tidak dianggap segar.
///
/// Bila tidak muat (DD29): keterangan disembunyikan dulu dari yang paling
/// kanan, lalu nama dipendekkan. Simbol dan kata status tidak pernah
/// disembunyikan; isi lengkapnya ada di tooltip.
class BarStatus extends ConsumerWidget {
  /// Membuat bar status.
  const BarStatus({super.key});

  /// Tinggi bar.
  static const double tinggi = 28;

  /// Di bawah lebar ini (piksel logis) item Claude Code tanpa keterangan dan
  /// versi Flutter pindah ke tooltip. USULAN.
  static const double lebarPenuh = 1700;

  @override
  Widget build(BuildContext context, WidgetRef ref) => LayoutBuilder(
    builder: (context, batas) => _isi(ref, lebar: batas.maxWidth),
  );

  Widget _isi(WidgetRef ref, {required double lebar}) {
    final ringkas = lebar < lebarPenuh;
    final sumber = <(String, StatusSumberAsync)>[
      ('Harga siang', ref.watch(statusSiangBarProvider)),
      ('Harga', ref.watch(statusHargaProvider)),
      ('ML', ref.watch(statusMlProvider)),
      ('Broker', ref.watch(statusBrokerProvider)),
      ('Berita', ref.watch(statusSumberBeritaProvider)),
      ('Analisa Claude', ref.watch(statusAnalisaProvider)),
      ('Status swing', ref.watch(statusSwingProvider)),
    ];
    return Container(
      height: tinggi,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        color: ZyColors.bg1,
        border: Border(top: BorderSide(color: ZyColors.line)),
      ),
      child: Row(
        children: [
          Expanded(
            // Tanpa gulir: bila nama dan status saja sudah tidak muat (jauh di
            // bawah jendela minimum), ujung kanan terpotong, bukan galat.
            child: ClipRect(
              child: BarisSusut(
                children: [
                  for (final (i, (nama, status)) in sumber.indexed) ...[
                    if (i > 0) const SizedBox(width: 20),
                    Susut(child: _NamaSumber(nama, status)),
                    _StatusSumber(nama, status),
                    if (_keterangan(status) case final teks?)
                      Susut(hilang: true, child: _KeteranganSumber(nama, teks)),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          ItemClaudeCode(ringkas: ringkas),
          const SizedBox(width: 12),
          if (ringkas)
            const Tooltip(
              message: 'Flutter $versiFlutter',
              child: Text('zyStock v$versiAplikasi', style: ZyText.angkaKecil),
            )
          else
            const Text(
              'zyStock v$versiAplikasi · Flutter $versiFlutter',
              style: ZyText.angkaKecil,
            ),
        ],
      ),
    );
  }

  /// Keterangan yang ditulis di samping status; null selama memuat atau galat,
  /// dan bila hanya mengulang kata status ("kosong").
  static String? _keterangan(StatusSumberAsync status) => status.whenOrNull(
    data: (s) => s.keterangan.toLowerCase() == s.status.label.toLowerCase()
        ? null
        : s.keterangan,
  );
}

/// Simbol, kata, dan warna satu status. Bentuk dan kata selalu ada, warna
/// hanya tambahan (aturan f).
({String simbol, String kata, Color warna}) _tanda(StatusSumberAsync status) =>
    status.when(
      loading: () => (simbol: '…', kata: 'memuat', warna: ZyColors.dim),
      error: (_, _) =>
          (simbol: '✗', kata: 'gagal dibaca', warna: ZyColors.tagNegFg),
      data: (s) => (
        simbol: s.status.ikon,
        kata: s.status.label.toLowerCase(),
        warna: switch (s.status) {
          FreshnessStatus.segar => ZyColors.up,
          FreshnessStatus.sebagian => ZyColors.warn,
          FreshnessStatus.basi => ZyColors.tagNegFg,
          FreshnessStatus.kosong => ZyColors.dim,
          FreshnessStatus.dimatikan => ZyColors.mute,
        },
      ),
    );

/// Nama satu sumber; dipendekkan hanya setelah semua keterangan disembunyikan.
class _NamaSumber extends StatelessWidget {
  const _NamaSumber(this.nama, this.status);

  final String nama;
  final StatusSumberAsync status;

  @override
  Widget build(BuildContext context) {
    final keterangan = BarStatus._keterangan(status);
    return Tooltip(
      message:
          '$nama: ${_tanda(status).kata}'
          '${keterangan == null ? '' : ' · $keterangan'}',
      child: Text(
        nama,
        key: ValueKey('sumber-$nama'),
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        style: ZyText.keterangan,
      ),
    );
  }
}

/// Simbol dan kata status; tidak pernah dipendekkan.
class _StatusSumber extends StatelessWidget {
  const _StatusSumber(this.nama, this.status);

  final String nama;
  final StatusSumberAsync status;

  @override
  Widget build(BuildContext context) {
    final t = _tanda(status);
    final separuh = t.simbol == '◐' || t.simbol == '◔';
    final lebarSimbol = separuh ? 10.3 : 7.9;
    return Padding(
      key: ValueKey('status-$nama'),
      padding: const EdgeInsets.only(left: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Lebar tetap seperti di kanvas, apa pun fonta cadangan yang
          // menggambar bentuknya.
          SizedBox(
            width: lebarSimbol,
            child: Text(
              t.simbol,
              textAlign: TextAlign.center,
              softWrap: false,
              overflow: TextOverflow.visible,
              style: ZyText.isiTabel.copyWith(
                color: t.warna,
                fontSize: separuh ? 14 : 13,
                height: 1,
              ),
            ),
          ),
          // Kata selalu mulai 15 px dari tepi kiri simbol.
          SizedBox(width: 15 - lebarSimbol),
          Text(t.kata, style: ZyText.keterangan.copyWith(color: t.warna)),
        ],
      ),
    );
  }
}

/// Keterangan satu sumber; disembunyikan bila sempit, utuh di tooltip nama.
class _KeteranganSumber extends StatelessWidget {
  const _KeteranganSumber(this.nama, this.teks);

  final String nama;
  final String teks;

  @override
  Widget build(BuildContext context) => Padding(
    key: ValueKey('ket-$nama'),
    padding: const EdgeInsets.only(left: 6),
    child: Text(
      teks,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      style: ZyText.angkaKecil,
    ),
  );
}
