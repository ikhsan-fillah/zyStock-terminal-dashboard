/// Pengaturan (artboard 10): saklar notifikasi, saham dibisukan, izin dan latar
/// belakang, log galat, versi, dan keluar.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/seluler/ambang_mendekati.dart';
import '../../core/seluler/jadwal_ringkasan.dart';
import '../../core/seluler/waktu_wib.dart';
import '../../data/repositories/providers.dart';
import '../../data/seluler/pengaturan_seluler.dart';
import '../../data/seluler/providers_seluler.dart';
import '../../data/seluler/repositori_cache.dart';
import '../../data/seluler/ringkasan_contoh.dart';
import '../../data/seluler/sistem_android.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'gerak_getar.dart';
import 'keadaan_notifikasi.dart';
import 'keluar_akun.dart';
import 'komponen_notifikasi.dart';
import 'lembar_jam_ambang.dart';
import 'rute_seluler.dart';
import 'pesan_seluler.dart';

/// Commit yang dibangun: `--dart-define=GIT_COMMIT=...` (R25).
const String _commit = String.fromEnvironment('GIT_COMMIT');

/// Tanggal build: `--dart-define=TANGGAL_BUILD=2026-12-09` (R25).
const String _tanggalBuild = String.fromEnvironment('TANGGAL_BUILD');

/// "Jum 4 Des, 22.01" dalam WIB; "-" bila belum ada.
String teksWaktuPengaturan(DateTime? waktu) {
  if (waktu == null) return '-';
  final w = waktu.toUtc().add(const Duration(hours: 7));
  return '${namaHariSingkat(w)} ${w.day} ${namaBulanSingkat(w.month)}, '
      '${jamWib(waktu)}';
}

/// Layar Pengaturan.
class LayarPengaturan extends ConsumerStatefulWidget {
  /// Membuat layar.
  const LayarPengaturan({super.key});

  @override
  ConsumerState<LayarPengaturan> createState() => _LayarPengaturanState();
}

class _LayarPengaturanState extends ConsumerState<LayarPengaturan>
    with WidgetsBindingObserver {
  StatusBaterai? _baterai;
  String? _versi;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _muat());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Kembali dari pengaturan Android: izin atau baterai bisa berubah.
    if (state == AppLifecycleState.resumed) _muat();
  }

  Future<void> _muat() async {
    if (!mounted) return;
    unawaited(ref.read(notifikasiProvider.notifier).muat());
    final sistem = ref.read(sistemHpProvider);
    if (sistem == null) return;
    final baterai = await sistem.baterai();
    final versi = await sistem.versi();
    if (!mounted) return;
    setState(() {
      _baterai = baterai;
      _versi = versi;
    });
  }

  /// Waktu terbaru data server yang tersimpan di HP.
  DateTime? _dataDiperbarui() {
    final cache = ref.read(cacheJsonProvider);
    final akun = ref.read(authRepositoryProvider).sesiSaatIni?.userId;
    if (cache == null || akun == null) return null;
    final waktu = [
      for (final k in [KunciCache.statusSwing, KunciCache.bar(kodeIhsgYahoo)])
        ?cache.baca(akun, k)?.diambilPada,
    ]..sort();
    return waktu.lastOrNull;
  }

  Future<void> _salinLog() async {
    final pesan = PesanSeluler.dari(context);
    final isi = ref.read(berkasSelulerProvider)?.catatan.baca() ?? '';
    if (isi.isNotEmpty) await Clipboard.setData(ClipboardData(text: isi));
    pesan.tampilkan(isi.isEmpty ? 'Belum ada galat tercatat.' : 'Log disalin.');
  }

  @override
  Widget build(BuildContext context) {
    final keadaan = ref.watch(notifikasiProvider);
    final notifikasi = ref.read(notifikasiProvider.notifier);
    final live = ref.watch(appConfigProvider).mode == ModeData.live;

    // Saklar isi tidak meminta izin: tanpa saklar "Ringkasan malam" tidak ada
    // notifikasi yang dikirim (PUTUSAN 14 Des 2026).
    Widget saklar(SaklarRingkasan s, String judul, [String? keterangan]) =>
        _BarisSaklar(
          judul: judul,
          keterangan: keterangan,
          nilai: keadaan.nyala(s),
          onUbah: (v) => notifikasi.aturSaklar(s, v),
        );

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            BentukSeluler.tepi,
            4,
            BentukSeluler.tepi,
            BentukSeluler.antarBagian,
          ),
          children: [
            const KepalaLayar('Pengaturan'),
            const SizedBox(height: 20),
            if (keadaan.izinDitolak) ...[
              const BannerIzinMati(),
              const SizedBox(height: 16),
            ],
            KartuSeluler(
              warna: WarnaSeluler.lavender,
              child: MergeSemantics(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ringkasan malam',
                            style: HurufSeluler.judul(
                              22,
                              warna: WarnaSeluler.dasar,
                            ),
                          ),
                          Text(
                            'Tiap hari bursa, '
                            '${teksJam(keadaan.jamRingkasan)} WIB',
                            style: HurufSeluler.isi(
                              15,
                              warna: WarnaSeluler.dasar,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Switch(
                      value: keadaan.induk,
                      activeThumbColor: WarnaSeluler.lavender,
                      activeTrackColor: WarnaSeluler.dasar,
                      inactiveThumbColor: WarnaSeluler.dasar,
                      inactiveTrackColor: WarnaSeluler.lavender,
                      trackOutlineColor: const WidgetStatePropertyAll(
                        WarnaSeluler.dasar,
                      ),
                      onChanged: (v) => v
                          ? nyalakanDenganIzin(
                              context,
                              ref,
                              () => notifikasi.aturInduk(true),
                            )
                          : notifikasi.aturInduk(false),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            _Kelompok([
              _BarisNilai(
                judul: 'Notifikasi jam bursa',
                keterangan: keadaan.bursa ? 'Menyala' : 'Mati',
                nilai: TombolPil(
                  label: 'Atur',
                  latar: WarnaSeluler.permukaan2,
                  teks: WarnaSeluler.teks,
                  tinggi: BentukSeluler.sentuhMinimum,
                  onTekan: () => context.push(rutNotifikasiSeluler),
                ),
              ),
            ]),
            const _Judul('Isi ringkasan'),
            _Kelompok([
              _BarisJam(keadaan.jamRingkasan),
              saklar(
                SaklarRingkasan.statusLevel,
                'Status level swing',
                'Menunggu, entry, TP, SL, batal',
              ),
              _BarisMendekati(
                ambang: ref.watch(ambangMendekatiProvider),
                nilai: keadaan.nyala(SaklarRingkasan.mendekati),
                onUbah: (v) =>
                    notifikasi.aturSaklar(SaklarRingkasan.mendekati, v),
              ),
              saklar(
                SaklarRingkasan.bigRitel,
                'BIG dan RITEL berubah',
                'Hanya saham B',
              ),
              saklar(SaklarRingkasan.perhatian, 'Perhatian baru'),
              saklar(SaklarRingkasan.kesegaran, 'Kesegaran data'),
            ]),
            const _Judul('Notifikasi yang mati bawaan'),
            _Kelompok([
              saklar(SaklarRingkasan.analisaBaru, 'Analisa baru tersimpan'),
              const _BarisSaklar(
                judul: 'Sinyal ML',
                keterangan: 'Belum tersedia. Panel ML tetap tampil di app',
              ),
              const _BarisSaklar(judul: 'Berita', keterangan: 'Belum tersedia'),
              const _BarisSaklar(
                judul: 'Fundamental',
                keterangan: 'Belum tersedia',
              ),
            ]),
            const _Judul('Saham dibisukan'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final kode in keadaan.dibisukan)
                  Semantics(
                    container: true,
                    button: true,
                    label: 'Bunyikan $kode lagi',
                    excludeSemantics: true,
                    onTap: () => notifikasi.aturBisu(kode, bisu: false),
                    child: TombolPil(
                      label: kode,
                      ikon: JenisIkon.silang,
                      latar: WarnaSeluler.permukaan,
                      teks: WarnaSeluler.teks,
                      tinggi: BentukSeluler.sentuhMinimum,
                      onTekan: () => notifikasi.aturBisu(kode, bisu: false),
                    ),
                  ),
                TombolPil(
                  label: 'Bisukan saham',
                  ikon: JenisIkon.tambah,
                  latar: WarnaSeluler.permukaan,
                  teks: WarnaSeluler.lavender,
                  tinggi: BentukSeluler.sentuhMinimum,
                  onTekan: () async {
                    final kode = await showDialog<String>(
                      context: context,
                      builder: (_) => const _DialogBisu(),
                    );
                    if (kode != null) {
                      await notifikasi.aturBisu(kode, bisu: true);
                    }
                  },
                ),
              ],
            ),
            const _Judul('Izin dan latar belakang'),
            _Kelompok([
              _BarisNilai(
                judul: 'Izin notifikasi',
                nilai: TagSeluler(
                  switch (keadaan.diizinkan) {
                    true => 'Diizinkan',
                    false => 'Tidak diizinkan',
                    null => '-',
                  },
                  warna: keadaan.diizinkan == true
                      ? WarnaSeluler.naik
                      : WarnaSeluler.teks,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        Text(
                          'Baterai',
                          style: HurufSeluler.isi(15, berat: FontWeight.w700),
                        ),
                        TagSeluler(
                          _baterai?.teks ?? '-',
                          latar: _baterai == StatusBaterai.tidakDibatasi
                              ? WarnaSeluler.permukaan2
                              : WarnaSeluler.kunyit,
                          warna: _baterai == StatusBaterai.tidakDibatasi
                              ? WarnaSeluler.naik
                              : WarnaSeluler.dasar,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Saran: tidak dibatasi, supaya ringkasan tetap terkirim.',
                      style: HurufSeluler.isi(13, warna: WarnaSeluler.teks2),
                    ),
                    const SizedBox(height: 12),
                    TombolPil(
                      label: 'Buka pengaturan baterai',
                      ikon: JenisIkon.baterai,
                      latar: WarnaSeluler.permukaan2,
                      teks: WarnaSeluler.teks,
                      tinggi: BentukSeluler.sentuhMinimum,
                      lebarPenuh: true,
                      onTekan: () =>
                          ref.read(sistemHpProvider)?.bukaPengaturanBaterai(),
                    ),
                  ],
                ),
              ),
              _BarisNilai.teks(
                'Pemeriksaan terakhir',
                teksWaktuPengaturan(keadaan.pemeriksaanTerakhir),
              ),
              _BarisNilai.teks(
                'Data diperbarui',
                teksWaktuPengaturan(_dataDiperbarui()),
              ),
            ]),
            // GD8
            const _Judul('Gerak dan getar'),
            _Kelompok([
              _BarisSaklar(
                judul: 'Gerak penuh',
                keterangan: 'Mati berarti hasil akhir langsung tampil',
                nilai: ref.watch(sakelarGerakPenuhProvider),
                onUbah: ref.read(sakelarGerakPenuhProvider.notifier).atur,
              ),
              _BarisSaklar(
                judul: 'Getar',
                keterangan: 'Satu kejadian, satu getar',
                nilai: ref.watch(sakelarGetarProvider),
                onUbah: ref.read(sakelarGetarProvider.notifier).atur,
              ),
            ]),
            const _Judul('Lainnya'),
            _Kelompok([
              _BarisNilai(
                judul: 'Kartu tab IHSG',
                keterangan: 'Urutan dan pilihan tampil',
                nilai: TombolPil(
                  label: 'Atur',
                  latar: WarnaSeluler.permukaan2,
                  teks: WarnaSeluler.teks,
                  tinggi: BentukSeluler.sentuhMinimum,
                  onTekan: () => context.push(rutAturIhsgSeluler),
                ),
              ),
              _BarisNilai(
                judul: 'Log galat lokal',
                keterangan: 'Tanpa token dan tanpa isi data',
                nilai: TombolPil(
                  label: 'Salin',
                  ikon: JenisIkon.salin,
                  latar: WarnaSeluler.permukaan2,
                  teks: WarnaSeluler.teks,
                  tinggi: BentukSeluler.sentuhMinimum,
                  onTekan: _salinLog,
                ),
              ),
              _BarisNilai.teks(
                'Versi',
                '${_versi ?? '-'}, commit ${_commit.isEmpty ? '-' : _commit}',
              ),
              _BarisNilai.teks(
                'Tanggal build',
                formatTanggal(DateTime.tryParse(_tanggalBuild)),
              ),
            ]),
            if (kDebugMode) ...[
              const _Judul('Uji (hanya build debug)'),
              TombolPil(
                label: 'Uji notifikasi',
                ikon: JenisIkon.lonceng,
                lebarPenuh: true,
                onTekan: () async => ref
                    .read(pengirimNotifikasiProvider)
                    ?.ringkasan(ringkasanContoh.first, uji: true),
              ),
              const SizedBox(height: 8),
              TombolPil(
                label: 'Uji pemeriksaan latar',
                latar: WarnaSeluler.permukaan2,
                teks: WarnaSeluler.teks,
                lebarPenuh: true,
                onTekan: () async =>
                    ref.read(penjadwalLatarProvider)?.ujiSekarang(),
              ),
            ],
            if (live) ...[
              const SizedBox(height: BentukSeluler.antarBagian),
              TombolPil(
                label: 'Keluar',
                ikon: JenisIkon.keluar,
                latar: WarnaSeluler.permukaan,
                teks: WarnaSeluler.turun,
                lebarPenuh: true,
                onTekan: () => keluarAkun(context),
              ),
            ],
            const SizedBox(height: 20),
            Text(
              'Waktu memakai WIB, apa pun zona waktu HP.',
              textAlign: TextAlign.center,
              style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
            ),
          ],
        ),
      ),
    );
  }
}

class _Judul extends StatelessWidget {
  const _Judul(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: BentukSeluler.antarBagian, bottom: 12),
    child: Semantics(
      header: true,
      child: Text(teks, style: HurufSeluler.judul(22)),
    ),
  );
}

class _Kelompok extends StatelessWidget {
  const _Kelompok(this.baris);

  final List<Widget> baris;

  @override
  Widget build(BuildContext context) => KartuSeluler(
    isi: EdgeInsets.zero,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, b) in baris.indexed) ...[
          if (i > 0)
            const Divider(height: 1, thickness: 1, color: WarnaSeluler.garis),
          b,
        ],
      ],
    ),
  );
}

class _Teks extends StatelessWidget {
  const _Teks(this.judul, this.keterangan);

  final String judul;
  final String? keterangan;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(judul, style: HurufSeluler.isi(15, berat: FontWeight.w700)),
      if (keterangan != null)
        Text(
          keterangan!,
          style: HurufSeluler.isi(13, warna: WarnaSeluler.teks2),
        ),
    ],
  );
}

/// Satu saklar. [onUbah] null berarti belum tersedia (mati dan terkunci).
class _BarisSaklar extends StatelessWidget {
  const _BarisSaklar({
    required this.judul,
    this.keterangan,
    this.nilai = false,
    this.onUbah,
  });

  final String judul;
  final String? keterangan;
  final bool nilai;
  final ValueChanged<bool>? onUbah;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      child: Row(
        children: [
          Expanded(child: _Teks(judul, keterangan)),
          const SizedBox(width: 12),
          Switch(
            value: nilai,
            activeThumbColor: WarnaSeluler.dasar,
            activeTrackColor: WarnaSeluler.lavender,
            inactiveThumbColor: WarnaSeluler.teks2,
            inactiveTrackColor: WarnaSeluler.permukaan3,
            trackOutlineColor: const WidgetStatePropertyAll(
              WarnaSeluler.permukaan3,
            ),
            onChanged: onUbah,
          ),
        ],
      ),
    ),
  );
}

/// Jam ringkasan (JR1): ketuk membuka roda.
class _BarisJam extends StatelessWidget {
  const _BarisJam(this.menit);

  final int menit;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: InkWell(
        onTap: () => bukaLembarJam(context),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Expanded(
                child: _Teks(
                  'Jam ringkasan',
                  'Paling awal ${teksJam(menitMulaiPeriksa)} WIB, '
                      'dipilih dengan roda',
                ),
              ),
              const SizedBox(width: 12),
              Text(
                teksJam(menit),
                style: HurufSeluler.isi(
                  16,
                  berat: FontWeight.w800,
                  warna: WarnaSeluler.lavender,
                ),
              ),
              const SizedBox(width: 8),
              const RotatedBox(
                quarterTurns: 2,
                child: IkonSeluler(
                  JenisIkon.kembali,
                  ukuran: 16,
                  warna: WarnaSeluler.teks3,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// "Mendekati level": teksnya membuka penggeser ambang, saklarnya terpisah.
class _BarisMendekati extends StatelessWidget {
  const _BarisMendekati({
    required this.ambang,
    required this.nilai,
    required this.onUbah,
  });

  final double ambang;
  final bool nilai;
  final ValueChanged<bool> onUbah;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: MergeSemantics(
          child: Semantics(
            button: true,
            child: InkWell(
              onTap: () => bukaLembarAmbang(context),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 0, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _Teks('Mendekati level', null),
                    Text.rich(
                      TextSpan(
                        children: [
                          const TextSpan(text: 'Jarak '),
                          TextSpan(
                            text: '${teksAmbang(ambang)} atau kurang',
                            style: const TextStyle(
                              color: WarnaSeluler.lavender,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const TextSpan(text: ', ketuk untuk mengubah'),
                        ],
                      ),
                      style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(width: 12),
      Padding(
        padding: const EdgeInsets.only(right: 18),
        child: Semantics(
          label: 'Mendekati level',
          child: Switch(
            key: const Key('saklar-mendekati'),
            value: nilai,
            activeThumbColor: WarnaSeluler.dasar,
            activeTrackColor: WarnaSeluler.lavender,
            inactiveThumbColor: WarnaSeluler.teks2,
            inactiveTrackColor: WarnaSeluler.permukaan3,
            trackOutlineColor: const WidgetStatePropertyAll(
              WarnaSeluler.permukaan3,
            ),
            onChanged: onUbah,
          ),
        ),
      ),
    ],
  );
}

class _BarisNilai extends StatelessWidget {
  const _BarisNilai({
    required this.judul,
    required this.nilai,
    this.keterangan,
  });

  _BarisNilai.teks(String judul, String teks)
    : this(
        judul: judul,
        nilai: Text(
          teks,
          style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
        ),
      );

  final String judul;
  final String? keterangan;
  final Widget nilai;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(18),
    // Wrap supaya nilai turun ke baris baru pada teks sistem besar.
    child: Wrap(
      spacing: 12,
      runSpacing: 8,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [_Teks(judul, keterangan), nilai],
    ),
  );
}

class _DialogBisu extends StatefulWidget {
  const _DialogBisu();

  @override
  State<_DialogBisu> createState() => _DialogBisuState();
}

class _DialogBisuState extends State<_DialogBisu> {
  final TextEditingController _isi = TextEditingController();

  @override
  void dispose() {
    _isi.dispose();
    super.dispose();
  }

  String? get _kode => switch (validasiKode(_isi.text)) {
    KodeValid(:final kode) => kode,
    KodeTidakValid() => null,
  };

  void _simpan() {
    final kode = _kode;
    if (kode != null) Navigator.of(context).pop(kode);
  }

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: WarnaSeluler.permukaan,
    insetPadding: const EdgeInsets.all(BentukSeluler.tepi),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
    ),
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Bisukan saham', style: HurufSeluler.judul(22)),
          const SizedBox(height: 8),
          Text(
            'Saham yang dibisukan tidak masuk ringkasan.',
            style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _isi,
            autofocus: true,
            maxLength: 4,
            textCapitalization: TextCapitalization.characters,
            style: HurufSeluler.isi(17, berat: FontWeight.w700),
            decoration: const InputDecoration(labelText: 'Kode saham'),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _simpan(),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              TombolPil(
                label: 'Batal',
                latar: WarnaSeluler.permukaan2,
                teks: WarnaSeluler.teks,
                onTekan: () => Navigator.of(context).pop(),
              ),
              TombolPil(
                label: 'Bisukan',
                onTekan: _kode == null ? null : _simpan,
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
