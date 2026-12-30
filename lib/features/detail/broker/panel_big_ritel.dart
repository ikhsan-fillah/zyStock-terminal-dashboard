import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/idx/kode_saham.dart';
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

export '../../../core/broker/top5_kelompok.dart' show peringatanSebagian;

/// Teks net lot bertanda dengan simbol arah, mis. "▲ +1.234 lot". Nol
/// sungguhan ditulis "◆ 0 lot".
String teksNetLot(double lot) {
  final bulat = lot.roundToDouble();
  if (bulat == 0) return '◆ 0 lot';
  return '${bulat > 0 ? '▲' : '▼'} ${formatTanda(bulat, 0)} lot';
}

/// Arah satu kelompok dari net top 5 rentang terpilih (PUTUSAN Ikhsan
/// 26 Nov 2026): ▲ AKUM bila net beli, ▼ DIST bila net jual, "◆ 0" bila tepat
/// nol, "-" bila belum ada data atau kelompoknya tidak ada di top 5.
String arahKelompok(HasilTop5? h, KelompokBroker k) {
  if (h == null ||
      (h.beliPerKelompok[k]!.isEmpty && h.jualPerKelompok[k]!.isEmpty)) {
    return teksKosong;
  }
  final arah = ArahKategori.dariNet(h.netPerKelompok[k]!.roundToDouble());
  if (arah == ArahKategori.kosong) return '◆ 0';
  return '${arah.panah} ${arah.singkatan}';
}

/// [arahKelompok] beserta net-nya, mis. "▲ AKUM · +9 lot". Nol "◆ 0 lot".
String kesimpulanKelompok(HasilTop5? h, KelompokBroker k) {
  final arah = arahKelompok(h, k);
  if (arah == teksKosong) return teksKosong;
  final net = h!.netPerKelompok[k]!.roundToDouble();
  if (net == 0) return teksNetLot(0);
  return '$arah · ${formatTanda(net, 0)} lot';
}

/// Panel "Big player vs ritel" (Detail). Pemilih rentang memakai state bersama
/// dengan Broker summary dan membaca batch yang sama (investor semua). Rentang
/// tanpa batch menampilkan keadaan kosong. Bar chart tiga batang memakai net
/// top 5 (N6, K2: dijumlahkan app dari `broker_summary_row`).
///
/// TB7: angka net hanya di batangnya; tabel di bawahnya berisi arah
/// ([arahKelompok]) dan broker per sisi.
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
      judulKustom: JudulPanelKode('Big player vs ritel', labelKode(kode)),
      // Broker terbaca belum semua: sebagian (Putusan Ikhsan 24 Des 2026).
      aksi: adaData
          ? ZyStatusTag(
              _sebagian(data.kualitas)
                  ? FreshnessStatus.sebagian
                  : FreshnessStatus.segar,
            )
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
    final maks = hasil.netPerKelompok.values.fold<double>(
      0,
      (a, b) => b.abs() > a ? b.abs() : a,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 8,
          children: [
            const Text(
              'Net dari top 5 beli dan top 5 jual, lot',
              style: ZyText.catatan,
            ),
            Text(
              'beli ${formatInt(hasil.totalBeli)} / '
              'jual ${formatInt(hasil.totalJual)}',
              key: const ValueKey('total-top5'),
              style: ZyText.catatan,
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 138,
          child: Row(
            children: [
              for (final k in KelompokBroker.values)
                Expanded(
                  child: _Batang(
                    kelompok: k,
                    // Tidak ada di top 5: tidak ada nilainya, bukan 0.
                    nilai: arahKelompok(hasil, k) == teksKosong
                        ? null
                        : hasil.netPerKelompok[k]!,
                    maks: maks,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _TabelKelompok(hasil: hasil),
        if (sebagian)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              peringatanSebagian,
              style: ZyText.catatan.copyWith(color: ZyColors.warn),
            ),
          ),
      ],
    );
  }
}

/// TB7. Tabel Kelompok, Arah, Broker beli, Broker jual. Tanpa angka lot.
class _TabelKelompok extends StatelessWidget {
  const _TabelKelompok({required this.hasil});

  final HasilTop5 hasil;

  static const double _kKelompok = 64;
  static const double _kArah = 76;

  @override
  Widget build(BuildContext context) {
    final judul = ZyText.catatan.copyWith(color: ZyColors.dim);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _baris([for (final t in _namaKolom) Text(t, style: judul)]),
        for (final k in KelompokBroker.values) _barisKelompok(k),
      ],
    );
  }

  static const List<String> _namaKolom = [
    'Kelompok',
    'Arah',
    'Broker beli',
    'Broker jual',
  ];

  Widget _barisKelompok(KelompokBroker k) {
    String daftar(List<String> kode) =>
        kode.isEmpty ? teksKosong : kode.join(' ');
    final arah = arahKelompok(hasil, k);
    final beli = daftar(hasil.beliPerKelompok[k]!);
    final jual = daftar(hasil.jualPerKelompok[k]!);
    final net = hasil.netPerKelompok[k]!.roundToDouble();
    final warna = arah == teksKosong || net == 0
        ? ZyColors.dim
        : (net > 0 ? ZyColors.up : ZyColors.down);
    return Semantics(
      key: ValueKey('baris-${k.name}'),
      container: true,
      label: '${k.label}: arah $arah, beli $beli, jual $jual',
      excludeSemantics: true,
      child: _baris([
        Text(k.label, style: ZyText.isiTabel),
        Text(arah, style: ZyText.isiTabelAngka.copyWith(color: warna)),
        Text(beli, style: ZyText.isiTabelRapat),
        Text(jual, style: ZyText.isiTabelRapat),
      ]),
    );
  }

  Widget _baris(List<Widget> sel) => Container(
    constraints: const BoxConstraints(minHeight: 26),
    padding: const EdgeInsets.symmetric(vertical: 3),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
    ),
    child: Row(
      children: [
        SizedBox(width: _kKelompok, child: sel[0]),
        SizedBox(width: _kArah, child: sel[1]),
        Expanded(child: sel[2]),
        const SizedBox(width: 6),
        Expanded(child: sel[3]),
      ],
    ),
  );
}

/// Satu batang: di atas garis nol bila net positif, di bawah bila negatif.
/// Belum diklasifikasi digambar bergaris putus. Nilainya ditulis di ujung
/// batang dengan simbol arah dan tanda, bukan hanya warna.
class _Batang extends StatelessWidget {
  const _Batang({
    required this.kelompok,
    required this.nilai,
    required this.maks,
  });

  final KelompokBroker kelompok;

  /// Net lot; null bila kelompoknya tidak ada di top 5.
  final double? nilai;

  /// |net| terbesar di antara tiga kelompok.
  final double maks;

  @override
  Widget build(BuildContext context) {
    final n = nilai;
    final naik = n != null && n > 0;
    final turun = n != null && n < 0;
    final warna = naik ? ZyColors.up : (turun ? ZyColors.down : ZyColors.mute);
    final teks = n == null ? teksKosong : teksNetLot(n);
    final angka = Text(
      teks,
      maxLines: 1,
      style: ZyText.isiTabelAngka.copyWith(color: warna),
    );
    final putus = kelompok == KelompokBroker.belum;
    return Semantics(
      container: true,
      label: '${kelompok.label}: $teks',
      excludeSemantics: true,
      child: Column(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [if (!turun) angka, if (naik) _kotak(warna, putus)],
            ),
          ),
          Container(height: 1, color: ZyColors.line),
          Expanded(
            child: Column(
              children: [if (turun) _kotak(warna, putus), if (turun) angka],
            ),
          ),
          Text(kelompok.label, style: ZyText.catatan),
        ],
      ),
    );
  }

  Widget _kotak(Color warna, bool putus) {
    final skala = maks == 0 ? 0.0 : nilai!.abs() / maks;
    final tinggi = (skala * 40).clamp(2.0, 40.0);
    return SizedBox(
      width: 72,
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
