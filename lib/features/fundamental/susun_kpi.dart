/// Susunan angka kunci, dipakai desktop dan HP (ME3). Tanpa tema.
library;

import '../../core/buy_sell/teks_siang.dart' show jamWib;
import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/fundamental/fundamental_calc.dart';
import '../../core/fundamental/fundamental_format.dart';
import '../../core/fundamental/fundamental_sumber.dart';
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../data/models/fundamental_models.dart';

/// Satu KPI: label, nilai, satu baris definisi, dan apakah angkanya perkiraan.
typedef Kpi = ({String label, String nilai, String ket, bool perkiraan});

/// Enam KPI dari [snapshot] dan [harga]. Data tidak ada ditulis "-".
List<Kpi> susunKpi(FundamentalSnapshot? snapshot, HargaAcuan? harga) {
  final s = snapshot;
  final close = harga?.close;
  final eps = s?.epsTtm;
  final yahoo = s?.perkiraan ?? false;
  final kurs = s?.source == sumberYahooKurs;
  // Tag hanya untuk angka yang ada; "-" bukan perkiraan.
  Kpi kpi(String label, String nilai, String ket) => (
    label: label,
    nilai: nilai,
    ket: ket,
    perkiraan: yahoo && nilai != teksKosong,
  );
  // FS3, FS5. Angka yang ikut harga menyebut harganya; "-" menyebut sebabnya.
  Kpi ikutHarga(String label, String nilai, String sebab, {String? tambah}) =>
      kpi(
        label,
        nilai,
        nilai == teksKosong || harga == null
            ? sebab
            : '${teksHargaKpi(harga)}${tambah == null ? '' : ' · $tambah'}',
      );
  return [
    ikutHarga(
      'PER (TTM)',
      teksRasio(hitungPer(close, eps)),
      kurs && eps == null
          ? 'laporan USD, EPS dikosongkan'
          : s == null
          ? 'harga ÷ EPS 12 bulan'
          : eps == null
          ? 'laba 12 bulan belum lengkap'
          : eps < 0
          ? 'laba 12 bulan negatif'
          : (eps == 0 ? 'EPS tidak positif' : 'harga ÷ EPS 12 bulan'),
    ),
    ikutHarga(
      'PBV',
      teksRasio(hitungPbv(close, s?.nilaiBukuPerSaham)),
      'harga ÷ nilai buku',
      tambah: kurs ? 'dikonversi kurs' : null,
    ),
    kpi('ROE (TTM)', teksPersenPecahan(s?.roeTtm), 'laba 12 bulan ÷ ekuitas'),
    ikutHarga(
      'Kapitalisasi',
      teksKapitalisasi(hitungKapitalisasi(close, s?.sahamBeredar)),
      'harga × saham beredar',
    ),
    kpi(
      'Free float',
      teksPersenPecahan(s?.freeFloat),
      yahoo ? 'tidak tersedia dari Yahoo' : 'acuan Keystats',
    ),
    ikutHarga(
      'Dividend yield',
      teksPersenPecahan(hitungYield(close, s?.dividenTtm)),
      s == null ? 'dividen 12 bulan' : 'belum pasti: nol atau tidak ada data',
      tambah: s?.dividenExDate == null
          ? null
          : 'ex ${formatTanggal(s!.dividenExDate)}',
    ),
  ];
}

/// FS3. "sementara, harga 13.38" atau "penutupan 28 Des".
String teksHargaKpi(HargaAcuan harga) => harga.waktuSiang == null
    ? 'penutupan ${tanggalSingkat(harga.tanggal)}'
    : 'sementara, harga ${jamWib(harga.waktuSiang!)}';

/// FS3, FS4. Kalimat asal harga di kepala.
String teksAcuanHarga(HargaAcuan harga) => harga.waktuSiang != null
    ? 'dihitung dari harga ${jamWib(harga.waktuSiang!)} WIB, sementara'
    : '${harga.catatan == null ? '' : '${harga.catatan}, '}'
          'dihitung dari penutupan ${formatTanggal(harga.tanggal)}';
