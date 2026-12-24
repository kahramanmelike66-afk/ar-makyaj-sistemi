import 'package:material_ui/material_ui.dart';

/// Uygulamadaki tüm AR makyaj kategorileri.
enum MakeupCategory {
  foundation,
  concealer,
  eyebrow,
  eyeshadow,
  blush,
  lip,
  preset;

  /// Kullanıcı arayüzünde gösterilecek Türkçe kategori adı.
  String get label {
    switch (this) {
      case MakeupCategory.foundation:
        return 'Fondöten';
      case MakeupCategory.concealer:
        return 'Kapatıcı';
      case MakeupCategory.eyebrow:
        return 'Kaş';
      case MakeupCategory.eyeshadow:
        return 'Göz Farı';
      case MakeupCategory.blush:
        return 'Allık';
      case MakeupCategory.lip:
        return 'Ruj';
      case MakeupCategory.preset:
        return 'Hazır Stil';
    }
  }

  /// Kategoriye karşılık gelen ikon.
  IconData get icon {
    switch (this) {
      case MakeupCategory.foundation:
        return Icons.face_rounded;
      case MakeupCategory.concealer:
        return Icons.wb_sunny_outlined;
      case MakeupCategory.eyebrow:
        return Icons.brush_rounded;
      case MakeupCategory.eyeshadow:
        return Icons.visibility_outlined;
      case MakeupCategory.blush:
        return Icons.blur_on_rounded;
      case MakeupCategory.lip:
        return Icons.face_retouching_natural;
      case MakeupCategory.preset:
        return Icons.auto_awesome_rounded;
    }
  }
}
