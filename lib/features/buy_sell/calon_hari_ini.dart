/// Sub tab "Calon hari ini" (CM6 sampai CM13, CM32 sampai CM37; acuan 01).
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_siang.dart';
import '../../core/buy_sell/calon.dart';
import '../../core/buy_sell/indikator_buy_sell.dart' show kunciHari;
import '../../core/buy_sell/siang.dart' show TandaSiang;
import '../../core/buy_sell/tabel_peluang.dart' show SisiTitik;
import '../../core/buy_sell/teks_siang.dart';
import '../../core/format/format_angka.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../data/models/catatan_maju.dart';
import '../../data/models/harga_siang.dart';
import '../../data/models/watchlist_item.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_scroll_behavior.dart';
import '../../ui/tema/zy_text.dart';
import '../detail/buy_sell/bingkai_kartu.dart';
import '../detail/buy_sell/data_buy_sell.dart' show tandaSementaraProvider;
import '../detail/buy_sell/kartu_potensi.dart';
import '../detail/buy_sell/kartu_sementara.dart';
import '../utama/data_utama.dart';
import 'bagian_buy_sell.dart';
import 'data_calon.dart';
import 'kartu_pilihan.dart';

final _sisiCalonProvider = NotifierProvider<Ingatan<SisiTitik?>, SisiTitik?>(
  () => Ingatan(null),
);
final _urutanCalonProvider =
    NotifierProvider<Ingatan<UrutanCalon>, UrutanCalon>(
      () => Ingatan(UrutanCalon.potensi),
    );

/// Kode di Watchlist dan Broker sekarang (CM7). Tanpa kolom `pilihan`, semua
/// saham aktif dianggap pilihan.
({Set<String> pilihan, Set<String> broker}) daftarSaya(
  List<WatchlistItem> semua,
) {
  final aktif = [
    for (final w in semua)
      if (w.aktif) w,
  ];
  final adaKolom = aktif.any((w) => w.pilihan != null);
  return (
    pilihan: {
      for (final w in aktif)
        if (!adaKolom || w.pilihan == true) w.ticker,
    },
    broker: {
      for (final w in aktif)
        if (w.brokerCollect == true) w.ticker,
    },
  );
}

/// Status harga siang untuk halaman ini. [tampil] false sesudah penutupan hari
/// ini masuk (CM37).
({bool tampil, bool dipakai, FreshnessStatus status}) keadaanHalaman(
  DataSiang siang,
  DateTime? refDate,
) {
  final tampil =
      refDate == null || kunciHari(refDate) < kunciHari(siang.hariIni);
  return (
    tampil: tampil,
    dipakai:
        tampil &&
        refDate != null &&
        siang.status != FreshnessStatus.kosong &&
        siang.status != FreshnessStatus.dimatikan,
    status: siang.status,
  );
}

DateTime? _diolahTerakhir(DataSiang s) {
  DateTime? t;
  for (final p in s.putaran) {
    final d = p.diolah;
    if (d != null && (t == null || d.isAfter(t))) t = d;
  }
  return t;
}

String _dihitung(MalamCatatan m) {
  final w = m.dihitungPada;
  final tgl = tanggalSingkat(m.tanggal);
  return w == null ? tgl : '$tgl, ${jamWib(w)} WIB';
}

/// Keterangan di kanan bar sub tab (CM4, CM37).
class KepalaCalon extends ConsumerWidget {
  const KepalaCalon({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final siang = ref.watch(siangProvider);
    final refDate = ref.watch(tanggalAcuanProvider);
    final malam = ref.watch(malamCatatanProvider).value;
    final k = keadaanHalaman(siang, refDate);
    final status = statusCalon(malam, refDate);
    final diolah = _diolahTerakhir(siang);
    final bagian = <Widget>[
      if (k.dipakai && diolah != null)
        Text(
          'Tanda sementara dihitung ${jamWib(diolah)} WIB',
          style: ZyText.catatan,
        )
      else if (malam != null)
        Text(
          '${k.tampil ? 'Calon dihitung' : 'Dihitung'} ${_dihitung(malam)}',
          style: ZyText.catatan,
        ),
      if (k.dipakai) ZyStatusTag(k.status, label: 'HARGA ${k.status.label}'),
      if (status != FreshnessStatus.segar) ZyStatusTag(status),
    ];
    return Wrap(
      spacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: bagian,
    );
  }
}

/// Satu baris yang bisa dipilih.
class _Pilihan {
  const _Pilihan({
    required this.id,
    required this.kode,
    required this.sisi,
    required this.tanggalTitik,
    required this.sementara,
    this.calon,
  });

  final String id;
  final String kode;
  final SisiTitik sisi;
  final DateTime tanggalTitik;

  /// True = kartunya dihitung dari bar saham (tanda sementara atau gugur).
  final bool sementara;
  final CalonHarian? calon;
}

class CalonHariIni extends ConsumerStatefulWidget {
  const CalonHariIni({required this.tinggiBaris, super.key});

  /// Tinggi paling besar daftar baris calon; lebih dari itu digulir.
  final double tinggiBaris;

  @override
  ConsumerState<CalonHariIni> createState() => _CalonHariIniState();
}

class _CalonHariIniState extends ConsumerState<CalonHariIni> {
  String? _dipilih;
  List<_Pilihan> _urut = const [];
  final _fokus = <String, FocusNode>{};

  FocusNode _simpul(String id) => _fokus.putIfAbsent(id, FocusNode.new);

  @override
  void dispose() {
    for (final f in _fokus.values) {
      f.dispose();
    }
    super.dispose();
  }

  KeyEventResult _panah(FocusNode _, KeyEvent e) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    final arah = e.logicalKey == LogicalKeyboardKey.arrowDown
        ? 1
        : e.logicalKey == LogicalKeyboardKey.arrowUp
        ? -1
        : 0;
    if (arah == 0 || _urut.isEmpty) return KeyEventResult.ignored;
    final kini = _urut.indexWhere((p) => p.id == _dipilih);
    final baru = _urut[(kini < 0 ? 0 : kini + arah).clamp(0, _urut.length - 1)];
    setState(() => _dipilih = baru.id);
    _simpul(baru.id).requestFocus();
    _perlihatkan(baru.id, arah);
    return KeyEventResult.handled;
  }

  /// Menggulir daftar tegak terdekat supaya baris [id] terlihat.
  void _perlihatkan(String id, int arah) {
    final c = _simpul(id).context;
    final gulir = c == null ? null : Scrollable.maybeOf(c);
    if (gulir == null ||
        axisDirectionToAxis(gulir.axisDirection) != Axis.vertical) {
      return;
    }
    gulir.position.ensureVisible(
      c!.findRenderObject()!,
      alignmentPolicy: arah > 0
          ? ScrollPositionAlignmentPolicy.keepVisibleAtEnd
          : ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    );
  }

  @override
  Widget build(BuildContext context) {
    final calonAsync = ref.watch(calonHarianProvider);
    final calon = calonAsync.value;
    if (calon == null) {
      return Kotak(
        anak: [
          Catatan(
            calonAsync.hasError
                ? 'Calon tidak bisa dibaca. Periksa koneksi.'
                : 'Memuat calon…',
            redup: true,
          ),
          if (calonAsync.hasError)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: ZyButton(
                  label: 'Coba lagi',
                  onPressed: () => ref.invalidate(calonHarianProvider),
                ),
              ),
            ),
        ],
      );
    }
    final daftar = daftarSaya(ref.watch(watchlistProvider).value ?? const []);
    final siang = ref.watch(siangProvider);
    final refDate = ref.watch(tanggalAcuanProvider);
    final malam = ref.watch(malamCatatanProvider).value;
    final lingkup = ref.watch(lingkupCalonProvider);
    final sisi = ref.watch(_sisiCalonProvider);
    final urutan = ref.watch(_urutanCalonProvider);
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
    // Potret hanya diambil untuk saham yang gugur (CM33).
    List<PotretSiang> potret(String kode, SisiTitik s, double titik) {
      final h = harga(kode);
      if (h == null || !keadaanTitik(s, titik, h, const []).gugur) {
        return const [];
      }
      return ref.watch(potretSiangProvider(kode)).value ?? const [];
    }

    final dalamDaftar = [
      for (final c in calon)
        if (masuk(c.kode, c.nilai)) c,
    ];
    final tampil = [
      for (final c in dalamDaftar)
        if (sisi == null || c.sisi == sisi) c,
    ]..sort((a, b) => bandingCalon(a, b, urutan));
    final keadaan = <CalonHarian, ({bool gugur, String? jam})>{
      for (final c in tampil)
        if (harga(c.kode) case final h?)
          c: keadaanTitik(
            c.sisi,
            c.hargaTitik,
            h,
            potret(c.kode, c.sisi, c.hargaTitik),
          ),
    };
    final ada = [
      for (final c in tampil)
        if (!(keadaan[c]?.gugur ?? false)) c,
    ];
    final gugur = [
      for (final c in tampil)
        if (keadaan[c]?.gugur ?? false) c,
    ];

    // CM32, CM34.
    final titik = ref.watch(titikSiangProvider).value;
    final titikDaftar = titik == null
        ? null
        : [
            for (final t in titik)
              if (masuk(t.kode, t.nilai) && (sisi == null || t.sisi == sisi)) t,
          ];
    final sementara = !k.tampil
        ? null
        : barisSementara(
            titik: titik,
            refDate: refDate,
            harga: siang.harga,
            potret: {
              for (final t in titikDaftar ?? const <TitikSiang>[])
                t.kode: potret(t.kode, t.sisi, t.hargaTitik),
            },
            hariIni: siang.hariIni,
            status: siang.status,
          )?.where(
            (b) =>
                masuk(b.titik.kode, b.titik.nilai) &&
                (sisi == null || b.titik.sisi == sisi),
          ).toList();

    String idCalon(CalonHarian c) =>
        '${c.kode}-${c.sisi.name}-${kunciHari(c.tanggalTitik)}';
    String idSementara(BarisSementara b) =>
        's-${b.titik.kode}-${b.titik.sisi.name}';
    _urut = [
      for (final b in sementara ?? const <BarisSementara>[])
        _Pilihan(
          id: idSementara(b),
          kode: b.titik.kode,
          sisi: b.titik.sisi,
          tanggalTitik: b.titik.tanggal,
          sementara: true,
        ),
      for (final c in [...ada, ...gugur])
        _Pilihan(
          id: idCalon(c),
          kode: c.kode,
          sisi: c.sisi,
          tanggalTitik: c.tanggalTitik,
          sementara: keadaan[c]?.gugur ?? false,
          calon: c,
        ),
    ];
    // CM11. Kartu tidak pernah menunjuk baris yang tersaring.
    final terpilih =
        _urut.where((p) => p.id == _dipilih).firstOrNull ?? _urut.firstOrNull;
    // CM36. Fokus ikut pindah supaya panah berlanjut dari baris yang diklik.
    void pilih(String id) {
      setState(() => _dipilih = id);
      _simpul(id).requestFocus();
    }

    final status = statusCalon(malam, refDate);
    final namaDaftar = switch (lingkup) {
      LingkupDaftar.watchlist => 'Watchlist',
      LingkupDaftar.broker => 'Broker',
      LingkupDaftar.semua => 'daftar ini',
    };
    final jenisKosong = sisi == null ? '' : ' ${namaSisi(sisi)}';
    final banyakSaham = switch (lingkup) {
      LingkupDaftar.watchlist => daftar.pilihan.length,
      LingkupDaftar.broker => daftar.broker.length,
      LingkupDaftar.semua => null,
    };
    final sahamBerisi = {for (final c in tampil) c.kode}.length;
    final dari = banyakSaham == null
        ? 'dari $sahamBerisi saham'
        : 'dari $sahamBerisi dari $banyakSaham saham $namaDaftar';
    final ketCalon = k.dipakai
        ? '${ada.length} masih ada, ${gugur.length} gugur siang ini, $dari'
        : '${tampil.length} calon, $dari';
    final terbaru = waktuHargaTerbaru(siang.harga.values, siang.hariIni);
    final judulHarga = k.dipakai && terbaru != null
        ? 'Harga ${jamWib(terbaru)}'
        : 'Tutup';

    List<Kolom> isiCalon(CalonHarian c) {
      final g = keadaan[c]?.gugur ?? false;
      final h = harga(c.kode);
      final kini = k.dipakai ? h?.harga : c.tutup;
      final jarak = persenBertanda(
        kini == null ? null : jarakPersen(kini, c.hargaTitik),
      );
      final warna = g ? ZyColors.dim : warnaSisi(c.sisi);
      final cek = [c.cek.stoch, ?c.cek.candle, c.cek.macd];
      final nama = [
        'StochRSI berbalik',
        if (c.cek.candle != null) 'Candle penuh',
        'MACD memudar',
      ];
      final murah = c.persen == null && c.hargaTitik < 50;
      return [
        kol(
          selKode(
            c.kode,
            pilihan: daftar.pilihan.contains(c.kode),
            broker: daftar.broker.contains(c.kode),
          ),
          84,
        ),
        kol(g ? tagGugur(c.sisi) : tagSisi(c.sisi), 76),
        kol(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                c.persen == null ? teksKosong : '${c.persen}%',
                style: ZyText.isiTabelAngka.copyWith(
                  color: warna,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (c.persen != null) ...[
                const SizedBox(width: 9),
                Flexible(
                  child: Text.rich(
                    TextSpan(
                      text: teksRentang(c.rentang),
                      children: [
                        if (c.sumber?.name == 'gabungan')
                          const TextSpan(
                            text: ' gabungan',
                            style: TextStyle(color: ZyColors.warn),
                          ),
                      ],
                    ),
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: ZyText.labelStatus.copyWith(
                      color: ZyColors.dim,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ],
          ),
          156,
        ),
        kol(
          g
              ? teks(
                  'Gugur ${keadaan[c]!.jam ?? teksKosong}, sempat '
                  '${formatHargaKode(c.kode, c.sisi == SisiTitik.buy ? h!.rendah : h!.tinggi)}',
                  mono: true,
                )
              : murah
              ? teks('Harga di bawah Rp50', warna: ZyColors.dim)
              : Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: CustomPaint(
                    size: const Size(double.infinity, 14),
                    painter: _BatangRentang(c, warna),
                  ),
                ),
          154,
        ),
        kol(
          teks(c.persenAwal == null ? teksKosong : '${c.persenAwal}%', mono: true),
          62,
        ),
        kol(teks(c.umur == 1 ? '1 baru' : '${c.umur}', mono: true), 54),
        kol(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              teks(formatHargaKode(c.kode, c.hargaTitik), mono: true),
              const SizedBox(width: 8),
              Flexible(
                child: teks(
                  tanggalSingkat(c.tanggalTitik),
                  mono: true,
                  warna: ZyColors.dim,
                ),
              ),
            ],
          ),
          108,
        ),
        kol(teks(formatHargaKode(c.kode, kini), mono: true), 74, true),
        kol(teks(jarak.teks, mono: true, warna: jarak.warna), 90, true),
        kol(
          Padding(
            padding: const EdgeInsets.only(left: 14),
            child: Tooltip(
              message: [
                for (final (i, v) in cek.indexed) '${v ? '✓' : '✕'} ${nama[i]}',
              ].join('\n'),
              child: teks(
                [for (final v in cek) v ? '✓' : '✕'].join(' '),
                mono: true,
              ),
            ),
          ),
        ),
        kol(
          teks(
            teksMiliar(c.nilai),
            mono: true,
            warna: (c.nilai ?? 0) >= nilaiMinimalCalon
                ? ZyColors.textBright
                : ZyColors.warn,
          ),
          66,
          true,
        ),
      ];
    }

    Widget barisCalon(CalonHarian c) {
      final id = idCalon(c);
      final g = keadaan[c]?.gugur ?? false;
      return BarisPilih(
        key: Key('cm-baris-$id'),
        fokus: _simpul(id),
        terpilih: terpilih?.id == id,
        onPilih: () => pilih(id),
        label:
            '${c.kode} ${namaSisi(c.sisi)}${g ? ' gugur' : ''}, potensi '
            '${c.persen == null ? 'tidak ada' : '${c.persen} persen'}, '
            'hari ke ${c.umur}',
        kolom: isiCalon(c),
      );
    }

    List<Kolom> isiSementara(BarisSementara b) {
      final kode = b.titik.kode;
      final jarak = persenBertanda(
        jarakPersen(b.harga.harga, b.titik.hargaTitik),
      );
      return [
        kol(
          selKode(
            kode,
            pilihan: daftar.pilihan.contains(kode),
            broker: daftar.broker.contains(kode),
          ),
          84,
        ),
        kol(
          b.gugur
              ? tagGugur(b.titik.sisi)
              : tagSisi(b.titik.sisi, putus: true),
          134,
        ),
        kol(teks(formatHargaKode(kode, b.titik.hargaTitik), mono: true), 108),
        kol(teks(formatHargaKode(kode, b.harga.harga), mono: true), 74, true),
        kol(teks(jarak.teks, mono: true, warna: jarak.warna), 90, true),
        kol(
          b.gugur
              ? const SizedBox()
              : Padding(
                  padding: const EdgeInsets.only(left: 26),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 140,
                        height: 14,
                        child: CustomPaint(
                          painter: _BatangJarak(
                            b.jarak,
                            warnaSisi(b.titik.sisi),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      teks(
                        b.jarak == null
                            ? teksKosong
                            : '${formatDesimal(b.jarak, 2)}×',
                        mono: true,
                      ),
                    ],
                  ),
                ),
          292,
        ),
        kol(
          teks(
            b.gugur ? 'gugur ${b.jamGugur ?? teksKosong}' : 'masih ada',
            warna: b.gugur ? ZyColors.dim : ZyColors.text,
          ),
        ),
        kol(
          teks(
            teksMiliar(b.titik.nilai),
            mono: true,
            warna: (b.titik.nilai ?? 0) >= nilaiMinimalCalon
                ? ZyColors.textBright
                : ZyColors.warn,
          ),
          66,
          true,
        ),
      ];
    }

    final pesanStatus = [
      if (status == FreshnessStatus.sebagian && malam != null)
        ...pesanSebagian(malam, switch (lingkup) {
          LingkupDaftar.watchlist => daftar.pilihan,
          LingkupDaftar.broker => daftar.broker,
          LingkupDaftar.semua => null,
        }),
      if (status == FreshnessStatus.basi && malam != null)
        'Calon ini dari perhitungan ${tanggalSingkat(malam.tanggal)}. Malam '
            'sesudahnya belum dihitung.',
    ];

    Widget? bagianSementara;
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
      final kepala = kepalaSiang(
        status: k.status,
        harga: siang.harga.values,
        putaran: siang.putaran,
        hariIni: siang.hariIni,
        sekarang: siang.sekarang,
      );
      bagianSementara = Kotak(
        judul: 'Sementara hari ini',
        ket: sementara == null || kalimat != null
            ? null
            : '$masih masih ada, ${sementara.length - masih} gugur',
        kanan: const Text(
          'Watchlist tiap 5 menit, saham lain tiap 10 menit',
          style: ZyText.keterangan,
        ),
        anak: [
          if (k.status == FreshnessStatus.sebagian)
            Catatan(
              'Harga ${kepala.keterangan.split(' ').first} saham belum terambil '
              'pada putaran terakhir. Tandanya memakai harga sebelumnya.',
              redup: true,
            ),
          if (k.status == FreshnessStatus.basi)
            Catatan(
              'Harga berhenti di ${kepala.jam ?? teksKosong} WIB. Tanda di '
              'bawah belum memakai harga sesudahnya, jadi bisa saja sudah '
              'gugur.',
              redup: true,
            ),
          if (kalimat != null)
            Catatan(kalimat, redup: true)
          else ...[
            TabelLebar(
              anak: Column(
                children: [
                  KepalaTabel([
                    kol(judulKolom('Kode'), 84),
                    kol(judulKolom('Tanda'), 134),
                    kol(judulKolom('Titik kemarin'), 108),
                    kol(judulKolom(judulHarga), 74, true),
                    kol(judulKolom('Jarak'), 90, true),
                    kol(
                      Padding(
                        padding: const EdgeInsets.only(left: 26),
                        child: judulKolom('Jarak dalam gerak wajar'),
                      ),
                      292,
                    ),
                    kol(judulKolom('Keadaan')),
                    kol(judulKolom('Rp miliar'), 66, true),
                  ]),
                  for (final b in sementara!)
                    BarisPilih(
                      key: Key('cm-sementara-${idSementara(b)}'),
                      fokus: _simpul(idSementara(b)),
                      terpilih: terpilih?.id == idSementara(b),
                      onPilih: () => pilih(idSementara(b)),
                      label:
                          '${b.titik.kode} ${namaSisi(b.titik.sisi)} sementara, '
                          '${b.gugur ? 'gugur' : 'masih ada'}',
                      kolom: isiSementara(b),
                    ),
                ],
              ),
            ),
            const Catatan(
              'Titik kemarin masih menjadi harga terendah atau tertinggi, jadi '
              'bisa menjadi BUY atau SELL malam ini. Belum punya persen, dan '
              'bisa gugur sebelum bursa tutup.\nGaris kecil di batang jarak '
              'menandai 0,5 kali gerak wajar. Lewat dari itu, tanda jarang '
              'gugur. Ini tidak berarti harganya akan naik.',
              garis: true,
            ),
          ],
        ],
      );
    }

    final kosong = malam == null && calon.isEmpty
        ? 'Calon belum pernah dihitung. Daftar ini terisi sesudah harga malam '
              'pertama masuk.'
        : tampil.isEmpty
        ? 'Belum ada calon$jenisKosong di $namaDaftar hari ini.'
        : null;
    final bagianCalon = Kotak(
      judul: k.tampil ? 'Calon tadi malam' : 'Calon',
      ket: kosong == null ? ketCalon : null,
      anak: [
        for (final p in pesanStatus) Catatan(p, redup: true),
        if (kosong != null)
          Catatan(kosong, redup: true)
        else
          TabelLebar(
            anak: Opacity(
              // CM4. Isi lama tetap tampil, diredupkan.
              opacity: status == FreshnessStatus.basi ? 0.6 : 1,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  KepalaTabel(ruangKanan: ZyScrollBehavior.ruang, [
                    kol(judulKolom('Kode'), 84),
                    kol(judulKolom('Sinyal'), 76),
                    kol(
                      judulKolom(k.tampil ? 'Potensi\ntadi malam' : 'Potensi'),
                      156,
                    ),
                    kol(judulKolom('○ awal  ● tadi malam\n0% sampai 100%'), 154),
                    kol(judulKolom('Potensi\nawal'), 62),
                    kol(judulKolom('Hari ke'), 54),
                    kol(judulKolom('Harga titik'), 108),
                    kol(judulKolom(judulHarga), 74, true),
                    kol(judulKolom('Jarak'), 90, true),
                    kol(
                      Padding(
                        padding: const EdgeInsets.only(left: 14),
                        child: judulKolom('Tanda'),
                      ),
                    ),
                    kol(judulKolom('Rp miliar\nper hari'), 66, true),
                  ], tinggi: 42),
                  RuangGulirTetap(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: widget.tinggiBaris,
                      ),
                      child: SingleChildScrollView(
                        key: const Key('cm-gulir-calon'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final c in ada) barisCalon(c),
                            if (gugur.isNotEmpty) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                color: ZyColors.bg1,
                                child: const Text.rich(
                                  TextSpan(
                                    text: 'Gugur sementara',
                                    style: ZyText.judulPanel,
                                    children: [
                                      TextSpan(
                                        text:
                                            '   titiknya ditembus hari ini, menunggu '
                                            'kepastian dari penutupan',
                                        style: ZyText.keterangan,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              for (final c in gugur) barisCalon(c),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        Catatan(
          'Potensi adalah peluang titik ini tetap menjadi dasar atau puncak, '
          'bukan peluang untung. Angkanya dihitung dari riwayat saham itu '
          'sendiri.${k.dipakai ? ' Persennya tidak dihitung ulang siang hari.' : ''} '
          'Klik baris untuk angka gabungannya.\nTanda: StochRSI berbalik, '
          'candle penuh (hanya BUY), dan MACD memudar. ✓ terpenuhi, ✕ belum. '
          'Angka Rp miliar kuning berarti di bawah Rp5 miliar: tampil di sini, '
          'tetapi tidak ikut Catatan maju. "gabungan" berarti riwayat saham itu '
          'belum cukup.',
          garis: true,
        ),
      ],
    );

    int banyakSisi(SisiTitik s) => dalamDaftar.where((c) => c.sisi == s).length;
    Widget tombol(String label, bool nyala, VoidCallback pilih) => ZyButton(
      label: label,
      selected: nyala,
      onPressed: pilih,
    );
    void daftarKe(LingkupDaftar l) =>
        ref.read(lingkupCalonProvider.notifier).pilih(l);
    void sisiKe(SisiTitik? s) => ref.read(_sisiCalonProvider.notifier).pilih(s);
    void urutKe(UrutanCalon u) =>
        ref.read(_urutanCalonProvider.notifier).pilih(u);

    final saringan = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 18,
        runSpacing: 6,
        children: [
          Wrap(
            spacing: 4,
            children: [
              tombol(
                '$bintangWatchlist Watchlist ${daftar.pilihan.length}',
                lingkup == LingkupDaftar.watchlist,
                () => daftarKe(LingkupDaftar.watchlist),
              ),
              tombol(
                'Semua saham',
                lingkup == LingkupDaftar.semua,
                () => daftarKe(LingkupDaftar.semua),
              ),
              tombol(
                'Broker',
                lingkup == LingkupDaftar.broker,
                () => daftarKe(LingkupDaftar.broker),
              ),
              const SizedBox(width: 14),
              tombol('BUY dan SELL', sisi == null, () => sisiKe(null)),
              tombol(
                '▲ BUY ${banyakSisi(SisiTitik.buy)}',
                sisi == SisiTitik.buy,
                () => sisiKe(SisiTitik.buy),
              ),
              tombol(
                '▼ SELL ${banyakSisi(SisiTitik.sell)}',
                sisi == SisiTitik.sell,
                () => sisiKe(SisiTitik.sell),
              ),
            ],
          ),
          Wrap(
            spacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('Urutkan', style: ZyText.catatan),
              const SizedBox(width: 10),
              tombol(
                'Potensi tertinggi',
                urutan == UrutanCalon.potensi,
                () => urutKe(UrutanCalon.potensi),
              ),
              tombol(
                'Paling baru',
                urutan == UrutanCalon.baru,
                () => urutKe(UrutanCalon.baru),
              ),
              tombol(
                'Kode',
                urutan == UrutanCalon.kode,
                () => urutKe(UrutanCalon.kode),
              ),
            ],
          ),
        ],
      ),
    );

    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _panah,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          saringan,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (bagianSementara != null) ...[
                      bagianSementara,
                      const SizedBox(height: 6),
                    ],
                    bagianCalon,
                  ],
                ),
              ),
              const SizedBox(width: 4),
              SizedBox(
                width: lebarKartu,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (terpilih != null) ...[
                      _Kartu(terpilih),
                      const SizedBox(height: 6),
                    ],
                    _SahamTerkuat(siang: k.dipakai),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// CM11. Kartu di kanan.
class _Kartu extends ConsumerWidget {
  const _Kartu(this.p);

  final _Pilihan p;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Widget kartu;
    if (!p.sementara) {
      kartu = KartuPotensi(kode: p.kode, titik: p.calon!.keTitikBalik());
    } else {
      // Riwayat titik dan indikasi pendukung dihitung dari bar saham ini, yang
      // dimuat hanya saat barisnya dipilih.
      final tanda = ref
          .watch(tandaSementaraProvider(p.kode))
          .where(
            (TandaSiang t) =>
                t.sisi == p.sisi &&
                kunciHari(t.tanggalTitik) == kunciHari(p.tanggalTitik),
          )
          .firstOrNull;
      final harga = ref.watch(hargaSiangProvider(p.kode));
      kartu = tanda != null && harga != null
          ? KartuSementara(
              kode: p.kode,
              tanda: tanda,
              harga: harga,
              potret: ref.watch(potretSiangProvider(p.kode)).value ?? const [],
            )
          : BingkaiKartu(
              judul: [
                Text(p.kode, style: ZyText.kodeBar.copyWith(fontSize: 15)),
              ],
              bagian: const [
                BagianKartu(anak: [Text(teksKosong, style: ZyText.isiTabel)]),
              ],
            );
    }
    return Column(
      key: Key('cm-kartu-${p.id}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        kartu,
        const SizedBox(height: 6),
        TombolBukaDetail(p.kode),
      ],
    );
  }
}

/// CM12. BUY dan SELL baru Saham terkuat.
class _SahamTerkuat extends ConsumerWidget {
  const _SahamTerkuat({required this.siang});

  final bool siang;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final semua = ref.watch(terkuatCatatanProvider).value ?? const [];
    final malam = ref.watch(malamCatatanProvider).value;
    final baru = [
      for (final c in semua)
        if (malam != null &&
            kunciHari(c.tanggalLahir) == kunciHari(malam.tanggal))
          c,
    ];
    final baris = baru.isNotEmpty ? baru : semua.take(4).toList();
    return Kotak(
      judul: 'Saham terkuat',
      ket: 'tidak punya persen',
      anak: [
        if (siang)
          const Catatan(
            'Siang hari hanya SELL yang bisa muncul sebagai sementara, di chart '
            'Detail saham. BUY menunggu harga penutupan. Tanda terakhir dari '
            'penutupan:',
          ),
        if (baru.isEmpty)
          Catatan(
            malam == null
                ? 'Belum ada BUY atau SELL baru dari Saham terkuat.'
                : 'Belum ada BUY atau SELL baru dari Saham terkuat pada '
                      '${tanggalSingkat(malam.tanggal)}.'
                      '${baris.isEmpty ? '' : ' Yang terakhir:'}',
            redup: true,
          ),
        for (final c in baris)
          Container(
            height: 30,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: ZyColors.rowLine)),
            ),
            child: Row(
              children: [
                SizedBox(width: 62, child: teks(c.kode, mono: true, tebal: true)),
                tagSisi(c.sisi),
                const SizedBox(width: 18),
                teks(
                  tanggalSingkat(c.tanggalLahir),
                  mono: true,
                  warna: ZyColors.dim,
                ),
                const Spacer(),
                teks(
                  formatHargaKode(c.kode, c.tutupLahir * c.faktorHarga),
                  mono: true,
                ),
              ],
            ),
          ),
        const Catatan('Keuntungannya belum terbukti.', redup: true, garis: true),
      ],
    );
  }
}

/// CM8. Rentang (bayang), potensi awal (lingkaran kosong), dan potensi tadi
/// malam (titik penuh) pada skala 0 sampai 100%.
class _BatangRentang extends CustomPainter {
  const _BatangRentang(this.c, this.warna);

  final CalonHarian c;
  final Color warna;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    double x(num p) => 4 + (size.width - 8) * p / 100;
    canvas.drawLine(
      Offset(x(0), y),
      Offset(x(100), y),
      Paint()..color = ZyColors.line,
    );
    final r = c.rentang;
    if (r != null) {
      canvas.drawRect(
        Rect.fromLTRB(x(r.$1), y - 5, x(r.$2), y + 5),
        Paint()..color = warna.withValues(alpha: 0.18),
      );
    }
    final kini = c.persen;
    final awal = c.persenAwal;
    if (kini != null && awal != null) {
      canvas.drawLine(
        Offset(x(awal), y),
        Offset(x(kini), y),
        Paint()
          ..color = warna
          ..strokeWidth = 2,
      );
    }
    if (awal != null && awal != kini) {
      canvas.drawCircle(
        Offset(x(awal), y),
        4,
        Paint()..color = ZyColors.panel,
      );
      canvas.drawCircle(
        Offset(x(awal), y),
        4,
        Paint()
          ..color = ZyColors.text
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
    if (kini != null) {
      canvas.drawCircle(Offset(x(kini), y), 4.5, Paint()..color = warna);
    }
  }

  @override
  bool shouldRepaint(_BatangRentang lama) =>
      lama.c != c || lama.warna != warna;
}

/// CM34. Jarak 0 sampai 2 kali gerak wajar, garis kecil di 0,5.
class _BatangJarak extends CustomPainter {
  const _BatangJarak(this.jarak, this.warna);

  final double? jarak;
  final Color warna;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    canvas.drawRect(
      Rect.fromLTWH(0, y - 2.5, size.width, 5),
      Paint()..color = ZyColors.line,
    );
    final j = jarak;
    if (j != null) {
      final w = (j / 2).clamp(0.0, 1.0) * size.width;
      canvas.drawRect(
        Rect.fromLTWH(0, y - 2.5, w < 2 ? 2 : w, 5),
        Paint()..color = warna,
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(size.width / 4, 1, 1, size.height - 2),
      Paint()..color = ZyColors.dim,
    );
  }

  @override
  bool shouldRepaint(_BatangJarak lama) =>
      lama.jarak != jarak || lama.warna != warna;
}
