/// Lembar "Pilih saham" (artboard 7): IHSG disematkan, watchlist aktif, lalu
/// universe. Hanya memilih; saham baru ditambah dari laptop (K3).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_status.dart' show waktuSekarangProvider;
import '../../bersama/saham_terpilih.dart';
import '../../core/format/format_angka.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/seluler/riwayat_cari.dart';
import '../../core/seluler/teks_ringkasan.dart';
import '../../core/status/freshness_status.dart';
import '../../data/repositories/providers.dart';
import '../../data/seluler/providers_seluler.dart' show riwayatCariProvider;
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/penanda_arah.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../orbit/orbit_state.dart' show orbitSnapshotProvider;
import '../swing/data_swing.dart';
import '../watchlist/data_universe.dart' show daftarUniverseProvider;
import 'data_ihsg_seluler.dart';
import 'data_tab_ihsg.dart';
import 'komponen_ihsg.dart';

/// Pesan bila pemeriksaan kode di server gagal.
const String pesanGagalMemeriksa = 'Gagal memeriksa data. Coba lagi.';

/// Membuka lembar cari. Lembar ada di atas dock; tombol back menutupnya dulu.
/// Hasilnya kode yang dipilih, atau null bila lembar ditutup tanpa memilih.
Future<String?> bukaLembarCari(BuildContext context) =>
    showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: WarnaSeluler.permukaan,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(BentukSeluler.radiusHero),
        ),
      ),
      builder: (_) =>
          const FractionallySizedBox(heightFactor: 0.92, child: LembarCari()),
    );

/// Isi lembar cari.
class LembarCari extends ConsumerStatefulWidget {
  /// Membuat lembar.
  const LembarCari({super.key});

  @override
  ConsumerState<LembarCari> createState() => _LembarCariState();
}

class _LembarCariState extends ConsumerState<LembarCari> {
  final _teks = TextEditingController();
  String? _galat;
  bool _sibuk = false;

  @override
  void dispose() {
    _teks.dispose();
    super.dispose();
  }

  String get _cari => _teks.text.trim().toUpperCase();

  void _pilih(String kode) {
    // Lembar yang sedang menutup masih terpasang: jawaban server yang telat
    // tidak boleh menutup halaman di bawahnya atau mengganti saham.
    if (ModalRoute.of(context)?.isCurrent != true) return;
    ref.read(sahamTerpilihProvider.notifier).pilih(kode);
    Navigator.of(context).pop(kode);
  }

  void _berubah(String masukan) {
    final bersih = masukan.trim();
    // Salah yang sudah pasti langsung diberi tahu; yang belum lengkap tidak.
    final salah = bersih.length > 4 || !RegExp(r'^[A-Za-z]*$').hasMatch(bersih);
    setState(() => _galat = salah ? pesanKodeTidakValid : null);
  }

  /// Enter di keyboard: aturan sama dengan desktop (4 huruf, harus ada datanya).
  Future<void> _buka() async {
    if (_sibuk || _cari.isEmpty) return;
    if (_cari == labelIhsg) return _pilih(kodeIhsgYahoo);
    final hasil = validasiKode(_cari);
    if (hasil is! KodeValid) {
      setState(() => _galat = pesanKodeTidakValid);
      return;
    }
    setState(() => _sibuk = true);
    String? galat;
    try {
      final bar = await ref
          .read(hargaRepositoryProvider)
          .bar(hasil.kode, jumlah: 1);
      if (bar.isEmpty) galat = pesanTidakAdaData(hasil.kode);
    } on Object {
      galat = pesanGagalMemeriksa;
    }
    if (!mounted) return;
    if (galat == null) return _pilih(hasil.kode);
    setState(() {
      _galat = galat;
      _sibuk = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cari = _cari;
    bool cocok(String kode) => kode.startsWith(cari);
    final watchlist = ref.watch(kodeWatchlistProvider);
    final universe = ref.watch(daftarUniverseProvider);
    final dipantau = [
      for (final k in watchlist.value ?? const <String>[])
        if (cocok(k)) k,
    ];
    final lain = [
      for (final b in universe.value ?? const [])
        if (!b.diWatchlist && cocok(b.kode)) b,
    ];
    final akhiran = cari.isEmpty ? '' : ', cocok dengan "$cari"';

    // Dibangun malas: universe bisa ratusan saham.
    final baris = <Widget Function()>[
      // Kolom kosong: jalan pintas ke saham yang sering dibuka (UX1c).
      if (cari.isEmpty) ...[
        () => const _Judul('Watchlist saya'),
        () => _ChipWatchlist(
          kode: ref.watch(kodeWatchlistBrokerProvider).value ?? const [],
          onPilih: _pilih,
        ),
        () => const _Judul('Terakhir dibuka'),
        () => _RiwayatCari(onPilih: _pilih),
      ],
      () => const _Judul('Disematkan'),
      () => _BarisIhsg(onPilih: () => _pilih(kodeIhsgYahoo)),
      () => _Judul('Watchlist$akhiran'),
      if (dipantau.isEmpty)
        () => _Catatan(
          watchlist.hasValue
              ? 'Tidak ada.'
              : watchlist.hasError
              ? 'Watchlist gagal dibaca.'
              : 'Memuat…',
        ),
      for (final k in dipantau)
        () => _BarisWatchlist(kode: k, onPilih: () => _pilih(k)),
      () => const _Judul('Saham lain di universe'),
      if (lain.isEmpty)
        () => _Catatan(
          universe.hasValue
              ? 'Tidak ada.'
              : universe.hasError
              ? 'Universe gagal dibaca.'
              : 'Memuat…',
        ),
      for (final b in lain)
        () => _BarisUniverse(
          kode: b.kode,
          adaData: (b.nBars ?? 0) > 0,
          onPilih: () => _pilih(b.kode),
        ),
    ];

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 10),
          Center(
            child: Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: WarnaSeluler.permukaan3,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text('Pilih saham', style: HurufSeluler.judul(30)),
                  ),
                ),
                TombolBulat(
                  ikon: JenisIkon.silang,
                  latar: WarnaSeluler.permukaan2,
                  label: 'Tutup',
                  onTekan: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: TextField(
              controller: _teks,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.search,
              autocorrect: false,
              enableSuggestions: false,
              onChanged: _berubah,
              onSubmitted: (_) => _buka(),
              style: HurufSeluler.isi(19, berat: FontWeight.w700),
              decoration: InputDecoration(
                hintText: 'Cari kode',
                hintStyle: HurufSeluler.isi(17, warna: WarnaSeluler.teks3),
                filled: true,
                fillColor: WarnaSeluler.dasar,
                prefixIcon: const Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: IkonSeluler(
                    JenisIkon.cari,
                    ukuran: 20,
                    warna: WarnaSeluler.teks2,
                  ),
                ),
                suffixIcon: cari.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Hapus isian',
                        onPressed: () {
                          _teks.clear();
                          _berubah('');
                        },
                        icon: const IkonSeluler(
                          JenisIkon.silang,
                          ukuran: 18,
                          warna: WarnaSeluler.teks2,
                        ),
                      ),
                enabledBorder: _tepi(WarnaSeluler.permukaan3),
                focusedBorder: _tepi(WarnaSeluler.lavender),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 4),
            child: Semantics(
              liveRegion: _galat != null,
              child: Text(
                _galat ?? 'Kode 4 huruf. Saham baru ditambah dari laptop.',
                style: HurufSeluler.isi(
                  13,
                  berat: _galat == null ? FontWeight.w500 : FontWeight.w700,
                  warna: _galat == null
                      ? WarnaSeluler.teks2
                      : WarnaSeluler.turun,
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
              itemCount: baris.length,
              itemBuilder: (_, i) => baris[i](),
            ),
          ),
        ],
      ),
    );
  }

  static OutlineInputBorder _tepi(Color warna) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(32),
    borderSide: BorderSide(color: warna, width: 2),
  );
}

class _Judul extends StatelessWidget {
  const _Judul(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 4),
    child: Semantics(
      header: true,
      child: Text(
        teks,
        style: HurufSeluler.isi(
          15,
          berat: FontWeight.w700,
          warna: WarnaSeluler.teks2,
        ),
      ),
    ),
  );
}

class _Catatan extends StatelessWidget {
  const _Catatan(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(teks, style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3)),
  );
}

/// Chip saham Watchlist saya (hanya yang berdata broker, UX1a).
class _ChipWatchlist extends StatelessWidget {
  const _ChipWatchlist({required this.kode, required this.onPilih});

  final List<String> kode;
  final ValueChanged<String> onPilih;

  @override
  Widget build(BuildContext context) {
    if (kode.isEmpty) return const _Catatan('Tidak ada.');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final k in kode)
            Semantics(
              button: true,
              label: 'Buka $k',
              excludeSemantics: true,
              onTap: () => onPilih(k),
              child: Material(
                color: WarnaSeluler.permukaan2,
                borderRadius: BorderRadius.circular(24),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onPilih(k),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: 48,
                      minWidth: 72,
                    ),
                    child: Center(
                      widthFactor: 1,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Text(
                          k,
                          style: HurufSeluler.isi(16, berat: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// "Terakhir dibuka": maksimal 5 saham dengan waktu relatif, dan tombol hapus.
class _RiwayatCari extends ConsumerWidget {
  const _RiwayatCari({required this.onPilih});

  final ValueChanged<String> onPilih;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final riwayat = ref.watch(riwayatCariProvider);
    final sekarang = ref.watch(waktuSekarangProvider);
    if (riwayat.kosong) {
      return const _Catatan('Belum ada saham yang dibuka.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final e in riwayat.entri)
          Semantics(
            container: true,
            button: true,
            label: '${e.kode}, dibuka ${teksWaktuRelatif(e.waktu, sekarang)}',
            excludeSemantics: true,
            onTap: () => onPilih(e.kode),
            child: InkWell(
              onTap: () => onPilih(e.kode),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(e.kode, style: HurufSeluler.judul(20)),
                    ),
                    Text(
                      teksWaktuRelatif(e.waktu, sekarang),
                      style: HurufSeluler.isi(13, warna: WarnaSeluler.teks2),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: ref.read(riwayatCariProvider.notifier).hapusSemua,
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: WarnaSeluler.teks2,
            ),
            child: Text(
              'Hapus riwayat',
              style: HurufSeluler.isi(14, berat: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}

class _BarisIhsg extends ConsumerWidget {
  const _BarisIhsg({required this.onPilih});

  final VoidCallback onPilih;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(ringkasanIhsgProvider).value;
    return _Baris(
      kode: labelIhsg,
      keterangan: 'Indeks gabungan',
      harga: formatDesimal(r?.tutup, 2),
      persen: r?.persen,
      onPilih: onPilih,
    );
  }
}

class _BarisWatchlist extends ConsumerWidget {
  const _BarisWatchlist({required this.kode, required this.onPilih});

  final String kode;
  final VoidCallback onPilih;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = ref.watch(kartuSahamProvider(kode));
    final swing = switch (k.lihatStatus) {
      _ when k.analisa == null => 'Belum ada analisa',
      StatusSwingAda(:final status) => namaStatusPendek(status.status),
      StatusSwingBelum() => 'Belum dievaluasi',
      StatusSwingMemuat() => 'Memuat status',
      StatusSwingGalat() => 'Status gagal dibaca',
    };
    final kosong = !k.memuat && k.tutup == null;
    return _Baris(
      kode: kode,
      keterangan: k.memuat
          ? 'Memuat…'
          : kosong
          ? '$swing, harga belum terambil'
          : '$swing, data ${namaStatus(k.status).toLowerCase()}',
      harga: formatHarga(k.tutup),
      persen: k.persen,
      status: kosong ? FreshnessStatus.kosong : null,
      onPilih: onPilih,
    );
  }
}

class _BarisUniverse extends ConsumerWidget {
  const _BarisUniverse({
    required this.kode,
    required this.adaData,
    required this.onPilih,
  });

  final String kode;
  final bool adaData;
  final VoidCallback onPilih;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Harga dari data Orbit (satu bacaan untuk semua saham).
    final hari = ref.watch(
      orbitSnapshotProvider.select((s) {
        for (final o in s.value?.saham ?? const []) {
          if (o.kode == kode) return o.hari.isEmpty ? null : o.hari.first;
        }
        return null;
      }),
    );
    return _Baris(
      kode: kode,
      keterangan: adaData ? 'belum di watchlist' : 'harga belum terambil',
      harga: formatHarga(hari?.tutup),
      persen: hari?.ubahPct,
      status: adaData ? null : FreshnessStatus.kosong,
      onPilih: onPilih,
    );
  }
}

/// Satu saham: kode dan keterangan di kiri, harga dan perubahan di kanan.
class _Baris extends StatelessWidget {
  const _Baris({
    required this.kode,
    required this.keterangan,
    required this.harga,
    required this.persen,
    required this.onPilih,
    this.status,
  });

  final String kode;
  final String keterangan;
  final String harga;
  final double? persen;
  final FreshnessStatus? status;
  final VoidCallback onPilih;

  @override
  Widget build(BuildContext context) {
    final besar = teksBesar(context);
    final kiri = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(kode, style: HurufSeluler.judul(20)),
        Text(
          keterangan,
          style: HurufSeluler.isi(13, warna: WarnaSeluler.teks2),
        ),
      ],
    );
    final kanan = Column(
      crossAxisAlignment: besar
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      children: [
        Text(harga, style: HurufSeluler.judul(20)),
        status == null
            ? TeksPerubahan(persen: persen, ukuran: 13)
            : TagStatus(status!),
      ],
    );
    final arah = ArahHarga.dari(persen);
    return Semantics(
      container: true,
      button: true,
      label:
          '$kode, $keterangan, '
          '${harga == teksKosong ? 'harga tidak ada data' : 'harga $harga'}'
          '${arah == null ? '' : ', ${arah.kata} ${formatPersen(persen, 2)}'}',
      excludeSemantics: true,
      onTap: onPilih,
      child: InkWell(
        onTap: onPilih,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: besar
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [kiri, kanan],
                )
              : Row(
                  children: [
                    Expanded(child: kiri),
                    const SizedBox(width: 10),
                    kanan,
                  ],
                ),
        ),
      ),
    );
  }
}
