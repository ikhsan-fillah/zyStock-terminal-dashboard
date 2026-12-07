import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/broker/kategori_broker.dart';
import '../../../core/broker/top5_kelompok.dart';
import '../../../core/format/format_angka.dart';
import '../../../core/status/freshness_status.dart';
import '../../../data/models/broker_models.dart';
import '../../../ui/komponen/zy_empty_state.dart';
import '../../../ui/komponen/zy_panel.dart';
import '../../../ui/komponen/zy_status_tag.dart';
import '../../../ui/komponen/zy_tag.dart';
import '../../../ui/komponen/zy_toggle_group.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../../../bersama/saham_terpilih.dart';
import 'data_broker.dart';
import 'rentang_broker.dart';

/// Peringatan bila ringkasan broker hanya sebagian terbaca.
const String peringatanSebagian =
    'Broker yang terbaca belum semua: urutan top 5 bisa berubah.';

/// Teks net lot bertanda dengan simbol arah, mis. "▲ +1.234 lot". Nol
/// sungguhan ditulis "◆ 0 lot".
String teksNetLot(double lot) {
  final bulat = lot.roundToDouble();
  if (bulat == 0) return '◆ 0 lot';
  return '${bulat > 0 ? '▲' : '▼'} ${formatTanda(bulat, 0)} lot';
}

/// Keterangan satu kelompok di bawah bar: net, lalu broker yang masuk top 5,
/// atau pesan bila tidak ada.
String keteranganKelompok(HasilTop5 h, KelompokBroker k) {
  final beli = h.beliPerKelompok[k]!;
  final jual = h.jualPerKelompok[k]!;
  if (beli.isEmpty && jual.isEmpty) {
    return 'tidak ada broker kelompok ini di top 5';
  }
  final b = beli.isEmpty ? '-' : beli.join(', ');
  final j = jual.isEmpty ? '-' : jual.join(', ');
  return '${teksNetLot(h.netPerKelompok[k]!)} · Beli: $b | Jual: $j';
}

/// Kesimpulan satu kelompok dari net top 5 rentang terpilih (PUTUSAN Ikhsan
/// 26 Nov 2026): ▲ AKUM bila net beli, ▼ DIST bila net jual, "◆ 0 lot" bila
/// tepat nol, "-" bila belum ada data atau kelompoknya tidak ada di top 5.
String kesimpulanKelompok(HasilTop5? h, KelompokBroker k) {
  if (h == null ||
      (h.beliPerKelompok[k]!.isEmpty && h.jualPerKelompok[k]!.isEmpty)) {
    return teksKosong;
  }
  final net = h.netPerKelompok[k]!.roundToDouble();
  final arah = ArahKategori.dariNet(net);
  if (arah == ArahKategori.kosong) return teksNetLot(0);
  return '${arah.panah} ${arah.singkatan} · ${formatTanda(net, 0)} lot';
}

/// Panel "Big player vs ritel" (Detail). Pemilih rentang memakai state bersama
/// dengan Broker summary dan membaca batch yang sama (investor semua). Rentang
/// tanpa batch menampilkan keadaan kosong. Bar chart tiga batang memakai net
/// top 5 (N6, K2: dijumlahkan app dari `broker_summary_row`).
/// Baris kesimpulan BIG dan RITEL memakai angka yang sama
/// ([kesimpulanKelompok]).
class PanelBigRitel extends ConsumerWidget {
  /// Membuat panel.
  const PanelBigRitel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rentang = ref.watch(rentangBrokerProvider);
    final kode = ref.watch(sahamTerpilihProvider);
    final latest = rentang == RentangBroker.latest;
    final ringkasan = latest
        ? ref.watch(brokerRingkasanProvider(kode))
        : ref.watch(
            brokerRingkasanRentangProvider((
              kode: kode,
              rentang: rentang.label,
              investor: 'all',
            )),
          );
    final grup = ref.watch(kelompokBrokerProvider).value ?? const {};
    final data = ringkasan.value;
    final adaData = data != null && !(data.beli.isEmpty && data.jual.isEmpty);
    final hasil = adaData
        ? hitungTop5(
            beli: _baris(data.beli),
            jual: _baris(data.jual),
            grup: grup,
          )
        : null;
    final ket = teksKetRentang(
      rentang,
      mulai: data?.tanggalMulai,
      akhir: data?.tanggal,
      galat: ringkasan.hasError,
    );
    return ZyPanel(
      judul: 'Big player vs ritel',
      aksi: adaData
          ? const ZyStatusTag(FreshnessStatus.segar)
          : const ZyTag(ZyTagVarian.kosong, label: 'BELUM ADA DATA'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ZyToggleGroup<RentangBroker>(
            kecil: true,
            value: rentang,
            onChanged: (r) => ref.read(rentangBrokerProvider.notifier).pilih(r),
            items: [
              for (final r in RentangBroker.values) ZyToggleItem(r, r.label),
            ],
          ),
          if (ket != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(ket, style: ZyText.catatan),
            ),
          const SizedBox(height: 10),
          Text(
            'Kesimpulan dari net top 5 broker · ${rentang.label}',
            style: ZyText.catatan,
          ),
          for (final g in const [KelompokBroker.big, KelompokBroker.ritel])
            _BarisKelompok(
              nama: g.label,
              teks: kesimpulanKelompok(hasil, g),
              warna: _warnaKesimpulan(hasil, g),
            ),
          const SizedBox(height: 10),
          if (ringkasan.hasError)
            const ZyEmptyState(
              judul: 'Data broker gagal dibaca',
              penjelasan: 'Panel lain tidak terpengaruh.',
              tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
            )
          else if (ringkasan.isLoading)
            const Text('Memuat…', style: ZyText.catatan)
          else if (hasil == null)
            ZyEmptyState(
              judul: 'Belum ada data broker',
              penjelasan: latest
                  ? 'Saham ini tidak punya ringkasan broker (bukan saham ber-B '
                        'atau belum ditangkap).'
                  : 'Belum ada tangkapan ${rentang.label} untuk $kode. Ditulis '
                        '-, bukan 0.',
              status: FreshnessStatus.kosong,
            )
          else
            _IsiTop5(hasil: hasil, sebagian: _sebagian(data!.kualitas)),
        ],
      ),
    );
  }

  static Color? _warnaKesimpulan(HasilTop5? h, KelompokBroker k) {
    if (kesimpulanKelompok(h, k) == teksKosong) return null;
    final net = h!.netPerKelompok[k]!.roundToDouble();
    return net == 0 ? null : (net > 0 ? ZyColors.up : ZyColors.down);
  }

  static List<BarisNet> _baris(List<BrokerRow> r) => [
    for (final b in r) (kode: b.kodeBroker, lot: b.lot),
  ];

  static bool _sebagian(KualitasBroker k) =>
      k.brokerTerbaca != null &&
      k.brokerTotal != null &&
      k.brokerTerbaca! < k.brokerTotal!;
}

class _IsiTop5 extends StatelessWidget {
  const _IsiTop5({required this.hasil, required this.sebagian});

  final HasilTop5 hasil;
  final bool sebagian;

  @override
  Widget build(BuildContext context) {
    if (hasil.kosong) {
      return const ZyEmptyState(
        judul: 'Lot broker belum terbaca',
        penjelasan: 'Baris broker ada, tetapi lotnya belum terbaca.',
        status: FreshnessStatus.kosong,
      );
    }
    final nilai = hasil.netPerKelompok;
    final maks = nilai.values.fold<double>(
      0,
      (a, b) => b.abs() > a ? b.abs() : a,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Top 5 beli: ${formatInt(hasil.totalBeli)} lot · '
          'Top 5 jual: ${formatInt(hasil.totalJual)} lot',
          key: const ValueKey('total-top5'),
          style: ZyText.catatan,
        ),
        const SizedBox(height: 6),
        // Dibatasi supaya tiga batang tidak berjauhan di panel lebar.
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: SizedBox(
              height: 96,
              child: Row(
                children: [
                  for (final k in KelompokBroker.values)
                    Expanded(
                      child: _Batang(
                        kelompok: k,
                        nilai: nilai[k]!,
                        skala: maks == 0 ? 0 : nilai[k]!.abs() / maks,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        for (final k in KelompokBroker.values)
          Semantics(
            container: true,
            label: '${k.label}: ${keteranganKelompok(hasil, k)}',
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 56,
                    child: Text(
                      k.label,
                      style: ZyText.isiTabel.copyWith(color: ZyColors.dim),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      keteranganKelompok(hasil, k),
                      style: ZyText.isiTabelRapat,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Satu batang: di atas garis nol bila net positif, di bawah bila negatif.
/// Belum diklasifikasi digambar bergaris putus. Nilainya selalu ditulis
/// dengan simbol arah dan tanda, bukan hanya warna.
class _Batang extends StatelessWidget {
  const _Batang({
    required this.kelompok,
    required this.nilai,
    required this.skala,
  });

  final KelompokBroker kelompok;
  final double nilai;

  /// 0..1 terhadap batang terbesar.
  final double skala;

  @override
  Widget build(BuildContext context) {
    final naik = nilai > 0;
    final warna = nilai == 0
        ? ZyColors.mute
        : (naik ? ZyColors.up : ZyColors.down);
    final putus = kelompok == KelompokBroker.belum;
    return Semantics(
      container: true,
      label: '${kelompok.label}: ${teksNetLot(nilai)}',
      excludeSemantics: true,
      child: Column(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: naik ? _kotak(warna, putus) : const SizedBox.shrink(),
            ),
          ),
          Container(height: 1, color: ZyColors.line),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: nilai < 0 ? _kotak(warna, putus) : const SizedBox.shrink(),
            ),
          ),
          Text(kelompok.label, style: ZyText.catatan),
          Text(
            teksNetLot(nilai),
            style: ZyText.isiTabelRapat.copyWith(color: warna),
          ),
        ],
      ),
    );
  }

  Widget _kotak(Color warna, bool putus) {
    final tinggi = (skala * 44).clamp(2.0, 44.0);
    return SizedBox(
      width: 36,
      height: tinggi,
      child: putus
          ? CustomPaint(painter: _GarisPutus(warna))
          : DecoratedBox(
              decoration: BoxDecoration(
                color: warna,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
    );
  }
}

class _GarisPutus extends CustomPainter {
  const _GarisPutus(this.warna);

  final Color warna;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = warna
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    const garis = 4.0, jeda = 3.0;
    void sisi(Offset a, Offset b) {
      final total = (b - a).distance;
      final arah = (b - a) / total;
      for (var d = 0.0; d < total; d += garis + jeda) {
        final akhir = (d + garis) > total ? total : d + garis;
        canvas.drawLine(a + arah * d, a + arah * akhir, p);
      }
    }

    final r = Offset.zero & size;
    sisi(r.topLeft, r.topRight);
    sisi(r.topRight, r.bottomRight);
    sisi(r.bottomRight, r.bottomLeft);
    sisi(r.bottomLeft, r.topLeft);
  }

  @override
  bool shouldRepaint(_GarisPutus old) => old.warna != warna;
}

class _BarisKelompok extends StatelessWidget {
  const _BarisKelompok({required this.nama, required this.teks, this.warna});

  final String nama;
  final String teks;
  final Color? warna;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$nama: $teks',
      excludeSemantics: true,
      child: Container(
        height: 26,
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 56,
              child: Text(
                nama,
                style: ZyText.isiTabel.copyWith(color: ZyColors.dim),
              ),
            ),
            Expanded(
              child: Text(
                teks,
                style: ZyText.isiTabelAngka.copyWith(color: warna),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
