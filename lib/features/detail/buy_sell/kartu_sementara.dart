/// LB6. Kartu sementara (acuan 07, 05h, 05n). Masukannya data biasa.
library;

import 'package:flutter/material.dart';

import '../../../core/buy_sell/siang.dart';
import '../../../core/buy_sell/teks_siang.dart' show jamWib;
import '../../../core/buy_sell/titik_balik.dart';
import '../../../core/format/format_angka.dart';
import '../../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../../data/models/harga_siang.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import 'bingkai_kartu.dart';
import 'kartu_potensi.dart' show namaSisi, teksRentang, warnaSisi;

class KartuSementara extends StatelessWidget {
  const KartuSementara({
    required this.kode,
    required this.tanda,
    required this.harga,
    required this.potret,
    this.onTutup,
    super.key,
  });

  final String kode;

  /// Null = kartu Saham terkuat sementara (SELL, tanpa riwayat dan jarak).
  final TandaSiang? tanda;
  final HargaSiang harga;
  final List<PotretSiang> potret;
  final VoidCallback? onTutup;

  @override
  Widget build(BuildContext context) {
    final t = tanda;
    final sisi = t?.sisi ?? SisiTitik.sell;
    final nama = namaSisi(sisi);
    final buy = sisi == SisiTitik.buy;
    final gugur = t?.gugur ?? false;
    final warna = warnaSisi(sisi);
    final jam = jamWib(harga.waktuHarga);
    final titik = t?.hargaTitik;
    final persen = titik == null || titik == 0
        ? null
        : (harga.harga - titik) / titik * 100;
    final angka = ZyText.hargaBar.copyWith(fontSize: 27);
    final arah = buy ? 'turun' : 'naik';
    final sisiArah = buy ? 'bawah' : 'atas';
    final semalam = t?.semalam;
    final cek = t?.cek;
    final centang = cek == null
        ? const <(String, bool)>[]
        : [
            ('StochRSI berbalik', cek.stoch),
            if (cek.candle != null) ('Candle penuh', cek.candle!),
            (buy ? 'MACD jenuh lalu pudar' : 'MACD memudar', cek.macd),
          ];

    return BingkaiKartu(
      onTutup: onTutup,
      judul: [
        Text(kode, style: ZyText.kodeBar.copyWith(fontSize: 15)),
        const SizedBox(width: 10),
        if (gugur)
          TagKartu(
            '✕ $nama gugur${t?.jamGugur == null ? '' : ' ${t!.jamGugur}'}',
            warna: ZyColors.textBright,
            latar: ZyColors.tagInfoBg,
          )
        else
          TagKartu(
            '${buy ? '▲' : '▼'} $nama sementara',
            warna: warna,
            putus: true,
          ),
      ],
      bagian: [
        DuaKolom(
          kiri: [
            if (t != null && !t.baru) ...[
              const Text('Potensi tadi malam', style: ZyText.catatan),
              Text(
                semalam?.persen == null ? teksKosong : '${semalam!.persen}%',
                style: angka,
              ),
              Text(
                'rentang ${teksRentang(semalam?.rentang)}',
                style: ZyText.isiTabel,
              ),
            ] else ...[
              const Text('Potensi awal', style: ZyText.catatan),
              Text(teksKosong, style: angka),
              Text(
                t == null
                    ? 'Saham terkuat tidak punya persen.'
                    : gugur
                    ? 'tidak jadi dihitung'
                    : 'keluar sekitar 20.00 WIB',
                style: ZyText.isiTabel,
              ),
            ],
          ],
          kanan: [
            Text('Harga $jam WIB', style: ZyText.catatan),
            Text(formatHargaKode(kode, harga.harga), style: angka),
            if (persen != null)
              Text(
                '${persen < 0 ? '▼ −' : '▲ +'}'
                '${formatDesimal(persen.abs(), 1)}% dari '
                '${formatHargaKode(kode, titik)}',
                style: ZyText.isiTabel.copyWith(
                  color: persen < 0 ? ZyColors.down : ZyColors.up,
                ),
              ),
          ],
        ),
        if (t != null) ...[
          BagianKartu(
            latar: true,
            anak: [
              Text(
                t.titik < 20
                    ? 'Riwayatnya belum cukup, nanti memakai gabungan semua '
                          'saham.'
                    : 'Dari ${t.titik} titik $nama $kode, ${t.bertahan} '
                          'bertahan.',
                style: ZyText.isiTabel,
              ),
              const Text(
                'Itu riwayat 10 hari bursa, bukan peluang hari ini.',
                style: ZyText.catatan,
              ),
            ],
          ),
          Semantics(
            label: 'Jalur harga hari ini',
            child: SizedBox(
              height: 128,
              child: CustomPaint(
                painter: _Jalur(
                  potret: potret,
                  kini: harga,
                  titik: t.hargaTitik,
                  buy: buy,
                  kode: kode,
                ),
              ),
            ),
          ),
          BagianKartu(
            anak: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Jarak dari titik', style: ZyText.isiTabel),
                  ),
                  Text(
                    t.jarak == null
                        ? teksKosong
                        : '${formatDesimal(t.jarak!, 2)} kali',
                    style: ZyText.isiTabelAngka,
                  ),
                  Text(
                    ' gerak wajar (Rp'
                    '${t.atr == null ? teksKosong : formatHarga(t.atr!.roundToDouble())})',
                    style: ZyText.isiTabel,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 30,
                child: CustomPaint(painter: _BatangJarak(t.jarak, warna)),
              ),
            ],
          ),
          BagianKartu(
            anak: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Indikasi pendukung', style: ZyText.isiTabel),
                  ),
                  Text(
                    centang.isEmpty
                        ? teksKosong
                        : '${centang.where((c) => c.$2).length} dari '
                              '${centang.length}, harga $jam',
                    style: ZyText.catatan,
                  ),
                ],
              ),
              for (final (label, ya) in centang)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '${ya ? '✓' : '✗'}  $label',
                    semanticsLabel: '$label: ${ya ? 'ya' : 'tidak'}',
                    style: ZyText.isiTabel.copyWith(
                      color: ya ? ZyColors.text : ZyColors.dim,
                    ),
                  ),
                ),
            ],
          ),
          BagianKartu(
            anak: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Titik ${buy ? 'terendah' : 'tertinggi'}',
                      style: ZyText.catatan,
                    ),
                  ),
                  Text(
                    '${formatHargaKode(kode, t.hargaTitik)}, '
                    '${tanggalSingkat(t.tanggalTitik)}',
                    style: ZyText.isiTabelAngka,
                  ),
                ],
              ),
            ],
          ),
        ],
        BagianKartu(
          anak: [
            Text(
              t == null
                  ? 'Hilang bila syaratnya tidak terpenuhi lagi sebelum bursa '
                        'tutup.'
                  : gugur
                  ? 'Harga $arah di $sisiArah ${formatHargaKode(kode, t.hargaTitik)} '
                        'pukul ${t.jamGugur ?? teksKosong}. Tanda ini tidak '
                        'kembali hari ini, walaupun harganya '
                        '${buy ? 'naik' : 'turun'} lagi.'
                  : 'Gugur bila harga $arah di $sisiArah '
                        '${formatHargaKode(kode, t.hargaTitik)} sebelum bursa '
                        'tutup.',
              style: ZyText.isiTabel,
            ),
            const SizedBox(height: 6),
            Text(
              gugur
                  ? 'Kepastiannya tetap dari harga penutupan malam ini.'
                  : 'Potensi per hari menyusul malam ini. Bukan saran '
                        '${buy ? 'beli' : 'jual'}.',
              style: ZyText.catatan,
            ),
          ],
        ),
      ],
    );
  }
}

/// Jalur harga 09.00 sampai 16.15 WIB, terputus saat istirahat.
class _Jalur extends CustomPainter {
  const _Jalur({
    required this.potret,
    required this.kini,
    required this.titik,
    required this.buy,
    required this.kode,
  });

  final List<PotretSiang> potret;
  final HargaSiang kini;
  final double titik;
  final bool buy;
  final String kode;

  static const int _awal = 9 * 60, _akhir = 16 * 60 + 15;

  int _menit(DateTime t) {
    final w = t.toUtc().add(const Duration(hours: 7));
    return w.hour * 60 + w.minute;
  }

  @override
  void paint(Canvas canvas, Size size) {
    const kiri = 14.0, atas = 14.0, bawah = 24.0;
    final lebar = size.width - kiri - 60;
    final tinggi = size.height - atas - bawah;
    var maks = titik, min = titik;
    for (final v in [kini.harga, for (final p in potret) p.harga]) {
      if (v > maks) maks = v;
      if (v < min) min = v;
    }
    if (maks == min) maks = min + 1;
    double x(int m) =>
        kiri + lebar * ((m - _awal) / (_akhir - _awal)).clamp(0.0, 1.0);
    double y(double v) => atas + tinggi * (1 - (v - min) / (maks - min));
    void teks(String s, Offset o, Color warna) {
      final tp = TextPainter(
        text: TextSpan(
          text: s,
          style: ZyText.angkaKecil.copyWith(color: warna),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, o - Offset(0, tp.height / 2));
      tp.dispose();
    }

    for (final (m, label) in [
      (_awal, '09.00'),
      (12 * 60, '12.00'),
      (13 * 60 + 30, '13.30'),
      (_akhir, '16.15'),
    ]) {
      canvas.drawLine(
        Offset(x(m), 0),
        Offset(x(m), size.height - bawah),
        Paint()..color = ZyColors.gridLine,
      );
      teks(
        label,
        Offset(x(m) - (m == _akhir ? 30 : 0), size.height - 10),
        ZyColors.dim,
      );
    }
    final warna = warnaSisi(buy ? SisiTitik.buy : SisiTitik.sell);
    final putus = Paint()..color = warna;
    // Daerah gugur, di seberang garis titik (acuan 07).
    final dasar = buy ? size.height - bawah : 0.0;
    canvas.drawRect(
      Rect.fromPoints(Offset(kiri, y(titik)), Offset(kiri + lebar, dasar)),
      Paint()..color = warna.withValues(alpha: 0.06),
    );
    for (var d = kiri; d < kiri + lebar; d += 7) {
      canvas.drawLine(Offset(d, y(titik)), Offset(d + 4, y(titik)), putus);
    }
    teks(
      'gugur bila ${buy ? 'turun' : 'naik'} ke sini',
      Offset(kiri + 8, y(titik) + (buy ? -10 : 10)),
      ZyColors.dim,
    );
    teks(
      formatHargaKode(kode, titik),
      Offset(kiri + lebar + 8, y(titik)),
      warna,
    );
    // Kurang dari 2 potret: titik saja.
    if (potret.length >= 2) {
      final jalur = Path();
      int? lalu;
      for (final p in potret) {
        final m = _menit(p.waktuHarga);
        final sambung = lalu != null && !(lalu <= 12 * 60 && m >= 13 * 60 + 30);
        sambung
            ? jalur.lineTo(x(m), y(p.harga))
            : jalur.moveTo(x(m), y(p.harga));
        lalu = m;
      }
      canvas.drawPath(
        jalur,
        Paint()
          ..color = ZyColors.text
          ..strokeWidth = 1.6
          ..style = PaintingStyle.stroke,
      );
    }
    final ujung = Offset(x(_menit(kini.waktuHarga)), y(kini.harga));
    canvas.drawCircle(ujung, 3.5, Paint()..color = ZyColors.text);
    teks(
      formatHargaKode(kode, kini.harga),
      Offset(kiri + lebar + 8, ujung.dy),
      ZyColors.text,
    );
  }

  @override
  bool shouldRepaint(_Jalur lama) =>
      lama.potret != potret || lama.kini != kini || lama.titik != titik;
}

/// HS13h. Batang 0 sampai 2 dengan garis 0,25, 0,5, 1, dan 1,5.
class _BatangJarak extends CustomPainter {
  const _BatangJarak(this.jarak, this.warna);

  final double? jarak;
  final Color warna;

  @override
  void paint(Canvas canvas, Size size) {
    double x(double v) => size.width * (v / 2).clamp(0.0, 1.0);
    RRect batang(double w) => RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 4, w, 8),
      const Radius.circular(2),
    );
    canvas.drawRRect(batang(size.width), Paint()..color = ZyColors.line);
    if (jarak != null) {
      canvas.drawRRect(batang(x(jarak!)), Paint()..color = warna);
    }
    for (final (v, label) in [
      (0.25, '0,25'),
      (0.5, '0,5'),
      (1.0, '1'),
      (1.5, '1,5'),
    ]) {
      canvas.drawLine(
        Offset(x(v), 0),
        Offset(x(v), 16),
        Paint()..color = ZyColors.dim,
      );
      final tp = TextPainter(
        text: TextSpan(text: label, style: ZyText.angkaKecil),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x(v) - tp.width / 2, 17));
      tp.dispose();
    }
  }

  @override
  bool shouldRepaint(_BatangJarak lama) => lama.jarak != jarak;
}
