import 'dart:math' as math;
import 'dart:ui';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../models/face_expression.dart';
import '../models/face_makeup_geometry.dart';

/// Google ML Kit Face Detection kullanarak yüz konturlarını en düşük gecikmeyle
/// (~15-35ms) çıkaran ve konturlardan anlık mimik/göz açıklığı hesaplayan servis.
class FaceDetectionService {
  final FaceDetector _detector;
  bool _isClosed = false;

  FaceDetectionService({FaceDetector? detector})
      : _detector = detector ??
            FaceDetector(
              options: FaceDetectorOptions(
                enableContours: true,
                // Landmark ve ek ML sınıflandırma ağları konturlardan saf matematikle
                // 0.02ms'de hesaplandığı için kapatılarak kare süresi %50+ kısaltılır.
                enableLandmarks: false,
                enableClassification: false,
                enableTracking: true,
                minFaceSize: 0.14,
                performanceMode: FaceDetectorMode.fast,
              ),
            );

  /// Verilen görüntüdeki en belirgin (en büyük) yüzü algılar ve
  /// [FaceMakeupGeometry] olarak döndürür.
  Future<FaceMakeupGeometry?> detectPrimaryFace({
    required InputImage inputImage,
    required Size uprightImageSize,
    required bool isMirrored,
    double coordinateScale = 1.0,
  }) async {
    if (_isClosed) return null;

    final faces = await _detector.processImage(inputImage);
    if (faces.isEmpty) return null;

    faces.sort((a, b) {
      final areaA = a.boundingBox.width * a.boundingBox.height;
      final areaB = b.boundingBox.width * b.boundingBox.height;
      return areaB.compareTo(areaA);
    });

    return extractGeometry(
      face: faces.first,
      uprightImageSize: uprightImageSize,
      isMirrored: isMirrored,
      coordinateScale: coordinateScale,
    );
  }

  /// ML Kit [Face] nesnesini çizime hazır [FaceMakeupGeometry] modeline çevirir.
  static FaceMakeupGeometry extractGeometry({
    required Face face,
    required Size uprightImageSize,
    required bool isMirrored,
    double coordinateScale = 1.0,
  }) {
    final s = coordinateScale;
    final box = s == 1.0
        ? face.boundingBox
        : Rect.fromLTRB(
            face.boundingBox.left * s,
            face.boundingBox.top * s,
            face.boundingBox.right * s,
            face.boundingBox.bottom * s,
          );

    List<Offset> contour(FaceContourType type) {
      final points = face.contours[type]?.points;
      if (points == null || points.isEmpty) return const [];
      return points
          .map((math.Point<int> p) => Offset(p.x * s, p.y * s))
          .toList(growable: false);
    }

    Offset? averageOffset(List<Offset> points) {
      if (points.isEmpty) return null;
      double sx = 0;
      double sy = 0;
      for (final p in points) {
        sx += p.dx;
        sy += p.dy;
      }
      return Offset(sx / points.length, sy / points.length);
    }

    var upperLipTop = contour(FaceContourType.upperLipTop);
    var upperLipBottom = contour(FaceContourType.upperLipBottom);
    var lowerLipTop = contour(FaceContourType.lowerLipTop);
    var lowerLipBottom = contour(FaceContourType.lowerLipBottom);

    // Eğer ağız kapalıyken iç dudak konturları eksik gelirse dış konturlardan üret.
    if (upperLipTop.length >= 3 && upperLipBottom.length < 3) {
      final midY = lowerLipBottom.isNotEmpty
          ? (averageOffset(upperLipTop)!.dy + averageOffset(lowerLipBottom)!.dy) / 2
          : averageOffset(upperLipTop)!.dy + box.height * 0.03;
      upperLipBottom = upperLipTop
          .map((p) => Offset(p.dx, (p.dy + midY) / 2))
          .toList(growable: false);
    }
    if (lowerLipBottom.length >= 3 && lowerLipTop.length < 3) {
      final midY = upperLipTop.isNotEmpty
          ? (averageOffset(upperLipTop)!.dy + averageOffset(lowerLipBottom)!.dy) / 2
          : averageOffset(lowerLipBottom)!.dy - box.height * 0.03;
      lowerLipTop = lowerLipBottom
          .map((p) => Offset(p.dx, (p.dy + midY) / 2))
          .toList(growable: false);
    }

    final leftEye = contour(FaceContourType.leftEye);
    final rightEye = contour(FaceContourType.rightEye);
    final leftEyebrowTop = contour(FaceContourType.leftEyebrowTop);
    final leftEyebrowBottom = contour(FaceContourType.leftEyebrowBottom);
    final rightEyebrowTop = contour(FaceContourType.rightEyebrowTop);
    final rightEyebrowBottom = contour(FaceContourType.rightEyebrowBottom);
    final leftCheekContour = contour(FaceContourType.leftCheek);
    final rightCheekContour = contour(FaceContourType.rightCheek);

    final leftCheek = averageOffset(leftCheekContour) ??
        Offset(
          box.left + box.width * 0.27,
          box.top + box.height * 0.57,
        );

    final rightCheek = averageOffset(rightCheekContour) ??
        Offset(
          box.left + box.width * 0.73,
          box.top + box.height * 0.57,
        );

    // headEulerAngleY null gelirse göz ve burun köprüsü konturlarından 3D yaw tahmin et.
    double yawDeg = face.headEulerAngleY ?? 0.0;
    if (face.headEulerAngleY == null) {
      final leftEyeCenter = averageOffset(leftEye);
      final rightEyeCenter = averageOffset(rightEye);
      final noseBottom = averageOffset(contour(FaceContourType.noseBottom));
      if (leftEyeCenter != null && rightEyeCenter != null && noseBottom != null) {
        final eyeMidX = (leftEyeCenter.dx + rightEyeCenter.dx) / 2.0;
        final eyeSpan =
            (rightEyeCenter.dx - leftEyeCenter.dx).abs().clamp(10.0, 2000.0);
        yawDeg = (((noseBottom.dx - eyeMidX) / eyeSpan) * 75.0).clamp(-45.0, 45.0);
      }
    }

    final rollDeg = face.headEulerAngleZ ?? 0.0;
    final pitchDeg = face.headEulerAngleX ?? 0.0;

    // Konturlardan 0.02ms içinde göz açıklığı + canlı mimik hesapla
    final expression = analyzeContourExpression(
      boundingBox: box,
      leftEye: leftEye,
      rightEye: rightEye,
      leftEyebrowTop: leftEyebrowTop,
      rightEyebrowTop: rightEyebrowTop,
      upperLipTop: upperLipTop,
      upperLipBottom: upperLipBottom,
      lowerLipTop: lowerLipTop,
      lowerLipBottom: lowerLipBottom,
      headYawDeg: yawDeg,
      headPitchDeg: pitchDeg,
      headRollDeg: rollDeg,
      fallbackLeftEyeOpen: face.leftEyeOpenProbability,
      fallbackRightEyeOpen: face.rightEyeOpenProbability,
    );

    return FaceMakeupGeometry(
      imageSize: uprightImageSize,
      boundingBox: box,
      upperLipTop: upperLipTop,
      upperLipBottom: upperLipBottom,
      lowerLipTop: lowerLipTop,
      lowerLipBottom: lowerLipBottom,
      leftEye: leftEye,
      rightEye: rightEye,
      leftEyebrowTop: leftEyebrowTop,
      leftEyebrowBottom: leftEyebrowBottom,
      rightEyebrowTop: rightEyebrowTop,
      rightEyebrowBottom: rightEyebrowBottom,
      leftCheekCenter: leftCheek,
      rightCheekCenter: rightCheek,
      faceOval: contour(FaceContourType.face),
      isMirrored: isMirrored,
      headYawDeg: yawDeg,
      headRollDeg: rollDeg,
      headPitchDeg: pitchDeg,
      leftEyeOpenProb: expression.leftEyeOpenScore,
      rightEyeOpenProb: expression.rightEyeOpenScore,
      expression: expression,
    );
  }

  /// Yüz konturlarından ek ML modeli çalıştırmadan (~0.02ms) göz açıklığı
  /// (EAR) ve canlı mimik skorlarını hesaplar.
  static FacialExpressionResult analyzeContourExpression({
    required Rect boundingBox,
    required List<Offset> leftEye,
    required List<Offset> rightEye,
    required List<Offset> leftEyebrowTop,
    required List<Offset> rightEyebrowTop,
    required List<Offset> upperLipTop,
    required List<Offset> upperLipBottom,
    required List<Offset> lowerLipTop,
    required List<Offset> lowerLipBottom,
    required double headYawDeg,
    required double headPitchDeg,
    required double headRollDeg,
    double? fallbackLeftEyeOpen,
    double? fallbackRightEyeOpen,
  }) {
    double eyeOpenFromContour(List<Offset> eye, double? fallback) {
      if (fallback != null) return fallback.clamp(0.0, 1.0);
      if (eye.length < 6) return 1.0;
      double minX = eye.first.dx, maxX = eye.first.dx;
      double minY = eye.first.dy, maxY = eye.first.dy;
      for (final p in eye) {
        if (p.dx < minX) minX = p.dx;
        if (p.dx > maxX) maxX = p.dx;
        if (p.dy < minY) minY = p.dy;
        if (p.dy > maxY) maxY = p.dy;
      }
      final w = (maxX - minX).clamp(6.0, 1000.0);
      final h = (maxY - minY).clamp(0.0, 1000.0);
      final ear = h / w;
      return ((ear - 0.13) / (0.31 - 0.13)).clamp(0.0, 1.0);
    }

    final leftEyeOpen = eyeOpenFromContour(leftEye, fallbackLeftEyeOpen);
    final rightEyeOpen = eyeOpenFromContour(rightEye, fallbackRightEyeOpen);

    final interOcular = (leftEye.isNotEmpty && rightEye.isNotEmpty)
        ? (rightEye.first.dx - leftEye.first.dx).abs().clamp(24.0, 4000.0)
        : (boundingBox.width * 0.56).clamp(24.0, 4000.0);

    double mouthOpenScore = 0.0;
    if (upperLipBottom.length >= 3 && lowerLipTop.length >= 3) {
      final upperMid = upperLipBottom[upperLipBottom.length ~/ 2];
      final lowerMid = lowerLipTop[lowerLipTop.length ~/ 2];
      final openRatio = (lowerMid.dy - upperMid.dy).abs() / interOcular;
      mouthOpenScore = ((openRatio - 0.05) / 0.22).clamp(0.0, 1.0);
    }

    double smileScore = 0.0;
    double lipPuckerScore = 0.0;
    if (upperLipTop.length >= 3) {
      final leftCorner = upperLipTop.first;
      final rightCorner = upperLipTop.last;
      final mouthW = (rightCorner - leftCorner).distance;
      final widthRatio = mouthW / interOcular;
      final cornersMidY = (leftCorner.dy + rightCorner.dy) * 0.5;
      final centerY = upperLipTop[upperLipTop.length ~/ 2].dy;
      final cornerLiftRatio = (centerY - cornersMidY) / interOcular;

      final widthPart = ((widthRatio - 0.62) / 0.22).clamp(0.0, 1.0);
      final liftPart = ((cornerLiftRatio + 0.01) / 0.08).clamp(0.0, 1.0);
      smileScore = (widthPart * 0.55 + liftPart * 0.45).clamp(0.0, 1.0);
      lipPuckerScore = ((0.52 - widthRatio) / 0.16).clamp(0.0, 1.0);
    }

    double browRaiseScore = 0.0;
    if (leftEyebrowTop.isNotEmpty &&
        rightEyebrowTop.isNotEmpty &&
        leftEye.isNotEmpty &&
        rightEye.isNotEmpty) {
      final lbY = leftEyebrowTop[leftEyebrowTop.length ~/ 2].dy;
      final rbY = rightEyebrowTop[rightEyebrowTop.length ~/ 2].dy;
      final leY = leftEye[leftEye.length ~/ 4].dy;
      final reY = rightEye[rightEye.length ~/ 4].dy;
      final avgGap = (((leY - lbY).abs() + (reY - rbY).abs()) * 0.5) / interOcular;
      browRaiseScore = ((avgGap - 0.24) / 0.14).clamp(0.0, 1.0);
    }

    final FacialExpressionType primary;
    if (leftEyeOpen < 0.25 && rightEyeOpen < 0.25) {
      primary = FacialExpressionType.blinking;
    } else if ((leftEyeOpen < 0.28 && rightEyeOpen > 0.65) ||
        (rightEyeOpen < 0.28 && leftEyeOpen > 0.65)) {
      primary = FacialExpressionType.winking;
    } else if (mouthOpenScore >= 0.48) {
      primary = FacialExpressionType.mouthOpen;
    } else if (smileScore >= 0.56) {
      primary = FacialExpressionType.smiling;
    } else if (lipPuckerScore >= 0.58 && mouthOpenScore < 0.35) {
      primary = FacialExpressionType.lipPucker;
    } else if (browRaiseScore >= 0.58) {
      primary = FacialExpressionType.browRaised;
    } else {
      primary = FacialExpressionType.neutral;
    }

    return FacialExpressionResult(
      primary: primary,
      smileScore: smileScore,
      mouthOpenScore: mouthOpenScore,
      browRaiseScore: browRaiseScore,
      lipPuckerScore: lipPuckerScore,
      leftEyeOpenScore: leftEyeOpen,
      rightEyeOpenScore: rightEyeOpen,
      meshPointCount: 133,
      headYawDeg: headYawDeg,
      headPitchDeg: headPitchDeg,
      headRollDeg: headRollDeg,
    );
  }

  /// Dedektör kaynaklarını serbest bırakır.
  Future<void> dispose() async {
    if (_isClosed) return;
    _isClosed = true;
    await _detector.close();
  }
}
