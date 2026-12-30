/// Chat dari HP (`sql/026` di repo ML): HP menambah pertanyaan, app desktop yang
/// terbuka mengambil dan menulis jawabannya. Satu-satunya berkas yang boleh
/// insert, update, dan delete pada `chat_hp` dan `chat_hp_pesan` (CP2;
/// pengecualian aturan b di CLAUDE.md). Juga satu-satunya yang boleh memakai
/// `.storage`, dan hanya bucket [bucketGambarChatHp] (CG9, `sql/027`).
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/chat_hp/model_chat_hp.dart';
import '../../core/swing/analisa_b/penyebab_gagal.dart';

/// Bucket privat tempat singgah gambar chat (`sql/027`).
const String bucketGambarChatHp = 'chat-hp-gambar';

final RegExp _namaGambar = RegExp(
  r'^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}\.png$',
);

/// Apakah [nama] berbentuk `<uuid>.png`, satu-satunya yang diterima server.
bool namaGambarChatHpSah(String nama) => _namaGambar.hasMatch(nama);

/// Akses chat dari HP. Semua metode melempar [GalatChatHp].
abstract interface class ChatHpRepository {
  /// Apakah tabelnya sudah ada (CP3). Gangguan jaringan bukan "belum ada".
  Future<bool> tersedia();

  /// Semua chat milik sendiri beserta pesannya, kegiatan terbaru dulu.
  Future<List<ChatHp>> daftar();

  /// Daftar terakhir yang tersimpan di HP (CP27), atau null bila tidak ada.
  List<ChatHp>? tersimpan();

  /// Satu chat, atau null bila sudah dihapus.
  Future<ChatHp?> satu(String chatId);

  /// HP: membuat chat untuk [kode]; hasilnya id.
  Future<String> buatChat(String kode);

  /// HP: mengantrekan pertanyaan; hasilnya id. [gambar] adalah nama berkas
  /// yang SUDAH diunggah (CG4).
  Future<String> kirim(
    String chatId,
    String pertanyaan, {
    String? gambar,
    bool? sertakanData,
  });

  /// HP: mengunggah [png] sebagai berkas [nama] di folder milik sendiri.
  Future<void> unggahGambar(String nama, Uint8List png);

  /// Laptop: isi berkas [nama] dari folder milik sendiri (CG5).
  Future<Uint8List> unduhGambar(String nama);

  /// Menghapus berkas milik sendiri di server (CG5, CG8).
  Future<void> hapusGambar(List<String> nama);

  /// Berkas milik sendiri di server yang dibuat sebelum [sebelum] (CG8).
  Future<List<String>> gambarLama(DateTime sebelum);

  /// Salinan gambar [nama] di perangkat ini, atau null (CG7).
  Uint8List? salinanGambar(String nama);

  /// Menyimpan salinan di perangkat ini (CG7).
  Future<void> simpanSalinanGambar(String nama, Uint8List png);

  /// Menghapus salinan di perangkat ini.
  Future<void> hapusSalinanGambar(String nama);

  /// Membuang salinan yang tidak ada di [dipakai]: chatnya sudah terhapus
  /// otomatis setelah 30 hari (CG7).
  Future<void> pangkasSalinanGambar(Set<String> dipakai);

  /// HP: membatalkan pertanyaan yang belum berakhir. False bila sudah berakhir.
  Future<bool> batalkan(String id);

  /// HP: menghentikan jawaban yang sedang ditulis. False bila sudah berakhir.
  Future<bool> hentikan(String id);

  /// HP: menghapus chat beserta isinya.
  Future<void> hapusChat(String chatId);

  /// HP: menghapus satu pertanyaan yang tidak terjawab.
  Future<void> hapusPesan(String id);

  /// Laptop: pertanyaan yang menunggu, dari yang tertua.
  Future<List<PesanChatHp>> antrean();

  /// Laptop: mengambil pertanyaan yang masih antre. False bila sudah diambil
  /// atau dibatalkan.
  Future<bool> ambil(String id);

  /// Laptop: tanda masih hidup beserta teks sejauh ini. False bila sudah
  /// dibatalkan, dihentikan, atau dihapus (CP11).
  Future<bool> perbarui(
    String id, {
    required TahapChatHp tahap,
    String? jawaban,
  });

  /// Laptop: menutup pertanyaan yang berjalan (CP12).
  Future<bool> tutup(
    String id,
    StatusChatHp status, {
    String? jawaban,
    String? tanggalAcuan,
    List<String>? perluDicek,
    PenyebabGagal? penyebab,
    String? alasan,
  });

  /// Sinyal ada pertanyaan baru. Boleh tidak pernah berbunyi; laptop tetap
  /// memeriksa berkala.
  Stream<void> pertanyaanBaru();
}

const String _kolomPesan =
    'id,chat_id,pertanyaan,status,tahap,jawaban,tanggal_acuan,perlu_dicek,'
    'penyebab,alasan,dibuat,mulai,kabar,selesai,gambar,sertakan_data';

const String _kolomChat = 'id,kode,dibuat,chat_hp_pesan($_kolomPesan)';

/// Chat lewat Supabase.
class ChatHpRepositoryLive implements ChatHpRepository {
  /// Membuat repositori.
  const ChatHpRepositoryLive(this._klien);

  final SupabaseClient _klien;

  static const Duration _batasWaktu = Duration(seconds: 30);

  /// Berkas sampai 4 MB di jaringan seluler butuh lebih lama.
  static const Duration _batasWaktuBerkas = Duration(seconds: 90);

  /// Menyatukan semua kegagalan menjadi [GalatChatHp].
  static Future<T> _jaga<T>(
    Future<T> Function() aksi, {
    Duration batas = _batasWaktu,
  }) async {
    try {
      return await aksi().timeout(batas);
    } on GalatChatHp {
      rethrow;
    } on StorageException catch (e) {
      throw GalatChatHp(switch (e.statusCode) {
        // Tanpa kode HTTP: permintaannya tidak sampai.
        null => JenisGalatChatHp.jaringan,
        '401' => JenisGalatChatHp.sesiHabis,
        _ => JenisGalatChatHp.ditolak,
      });
    } on PostgrestException catch (e) {
      throw GalatChatHp(switch (e.code) {
        '42P01' || 'PGRST205' => JenisGalatChatHp.belumAktif,
        '42501' || 'PGRST301' => JenisGalatChatHp.sesiHabis,
        // Indeks unik "satu pertanyaan aktif per chat".
        '23505' => JenisGalatChatHp.masihAktif,
        // Pemicu batas harian; pemicu peralihan status memakai P0001 juga.
        'P0001' when e.hint == 'batas_harian' => JenisGalatChatHp.batasHarian,
        _ => JenisGalatChatHp.ditolak,
      });
    } on Object {
      throw const GalatChatHp(JenisGalatChatHp.jaringan);
    }
  }

  @override
  Future<bool> tersedia() async {
    try {
      await _jaga(() => _klien.from('chat_hp').select('id').limit(1));
      return true;
    } on GalatChatHp catch (e) {
      return e.jenis != JenisGalatChatHp.belumAktif;
    }
  }

  @override
  Future<List<ChatHp>> daftar() async {
    final baris = await _jaga(
      () => _klien
          .from('chat_hp')
          .select(_kolomChat)
          .order('dibuat', ascending: false)
          .limit(200),
    );
    return [for (final b in baris) ?ChatHp.dariJson(b)]
      ..sort((a, b) => b.terakhir.compareTo(a.terakhir));
  }

  // Simpanan ada di `data/seluler/chat_hp_cache.dart`.
  @override
  List<ChatHp>? tersimpan() => null;

  @override
  Future<ChatHp?> satu(String chatId) async {
    final baris = await _jaga(
      () => _klien.from('chat_hp').select(_kolomChat).eq('id', chatId),
    );
    return baris.isEmpty ? null : ChatHp.dariJson(baris.first);
  }

  @override
  Future<String> buatChat(String kode) async {
    final baris = await _jaga(
      () => _klien.from('chat_hp').insert({'kode': kode}).select('id').single(),
    );
    return baris['id'] as String;
  }

  @override
  Future<String> kirim(
    String chatId,
    String pertanyaan, {
    String? gambar,
    bool? sertakanData,
  }) async {
    final baris = await _jaga(
      () => _klien
          .from('chat_hp_pesan')
          .insert({
            'chat_id': chatId,
            'pertanyaan': pertanyaan.trim(),
            'gambar': ?gambar,
            'sertakan_data': ?(gambar == null ? null : sertakanData ?? false),
          })
          .select('id')
          .single(),
    );
    return baris['id'] as String;
  }

  /// Jalur berkas di bucket: `<user_id>/<uuid>.png`.
  String _jalur(String nama) {
    final id = _klien.auth.currentUser?.id;
    if (id == null) throw const GalatChatHp(JenisGalatChatHp.sesiHabis);
    if (!namaGambarChatHpSah(nama)) {
      throw const GalatChatHp(JenisGalatChatHp.ditolak);
    }
    return '$id/$nama';
  }

  @override
  Future<void> unggahGambar(String nama, Uint8List png) => _jaga(
    () => _klien.storage
        .from(bucketGambarChatHp)
        .uploadBinary(
          _jalur(nama),
          png,
          // Tanpa upsert: bucket tidak punya izin mengubah.
          fileOptions: const FileOptions(contentType: 'image/png'),
        ),
    batas: _batasWaktuBerkas,
  );

  @override
  Future<Uint8List> unduhGambar(String nama) => _jaga(
    () => _klien.storage.from(bucketGambarChatHp).download(_jalur(nama)),
    batas: _batasWaktuBerkas,
  );

  @override
  Future<void> hapusGambar(List<String> nama) async {
    final sah = nama.where(namaGambarChatHpSah).toList();
    if (sah.isEmpty) return;
    await _jaga(
      () => _klien.storage.from(bucketGambarChatHp).remove([
        for (final n in sah) _jalur(n),
      ]),
    );
  }

  @override
  Future<List<String>> gambarLama(DateTime sebelum) async {
    final id = _klien.auth.currentUser?.id;
    if (id == null) throw const GalatChatHp(JenisGalatChatHp.sesiHabis);
    final berkas = await _jaga(
      () => _klien.storage.from(bucketGambarChatHp).list(path: id),
    );
    return [
      for (final b in berkas)
        if (namaGambarChatHpSah(b.name) &&
            (DateTime.tryParse(b.createdAt ?? '')?.isBefore(sebelum) ?? false))
          b.name,
    ];
  }

  // Salinan di perangkat ada di `data/seluler/chat_hp_cache.dart`.
  @override
  Uint8List? salinanGambar(String nama) => null;

  @override
  Future<void> simpanSalinanGambar(String nama, Uint8List png) async {}

  @override
  Future<void> hapusSalinanGambar(String nama) async {}

  @override
  Future<void> pangkasSalinanGambar(Set<String> dipakai) async {}

  @override
  Future<bool> batalkan(String id) async {
    final baris = await _jaga(
      () => _klien
          .from('chat_hp_pesan')
          .update({'status': 'batal'})
          .eq('id', id)
          .inFilter('status', ['antre', 'berjalan'])
          .select('id'),
    );
    return baris.isNotEmpty;
  }

  @override
  Future<bool> hentikan(String id) async {
    final baris = await _jaga(
      () => _klien
          .from('chat_hp_pesan')
          .update({'status': 'dihentikan'})
          .eq('id', id)
          .eq('status', 'berjalan')
          .select('id'),
    );
    return baris.isNotEmpty;
  }

  @override
  Future<void> hapusChat(String chatId) =>
      _jaga(() => _klien.from('chat_hp').delete().eq('id', chatId));

  @override
  Future<void> hapusPesan(String id) => _jaga(
    () => _klien.from('chat_hp_pesan').delete().eq('id', id).inFilter(
      'status',
      ['gagal', 'batal', 'kedaluwarsa'],
    ),
  );

  @override
  Future<List<PesanChatHp>> antrean() async {
    final baris = await _jaga(
      () => _klien
          .from('chat_hp_pesan')
          .select(_kolomPesan)
          .eq('status', 'antre')
          .order('dibuat', ascending: true)
          .limit(50),
    );
    return [for (final b in baris) ?PesanChatHp.dariJson(b)];
  }

  @override
  Future<bool> ambil(String id) async {
    final baris = await _jaga(
      () => _klien
          .from('chat_hp_pesan')
          .update({'status': 'berjalan', 'tahap': TahapChatHp.ambilData.kolom})
          .eq('id', id)
          .eq('status', 'antre')
          .select('id'),
    );
    return baris.isNotEmpty;
  }

  @override
  Future<bool> perbarui(
    String id, {
    required TahapChatHp tahap,
    String? jawaban,
  }) async {
    final baris = await _jaga(
      () => _klien
          .from('chat_hp_pesan')
          .update({
            'tahap': tahap.kolom,
            'jawaban': ?(jawaban == null ? null : potongJawaban(jawaban)),
          })
          .eq('id', id)
          .eq('status', 'berjalan')
          .select('id'),
    );
    return baris.isNotEmpty;
  }

  @override
  Future<bool> tutup(
    String id,
    StatusChatHp status, {
    String? jawaban,
    String? tanggalAcuan,
    List<String>? perluDicek,
    PenyebabGagal? penyebab,
    String? alasan,
  }) async {
    assert(
      status == StatusChatHp.selesai ||
          status == StatusChatHp.dihentikan ||
          status == StatusChatHp.gagal ||
          status == StatusChatHp.batal,
    );
    final baris = await _jaga(
      () => _klien
          .from('chat_hp_pesan')
          .update({
            'status': status.name,
            'jawaban': ?(jawaban == null ? null : potongJawaban(jawaban)),
            'tanggal_acuan': ?tanggalAcuan,
            'perlu_dicek': ?perluDicek,
            'penyebab': ?penyebab?.name,
            // Batas `check (char_length(alasan) <= 300)`.
            'alasan': ?(alasan == null || alasan.length <= 300
                ? alasan
                : alasan.substring(0, 300)),
          })
          .eq('id', id)
          .eq('status', 'berjalan')
          .select('id'),
    );
    return baris.isNotEmpty;
  }

  @override
  Stream<void> pertanyaanBaru() {
    late final StreamController<void> aliran;
    RealtimeChannel? saluran;
    aliran = StreamController<void>(
      onListen: () {
        saluran =
            _klien
                .channel('chat-hp-antrean')
                .onPostgresChanges(
                  event: PostgresChangeEvent.insert,
                  schema: 'public',
                  table: 'chat_hp_pesan',
                  callback: (_) {
                    if (!aliran.isClosed) aliran.add(null);
                  },
                )
              ..subscribe();
      },
      onCancel: () async {
        final s = saluran;
        if (s != null) await _klien.removeChannel(s);
      },
    );
    return aliran.stream;
  }
}
