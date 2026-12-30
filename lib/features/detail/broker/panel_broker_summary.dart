import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/broker/keadaan_broker.dart';
import '../../../core/format/format_angka.dart';
import '../../../core/format/format_tanggal.dart';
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
import 'format_broker.dart';
import 'info_data_hilang_widget.dart';
import 'rentang_broker.dart';

/// Jumlah baris tabel per sisi yang disiapkan saat belum ada data.
const int barisKosongBroker = 10;

/// Panel "Broker summary" (Detail): header dengan tag tanggal dan
/// keadaan, tiga tag kualitas (USULAN), toggle Semua broker / Asing, tabel dua
/// sisi (Beli dan Jual) yang bisa digulir, dan baris penutup "Net semua
/// (beli − jual)" atau "Net asing".
///
/// "Net semua" dan "net asing" berasal dari data (fungsi Python Ikhsan); panel
/// tidak menghitungnya (PUTUSAN). Lima keadaan (aturan e): lengkap, sebagian,
/// basi (diredupkan), kosong, dan bukan watchlist broker (tampilan sama,
/// kolom "-"). Kode broker asing berwarna ungu DAN bertanda huruf "A".
class PanelBrokerSummary extends ConsumerStatefulWidget {
  /// Membuat panel untuk saham terpilih. Tanpa [bingkai]: isinya saja, untuk
  /// tab Broker summary di panel kanan Detail (DD65); tag data dan status
  /// pindah ke atas isi.
  const PanelBrokerSummary({this.bingkai = true, super.key});

  /// Berbingkai panel dengan judul sendiri.
  final bool bingkai;

  @override
  ConsumerState<PanelBrokerSummary> createState() => _PanelBrokerSummaryState();
}

class _PanelBrokerSummaryState extends ConsumerState<PanelBrokerSummary> {
  ModeBroker _mode = ModeBroker.semua;

  @override
  Widget build(BuildContext context) {
    final kode = ref.watch(sahamTerpilihProvider);
    final info = ref.watch(infoBrokerProvider(kode));
    final nilai = info.value;
    final aksi = nilai == null
          ? null
          : Wrap(
              spacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ZyTag(
                  ZyTagVarian.info,
                  label: 'DATA ${nilai.data == null ? teksKosong : formatTanggal(nilai.data!.tanggal)}',
                ),
                ZyStatusTag(nilai.keadaan.status, label: nilai.keadaan.label),
              ],
            );
    final isi = info.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(4),
          child: Text('Memuat data broker…', style: ZyText.catatan),
        ),
        error: (_, _) => const ZyEmptyState(
          judul: 'Data broker gagal dibaca',
          penjelasan: 'Tabel broker_daily tidak bisa dibaca.',
          tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
        ),
        data: (i) => _Isi(
          kode: kode,
          info: i,
          mode: _mode,
          onMode: (m) => setState(() => _mode = m),
          rentang: ref.watch(rentangBrokerProvider),
          onRentang: (r) => ref.read(rentangBrokerProvider.notifier).pilih(r),
        ),
    );
    if (widget.bingkai) {
      return ZyPanel(judul: 'Broker summary', aksi: aksi, child: isi);
    }
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (aksi != null) ...[aksi, const SizedBox(height: 6)],
          isi,
        ],
      ),
    );
  }
}

class _Isi extends ConsumerWidget {
  const _Isi({
    required this.kode,
    required this.info,
    required this.mode,
    required this.onMode,
    required this.rentang,
    required this.onRentang,
  });

  /// Rentang terpilih (state bersama dengan Big player vs ritel).
  final RentangBroker rentang;
  final ValueChanged<RentangBroker> onRentang;

  final String kode;
  final InfoBroker info;
  final ModeBroker mode;
  final ValueChanged<ModeBroker> onMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Latest + Semua memakai data keadaan (sudah dimuat). Rentang lain dan
    // mode Asing dibaca dari batch tangkapan terminal sesuai pilihan; tanpa
    // batch tabel menulis "-", tidak pernah 0.
    final langsung = rentang == RentangBroker.latest && mode == ModeBroker.semua;
    final tabel = langsung
        ? AsyncData<BrokerRingkasan?>(info.data)
        : ref.watch(
            brokerRingkasanRentangProvider((
              kode: kode,
              rentang: rentang.label,
              investor: mode == ModeBroker.asing ? 'foreign' : 'all',
            )),
          );
    final data = info.keadaan == KeadaanBroker.bukanWatchlist ? null : tabel.value;
    final ket = teksKetRentang(
      rentang,
      mulai: data?.tanggalMulai,
      akhir: data?.tanggal,
      galat: tabel.hasError,
    );
    final isi = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ZyToggleGroup<RentangBroker>(
          kecil: true,
          value: rentang,
          onChanged: onRentang,
          items: [
            for (final r in RentangBroker.values) ZyToggleItem(r, r.label),
          ],
        ),
        if (ket != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(ket, style: ZyText.catatan),
          ),
        const SizedBox(height: 6),
        _TagKualitas(kualitas: data?.kualitas, ada: data != null),
        if (info.keadaan != KeadaanBroker.bukanWatchlist) ...[
          const SizedBox(height: 6),
          InfoDataHilang(kode: kode),
        ],
        const SizedBox(height: 8),
        ZyToggleGroup<ModeBroker>(
          kecil: true,
          value: mode,
          onChanged: onMode,
          items: [for (final m in ModeBroker.values) ZyToggleItem(m, m.label)],
        ),
        const SizedBox(height: 8),
        // Net di atas tabel: terlihat langsung tanpa menggulir.
        BarisPenutupBroker(data: data, mode: mode),
        const SizedBox(height: 6),
        TabelBrokerDuaSisi(data: data, mode: mode),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Basi: diredupkan, bukan disembunyikan (Lampiran C.5).
        info.keadaan == KeadaanBroker.basi ? Opacity(opacity: 0.6, child: isi) : isi,
        if (info.keadaan == KeadaanBroker.basi) ...[
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: ZyTag(
              ZyTagVarian.basi,
              label: 'tertinggal ${formatInt(info.hariTertinggal)} hari bursa',
            ),
          ),
        ],
        // Keterangan hanya bila tabel kosong dan pembaca perlu alasannya
        // (belum ada data, bukan watchlist broker, indeks). Keadaan lain sudah
        // dijelaskan tag di atas.
        if (info.keadaan == KeadaanBroker.kosong ||
            info.keadaan == KeadaanBroker.bukanWatchlist) ...[
          const SizedBox(height: 8),
          Text(
            keteranganBroker(
              info.keadaan,
              kode: kode,
              brokerCollect: info.brokerCollect,
              hariTertinggal: info.hariTertinggal,
              tanggalData: data?.tanggal,
            ),
            style: ZyText.catatan,
          ),
        ],
      ],
    );
  }
}

class _TagKualitas extends StatelessWidget {
  const _TagKualitas({required this.kualitas, required this.ada});

  final KualitasBroker? kualitas;
  final bool ada;

  @override
  Widget build(BuildContext context) {
    final k = kualitas;
    final teks = (!ada || k == null)
        ? const [
            'Kelengkapan broker: $teksKosong',
            'Beli–jual: $teksKosong',
            'Net asing: $teksKosong',
          ]
        : [tagKelengkapan(k), tagRekonsiliasi(k), tagAsing(k)];
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        for (final t in teks) ZyTag(ZyTagVarian.info, label: t),
      ],
    );
  }
}

/// Batas baris per sisi yang ditampilkan di tabel (15 teratas). Sisanya tidak
/// digulir: baris Net ada di atas tabel supaya selalu terlihat.
const int maksBarisBroker = 15;

/// Tabel satu baris per peringkat seperti terminal Stockbit:
/// Buy · B.Val · B.Lot · B.Avg | Sell · S.Val · S.Lot · S.Avg. Sisi Buy hijau
/// dan Sell merah (judul kolom "Buy" dan "Sell" ikut jadi penanda, bukan warna
/// saja). Maksimal [maksBarisBroker] baris per sisi. Tanpa data:
/// [barisKosongBroker] baris berisi "-".
class TabelBrokerDuaSisi extends StatelessWidget {
  /// Membuat tabel untuk [data] (null = kosong) pada [mode].
  const TabelBrokerDuaSisi({required this.data, required this.mode, super.key});

  /// Ringkasan broker, null bila tidak ada data.
  final BrokerRingkasan? data;

  /// Semua broker atau Asing.
  final ModeBroker mode;

  @override
  Widget build(BuildContext context) {
    final d = data;
    final beli = d == null ? const <BrokerRow>[] : barisUntukMode(d.beli, mode);
    final jual = d == null ? const <BrokerRow>[] : barisUntukMode(d.jual, mode);
    // Tanpa penanda hanya bila ada baris yang tidak bisa dipilah. Batch tanpa
    // baris adalah nol sungguhan (terminal melaporkan 0 transaksi), bukan
    // "penanda belum ada".
    final tanpaPenanda = d != null &&
        mode == ModeBroker.asing &&
        (d.beli.isNotEmpty || d.jual.isNotEmpty) &&
        !punyaPenandaAsing(d);
    const kepala = _KepalaTabel();
    if (d == null) {
      return Column(
        children: [
          kepala,
          for (var i = 0; i < barisKosongBroker; i++)
            const _BarisPeringkat(beli: null, jual: null),
        ],
      );
    }
    if (tanpaPenanda) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'Penanda broker asing belum ada di data, jadi mode '
          'Asing belum bisa memilah. Semua nilai "-".',
          style: ZyText.catatan,
        ),
      );
    }
    if (beli.isEmpty && jual.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'Terminal melaporkan tidak ada transaksi broker pada pilihan ini (0).',
          style: ZyText.catatan,
        ),
      );
    }
    final tampilBeli = beli.take(maksBarisBroker).toList();
    final tampilJual = jual.take(maksBarisBroker).toList();
    final n = tampilBeli.length > tampilJual.length
        ? tampilBeli.length
        : tampilJual.length;
    final terpotong = beli.length > maksBarisBroker || jual.length > maksBarisBroker;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        kepala,
        for (var i = 0; i < n; i++)
          _BarisPeringkat(
            beli: i < tampilBeli.length ? tampilBeli[i] : null,
            jual: i < tampilJual.length ? tampilJual[i] : null,
          ),
        if (terpotong)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Tampil $maksBarisBroker teratas per sisi (tersedia '
              '${formatInt(beli.length)} beli, ${formatInt(jual.length)} jual).',
              style: ZyText.catatan,
            ),
          ),
      ],
    );
  }
}

/// Lebar relatif kolom per sisi: kode, nilai, lot, rata-rata.
const List<int> _flexKolom = [3, 5, 5, 4];

/// Jarak antara sisi Buy dan Sell.
const double _jarakSisi = 12;

class _KepalaTabel extends StatelessWidget {
  const _KepalaTabel();

  static Widget _sel(String teks, int flex, {Color? warna, bool rata = true}) =>
      Expanded(
        flex: flex,
        child: Text(
          teks,
          maxLines: 1,
          softWrap: false,
          textAlign: rata ? TextAlign.end : TextAlign.start,
          style: ZyText.catatan.copyWith(color: warna, fontSize: 11),
        ),
      );

  @override
  Widget build(BuildContext context) => Container(
        height: 22,
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: ZyColors.line)),
        ),
        child: Row(
          children: [
            _sel('Buy', _flexKolom[0], warna: ZyColors.up, rata: false),
            _sel('B.Val', _flexKolom[1]),
            _sel('B.Lot', _flexKolom[2]),
            _sel('B.Avg', _flexKolom[3]),
            const SizedBox(width: _jarakSisi),
            _sel('Sell', _flexKolom[0], warna: ZyColors.down, rata: false),
            _sel('S.Val', _flexKolom[1]),
            _sel('S.Lot', _flexKolom[2]),
            _sel('S.Avg', _flexKolom[3]),
          ],
        ),
      );
}

/// Satu baris peringkat: broker beli di kiri, broker jual di kanan. Null =
/// sel kosong ("-").
class _BarisPeringkat extends StatelessWidget {
  const _BarisPeringkat({required this.beli, required this.jual});

  final BrokerRow? beli;
  final BrokerRow? jual;

  static String _suara(String sisi, BrokerRow? b) => b == null
      ? '$sisi: tidak ada data'
      : '$sisi ${b.kodeBroker}${b.asing == true ? ' (broker asing)' : ''}, '
          'nilai ${teksRingkas(b.nilaiIdr)} rupiah, lot ${teksLot(b.lot)}';

  List<Widget> _sisi(BrokerRow? b, Color warna) {
    final gaya = ZyText.isiTabelAngka.copyWith(fontSize: 10.5);
    final asing = b?.asing == true;
    Widget angka(String teks, int flex, {Color? w}) => Expanded(
          flex: flex,
          child: Text(
            teks,
            maxLines: 1,
            softWrap: false,
            textAlign: TextAlign.end,
            style: gaya.copyWith(color: w),
          ),
        );
    return [
      Expanded(
        flex: _flexKolom[0],
        child: Row(
          children: [
            Text(
              b?.kodeBroker ?? teksKosong,
              style: gaya.copyWith(
                color: asing ? ZyColors.ml : ZyColors.text,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (asing) ...[
              const SizedBox(width: 2),
              // Huruf penanda asing: bukan warna saja.
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  border: Border.all(color: ZyColors.ml),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Text(
                  'A',
                  style: ZyText.catatan.copyWith(
                    color: ZyColors.ml,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      angka(teksRingkas(b?.nilaiIdr), _flexKolom[1], w: warna),
      angka(teksRingkas(b?.lot), _flexKolom[2], w: warna),
      angka(
        b?.rataRataHarga == null ? teksKosong : formatHarga(b!.rataRataHarga),
        _flexKolom[3],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        label: '${_suara('beli', beli)}; ${_suara('jual', jual)}',
        excludeSemantics: true,
        child: Container(
          height: 22,
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
          ),
          child: Row(
            children: [
              ..._sisi(beli, ZyColors.up),
              const SizedBox(width: _jarakSisi),
              ..._sisi(jual, ZyColors.down),
            ],
          ),
        ),
      );
}

/// Baris penutup: "Net semua (beli − jual)" pada mode Semua, "Net asing" pada
/// mode Asing. Nilai dari data (bukan hitungan aplikasi), "-" bila tidak ada.
class BarisPenutupBroker extends StatelessWidget {
  /// Membuat baris penutup untuk [data] pada [mode].
  const BarisPenutupBroker({required this.data, required this.mode, super.key});

  /// Ringkasan broker, null bila tidak ada data.
  final BrokerRingkasan? data;

  /// Semua broker atau Asing.
  final ModeBroker mode;

  @override
  Widget build(BuildContext context) {
    final semua = mode == ModeBroker.semua;
    final net = semua ? data?.netSemuaLot : data?.netAsingLot;
    final label = semua ? 'Net semua (beli − jual)' : 'Net asing';
    final arah = arahNet(net);
    return Semantics(
      container: true,
      label: '$label: ${net == null ? 'tidak ada data' : teksNetLot(net)} lot',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 4),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: ZyColors.lineControl)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: ZyText.isiTabel.copyWith(
                  fontWeight: FontWeight.w600,
                  color: semua ? ZyColors.text : ZyColors.ml,
                ),
              ),
            ),
            Text(
              net == null && !semua
                  ? '$teksKosong (net asing belum ada)'
                  : teksNetLot(net),
              style: ZyText.isiTabelAngka.copyWith(color: net == null ? ZyColors.dim : arah.warna),
            ),
            const SizedBox(width: 4),
            const Text('lot', style: ZyText.catatan),
          ],
        ),
      ),
    );
  }
}
