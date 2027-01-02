/// Bagian bawah tab IHSG: status data malam ini, analisa swing dan sinyal ML
/// IHSG, pasar global, dan berita pasar.
library;

import '../berita/logika_berita.dart';
import 'komponen_berita_hp.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/berita/hari_bursa.dart';
import '../../core/berita/tautan_aman.dart';
import '../../core/format/format_angka.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/pemindai/pasar_global.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart';
import '../../data/models/market_signal.dart';
import '../../data/models/news_item.dart';
import '../../data/models/swing_analisa.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/penanda_arah.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../berita/data_berita.dart';
import '../ihsg/data_pasar.dart' show statusPasarGlobal;
import '../swing/data_swing.dart';
import '../utama/data_utama.dart';
import '../utama/ml/data_ml.dart';
import 'data_tab_ihsg.dart';
import 'komponen_ihsg.dart';
import '../../core/seluler/istilah.dart';
import 'lembar_istilah.dart';

/// "Status data malam ini": empat sumber.
class BagianStatusData extends ConsumerWidget {
  /// Membuat bagian.
  const BagianStatusData({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      IsiStatusData(ref.watch(statusMalamProvider));
}

/// Isi bagian status data.
class IsiStatusData extends StatelessWidget {
  /// Membuat isi.
  const IsiStatusData(this.butir, {super.key});

  /// Butir status.
  final List<ButirStatus> butir;

  @override
  Widget build(BuildContext context) {
    Widget satu(ButirStatus b) {
      // "memuat" dan "gagal dimuat" belum punya status data.
      final belum = b.keterangan == 'memuat' || b.keterangan == 'gagal dimuat';
      final nama = namaStatus(b.status);
      final teks = belum
          ? b.keterangan
          : b.keterangan == nama.toLowerCase()
          ? nama
          : '$nama, ${b.keterangan}';
      return Semantics(
        container: true,
        label: '${b.nama}: $teks',
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                BentukStatus(b.status, warna: warnaStatus(b.status)),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    b.nama,
                    style: HurufSeluler.isi(15, berat: FontWeight.w700),
                  ),
                ),
              ],
            ),
            Text(teks, style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3)),
          ],
        ),
      );
    }

    final kolom = teksBesar(context) ? 1 : 2;
    return BagianIhsg(
      judul: 'Status data malam ini',
      child: KartuSeluler(
        child: Column(
          children: [
            for (var i = 0; i < butir.length; i += kolom) ...[
              if (i > 0) const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: satu(butir[i])),
                  if (kolom == 2) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: i + 1 < butir.length
                          ? satu(butir[i + 1])
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Ubin analisa swing IHSG dan sinyal ML IHSG. Keduanya berdampingan (dua
/// kolom) bila dua-duanya tampil; satu ubin saja memenuhi lebar bila kartu
/// lainnya disembunyikan di Atur kartu tab IHSG (UX5). Ubin yang tidak tampil
/// tidak dibaca datanya.
class BagianSwingMl extends ConsumerWidget {
  /// Membuat bagian.
  const BagianSwingMl({this.swing = true, this.ml = true, super.key});

  /// Apakah ubin analisa swing tampil.
  final bool swing;

  /// Apakah ubin sinyal ML tampil.
  final bool ml;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final acuan = ref.watch(tanggalAcuanProvider);
    final ubinSwing = swing
        ? UbinSwingIhsg(ref.watch(swingSemuaProvider), acuan: acuan)
        : null;
    final ubinMl = ml
        ? UbinMlIhsg(ref.watch(sinyalPasarProvider), acuan: acuan)
        : null;
    if (ubinSwing != null && ubinMl != null) {
      return DuaKolom(kiri: ubinSwing, kanan: ubinMl);
    }
    return ubinSwing ?? ubinMl ?? const SizedBox.shrink();
  }
}

class _Ubin extends StatelessWidget {
  const _Ubin({
    required this.judul,
    required this.nilai,
    required this.penjelasan,
    this.status,
    this.istilah,
  });

  /// Istilah yang dijelaskan lewat ikon info di pojok kanan atas (UX4b).
  final Istilah? istilah;

  final String judul;
  final String nilai;
  final String penjelasan;
  final FreshnessStatus? status;

  @override
  Widget build(BuildContext context) {
    final kartu = _kartu();
    return istilah == null
        ? kartu
        : DenganInfoIstilah(istilah: istilah!, child: kartu);
  }

  Widget _kartu() => Semantics(
    container: true,
    label: [
      judul,
      nilai,
      if (status != null) namaStatus(status!),
      penjelasan,
    ].join(', '),
    excludeSemantics: true,
    child: KartuSeluler(
      isi: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(judul, style: HurufSeluler.isi(15, berat: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(
            nilai,
            style: HurufSeluler.judul(
              32,
              warna: status == FreshnessStatus.basi
                  ? WarnaSeluler.teks2
                  : WarnaSeluler.teks,
            ),
          ),
          const SizedBox(height: 6),
          if (status != null && status != FreshnessStatus.segar) ...[
            TagStatus(status!),
            const SizedBox(height: 6),
          ],
          Text(
            penjelasan,
            style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
          ),
        ],
      ),
    ),
  );
}

/// Analisa swing untuk indeks, bila ada.
class UbinSwingIhsg extends StatelessWidget {
  /// Membuat ubin.
  const UbinSwingIhsg(this.semua, {this.acuan, super.key});

  /// Semua analisa.
  final AsyncValue<List<SwingAnalisa>> semua;

  /// Hari bursa acuan.
  final DateTime? acuan;

  @override
  Widget build(BuildContext context) {
    const judul = 'Analisa swing IHSG';
    final daftar = semua.value;
    if (daftar == null) {
      return _Ubin(
        judul: judul,
        nilai: teksKosong,
        penjelasan: semua.hasError && !semua.isLoading
            ? 'Gagal dimuat.'
            : 'Memuat…',
      );
    }
    final a = daftar
        .where((a) => a.ticker == labelIhsg || a.ticker == kodeIhsgYahoo)
        .firstOrNull;
    if (a == null) {
      return const _Ubin(
        judul: judul,
        nilai: teksKosong,
        penjelasan: 'Belum ada analisa untuk indeks.',
        status: FreshnessStatus.kosong,
      );
    }
    final basi = acuan != null && selisihHariBursa(a.tanggal, acuan!) > 0;
    return _Ubin(
      judul: judul,
      nilai: switch (a.arah) {
        ArahSwing.naik => 'Naik',
        ArahSwing.sideways => 'Sideways',
        ArahSwing.turun => 'Turun',
        null => teksKosong,
      },
      penjelasan: 'Analisa ${tanggalSingkat(a.tanggal)}.',
      status: basi ? FreshnessStatus.basi : FreshnessStatus.segar,
    );
  }
}

/// Sinyal ML IHSG dari `market_signal`. Pendukung minor, bukan penentu.
class UbinMlIhsg extends StatelessWidget {
  /// Membuat ubin.
  const UbinMlIhsg(this.sinyal, {this.acuan, super.key});

  /// Baris terbaru.
  final AsyncValue<List<MarketSignal>> sinyal;

  /// Hari bursa acuan.
  final DateTime? acuan;

  @override
  Widget build(BuildContext context) {
    const judul = 'Sinyal ML IHSG';
    final daftar = sinyal.value;
    if (daftar == null) {
      return _Ubin(
        judul: judul,
        istilah: Istilah.probUp,
        nilai: teksKosong,
        penjelasan: sinyal.hasError && !sinyal.isLoading
            ? 'Gagal dimuat.'
            : 'Memuat…',
      );
    }
    final s = daftar.firstOrNull;
    if (s == null) {
      return const _Ubin(
        judul: judul,
        istilah: Istilah.probUp,
        nilai: teksKosong,
        penjelasan: 'Belum ada model aktif untuk indeks.',
        status: FreshnessStatus.kosong,
      );
    }
    String persen(double? p) =>
        p == null ? teksKosong : '${formatDesimal(p * 100, 0)}%';
    // Arti `prob_up`: peluang menyentuh batas atas lebih dulu. Pembandingnya
    // rata-rata data latih (`base_up`), bukan 50%.
    return _Ubin(
      judul: judul,
      istilah: Istilah.probUp,
      nilai: persen(s.probUp),
      penjelasan:
          'Peluang menyentuh batas atas lebih dulu. Rata-rata '
          '${persen(s.baseUp)}. Data ${tanggalSingkat(s.tradeDate)}. '
          'Pendukung minor.',
      status: statusMl(
        tanggalPrediksi: s.tradeDate,
        dibuatPada: s.createdAt,
        refDate: acuan,
      ).status,
    );
  }
}

/// Pasar global sebagai daftar.
class BagianPasarGlobal extends ConsumerWidget {
  /// Membuat bagian.
  const BagianPasarGlobal({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final baris = ref.watch(globalSelulerProvider).value;
    if (baris == null) {
      return const BagianIhsg(judul: 'Pasar global', child: KartuTunggu());
    }
    return IsiPasarGlobal(
      baris,
      status: statusPasarGlobal(baris, ref.watch(tanggalAcuanProvider)),
    );
  }
}

/// Isi daftar pasar global.
class IsiPasarGlobal extends StatelessWidget {
  /// Membuat isi.
  const IsiPasarGlobal(this.baris, {required this.status, super.key});

  /// Baris simbol.
  final List<BarisGlobal> baris;

  /// Status daftar.
  final FreshnessStatus status;

  @override
  Widget build(BuildContext context) {
    if (status == FreshnessStatus.dimatikan) {
      return BagianIhsg(
        judul: 'Pasar global',
        status: status,
        child: const KartuKeadaan('Sumber data ini sedang dimatikan.'),
      );
    }
    final redup = status == FreshnessStatus.basi;
    return BagianIhsg(
      judul: 'Pasar global',
      status: status,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Daftar([for (final b in baris) _BarisPasar(b, redup: redup)]),
          if (baris.any((b) => b.tanggal == null)) ...[
            const SizedBox(height: BentukSeluler.antarKartu),
            Text(
              'Yang belum terambil ditulis "-".',
              style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
            ),
          ],
        ],
      ),
    );
  }
}

/// Kartu berisi baris bergaris pemisah.
class _Daftar extends StatelessWidget {
  const _Daftar(this.baris);

  final List<Widget> baris;

  @override
  Widget build(BuildContext context) => Material(
    color: WarnaSeluler.permukaan,
    borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < baris.length; i++) ...[
          if (i > 0) const Divider(height: 1, color: WarnaSeluler.garis),
          baris[i],
        ],
      ],
    ),
  );
}

class _BarisPasar extends StatelessWidget {
  const _BarisPasar(this.b, {required this.redup});

  final BarisGlobal b;
  final bool redup;

  @override
  Widget build(BuildContext context) {
    final nilai = formatDesimal(b.tutup, 2);
    final tanggal = b.tanggal == null ? null : tanggalSingkat(b.tanggal!);
    final arah = ArahHarga.dari(b.ubahPct);
    return Semantics(
      container: true,
      label: [
        b.simbol.nama,
        nilai,
        if (arah != null) '${arah.kata} ${formatPersen(b.ubahPct, 2)}',
        ?tanggal,
      ].join(', '),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 4,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  b.simbol.nama,
                  style: HurufSeluler.isi(15, berat: FontWeight.w700),
                ),
                if (tanggal != null)
                  Text(
                    tanggal,
                    style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
                  ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  nilai,
                  style: HurufSeluler.judul(
                    20,
                    berat: FontWeight.w700,
                    warna: redup ? WarnaSeluler.teks2 : WarnaSeluler.teks,
                  ),
                ),
                if (arah != null)
                  TeksPerubahan(
                    persen: b.ubahPct,
                    ukuran: 13,
                    warna: redup ? WarnaSeluler.teks2 : null,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Berita pasar: judul saja.
class BagianBeritaPasar extends ConsumerWidget {
  /// Membuat bagian.
  const BagianBeritaPasar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(beritaIhsgProvider);
    final b = data.value;
    if (b == null) {
      return BagianIhsg(
        judul: 'Berita pasar',
        child: data.hasError
            ? KartuKeadaan(
                'Berita gagal dimuat.',
                onCoba: () => ref
                  ..invalidate(beritaSemuaProvider)
                  ..invalidate(hariDiambilBeritaProvider(kodeIhsgYahoo)),
              )
            : const KartuTunggu(),
      );
    }
    final buka = ref.watch(bukaTautanProvider);
    // "0 berita" hanya bila log mencatat pengambilan pada hari yang beritanya
    // masih pasti ada.
    final acuan = ref.watch(tanggalAcuanBeritaProvider);
    final log = ref.watch(hariDiambilBeritaProvider(kodeIhsgYahoo)).value;
    final mulaiNol = mulaiNolBerita(
      ref.watch(beritaSemuaProvider).value ?? const [],
      acuan,
      batas: batasBeritaDimuat,
    );
    final hari = hariBursaTerakhir(acuan, hariBursaSimpanBerita);
    final terambil = hari
        .where((t) => !t.isBefore(mulaiNol) && (log?.contains(t) ?? false))
        .length;
    return IsiBeritaPasar(
      b,
      diambil: terambil > 0,
      belumTerambil: hari.length - terambil,
      onBuka: (uri) => bukaTautanHp(context, buka, uri),
    );
  }
}

/// Isi bagian berita untuk satu status.
class IsiBeritaPasar extends StatelessWidget {
  /// Membuat isi.
  const IsiBeritaPasar(
    this.berita, {
    required this.onBuka,
    this.diambil = false,
    this.belumTerambil = 0,
    super.key,
  });

  /// Status dan judul.
  final BeritaIhsg berita;

  /// Apakah pengambilan tercatat berjalan dalam masa simpan.
  final bool diambil;

  /// Banyaknya hari dalam masa simpan yang belum terambil.
  final int belumTerambil;

  /// Membuka tautan yang sudah diperiksa.
  final Future<void> Function(Uri) onBuka;

  @override
  Widget build(BuildContext context) {
    final status = berita.status;
    final Widget isi;
    if (status == FreshnessStatus.dimatikan) {
      isi = const KartuKeadaan('Pengambilan berita dimatikan.');
    } else if (berita.judul.isEmpty) {
      isi = diambil
          ? KartuKeadaan(
              'Pengambilan berita berjalan, tidak ada judul pasar.'
              '${belumTerambil > 0 ? ' $belumTerambil hari belum terambil.' : ''}',
              judul: '0 berita',
            )
          : const KartuKeadaan(
              'Belum ada judul. Bila ada, ketuk judul untuk membuka tautan di '
              'peramban.',
            );
    } else {
      isi = _Daftar([for (final n in berita.judul) _Judul(n, onBuka)]);
    }
    return BagianIhsg(judul: 'Berita pasar', status: status, child: isi);
  }
}

class _Judul extends StatelessWidget {
  const _Judul(this.berita, this.onBuka);

  final NewsItem berita;
  final Future<void> Function(Uri) onBuka;

  @override
  Widget build(BuildContext context) {
    // Alamat berita dari luar: hanya http dan https yang dibuka.
    final uri = uriAman(berita.url);
    final ketuk = uri == null ? null : () => onBuka(uri);
    return Semantics(
      container: true,
      link: uri != null,
      label: uri == null
          ? '${berita.title}. $pesanTautanTidakAman'
          : berita.title,
      excludeSemantics: true,
      onTap: ketuk,
      child: InkWell(
        onTap: ketuk,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                berita.title,
                style: HurufSeluler.isi(
                  15,
                  berat: FontWeight.w600,
                  warna: uri == null ? WarnaSeluler.teks2 : WarnaSeluler.teks,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
