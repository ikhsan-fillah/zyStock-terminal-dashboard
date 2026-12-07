import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_text_field.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../../bersama/login_controller.dart';

/// Layar login: email dan kata sandi. Tidak ada tombol daftar (akun dibuat di
/// Supabase). Email dan kata sandi tidak dicetak ke log atau galat.
class LoginPage extends ConsumerStatefulWidget {
  /// Membuat layar login.
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _email = TextEditingController();
  final _kataSandi = TextEditingController();
  final _fokusKataSandi = FocusNode();

  @override
  void initState() {
    super.initState();
    _email.addListener(_perbarui);
    _kataSandi.addListener(_perbarui);
  }

  void _perbarui() => setState(() {});

  @override
  void dispose() {
    _email.dispose();
    _kataSandi.dispose();
    _fokusKataSandi.dispose();
    super.dispose();
  }

  bool get _bolehMasuk =>
      _email.text.trim().isNotEmpty && _kataSandi.text.isNotEmpty;

  void _masuk() {
    final state = ref.read(loginControllerProvider);
    if (!_bolehMasuk || state.sedangProses) return;
    // Tidak di-await: hasilnya masuk ke state controller dan router.
    ref.read(loginControllerProvider.notifier).masuk(
          email: _email.text,
          kataSandi: _kataSandi.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(loginControllerProvider);
    final galat = state.galat;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('zyStock', style: ZyText.judulBesar),
                const SizedBox(height: 4),
                Text(
                  'Masuk dengan akun Supabase Anda untuk membuka data.',
                  style: ZyText.isiTabel.copyWith(color: ZyColors.dim),
                ),
                const SizedBox(height: 20),
                ZyTextField(
                  label: 'Email',
                  controller: _email,
                  autofocus: true,
                  enabled: !state.sedangProses,
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => _fokusKataSandi.requestFocus(),
                ),
                const SizedBox(height: 12),
                ZyTextField(
                  label: 'Kata sandi',
                  controller: _kataSandi,
                  focusNode: _fokusKataSandi,
                  obscureText: true,
                  enabled: !state.sedangProses,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _masuk(),
                ),
                if (galat != null) ...[
                  const SizedBox(height: 12),
                  _KotakGalat(pesan: pesanGalatLogin(galat)),
                ],
                const SizedBox(height: 16),
                ZyButton(
                  label: state.sedangProses ? 'Memproses…' : 'Masuk',
                  varian: ZyButtonVarian.utama,
                  onPressed: _bolehMasuk && !state.sedangProses ? _masuk : null,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Tidak ada pendaftaran. Akun dibuat langsung di Supabase.',
                  style: ZyText.catatan,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kotak galat dengan kata "GALAT" supaya maknanya tidak hanya lewat warna.
class _KotakGalat extends StatelessWidget {
  const _KotakGalat({required this.pesan});

  final String pesan;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: 'Galat. $pesan',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: ZyColors.tagNegBg,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text.rich(
          TextSpan(
            children: [
              const TextSpan(
                text: 'GALAT  ',
                style: TextStyle(fontWeight: FontWeight.w600, letterSpacing: 0.6),
              ),
              TextSpan(text: pesan),
            ],
          ),
          style: ZyText.isiTabelRapat.copyWith(color: ZyColors.tagNegFg),
        ),
      ),
    );
  }
}
