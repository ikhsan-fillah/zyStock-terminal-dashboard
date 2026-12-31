/// Cara membaca tanda BUY SELL (MJ1 sampai MJ4). Teks dan angka dari
/// `teks_penjelasan.dart`, sama dengan desktop.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/buy_sell/tabel_peluang.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../detail/buy_sell/teks_penjelasan.dart';
import 'rute_seluler.dart';

/// MJ4. Selalu ada.
const String catatanBursaKeluar =
    'Data riset hampir tidak memuat saham yang sudah keluar dari bursa, jadi '
    'hasil sebenarnya bisa lebih buruk.';

/// MJ2. Bagian penjelasan.
enum BagianBaca {
  tanda('Membaca tanda'),
  asal('Asal persen'),
  uji('Hasil uji'),
  arti('Arti label');

  const BagianBaca(this.label);

  final String label;
}

/// Saham terkuat tanpa "Asal persen".
List<BagianBaca> bagianBaca({required bool terkuat}) => [
  for (final b in BagianBaca.values)
    if (!terkuat || b != BagianBaca.asal) b,
];

/// Umur (hari) dan batas jarak yang ditampilkan di "Asal persen".
const List<int> umurTampil = [1, 2, 3, 5, 7, 9];
const List<String> kolomJarak = ['≤0,5', '≤1', '≤1,5', '≤2', '≤3', '>3'];
const List<String> _rentangJarak = [
  'sampai 0,5',
  '0,5 sampai 1',
  '1 sampai 1,5',
  '1,5 sampai 2',
  '2 sampai 3',
  'lebih dari 3',
];

/// MJ3. Angka gabungan calon dasar.
int persenKotak(int umur, int kolom) =>
    tabelPeluang[SisiTitik.buy]![umur - 1][kolom];

String kalimatKotak(int umur, int kolom) =>
    'Calon dasar umur $umur hari, harga ${_rentangJarak[kolom]} kali gerak '
    'harian dari titiknya';

/// Teks desktop menyebut "Klik"; di HP "Ketuk".
String _hp(String t) => t.replaceAll('Klik', 'Ketuk');

class LayarPenjelasanBuySellHp extends StatefulWidget {
  const LayarPenjelasanBuySellHp({super.key});

  @override
  State<LayarPenjelasanBuySellHp> createState() => _PenjelasanHpState();
}

class _PenjelasanHpState extends State<LayarPenjelasanBuySellHp> {
  bool _terkuat = false;
  BagianBaca _bagian = BagianBaca.tanda;
  (int, int) _kotak = (2, 2);

  @override
  Widget build(BuildContext context) {
    final bagian = bagianBaca(terkuat: _terkuat);
    final tampil = bagian.contains(_bagian) ? _bagian : BagianBaca.tanda;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            Row(
              children: [
                TombolBulat(
                  ikon: JenisIkon.kembali,
                  label: 'Kembali',
                  onTekan: () => context.canPop()
                      ? context.pop()
                      : context.go(rutBuySellSeluler),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Cara membaca BUY SELL',
                      style: HurufSeluler.judul(18),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Persen itu peluang titiknya bertahan, bukan peluang untung.',
              style: HurufSeluler.judul(30),
            ),
            const SizedBox(height: 14),
            SegmenSeluler<bool>(
              pilihan: const [false, true],
              nilai: _terkuat,
              label: (t) => t ? 'Saham terkuat' : 'Titik balik',
              onPilih: (t) => setState(() => _terkuat = t),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final b in bagian)
                  ChipPil(
                    label: b.label,
                    terpilih: b == tampil,
                    onTekan: () => setState(() => _bagian = b),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            ...switch (tampil) {
              BagianBaca.tanda => _tanda(),
              BagianBaca.asal => _asal(),
              BagianBaca.uji => _uji(),
              BagianBaca.arti => _arti(),
            },
            const SizedBox(height: 16),
            Text(
              catatanBursaKeluar,
              style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kartu(String judul, List<String> butir) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: KartuSeluler(
      isi: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(judul, style: HurufSeluler.isi(15, berat: FontWeight.w800)),
          for (final b in butir)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                '• ${_hp(b)}',
                style: HurufSeluler.isi(14, warna: WarnaSeluler.teks2),
              ),
            ),
        ],
      ),
    ),
  );

  List<Widget> _tanda() => _terkuat
      ? [
          _kartu('BUY', butirTerkuatBuy),
          _kartu('SELL', butirTerkuatSell),
          _kartu('Tren patah', butirTrenPatah),
        ]
      : [
          _kartu('BUY dan SELL pasti', butirTitikBalik),
          _kartu('BUY dan SELL berpersen', butirCalon),
          _kartu('Yang dipakai untuk memutuskan', butirPutusan(true)),
        ];

  List<Widget> _asal() {
    final (umur, kolom) = _kotak;
    final nilai = persenKotak(umur, kolom);
    final tinta = WarnaSeluler.dasar;
    return [
      KartuSeluler(
        warna: WarnaSeluler.lavender,
        child: Semantics(
          liveRegion: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                kalimatKotak(umur, kolom),
                style: HurufSeluler.isi(
                  14,
                  berat: FontWeight.w700,
                  warna: tinta,
                ),
              ),
              Text('$nilai%', style: HurufSeluler.judul(72, warna: tinta)),
              Text(
                'tetap menjadi dasar pada riwayat semua saham',
                style: HurufSeluler.isi(
                  14,
                  berat: FontWeight.w700,
                  warna: tinta,
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 8),
      KartuSeluler(
        isi: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Ketuk satu kotak',
              style: HurufSeluler.isi(15, berat: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                SizedBox(
                  width: 36,
                  child: Text(
                    'hari',
                    style: HurufSeluler.isi(12, warna: WarnaSeluler.teks3),
                  ),
                ),
                for (final k in kolomJarak)
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        k,
                        style: HurufSeluler.isi(12, warna: WarnaSeluler.teks3),
                      ),
                    ),
                  ),
              ],
            ),
            for (final u in umurTampil)
              Row(
                children: [
                  SizedBox(
                    width: 36,
                    child: Text(
                      '$u',
                      style: HurufSeluler.isi(13, berat: FontWeight.w800),
                    ),
                  ),
                  for (var c = 0; c < kolomJarak.length; c++)
                    Expanded(child: _selPeluang(u, c)),
                ],
              ),
            const SizedBox(height: 8),
            Text(
              'Kolom: jarak harga dari titik, dalam kali gerak harian '
              'rata-rata (ATR 14).',
              style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      for (final p in paragrafAsal) _paragraf(_hp(p)),
    ];
  }

  Widget _selPeluang(int umur, int kolom) {
    final v = persenKotak(umur, kolom);
    final pilih = _kotak == (umur, kolom);
    final warna = Color.lerp(
      WarnaSeluler.permukaan3,
      WarnaSeluler.lavender,
      ((v - 25) / 75).clamp(0.0, 1.0),
    )!;
    return Semantics(
      container: true,
      button: true,
      selected: pilih,
      label: '${kalimatKotak(umur, kolom)}: $v persen',
      excludeSemantics: true,
      onTap: () => setState(() => _kotak = (umur, kolom)),
      child: GestureDetector(
        key: Key('peluang-$umur-$kolom'),
        onTap: () => setState(() => _kotak = (umur, kolom)),
        child: Container(
          height: 44,
          margin: const EdgeInsets.all(2),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: warna,
            borderRadius: BorderRadius.circular(10),
            border: pilih
                ? Border.all(color: WarnaSeluler.kunyit, width: 2.5)
                : null,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '$v',
              style: HurufSeluler.isi(
                14,
                berat: FontWeight.w800,
                warna: v > 60 ? WarnaSeluler.dasar : WarnaSeluler.teks,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _paragraf(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(t, style: HurufSeluler.isi(14, warna: WarnaSeluler.teks2)),
  );

  /// Tabel desktop di HP: satu kartu per baris, tiap angka berjudul kolomnya.
  List<Widget> _baris(List<List<String>> tabel) => [
    for (final b in tabel.skip(1))
      _kartu(b.first, [
        for (var i = 1; i < b.length; i++) '${tabel.first[i]}: ${b[i]}',
      ]),
  ];

  List<Widget> _uji() => _terkuat
      ? [
          _paragraf(tabelUjiTerkuat.first.first),
          ..._baris(tabelUjiTerkuat),
          _paragraf(catatanUjiTerkuat),
        ]
      : [
          _paragraf(tabelUjiPotensi.first.first),
          ..._baris(tabelUjiPotensi),
          _paragraf(catatanUjiPotensi),
          _paragraf(tabelUjiCandle.first.first),
          ..._baris(tabelUjiCandle),
          _paragraf(catatanUjiCandle),
        ];

  List<Widget> _arti() => [
    ..._baris(tabelArtiLabel),
    _paragraf(catatanArtiLabel),
  ];
}
