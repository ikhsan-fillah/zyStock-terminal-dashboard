/// Ringkasan malam (artboard 9): maksimum 10 terakhir yang disimpan di HP.
///
/// Angka 0 berarti sudah dihitung dan memang tidak ada; "-" berarti belum bisa
/// dihitung (aturan d).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/seluler/jadwal_ringkasan.dart';
import '../../core/seluler/ambang_mendekati.dart';
import '../../core/config/app_config.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/seluler/ringkasan_malam.dart';
import '../../core/seluler/teks_ringkasan.dart';
import '../../core/seluler/waktu_wib.dart';
import '../../core/status/freshness_status.dart';
import '../../data/repositories/providers.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'keadaan_notifikasi.dart';
import 'komponen_notifikasi.dart';
import 'komponen_analisa_hp.dart';
import 'rute_seluler.dart';

/// Layar Ringkasan malam.
class LayarRingkasan extends ConsumerStatefulWidget {
  /// Membuat layar.
  const LayarRingkasan({super.key});

  @override
  ConsumerState<LayarRingkasan> createState() => _LayarRingkasanState();
}

class _LayarRingkasanState extends ConsumerState<LayarRingkasan> {
  /// Tanggal yang dipilih; null mengikuti yang terbaru.
  DateTime? _pilihan;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(notifikasiProvider.notifier).muat();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Ringkasan baru masuk: kembali ke yang terbaru, bukan pilihan lama.
    ref.listen(
      notifikasiProvider.select((k) => k.riwayat.firstOrNull?.tanggal),
      (_, _) => setState(() => _pilihan = null),
    );
    final keadaan = ref.watch(notifikasiProvider);
    final riwayat = keadaan.riwayat;
    final contoh = ref.watch(appConfigProvider).mode == ModeData.sample;
    final dipilih =
        riwayat.where((r) => r.tanggal == _pilihan).firstOrNull ??
        riwayat.firstOrNull;
    if (dipilih != null &&
        dipilih.tanggal == riwayat.first.tanggal &&
        keadaan.belumDibaca) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref
            .read(notifikasiProvider.notifier)
            .tandaiDibaca(riwayat.first.tanggal);
      });
    }
    final media = MediaQuery.of(context);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          BentukSeluler.tepi,
          4,
          BentukSeluler.tepi,
          media.padding.bottom + BentukSeluler.tepi,
        ),
        children: [
          KepalaLayar(
            'Ringkasan malam',
            aksi: TombolBulat(
              ikon: JenisIkon.gigi,
              label: 'Pengaturan',
              onTekan: () => context.push(rutPengaturanSeluler),
            ),
          ),
          if (contoh) ...[
            const SizedBox(height: 8),
            const Align(
              alignment: Alignment.centerLeft,
              child: TagSeluler('Data contoh'),
            ),
          ],
          if (keadaan.izinDitolak) ...[
            const SizedBox(height: 16),
            const BannerIzinMati(),
          ],
          if (!keadaan.induk && !contoh) ...[
            const SizedBox(height: 16),
            const _KartuMati(),
          ],
          if (dipilih == null) ...[
            const SizedBox(height: 16),
            const _KartuKosong(),
          ] else ...[
            const SizedBox(height: 16),
            _PilihTanggal(
              riwayat: riwayat,
              dipilih: dipilih.tanggal,
              onPilih: (t) => setState(() => _pilihan = t),
            ),
            const SizedBox(height: 20),
            _KartuUtama(dipilih),
            ..._bagian(dipilih),
            if (dipilih.tampilKesegaran) ...[
              const SizedBox(height: BentukSeluler.antarBagian),
              _KartuKesegaran(dipilih),
            ],
          ],
          const SizedBox(height: 20),
          Text(
            'Angka 0 berarti sudah dihitung dan memang tidak ada; "-" berarti '
            'belum bisa dihitung. Status dari bar harian, bukan peringatan '
            'langsung. Disimpan di HP, $maksRingkasanTersimpan ringkasan '
            'terakhir.',
            textAlign: TextAlign.center,
            style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
          ),
        ],
      ),
    );
  }

  static const Map<BagianRingkasan, String> _judul = {
    BagianRingkasan.status: 'Status level berubah',
    BagianRingkasan.mendekati: 'Mendekati level',
    BagianRingkasan.bigRitel: 'BIG atau RITEL berubah',
    BagianRingkasan.kedaluwarsaBesok: 'Analisa akan kedaluwarsa',
    BagianRingkasan.perhatian: 'Perhatian baru',
    BagianRingkasan.analisaBaru: 'Analisa baru tersimpan',
  };

  List<Widget> _bagian(RingkasanMalam r) => [
    for (final e in _judul.entries)
      if (r.bagian.containsKey(e.key)) ...[
        const SizedBox(height: BentukSeluler.antarBagian),
        _Bagian(
          // JR9: ambang saat ringkasan itu disusun.
          judul: e.key == BagianRingkasan.mendekati
              ? '${e.value}, ${teksAmbang(r.ambang)} atau kurang'
              : e.value,
          jenis: e.key,
          isi: r.bagian[e.key],
        ),
      ],
  ];
}

class _PilihTanggal extends StatelessWidget {
  const _PilihTanggal({
    required this.riwayat,
    required this.dipilih,
    required this.onPilih,
  });

  final List<RingkasanMalam> riwayat;
  final DateTime dipilih;
  final ValueChanged<DateTime> onPilih;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final r in riwayat)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _chip(r.tanggal, r.tanggal == dipilih),
          ),
      ],
    ),
  );

  Widget _chip(DateTime t, bool aktif) {
    final warna = aktif ? WarnaSeluler.dasar : WarnaSeluler.teks;
    return Semantics(
      container: true,
      button: true,
      selected: aktif,
      label: 'Ringkasan ${tanggalData(t)}',
      excludeSemantics: true,
      onTap: () => onPilih(t),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onPilih(t),
        child: Container(
          constraints: const BoxConstraints(minWidth: 64, minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: aktif ? WarnaSeluler.lavender : WarnaSeluler.permukaan,
            borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                namaHariSingkat(t),
                style: HurufSeluler.isi(
                  13,
                  berat: FontWeight.w600,
                  warna: warna,
                ),
              ),
              Text('${t.day}', style: HurufSeluler.judul(17, warna: warna)),
            ],
          ),
        ),
      ),
    );
  }
}

class _KartuUtama extends StatelessWidget {
  const _KartuUtama(this.r);

  final RingkasanMalam r;

  @override
  Widget build(BuildContext context) {
    final hari = tanggalBursaPanjang(r.tanggal).split(',').first;
    final judul = r.jumlahHal > 0
        ? '${r.jumlahHal} hal perlu kamu lihat'
        : judulRingkasan(r);
    return KartuSeluler(
      warna: WarnaSeluler.kunyit,
      radius: BentukSeluler.radiusHero,
      isi: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Disusun ${jamWib(r.disusunPada)} WIB',
                style: HurufSeluler.isi(
                  15,
                  berat: FontWeight.w600,
                  warna: WarnaSeluler.dasar,
                ),
              ),
              TagSeluler(
                '$hari malam',
                latar: WarnaSeluler.dasar,
                warna: WarnaSeluler.teks,
                depan: const IkonSeluler(
                  JenisIkon.bulan,
                  ukuran: 14,
                  warna: WarnaSeluler.teks,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Semantics(
            header: true,
            child: Text(
              judul,
              style: HurufSeluler.judul(40, warna: WarnaSeluler.dasar),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            pengantarRingkasan(r),
            style: HurufSeluler.isi(15, warna: WarnaSeluler.dasar),
          ),
        ],
      ),
    );
  }
}

class _Bagian extends ConsumerWidget {
  const _Bagian({required this.judul, required this.jenis, required this.isi});

  final String judul;
  final BagianRingkasan jenis;
  final List<ButirRingkasan>? isi;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jumlah = isi?.length;
    final catatan = jumlah == null
        ? 'Belum bisa dihitung malam itu.'
        : jumlah == 0
        ? 'Tidak ada malam ini.'
        : null;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 56,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.topCenter,
            child: Text(
              jumlah == null ? '-' : '$jumlah',
              style: HurufSeluler.judul(
                56,
                warna: (jumlah ?? 0) > 0
                    ? WarnaSeluler.teks
                    : WarnaSeluler.teks3,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(judul, style: HurufSeluler.isi(17, berat: FontWeight.w700)),
              if (catatan != null) ...[
                const SizedBox(height: 6),
                Text(
                  catatan,
                  style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
                ),
              ],
              for (final b in isi ?? const <ButirRingkasan>[]) ...[
                const SizedBox(height: 8),
                _KartuButir(
                  jenis: jenis,
                  butir: b,
                  onTekan: () => bukaRincian(context, ref, b.kode),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _KartuButir extends StatelessWidget {
  const _KartuButir({
    required this.jenis,
    required this.butir,
    required this.onTekan,
  });

  final BagianRingkasan jenis;
  final ButirRingkasan butir;
  final VoidCallback onTekan;

  Widget _keterangan(String teks) =>
      Text(teks, style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2));

  Widget? get _isi => switch (jenis) {
    BagianRingkasan.status => Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        TagSeluler(namaStatusPendek(butir.dari)),
        Semantics(
          label: 'menjadi',
          child: const IkonSeluler(
            JenisIkon.menuju,
            ukuran: 18,
            warna: WarnaSeluler.teks2,
          ),
        ),
        TagSeluler(
          namaStatusPendek(butir.ke),
          latar: butir.perluKeputusan
              ? WarnaSeluler.kunyit
              : WarnaSeluler.permukaan2,
          warna: butir.perluKeputusan ? WarnaSeluler.dasar : WarnaSeluler.teks,
        ),
        if (butir.perluKeputusan) _keterangan('perlu keputusan'),
      ],
    ),
    BagianRingkasan.mendekati => _keterangan(kalimatMendekati(butir)),
    BagianRingkasan.bigRitel => _keterangan('${kalimatBroker(butir)}, saham B'),
    BagianRingkasan.kedaluwarsaBesok => _keterangan(
      'Zona entry belum tersentuh; bar berikutnya penentu.',
    ),
    BagianRingkasan.perhatian => _keterangan(butir.perhatian?.teks ?? '-'),
    BagianRingkasan.analisaBaru || BagianRingkasan.kesegaran => null,
  };

  Widget? get _tag {
    if (jenis == BagianRingkasan.mendekati && butir.level != null) {
      return TagSeluler(
        butir.level!,
        latar: WarnaSeluler.lavender,
        warna: WarnaSeluler.dasar,
      );
    }
    if (jenis != BagianRingkasan.bigRitel) return null;
    // Aturan f: ikon dan teks, bukan hanya warna.
    final akum = butir.arah == ArahKelompok.akum;
    final warna = akum ? WarnaSeluler.naik : WarnaSeluler.turun;
    return TagSeluler(
      akum ? 'Akum' : 'Dist',
      warna: warna,
      depan: IkonSeluler(
        akum ? JenisIkon.trenNaik : JenisIkon.trenTurun,
        ukuran: 14,
        warna: warna,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isi = _isi;
    final tag = _tag;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTekan,
          child: KartuSeluler(
            isi: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(butir.kode, style: HurufSeluler.judul(22)),
                    ?tag,
                  ],
                ),
                if (isi != null) ...[const SizedBox(height: 8), isi],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _KartuKesegaran extends StatelessWidget {
  const _KartuKesegaran(this.r);

  final RingkasanMalam r;

  static Color _warna(FreshnessStatus s) => switch (s) {
    FreshnessStatus.segar => WarnaSeluler.naik,
    FreshnessStatus.sebagian => WarnaSeluler.kunyit,
    FreshnessStatus.basi => WarnaSeluler.turun,
    FreshnessStatus.kosong || FreshnessStatus.dimatikan => WarnaSeluler.teks3,
  };

  Widget _baris(FreshnessStatus s, String teks) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      BentukStatus(s, warna: _warna(s)),
      const SizedBox(width: 8),
      Flexible(
        child: Text(teks, style: HurufSeluler.isi(15, berat: FontWeight.w600)),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final k = r.kesegaran;
    final belum = kalimatBelumMasuk(r);
    return KartuSeluler(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Kesegaran data', style: HurufSeluler.judul(20)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 20,
            runSpacing: 10,
            children: [
              _baris(k.harga, 'Harga ${k.harga.name}'),
              _baris(k.statusSwing, 'Status swing ${k.statusSwing.name}'),
              _baris(k.broker, kalimatBrokerMasuk(k) ?? 'Broker kosong'),
            ],
          ),
          if (belum != null) ...[
            const SizedBox(height: 12),
            Text(
              '$belum.',
              style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
            ),
          ],
        ],
      ),
    );
  }
}

class _KartuMati extends StatelessWidget {
  const _KartuMati();

  @override
  Widget build(BuildContext context) => KartuSeluler(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Ringkasan malam mati',
          style: HurufSeluler.isi(17, berat: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          'Nyalakan di Pengaturan supaya dibuat tiap malam bursa.',
          style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
        ),
        const SizedBox(height: 12),
        TombolPil(
          label: 'Buka Pengaturan',
          tinggi: BentukSeluler.sentuhMinimum,
          onTekan: () => context.push(rutPengaturanSeluler),
        ),
      ],
    ),
  );
}

class _KartuKosong extends ConsumerWidget {
  const _KartuKosong();

  @override
  Widget build(BuildContext context, WidgetRef ref) => KartuSeluler(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('-', style: HurufSeluler.judul(32)),
        const SizedBox(height: 8),
        Text(
          'Belum ada ringkasan.',
          style: HurufSeluler.isi(17, berat: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          'Dibuat sesudah '
          '${teksJam(ref.watch(notifikasiProvider).jamRingkasan)} WIB pada '
          'hari bursa, dan butuh koneksi.',
          style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
        ),
      ],
    ),
  );
}
