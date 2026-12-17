/// Dua panel kelompok broker di tab Detail (artboard 3).
///
/// - BIG dan RITEL 7D/1M/3M: huruf server (`v_broker_kategori`), sama dengan
///   Saring saham dan kartu watchlist.
/// - Big player vs ritel 1M: net 5 broker teratas, hitungan yang sama dengan
///   Detail desktop. Artboard menulis "persen transaksi oleh big player",
///   tetapi angka itu tidak ada di data, jadi tidak dibuat.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/broker/kategori_broker.dart';
import '../../core/broker/top5_kelompok.dart';
import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/seluler/broker_hp.dart';
import '../../core/seluler/tab_ihsg.dart' show teksRingkasHp;
import '../../core/status/freshness_status.dart';
import '../../data/models/broker_models.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../detail/broker/data_broker.dart';
import 'komponen_ihsg.dart';
import 'panel_broker_summary_hp.dart';
import '../../core/seluler/istilah.dart';

TextStyle get _catatan =>
    HurufSeluler.isi(13, warna: WarnaSeluler.teks3, tinggi: 1.4);

/// Cara hitung tabel BIG dan RITEL. Dua panel kelompok broker dihitung
/// terpisah, jadi arahnya bisa tidak sama.
const String keteranganHurufServer =
    'Arah ini dihitung server, terpisah dari panel Big player vs ritel, jadi '
    'keduanya bisa berbeda.';

/// Pasangan [keteranganHurufServer] di panel Big player vs ritel.
const String keteranganTop5 = 'Hitungan ini terpisah dari tabel BIG dan RITEL.';

/// Tabel BIG dan RITEL per rentang.
class KategoriBigRitelHp extends ConsumerWidget {
  /// Membuat panel.
  const KategoriBigRitelHp({required this.kode, super.key});

  /// Kode saham.
  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final semua = ref.watch(kategoriBrokerProvider);
    final k = semua.value?[kode];
    // Huruf hanya boleh dibaca bila hari 7D dan 1M lengkap (aturan server).
    final boleh = k != null && k.cukup;
    final status = k == null
        ? FreshnessStatus.kosong
        : (boleh ? FreshnessStatus.segar : FreshnessStatus.sebagian);
    final sebab = k == null || boleh
        ? null
        : k.ketersediaan?.teksRentang.join(', ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        JudulBroker(
          'BIG dan RITEL',
          istilah: Istilah.bigRitel,
          kanan: semua.hasValue ? TagStatus(status) : null,
        ),
        const SizedBox(height: 12),
        if (!semua.hasValue)
          const KartuTunggu()
        else
          KartuSeluler(
            isi: const EdgeInsets.all(16),
            child: _Tabel(
              big: boleh ? k.big : KategoriKelompok.kosong,
              ritel: boleh ? k.ritel : KategoriKelompok.kosong,
            ),
          ),
        const SizedBox(height: 8),
        Text(
          '"$teksKosong" berarti periode itu belum dihitung.'
          '${sebab == null ? '' : ' Belum bisa dibaca sebagai tren: $sebab.'}'
          ' $keteranganHurufServer',
          style: _catatan,
        ),
      ],
    );
  }
}

class _Tabel extends StatelessWidget {
  const _Tabel({required this.big, required this.ritel});

  final KategoriKelompok big;
  final KategoriKelompok ritel;

  static String _kata(ArahKategori a) => switch (a) {
    ArahKategori.akumulasi => 'akumulasi',
    ArahKategori.distribusi => 'distribusi',
    ArahKategori.kosong => 'belum dihitung',
  };

  static String _suara(String nama, KategoriKelompok k) => [
    nama,
    for (final r in RentangKategori.values) '${r.label} ${_kata(k.arah(r))}',
  ].join(', ');

  @override
  Widget build(BuildContext context) {
    final baris = [('BIG', big), ('RITEL', ritel)];
    final nama = HurufSeluler.isi(15, berat: FontWeight.w800);
    final kepala = HurufSeluler.isi(
      13,
      berat: FontWeight.w700,
      warna: WarnaSeluler.teks3,
    );
    // Teks besar: kolom tidak muat, tiap rentang satu baris.
    if (teksBesar(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (label, k) in baris)
            Semantics(
              container: true,
              label: _suara(label, k),
              excludeSemantics: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: nama),
                    for (final r in RentangKategori.values)
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(r.label, style: kepala),
                          _Sel(k.arah(r)),
                        ],
                      ),
                  ],
                ),
              ),
            ),
        ],
      );
    }
    return Column(
      children: [
        ExcludeSemantics(
          child: Row(
            children: [
              const SizedBox(width: 64),
              for (final r in RentangKategori.values)
                Expanded(
                  child: Text(
                    r.label,
                    textAlign: TextAlign.center,
                    style: kepala,
                  ),
                ),
            ],
          ),
        ),
        for (final (label, k) in baris)
          Semantics(
            container: true,
            label: _suara(label, k),
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 64,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(label, style: nama),
                    ),
                  ),
                  for (final r in RentangKategori.values)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: _Sel(k.arah(r)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Ikon dan kata, tidak hanya warna. Kosong "-".
class _Sel extends StatelessWidget {
  const _Sel(this.arah);

  final ArahKategori arah;

  @override
  Widget build(BuildContext context) {
    if (arah == ArahKategori.kosong) {
      return Text(
        teksKosong,
        style: HurufSeluler.judul(20, berat: FontWeight.w700),
      );
    }
    final akum = arah == ArahKategori.akumulasi;
    final warna = akum ? WarnaSeluler.naik : WarnaSeluler.turun;
    return TagSeluler(
      akum ? 'Akum' : 'Dist',
      latar: akum ? WarnaSeluler.naikTipis : WarnaSeluler.turunTipis,
      warna: warna,
      depan: IkonSeluler(
        akum ? JenisIkon.trenNaik : JenisIkon.trenTurun,
        ukuran: 14,
        tebal: 2.6,
        warna: warna,
      ),
    );
  }
}

/// Nama panjang kelompok.
String namaKelompokHp(KelompokBroker k) => switch (k) {
  KelompokBroker.big => 'Big player',
  KelompokBroker.ritel => 'Ritel',
  KelompokBroker.belum => 'Belum diklasifikasi',
};

/// Big player vs ritel 1M. Hanya dipasang untuk saham ber-B.
class BigVsRitelHp extends ConsumerWidget {
  /// Membuat panel.
  const BigVsRitelHp({required this.kode, super.key});

  /// Kode saham.
  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kunci = (kode: kode, rentang: '1M', investor: 'all');
    final ringkasan = ref.watch(brokerRingkasanRentangProvider(kunci));
    final grup = ref.watch(kelompokBrokerProvider);
    if (ringkasan.hasError && !ringkasan.isLoading) {
      return KartuKeadaan(
        pesanGagalBroker(ringkasan.error!),
        onCoba: () {
          ref.invalidate(brokerRingkasanRentangProvider(kunci));
          ref.invalidate(kelompokBrokerProvider);
        },
      );
    }
    // Tanpa peta kelompok semua broker akan terbaca BELUM: tunggu dulu.
    if (!ringkasan.hasValue || !grup.hasValue) return const KartuTunggu();

    final data = ringkasan.value;
    List<BarisNet> baris(List<BrokerRow> r) => [
      for (final b in r) (kode: b.kodeBroker, lot: b.lot),
    ];
    final hasil = data == null || (data.beli.isEmpty && data.jual.isEmpty)
        ? null
        : hitungTop5(
            beli: baris(data.beli),
            jual: baris(data.jual),
            grup: grup.value!,
          );
    final q = data?.kualitas;
    final sebagian =
        q?.brokerTerbaca != null &&
        q?.brokerTotal != null &&
        q!.brokerTerbaca! < q.brokerTotal!;
    final status = hasil == null || hasil.kosong
        ? FreshnessStatus.kosong
        : (sebagian ? FreshnessStatus.sebagian : FreshnessStatus.segar);

    final isi = <Widget>[
      JudulBroker('Big player vs ritel', kanan: TagStatus(status)),
      const SizedBox(height: 4),
      Text(
        data?.tanggalMulai == null
            ? '1M'
            : '1M, ${formatTanggal(data!.tanggalMulai)} sampai '
                  '${formatTanggal(data.tanggal)}',
        style: _catatan,
      ),
    ];
    if (hasil == null || hasil.kosong) {
      isi.addAll([
        const SizedBox(height: 10),
        Text(
          'Belum ada tangkapan 1M untuk ${labelKode(kode)}. Ditulis '
          '$teksKosong, bukan 0.',
          style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
        ),
      ]);
    } else {
      var terbesar = 0.0;
      for (final k in KelompokBroker.values) {
        final n = hasil.netAda(k);
        if (n != null && n.abs() > terbesar) terbesar = n.abs();
      }
      for (final k in KelompokBroker.values) {
        isi.add(_BarisKelompok(hasil: hasil, kelompok: k, terbesar: terbesar));
      }
      isi.addAll([
        const SizedBox(height: 12),
        Text(
          'Net dari 5 broker beli dan 5 jual teratas: beli '
          '${teksRingkasHp(hasil.totalBeli)} lot, jual '
          '${teksRingkasHp(hasil.totalJual)} lot.'
          '${sebagian ? ' $peringatanSebagian' : ''}'
          ' $keteranganTop5',
          style: _catatan,
        ),
      ]);
    }
    return KartuSeluler(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: isi,
      ),
    );
  }
}

class _BarisKelompok extends StatelessWidget {
  const _BarisKelompok({
    required this.hasil,
    required this.kelompok,
    required this.terbesar,
  });

  final HasilTop5 hasil;
  final KelompokBroker kelompok;
  final double terbesar;

  @override
  Widget build(BuildContext context) {
    final net = hasil.netAda(kelompok);
    final naik = net != null && net > 0;
    final turun = net != null && net < 0;
    final warna = naik
        ? WarnaSeluler.naik
        : turun
        ? WarnaSeluler.turun
        : WarnaSeluler.teks2;
    final arah = naik
        ? 'akumulasi'
        : turun
        ? 'distribusi'
        : null;
    final beli = hasil.beliPerKelompok[kelompok]!;
    final jual = hasil.jualPerKelompok[kelompok]!;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                Text(
                  namaKelompokHp(kelompok),
                  style: HurufSeluler.isi(15, berat: FontWeight.w800),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (net != null) ...[
                      IkonSeluler(
                        naik
                            ? JenisIkon.trenNaik
                            : turun
                            ? JenisIkon.trenTurun
                            : JenisIkon.netral,
                        ukuran: 15,
                        tebal: 2.6,
                        warna: warna,
                      ),
                      const SizedBox(width: 5),
                    ],
                    Flexible(
                      child: Text(
                        net == null
                            ? teksKosong
                            : '${arah == null ? '' : '$arah '}'
                                  '${teksNetHp(net)} lot',
                        style: HurufSeluler.isi(
                          15,
                          berat: FontWeight.w700,
                          warna: warna,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 6),
            ExcludeSemantics(
              child: Container(
                height: 10,
                decoration: const ShapeDecoration(
                  color: WarnaSeluler.permukaan2,
                  shape: StadiumBorder(),
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: bagianBatang(net, terbesar),
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: warna,
                      shape: const StadiumBorder(),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              beli.isEmpty && jual.isEmpty
                  ? 'tidak ada broker kelompok ini di 5 teratas'
                  : 'Beli: ${beli.isEmpty ? teksKosong : beli.join(', ')}. '
                        'Jual: ${jual.isEmpty ? teksKosong : jual.join(', ')}.',
              style: _catatan,
            ),
          ],
        ),
      ),
    );
  }
}
