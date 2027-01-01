/// Sub halaman "Calon hari ini" (MH2 sampai MH9; CM10, CM32 sampai CM34).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/data_siang.dart';
import '../../core/buy_sell/calon.dart';
import '../../core/buy_sell/indikator_buy_sell.dart' show kunciHari;
import '../../core/buy_sell/tabel_peluang.dart' show SisiTitik;
import '../../core/buy_sell/teks_siang.dart' show jamWib;
import '../../core/format/format_angka.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../data/models/catatan_maju.dart';
import '../../data/models/harga_siang.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/penanda_arah.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../buy_sell/data_calon.dart';
import '../buy_sell/gabung_calon.dart';
import '../detail/buy_sell/susunan_tanda.dart' show namaSisi, teksRentang;
import '../utama/data_utama.dart';
import 'komponen_ihsg.dart';
import 'panel_saring_ihsg.dart' show bukaDetail;
import 'rute_seluler.dart';

/// MH5. Calon yang tampil sebelum "Lihat N calon lainnya".
const int calonTampilAwal = 6;

/// Warna sisi.
Color warnaSisiCalon(SisiTitik s) =>
    s == SisiTitik.buy ? WarnaSeluler.naik : WarnaSeluler.turun;

/// Saringan sisi (MH3); null = keduanya.
class SisiCalonNotifier extends Notifier<SisiTitik?> {
  @override
  SisiTitik? build() => null;

  /// Ketuk sisi yang sama melepasnya.
  void ketuk(SisiTitik s) => state = state == s ? null : s;
}

final sisiCalonHpProvider = NotifierProvider<SisiCalonNotifier, SisiTitik?>(
  SisiCalonNotifier.new,
);

/// Calon tadi malam dalam satu lingkup, sudah dibagi masih ada dan gugur.
typedef SusunanCalon = ({
  List<CalonHarian> ada,
  List<CalonHarian> gugur,
  Map<CalonHarian, ({bool gugur, String? jam})> keadaan,
});

/// Membagi [calon] menurut harga siang (CM33). [harga] sudah disaring
/// `hargaDipakai`; [potret] hanya diminta untuk yang gugur.
SusunanCalon susunCalon(
  Iterable<CalonHarian> calon, {
  required HargaSiang? Function(String) harga,
  required List<PotretSiang> Function(String) potret,
  UrutanCalon urutan = UrutanCalon.potensi,
}) {
  final urut = [...calon]..sort((a, b) => bandingCalon(a, b, urutan));
  final keadaan = <CalonHarian, ({bool gugur, String? jam})>{};
  for (final c in urut) {
    final h = harga(c.kode);
    if (h == null) continue;
    var k = keadaanTitik(c.sisi, c.hargaTitik, h, const []);
    if (k.gugur) {
      k = keadaanTitik(c.sisi, c.hargaTitik, h, potret(c.kode));
    }
    keadaan[c] = k;
  }
  bool gugur(CalonHarian c) => keadaan[c]?.gugur ?? false;
  return (
    ada: [
      for (final c in urut)
        if (!gugur(c)) c,
    ],
    gugur: [
      for (final c in urut)
        if (gugur(c)) c,
    ],
    keadaan: keadaan,
  );
}

class CalonHp extends ConsumerStatefulWidget {
  const CalonHp({super.key});

  @override
  ConsumerState<CalonHp> createState() => _CalonHpState();
}

class _CalonHpState extends ConsumerState<CalonHp> {
  bool _semua = false;

  /// MH6. Gugur sementara tertutup saat pertama dibuka.
  bool _gugurTerbuka = false;

  UrutanCalon _urutan = UrutanCalon.potensi;

  void _bukaKartu(String kode, SisiTitik sisi, DateTime tanggal) =>
      context.push(alamatKartu(kode, sisi.name, tanggal));

  @override
  Widget build(BuildContext context) {
    final calonAsync = ref.watch(calonHarianProvider);
    final calon = calonAsync.value;
    if (calon == null) {
      return _kotak([
        calonAsync.hasError
            ? KartuKeadaan(
                'Calon tidak bisa dibaca. Periksa koneksi.',
                onCoba: () => ref.invalidate(calonHarianProvider),
              )
            : const KartuTunggu(tinggi: 200),
      ]);
    }
    final daftar = daftarSaya(ref.watch(watchlistProvider).value ?? const []);
    final siang = ref.watch(siangProvider);
    final refDate = ref.watch(tanggalAcuanProvider);
    final malam = ref.watch(malamCatatanProvider).value;
    final lingkup = ref.watch(lingkupCalonProvider);
    final sisi = ref.watch(sisiCalonHpProvider);
    final k = keadaanHalaman(siang, refDate);

    bool masuk(String kode, double? nilai) => dalamLingkup(
      lingkup,
      pilihan: daftar.pilihan.contains(kode),
      broker: daftar.broker.contains(kode),
      nilai: nilai,
    );
    HargaSiang? harga(String kode) => hargaDipakai(
      siang.harga[kode],
      refDate: refDate,
      hariIni: siang.hariIni,
      status: siang.status,
    );
    List<PotretSiang> potret(String kode) =>
        ref.watch(potretSiangProvider(kode)).value ?? const [];

    final dalamDaftar = [
      for (final c in calon)
        if (masuk(c.kode, c.nilai)) c,
    ];
    // Kotak besar menghitung kedua sisi, apa pun saringannya.
    final semuaSisi = susunCalon(dalamDaftar, harga: harga, potret: potret);
    final susunan = susunCalon(
      dalamDaftar.where((c) => sisi == null || c.sisi == sisi),
      harga: harga,
      potret: potret,
      urutan: _urutan,
    );

    // CM32 sampai CM34.
    final titik = ref.watch(titikSiangProvider).value;
    final sementara = !k.tampil
        ? null
        : barisSementara(
                titik: titik,
                refDate: refDate,
                harga: siang.harga,
                potret: {
                  for (final t in titik ?? const <TitikSiang>[])
                    if (masuk(t.kode, t.nilai))
                      if (harga(t.kode) case final h?)
                        if (keadaanTitik(
                          t.sisi,
                          t.hargaTitik,
                          h,
                          const [],
                        ).gugur)
                          t.kode: potret(t.kode),
                },
                hariIni: siang.hariIni,
                status: siang.status,
              )
              ?.where(
                (b) =>
                    masuk(b.titik.kode, b.titik.nilai) &&
                    (sisi == null || b.titik.sisi == sisi),
              )
              .toList();

    final status = statusCalon(malam, refDate);
    final namaDaftar = switch (lingkup) {
      LingkupDaftar.watchlist => 'Watchlist',
      LingkupDaftar.broker => 'Broker',
      LingkupDaftar.semua => 'daftar ini',
    };
    final abu = HurufSeluler.isi(13, warna: WarnaSeluler.teks2);
    final belumDihitung = malam == null && calon.isEmpty;
    final tampil = [...susunan.ada];
    final potong = _semua || tampil.length <= calonTampilAwal
        ? tampil
        : tampil.sublist(0, calonTampilAwal);

    Widget catatan(String teks) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(teks, style: abu),
    );
    Widget judul(String teks, [String? ket]) => Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: 8,
        children: [
          Semantics(
            header: true,
            child: Text(teks, style: HurufSeluler.judul(22)),
          ),
          if (ket != null) Text(ket, style: abu),
        ],
      ),
    );

    Widget kotakSisi(SisiTitik s) {
      final ada = semuaSisi.ada.where((c) => c.sisi == s).length;
      final gugur = semuaSisi.gugur.where((c) => c.sisi == s).length;
      // Belum dihitung ditulis "-", bukan 0.
      String n(int v) => belumDihitung ? teksKosong : '$v';
      final tinta = WarnaSeluler.dasar;
      return Semantics(
        container: true,
        button: true,
        selected: sisi == s,
        label:
            '${namaSisi(s)} ${n(ada + gugur)} calon'
            '${k.dipakai ? ', ${n(ada)} masih ada, ${n(gugur)} gugur' : ''}',
        excludeSemantics: true,
        onTap: () => ref.read(sisiCalonHpProvider.notifier).ketuk(s),
        child: Opacity(
          opacity: sisi == null || sisi == s ? 1 : 0.45,
          child: Material(
            color: warnaSisiCalon(s),
            borderRadius: BorderRadius.circular(24),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: Key('kotak-${s.name}'),
              onTap: () => ref.read(sisiCalonHpProvider.notifier).ketuk(s),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      namaSisi(s),
                      style: HurufSeluler.isi(
                        15,
                        berat: FontWeight.w800,
                        warna: tinta,
                      ),
                    ),
                    Text(
                      n(ada + gugur),
                      style: HurufSeluler.judul(44, warna: tinta),
                    ),
                    if (k.dipakai)
                      Text(
                        '${n(ada)} masih ada\n${n(gugur)} gugur',
                        style: HurufSeluler.isi(
                          13,
                          berat: FontWeight.w700,
                          warna: tinta,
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

    final atas = <Widget>[
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (l, nama) in [
            (LingkupDaftar.watchlist, '★ Watchlist ${daftar.pilihan.length}'),
            (LingkupDaftar.semua, 'Semua saham'),
            (LingkupDaftar.broker, 'Broker'),
          ])
            ChipPil(
              label: nama,
              terpilih: lingkup == l,
              onTekan: () {
                ref.read(lingkupCalonProvider.notifier).pilih(l);
                setState(() => _semua = false);
              },
            ),
        ],
      ),
      const SizedBox(height: 12),
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: 13, child: kotakSisi(SisiTitik.buy)),
            const SizedBox(width: 8),
            Expanded(flex: 7, child: kotakSisi(SisiTitik.sell)),
          ],
        ),
      ),
    ];

    final bagianSementara = <Widget>[];
    if (k.tampil) {
      final masih = sementara?.where((b) => !b.gugur).length ?? 0;
      final kalimat = switch (k.status) {
        FreshnessStatus.dimatikan =>
          'Harga siang sedang dimatikan. BUY dan SELL tetap dihitung sesudah '
              'penutupan.',
        FreshnessStatus.kosong =>
          'Harga hari ini belum ada. Tanda sementara mulai dihitung pukul '
              '09.10 WIB.',
        _ when sementara == null =>
          'Daftar tanda sementara belum tersedia. Tanda per saham tetap '
              'terlihat di chart Detail.',
        _ when sementara.isEmpty =>
          'Belum ada tanda sementara di $namaDaftar hari ini.',
        _ => null,
      };
      bagianSementara.addAll([
        judul(
          'Sementara hari ini',
          kalimat != null
              ? null
              : '$masih masih ada, ${sementara!.length - masih} gugur',
        ),
        if (kalimat != null) catatan(kalimat),
        if (k.status == FreshnessStatus.sebagian)
          catatan(
            'Sebagian saham belum terambil pada putaran terakhir. Tandanya '
            'memakai harga sebelumnya.',
          ),
        if (k.status == FreshnessStatus.basi)
          catatan(
            'Harga berhenti bertambah. Tanda di bawah belum memakai harga '
            'sesudahnya, jadi bisa saja sudah gugur.',
          ),
      ]);
    }
    final barisS = (k.tampil ? sementara : null) ?? const <BarisSementara>[];

    final bagianCalon = <Widget>[
      judul(k.tampil ? 'Calon tadi malam' : 'Calon'),
      // MH9. Status malam terpisah dari status siang.
      if (malam != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Dihitung ${tanggalSingkat(malam.tanggal)}'
                '${malam.dihitungPada == null ? '' : ', ${jamWib(malam.dihitungPada!)} WIB'}',
                style: abu,
              ),
              if (status != FreshnessStatus.segar) TagStatus(status),
            ],
          ),
        ),
      if (status == FreshnessStatus.sebagian && malam != null)
        for (final p in pesanSebagian(malam, switch (lingkup) {
          LingkupDaftar.watchlist => daftar.pilihan,
          LingkupDaftar.broker => daftar.broker,
          LingkupDaftar.semua => null,
        }))
          catatan(p),
      if (status == FreshnessStatus.basi && malam != null)
        catatan(
          'Calon ini dari perhitungan ${tanggalSingkat(malam.tanggal)}. Malam '
          'sesudahnya belum dihitung.',
        ),
      if (belumDihitung)
        catatan(
          'Calon belum pernah dihitung. Daftar ini terisi sesudah harga malam '
          'pertama masuk.',
        )
      else if (susunan.ada.isEmpty && susunan.gugur.isEmpty)
        catatan(
          'Belum ada calon${sisi == null ? '' : ' ${namaSisi(sisi)}'} di '
          '$namaDaftar hari ini.',
        )
      else ...[
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (u, nama) in const [
              (UrutanCalon.potensi, 'Potensi tertinggi'),
              (UrutanCalon.baru, 'Paling baru'),
              (UrutanCalon.kode, 'Kode'),
            ])
              ChipPil(
                label: nama,
                terpilih: _urutan == u,
                onTekan: () => setState(() => _urutan = u),
              ),
          ],
        ),
        catatan('○ potensi awal   ● potensi tadi malam'),
      ],
    ];

    Widget baris(CalonHarian c) => BarisCalonHp(
      key: Key('calon-${c.kode}-${c.sisi.name}-${kunciHari(c.tanggalTitik)}'),
      calon: c,
      pilihan: daftar.pilihan.contains(c.kode),
      harga: k.dipakai ? harga(c.kode)?.harga : c.tutup,
      keadaan: susunan.keadaan[c],
      onBuka: () => _bukaKartu(c.kode, c.sisi, c.tanggalTitik),
      onSaham: () => bukaDetail(context, ref, c.kode),
    );

    // MH8.
    final adaKecil = [
      ...potong,
      if (_gugurTerbuka) ...susunan.gugur,
    ].any((c) => (c.nilai ?? 0) < nilaiMinimalCalon);
    final sisa = susunan.ada.length - potong.length;

    final terkuat = ref.watch(terkuatCatatanProvider).value ?? const [];
    final baru = [
      for (final c in terkuat)
        if (malam != null &&
            kunciHari(c.tanggalLahir) == kunciHari(malam.tanggal))
          c,
    ];
    final daftarTerkuat = baru.isNotEmpty ? baru : terkuat.take(4).toList();

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverMainAxisGroup(
        slivers: [
          SliverList.list(children: [...atas, ...bagianSementara]),
          SliverList.builder(
            itemCount: barisS.length,
            itemBuilder: (context, i) {
              final b = barisS[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: BarisSementaraHp(
                  baris: b,
                  onBuka: () =>
                      _bukaKartu(b.titik.kode, b.titik.sisi, b.titik.tanggal),
                  onSaham: () => bukaDetail(context, ref, b.titik.kode),
                ),
              );
            },
          ),
          SliverList.list(children: bagianCalon),
          SliverList.builder(
            itemCount: potong.length,
            itemBuilder: (context, i) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: baris(potong[i]),
            ),
          ),
          SliverList.list(
            children: [
              if (sisa > 0)
                TombolPil(
                  label: 'Lihat $sisa calon lainnya',
                  latar: WarnaSeluler.permukaan2,
                  teks: WarnaSeluler.teks,
                  lebarPenuh: true,
                  onTekan: () => setState(() => _semua = true),
                ),
              if (susunan.gugur.isNotEmpty) ...[
                const SizedBox(height: 8),
                TombolPil(
                  label:
                      '${_gugurTerbuka ? 'Tutup' : 'Buka'} gugur sementara '
                      '(${susunan.gugur.length})',
                  latar: WarnaSeluler.permukaan,
                  teks: WarnaSeluler.teks,
                  lebarPenuh: true,
                  onTekan: () => setState(() => _gugurTerbuka = !_gugurTerbuka),
                ),
              ],
            ],
          ),
          if (_gugurTerbuka)
            SliverList.builder(
              itemCount: susunan.gugur.length,
              itemBuilder: (context, i) => Padding(
                padding: const EdgeInsets.only(top: 8),
                child: baris(susunan.gugur[i]),
              ),
            ),
          SliverList.list(
            children: [
              const SizedBox(height: 8),
              if (adaKecil)
                catatan(
                  'Nilai transaksi berwarna kunyit berarti di bawah Rp5 miliar '
                  'sehari: tampil di sini, tetapi tidak ikut Catatan maju.',
                ),
              // MH7.
              judul('Saham terkuat', 'tidak punya persen'),
              if (baru.isEmpty)
                catatan(
                  malam == null
                      ? 'Belum ada BUY atau SELL baru dari Saham terkuat.'
                      : 'Belum ada BUY atau SELL baru dari Saham terkuat pada '
                            '${tanggalSingkat(malam.tanggal)}.'
                            '${daftarTerkuat.isEmpty ? '' : ' Yang terakhir:'}',
                ),
              if (daftarTerkuat.isNotEmpty)
                KartuSeluler(
                  isi: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Column(
                    children: [for (final c in daftarTerkuat) _BarisTerkuat(c)],
                  ),
                ),
              const SizedBox(height: 8),
              catatan('Keuntungannya belum terbukti.'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _kotak(List<Widget> anak) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    sliver: SliverList.list(children: anak),
  );
}

/// Tag sisi: ikon arah dan kata. [putus] = sementara; [gugur] abu-abu.
class TagSisiHp extends StatelessWidget {
  const TagSisiHp(this.sisi, {this.gugur = false, super.key});

  final SisiTitik sisi;
  final bool gugur;

  @override
  Widget build(BuildContext context) {
    final warna = gugur ? WarnaSeluler.teks3 : warnaSisiCalon(sisi);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        border: Border.all(color: warna),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        gugur ? '✕ ${namaSisi(sisi)}' : namaSisi(sisi),
        style: HurufSeluler.isi(13, berat: FontWeight.w800, warna: warna),
      ),
    );
  }
}

Widget _kartuBaris({
  required String label,
  required VoidCallback onBuka,
  required Widget child,
}) => Semantics(
  container: true,
  button: true,
  label: label,
  onTap: onBuka,
  child: Material(
    color: WarnaSeluler.permukaan,
    borderRadius: BorderRadius.circular(20),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onBuka,
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  ),
);

/// Kode yang membuka Detail.
Widget _kodeSaham(String kode, VoidCallback buka, {bool bintang = false}) =>
    InkWell(
      key: Key('saham-$kode'),
      onTap: buka,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        child: Align(
          alignment: Alignment.centerLeft,
          widthFactor: 1,
          child: Text.rich(
            TextSpan(
              text: kode,
              children: [
                if (bintang)
                  const TextSpan(
                    text: ' ★',
                    style: TextStyle(color: WarnaSeluler.kunyit, fontSize: 16),
                    semanticsLabel: ', watchlist',
                  ),
              ],
            ),
            style: HurufSeluler.judul(20),
          ),
        ),
      ),
    );

String _persen(double? v) => v == null ? teksKosong : formatPersen(v, 1);

/// MH4. Satu baris "Sementara hari ini".
class BarisSementaraHp extends StatelessWidget {
  const BarisSementaraHp({
    required this.baris,
    required this.onBuka,
    required this.onSaham,
    super.key,
  });

  final BarisSementara baris;
  final VoidCallback onBuka;
  final VoidCallback onSaham;

  @override
  Widget build(BuildContext context) {
    final b = baris;
    final kode = b.titik.kode;
    final warna = b.gugur ? WarnaSeluler.teks3 : warnaSisiCalon(b.titik.sisi);
    final abu = HurufSeluler.isi(13, warna: WarnaSeluler.teks2);
    final jarak = b.jarak;
    return _kartuBaris(
      label:
          '$kode ${namaSisi(b.titik.sisi)} sementara, '
          '${b.gugur ? 'gugur' : 'masih ada'}. Buka kartu.',
      onBuka: onBuka,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _kodeSaham(kode, onSaham),
              const SizedBox(width: 10),
              TagSisiHp(b.titik.sisi, gugur: b.gugur),
              const Spacer(),
              Text(
                formatHargaKode(kode, b.harga.harga),
                style: HurufSeluler.judul(20),
              ),
            ],
          ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            children: [
              Text(
                'Titik ${formatHargaKode(kode, b.titik.hargaTitik)}, harga '
                '${jamWib(b.harga.waktuHarga)}',
                style: abu,
              ),
              Text(
                _persen(jarakPersen(b.harga.harga, b.titik.hargaTitik)),
                style: abu,
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (b.gugur)
            Text('Gugur ${b.jamGugur ?? teksKosong}', style: abu)
          else ...[
            SizedBox(
              height: 14,
              child: CustomPaint(painter: _BatangJarakHp(jarak, warna)),
            ),
            const SizedBox(height: 4),
            Text(
              'Jarak '
              '${jarak == null ? teksKosong : formatDesimal(jarak, 2)} '
              'kali gerak wajar sehari',
              style: abu,
            ),
          ],
        ],
      ),
    );
  }
}

/// Batang jarak 0 sampai 2 kali gerak wajar, bergaris di 0,5.
class _BatangJarakHp extends CustomPainter {
  const _BatangJarakHp(this.jarak, this.warna);

  final double? jarak;
  final Color warna;

  @override
  void paint(Canvas canvas, Size size) {
    const r = Radius.circular(4);
    final y = size.height / 2;
    canvas.drawRRect(
      RRect.fromLTRBR(0, y - 4, size.width, y + 4, r),
      Paint()..color = WarnaSeluler.permukaan3,
    );
    final v = jarak;
    if (v != null) {
      final w = (v / 2).clamp(0.015, 1.0) * size.width;
      canvas.drawRRect(
        RRect.fromLTRBR(0, y - 4, w, y + 4, r),
        Paint()..color = warna,
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(size.width / 4 - 1, 0, 2, size.height),
      Paint()..color = WarnaSeluler.teks,
    );
  }

  @override
  bool shouldRepaint(_BatangJarakHp lama) =>
      lama.jarak != jarak || lama.warna != warna;
}

/// MH5. Satu calon tadi malam.
class BarisCalonHp extends StatelessWidget {
  const BarisCalonHp({
    required this.calon,
    required this.pilihan,
    required this.harga,
    required this.keadaan,
    required this.onBuka,
    required this.onSaham,
    super.key,
  });

  final CalonHarian calon;
  final bool pilihan;

  /// Harga siang bila dipakai, selain itu penutupan.
  final double? harga;
  final ({bool gugur, String? jam})? keadaan;
  final VoidCallback onBuka;
  final VoidCallback onSaham;

  @override
  Widget build(BuildContext context) {
    final c = calon;
    final gugur = keadaan?.gugur ?? false;
    final warna = gugur ? WarnaSeluler.teks3 : warnaSisiCalon(c.sisi);
    final abu = HurufSeluler.isi(13, warna: WarnaSeluler.teks2);
    final kini = harga;
    final jarak = kini == null ? null : jarakPersen(kini, c.hargaTitik);
    final murah = c.persen == null && c.hargaTitik < 50;
    final cek = [
      ('Stoch', c.cek.stoch),
      if (c.cek.candle != null) ('Candle', c.cek.candle!),
      ('MACD', c.cek.macd),
    ];
    final nilai = c.nilai;
    return _kartuBaris(
      label:
          '${c.kode} ${namaSisi(c.sisi)}${gugur ? ' gugur' : ''}, potensi '
          '${c.persen == null ? 'tidak ada' : '${c.persen} persen'}, hari ke '
          '${c.umur}. Buka kartu.',
      onBuka: onBuka,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _kodeSaham(c.kode, onSaham, bintang: pilihan),
                    Text(
                      'Titik ${formatHargaKode(c.kode, c.hargaTitik)}, '
                      '${tanggalSingkat(c.tanggalTitik)}, hari ke-${c.umur}',
                      style: abu,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    c.persen == null ? teksKosong : '${c.persen}%',
                    style: HurufSeluler.judul(28, warna: warna),
                  ),
                  TagSisiHp(c.sisi, gugur: gugur),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (murah)
            Text('Harga di bawah Rp50', style: abu)
          else
            SizedBox(
              height: 16,
              child: CustomPaint(painter: _BatangRentangHp(c, warna)),
            ),
          const SizedBox(height: 4),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            children: [
              Text(
                'Awal '
                '${c.persenAwal == null ? teksKosong : '${c.persenAwal}%'}, '
                'rentang ${teksRentang(c.rentang)}'
                '${c.sumber?.name == 'gabungan' ? ', gabungan' : ''}',
                style: abu,
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    formatHargaKode(c.kode, kini),
                    style: HurufSeluler.isi(13, berat: FontWeight.w700),
                  ),
                  const SizedBox(width: 4),
                  if (jarak != null && jarak != 0) ...[
                    PenandaArah(
                      jarak > 0 ? ArahHarga.naik : ArahHarga.turun,
                      ukuran: 14,
                    ),
                    const SizedBox(width: 2),
                  ],
                  Text(_persen(jarak), style: HurufSeluler.isi(13)),
                ],
              ),
            ],
          ),
          if (gugur)
            Text(
              'Gugur ${keadaan?.jam ?? teksKosong}',
              style: HurufSeluler.isi(13, warna: WarnaSeluler.kunyit),
            ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            children: [
              Text(
                [for (final (n, v) in cek) '${v ? '✓' : '✕'} $n'].join('   '),
                style: abu,
                semanticsLabel: [
                  for (final (n, v) in cek) '$n ${v ? 'terpenuhi' : 'belum'}',
                ].join(', '),
              ),
              Text(
                nilai == null
                    ? teksKosong
                    : 'Rp${formatDesimal(nilai / 1e9, 1)} M/hari',
                style: HurufSeluler.isi(
                  13,
                  warna: (nilai ?? 0) >= nilaiMinimalCalon
                      ? WarnaSeluler.teks2
                      : WarnaSeluler.kunyit,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// CM8. Rentang (bayang), potensi awal (lingkaran kosong), dan potensi tadi
/// malam (titik penuh) pada skala 0 sampai 100%.
class _BatangRentangHp extends CustomPainter {
  const _BatangRentangHp(this.c, this.warna);

  final CalonHarian c;
  final Color warna;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    double x(num p) => 7 + (size.width - 14) * p / 100;
    canvas.drawLine(
      Offset(x(0), y),
      Offset(x(100), y),
      Paint()
        ..strokeWidth = 3
        ..color = WarnaSeluler.permukaan3,
    );
    final r = c.rentang;
    if (r != null) {
      canvas.drawRRect(
        RRect.fromLTRBR(
          x(r.$1),
          y - 5,
          x(r.$2),
          y + 5,
          const Radius.circular(5),
        ),
        Paint()..color = warna.withValues(alpha: 0.3),
      );
    }
    final awal = c.persenAwal, kini = c.persen;
    if (awal != null && kini != null) {
      canvas.drawLine(
        Offset(x(awal), y),
        Offset(x(kini), y),
        Paint()
          ..strokeWidth = 2
          ..color = warna,
      );
    }
    if (awal != null) {
      canvas
        ..drawCircle(Offset(x(awal), y), 5, Paint()..color = WarnaSeluler.dasar)
        ..drawCircle(
          Offset(x(awal), y),
          5,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = WarnaSeluler.teks,
        );
    }
    if (kini != null) {
      canvas.drawCircle(Offset(x(kini), y), 6, Paint()..color = warna);
    }
  }

  @override
  bool shouldRepaint(_BatangRentangHp lama) =>
      lama.c != c || lama.warna != warna;
}

/// MH7. Tanpa persen.
class _BarisTerkuat extends ConsumerWidget {
  const _BarisTerkuat(this.c);

  final CatatanMaju c;

  @override
  Widget build(BuildContext context, WidgetRef ref) => InkWell(
    onTap: () => context.push(
      alamatKartu(c.kode, c.sisi.name, c.tanggalLahir, terkuat: true),
    ),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          _kodeSaham(c.kode, () => bukaDetail(context, ref, c.kode)),
          const SizedBox(width: 10),
          TagSisiHp(c.sisi),
          const SizedBox(width: 10),
          Text(
            tanggalSingkat(c.tanggalLahir),
            style: HurufSeluler.isi(13, warna: WarnaSeluler.teks2),
          ),
          const Spacer(),
          Text(
            formatHargaKode(c.kode, c.tutupLahir * c.faktorHarga),
            style: HurufSeluler.isi(14, berat: FontWeight.w700),
          ),
        ],
      ),
    ),
  );
}
