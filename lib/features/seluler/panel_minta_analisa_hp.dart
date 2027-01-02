/// Bagian analisa otomatis di tab Detail (artboard 13, 24 sampai 27, dan 26a):
/// tombol "Di server" dan "Di laptop", kartu progres, hasil, atau penjelasan
/// gagal. G12 (AL1 sampai AL10).
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_status.dart' show waktuSekarangProvider;
import '../../core/berita/hari_bursa.dart' show tanggalWib;
import '../../core/broker/keadaan_broker.dart' show hariBursaTertinggal;
import '../../core/format/format_angka.dart';
import '../../core/seluler/analisa_otomatis.dart';
import '../../core/swing/teks_swing.dart';
import '../../data/models/permintaan_analisa.dart';
import '../../data/models/permintaan_laptop.dart';
import '../../data/repositories/permintaan_laptop_repository.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'data_detail.dart';
import 'data_laptop_hp.dart';
import 'data_permintaan_hp.dart';
import 'hasil_analisa_otomatis_hp.dart';
import 'kartu_laptop_hp.dart';
import 'kemajuan_analisa_hp.dart';
import 'komponen_ihsg.dart' show teksBesar;
import 'komponen_permintaan_hp.dart';
import 'lembar_minta_analisa_hp.dart';
import 'proses_laptop_hp.dart';
import 'terbang_hp.dart';

/// Berapa lama hasil atau kegagalan tetap tampil di Detail.
const Duration lamaTampilHasil = Duration(days: 1);

/// AL5: berapa lama kartu "Selesai" tampil sebelum hilang.
const Duration lamaKartuSelesai = Duration(milliseconds: 1500);

/// Id analisa hasil permintaan yang baru selesai untuk [kode], untuk tanda
/// "Baru"; null bila tidak ada.
String? idAnalisaBaru(WidgetRef ref, String kode) {
  final p = permintaanTerbaru(
    ref.watch(permintaanAnalisaProvider).value ?? const [],
    kode,
  );
  if (p == null || p.status != StatusPermintaan.selesai) return null;
  final umur = ref.watch(waktuSekarangProvider).difference(p.dibuat);
  return umur < lamaTampilHasil ? p.analisaId : null;
}

/// Bagian di Detail, di bawah strip analisa swing.
class PanelMintaAnalisaHp extends ConsumerStatefulWidget {
  /// Membuat panel untuk [kode].
  const PanelMintaAnalisaHp({
    required this.kode,
    required this.swing,
    super.key,
  });

  /// Kode saham.
  final String kode;

  /// Analisa terakhir saham ini.
  final SwingDetail? swing;

  @override
  ConsumerState<PanelMintaAnalisaHp> createState() => _PanelState();
}

class _PanelState extends ConsumerState<PanelMintaAnalisaHp> {
  /// Permintaan laptop yang terlihat aktif selama panel ini hidup: hanya
  /// untuk itu kartu "Selesai" ditampilkan, jadi tidak muncul lagi saat layar
  /// dibuka ulang.
  final Set<String> _dilihatAktif = {};

  /// Yang kartu "Selesai"-nya sudah habis waktunya.
  final Set<String> _lewat = {};

  /// Tahap terjauh per permintaan: laporan yang datang terlambat tidak
  /// memundurkan kartu.
  final Map<String, int> _terjauh = {};

  Timer? _pewaktuSelesai;
  bool _mengirim = false;
  String? _galat;

  /// TG1, TG3: dari ketukan sampai keping tiba, panel masih menampilkan
  /// tombol; kartu progres baru muncul sesudahnya. Selama [_Tahan.terbang]
  /// tombol asalnya disembunyikan karena sedang jadi keping.
  _Tahan? _tahan;

  final _kunciServer = GlobalKey(debugLabel: 'minta-server');
  final _kunciLaptop = GlobalKey(debugLabel: 'minta-laptop');

  String get _kode => widget.kode;

  @override
  void dispose() {
    _pewaktuSelesai?.cancel();
    super.dispose();
  }

  Future<void> _mintaServer() async {
    final dari = kotakDari(_kunciServer);
    setState(() => _tahan = (server: true, terbang: false));
    final terkirim = await bukaLembarMinta(context, _kode);
    if (!mounted) return;
    if (!terkirim) return setState(() => _tahan = null);
    _terbang(dari, server: true);
  }

  /// TG1: hanya sesudah permintaan diterima.
  void _terbang(Rect? dari, {required bool server}) {
    setState(() => _tahan = (server: server, terbang: true));
    terbangkanKeping(
      context,
      ref,
      dari: dari,
      kode: _kode,
      onUsai: () {
        if (mounted) setState(() => _tahan = null);
      },
    );
  }

  Future<void> _kirimLaptop() async {
    final dari = kotakDari(_kunciLaptop);
    setState(() {
      _mengirim = true;
      _galat = null;
      _tahan = (server: false, terbang: false);
    });
    String? galat;
    try {
      await ref
          .read(permintaanLaptopProvider.notifier)
          .kirim(JenisLaptop.b, ticker: _kode);
    } on KirimLaptopGagal catch (e) {
      galat = e.pesan;
    } on Object {
      galat = 'Permintaan tidak terkirim. Coba lagi.';
    }
    if (!mounted) return;
    setState(() {
      _mengirim = false;
      _galat = galat;
      _tahan = null;
    });
    if (galat == null) _terbang(dari, server: false);
  }

  /// AL8: bila laptop lebih dulu mengambil, daftar yang dibaca ulang
  /// menampilkan keadaan sebenarnya.
  Future<void> _batalLaptop(String id) async {
    try {
      await ref.read(permintaanLaptopProvider.notifier).batalkan(id);
    } on Object {
      if (mounted) setState(() => _galat = 'Pembatalan gagal. Coba lagi.');
    }
  }

  /// Kartu progres laptop, atau null bila tidak ada yang berjalan.
  Widget? _progresLaptop(PermintaanLaptop? l) {
    if (l == null) return null;
    final int langkah;
    if (l.aktif) {
      _dilihatAktif.add(l.id);
      langkah = math.max(_terjauh[l.id] ?? 0, langkahLaptop(l));
      _terjauh[l.id] = langkah;
    } else if (l.status == StatusLaptop.selesai &&
        _dilihatAktif.contains(l.id) &&
        !_lewat.contains(l.id)) {
      langkah = 4;
      _pewaktuSelesai ??= Timer(lamaKartuSelesai, () {
        _pewaktuSelesai = null;
        if (mounted) setState(() => _lewat.add(l.id));
      });
    } else {
      return null;
    }
    return KartuProsesLaptop(
      l,
      key: ValueKey('proses-${l.id}'),
      langkah: langkah,
      onBatal: l.status == StatusLaptop.antre ? () => _batalLaptop(l.id) : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final adaServer = ref.watch(permintaanAnalisaRepositoryProvider) != null;
    final adaLaptop = ref.watch(permintaanLaptopRepositoryProvider) != null;
    final daftar = adaServer ? ref.watch(permintaanAnalisaProvider) : null;
    final d = daftar?.value;
    final p = permintaanTerbaru(d ?? const [], _kode);
    final antrean = adaLaptop ? ref.watch(permintaanLaptopProvider) : null;
    final l = permintaanLaptopTerbaru(
      antrean?.value ?? const [],
      JenisLaptop.b,
      kode: _kode,
    );
    final sekarang = ref.watch(waktuSekarangProvider);

    final tahan = _tahan != null;
    final serverAktif = !tahan && p != null && p.aktif;
    final progresLaptop = tahan ? null : _progresLaptop(l);
    final baru = p != null && sekarang.difference(p.dibuat) < lamaTampilHasil;
    final k =
        baru &&
            (p.status == StatusPermintaan.gagal ||
                p.status == StatusPermintaan.ditolak)
        ? keteranganGagal(p)
        : null;
    // AL9: yang berakhir di laptop tampil paling lama sehari.
    final akhirLaptop =
        l != null &&
            progresLaptop == null &&
            !l.aktif &&
            l.status != StatusLaptop.selesai &&
            sekarang.difference(l.dibuat) < lamaTampilAkhirLaptop
        ? l
        : null;
    final penuh =
        d != null && terpakaiHariIni(d, sekarang) >= batasHarianAnalisa;

    const antar = SizedBox(height: BentukSeluler.antarKartu);
    final bagian = <Widget>[
      if (serverAktif) KartuKemajuanAnalisa(p, key: ValueKey(p.id)),
      ?progresLaptop,
      if (p != null && k != null)
        KartuGagalHp(
          tag: TagPermintaan(p, teks: k.tag),
          judul: k.judul,
          isi: k.isi,
          onUlang: k.bisaUlang ? _mintaServer : null,
        ),
      if (akhirLaptop != null)
        KartuGagalHp(
          tag: TagSeluler(
            labelStatusLaptop(akhirLaptop),
            latar: WarnaSeluler.permukaan2,
            warna: akhirLaptop.status == StatusLaptop.gagal
                ? WarnaSeluler.turun
                : WarnaSeluler.teks2,
          ),
          judul: akhirLaptop.status == StatusLaptop.gagal
              ? 'Laptop tidak menyelesaikan analisa'
              : null,
          isi: keteranganLaptop(akhirLaptop),
          onUlang: akhirLaptop.status == StatusLaptop.gagal && !_mengirim
              ? _kirimLaptop
              : null,
        ),
      if (baru && p.status == StatusPermintaan.selesai) HasilAnalisaHp(p),
      // AL3: selama salah satu berjalan, kedua tombol hilang.
      if (!serverAktif && progresLaptop == null)
        _tombol(
          context,
          adaServer: adaServer,
          adaLaptop: adaLaptop,
          penuh: penuh,
          sekarang: sekarang,
          gagalBaca: daftar != null && daftar.hasError && d == null,
          gagalBacaLaptop:
              antrean != null && antrean.hasError && antrean.value == null,
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < bagian.length; i++) ...[
          if (i > 0) antar,
          bagian[i],
        ],
      ],
    );
  }

  /// Kalimat umur analisa terakhir.
  String _umur(DateTime sekarang) {
    final a = widget.swing?.analisa;
    if (a == null) return 'Belum ada analisa untuk $_kode.'; // USULAN
    final hari = tanggalWib(sekarang);
    if (a.tanggal.year == hari.year &&
        a.tanggal.month == hari.month &&
        a.tanggal.day == hari.day) {
      return 'Analisa terakhir hari ini.';
    }
    final data = ref.watch(dataDetailProvider(_kode)).value?.data;
    final lalu = data == null || data.kode != _kode
        ? null
        : hariBursaTertinggal(a.tanggal, data.bar.map((b) => b.tradeDate));
    return 'Analisa terakhir ${tanggalPendek(a.tanggal)}'
        '${lalu == null ? '.' : ', ${formatInt(lalu)} hari bursa lalu.'}';
  }

  Widget _tombol(
    BuildContext context, {
    required bool adaServer,
    required bool adaLaptop,
    required bool penuh,
    required DateTime sekarang,
    required bool gagalBaca,
    required bool gagalBacaLaptop,
  }) {
    final kecil = HurufSeluler.isi(14, warna: WarnaSeluler.teks2);
    final batas = formatInt(batasHarianAnalisa);
    final tombol = [
      if (adaServer)
        _Jalur(
          key: const Key('minta-server'),
          ikon: JenisIkon.awan,
          judul: 'Di server',
          keterangan: penuh ? 'kuota habis' : perkiraanAnalisaPendek,
          isi: true,
          // AL3: server lewat lembar konfirmasi dulu.
          onTekan: penuh
              ? null
              : () {
                  if (_tahan == null) unawaited(_mintaServer());
                },
        ),
      if (adaLaptop)
        _Jalur(
          key: const Key('minta-laptop'),
          ikon: JenisIkon.laptop,
          judul: 'Di laptop',
          keterangan: _mengirim ? 'mengirim…' : 'laptop menyala',
          // AL2: syarat, bukan status.
          ucap: 'butuh laptop menyala',
          isi: false,
          onTekan: _mengirim
              ? null
              : () {
                  if (_tahan == null) unawaited(_kirimLaptop());
                },
        ),
    ];
    // Tombol yang sedang terbang disembunyikan tanpa menggeser tata letak.
    Widget jalur(Widget w) {
      final server = w.key == const Key('minta-server');
      final t = _tahan;
      return KeyedSubtree(
        key: server ? _kunciServer : _kunciLaptop,
        child: Visibility(
          visible: t == null || !t.terbang || t.server != server,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: w,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              widget.swing == null ? 'Analisa $_kode' : 'Analisa ulang $_kode',
              style: HurufSeluler.judul(24, berat: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            gagalBaca
                ? 'Daftar permintaan gagal dibaca.'
                : penuh
                // AL4
                ? '$batas dari $batas analisa server hari ini terpakai. '
                      'Dibuka lagi besok 00.00 WIB.'
                : _umur(sekarang),
            style: kecil,
          ),
          const SizedBox(height: 12),
          if (teksBesar(context))
            for (var i = 0; i < tombol.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              jalur(tombol[i]),
            ]
          else
            Row(
              children: [
                for (var i = 0; i < tombol.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(child: jalur(tombol[i])),
                ],
              ],
            ),
          for (final teks in [
            ?_galat,
            if (gagalBacaLaptop) 'Daftar permintaan ke laptop gagal dibaca.',
          ]) ...[const SizedBox(height: 8), Text(teks, style: kecil)],
        ],
      ),
    );
  }
}

/// Tombol yang ditahan selama kirim dan terbang.
typedef _Tahan = ({bool server, bool terbang});

/// Satu dari dua tombol jalur (AL1): tinggi 76, radius 24.
class _Jalur extends StatelessWidget {
  const _Jalur({
    required this.ikon,
    required this.judul,
    required this.keterangan,
    required this.isi,
    required this.onTekan,
    this.ucap,
    super.key,
  });

  final JenisIkon ikon;
  final String judul;
  final String keterangan;

  /// Bacaan pengganti [keterangan] untuk pembaca layar.
  final String? ucap;

  /// Berisi lavender (server) atau bergaris (laptop).
  final bool isi;
  final VoidCallback? onTekan;

  @override
  Widget build(BuildContext context) {
    final mati = onTekan == null;
    final penuh = isi && !mati;
    final warna = mati
        ? WarnaSeluler.teks3
        : penuh
        ? WarnaSeluler.dasar
        : WarnaSeluler.teks;
    final bentuk = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(24),
      side: isi
          ? BorderSide.none
          : const BorderSide(color: WarnaSeluler.lavender, width: 2),
    );
    return Semantics(
      button: true,
      enabled: !mati,
      label: '$judul, ${ucap ?? keterangan}',
      excludeSemantics: true,
      onTap: onTekan,
      child: Material(
        color: penuh
            ? WarnaSeluler.lavender
            : isi
            ? WarnaSeluler.permukaan
            : WarnaSeluler.permukaan2,
        shape: bentuk,
        child: InkWell(
          customBorder: bentuk,
          onTap: onTekan,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 76),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  IkonSeluler(
                    ikon,
                    ukuran: 24,
                    warna: isi || mati ? warna : WarnaSeluler.lavender,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          judul,
                          style: HurufSeluler.isi(
                            16,
                            berat: FontWeight.w800,
                            warna: warna,
                          ),
                        ),
                        Text(
                          keterangan,
                          style: HurufSeluler.isi(
                            12.5,
                            warna: penuh || mati ? warna : WarnaSeluler.teks2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
