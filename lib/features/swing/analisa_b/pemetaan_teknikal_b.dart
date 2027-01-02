/// Memetakan hasil tab Teknikal saham ke data polos prompt analisa B (tahap
/// AB2). Level S/R dan Fibonacci dihitung dengan fungsi yang sama dengan tab
/// ([srDari], [hitungFibo]) atas [HasilTeknikalSaham.bar].
library;

import '../../../core/format/format_angka.dart';
import '../../../core/indikator/sr_fibo.dart';
import '../../../core/status/freshness_status.dart';
import '../../../core/swing/analisa_b/bagian_teknikal.dart';
import '../../../data/models/price_bar.dart';
import '../../teknikal_saham/domain/bantu_deret.dart';
import '../../teknikal_saham/domain/hitung_teknikal_saham.dart';
import '../../teknikal_saham/domain/kategori_indikator.dart';
import '../../teknikal_saham/domain/model_hasil.dart';
import '../../teknikal_saham/teks/teks_teknikal.dart';

/// Data prompt dari [hasil]. Status `dimatikan` membuat semua butir tidak ada
/// data, walaupun hitungan kategorinya terisi (USULAN). Status `basi` tidak
/// menyembunyikan data: hanya diteruskan ke pemanggil.
TeknikalPromptB petakanTeknikalB(HasilTeknikalSaham hasil) {
  final bar = hasil.bar;

  IsiTeknikalB<T> isi<T>(
    KategoriTeknikal kategori,
    T Function(HasilKategori) petakan,
  ) {
    if (hasil.status == FreshnessStatus.dimatikan) {
      return IsiTeknikalB<T>.tidakAdaData('dimatikan');
    }
    return switch (hasil.hasil[kategori]!) {
      DataKurang(:final butuh, :final punya) => IsiTeknikalB<T>.tidakAdaData(
        'data kurang, ${formatInt(punya)} dari ${formatInt(butuh)} bar',
      ),
      Galat(:final pesan) => IsiTeknikalB<T>.tidakAdaData(
        pesan.trim().isEmpty ? 'tidak bisa dihitung' : pesan.trim(),
      ),
      final h => IsiTeknikalB<T>.ada(petakan(h)),
    };
  }

  IsiTeknikalB<List<PolaTeknikalB>> pola(KategoriTeknikal kategori) => isi(
    kategori,
    (h) => [
      if (h is Cocok)
        for (final k in h.kondisi)
          PolaTeknikalB(
            nama: judulKondisi(k.jenis),
            arah: teksArah(k.arah),
            keyakinan: teksKeyakinan(k.keyakinan),
            barLalu: k.indeksAkhir == null
                ? null
                : teksBarLalu(bar.length - 1 - k.indeksAkhir!),
          ),
    ],
  );

  return TeknikalPromptB(
    status: hasil.status,
    sr: isi(KategoriTeknikal.srPivot, (_) {
      final sr = srDari(bar);
      List<LevelSrTeknikalB> petaLevel(List<LevelSr> level) => [
        for (final l in level) LevelSrTeknikalB(l.harga, l.sentuhan),
      ];
      return SrTeknikalB(
        support: petaLevel(sr.support),
        resist: petaLevel(sr.resist),
      );
    }),
    fibo: isi(KategoriTeknikal.fibo, (_) {
      final f = hitungFibo(tinggiDari(bar), rendahDari(bar));
      // Cadangan high/low rentang tidak dipakai, sama dengan kartu Fibonacci.
      if (f == null || !f.dariPivot) return null;
      return FiboTeknikalB(
        naik: f.naik,
        tanggalAwal: bar[f.indeksAwal].tradeDate,
        hargaAwal: f.hargaAwal,
        tanggalAkhir: bar[f.indeksAkhir].tradeDate,
        hargaAkhir: f.hargaAkhir,
        level: [for (final l in f.level) LevelFiboTeknikalB(l.persen, l.harga)],
      );
    }),
    bentukHarga: pola(KategoriTeknikal.bentukHarga),
    candlestick: pola(KategoriTeknikal.candlestick),
  );
}

/// Data Teknikal saham untuk prompt: dihitung atas bar sampai [tanggalAcuan]
/// saja, supaya sama dengan data harga di prompt.
TeknikalPromptB teknikalAnalisaB(
  String kode,
  List<PriceBar> bar,
  DateTime tanggalAcuan,
) => petakanTeknikalB(
  hitungTeknikalSaham(kode, [
    for (final b in bar)
      if (!b.tradeDate.isAfter(tanggalAcuan)) b,
  ], tanggalAcuan),
);
