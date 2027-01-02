/// Tab Analisa (artboard 4). `/analisa` menampilkan daftar: perlu keputusan di
/// atas, lalu yang berjalan. `/analisa?kode=BBCA` membuka Rincian (R2), yang
/// mengikuti saham terpilih bersama Detail. Segmen Jurnal (artboard 5) ada di
/// `layar_jurnal_hp.dart`.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_status.dart' show statusSwingProvider;
import '../../bersama/saham_terpilih.dart';
import '../../core/seluler/ambang_mendekati.dart';
import '../../core/berita/hari_bursa.dart';
import '../../core/config/app_config.dart';
import '../../core/format/format_angka.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/seluler/teks_ringkasan.dart';
import '../../core/seluler/waktu_wib.dart';
import '../../core/status/freshness_status.dart';
import '../../core/swing/teks_swing.dart';
import '../../data/repositories/providers.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../swing/data_swing.dart';
import 'aksi_kepala.dart';
import 'data_analisa_hp.dart';
import 'data_detail.dart';
import 'data_jurnal_hp.dart';
import 'daftar_permintaan_hp.dart';
import 'data_laptop_hp.dart';
import 'data_permintaan_hp.dart';
import 'kartu_laptop_hp.dart';
import 'ringkas_proses_hp.dart';
import 'geser_baris_hp.dart';
import 'lembar_minta_analisa_hp.dart';
import 'pesan_seluler.dart';
import 'halaman_tab.dart';
import 'gulir_tab.dart';
import 'keadaan_notifikasi.dart';
import 'komponen_analisa_hp.dart';
import 'komponen_ihsg.dart';
import 'kontrol_cache.dart';
import 'layar_jurnal_hp.dart';
import 'layar_rincian_hp.dart';
import 'lembar_analisa_hp.dart';

/// Tab Analisa.
class LayarAnalisaSeluler extends ConsumerStatefulWidget {
  /// Membuat tab. [kode] datang dari `/analisa?kode=BBCA` (R2).
  const LayarAnalisaSeluler({this.kode, super.key});

  /// Saham yang diminta rute.
  final String? kode;

  @override
  ConsumerState<LayarAnalisaSeluler> createState() =>
      _LayarAnalisaSelulerState();
}

class _LayarAnalisaSelulerState extends ConsumerState<LayarAnalisaSeluler> {
  /// Kode dari rute yang belum terpasang sebagai saham terpilih.
  String? _menunggu;

  @override
  void initState() {
    super.initState();
    _pilih();
  }

  @override
  void didUpdateWidget(LayarAnalisaSeluler lama) {
    super.didUpdateWidget(lama);
    if (lama.kode != widget.kode) _pilih();
  }

  String? get _kodeRute {
    final hasil = validasiKode(widget.kode ?? '');
    return hasil is KodeValid ? hasil.kode : null;
  }

  /// Ditunda satu frame: provider tidak boleh diubah selagi membangun.
  void _pilih() {
    final kode = _menunggu = _kodeRute;
    if (kode == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(sahamTerpilihProvider.notifier).pilih(kode);
      setState(() => _menunggu = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_kodeRute == null) {
      return ref.watch(segmenAnalisaProvider) == SegmenAnalisa.jurnal
          ? const LayarJurnalHp(key: ValueKey('jurnal'))
          : const _DaftarAnalisa(key: ValueKey('daftar'));
    }
    final terpilih = ref.watch(sahamTerpilihProvider);
    final kode = _menunggu ?? terpilih;
    return LayarRincianHp(kode, key: ValueKey('rincian-$kode'));
  }
}

/// Banyak saham yang tampil per daftar di tab Analisa; sisanya lewat "Lihat semua".
const int maksBarisAnalisa = 3;

/// Tombol di kepala bagian yang terpotong; membuka lembar berisi semua saham.
class _LihatSemua extends StatelessWidget {
  const _LihatSemua({
    required this.judul,
    required this.jumlah,
    required this.lembar,
  });

  final String judul;

  final int jumlah;

  /// Chip yang terpilih saat lembar terbuka.
  final DaftarLembar lembar;

  @override
  Widget build(BuildContext context) {
    void buka() => bukaLembarAnalisa(context, lembar);
    return Semantics(
      container: true,
      button: true,
      label: 'Lihat semua $judul, ${formatInt(jumlah)} saham',
      excludeSemantics: true,
      onTap: buka,
      child: InkWell(
        onTap: buka,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: BentukSeluler.sentuhMinimum,
            minWidth: BentukSeluler.sentuhMinimum,
          ),
          child: Align(
            // Sejajar dengan alas judul bagian.
            alignment: Alignment.bottomCenter,
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              'Lihat semua ${formatInt(jumlah)}',
              style: HurufSeluler.isi(
                15,
                berat: FontWeight.w700,
                warna: WarnaSeluler.teks,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DaftarAnalisa extends ConsumerWidget {
  const _DaftarAnalisa({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daftar = ref.watch(daftarAnalisaHpProvider);
    final status = ref.watch(swingStatusDasarProvider);
    final bisaMinta = ref.watch(permintaanAnalisaRepositoryProvider) != null;
    void coba() =>
        segarkanSemua(ProviderScope.containerOf(context, listen: false));
    final d = daftar.value;

    final tutupBerjalan = d == null
        ? <String, double?>{}
        : {
            for (final b in d.berjalan)
              b.analisa.ticker: tutupDari(
                ref.watch(dataDetailProvider(b.analisa.ticker)).value?.data,
              ),
          };
    final tampilBerjalan = d == null
        ? const <BarisAnalisaHp>[]
        : pilihBerjalanTampil(d.berjalan, tutupBerjalan);

    final bagian = <Widget>[
      const SegmenAnalisaHp(),
      ...ringkasProses(ref), // TG3
      // Analisa naik tinggi dikerjakan di laptop (PUTUSAN Ikhsan 18 Des 2026).
      if (ref.watch(permintaanLaptopRepositoryProvider) != null)
        const KartuNaikHp(),
      if (d == null && daftar.hasError)
        KartuKeadaan('Analisa swing gagal dibaca.', onCoba: coba)
      else if (d == null)
        const KartuTunggu(tinggi: 320)
      else if (d.saham == 0)
        KartuKeadaan(
          bisaMinta
              ? 'Belum ada analisa swing. Minta analisa dari tab Detail.'
              : 'Belum ada analisa swing. Analisa baru dibuat di laptop.',
          judul: 'Belum ada analisa',
        )
      else ...[
        if (status.hasError)
          KartuKeadaan(
            'Status sentuhan gagal dibaca. Daftar tetap tampil tanpa status.',
            judul: 'Status gagal dibaca',
            onCoba: coba,
          ),
        _Petak(d),
        if (d.perlu.isNotEmpty)
          _Bagian(
            judul: 'Perlu keputusan',
            jumlah: d.perlu.length,
            tampil: maksBarisAnalisa,
            lembar: DaftarLembar.perlu,
            child: _Kartu([
              for (final b in d.perlu.take(maksBarisAnalisa))
                if (bisaMinta)
                  _BarisUlang(b, key: ValueKey('ulang-${b.analisa.ticker}'))
                else
                  _Baris(b),
            ]),
          ),
        if (d.berjalan.isNotEmpty)
          _Bagian(
            judul: 'Berjalan',
            jumlah: d.berjalan.length,
            tampil: tampilBerjalan.length,
            lembar: DaftarLembar.aktif,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < tampilBerjalan.length; i++) ...[
                  if (i > 0) const SizedBox(height: BentukSeluler.antarKartu),
                  _KartuBerjalan(tampilBerjalan[i]),
                ],
              ],
            ),
          ),
        if (d.lainnya.isNotEmpty)
          _Bagian(
            judul: d.lainnya.every((b) => b.status is StatusSwingBelum)
                ? teksBelumDievaluasi
                : 'Tanpa status',
            jumlah: d.lainnya.length,
            tampil: maksBarisAnalisa,
            lembar: DaftarLembar.tanpaStatus,
            child: _Kartu([
              for (final b in d.lainnya.take(maksBarisAnalisa)) _Baris(b),
            ]),
          ),
        if (!bisaMinta)
          Text(
            'Analisa baru dibuat di laptop. Di HP hanya dibaca.',
            textAlign: TextAlign.center,
            style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
          ),
      ],
      if (bisaMinta) const BagianPermintaanHp(),
    ];

    return HalamanTab(
      pengendali: ref.watch(pengendaliGulirTabProvider(tabAnalisa)),
      judul: 'Analisa',
      kepalaKhusus: const _Kepala(),
      bagian: bagian,
    );
  }
}

/// Waktu evaluasi terakhir di server, judul tab, dan tombol kepala.
class _Kepala extends ConsumerWidget {
  const _Kepala();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contoh = ref.watch(appConfigProvider).mode == ModeData.sample;
    final status = ref.watch(swingStatusDasarProvider);
    final sumber = ref.watch(statusSwingProvider).value;
    DateTime? terakhir;
    for (final s in status.value ?? const []) {
      final t = s.dievaluasiPada;
      if (t != null && (terakhir == null || t.isAfter(terakhir))) terakhir = t;
    }
    final waktu = terakhir == null
        ? 'Dievaluasi $teksKosong'
        : 'Dievaluasi ${tanggalData(tanggalWib(terakhir))}, '
              '${jamWib(terakhir)} WIB';
    final teks = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          waktu,
          style: HurufSeluler.isi(
            15,
            berat: FontWeight.w600,
            warna: WarnaSeluler.teks2,
          ),
        ),
        Semantics(
          header: true,
          child: Text('Analisa', style: HurufSeluler.judul(44)),
        ),
      ],
    );
    const tombol = Wrap(
      spacing: 8,
      children: [TombolRingkasan(), TombolPengaturan()],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (teksBesar(context)) ...[
          teks,
          const SizedBox(height: 8),
          tombol,
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: teks),
              const SizedBox(width: 8),
              tombol,
            ],
          ),
        if (contoh ||
            (sumber != null && sumber.status != FreshnessStatus.segar))
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (contoh) const TagSeluler('Data contoh'),
                if (sumber != null && sumber.status != FreshnessStatus.segar)
                  TagStatus(sumber.status, keterangan: sumber.keterangan),
              ],
            ),
          ),
      ],
    );
  }
}

/// Kartu ringkas yang bisa diketuk: membuka lembar daftar. Sorotan ketuk
/// digambar di atas kartu karena latarnya menutupi sorotan di bawahnya.
class _KartuTekan extends StatelessWidget {
  const _KartuTekan({
    required this.label,
    required this.lembar,
    required this.radius,
    required this.child,
  });

  /// Kalimat untuk pembaca layar.
  final String label;

  /// Chip yang terpilih saat lembar terbuka.
  final DaftarLembar lembar;

  /// Radius sudut sorotan ketuk.
  final double radius;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    void buka() => bukaLembarAnalisa(context, lembar);
    return Semantics(
      container: true,
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: buka,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          child,
          Positioned.fill(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(radius),
                onTap: buka,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tiga petak ringkas. Jumlah yang bergantung pada status ditulis "-" selama
/// status belum terbaca.
class _Petak extends StatelessWidget {
  const _Petak(this.daftar);

  final DaftarAnalisaHp daftar;

  @override
  Widget build(BuildContext context) {
    final perlu = daftar.statusTerbaca ? daftar.perlu.length : null;
    final mendekati = daftar.mendekati;
    final jumlahAktif = daftar.jumlahAktif;
    String angka(int? n) => n == null ? teksKosong : formatInt(n);
    Widget petak({
      required String nilai,
      required String keterangan,
      required Color latar,
      required Color warna,
      Color? warnaKeterangan,
    }) => KartuSeluler(
      warna: latar,
      isi: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(nilai, style: HurufSeluler.judul(44, warna: warna)),
              ),
              IkonSeluler(
                JenisIkon.lanjut,
                ukuran: 18,
                warna: warnaKeterangan ?? warna,
              ),
            ],
          ),
          Text(
            keterangan,
            style: HurufSeluler.isi(
              15,
              berat: FontWeight.w700,
              warna: warnaKeterangan ?? warna,
            ),
          ),
        ],
      ),
    );

    final besar = _KartuTekan(
      label: perlu == null
          ? 'Jumlah perlu keputusan belum diketahui, lihat daftar'
          : '${formatInt(perlu)} perlu keputusan, lihat daftar',
      lembar: DaftarLembar.perlu,
      radius: 32,
      child: KartuSeluler(
        warna: WarnaSeluler.kunyit,
        radius: 32,
        // Cukup lebar untuk "keputusanmu." di 360 dp dengan teks 1,3.
        isi: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    'Perlu keputusan',
                    style: HurufSeluler.isi(
                      15,
                      berat: FontWeight.w700,
                      warna: WarnaSeluler.dasar,
                    ),
                  ),
                ),
                const IkonSeluler(
                  JenisIkon.lanjut,
                  ukuran: 18,
                  warna: WarnaSeluler.dasar,
                ),
              ],
            ),
            Text(
              angka(perlu),
              style: HurufSeluler.judul(96, warna: WarnaSeluler.dasar),
            ),
            Text(
              switch (perlu) {
                null => teksKosong,
                0 => 'Tidak ada.',
                _ => 'Statusnya menunggu keputusanmu.',
              },
              style: HurufSeluler.isi(
                15,
                berat: FontWeight.w600,
                warna: WarnaSeluler.dasar,
              ),
            ),
          ],
        ),
      ),
    );
    final aktif = _KartuTekan(
      label: jumlahAktif == null
          ? 'Jumlah analisa aktif belum diketahui, lihat daftar'
          : '${formatInt(jumlahAktif)} analisa aktif, lihat daftar',
      lembar: DaftarLembar.aktif,
      radius: BentukSeluler.radiusKartu,
      child: petak(
        nilai: angka(jumlahAktif),
        keterangan: 'analisa aktif',
        latar: WarnaSeluler.permukaan,
        warna: WarnaSeluler.teks,
        warnaKeterangan: WarnaSeluler.teks2,
      ),
    );
    final dekat = _KartuTekan(
      label: mendekati == null
          ? 'Jumlah mendekati level belum diketahui, lihat daftar'
          : '${formatInt(mendekati)} mendekati level, '
                '${teksAmbang(daftar.ambang)} atau kurang, '
                'lihat daftar',
      lembar: DaftarLembar.mendekati,
      radius: BentukSeluler.radiusKartu,
      child: petak(
        nilai: angka(mendekati),
        keterangan: 'mendekati level, ${teksAmbang(daftar.ambang)} atau kurang',
        latar: WarnaSeluler.lavender,
        warna: WarnaSeluler.dasar,
      ),
    );
    return DuaKolom(
      bobotKiri: 5,
      bobotKanan: 4,
      kiri: besar,
      kanan: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          aktif,
          const SizedBox(height: BentukSeluler.antarKartu),
          dekat,
        ],
      ),
    );
  }
}

/// Bagian daftar. Bila isinya lebih banyak dari yang tampil, keterangan jumlah
/// di kepala diganti "Lihat semua N".
class _Bagian extends StatelessWidget {
  const _Bagian({
    required this.judul,
    required this.jumlah,
    required this.tampil,
    required this.lembar,
    required this.child,
  });

  final String judul;
  final int jumlah;
  final int tampil;
  final DaftarLembar lembar;
  final Widget child;

  @override
  Widget build(BuildContext context) => BagianIhsg(
    judul: judul,
    keterangan: '${formatInt(jumlah)} saham',
    aksi: jumlah > tampil
        ? _LihatSemua(judul: judul, jumlah: jumlah, lembar: lembar)
        : null,
    child: child,
  );
}

/// Baris-baris dalam satu kartu, dipisah garis.
class _Kartu extends StatelessWidget {
  const _Kartu(this.baris);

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

/// G15 (GB3): baris perlu keputusan yang bisa ditarik ke kiri untuk analisa
/// ulang di server. Barisnya tidak hilang; lembar konfirmasi dibuka dulu.
class _BarisUlang extends ConsumerWidget {
  const _BarisUlang(this.baris, {super.key});

  final BarisAnalisaHp baris;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = baris.analisa.ticker;
    final p = permintaanTerbaru(
      ref.watch(permintaanAnalisaProvider).value ?? const [],
      kode,
    );
    final isi = Material(color: WarnaSeluler.permukaan, child: _Baris(baris));
    // Selagi permintaannya berjalan tidak ada yang bisa diulang.
    if (p != null && p.aktif) return isi;
    return GeserBaris(
      label: 'Analisa ulang',
      ikon: JenisIkon.kilau,
      onJadi: () async {
        final pesan = PesanSeluler.dari(context);
        if (await bukaLembarMinta(context, kode)) {
          pesan.tampilkan('Analisa ulang $kode dikirim');
        }
      },
      child: isi,
    );
  }
}

/// Satu saham di daftar: kode, arah, satu kalimat, dan tag status.
class _Baris extends ConsumerWidget {
  const _Baris(this.baris);

  final BarisAnalisaHp baris;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = baris.analisa;
    final s = baris.baris;
    final perlu = s?.perluKeputusan ?? false;
    final kalimat = s != null && perlu
        ? kalimatStatus(s, a)
        : 'Analisa ${tanggalPendek(a.tanggal)}.';
    final tag = TagSeluler(
      teksTagStatus(baris.status),
      latar: perlu ? WarnaSeluler.kunyit : WarnaSeluler.permukaan2,
      warna: perlu ? WarnaSeluler.dasar : WarnaSeluler.teks2,
    );
    final kecil = HurufSeluler.isi(13, warna: WarnaSeluler.teks3);
    final kepala = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 10,
      children: [
        Text(a.ticker, style: HurufSeluler.judul(24)),
        ArahHp(a.arah),
      ],
    );
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => bukaRincian(context, ref, a.ticker),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (teksBesar(context)) ...[
                  kepala,
                  const SizedBox(height: 6),
                  tag,
                ] else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: kepala),
                      const SizedBox(width: 12),
                      tag,
                    ],
                  ),
                const SizedBox(height: 6),
                Text(
                  kalimat,
                  style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
                ),
                if (!baris.terbaru)
                  Text(
                    'Analisa ${tanggalPendek(a.tanggal)}, bukan yang terbaru.',
                    style: kecil,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu analisa berjalan: kepala lavender, posisi harga, level, dan tanda
/// mendekati dari server.
class _KartuBerjalan extends ConsumerWidget {
  const _KartuBerjalan(this.baris);

  final BarisAnalisaHp baris;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = baris.analisa;
    final s = baris.baris!;
    final nilai = ref.watch(dataDetailProvider(a.ticker)).value;
    final tutup = tutupDari(nilai?.data);
    final level = a.saran;
    final zona = a.zonaBawah == null && a.zonaAtas == null
        ? teksKosong
        : '${teksHarga(a.zonaBawah)}–${teksHarga(a.zonaAtas)}';
    final kolom = [
      ('SL', teksHarga(a.sl)),
      ('Entry', zona),
      ('TP1', teksHarga(a.tp1)),
      ('TP2', teksHarga(a.tp2)),
    ];
    final tag = TagSeluler(
      teksTagStatus(baris.status),
      latar: WarnaSeluler.dasar,
      warna: WarnaSeluler.teks,
    );
    final nama = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          a.ticker,
          style: HurufSeluler.judul(44, warna: WarnaSeluler.dasar),
        ),
        ArahHp(
          a.arah,
          ukuran: 15,
          warna: WarnaSeluler.dasar,
          keterangan: 'keyakinan ${a.keyakinan ?? teksKosong}',
        ),
      ],
    );
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: WarnaSeluler.permukaan,
          borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => bukaRincian(context, ref, a.ticker),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ColoredBox(
                  color: WarnaSeluler.lavender,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: teksBesar(context)
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [nama, const SizedBox(height: 8), tag],
                          )
                        : Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: nama),
                              const SizedBox(width: 12),
                              tag,
                            ],
                          ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (level != null) ...[
                        BarPosisiHarga(level: level, harga: tutup),
                        const SizedBox(height: 14),
                      ],
                      LayoutBuilder(
                        builder: (context, batas) {
                          final n = teksBesar(context) ? 2 : 4;
                          final l = (batas.maxWidth - 6 * (n - 1)) / n;
                          return Wrap(
                            spacing: 6,
                            runSpacing: 10,
                            children: [
                              for (final (judul, isi) in kolom)
                                SizedBox(
                                  width: l,
                                  child: Column(
                                    children: [
                                      Text(
                                        judul,
                                        style: HurufSeluler.isi(
                                          12,
                                          berat: FontWeight.w700,
                                          warna: WarnaSeluler.teks3,
                                        ),
                                      ),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          isi,
                                          style: HurufSeluler.isi(
                                            15,
                                            berat: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                      if (dekatAmbang(
                        a,
                        s,
                        tutup,
                        ref.watch(ambangMendekatiProvider),
                      )) ...[
                        const SizedBox(height: 14),
                        TandaMendekati(analisa: a, status: s, tutup: tutup),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
