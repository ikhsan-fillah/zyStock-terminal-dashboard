/// Posisi dan ukuran terakhir tombol chat di SharedPreferences (CH17). Bukan
/// rahasia. Instance null (gagal dibuka di `main`) berarti tidak disimpan.
library;

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/chat/letak_chat.dart';

const String _kunciKiri = 'chat_kiri';
const String _kunciNaik = 'chat_naik';
const String _kunciBesar = 'chat_besar';

/// Letak tersimpan, atau bawaan.
LetakChat bacaLetakChat(SharedPreferences? p) => LetakChat(
  kiri: p?.getBool(_kunciKiri) ?? false,
  naik: p?.getDouble(_kunciNaik) ?? 0,
  besar: p?.getBool(_kunciBesar) ?? false,
);

/// Menyimpan [letak].
void simpanLetakChat(SharedPreferences? p, LetakChat letak) {
  p?.setBool(_kunciKiri, letak.kiri);
  p?.setDouble(_kunciNaik, letak.naik);
  p?.setBool(_kunciBesar, letak.besar);
}
