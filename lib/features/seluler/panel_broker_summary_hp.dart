/// Broker summary di tab Detail (artboard 3): Semua atau Asing, lima beli dan
/// lima jual teratas dalam lot, lalu baris net.
///
/// Data dan keadaan memakai provider yang sama dengan Detail desktop. Rentang
/// hanya Latest (K18 belum diputuskan). Tidak ada bagikan atau ekspor: data
/// Stockbit hanya untuk riset pribadi.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/broker/keadaan_broker.dart';
import '../../core/broker/mode_broker.dart';
import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/seluler/broker_hp.dart';
import '../../core/seluler/tab_ihsg.dart' show teksRingkasHp;
import '../../data/models/broker_models.dart';
import '../../data/seluler/lapisan_cache.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../detail/broker/data_broker.dart';
import 'data_broker_hp.dart';
import 'komponen_ihsg.dart';

/// Judul bagian dengan tag status di kanan.
class JudulBroker extends StatelessWidget {
  /// Membuat judul.
  const JudulBroker(this.judul, {this.kanan, super.key});

  /// Judul.
  final String judul;

  /// Tag di kanan.
  final Widget? kanan;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 12,
    runSpacing: 6,
    children: [
      Semantics(
        header: true,
        child: Text(
          judul,
          style: HurufSeluler.judul(22, berat: FontWeight.w700),
        ),
      ),
      ?kanan,
    ],
  );
}

/// Pesan gagal baca data broker (tidak disimpan di HP).
String pesanGagalBroker(Object galat) => jenisGagal(galat) == JenisGagal.offline
    ? 'Tidak ada koneksi. Data broker tidak disimpan di HP.'
    : 'Data broker gagal dibaca.';

/// Broker summary untuk satu saham.
class BrokerSummaryHp extends ConsumerWidget {
  /// Membuat panel.
  const BrokerSummaryHp({required this.kode, super.key});

  /// Kode saham.
  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = ref.watch(infoBrokerProvider(kode));
    final nilai = info.value;
    if (nilai == null) {
      if (info.hasError) {
        return KartuKeadaan(
          pesanGagalBroker(info.error!),
          onCoba: () => ref.invalidate(brokerRingkasanProvider(kode)),
        );
      }
      return const KartuTunggu(tinggi: 220);
    }

    final k = nilai.keadaan;
    final q = nilai.data?.kualitas;
    final keterangan = switch (k) {
      KeadaanBroker.sebagian
          when q?.brokerTerbaca != null && q?.brokerTotal != null =>
        '${formatInt(q!.brokerTerbaca)} dari ${formatInt(q.brokerTotal)} '
            'terbaca',
      KeadaanBroker.basi =>
        'tertinggal ${formatInt(nilai.hariTertinggal)} hari bursa',
      _ => null,
    };

    final Widget isi;
    if (k == KeadaanBroker.bukanWatchlist) {
      isi = KartuKeadaan(
        '${labelKode(kode)} bukan saham ber-B, jadi data brokernya tidak '
        'dikumpulkan. Watchlist broker diatur dari laptop.',
        judul: 'Data broker dimatikan',
      );
    } else if (k == KeadaanBroker.kosong) {
      isi = KartuKeadaan(
        'Belum ada data broker untuk ${labelKode(kode)}. Ditulis -, bukan 0.',
      );
    } else {
      isi = _Kartu(kode: kode, info: nilai);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        JudulBroker(
          'Broker summary',
          kanan: TagStatus(k.status, keterangan: keterangan),
        ),
        const SizedBox(height: 12),
        isi,
      ],
    );
  }
}

class _Kartu extends ConsumerWidget {
  const _Kartu({required this.kode, required this.info});

  final String kode;
  final InfoBroker info;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(modeBrokerHpProvider);
    // Sama dengan desktop: Semua memakai data keadaan, Asing membaca batch
    // Foreign.
    final kunci = (kode: kode, rentang: 'Latest', investor: 'foreign');
    final tabel = mode == ModeBroker.semua
        ? AsyncData<BrokerRingkasan?>(info.data)
        : ref.watch(brokerRingkasanRentangProvider(kunci));
    final data = tabel.value;
    final tanggal = data?.tanggal;

    final isi = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Latest, data ${tanggal == null ? teksKosong : formatTanggal(tanggal)}',
          style: HurufSeluler.isi(
            13,
            berat: FontWeight.w600,
            warna: WarnaSeluler.teks3,
          ),
        ),
        const SizedBox(height: 10),
        SegmenSeluler<ModeBroker>(
          pilihan: ModeBroker.values,
          nilai: mode,
          label: (m) => m == ModeBroker.semua ? 'Semua' : 'Asing',
          semantik: (m) => m == ModeBroker.semua ? 'Semua broker' : 'Asing',
          latar: WarnaSeluler.permukaan2,
          onPilih: ref.read(modeBrokerHpProvider.notifier).pilih,
        ),
        const SizedBox(height: 12),
        if (tabel.hasError && !tabel.isLoading)
          KartuKeadaan(
            pesanGagalBroker(tabel.error!),
            onCoba: () => ref.invalidate(brokerRingkasanRentangProvider(kunci)),
          )
        else if (data == null && tabel.isLoading)
          const _Catatan('Memuat…')
        else ...[
          DaftarTeratas(data: data, mode: mode),
          const SizedBox(height: 12),
          BarisNetHp(data: data, mode: mode),
        ],
      ],
    );

    return KartuSeluler(
      isi: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      // Basi diredupkan, bukan disembunyikan (sama dengan desktop).
      child: info.keadaan == KeadaanBroker.basi
          ? Opacity(opacity: 0.7, child: isi)
          : isi,
    );
  }
}

class _Catatan extends StatelessWidget {
  const _Catatan(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(teks, style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2)),
  );
}

/// Lima beli dan lima jual teratas berdampingan. Bila tidak muat (layar
/// sempit atau teks besar): dua daftar bertumpuk.
class DaftarTeratas extends StatelessWidget {
  /// Membuat daftar. [data] null = tidak ada tangkapan.
  const DaftarTeratas({required this.data, required this.mode, super.key});

  /// Ringkasan broker.
  final BrokerRingkasan? data;

  /// Semua atau Asing.
  final ModeBroker mode;

  /// Lebar minimum dua kolom, dalam kelipatan ukuran teks 15.
  static const double _kolomPerTeks = 18;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, batas) => _susun(
      context,
      bertumpuk:
          batas.maxWidth <
          MediaQuery.textScalerOf(context).scale(15) * _kolomPerTeks,
    ),
  );

  Widget _susun(BuildContext context, {required bool bertumpuk}) {
    final d = data;
    if (d == null) {
      return const _Catatan(
        'Belum ada tangkapan broker untuk pilihan ini. Ditulis -, bukan 0.',
      );
    }
    if (mode == ModeBroker.asing &&
        (d.beli.isNotEmpty || d.jual.isNotEmpty) &&
        !punyaPenandaAsing(d)) {
      return const _Catatan(
        'Penanda broker asing belum ada di data, jadi belum bisa dipilah.',
      );
    }
    final t = teratasBroker(d, mode);
    if (t.beli.isEmpty && t.jual.isEmpty) {
      return const _Catatan(
        'Terminal melaporkan tidak ada transaksi broker pada pilihan ini (0).',
      );
    }
    var terbesar = 0.0;
    for (final b in [...t.beli, ...t.jual]) {
      final lot = b.lot;
      if (lot != null && lot.abs() > terbesar) terbesar = lot.abs();
    }

    if (bertumpuk) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (baris, beli) in [(t.beli, true), (t.jual, false)]) ...[
            _JudulSisi(beli: beli),
            if (baris.isEmpty) const _Catatan(teksKosong),
            for (final b in baris)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: MergeSemantics(
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 12,
                    children: [
                      Text(b.kodeBroker, style: HurufSeluler.judul(17)),
                      Text(
                        '${teksRingkasHp(b.lot)} lot',
                        style: HurufSeluler.isi(15),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
          ],
        ],
      );
    }

    final n = t.beli.length > t.jual.length ? t.beli.length : t.jual.length;
    return Column(
      children: [
        const Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: _JudulSisi(beli: true),
              ),
            ),
            SizedBox(width: 16),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: _JudulSisi(beli: false),
              ),
            ),
          ],
        ),
        for (var i = 0; i < n; i++)
          _BarisDuaSisi(
            beli: i < t.beli.length ? t.beli[i] : null,
            jual: i < t.jual.length ? t.jual[i] : null,
            terbesar: terbesar,
          ),
      ],
    );
  }
}

class _JudulSisi extends StatelessWidget {
  const _JudulSisi({required this.beli});

  final bool beli;

  @override
  Widget build(BuildContext context) {
    final warna = beli ? WarnaSeluler.naik : WarnaSeluler.turun;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IkonSeluler(
          beli ? JenisIkon.trenNaik : JenisIkon.trenTurun,
          ukuran: 15,
          tebal: 2.6,
          warna: warna,
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            beli ? 'Beli teratas, lot' : 'Jual teratas, lot',
            style: HurufSeluler.isi(13, berat: FontWeight.w700, warna: warna),
          ),
        ),
      ],
    );
  }
}

class _BarisDuaSisi extends StatelessWidget {
  const _BarisDuaSisi({
    required this.beli,
    required this.jual,
    required this.terbesar,
  });

  final BrokerRow? beli;
  final BrokerRow? jual;
  final double terbesar;

  static String _suara(String sisi, BrokerRow? b) => b == null
      ? '$sisi tidak ada'
      : '$sisi ${b.kodeBroker} '
            '${b.lot == null ? 'tidak ada data' : '${teksRingkasHp(b.lot)} lot'}';

  Widget _sisi(BrokerRow? b, {required bool kiri, required double lebarAngka}) {
    if (b == null) return const SizedBox.shrink();
    final ujung = kiri ? Alignment.centerRight : Alignment.centerLeft;
    final angka = SizedBox(
      width: lebarAngka,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: ujung,
        child: Text(
          teksRingkasHp(b.lot),
          style: HurufSeluler.isi(
            13,
            berat: FontWeight.w600,
            warna: WarnaSeluler.teks2,
          ),
        ),
      ),
    );
    final batang = Expanded(
      child: FractionallySizedBox(
        alignment: ujung,
        widthFactor: bagianBatang(b.lot, terbesar),
        child: Container(
          height: 22,
          decoration: BoxDecoration(
            color: kiri ? WarnaSeluler.naik : WarnaSeluler.turun,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
      ),
    );
    final kode = SizedBox(
      width: 30,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: ujung,
        child: Text(b.kodeBroker, style: HurufSeluler.judul(17)),
      ),
    );
    final urut = [
      angka,
      const SizedBox(width: 6),
      batang,
      const SizedBox(width: 6),
      kode,
    ];
    return Row(children: kiri ? urut : urut.reversed.toList());
  }

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: '${_suara('beli', beli)}; ${_suara('jual', jual)}',
    excludeSemantics: true,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 40),
      child: Row(
        children: [
          Expanded(
            child: _sisi(
              beli,
              kiri: true,
              lebarAngka: MediaQuery.textScalerOf(context).scale(13) * 4,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _sisi(
              jual,
              kiri: false,
              lebarAngka: MediaQuery.textScalerOf(context).scale(13) * 4,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Baris penutup, sama dengan desktop: net semua pada mode Semua, net asing
/// pada mode Asing. Angkanya dari data, "-" bila tidak ada.
class BarisNetHp extends StatelessWidget {
  /// Membuat baris.
  const BarisNetHp({required this.data, required this.mode, super.key});

  /// Ringkasan broker.
  final BrokerRingkasan? data;

  /// Semua atau Asing.
  final ModeBroker mode;

  @override
  Widget build(BuildContext context) {
    final semua = mode == ModeBroker.semua;
    final net = semua ? data?.netSemuaLot : data?.netAsingLot;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: WarnaSeluler.permukaan2,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [
            Text(
              semua ? 'Net semua (beli − jual)' : 'Net asing',
              style: HurufSeluler.isi(15, berat: FontWeight.w700),
            ),
            Text(
              net == null
                  ? '$teksKosong belum ada data'
                  : '${teksNetHp(net)} lot',
              style: HurufSeluler.judul(18, berat: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
