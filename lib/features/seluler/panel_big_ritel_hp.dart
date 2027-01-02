/// Dua panel kelompok broker di tab Detail (artboard 3).
///
/// - BIG dan RITEL 7D/1M/3M: huruf server (`v_broker_kategori`), sama dengan
///   Saring saham dan kartu watchlist.
/// - Big player vs ritel: net 5 broker teratas, hitungan yang sama dengan
///   Detail desktop. Artboard menulis "persen transaksi oleh big player",
///   tetapi angka itu tidak ada di data, jadi tidak dibuat.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/broker/kategori_broker.dart';
import '../../core/broker/top5_kelompok.dart';
import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/seluler/broker_hp.dart';
import '../../core/status/freshness_status.dart';
import '../../data/models/broker_models.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../detail/broker/data_broker.dart';
import 'data_broker_hp.dart';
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

/// Tinggi terbesar balok di atas dan di bawah garis nol.
const double _tinggiBalok = 100;

/// Big player vs ritel (HB2 sampai HB4). Hanya dipasang untuk saham ber-B.
/// Rentangnya milik panel ini sendiri.
class BigVsRitelHp extends ConsumerWidget {
  /// Membuat panel.
  const BigVsRitelHp({required this.kode, super.key});

  /// Kode saham.
  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rentang = ref.watch(rentangBigHpProvider);
    // HB2.
    final kunci = (kode: kode, rentang: rentang.label, investor: 'all');
    final ringkasan = ref.watch(brokerRingkasanRentangProvider(kunci));
    final grup = ref.watch(kelompokBrokerProvider);
    final galat = ringkasan.hasError && !ringkasan.isLoading;
    // Tanpa peta kelompok semua broker akan terbaca BELUM: tunggu dulu.
    final memuat = !galat && (!ringkasan.hasValue || !grup.hasValue);

    final data = galat || memuat ? null : ringkasan.value;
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
    final sebagian = hasil == null
        ? null
        : kalimatBrokerSebagian(
            data!.kualitas.brokerTerbaca,
            data.kualitas.brokerTotal,
          );
    // HB4.
    final status = hasil == null || hasil.kosong
        ? FreshnessStatus.kosong
        : (sebagian != null ? FreshnessStatus.sebagian : FreshnessStatus.segar);

    return KartuSeluler(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          JudulBroker(
            'Big player vs ritel',
            kanan: galat || memuat ? null : TagStatus(status),
          ),
          const SizedBox(height: 10),
          ChipRentangHp(
            nilai: rentang,
            onPilih: ref.read(rentangBigHpProvider.notifier).pilih,
            semantik: 'Big vs ritel rentang',
          ),
          const SizedBox(height: 8),
          Text(
            data?.tanggalMulai == null
                ? 'net, lot'
                : 'net, lot, ${formatTanggal(data!.tanggalMulai)} sampai '
                      '${formatTanggal(data.tanggal)}',
            style: _catatan,
          ),
          if (galat) ...[
            const SizedBox(height: 10),
            Text(
              pesanGagalBroker(ringkasan.error!),
              style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () {
                  ref.invalidate(brokerRingkasanRentangProvider(kunci));
                  ref.invalidate(kelompokBrokerProvider);
                },
                child: const Text('Coba lagi'),
              ),
            ),
          ] else if (memuat)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: KartuTunggu(tinggi: 200),
            )
          else ...[
            const SizedBox(height: 10),
            // HB3: satu kalimat arah.
            Text(
              kalimatArahBigRitel(hasil, rentang.label),
              style: HurufSeluler.judul(20, berat: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            _Balok(hasil),
            const SizedBox(height: 14),
            const Divider(height: 1, color: WarnaSeluler.permukaan3),
            const SizedBox(height: 10),
            _TabelPenyumbang(hasil),
            if (sebagian != null) ...[
              const SizedBox(height: 10),
              Text(
                sebagian,
                style: HurufSeluler.isi(
                  13,
                  berat: FontWeight.w700,
                  warna: WarnaSeluler.kunyit,
                  tinggi: 1.4,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              'Dari top 5 beli dan top 5 jual. Balok ke atas berarti net beli, '
              'ke bawah net jual. $keteranganTop5',
              style: _catatan,
            ),
          ],
        ],
      ),
    );
  }
}

double? _netKelompok(HasilTop5? h, KelompokBroker k) =>
    h == null || h.kosong ? null : h.netAda(k);

Color _warnaNet(double? net) => net == null || net == 0
    ? WarnaSeluler.teks2
    : (net > 0 ? WarnaSeluler.naik : WarnaSeluler.turun);

String _suaraKelompok(KelompokBroker k, double? net) {
  final nama = namaKelompokHp(k);
  if (net == null) return '$nama tidak ada data';
  final arah = net > 0 ? 'net beli ' : (net < 0 ? 'net jual ' : 'net ');
  return '$nama $arah${teksNetHp(net)} lot';
}

/// HB3. Tiga balok dari garis nol, skala sama; angka lot satu kali, di balok
/// atau di luarnya bila baloknya pendek. Teks besar: daftar per kelompok,
/// supaya angka dan nama tidak terpotong.
class _Balok extends StatelessWidget {
  const _Balok(this.hasil);

  final HasilTop5? hasil;

  @override
  Widget build(BuildContext context) {
    const kelompok = KelompokBroker.values;
    final net = [for (final k in kelompok) _netKelompok(hasil, k)];
    final suara = [
      for (final (i, k) in kelompok.indexed) '${_suaraKelompok(k, net[i])}.',
    ].join(' ');
    return Semantics(
      container: true,
      image: true,
      label: suara,
      excludeSemantics: true,
      child: teksBesar(context)
          ? _daftar(kelompok, net)
          : _grafik(context, kelompok, net),
    );
  }

  Widget _daftar(List<KelompokBroker> kelompok, List<double?> net) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, k) in kelompok.indexed)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              Text(namaKelompokHp(k), style: HurufSeluler.isi(15)),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (net[i] case final n?) ...[
                    IkonSeluler(
                      n > 0
                          ? JenisIkon.trenNaik
                          : n < 0
                          ? JenisIkon.trenTurun
                          : JenisIkon.netral,
                      ukuran: 15,
                      tebal: 2.6,
                      warna: _warnaNet(n),
                    ),
                    const SizedBox(width: 5),
                  ],
                  Text(
                    teksNetHp(net[i]),
                    style: HurufSeluler.isi(
                      15,
                      berat: FontWeight.w800,
                      warna: _warnaNet(net[i]),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
    ],
  );

  Widget _grafik(
    BuildContext context,
    List<KelompokBroker> kelompok,
    List<double?> net,
  ) {
    final skala = MediaQuery.textScalerOf(context);
    final tinggiAngka = skala.scale(18) * 1.3;
    final tinggiNama = skala.scale(12) * 1.3 * 2;
    final balok = susunBalokNet(
      net,
      tinggiMaks: _tinggiBalok,
      tinggiAngka: tinggiAngka + 8,
    );
    // Ruang di tiap sisi garis: balok terbesar, atau balok pendek beserta
    // angkanya di luar.
    final sisi = _tinggiBalok > tinggiNama + tinggiAngka
        ? _tinggiBalok
        : tinggiNama + tinggiAngka;
    return Stack(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, k) in kelompok.indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                flex: k == KelompokBroker.belum ? 7 : 10,
                child: _Kolom(
                  balok: balok[i],
                  nama: namaKelompokHp(k),
                  sisi: sisi,
                  tinggiAngka: tinggiAngka,
                  tinggiNama: tinggiNama,
                ),
              ),
            ],
          ],
        ),
        Positioned(
          top: sisi,
          left: 0,
          right: 0,
          child: const ColoredBox(
            color: WarnaSeluler.teks,
            child: SizedBox(height: 2),
          ),
        ),
      ],
    );
  }
}

class _Kolom extends StatelessWidget {
  const _Kolom({
    required this.balok,
    required this.nama,
    required this.sisi,
    required this.tinggiAngka,
    required this.tinggiNama,
  });

  final BalokNet balok;
  final String nama;
  final double sisi;
  final double tinggiAngka;
  final double tinggiNama;

  Widget _angka(Color warna) => SizedBox(
    height: tinggiAngka,
    child: Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          teksNetHp(balok.net),
          style: HurufSeluler.judul(18, warna: warna),
        ),
      ),
    ),
  );

  Widget _nama() => SizedBox(
    height: tinggiNama,
    child: Text(
      nama,
      textAlign: TextAlign.center,
      style: HurufSeluler.isi(
        12,
        berat: FontWeight.w700,
        warna: WarnaSeluler.teks2,
        tinggi: 1.3,
      ),
    ),
  );

  Widget _bentuk() {
    const sudut = Radius.circular(14);
    return Container(
      height: balok.tinggi,
      width: double.infinity,
      alignment: balok.keAtas ? Alignment.topCenter : Alignment.bottomCenter,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: _warnaNet(balok.net),
        borderRadius: balok.keAtas
            ? const BorderRadius.vertical(top: sudut)
            : const BorderRadius.vertical(bottom: sudut),
      ),
      child: balok.angkaDiDalam ? _angka(WarnaSeluler.dasar) : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ada = balok.tinggi > 0;
    // Balok ke bawah: namanya di atas garis; selain itu di bawah garis.
    final angkaLuar = balok.angkaDiDalam
        ? null
        : _angka(ada ? _warnaNet(balok.net) : WarnaSeluler.teks2);
    final turun = !balok.keAtas;
    return Column(
      children: [
        SizedBox(
          height: sisi,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (turun) _nama() else ...[?angkaLuar, if (ada) _bentuk()],
            ],
          ),
        ),
        const SizedBox(height: 2),
        SizedBox(
          height: sisi,
          child: Column(
            children: [
              if (turun) ...[
                if (ada) _bentuk(),
                ?angkaLuar,
              ] else ...[
                const SizedBox(height: 4),
                _nama(),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// HB3. Broker penyumbang tiap sisi; tanpa broker "-".
class _TabelPenyumbang extends StatelessWidget {
  const _TabelPenyumbang(this.hasil);

  final HasilTop5? hasil;

  String _kode(Map<KelompokBroker, List<String>>? peta, KelompokBroker k) {
    final daftar = peta?[k];
    return daftar == null || daftar.isEmpty ? teksKosong : daftar.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final judul = HurufSeluler.isi(13, warna: WarnaSeluler.teks3);
    final nama = HurufSeluler.isi(13, warna: WarnaSeluler.teks2);
    final isi = HurufSeluler.isi(13, berat: FontWeight.w800);
    final beli = hasil?.beliPerKelompok;
    final jual = hasil?.jualPerKelompok;

    if (teksBesar(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final k in KelompokBroker.values)
            MergeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(namaKelompokHp(k), style: nama),
                    Text('Beli: ${_kode(beli, k)}', style: isi),
                    Text('Jual: ${_kode(jual, k)}', style: isi),
                  ],
                ),
              ),
            ),
        ],
      );
    }

    Widget sel(String t, TextStyle gaya) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(t, style: gaya),
    );
    return Table(
      columnWidths: const {
        0: FlexColumnWidth(6),
        1: FlexColumnWidth(5),
        2: FlexColumnWidth(4),
      },
      children: [
        TableRow(
          children: [sel('', judul), sel('Beli', judul), sel('Jual', judul)],
        ),
        for (final k in KelompokBroker.values)
          TableRow(
            children: [
              sel(namaKelompokHp(k), nama),
              sel(_kode(beli, k), isi),
              sel(_kode(jual, k), isi),
            ],
          ),
      ],
    );
  }
}
