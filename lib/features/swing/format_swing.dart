import 'package:flutter/material.dart';

import '../../core/format/format_angka.dart';
import '../../core/swing/istilah_swing.dart';
import '../../core/swing/keputusan_swing.dart';
import '../../core/swing/status_sentuh.dart';
import '../../core/swing/teks_swing.dart';
import '../../data/models/swing_status.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import 'data_swing.dart';

export '../../core/swing/teks_swing.dart'
    show tanggalPendek, teksBelumDievaluasi;

/// Level harga untuk ditampilkan: bilangan bulat (tick IDX) tanpa desimal,
/// selain itu 2 desimal. Null menjadi "-".
String teksLevel(double? nilai) {
  if (!adaNilai(nilai)) return teksKosong;
  return nilai == nilai!.roundToDouble()
      ? formatInt(nilai)
      : formatDesimal(nilai, 2);
}

/// Teks bias pendek untuk tabel riwayat.
String teksBiasPendek(BiasSwing? bias) => switch (bias) {
  BiasSwing.naik => '▲ NAIK',
  BiasSwing.menungguKonfirmasi => '◆ MENUNGGU',
  null => teksKosong,
};

/// Hasil untuk tabel riwayat gaya kanvas: "berjalan", "✓ TP1 tercapai",
/// "✓ TP2 tercapai", "✗ Cut loss", "◆ Sideways". Simbol bentuk menyertai
/// warna.
String teksHasilRiwayat(HasilSwing? hasil) =>
    switch (hasil ?? HasilSwing.berjalan) {
      HasilSwing.berjalan => 'berjalan',
      HasilSwing.tp1 => '✓ TP1 tercapai',
      HasilSwing.tp2 => '✓ TP2 tercapai',
      HasilSwing.cutLoss => '✗ Cut loss',
      HasilSwing.sideways => '◆ Sideways',
    };

/// Nama hasil di legenda donat (huruf biasa, seperti kanvas).
String namaHasilLegenda(HasilSwing hasil) => switch (hasil) {
  HasilSwing.berjalan => 'Berjalan',
  HasilSwing.tp1 => 'TP1 tercapai',
  HasilSwing.tp2 => 'TP2 tercapai',
  HasilSwing.cutLoss => 'Cut loss',
  HasilSwing.sideways => 'Sideways',
};

/// Teks hasil pendek untuk tabel riwayat, dengan simbol bentuk.
String teksHasilPendek(HasilSwing? hasil) {
  final h = hasil ?? HasilSwing.berjalan;
  final kata = switch (h) {
    HasilSwing.berjalan => 'BERJALAN',
    HasilSwing.tp1 => 'TP1',
    HasilSwing.tp2 => 'TP2',
    HasilSwing.cutLoss => 'CUT LOSS',
    HasilSwing.sideways => 'SIDEWAYS',
  };
  return '${h.simbol} $kata';
}

/// Warna hasil (donat dan riwayat): berjalan abu, TP1 hijau, TP2 hijau muda,
/// cut loss merah, sideways abu terang (Lampiran C.10). Warna selalu disertai
/// simbol dan teks.
Color warnaHasil(HasilSwing? hasil) => switch (hasil ?? HasilSwing.berjalan) {
  HasilSwing.berjalan => ZyColors.dim,
  HasilSwing.tp1 => ZyColors.up,
  HasilSwing.tp2 => ZyColors.tp2,
  HasilSwing.cutLoss => ZyColors.down,
  HasilSwing.sideways => ZyColors.textBright,
};

/// Varian tag untuk [hasil].
ZyTagVarian varianHasil(HasilSwing? hasil) =>
    switch (hasil ?? HasilSwing.berjalan) {
      HasilSwing.berjalan => ZyTagVarian.info,
      HasilSwing.tp1 || HasilSwing.tp2 => ZyTagVarian.segar,
      HasilSwing.cutLoss => ZyTagVarian.basi,
      HasilSwing.sideways => ZyTagVarian.kosong,
    };

/// Tag hasil analisa: simbol bentuk dan teks, bukan hanya warna.
class TagHasilSwing extends StatelessWidget {
  /// Membuat tag untuk [hasil] (null dianggap berjalan).
  const TagHasilSwing(this.hasil, {super.key});

  /// Hasil analisa.
  final HasilSwing? hasil;

  @override
  Widget build(BuildContext context) {
    final h = hasil ?? HasilSwing.berjalan;
    return ZyTag(varianHasil(h), label: h.label, ikon: h.simbol);
  }
}

/// Tag amber DISESUAIKAN: level berbeda dari saran Claude.
class TagDisesuaikan extends StatelessWidget {
  /// Membuat tag.
  const TagDisesuaikan({super.key});

  @override
  Widget build(BuildContext context) =>
      const ZyTag(ZyTagVarian.sebagian, label: 'DISESUAIKAN', ikon: '✎');
}

/// Varian tag untuk [status]. Setiap status punya TEKS tag sendiri
/// ([StatusSentuh.tag]); warna hanya penguat (aturan e dan f).
///
/// - TP1, TP2: hijau; SL, BATAL: merah; TERLEWAT, AMBIGU: amber;
/// - ENTRY: biru (varian `kandidat` hanya dipinjam warnanya; labelnya diganti);
/// - KEDALUWARSA: abu; MENUNGGU: netral; tidak dikenal: abu.
/// Warna ini USULAN; artboard 3b hanya menggambar TERLEWAT, BATAL, dan ENTRY.
ZyTagVarian varianStatusSentuh(StatusSentuh status) => switch (status) {
  StatusSentuh.tp1Tersentuh || StatusSentuh.tp2Tersentuh => ZyTagVarian.segar,
  StatusSentuh.slTersentuh ||
  StatusSentuh.batalSebelumEntry => ZyTagVarian.basi,
  StatusSentuh.terlewat || StatusSentuh.ambigu => ZyTagVarian.sebagian,
  StatusSentuh.entryTersentuh => ZyTagVarian.kandidat,
  StatusSentuh.menungguEntry => ZyTagVarian.info,
  StatusSentuh.kedaluwarsa || StatusSentuh.tidakDikenal => ZyTagVarian.kosong,
};

/// Sebab BATAL untuk tag di daftar saham dan Riwayat (disetujui Ikhsan 4 Des
/// 2026): `tag` = teks tag, `ucapan` = teks untuk pembaca layar. Aturannya di
/// [sebabBatalDari]; null berarti tag tetap "BATAL".
({String tag, String ucapan})? sebabBatal(
  SwingStatus status, {
  double? levelBatal,
}) {
  final sebab = sebabBatalDari(
    status: status.status,
    slTanggal: status.slTanggal,
    batalTanggal: status.batalTanggal,
    level: adaNilai(levelBatal) ? teksLevel(levelBatal) : null,
  );
  if (sebab == null) return null;
  return (tag: '${status.status.tag} · ${sebab.akhiran}', ucapan: sebab.ucapan);
}

/// Tag status sentuhan: teks [StatusSentuh.tag] (bukan hanya warna). Status
/// tidak dikenal tampil "-".
class TagStatusSentuh extends StatelessWidget {
  /// Membuat tag untuk [status]. [sebab] mengganti teks tag BATAL.
  const TagStatusSentuh(this.status, {this.sebab, super.key});

  /// Status sentuhan.
  final StatusSentuh status;

  /// Sebab BATAL dari [sebabBatal]; null = teks bawaan status.
  final ({String tag, String ucapan})? sebab;

  @override
  Widget build(BuildContext context) {
    final s = sebab;
    return Semantics(
      label:
          'Status sentuhan: ${status.nama}'
          '${s == null ? '' : ', ${s.ucapan}'}',
      excludeSemantics: true,
      child: ZyTag(varianStatusSentuh(status), label: s?.tag ?? status.tag),
    );
  }
}

/// Tag label keputusan sesudah TP2 atau SL. Teksnya selalu tampil; warna hanya
/// penguat (aturan f).
class TagKeputusanSwing extends StatelessWidget {
  /// Membuat tag untuk [keputusan].
  const TagKeputusanSwing(this.keputusan, {super.key});

  /// Keputusannya.
  final KeputusanSwing keputusan;

  @override
  Widget build(BuildContext context) => ZyTag(switch (keputusan.label) {
    LabelKeputusan.targetTercapai => ZyTagVarian.segar,
    LabelKeputusan.berisikoTurun ||
    LabelKeputusan.rencanaGagal => ZyTagVarian.basi,
    LabelKeputusan.koreksi ||
    LabelKeputusan.belumJelas ||
    LabelKeputusan.turunDiBawahTp1 ||
    LabelKeputusan.pulihSementara => ZyTagVarian.sebagian,
    LabelKeputusan.menungguKonfirmasi => ZyTagVarian.info,
    LabelKeputusan.tidakDikenal => ZyTagVarian.kosong,
  }, label: keputusan.label.nama.toUpperCase());
}

/// Tag status satu analisa untuk daftar saham dan Riwayat. Satu widget untuk
/// keduanya supaya tampilannya sama: memuat, galat (BUKAN "belum dievaluasi"),
/// belum dievaluasi, atau tag status.
class TagStatusSwing extends StatelessWidget {
  /// Membuat tag untuk [lihat]. [levelBatal] = `level_batal` analisanya.
  const TagStatusSwing(this.lihat, {this.levelBatal, super.key});

  /// Status yang terlihat.
  final LihatStatusSwing lihat;

  /// Level batal analisa, untuk tag "BATAL · < level".
  final double? levelBatal;

  /// Teks untuk pembaca layar dan ringkasan baris.
  static String ringkas(LihatStatusSwing lihat, {double? levelBatal}) {
    switch (lihat) {
      case StatusSwingMemuat():
        return 'status memuat';
      case StatusSwingGalat():
        return 'status gagal dibaca';
      case StatusSwingBelum():
        return 'status $teksBelumDievaluasi'.toLowerCase();
      case StatusSwingAda(:final status):
        final sebab = sebabBatal(status, levelBatal: levelBatal);
        return 'status ${status.status.nama}'
            '${sebab == null ? '' : ', ${sebab.ucapan}'}';
    }
  }

  @override
  Widget build(BuildContext context) => switch (lihat) {
    StatusSwingMemuat() => const ZyTag(ZyTagVarian.info, label: '… MEMUAT'),
    StatusSwingGalat() => const ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
    StatusSwingBelum() => const ZyTag(
      ZyTagVarian.kosong,
      label: teksBelumDievaluasi,
    ),
    StatusSwingAda(:final status) => TagStatusSentuh(
      status.status,
      sebab: sebabBatal(status, levelBatal: levelBatal),
    ),
  };
}

/// Warna teks arah: hijau naik, netral sideways, merah turun, abu bila tidak
/// tercatat. Selalu disertai simbol dan teks.
Color warnaArah(ArahSwing? arah) => switch (arah) {
  ArahSwing.naik => ZyColors.up,
  ArahSwing.sideways => ZyColors.textBright,
  ArahSwing.turun => ZyColors.down,
  null => ZyColors.mute,
};

/// Tag arah analisa: simbol ▲ ◆ ▼ dan teks UP TREND, SIDEWAYS, DOWN TREND.
/// Arah null menjadi "ARAH: -" (aturan d).
class TagArahSwing extends StatelessWidget {
  /// Membuat tag untuk [arah].
  const TagArahSwing(this.arah, {super.key});

  /// Arah analisa; null = tidak tercatat.
  final ArahSwing? arah;

  @override
  Widget build(BuildContext context) {
    final a = arah;
    if (a == null) {
      return const ZyTag(ZyTagVarian.kosong, label: 'ARAH: -');
    }
    return ZyTag(
      switch (a) {
        ArahSwing.naik => ZyTagVarian.segar,
        ArahSwing.sideways => ZyTagVarian.info,
        ArahSwing.turun => ZyTagVarian.basi,
      },
      label: a.label,
      ikon: a.simbol,
    );
  }
}
