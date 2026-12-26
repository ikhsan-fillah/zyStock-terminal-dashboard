/// Kartu lavender lima tahap (artboard 25).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/seluler/analisa_otomatis.dart';
import '../../data/models/permintaan_analisa.dart';
import '../../data/seluler/providers_seluler.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'data_permintaan_hp.dart';
import 'komponen_permintaan_hp.dart';

const List<String> _judul = [
  'Antre',
  'Mengambil data',
  'Claude menganalisa',
  'Memeriksa dan menyimpan',
  'Selesai',
];

/// Judul kartu untuk langkah [kini] permintaan server.
String judulKemajuan(int kini) => switch (kini) {
  0 => 'Menunggu antrean',
  2 => 'Claude sedang menganalisa',
  _ => _judul[kini],
};

/// Kemajuan satu permintaan yang antre atau berjalan.
class KartuKemajuanAnalisa extends ConsumerWidget {
  /// Membuat kartu.
  const KartuKemajuanAnalisa(this.p, {super.key});

  /// Permintaan.
  final PermintaanAnalisa p;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kini = langkahPermintaan(p);
    final diberitahu =
        ref.watch(pengaturanSelulerProvider)?.analisaDitunggu.contains(p.id) ??
        false;
    final keterangan = [
      'menunggu server mengambil',
      'harga, teknikal, ML, broker',
      'arah, zona entry, SL, TP, keyakinan',
      'tick IDX, urutan level, baris baru',
      diberitahu ? 'notifikasi dikirim' : 'analisa tampil di sini',
    ];
    TextStyle gaya(double ukuran, [FontWeight berat = FontWeight.w700]) =>
        HurufSeluler.isi(ukuran, berat: berat, warna: WarnaSeluler.dasar);
    return Semantics(
      liveRegion: true,
      child: KartuSeluler(
        warna: WarnaSeluler.lavender,
        radius: BentukSeluler.radiusHero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Analisa baru ${p.ticker}', style: gaya(15)),
                WaktuBerjalan(
                  p.dibuat,
                  bangun: (t) => TagSeluler(
                    t,
                    latar: WarnaSeluler.dasar,
                    warna: WarnaSeluler.teks,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              judulKemajuan(kini),
              style: HurufSeluler.judul(28, warna: WarnaSeluler.dasar),
            ),
            const SizedBox(height: 14),
            Semantics(
              label: 'Tahap ${kini + 1} dari ${_judul.length}',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: (kini + 0.6) / _judul.length,
                  minHeight: 8,
                  color: WarnaSeluler.dasar,
                  backgroundColor: WarnaSeluler.garisDiLavender,
                ),
              ),
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < _judul.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Semantics(
                  label:
                      '${_judul[i]}, '
                      '${i < kini
                          ? 'selesai'
                          : i == kini
                          ? 'sedang dikerjakan'
                          : 'belum'}',
                  excludeSemantics: true,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Bulatan(
                        nomor: i + 1,
                        selesai: i < kini,
                        kini: i == kini,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _judul[i],
                              style: gaya(
                                15,
                                i == kini ? FontWeight.w800 : FontWeight.w700,
                              ),
                            ),
                            Text(
                              keterangan[i],
                              style: gaya(13, FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Text(
              'Biasanya selesai $perkiraanAnalisa. '
              '${diberitahu ? 'Kamu boleh menutup app; notifikasi muncul saat selesai.' : 'Kamu boleh pindah halaman.'}',
              style: gaya(14, FontWeight.w600),
            ),
            if (p.status == StatusPermintaan.antre) ...[
              const SizedBox(height: 12),
              TombolPil(
                label: 'Batalkan',
                latar: WarnaSeluler.dasar,
                teks: WarnaSeluler.lavender,
                onTekan: () => ref
                    .read(permintaanAnalisaProvider.notifier)
                    .batalkan(p.id)
                    .catchError((Object _) {}),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Bulatan extends StatelessWidget {
  const _Bulatan({
    required this.nomor,
    required this.selesai,
    required this.kini,
  });

  final int nomor;
  final bool selesai;
  final bool kini;

  @override
  Widget build(BuildContext context) => Container(
    width: 28,
    height: 28,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: selesai ? WarnaSeluler.dasar : null,
      border: selesai
          ? null
          : Border.all(color: WarnaSeluler.dasar, width: kini ? 6 : 1.5),
    ),
    child: selesai
        ? const IkonSeluler(
            JenisIkon.centang,
            ukuran: 16,
            warna: WarnaSeluler.lavender,
          )
        : kini
        ? null
        : Text(
            '$nomor',
            textScaler: TextScaler.noScaling,
            style: HurufSeluler.isi(
              13,
              berat: FontWeight.w800,
              warna: WarnaSeluler.dasar,
            ),
          ),
  );
}
