import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/face_makeup_geometry.dart';

/// Geometrik kontur oranlarıyla belirlenen 5 temel yüz şekli.
enum FaceShapeType {
  oval,
  round,
  square,
  heart,
  long;

  String get title {
    switch (this) {
      case FaceShapeType.oval:
        return 'Oval Yüz';
      case FaceShapeType.round:
        return 'Yuvarlak Yüz';
      case FaceShapeType.square:
        return 'Kare Yüz';
      case FaceShapeType.heart:
        return 'Kalp Yüz';
      case FaceShapeType.long:
        return 'Uzun Yüz';
    }
  }

  String get shortLabel {
    switch (this) {
      case FaceShapeType.oval:
        return 'Oval';
      case FaceShapeType.round:
        return 'Yuvarlak';
      case FaceShapeType.square:
        return 'Kare';
      case FaceShapeType.heart:
        return 'Kalp';
      case FaceShapeType.long:
        return 'Uzun';
    }
  }

  IconData get icon {
    switch (this) {
      case FaceShapeType.oval:
        return Icons.face_retouching_natural;
      case FaceShapeType.round:
        return Icons.circle_outlined;
      case FaceShapeType.square:
        return Icons.crop_square_rounded;
      case FaceShapeType.heart:
        return Icons.favorite_outline_rounded;
      case FaceShapeType.long:
        return Icons.stay_current_portrait_rounded;
    }
  }
}

/// AR allık katmanını yüz şekline göre otomatik konumlandıran geometri profili.
class BlushPlacementProfile {
  /// Yanak merkezine göre dikey kaydırma (yüz genişliğinin oranı; negatif = yukarı).
  final double offsetYFactor;

  /// Yanak merkezine göre dışa yatay kaydırma (yüz genişliğinin oranı).
  final double offsetXOuterFactor;

  /// Allık eğim açısına eklenecek ekstra radyan (pozitif = şakağa doğru daha dik).
  final double extraTiltRad;

  /// Allık yatay/dikey yarıçap ölçeği.
  final double radiusXScale;
  final double radiusYScale;

  /// Kullanıcıya gösterilen allık uygulama tekniği özeti.
  final String techniqueLabel;

  const BlushPlacementProfile({
    required this.offsetYFactor,
    required this.offsetXOuterFactor,
    required this.extraTiltRad,
    required this.radiusXScale,
    required this.radiusYScale,
    required this.techniqueLabel,
  });
}

/// ML Kit yüz ovalinden hesaplanan yüz şekli analiz sonucu ve makyaj rehberi.
class FaceShapeResult {
  final FaceShapeType shape;
  final double heightToWidthRatio;
  final double foreheadToJawRatio;
  final double cheekToJawRatio;
  final int confidencePercent;
  final String summary;
  final BlushPlacementProfile blushProfile;
  final String blushTip;
  final String browTip;
  final String eyeTip;
  final String lipTip;

  const FaceShapeResult({
    required this.shape,
    required this.heightToWidthRatio,
    required this.foreheadToJawRatio,
    required this.cheekToJawRatio,
    required this.confidencePercent,
    required this.summary,
    required this.blushProfile,
    required this.blushTip,
    required this.browTip,
    required this.eyeTip,
    required this.lipTip,
  });
}

/// ML Kit [FaceMakeupGeometry.faceOval] kontur noktalarından alın, elmacık,
/// çene genişliği ve yüz uzunluğu oranlarını çıkararak yüz şeklini analiz eder.
class FaceShapeAnalyzer {
  const FaceShapeAnalyzer._();

  /// Canlı yüz geometrisinden yüz şekli analizi yapar.
  /// Baş çok yana dönükse (`|yaw| > 22°`) oranlar bozulacağından `null` döner.
  static FaceShapeResult? analyze(FaceMakeupGeometry geometry) {
    if (!geometry.hasFaceOval || geometry.headYawDeg.abs() > 22.0) {
      return null;
    }

    final pts = geometry.faceOval;
    double minY = pts.first.dy;
    double maxY = pts.first.dy;
    for (final p in pts) {
      if (p.dy < minY) minY = p.dy;
      if (p.dy > maxY) maxY = p.dy;
    }

    final height = maxY - minY;
    if (height < 20.0) return null;

    final foreheadW = _horizontalSpanInBand(pts, minY, height, 0.12, 0.30);
    final cheekW = _horizontalSpanInBand(pts, minY, height, 0.40, 0.60);
    final jawW = _horizontalSpanInBand(pts, minY, height, 0.72, 0.88);

    if (foreheadW <= 1 || cheekW <= 1 || jawW <= 1) return null;

    final hwRatio = height / cheekW;
    final fjRatio = foreheadW / jawW;
    final cjRatio = cheekW / jawW;

    return classifyRatios(
      heightToWidthRatio: hwRatio,
      foreheadToJawRatio: fjRatio,
      cheekToJawRatio: cjRatio,
    );
  }

  /// Ölçülen yüz oranlarını 5 yüz şeklinden birine sınıflandırır (birim test edilebilir).
  static FaceShapeResult classifyRatios({
    required double heightToWidthRatio,
    required double foreheadToJawRatio,
    required double cheekToJawRatio,
  }) {
    final FaceShapeType shape;
    int confidence = 86;

    if (heightToWidthRatio >= 1.44) {
      shape = FaceShapeType.long;
      confidence = (84 + ((heightToWidthRatio - 1.44) * 45)).round().clamp(82, 97);
    } else if (foreheadToJawRatio >= 1.18 && cheekToJawRatio >= 1.24) {
      shape = FaceShapeType.heart;
      confidence = (84 + ((foreheadToJawRatio - 1.18) * 55)).round().clamp(82, 97);
    } else if (heightToWidthRatio <= 1.23) {
      if (cheekToJawRatio <= 1.13) {
        shape = FaceShapeType.square;
        confidence = (85 + ((1.13 - cheekToJawRatio) * 60)).round().clamp(82, 96);
      } else {
        shape = FaceShapeType.round;
        confidence = (85 + ((1.23 - heightToWidthRatio) * 55)).round().clamp(82, 97);
      }
    } else if (cheekToJawRatio <= 1.12 && foreheadToJawRatio <= 1.08) {
      shape = FaceShapeType.square;
      confidence = 87;
    } else {
      shape = FaceShapeType.oval;
      final distFromIdeal = (heightToWidthRatio - 1.33).abs();
      confidence = (95 - distFromIdeal * 55).round().clamp(82, 96);
    }

    return _buildResult(
      shape: shape,
      heightToWidthRatio: heightToWidthRatio,
      foreheadToJawRatio: foreheadToJawRatio,
      cheekToJawRatio: cheekToJawRatio,
      confidencePercent: confidence,
    );
  }

  /// Sunum ve demo önizleme için istenen yüz şeklinin örnek sonucunu döndürür.
  static FaceShapeResult sampleForType(FaceShapeType type) {
    switch (type) {
      case FaceShapeType.oval:
        return _buildResult(
          shape: FaceShapeType.oval,
          heightToWidthRatio: 1.33,
          foreheadToJawRatio: 1.09,
          cheekToJawRatio: 1.19,
          confidencePercent: 93,
        );
      case FaceShapeType.round:
        return _buildResult(
          shape: FaceShapeType.round,
          heightToWidthRatio: 1.16,
          foreheadToJawRatio: 1.07,
          cheekToJawRatio: 1.21,
          confidencePercent: 91,
        );
      case FaceShapeType.square:
        return _buildResult(
          shape: FaceShapeType.square,
          heightToWidthRatio: 1.22,
          foreheadToJawRatio: 1.02,
          cheekToJawRatio: 1.08,
          confidencePercent: 90,
        );
      case FaceShapeType.heart:
        return _buildResult(
          shape: FaceShapeType.heart,
          heightToWidthRatio: 1.31,
          foreheadToJawRatio: 1.26,
          cheekToJawRatio: 1.32,
          confidencePercent: 92,
        );
      case FaceShapeType.long:
        return _buildResult(
          shape: FaceShapeType.long,
          heightToWidthRatio: 1.52,
          foreheadToJawRatio: 1.08,
          cheekToJawRatio: 1.15,
          confidencePercent: 92,
        );
    }
  }

  static double _horizontalSpanInBand(
    List<Offset> pts,
    double minY,
    double height,
    double startFrac,
    double endFrac,
  ) {
    final y0 = minY + height * startFrac;
    final y1 = minY + height * endFrac;
    double minX = double.infinity;
    double maxX = double.negativeInfinity;
    int count = 0;

    for (final p in pts) {
      if (p.dy >= y0 && p.dy <= y1) {
        if (p.dx < minX) minX = p.dx;
        if (p.dx > maxX) maxX = p.dx;
        count++;
      }
    }

    if (count < 2 || !minX.isFinite || !maxX.isFinite) {
      // Yeterli nokta banda düşmediyse hedef yüksekliğe en yakın sol/sağ noktaları bul
      final targetY = (y0 + y1) / 2;
      final sorted = List<Offset>.from(pts)
        ..sort((a, b) => (a.dy - targetY).abs().compareTo((b.dy - targetY).abs()));
      final nearest = sorted.take(math.min(4, sorted.length));
      minX = nearest.map((e) => e.dx).reduce(math.min);
      maxX = nearest.map((e) => e.dx).reduce(math.max);
    }
    return (maxX - minX).abs();
  }

  static FaceShapeResult _buildResult({
    required FaceShapeType shape,
    required double heightToWidthRatio,
    required double foreheadToJawRatio,
    required double cheekToJawRatio,
    required int confidencePercent,
  }) {
    switch (shape) {
      case FaceShapeType.oval:
        return FaceShapeResult(
          shape: shape,
          heightToWidthRatio: heightToWidthRatio,
          foreheadToJawRatio: foreheadToJawRatio,
          cheekToJawRatio: cheekToJawRatio,
          confidencePercent: confidencePercent,
          summary:
              'Alın, elmacık ve çene oranlarınız dengelidir; neredeyse her makyaj tekniği yüz hatlarınızla doğal uyum yakalar.',
          blushProfile: const BlushPlacementProfile(
            offsetYFactor: -0.01,
            offsetXOuterFactor: 0.0,
            extraTiltRad: 0.0,
            radiusXScale: 1.0,
            radiusYScale: 1.0,
            techniqueLabel: 'Elmacık ortasından şakağa klasik yumuşak geçiş',
          ),
          blushTip:
              'Allığı elmacık kemiklerinizin tam üzerine sürüp şakaklara doğru hafifçe dağıtın.',
          browTip:
              'Doğal kavisli, çok keskin olmayan yumuşak bir kaş formu yüz dengesini korur.',
          eyeTip:
              'Hem dumanlı hem ışıltılı göz farlarını göz kapağı katlanma çizgisine kadar dengeli uygulayabilirsiniz.',
          lipTip:
              'Dengeli oranlar sayesinde hem nude hem de klasik kırmızı/bordo dudak tonları güçlü durur.',
        );

      case FaceShapeType.round:
        return FaceShapeResult(
          shape: shape,
          heightToWidthRatio: heightToWidthRatio,
          foreheadToJawRatio: foreheadToJawRatio,
          cheekToJawRatio: cheekToJawRatio,
          confidencePercent: confidencePercent,
          summary:
              'Yüz eni ve boyu birbirine yakın, yanak ve çene hatları yumuşaktır. Yukarı yönlü uygulamalar yüzü daha ince ve kalkık gösterir.',
          blushProfile: const BlushPlacementProfile(
            offsetYFactor: -0.045,
            offsetXOuterFactor: 0.035,
            extraTiltRad: 0.24,
            radiusXScale: 1.08,
            radiusYScale: 0.84,
            techniqueLabel: 'Elmacık üstünden şakağa çapraz yukarı (lifting) uygulama',
          ),
          blushTip:
              'AR allık otomatik olarak elmacık üstüne ve şakağa çapraz yükseltildi; yanak ortasına yuvarlak sürmek yerine yukarı dağıtın.',
          browTip:
              'Hafif belirgin ve yüksek kavisli kaşlar yüzünüze dikey uzunluk ve netlik kazandırır.',
          eyeTip:
              'Göz farını dış köşede hafifçe şakağa doğru yukarı uzatarak bakışlara çekik form verin.',
          lipTip:
              'Dudak ortasına hafif canlılık veya belirgin bir ton uygulamak yüz merkezini dengeler.',
        );

      case FaceShapeType.square:
        return FaceShapeResult(
          shape: shape,
          heightToWidthRatio: heightToWidthRatio,
          foreheadToJawRatio: foreheadToJawRatio,
          cheekToJawRatio: cheekToJawRatio,
          confidencePercent: confidencePercent,
          summary:
              'Alın ve çene genişliği güçlü ve belirgindir. Yumuşak dairesel geçişler köşeli hatlara zarif bir denge kazandırır.',
          blushProfile: const BlushPlacementProfile(
            offsetYFactor: -0.015,
            offsetXOuterFactor: -0.01,
            extraTiltRad: -0.06,
            radiusXScale: 0.96,
            radiusYScale: 1.08,
            techniqueLabel: 'Yanak dolgunluğunda yumuşak oval dağıtma',
          ),
          blushTip:
              'AR allık köşeli hatları yumuşatmak için elmacık dolgunluğuna daha oval yerleştirildi; keskin çizgilerden kaçının.',
          browTip:
              'Sert açılı kaşlar yerine yumuşak kavisli doğal kaşlar yüz ifadesini daha sıcak gösterir.',
          eyeTip:
              'Göz kapağında yumuşak buğulu saten veya ışıltılı geçişler bakışları ön plana çıkarır.',
          lipTip:
              'Yumuşak hatlı saten rujlar ve dolgun orta geçiş çene hattının sertliğini dengeler.',
        );

      case FaceShapeType.heart:
        return FaceShapeResult(
          shape: shape,
          heightToWidthRatio: heightToWidthRatio,
          foreheadToJawRatio: foreheadToJawRatio,
          cheekToJawRatio: cheekToJawRatio,
          confidencePercent: confidencePercent,
          summary:
              'Alın ve elmacık bölgesi belirgin, çene hattı zarifçe daralır. Alt yüzü dengeleyen yumuşak allık ve belirgin dudaklar harika durur.',
          blushProfile: const BlushPlacementProfile(
            offsetYFactor: 0.032,
            offsetXOuterFactor: 0.015,
            extraTiltRad: -0.14,
            radiusXScale: 1.04,
            radiusYScale: 0.92,
            techniqueLabel: 'Elmacık altına yatay yumuşak dengeleme',
          ),
          blushTip:
              'AR allık geniş üst yüzü dengelemek için elmacık kemiğinin hafif altına ve yatay konumlandırıldı.',
          browTip:
              'Doğal kalınlıkta, yuvarlak kavisli kaşlar alın genişliğini zarif biçimde dengeler.',
          eyeTip:
              'Aşırı kanatlı koyu far yerine göz merkezinde aydınlık şampanya/pembe altın tonları çok yakışır.',
          lipTip:
              'Zarif çene yapınız sayesinde canlı kırmızı, ahududu veya gül kurusu rujlar odak noktası oluşturur.',
        );

      case FaceShapeType.long:
        return FaceShapeResult(
          shape: shape,
          heightToWidthRatio: heightToWidthRatio,
          foreheadToJawRatio: foreheadToJawRatio,
          cheekToJawRatio: cheekToJawRatio,
          confidencePercent: confidencePercent,
          summary:
              'Yüz uzunluğu genişliğine göre daha belirgindir. Yatay allık ve göz vurgusu yüz oranlarını kusursuz biçimde dengeler.',
          blushProfile: const BlushPlacementProfile(
            offsetYFactor: 0.018,
            offsetXOuterFactor: 0.0,
            extraTiltRad: -0.20,
            radiusXScale: 1.18,
            radiusYScale: 0.86,
            techniqueLabel: 'Yanak boyunca yatay genişletici uygulama',
          ),
          blushTip:
              'AR allık yüz oranını dengelemek için yatay banda ayarlandı; şakağa çok dik çekmeden yatay dağıtın.',
          browTip:
              'Yüksek kavis yerine daha düz ve doğal yatay uzanan kaşlar yüz boyunu optik olarak kısaltır.',
          eyeTip:
              'Göz farını dış köşeye yatay yaymak bakışları genişleterek yüzü dengeler.',
          lipTip:
              'Dolgun saten veya ışıltılı dudak tonları yüzün alt yarısına taze bir denge katar.',
        );
    }
  }
}
