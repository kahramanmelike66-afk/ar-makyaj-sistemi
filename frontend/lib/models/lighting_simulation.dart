import 'package:material_ui/material_ui.dart';

/// Canlı kamerada farklı ortam ışıklarının kozmetik pigmentleri ve cilt tonu
/// üzerindeki etkisini simüle eden ışık profilleri.
enum LightingMode {
  natural,
  daylight,
  office,
  evening,
  nightFlash;

  String get shortLabel {
    switch (this) {
      case LightingMode.natural:
        return 'Doğal';
      case LightingMode.daylight:
        return 'Gün Işığı';
      case LightingMode.office:
        return 'Ofis';
      case LightingMode.evening:
        return 'Akşam';
      case LightingMode.nightFlash:
        return 'Flaş';
    }
  }

  String get title {
    switch (this) {
      case LightingMode.natural:
        return 'Kamera Orijinal';
      case LightingMode.daylight:
        return 'Gün Işığı (5600K)';
      case LightingMode.office:
        return 'Ofis Beyazı (4200K)';
      case LightingMode.evening:
        return 'Akşam Mum (2900K)';
      case LightingMode.nightFlash:
        return 'Gece Flaş (6500K)';
    }
  }

  String get kelvinLabel {
    switch (this) {
      case LightingMode.natural:
        return 'Orijinal';
      case LightingMode.daylight:
        return '5600K';
      case LightingMode.office:
        return '4200K';
      case LightingMode.evening:
        return '2900K';
      case LightingMode.nightFlash:
        return '6500K';
    }
  }

  String get description {
    switch (this) {
      case LightingMode.natural:
        return 'Mevcut ortam ışığı filtresiz gösterilir.';
      case LightingMode.daylight:
        return 'Dış mekân gün ışığında renklerin gerçek tonunu gösterir.';
      case LightingMode.office:
        return 'Soğuk beyaz floresan altında sıcak/soğuk kaymayı gösterir.';
      case LightingMode.evening:
        return 'Sıcak restoran ışığında makyajın yumuşamasını simüle eder.';
      case LightingMode.nightFlash:
        return 'Gece fotoğraf flaşında net pigment ve kontrastı gösterir.';
    }
  }

  IconData get icon {
    switch (this) {
      case LightingMode.natural:
        return Icons.auto_fix_off_rounded;
      case LightingMode.daylight:
        return Icons.wb_sunny_rounded;
      case LightingMode.office:
        return Icons.fluorescent_rounded;
      case LightingMode.evening:
        return Icons.nights_stay_rounded;
      case LightingMode.nightFlash:
        return Icons.flash_on_rounded;
    }
  }

  /// CIE L*a*b* uzayında pigment üzerine uygulanan ışık sıcaklığı kayması.
  double get labDeltaL {
    switch (this) {
      case LightingMode.natural:
        return 0.0;
      case LightingMode.daylight:
        return 3.5;
      case LightingMode.office:
        return 1.5;
      case LightingMode.evening:
        return -5.5;
      case LightingMode.nightFlash:
        return 5.0;
    }
  }

  double get labDeltaA {
    switch (this) {
      case LightingMode.natural:
        return 0.0;
      case LightingMode.daylight:
        return 0.5;
      case LightingMode.office:
        return -2.2;
      case LightingMode.evening:
        return 3.8;
      case LightingMode.nightFlash:
        return 1.0;
    }
  }

  double get labDeltaB {
    switch (this) {
      case LightingMode.natural:
        return 0.0;
      case LightingMode.daylight:
        return -1.5;
      case LightingMode.office:
        return -6.0;
      case LightingMode.evening:
        return 8.5;
      case LightingMode.nightFlash:
        return -3.0;
    }
  }

  /// Kamera + makyaj üzerine uygulanan hafif atmosferik renk yıkaması.
  Color get overlayTint {
    switch (this) {
      case LightingMode.natural:
        return Colors.transparent;
      case LightingMode.daylight:
        return const Color(0xFFFFF8EC).withValues(alpha: 0.10);
      case LightingMode.office:
        return const Color(0xFFD8ECFF).withValues(alpha: 0.13);
      case LightingMode.evening:
        return const Color(0xFFFF9E44).withValues(alpha: 0.18);
      case LightingMode.nightFlash:
        return const Color(0xFFEAF2FF).withValues(alpha: 0.10);
    }
  }

  /// Kenar karartma (vinyet) şiddeti (akşam ve flaş atmosferi için).
  double get vignetteStrength {
    switch (this) {
      case LightingMode.natural:
      case LightingMode.daylight:
        return 0.0;
      case LightingMode.office:
        return 0.08;
      case LightingMode.evening:
        return 0.36;
      case LightingMode.nightFlash:
        return 0.44;
    }
  }
}
