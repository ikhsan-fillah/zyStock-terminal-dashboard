/// "Teknikal saham" di tab Detail (artboard 13): rangkuman, kondisi aktif, dan
/// sembilan kartu kategori. Hanya kondisi yang cocok yang ditulis; kategori
/// tanpa tanda, kurang data, atau gagal dihitung punya kalimat sendiri.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/format_angka.dart';
import '../../core/status/freshness_status.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/penanda_arah.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../teknikal_saham/adaptor/adaptor_grafik.dart';
import '../teknikal_saham/data_teknikal_saham.dart';
import '../teknikal_saham/domain/model_hasil.dart';
import '../teknikal_saham/teks/teks_teknikal.dart';
import 'data_detail.dart';
import 'data_teknikal_hp.dart';
import 'grafik_teknikal_hp.dart';
import 'komponen_ihsg.dart';
import 'panel_broker_summary_hp.dart' show JudulBroker;
import 'panel_teknikal_ringkas_hp.dart' show DaftarKondisiHp;
import 'teks_teknikal_hp.dart';

/// Halaman Teknikal saham satu saham.
class TeknikalSahamHp extends ConsumerWidget {
  /// Membuat halaman.
  const TeknikalSahamHp({required this.kode, super.key});

  /// Kode saham.
  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(teknikalSahamDimatikanProvider)) {
      return const _Keadaan(
        FreshnessStatus.dimatikan,
        judul: 'Teknikal saham dimatikan',
        pesan: 'Bagian ini dimatikan, jadi tidak ada yang dihitung.',
      );
    }
    final hasil = ref.watch(hasilTeknikalHpProvider(kode));
    final h = hasil.value;
    if (h == null) {
      return hasil.hasError
          ? KartuKeadaan(
              'Harga harian tidak bisa dibaca, jadi kondisi teknikal tidak '
              'bisa dihitung.',
              judul: 'Teknikal saham gagal dihitung',
              onCoba: () => ref.invalidate(dataDetailProvider(kode)),
            )
          : const KartuTunggu(tinggi: 240);
    }
    return _Isi(h);
  }
}

class _Keadaan extends StatelessWidget {
  const _Keadaan(this.status, {required this.judul, required this.pesan});

  final FreshnessStatus status;
  final String judul;
  final String pesan;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TagStatus(status),
      const SizedBox(height: 10),
      KartuKeadaan(pesan, judul: judul),
    ],
  );
}

class _Isi extends StatelessWidget {
  const _Isi(this.h);

  final HasilTeknikalSaham h;

  @override
  Widget build(BuildContext context) {
    final basi = h.status == FreshnessStatus.basi;
    final catatan = HurufSeluler.isi(13, warna: WarnaSeluler.teks3);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TagStatus(
            h.status,
            keterangan: teksTanggalData(h.tanggalBarTerakhir),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          kalimatPembukaTeknikalHp,
          style: HurufSeluler.isi(14, warna: WarnaSeluler.teks2),
        ),
        const SizedBox(height: BentukSeluler.antarBagian),
        const JudulBroker('Rangkuman kondisi'),
        const SizedBox(height: 4),
        Text('9 kategori, akhir hari, tanpa skor.', style: catatan),
        const SizedBox(height: 12),
        _Ubin(h.ringkasan),
        const SizedBox(height: 10),
        Text(penjelasanHitunganHp, style: catatan),
        const SizedBox(height: BentukSeluler.antarBagian),
        const JudulBroker('Kondisi yang aktif sekarang'),
        const SizedBox(height: 12),
        DaftarKondisiHp(aktifUrutArah(h)),
        const SizedBox(height: BentukSeluler.antarBagian),
        const JudulBroker('Kartu per kategori'),
        const SizedBox(height: 4),
        Text(
          '$jumlahBarKartu bar harian; Candlestick '
          '$jumlahBarKartuCandlestick bar.',
          style: catatan,
        ),
        for (final k in KategoriTeknikal.values) ...[
          const SizedBox(height: 12),
          KartuKategoriHp(
            key: ValueKey('${h.kode}-${k.name}'),
            hasil: h,
            kategori: k,
            basi: basi,
          ),
        ],
        const SizedBox(height: 12),
        Text(peringatanEdukatif, style: catatan),
      ],
    );
  }
}

/// Lima ubin hitungan: dua kolom, "Tidak ada" selebar penuh.
class _Ubin extends StatelessWidget {
  const _Ubin(this.r);

  final Ringkasan r;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, batas) {
      final setengah = teksBesar(context)
          ? batas.maxWidth
          : (batas.maxWidth - 12) / 2;
      Widget ubin(
        String nama,
        int jumlah, {
        ArahHarga? arah,
        double? lebar,
      }) => SizedBox(
        width: lebar ?? setengah,
        child: MergeSemantics(
          child: KartuSeluler(
            isi: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nama,
                  style: HurufSeluler.isi(
                    13,
                    berat: FontWeight.w600,
                    warna: WarnaSeluler.teks3,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (arah != null) ...[
                      // Kata arah sudah ada di nama ubin.
                      ExcludeSemantics(child: PenandaArah(arah, ukuran: 28)),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      formatInt(jumlah),
                      style: HurufSeluler.judul(
                        36,
                        warna: arah?.warna ?? WarnaSeluler.teks2,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          ubin('Naik', r.naik, arah: ArahHarga.naik),
          ubin('Turun', r.turun, arah: ArahHarga.turun),
          ubin('Netral', r.netral, arah: ArahHarga.netral),
          ubin('Data kurang', r.dataKurang),
          ubin('Tidak ada tanda yang cocok', r.tidakAda, lebar: batas.maxWidth),
        ],
      );
    },
  );
}

/// Kartu satu kategori; penjelasannya bisa dibuka.
class KartuKategoriHp extends StatefulWidget {
  /// Membuat kartu.
  const KartuKategoriHp({
    required this.hasil,
    required this.kategori,
    this.basi = false,
    super.key,
  });

  /// Hasil saham.
  final HasilTeknikalSaham hasil;

  /// Kategori kartu.
  final KategoriTeknikal kategori;

  /// Redup dan menulis tanggal hitung.
  final bool basi;

  @override
  State<KartuKategoriHp> createState() => _KartuKategoriHpState();
}

class _KartuKategoriHpState extends State<KartuKategoriHp> {
  bool _terbuka = false;

  @override
  Widget build(BuildContext context) {
    final h = widget.hasil.hasil[widget.kategori]!;
    final grafik = adaptorGrafik(widget.hasil, widget.kategori);
    final kalimat = kalimatTanpaKondisi(h);
    final diLuar = grafik == null ? null : teksLevelDiLuar(grafik.levelDiLuar);
    final catatan = HurufSeluler.isi(13, warna: WarnaSeluler.teks3);

    Widget isi = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: semantikKartu(h),
          header: true,
          excludeSemantics: true,
          child: _Kepala(h),
        ),
        if (grafik != null) ...[
          const SizedBox(height: 12),
          GrafikTeknikalHp(data: grafik, kategori: widget.kategori),
        ],
        if (h is Cocok)
          for (final k in h.kondisi) ...[
            if (k.ukuran.isNotEmpty || h.kondisi.length > 1)
              const SizedBox(height: 10),
            if (h.kondisi.length > 1)
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Text(
                    judulKondisi(k.jenis),
                    style: HurufSeluler.isi(14, berat: FontWeight.w700),
                  ),
                  if (lencanaKeyakinan(k) case final teks?) _Lencana(teks),
                ],
              ),
            for (final b in barisUkuran(k, widget.hasil.kode))
              _Baris(b.label, b.nilai),
          ]
        else ...[
          const SizedBox(height: 10),
          Text(
            kalimat!,
            style: HurufSeluler.isi(14, warna: WarnaSeluler.teks2),
          ),
          // Data kurang: nilainya "-" (aturan d).
          if (h is DataKurang) Text(teksKosong, style: HurufSeluler.judul(24)),
        ],
        if (diLuar != null) ...[
          const SizedBox(height: 8),
          Text(diLuar, style: catatan),
        ],
        if (widget.kategori == KategoriTeknikal.bentukHarga) ...[
          const SizedBox(height: 8),
          Text(catatanBentukBelumLengkap, style: catatan),
        ],
        if (widget.basi) ...[
          const SizedBox(height: 8),
          Text(
            'Dihitung dari bar '
            '${teksTanggal(widget.hasil.tanggalBarTerakhir)}',
            style: catatan,
          ),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: Semantics(
            container: true,
            button: true,
            expanded: _terbuka,
            label: 'Penjelasan ${judulKategori(widget.kategori)}',
            excludeSemantics: true,
            onTap: _buka,
            child: TextButton(
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, BentukSeluler.sentuhMinimum),
                foregroundColor: WarnaSeluler.lavender,
              ),
              onPressed: _buka,
              child: Text(
                _terbuka ? 'Tutup penjelasan' : 'Penjelasan',
                style: HurufSeluler.isi(
                  14,
                  berat: FontWeight.w700,
                  warna: WarnaSeluler.lavender,
                ),
              ),
            ),
          ),
        ),
        if (_terbuka) ...[
          if (h is Cocok)
            for (final k in h.kondisi)
              for (final s in barisSyarat(k))
                Text(
                  '${s.terpenuhi ? 'Terpenuhi' : 'Tidak terpenuhi'}: '
                  '${s.teks}${s.inti ? ' (wajib)' : ''}',
                  style: catatan,
                ),
          const SizedBox(height: 6),
          Text(catatanKaki(widget.kategori), style: catatan),
        ],
      ],
    );
    if (widget.basi) isi = Opacity(opacity: 0.7, child: isi);
    return KartuSeluler(child: isi);
  }

  void _buka() => setState(() => _terbuka = !_terbuka);
}

/// Judul kategori, lencana keyakinan, dan kondisi dengan arahnya.
class _Kepala extends StatelessWidget {
  const _Kepala(this.h);

  final HasilKategori h;

  @override
  Widget build(BuildContext context) {
    final hasil = h;
    final judul = judulKategori(hasil.kategori);
    final gayaJudul = HurufSeluler.isi(
      14,
      berat: FontWeight.w700,
      warna: WarnaSeluler.teks3,
    );
    if (hasil is! Cocok) {
      return Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 6,
        children: [
          Text(judul, style: gayaJudul),
          TagSeluler(switch (hasil) {
            TidakAda() => 'Tidak ada',
            DataKurang() => 'Data kurang',
            _ => 'Gagal dihitung',
          }),
        ],
      );
    }
    final arah = arahHp(hasil.arahKategori);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            Text('$judul · arah ${arah.kata}', style: gayaJudul),
            // Banyak pola: lencana ada di samping nama polanya.
            if (hasil.kondisi.length == 1)
              if (lencanaKeyakinan(hasil.kondisi.single) case final teks?)
                _Lencana(teks),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: PenandaArah(arah, ukuran: 20),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                hasil.kondisi.map((k) => judulKondisi(k.jenis)).join(' · '),
                style: HurufSeluler.judul(20, warna: arah.warna),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Lencana extends StatelessWidget {
  const _Lencana(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) =>
      TagSeluler(teks, latar: WarnaSeluler.lavender, warna: WarnaSeluler.dasar);
}

/// Label di kiri, nilai di kanan; turun baris bila tidak muat.
class _Baris extends StatelessWidget {
  const _Baris(this.label, this.nilai);

  final String label;
  final String nilai;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 12,
        children: [
          Text(label, style: HurufSeluler.isi(14, warna: WarnaSeluler.teks2)),
          Text(nilai, style: HurufSeluler.isi(14, berat: FontWeight.w700)),
        ],
      ),
    ),
  );
}
