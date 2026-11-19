import 'package:flutter/material.dart';

import 'zy_button.dart';

/// Satu pilihan di [ZyToggleGroup].
class ZyToggleItem<T> {
  /// Membuat pilihan dengan [nilai] dan [label] tampilan.
  const ZyToggleItem(this.nilai, this.label);

  /// Nilai yang dilaporkan saat dipilih.
  final T nilai;

  /// Teks pilihan.
  final String label;
}

/// Grup toggle pilih-satu. Tiap segmen memakai Semantics `selected`
/// (setara aria-pressed) dan tampil berbeda saat terpilih.
class ZyToggleGroup<T> extends StatelessWidget {
  /// Membuat grup toggle. [onChanged] null menonaktifkan grup.
  const ZyToggleGroup({
    required this.items,
    required this.value,
    required this.onChanged,
    this.kecil = false,
    super.key,
  });

  /// Pilihan yang tersedia.
  final List<ZyToggleItem<T>> items;

  /// Nilai terpilih saat ini.
  final T value;

  /// Dipanggil saat pengguna memilih nilai lain.
  final ValueChanged<T>? onChanged;

  /// Ukuran kecil (tinggi 20).
  final bool kecil;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          for (final item in items)
            ZyButton(
              label: item.label,
              kecil: kecil,
              selected: item.nilai == value,
              onPressed:
                  onChanged == null ? null : () => onChanged!(item.nilai),
            ),
        ],
      ),
    );
  }
}
