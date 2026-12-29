/// Sub tab "Catatan maju" (CM24 sampai CM31; acuan 02). Tidak memakai harga
/// siang (CM38).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/buy_sell/calon.dart';
import '../../core/buy_sell/teks_siang.dart' show jamWib;
import '../../core/buy_sell/titik_balik.dart';
import '../../core/format/format_angka.dart';
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../data/models/catatan_maju.dart';
import '../../data/repositories/catatan_maju_repository.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../detail/buy_sell/bingkai_kartu.dart';
import '../detail/buy_sell/kartu_potensi.dart';
import '../utama/data_utama.dart';
import 'bagian_buy_sell.dart';
import 'calon_hari_ini.dart' show daftarSaya;
import 'data_calon.dart';
import 'kartu_pilihan.dart';

/// Keterangan di kanan bar sub tab.
class KepalaCatatan extends ConsumerWidget {
  const KepalaCatatan({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final malam = ref.watch(malamCatatanProvider).value;
    final status = statusCalon(malam, ref.watch(tanggalAcuanProvider));
    final pada = malam?.dihitungPada;
    return Wrap(
      spacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (malam != null)
          Text(
            'Terakhir dicatat ${tanggalSingkat(malam.tanggal)}'
            '${pada == null ? '' : ', ${jamWib(pada)} WIB'}',
            style: ZyText.catatan,
          ),
        ZyStatusTag(status),
      ],
    );
  }
}

/// Versi aturan terbaru di ringkasan (CM15, CM24).
String? _versiTerbaru(MalamCatatan? m, List<RingkasCatatan> r) {
  if (m != null) return m.versi;
  final v = [for (final x in r) x.versi]..sort();
  return v.lastOrNull;
}

class CatatanMajuTab extends ConsumerStatefulWidget {
  const CatatanMajuTab({super.key});

  @override
  ConsumerState<CatatanMajuTab> createState() => _CatatanMajuTabState();
}

class _CatatanMajuTabState extends ConsumerState<CatatanMajuTab> {
  int _halaman = 1;
  int? _dipilih;

  void _saring(SaringanCatatan s) {
    setState(() => _halaman = 1);
    ref.read(saringanCatatanProvider.notifier).pilih(s);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(saringanCatatanProvider);
    final daftar = daftarSaya(ref.watch(watchlistProvider).value ?? const []);
    final semuaHalaman = [
      for (var i = 0; i < _halaman; i++)
        ref.watch(halamanCatatanProvider((s, i))),
    ];
    final baris = [for (final h in semuaHalaman) ...?h.value];
    final galat = semuaHalaman.any((h) => h.hasError);
    final memuat = semuaHalaman.any((h) => h.isLoading && !h.hasValue);
    final jumlah = ref.watch(hitungCatatanProvider(s)).value;
    final ringkas = ref.watch(ringkasCatatanProvider).value ?? const [];
    final malam = ref.watch(malamCatatanProvider).value;
    final versi = _versiTerbaru(malam, ringkas);
    final ringkasKini = [
      for (final r in ringkas)
        if (r.versi == versi) r,
    ];
    final ketepatan = [
      for (final k
          in ref.watch(ketepatanCatatanProvider).value ??
              const <KetepatanCatatan>[])
        if (k.versi == versi) k,
    ];
    final terpilih =
        baris.where((c) => c.id == _dipilih).firstOrNull ?? baris.firstOrNull;

    Widget tombol(String label, bool nyala, SaringanCatatan ke) => ZyButton(
      label: label,
      selected: nyala,
      onPressed: () => _saring(ke),
    );
    SaringanCatatan dengan({
      LingkupDaftar? lingkup,
      (JenisCatatan?,)? jenis,
      (SisiTitik?,)? sisi,
      StatusSaring? status,
    }) => (
      lingkup: lingkup ?? s.lingkup,
      jenis: jenis == null ? s.jenis : jenis.$1,
      sisi: sisi == null ? s.sisi : sisi.$1,
      status: status ?? s.status,
    );

    final saringan = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: Wrap(
        spacing: 18,
        runSpacing: 6,
        children: [
          Wrap(
            spacing: 4,
            children: [
              for (final (l, n) in const [
                (LingkupDaftar.watchlist, '$bintangWatchlist Watchlist'),
                (LingkupDaftar.semua, 'Semua saham'),
                (LingkupDaftar.broker, 'Broker'),
              ])
                tombol(n, s.lingkup == l, dengan(lingkup: l)),
            ],
          ),
          Wrap(
            spacing: 4,
            children: [
              for (final (j, n) in const [
                (null, 'Semua jenis'),
                (JenisCatatan.titikBalik, 'Titik balik'),
                (JenisCatatan.terkuat, 'Saham terkuat'),
              ])
                tombol(n, s.jenis == j, dengan(jenis: (j,))),
            ],
          ),
          Wrap(
            spacing: 4,
            children: [
              for (final (x, n) in const [
                (null, 'BUY dan SELL'),
                (SisiTitik.buy, '▲ BUY'),
                (SisiTitik.sell, '▼ SELL'),
              ])
                tombol(n, s.sisi == x, dengan(sisi: (x,))),
            ],
          ),
          Wrap(
            spacing: 4,
            children: [
              for (final (x, n) in const [
                (StatusSaring.semua, 'Semua status'),
                (StatusSaring.berjalan, 'Berjalan'),
                (StatusSaring.selesai, 'Selesai'),
              ])
                tombol(n, s.status == x, dengan(status: x)),
            ],
          ),
        ],
      ),
    );

    final kosong = malam == null && baris.isEmpty && ringkas.isEmpty
        ? 'Belum ada catatan. Catatan dimulai sesudah malam pertama dihitung.'
        : baris.isEmpty
        ? 'Catatan dimulai ${_mulai(ringkas)}. Hasil pertama muncul 1 minggu '
              'sesudah sinyal pertama.'
        : null;
    final ket = jumlah == null
        ? null
        : '${jumlah.total - jumlah.selesai - jumlah.dihentikan} berjalan, '
              '${jumlah.selesai} selesai'
              '${jumlah.dihentikan == 0 ? '' : ', ${jumlah.dihentikan} dihentikan'}';

    final tabel = Kotak(
      judul: jumlah == null
          ? 'Catatan'
          : '${formatRibuanCatatan(jumlah.total)} catatan',
      ket: ket,
      anak: [
        if (galat)
          const Catatan('Catatan tidak bisa dibaca. Periksa koneksi.')
        else if (memuat && baris.isEmpty)
          const Catatan('Memuat catatan…', redup: true)
        else if (kosong != null)
          Catatan(kosong, redup: true)
        else
          TabelLebar(
            anak: Column(
              children: [
                KepalaTabel([
                  kol(judulKolom('Lahir'), 58),
                  kol(judulKolom('Kode'), 76),
                  kol(judulKolom('Jenis'), 100),
                  kol(judulKolom('Sinyal'), 74),
                  kol(judulKolom('Potensi\nawal'), 64),
                  kol(judulKolom('Status titik'), 112),
                  kol(judulKolom('Harga\nacuan'), 70, true),
                  kol(judulKolom('1 minggu'), 70, true),
                  kol(judulKolom('2 minggu'), 70, true),
                  kol(judulKolom('3 minggu'), 70, true),
                  kol(
                    Padding(
                      padding: const EdgeInsets.only(left: 18),
                      child: judulKolom('Hasil'),
                    ),
                  ),
                  kol(judulKolom('Hari\nberjalan'), 66, true),
                ], tinggi: 42),
                for (final c in baris)
                  BarisPilih(
                    key: Key('cm-catatan-${c.id}'),
                    terpilih: terpilih?.id == c.id,
                    onPilih: () => setState(() => _dipilih = c.id),
                    label:
                        '${c.kode} ${namaSisi(c.sisi)}, lahir '
                        '${tanggalSingkat(c.tanggalLahir)}',
                    kolom: _isiCatatan(c, daftar),
                  ),
              ],
            ),
          ),
        if (jumlah != null && baris.length < jumlah.total && !galat)
          Padding(
            padding: const EdgeInsets.all(8),
            child: Center(
              child: ZyButton(
                key: const Key('cm-muat-lagi'),
                label: 'Muat $barisPerHalamanCatatan lagi',
                onPressed: memuat ? null : () => setState(() => _halaman++),
              ),
            ),
          ),
        const Catatan(
          'Potensi adalah peluang titik ini tetap menjadi dasar atau puncak, '
          'bukan peluang untung.',
          garis: true,
        ),
      ],
    );

    final selesai = ringkasKini.fold(0, (n, r) => n + r.selesai);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 6),
        const _Alur(),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _Hasil(ringkasKini)),
            const SizedBox(width: 4),
            SizedBox(width: lebarKartu, child: _Ketepatan(ketepatan)),
          ],
        ),
        saringan,
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: tabel),
            const SizedBox(width: 4),
            SizedBox(
              width: lebarKartu,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (terpilih != null) ...[
                    _KartuCatatan(terpilih),
                    const SizedBox(height: 6),
                  ],
                  _Pengingat(selesai),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// CM30.
  String _mulai(List<RingkasCatatan> r) {
    final t = [for (final x in r) ?x.mulai]..sort();
    return t.isEmpty ? teksKosong : tanggalSingkat(t.first);
  }
}

/// Jumlah dengan titik ribuan.
String formatRibuanCatatan(int n) => formatDesimal(n, 0);

List<Kolom> _isiCatatan(
  CatatanMaju c,
  ({Set<String> pilihan, Set<String> broker}) daftar,
) {
  Widget persen(double? x) {
    final p = persenBertanda(x);
    return teks(p.teks, mono: true, warna: p.warna);
  }

  final status = teksStatusTitik(c.statusTitik, c.sisi, c.jenis);
  final gugur = c.statusTitik == StatusTitik.gugur;
  final tglStatus = c.tanggalStatus;
  final buy = c.sisi == SisiTitik.buy;
  final (hasil, warnaHasil) = switch (c.hasil) {
    HasilCatatan.target => (
      '${buy ? '▲' : '▼'} ${teksHasil(c.hasil, c.sisi, c.jenis)}',
      ZyColors.accent,
    ),
    HasilCatatan.batas => (
      '${buy ? '▼' : '▲'} ${teksHasil(c.hasil, c.sisi, c.jenis)}',
      ZyColors.warn,
    ),
    HasilCatatan.tidak => (
      teksHasil(c.hasil, c.sisi, c.jenis),
      ZyColors.textBright,
    ),
    null => (
      switch (c.status) {
        StatusCatatan.menunggu => 'Menunggu hari pertama',
        StatusCatatan.berjalan => 'Berjalan',
        StatusCatatan.dihentikan => 'Dihentikan',
        StatusCatatan.selesai || null => teksKosong,
      },
      ZyColors.dim,
    ),
  };
  final acuan = c.hargaAcuan;
  return [
    kol(teks(tanggalSingkat(c.tanggalLahir), mono: true), 58),
    kol(
      selKode(
        c.kode,
        pilihan: daftar.pilihan.contains(c.kode),
        broker: daftar.broker.contains(c.kode),
      ),
      76,
    ),
    kol(
      teks(
        c.jenis == JenisCatatan.terkuat ? 'Saham terkuat' : 'Titik balik',
      ),
      100,
    ),
    kol(tagSisi(c.sisi), 74),
    kol(
      teks(c.persenAwal == null ? teksKosong : '${c.persenAwal}%', mono: true),
      64,
    ),
    kol(
      teks(
        gugur && tglStatus != null
            ? '$status ${tanggalSingkat(tglStatus)}'
            : status,
        warna: gugur ? ZyColors.dim : null,
      ),
      112,
    ),
    kol(
      teks(
        acuan == null
            ? teksKosong
            : formatHargaKode(c.kode, acuan * c.faktorHarga),
        mono: true,
      ),
      70,
      true,
    ),
    kol(persen(c.minggu1), 70, true),
    kol(persen(c.minggu2), 70, true),
    kol(persen(c.minggu3), 70, true),
    kol(
      Padding(
        padding: const EdgeInsets.only(left: 18),
        child: teks(hasil, warna: warnaHasil),
      ),
    ),
    kol(teks('${c.hari}', mono: true, warna: ZyColors.dim), 66, true),
  ];
}

/// Pita penjelas alur pencatatan.
class _Alur extends StatelessWidget {
  const _Alur();

  @override
  Widget build(BuildContext context) {
    Widget sel(String judul, String isi, [int lebar = 1]) => Expanded(
      flex: lebar,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: const BoxDecoration(
          border: Border(right: BorderSide(color: ZyColors.line)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(judul, style: ZyText.judulPanel),
            const SizedBox(height: 3),
            Text(isi, style: ZyText.keterangan),
          ],
        ),
      ),
    );
    return Kotak(
      anak: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              sel(
                'Tercatat sendiri tiap malam',
                'Tidak ada yang perlu kamu isi. App hanya membaca.',
                2,
              ),
              sel(
                'Malam pertama',
                'Sinyal baru dicatat dan potensi awalnya dikunci.',
              ),
              sel('Tiap malam', 'Potensi diperbarui sampai hari ke-9.'),
              sel(
                'Hari ke-10',
                'Titiknya jadi dasar atau puncak, atau sudah gugur.',
              ),
              sel('1, 2, 3 minggu', 'Hasil harga ditulis, lalu catatan selesai.'),
            ],
          ),
        ),
      ],
    );
  }
}

/// CM24. Ringkasan; empat baris selalu tampil.
class _Hasil extends StatelessWidget {
  const _Hasil(this.ringkas);

  final List<RingkasCatatan> ringkas;

  @override
  Widget build(BuildContext context) {
    Widget baris(JenisCatatan j, SisiTitik s) {
      final r = ringkas
          .where((x) => x.jenis == j && x.sisi == s)
          .firstOrNull;
      final selesai = r?.selesai ?? 0;
      final cukup = selesai >= selesaiMinimalRingkas;
      Widget angka(String utama, String? lain, [Color? warna]) => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          teks(utama, mono: true, tebal: true, warna: warna),
          if (lain != null)
            teks('saham lain $lain', mono: true, warna: ZyColors.dim),
        ],
      );
      String p(double? x) => x == null ? teksKosong : '${formatDesimal(x, 0)}%';
      Widget nilai(double? x, double? lain) =>
          cukup ? angka(p(x), p(lain)) : angka(teksKosong, null);
      final med = persenBertanda(r?.median);
      final medLain = persenBertanda(r?.bandingMedian);
      return Container(
        key: Key('cm-ringkas-${j.name}-${s.name}'),
        height: 47,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 160,
              child: Row(
                children: [
                  tagSisi(s),
                  const SizedBox(width: 8),
                  teks(
                    j == JenisCatatan.terkuat ? 'Saham terkuat' : 'Titik balik',
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 64,
              child: teks(
                r == null ? '0' : formatRibuanCatatan(r.tercatat),
                mono: true,
              ),
            ),
            SizedBox(
              width: 190,
              child: cukup
                  ? teks(formatRibuanCatatan(selesai), mono: true)
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            teks(
                              '$selesai dari $selesaiMinimalRingkas',
                              mono: true,
                            ),
                            const SizedBox(width: 6),
                            teks('belum cukup data', warna: ZyColors.dim),
                          ],
                        ),
                        const SizedBox(height: 4),
                        SizedBox(
                          width: 144,
                          child: LinearProgressIndicator(
                            value: selesai / selesaiMinimalRingkas,
                            minHeight: 4,
                            color: ZyColors.warn,
                            backgroundColor: ZyColors.line,
                          ),
                        ),
                      ],
                    ),
            ),
            Expanded(child: nilai(r?.target, r?.bandingTarget)),
            Expanded(child: nilai(r?.batas, r?.bandingBatas)),
            Expanded(child: nilai(r?.tidak, r?.bandingTidak)),
            Expanded(
              child: cukup
                  ? angka(med.teks, medLain.teks, med.warna)
                  : angka(teksKosong, null),
            ),
          ],
        ),
      );
    }

    final dihentikan = ringkas.fold(0, (n, r) => n + r.dihentikan);
    return Kotak(
      judul: 'Hasil dalam 3 minggu',
      ket: 'dibanding saham lain pada tanggal yang sama',
      anak: [
        TabelLebar(
          anak: Column(
            children: [
              Container(
                height: 31,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: ZyColors.line)),
                ),
                child: Row(
                  children: [
                    SizedBox(width: 160, child: judulKolom('Jenis dan sinyal')),
                    SizedBox(width: 64, child: judulKolom('Tercatat')),
                    SizedBox(width: 190, child: judulKolom('Selesai')),
                    Expanded(child: judulKolom('Naik / turun 10% dulu')),
                    Expanded(child: judulKolom('Titiknya jebol dulu')),
                    Expanded(child: judulKolom('Tidak keduanya')),
                    Expanded(child: judulKolom('Median 3 minggu')),
                  ],
                ),
              ),
              baris(JenisCatatan.titikBalik, SisiTitik.buy),
              baris(JenisCatatan.titikBalik, SisiTitik.sell),
              baris(JenisCatatan.terkuat, SisiTitik.buy),
              baris(JenisCatatan.terkuat, SisiTitik.sell),
            ],
          ),
          minimal: 900,
        ),
        Catatan(
          'Persen baru ditulis setelah $selesaiMinimalRingkas catatan selesai. '
          'Naik (BUY) atau turun (SELL) dihitung dari harga buka esok harinya. '
          'Belum termasuk biaya, bukan simulasi untung rugi.'
          '${dihentikan == 0 ? '' : ' $dihentikan catatan dihentikan tidak ikut dihitung.'}',
          redup: true,
        ),
      ],
    );
  }
}

/// CM25. Potensi awal dibanding kenyataan.
class _Ketepatan extends StatelessWidget {
  const _Ketepatan(this.baris);

  final List<KetepatanCatatan> baris;

  static const _nama = ['sampai 35%', '36–50%', '51–65%', 'di atas 65%'];

  @override
  Widget build(BuildContext context) {
    Widget sel(String angka, int kelompok) {
      final k = baris
          .where((x) => x.angka == angka && x.kelompok == kelompok)
          .firstOrNull;
      final n = k?.jumlah ?? 0;
      final ditulis = k?.ditulis;
      final nyata = k?.nyata;
      if (ditulis == null || nyata == null) {
        return teks(
          '$n dari $selesaiMinimalRingkas',
          mono: true,
          warna: ZyColors.dim,
        );
      }
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: teks(
                  '${formatDesimal(ditulis, 0)}% → ${formatDesimal(nyata, 0)}%',
                  mono: true,
                ),
              ),
              teks('$n×', mono: true, warna: ZyColors.dim),
            ],
          ),
          const SizedBox(height: 4),
          CustomPaint(
            size: const Size(double.infinity, 10),
            painter: _DuaTitik(ditulis, nyata),
          ),
        ],
      );
    }

    Widget garis(Widget nama, Widget a, Widget b, double tinggi) => Container(
      height: tinggi,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
      ),
      child: Row(
        children: [
          SizedBox(width: 92, child: nama),
          Expanded(child: a),
          const SizedBox(width: 10),
          Expanded(child: b),
        ],
      ),
    );

    return Kotak(
      judul: 'Potensi awal dibanding kenyataan',
      anak: [
        garis(
          judulKolom('Ditulis'),
          judulKolom('Angka per saham\n○ ditulis ● nyata'),
          judulKolom('Angka gabungan\n○ ditulis ● nyata'),
          45,
        ),
        for (var i = 1; i <= 4; i++)
          garis(teks(_nama[i - 1]), sel('saham', i), sel('gabungan', i), 44),
        const Catatan(
          'Makin rapat dua titiknya, makin tepat angkanya.',
          redup: true,
        ),
      ],
    );
  }
}

class _DuaTitik extends CustomPainter {
  const _DuaTitik(this.ditulis, this.nyata);

  final double ditulis;
  final double nyata;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    double x(double p) => 5 + (size.width - 10) * p / 100;
    canvas.drawLine(
      Offset(0, y),
      Offset(size.width, y),
      Paint()..color = ZyColors.line,
    );
    final isi = Paint()..color = ZyColors.accent;
    canvas.drawLine(
      Offset(x(ditulis), y),
      Offset(x(nyata), y),
      isi..strokeWidth = 2,
    );
    canvas.drawCircle(Offset(x(nyata), y), 4, isi);
    canvas.drawCircle(
      Offset(x(ditulis), y),
      4,
      Paint()
        ..color = ZyColors.text
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_DuaTitik lama) =>
      lama.ditulis != ditulis || lama.nyata != nyata;
}

/// CM28. Kartu satu catatan.
class _KartuCatatan extends StatelessWidget {
  const _KartuCatatan(this.c);

  final CatatanMaju c;

  @override
  Widget build(BuildContext context) {
    final f = c.faktorHarga;
    final catatan = [
      if (f != 1) 'Harga disesuaikan stock split',
      if (c.terlambat) 'Dicatat terlambat',
      if (c.statusTitik == StatusTitik.gugur && c.tanggalStatus != null)
        'Gugur ${tanggalSingkat(c.tanggalStatus!)}',
    ];
    final Widget kartu;
    if (c.jenis == JenisCatatan.titikBalik) {
      final harian = [
        for (final h in c.harian)
          NilaiHarian(
            umur: h.umur,
            tanggal: h.tanggal,
            tutup: h.tutup * f,
            nilai: h.nilai,
          ),
      ];
      final akhir = harian.lastOrNull;
      kartu = KartuPotensi(
        kode: c.kode,
        titik: TitikBalik(
          indeks: 0,
          sisi: c.sisi,
          umur: c.statusTitik == StatusTitik.pasti ? 10 : akhir?.umur ?? 1,
          tanggal: c.tanggalTitik,
          harga: c.hargaTitik * f,
          harian: harian,
          sekarang: akhir?.nilai,
        ),
      );
    } else {
      Widget isi(String a, String b) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Expanded(child: Text(a, style: ZyText.keterangan)),
            Text(b, style: ZyText.isiTabelAngka),
          ],
        ),
      );
      kartu = BingkaiKartu(
        judul: [
          Text(c.kode, style: ZyText.kodeBar.copyWith(fontSize: 15)),
          const SizedBox(width: 10),
          tagSisi(c.sisi),
          const SizedBox(width: 10),
          const Text('Saham terkuat', style: ZyText.catatan),
        ],
        bagian: [
          BagianKartu(
            anak: [
              isi('Potensi awal', teksKosong),
              isi('Sebab', teksSebab(c.sebab)),
              isi('Batas', formatHargaKode(c.kode, c.hargaTitik * f)),
              isi(
                'Tutup saat dicatat',
                formatHargaKode(c.kode, c.tutupLahir * f),
              ),
              const SizedBox(height: 6),
              const Text(
                'Saham terkuat tidak punya persen.',
                style: ZyText.keterangan,
              ),
            ],
          ),
        ],
      );
    }
    return Column(
      key: Key('cm-kartu-catatan-${c.id}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        kartu,
        for (final t in catatan)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(t, style: ZyText.keterangan),
          ),
        const SizedBox(height: 6),
        TombolBukaDetail(c.kode),
      ],
    );
  }
}

/// CM29 (U). Hanya tulisan; tidak menjalankan apa pun.
class _Pengingat extends StatelessWidget {
  const _Pengingat(this.selesai);

  final int selesai;

  @override
  Widget build(BuildContext context) => Kotak(
    judul: 'Pengingat machine learning',
    kanan: const ZyTag(ZyTagVarian.sebagian, label: 'USULAN'),
    anak: [
      Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('Catatan selesai', style: ZyText.isiTabel),
                ),
                Text(
                  '${formatRibuanCatatan(selesai)} dari $selesaiUntukModel',
                  style: ZyText.isiTabelAngka,
                ),
              ],
            ),
            const SizedBox(height: 7),
            LinearProgressIndicator(
              value: (selesai / selesaiUntukModel).clamp(0.0, 1.0),
              minHeight: 5,
              color: ZyColors.ml,
              backgroundColor: ZyColors.line,
            ),
            if (selesai >= selesaiUntukModel) ...[
              const SizedBox(height: 9),
              Text(
                'Sudah 300 catatan. Saatnya membahas model peluang naik 10%.',
                style: ZyText.isiTabel.copyWith(color: ZyColors.textBright),
              ),
            ],
          ],
        ),
      ),
    ],
  );
}
