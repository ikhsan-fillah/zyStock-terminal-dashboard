/// Model satu chat dan pesannya, serta bentuk simpannya (CH13). Murni Dart.
library;

import '../swing/analisa_b/penyebab_gagal.dart';
import 'konstanta_chat.dart';
import 'perubahan_data.dart';

// CH13: satu berkas JSON per chat, berversi.
/// Versi bentuk simpan.
const int versiSimpanChat = 1;

/// Jenis satu baris di layar chat.
enum JenisPesanChat {
  /// Pertanyaan pengguna.
  pengguna,

  /// Jawaban Claude.
  claude,

  /// Garis pemisah "data diperbarui" (CH8a); teksnya tanggal acuan baru.
  pemisah,

  /// Jawaban yang gagal; [PesanChat.penyebab] menjelaskannya.
  gagal,
}

/// Status satu pesan.
enum StatusPesanChat {
  /// Jawaban masih datang.
  berjalan,

  /// Lengkap.
  selesai,

  /// Dihentikan pengguna; teks yang sudah datang disimpan (CH5).
  dihentikan,

  /// Gagal.
  gagal,
}

/// Satu pesan.
class PesanChat {
  /// Membuat pesan.
  const PesanChat({
    required this.jenis,
    required this.status,
    required this.teks,
    required this.waktu,
    this.tanggalAcuan,
    this.perluDicek,
    this.penyebab,
    this.gambar,
    this.panel,
    this.denganData,
    this.dataIkut,
  });

  /// Membaca dari JSON. Melempar [FormatException] bila bentuknya salah.
  factory PesanChat.fromJson(Map<String, dynamic> json) {
    final penyebab = _opsional<String>(json, 'penyebab');
    final cek = _opsional<List<dynamic>>(json, 'perlu_dicek');
    return PesanChat(
      jenis: _nilaiEnum(JenisPesanChat.values, json, 'jenis'),
      status: _nilaiEnum(StatusPesanChat.values, json, 'status'),
      teks: _wajib<String>(json, 'teks'),
      waktu: _waktu(json, 'waktu'),
      tanggalAcuan: _opsional<String>(json, 'tanggal_acuan'),
      perluDicek: cek == null ? null : _daftarTeks(cek, 'perlu_dicek'),
      penyebab: penyebab == null
          ? null
          : _nilaiEnum(PenyebabGagal.values, json, 'penyebab'),
      gambar: _opsional<String>(json, 'gambar'),
      panel: _opsional<String>(json, 'panel'),
      denganData: _opsional<bool>(json, 'dengan_data'),
      dataIkut: switch (_opsional<List<dynamic>>(json, 'data_ikut')) {
        final l? => _daftarTeks(l, 'data_ikut'),
        null => null,
      },
    );
  }

  /// Jenis baris.
  final JenisPesanChat jenis;

  /// Status.
  final StatusPesanChat status;

  /// Isi.
  final String teks;

  /// Waktu dibuat.
  final DateTime waktu;

  /// Tanggal acuan data saat pesan dibuat (yyyy-mm-dd).
  final String? tanggalAcuan;

  /// CH9: angka yang perlu ditandai "?". Null berarti tidak dicek (mis.
  /// jawaban dari gambar); daftar kosong berarti "angka ada di data".
  final List<String>? perluDicek;

  /// Penyebab gagal; null bila tidak dikenali atau bukan pesan gagal.
  final PenyebabGagal? penyebab;

  /// Nama berkas gambar lampiran (CH12), tanpa folder.
  final String? gambar;

  /// Nama panel bila ditanyakan lewat tombol "Tanya".
  final String? panel;

  /// CH12: data saham ikut bersama gambar. Null di pesan tanpa gambar.
  final bool? denganData;

  /// CH8c: nama data tambahan yang ikut bersama pertanyaan ini.
  final List<String>? dataIkut;

  /// Salinan dengan [dataIkut].
  PesanChat denganDataIkut(List<String> nama) => PesanChat(
    jenis: jenis,
    status: status,
    teks: teks,
    waktu: waktu,
    tanggalAcuan: tanggalAcuan,
    perluDicek: perluDicek,
    penyebab: penyebab,
    gambar: gambar,
    panel: panel,
    denganData: denganData,
    dataIkut: nama,
  );

  /// Bentuk JSON.
  Map<String, dynamic> toJson() => {
    'jenis': jenis.name,
    'status': status.name,
    'teks': teks,
    'waktu': waktu.toIso8601String(),
    'tanggal_acuan': ?tanggalAcuan,
    'perlu_dicek': ?perluDicek,
    'penyebab': ?penyebab?.name,
    'gambar': ?gambar,
    'panel': ?panel,
    'dengan_data': ?denganData,
    'data_ikut': ?dataIkut,
  };
}

/// Satu chat tentang satu saham (atau IHSG).
class Chat {
  /// Membuat chat.
  const Chat({
    required this.id,
    required this.kode,
    required this.dibuat,
    required this.diubah,
    this.idSesi,
    this.semuaSesi = const [],
    this.pesan = const [],
    this.sidik,
    this.dataTerkirim = const [],
    this.angkaLain = const {},
  });

  /// Chat baru yang masih kosong.
  factory Chat.baru({
    required String id,
    required String kode,
    required DateTime waktu,
  }) => Chat(id: id, kode: kode, dibuat: waktu, diubah: waktu);

  /// Membaca dari JSON. Melempar [FormatException] bila bentuk atau versinya
  /// salah; berkas seperti itu dilewati, tidak dihapus (CH13).
  factory Chat.fromJson(Map<String, dynamic> json) {
    if (json['versi'] != versiSimpanChat) {
      throw const FormatException('Versi riwayat chat tidak dikenal.');
    }
    final sidik = _opsional<Map<String, dynamic>>(json, 'sidik');
    return Chat(
      id: _wajib<String>(json, 'id'),
      kode: _wajib<String>(json, 'kode'),
      dibuat: _waktu(json, 'dibuat'),
      diubah: _waktu(json, 'diubah'),
      idSesi: _opsional<String>(json, 'id_sesi'),
      semuaSesi: _daftarTeks(
        _wajib<List<dynamic>>(json, 'semua_sesi'),
        'semua_sesi',
      ),
      pesan: [
        for (final p in _wajib<List<dynamic>>(json, 'pesan'))
          if (p is Map<String, dynamic>)
            PesanChat.fromJson(p)
          else
            throw const FormatException('Pesan chat bukan objek.'),
      ],
      sidik: sidik == null ? null : SidikData.fromJson(sidik),
      dataTerkirim: _daftarTeks(
        _wajib<List<dynamic>>(json, 'data_terkirim'),
        'data_terkirim',
      ),
      angkaLain: {
        for (final e
            in (_opsional<Map<String, dynamic>>(json, 'angka_lain') ??
                    const <String, dynamic>{})
                .entries)
          e.key: [
            for (final n in e.value as List<dynamic>) (n as num).toDouble(),
          ],
      },
    );
  }

  /// UUID chat; juga nama berkasnya.
  final String id;

  /// Kode saham; `^JKSE` untuk IHSG.
  final String kode;

  /// Waktu dibuat.
  final DateTime dibuat;

  /// Waktu terakhir diubah.
  final DateTime diubah;

  /// Sesi claude yang sah untuk `--resume`; null bila belum ada.
  final String? idSesi;

  /// CH14: SEMUA sesi yang pernah dicatat, termasuk yang gagal, supaya ikut
  /// terhapus.
  final List<String> semuaSesi;

  /// Pesan, urut waktu.
  final List<PesanChat> pesan;

  /// Sidik data yang terakhir dikirim (CH8a).
  final SidikData? sidik;

  /// Teks data yang pernah dikirim di chat ini, untuk cek angka (CH9).
  final List<String> dataTerkirim;

  /// CH9: nilai berlabel saham lain yang pernah ikut dikirim (CH8c).
  final Map<String, List<double>> angkaLain;

  /// CH14: catat [id] SEBELUM proses claude dijalankan.
  Chat catatSesi(String id) => semuaSesi.contains(id)
      ? this
      : _salin(semuaSesi: [...semuaSesi, id], idSesi: idSesi);

  /// CH6: sesi [id] terbukti ada (jawaban pertamanya sampai baris `result`).
  Chat sahkanSesi(String id) {
    final c = catatSesi(id);
    return c._salin(semuaSesi: c.semuaSesi, idSesi: id);
  }

  /// CH6: sesi yang dipakai tidak ada lagi; tetap tercatat di [semuaSesi].
  Chat lupakanSesi() => _salin(semuaSesi: semuaSesi, idSesi: null);

  /// Salinan dengan isi percakapan yang berubah.
  Chat dengan({
    List<PesanChat>? pesan,
    SidikData? sidik,
    List<String>? dataTerkirim,
    Map<String, List<double>>? angkaLain,
    DateTime? diubah,
  }) => Chat(
    id: id,
    kode: kode,
    dibuat: dibuat,
    diubah: diubah ?? this.diubah,
    idSesi: idSesi,
    semuaSesi: semuaSesi,
    pesan: pesan ?? this.pesan,
    sidik: sidik ?? this.sidik,
    dataTerkirim: dataTerkirim ?? this.dataTerkirim,
    angkaLain: angkaLain ?? this.angkaLain,
  );

  Chat _salin({required List<String> semuaSesi, required String? idSesi}) =>
      Chat(
        id: id,
        kode: kode,
        dibuat: dibuat,
        diubah: diubah,
        idSesi: idSesi,
        semuaSesi: semuaSesi,
        pesan: pesan,
        sidik: sidik,
        dataTerkirim: dataTerkirim,
        angkaLain: angkaLain,
      );

  /// Bentuk JSON (CH13).
  Map<String, dynamic> toJson() => {
    'versi': versiSimpanChat,
    'id': id,
    'kode': kode,
    'dibuat': dibuat.toIso8601String(),
    'diubah': diubah.toIso8601String(),
    'id_sesi': ?idSesi,
    'semua_sesi': semuaSesi,
    'pesan': [for (final p in pesan) p.toJson()],
    'sidik': ?sidik?.toJson(),
    'data_terkirim': dataTerkirim,
    if (angkaLain.isNotEmpty) 'angka_lain': angkaLain,
  };
}

/// Teks gagal khusus chat. Teks [PenyebabGagal.rincian] menyebut analisa dan
/// tidak diubah. [penyebab] null berarti tidak dikenali.
String rincianGagalChat(PenyebabGagal? penyebab) => switch (penyebab) {
  PenyebabGagal.tidakada =>
    'claude.exe tidak ada di laptop ini. Pasang Claude Code atau isi lokasi '
        'claude.exe di pengaturan, lalu kirim ulang.',
  PenyebabGagal.login =>
    'Claude Code di laptop belum login. Login dengan akun langganan, lalu '
        'kirim ulang.',
  PenyebabGagal.kunci =>
    'Ada variabel kunci API di Windows, jadi pemakaian bisa masuk tagihan '
        'API, bukan langganan. Hapus variabel itu, lalu kirim ulang.',
  PenyebabGagal.langganan =>
    'Batas pemakaian langganan Claude sedang penuh (batas sesi 5 jam atau '
        'mingguan). Tunggu sampai dibuka lagi, lalu kirim ulang.',
  PenyebabGagal.waktu =>
    'Claude tidak selesai dalam ${batasWaktuChat.inMinutes} menit, jadi '
        'prosesnya dihentikan. Kirim ulang.',
  PenyebabGagal.periksa || PenyebabGagal.basi || null =>
    'Claude tidak menghasilkan jawaban. Pertanyaanmu tersimpan; kirim ulang.',
};

T _wajib<T>(Map<String, dynamic> json, String kunci) {
  final v = json[kunci];
  if (v is T) return v;
  throw FormatException('Kolom "$kunci" tidak ada atau salah jenis.');
}

T? _opsional<T>(Map<String, dynamic> json, String kunci) =>
    json[kunci] == null ? null : _wajib<T>(json, kunci);

DateTime _waktu(Map<String, dynamic> json, String kunci) =>
    DateTime.parse(_wajib<String>(json, kunci));

E _nilaiEnum<E extends Enum>(
  List<E> nilai,
  Map<String, dynamic> json,
  String kunci,
) {
  final nama = _wajib<String>(json, kunci);
  for (final n in nilai) {
    if (n.name == nama) return n;
  }
  throw FormatException('Nilai "$kunci" tidak dikenal.');
}

List<String> _daftarTeks(List<dynamic> v, String kunci) => [
  for (final x in v)
    if (x is String) x else throw FormatException('Isi "$kunci" bukan teks.'),
];
