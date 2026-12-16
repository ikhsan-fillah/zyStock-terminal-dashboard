/// Pembacaan berita untuk analisa B. Hanya membaca, lewat repositori berita
/// dan log pengambilan yang sudah ada.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/berita/hari_bursa.dart';
import '../../../core/idx/kode_saham.dart';
import '../../../core/swing/analisa_b/bagian_berita.dart';
import '../../../data/models/news_item.dart';
import '../../../data/repositories/providers.dart';
import '../../berita/data_berita.dart';
import '../../berita/logika_berita.dart' show mulaiNolBerita;
import 'jam_analisa_b.dart';

/// Jangkauan log pengambilan paling pendek (hari kalender), sama dengan bawaan
/// repositori log.
const int _hariLogMinimum = 21;

/// Batas tunggu tiap pembacaan berita dan log, sama dengan batas pembacaan
/// G3/G5. Tanpa ini sambungan yang macet menahan analisa (dan kunci G4).
const Duration batasWaktuBacaBeritaB = Duration(seconds: 30);

Future<T?> _coba<T>(Future<T> Function() baca) async {
  try {
    return await baca().timeout(batasWaktuBacaBeritaB);
  } on Object {
    return null;
  }
}

/// Berita saham [ticker] dan IHSG untuk jendela yang berakhir pada
/// [tanggalAcuan]. Tidak pernah melempar: yang gagal dibaca menjadi "-".
/// Fitur berita dimatikan: status dimatikan tanpa membaca apa pun.
Future<BeritaPromptB> bacaBeritaAnalisaB(
  Ref ref,
  String ticker,
  DateTime tanggalAcuan,
) async {
  final kode = ticker.toUpperCase();
  try {
    if (!ref.read(beritaAktifProvider)) {
      return BeritaPromptB.dimatikan(kode: kode, tanggalAcuan: tanggalAcuan);
    }
    // Semua provider dibaca sebelum jeda pertama: ref milik provider
    // autoDispose bisa sudah dibuang sesudahnya.
    final repo = ref.read(beritaRepositoryProvider);
    final log = ref.read(logBeritaRepositoryProvider);
    final hariIni = tanggalWib(ref.read(jamAnalisaBProvider).sekarang());

    final jendela = jendelaBeritaB(tanggalAcuan);
    // Log dihitung mundur dari hari ini, jadi harus menjangkau awal jendela.
    final selisih = hariIni.difference(jendela.awal).inDays + 2;
    final hari = selisih > _hariLogMinimum ? selisih : _hariLogMinimum;

    final (saham, ihsg, logSaham, logIhsg) = await (
      _coba(() => repo.berita(kodeSaham: kode, batas: batasBeritaDimuat)),
      _coba(
        () => repo.berita(kodeSaham: kodeIhsgYahoo, batas: batasBeritaDimuat),
      ),
      _coba(() => log.hariDiambil(kode, hari: hari)),
      _coba(() => log.hariDiambil(kodeIhsgYahoo, hari: hari)),
    ).wait;

    // Cakupan memakai logika halaman Berita (masa simpan server dan daftar
    // terpotong). Patokannya berita terbaru bila lebih baru dari acuan; tanpa
    // berita sama sekali, hari ini.
    final gabungan = <NewsItem>[
      for (final b in [...?saham, ...?ihsg])
        if (b.publishedAt != null) b,
    ]..sort((a, b) => b.publishedAt!.compareTo(a.publishedAt!));
    final patokan = gabungan.isEmpty
        ? hariKerjaTerakhir(hariIni)
        : jendela.akhir;
    DateTime? mulai(List<NewsItem>? daftar) => daftar == null
        ? null
        : mulaiNolBerita(
            gabungan,
            patokan,
            batas: batasBeritaDimuat,
            dihitung: daftar,
          );

    return susunBeritaB(
      kode: kode,
      tanggalAcuan: tanggalAcuan,
      beritaSaham: saham,
      beritaIhsg: ihsg,
      hariDiambilSaham: logSaham ?? const {},
      hariDiambilIhsg: logIhsg ?? const {},
      mulaiLengkapSaham: mulai(saham),
      mulaiLengkapIhsg: mulai(ihsg),
      logTerbaca: logSaham != null && logIhsg != null,
    );
  } on Object {
    return BeritaPromptB.kosong(kode: kode, tanggalAcuan: tanggalAcuan);
  }
}
