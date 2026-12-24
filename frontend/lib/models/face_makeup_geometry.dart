import 'dart:ui';
import 'face_expression.dart';

/// ML Kit yüz konturlarından çıkarılan ve makyaj çizimi için kullanılan
/// platform-bağımsız yüz geometrisi.
///
/// Tüm koordinatlar dikleştirilmiş (rotation uygulanmış) görüntü uzayındadır;
/// boyut [imageSize] ile verilir.
class FaceMakeupGeometry {
  final Size imageSize;
  final Rect boundingBox;

  final List<Offset> upperLipTop;
  final List<Offset> upperLipBottom;
  final List<Offset> lowerLipTop;
  final List<Offset> lowerLipBottom;

  final List<Offset> leftEye;
  final List<Offset> rightEye;
  final List<Offset> leftEyebrowTop;
  final List<Offset> leftEyebrowBottom;
  final List<Offset> rightEyebrowTop;
  final List<Offset> rightEyebrowBottom;

  final Offset? leftCheekCenter;
  final Offset? rightCheekCenter;
  final List<Offset> faceOval;

  /// Ön kamera görüntüsünün yatay aynalanıp aynalanmayacağı.
  final bool isMirrored;

  /// 3D baş açıları (derece cinsinden):
  /// - [headYawDeg]: başın sağa/sola dönüş açısı (`headEulerAngleY`)
  /// - [headRollDeg]: başın yana eğilme açısı (`headEulerAngleZ`)
  /// - [headPitchDeg]: başın yukarı/aşağı eğilme açısı (`headEulerAngleX`)
  final double headYawDeg;
  final double headRollDeg;
  final double headPitchDeg;

  /// Göz açıklık olasılıkları (0.0 = tamamen kapalı, 1.0 = tamamen açık).
  final double leftEyeOpenProb;
  final double rightEyeOpenProb;

  /// 468 noktalı 3D Face Mesh verisi (isteğe bağlı: FaceMeshDetector aktifken dolar).
  final List<Offset> meshPoints2D;
  final List<double> meshDepthZ;
  final List<int> meshTriangleIndices;

  /// 468 nokta 3D geometriden çıkarılan canlı mimik analiz sonucu.
  final FacialExpressionResult? expression;

  const FaceMakeupGeometry({
    required this.imageSize,
    required this.boundingBox,
    this.upperLipTop = const [],
    this.upperLipBottom = const [],
    this.lowerLipTop = const [],
    this.lowerLipBottom = const [],
    this.leftEye = const [],
    this.rightEye = const [],
    this.leftEyebrowTop = const [],
    this.leftEyebrowBottom = const [],
    this.rightEyebrowTop = const [],
    this.rightEyebrowBottom = const [],
    this.leftCheekCenter,
    this.rightCheekCenter,
    this.faceOval = const [],
    this.isMirrored = true,
    this.headYawDeg = 0.0,
    this.headRollDeg = 0.0,
    this.headPitchDeg = 0.0,
    this.leftEyeOpenProb = 1.0,
    this.rightEyeOpenProb = 1.0,
    this.meshPoints2D = const [],
    this.meshDepthZ = const [],
    this.meshTriangleIndices = const [],
    this.expression,
  });

  bool get has3DMesh => meshPoints2D.length >= 400;

  bool get hasLipContours =>
      upperLipTop.length >= 3 &&
      upperLipBottom.length >= 3 &&
      lowerLipTop.length >= 3 &&
      lowerLipBottom.length >= 3;

  bool get hasLeftEyeMakeupArea =>
      leftEye.length >= 4 && leftEyebrowBottom.length >= 3;

  bool get hasRightEyeMakeupArea =>
      rightEye.length >= 4 && rightEyebrowBottom.length >= 3;

  bool get hasLeftEyebrow =>
      leftEyebrowTop.length >= 3 && leftEyebrowBottom.length >= 3;

  bool get hasRightEyebrow =>
      rightEyebrowTop.length >= 3 && rightEyebrowBottom.length >= 3;

  bool get hasFaceOval => faceOval.length >= 8;

  /// Görüntü uzayındaki bir noktayı [CameraPreview] içine 1:1 yerleştirilmiş
  /// tuval koordinatlarına dönüştürür.
  Offset mapPointToCanvas(Offset point, Size canvasSize) {
    if (imageSize.width <= 0 ||
        imageSize.height <= 0 ||
        canvasSize.width <= 0 ||
        canvasSize.height <= 0) {
      return Offset.zero;
    }

    final mappedX = (point.dx / imageSize.width) * canvasSize.width;
    final mappedY = (point.dy / imageSize.height) * canvasSize.height;

    if (isMirrored) {
      return Offset(canvasSize.width - mappedX, mappedY);
    }
    return Offset(mappedX, mappedY);
  }

  /// Bir liste noktayı tuval koordinatlarına dönüştürür.
  List<Offset> mapPointsToCanvas(List<Offset> points, Size canvasSize) {
    return points.map((p) => mapPointToCanvas(p, canvasSize)).toList();
  }

  /// Yüz genişliğini tuval ölçeğinde döndürür (allık ve blur yarıçapları için).
  double mappedFaceWidth(Size canvasSize) {
    if (imageSize.width <= 0 || canvasSize.width <= 0) return 0;
    return (boundingBox.width / imageSize.width) * canvasSize.width;
  }
}
