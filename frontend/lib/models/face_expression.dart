import 'package:material_ui/material_ui.dart';

/// 468 noktalı 3D Face Mesh geometrisinden gerçek zamanlı çıkarılan mimik türleri.
enum FacialExpressionType {
  neutral,
  smiling,
  mouthOpen,
  browRaised,
  lipPucker,
  blinking,
  winking;

  String get label {
    switch (this) {
      case FacialExpressionType.neutral:
        return 'Doğal';
      case FacialExpressionType.smiling:
        return 'Gülümseme';
      case FacialExpressionType.mouthOpen:
        return 'Ağız Açık';
      case FacialExpressionType.browRaised:
        return 'Kaş Kaldırma';
      case FacialExpressionType.lipPucker:
        return 'Dudak Büzme';
      case FacialExpressionType.blinking:
        return 'Göz Kapalı';
      case FacialExpressionType.winking:
        return 'Göz Kırpma';
    }
  }

  IconData get icon {
    switch (this) {
      case FacialExpressionType.neutral:
        return Icons.sentiment_neutral_rounded;
      case FacialExpressionType.smiling:
        return Icons.sentiment_very_satisfied_rounded;
      case FacialExpressionType.mouthOpen:
        return Icons.record_voice_over_rounded;
      case FacialExpressionType.browRaised:
        return Icons.mood_rounded;
      case FacialExpressionType.lipPucker:
        return Icons.favorite_rounded;
      case FacialExpressionType.blinking:
        return Icons.visibility_off_outlined;
      case FacialExpressionType.winking:
        return Icons.remove_red_eye_outlined;
    }
  }

  String get makeupInsight {
    switch (this) {
      case FacialExpressionType.neutral:
        return '468 noktalı 3D ağ stabil; ruj, allık ve far yüz hatlarına tam kilitli.';
      case FacialExpressionType.smiling:
        return 'Gülümserken dudak köşeleri ve elmacık yüksekliği 3D ağ ile canlı uyarlanır.';
      case FacialExpressionType.mouthOpen:
        return 'Konuşma/ağız açıklığında üst ve alt dudak iç sınırları dişlere taşmadan ayrılır.';
      case FacialExpressionType.browRaised:
        return 'Kaş yükselirken göz kapağı far alanı 468 nokta geometrisiyle dinamik genişler.';
      case FacialExpressionType.lipPucker:
        return 'Dudak büzme hareketinde 3D derinlik (Z) ve daralan dudak konturu korunur.';
      case FacialExpressionType.blinking:
        return 'Göz kapağı kapandığında göz farı tüm kapağı kesintisiz kaplar.';
      case FacialExpressionType.winking:
        return 'Sol ve sağ göz açıklığı ayrı ayrı izlenir; tek göz kırpma anında yansır.';
    }
  }
}

/// 468 nokta 3D Face Mesh mimik analiz sonucu.
class FacialExpressionResult {
  final FacialExpressionType primary;
  final double smileScore; // 0.0 - 1.0
  final double mouthOpenScore; // 0.0 - 1.0
  final double browRaiseScore; // 0.0 - 1.0
  final double lipPuckerScore; // 0.0 - 1.0
  final double leftEyeOpenScore; // 0.0 - 1.0
  final double rightEyeOpenScore; // 0.0 - 1.0
  final int meshPointCount;
  final double headYawDeg;
  final double headPitchDeg;
  final double headRollDeg;

  const FacialExpressionResult({
    this.primary = FacialExpressionType.neutral,
    this.smileScore = 0.0,
    this.mouthOpenScore = 0.0,
    this.browRaiseScore = 0.0,
    this.lipPuckerScore = 0.0,
    this.leftEyeOpenScore = 1.0,
    this.rightEyeOpenScore = 1.0,
    this.meshPointCount = 0,
    this.headYawDeg = 0.0,
    this.headPitchDeg = 0.0,
    this.headRollDeg = 0.0,
  });

  bool get is3DMeshActive => meshPointCount >= 400;

  String get shortHudLabel =>
      is3DMeshActive ? '3D $meshPointCount · ${primary.label}' : primary.label;
}
