import 'package:material_ui/material_ui.dart';

/// Ruj, göz farı ve allık için canlı AR yüzey doku seçenekleri.
enum MakeupTexture {
  matte,
  glossy;

  String get label {
    switch (this) {
      case MakeupTexture.matte:
        return 'Mat';
      case MakeupTexture.glossy:
        return 'Parlak';
    }
  }

  String get fullLabel {
    switch (this) {
      case MakeupTexture.matte:
        return 'Kadife Mat';
      case MakeupTexture.glossy:
        return 'Parlak (Glossy)';
    }
  }

  IconData get icon {
    switch (this) {
      case MakeupTexture.matte:
        return Icons.blur_off_rounded;
      case MakeupTexture.glossy:
        return Icons.water_drop_outlined;
    }
  }
}
