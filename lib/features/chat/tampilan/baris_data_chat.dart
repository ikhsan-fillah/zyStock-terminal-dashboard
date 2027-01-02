/// Baris "Data yang ikut dikirim" di bawah kepala, bisa dibuka tutup.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/chat/teks_tampilan_chat.dart';
import '../../../core/status/freshness_status.dart';
import '../../../ui/komponen/zy_focusable.dart';
import '../../../ui/komponen/zy_status_tag.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../konteks_chat.dart';
import 'keadaan_tampilan_chat.dart';

final TextStyle _kecil = ZyText.catatan.copyWith(
  fontSize: 11,
  color: ZyColors.chatTeksRedup,
);

/// Status data saham yang sedang dibahas (aturan e, CH8).
class BarisDataChat extends ConsumerStatefulWidget {
  /// Membuat baris untuk [kode].
  const BarisDataChat({required this.kode, super.key});

  final String kode;

  @override
  ConsumerState<BarisDataChat> createState() => _BarisDataChatState();
}

class _BarisDataChatState extends ConsumerState<BarisDataChat> {
  bool _buka = false;

  @override
  Widget build(BuildContext context) {
    final konteks = ref.watch(pratinjauKonteksChatProvider(widget.kode));
    final k = konteks.asData?.value;
    final FreshnessStatus? status;
    final String keterangan;
    if (konteks.hasError) {
      status = FreshnessStatus.kosong;
      keterangan = 'gagal dibaca';
    } else if (k == null) {
      status = null;
      keterangan = 'membaca data…';
    } else {
      final s = statusDataChat(
        basi: k.basi,
        adaData: k.data.tutup != null,
        sumber: [for (final x in k.sumber) x.status],
      );
      status = s;
      keterangan = teksStatusDataChat(
        s,
        tanggal: k.data.tanggalAcuan,
        kurang: [
          for (final x in k.sumber)
            if (x.status == FreshnessStatus.sebagian ||
                x.status == FreshnessStatus.kosong)
              x.nama,
        ],
      );
    }
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: ZyColors.chatJalur,
        border: Border(bottom: BorderSide(color: ZyColors.chatGaris)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ZyFocusable(
            onTap: () => setState(() => _buka = !_buka),
            radius: 0,
            builder: (context, hover, fokus) => SizedBox(
              height: 29,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Text('Data ${labelKodeChat(widget.kode)}', style: _kecil),
                    const SizedBox(width: 8),
                    if (status != null) ...[
                      ZyStatusTag(status),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Text(
                        keterangan,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _kecil,
                      ),
                    ),
                    Text(
                      _buka ? '▴' : '▾',
                      style: _kecil.copyWith(color: ZyColors.chatTeksPudar),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_buka && k != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: Column(
                children: [for (final s in k.sumber) _BarisSumber(s)],
              ),
            ),
        ],
      ),
    );
  }
}

class _BarisSumber extends StatelessWidget {
  const _BarisSumber(this.sumber);

  final SumberDataChat sumber;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 22,
    child: Row(
      children: [
        SizedBox(width: 76, child: Text(sumber.nama, style: _kecil)),
        SizedBox(
          width: 100,
          child: Align(
            alignment: Alignment.centerLeft,
            child: ZyStatusTag(sumber.status),
          ),
        ),
        Expanded(
          child: Text(
            sumber.keterangan ?? '-',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _kecil.copyWith(color: ZyColors.chatTeksPudar),
          ),
        ),
      ],
    ),
  );
}
