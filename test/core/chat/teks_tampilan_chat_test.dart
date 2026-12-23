import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chat/model_chat.dart';
import 'package:zystock/core/chat/teks_tampilan_chat.dart';
import 'package:zystock/core/status/freshness_status.dart';

PesanChat _p(JenisPesanChat jenis, String teks) => PesanChat(
  jenis: jenis,
  status: StatusPesanChat.selesai,
  teks: teks,
  waktu: DateTime(2026, 11, 17, 20, 41),
);

Chat _chat(List<PesanChat> pesan) => Chat(
  id: 'a',
  kode: 'BBCA',
  dibuat: DateTime(2026, 11, 17, 20, 1),
  diubah: DateTime(2026, 11, 17, 20, 41),
  pesan: pesan,
);

void main() {
  test('jawaban dari gambar: tidak dicek dengan data app', () {
    expect(
      metaJawaban('2026-11-17', null, dariGambar: true),
      'Tidak dicek dengan data app',
    );
  });

  test('label kode: indeks ditulis IHSG', () {
    expect(labelKodeChat('^JKSE'), 'IHSG');
    expect(labelKodeChat('BBCA'), 'BBCA');
  });

  group('status data', () {
    FreshnessStatus status({
      bool basi = false,
      bool adaData = true,
      List<FreshnessStatus> sumber = const [FreshnessStatus.segar],
    }) => statusDataChat(basi: basi, adaData: adaData, sumber: sumber);

    test('urutan: kosong, basi, sebagian, segar', () {
      expect(status(), FreshnessStatus.segar);
      expect(status(adaData: false, basi: true), FreshnessStatus.kosong);
      expect(status(basi: true), FreshnessStatus.basi);
      expect(
        status(sumber: [FreshnessStatus.segar, FreshnessStatus.kosong]),
        FreshnessStatus.sebagian,
      );
      expect(
        status(sumber: [FreshnessStatus.segar, FreshnessStatus.sebagian]),
        FreshnessStatus.sebagian,
      );
    });

    test('berita yang dimatikan tidak membuat status turun', () {
      expect(
        status(sumber: [FreshnessStatus.segar, FreshnessStatus.dimatikan]),
        FreshnessStatus.segar,
      );
    });

    test('kelima status punya teksnya sendiri', () {
      String teks(FreshnessStatus s) =>
          teksStatusDataChat(s, tanggal: '2026-11-17', kurang: ['Broker']);
      expect(teks(FreshnessStatus.segar), 'penutupan 17 Nov 2026');
      expect(teks(FreshnessStatus.basi), 'bar terakhir 17 Nov 2026');
      expect(teks(FreshnessStatus.kosong), 'belum ada data harga');
      expect(
        teks(FreshnessStatus.sebagian),
        'penutupan 17 Nov 2026 · belum lengkap: Broker',
      );
      expect(teks(FreshnessStatus.dimatikan), 'chat tanpa data saham');
    });

    test('tanggal yang tidak ada ditulis "-"', () {
      expect(
        teksStatusDataChat(FreshnessStatus.segar, tanggal: '-'),
        'penutupan -',
      );
    });
  });

  test('baris bawah jawaban: "angka ada di data" hanya bila sudah dicek dan '
      'bersih', () {
    expect(
      metaJawaban('2026-11-17', const []),
      'Data penutupan 17 Nov 2026 · angka ada di data',
    );
    expect(metaJawaban('2026-11-17', null), 'Data penutupan 17 Nov 2026');
    expect(metaJawaban('2026-11-17', ['765']), 'Data penutupan 17 Nov 2026');
    expect(metaJawaban(null, null), 'Data penutupan -');
  });

  test('peringatan angka menyebut semua angka', () {
    expect(
      peringatanAngka(['765']),
      'Cek dulu: 765 tidak ada di data app. Bisa jadi hasil hitungan Claude.',
    );
    expect(
      peringatanAngka(['765', '812', '990']),
      contains('765, 812 dan 990'),
    );
  });

  group('tandai angka', () {
    List<(String, bool)> t(String teks, List<String> angka) => [
      for (final b in tandaiAngka(teks, angka)) (b.teks, b.ditandai),
    ];

    test('angka yang perlu dicek dipisah jadi potongan sendiri', () {
      expect(t('area 765.', ['765']), [
        ('area ', false),
        ('765', true),
        ('.', false),
      ]);
    });

    test('tidak memotong angka lain yang memuatnya', () {
      expect(t('1.765 dan 765,5 lalu 7650', ['765']), [
        ('1.765 dan 765,5 lalu 7650', false),
      ]);
    });

    test('tanpa angka yang perlu dicek: satu potongan', () {
      expect(t('biasa saja', const []), [('biasa saja', false)]);
    });
  });

  test('ukuran riwayat: tidak diketahui "-", nol "0 MB"', () {
    expect(formatUkuranRiwayat(null), '-');
    expect(formatUkuranRiwayat(0), '0 MB');
    expect(formatUkuranRiwayat(200), '1 KB');
    expect(formatUkuranRiwayat(52 * 1024), '52 KB');
    expect(formatUkuranRiwayat(314573), '0,3 MB');
    expect(infoRiwayat(3, 314573), '3 chat · 0,3 MB');
    expect(infoRiwayat(0, null), '0 chat · -');
  });

  test('judul dan rincian satu baris riwayat', () {
    final c = _chat([
      _p(JenisPesanChat.pengguna, 'Ringkas\nkondisi BBCA'),
      _p(JenisPesanChat.claude, 'jawab'),
      _p(JenisPesanChat.pemisah, '2026-11-17'),
    ]);
    expect(judulRiwayat(c), 'Ringkas kondisi BBCA');
    expect(rincianRiwayat(c), '17 Nov 20.41 · 2 pesan');
    expect(judulRiwayat(_chat(const [])), '-');
  });

  test('saran pertanyaan menyebut saham yang sedang dibahas', () {
    expect(saranChat('BBCA').first, 'Ringkas kondisi teknikal BBCA');
    expect(saranChat('^JKSE').first, 'Ringkas kondisi pasar hari ini');
    expect(saranChat('BBCA'), hasLength(3));
    expect(saranChat('^JKSE'), hasLength(3));
  });
}
