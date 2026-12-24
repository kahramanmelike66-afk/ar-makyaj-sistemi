import 'dart:math' as math;
import 'dart:ui';
import 'package:google_mlkit_face_mesh_detection/google_mlkit_face_mesh_detection.dart';
import '../models/face_expression.dart';
import '../models/face_makeup_geometry.dart';

/// Google ML Kit 3D Face Mesh Detection (468 3D nokta + üçgen topolojisi)
/// kullanarak yüksek hassasiyetli yüz geometrisi, 3D baş açısı ve canlı mimik
/// tespiti yapan servis.
class FaceMeshService {
  final FaceMeshDetector _detector;
  bool _isClosed = false;

  FaceMeshService({FaceMeshDetector? detector})
      : _detector = detector ??
            FaceMeshDetector(option: FaceMeshDetectorOptions.faceMesh);

  /// Verilen görüntüdeki en büyük 3D yüz ağını (468 nokta) tespit eder ve
  /// [FaceMakeupGeometry] olarak döndürür.
  Future<FaceMakeupGeometry?> detectPrimaryMesh({
    required InputImage inputImage,
    required Size uprightImageSize,
    required bool isMirrored,
    double coordinateScale = 1.0,
    bool includeTriangles = true,
  }) async {
    if (_isClosed) return null;

    final meshes = await _detector.processImage(inputImage);
    if (meshes.isEmpty) return null;

    meshes.sort((a, b) {
      final areaA = a.boundingBox.width * a.boundingBox.height;
      final areaB = b.boundingBox.width * b.boundingBox.height;
      return areaB.compareTo(areaA);
    });

    return extractGeometryFromMesh(
      mesh: meshes.first,
      uprightImageSize: uprightImageSize,
      isMirrored: isMirrored,
      coordinateScale: coordinateScale,
      includeTriangles: includeTriangles,
    );
  }

  /// ML Kit [FaceMesh] (468 3D nokta + kontur + üçgenler) nesnesini
  /// [FaceMakeupGeometry] + [FacialExpressionResult] paketine dönüştürür.
  static FaceMakeupGeometry extractGeometryFromMesh({
    required FaceMesh mesh,
    required Size uprightImageSize,
    required bool isMirrored,
    double coordinateScale = 1.0,
    bool includeTriangles = true,
  }) {
    final s = coordinateScale;
    final box = s == 1.0
        ? mesh.boundingBox
        : Rect.fromLTRB(
            mesh.boundingBox.left * s,
            mesh.boundingBox.top * s,
            mesh.boundingBox.right * s,
            mesh.boundingBox.bottom * s,
          );

    final pointByIndex = <int, FaceMeshPoint>{};
    for (final p in mesh.points) {
      pointByIndex[p.index] = p;
    }

    // 468 noktayı indeks sırasına göre 2D + Z derinlik dizilerine yerleştir
    final sortedPoints = List<FaceMeshPoint>.from(mesh.points)
      ..sort((a, b) => a.index.compareTo(b.index));

    final meshPoints2D = sortedPoints
        .map((p) => Offset(p.x * s, p.y * s))
        .toList(growable: false);
    final meshDepthZ = sortedPoints.map((p) => p.z * s).toList(growable: false);

    // Üçgen topolojisini yalnızca 3D wireframe açıkken oluştur
    final triangleIndices = <int>[];
    if (includeTriangles && sortedPoints.length >= 468) {
      for (final tri in mesh.triangles) {
        if (tri.points.length == 3) {
          final i0 = tri.points[0].index;
          final i1 = tri.points[1].index;
          final i2 = tri.points[2].index;
          if (i0 < sortedPoints.length &&
              i1 < sortedPoints.length &&
              i2 < sortedPoints.length) {
            triangleIndices
              ..add(i0)
              ..add(i1)
              ..add(i2);
          }
        }
      }
    }

    List<Offset> contour(FaceMeshContourType type) {
      final pts = mesh.contours[type];
      if (pts == null || pts.isEmpty) return const [];
      return pts.map((p) => Offset(p.x * s, p.y * s)).toList(growable: false);
    }

    Offset? averageIndices(List<int> indices) {
      double sx = 0;
      double sy = 0;
      int count = 0;
      for (final idx in indices) {
        final pt = pointByIndex[idx];
        if (pt != null) {
          sx += pt.x * s;
          sy += pt.y * s;
          count++;
        }
      }
      if (count == 0) return null;
      return Offset(sx / count, sy / count);
    }

    // Kanonik 468-nokta elmacık kemiği merkezleri (3D yüz topolojisine göre)
    final leftCheek = averageIndices(const [50, 101, 118, 123, 205]) ??
        Offset(
          box.left + box.width * 0.27,
          box.top + box.height * 0.57,
        );
    final rightCheek = averageIndices(const [280, 330, 347, 352, 425]) ??
        Offset(
          box.left + box.width * 0.73,
          box.top + box.height * 0.57,
        );

    // 468 3D noktadan baş açıları (yaw, pitch, roll) + canlı mimik analizi
    final poseAndExpression = analyze3DPoseAndExpression(
      pointByIndex: pointByIndex,
      boundingBox: mesh.boundingBox,
    );

    return FaceMakeupGeometry(
      imageSize: uprightImageSize,
      boundingBox: box,
      upperLipTop: contour(FaceMeshContourType.upperLipTop),
      upperLipBottom: contour(FaceMeshContourType.upperLipBottom),
      lowerLipTop: contour(FaceMeshContourType.lowerLipTop),
      lowerLipBottom: contour(FaceMeshContourType.lowerLipBottom),
      leftEye: contour(FaceMeshContourType.leftEye),
      rightEye: contour(FaceMeshContourType.rightEye),
      leftEyebrowTop: contour(FaceMeshContourType.leftEyebrowTop),
      leftEyebrowBottom: contour(FaceMeshContourType.leftEyebrowBottom),
      rightEyebrowTop: contour(FaceMeshContourType.rightEyebrowTop),
      rightEyebrowBottom: contour(FaceMeshContourType.rightEyebrowBottom),
      leftCheekCenter: leftCheek,
      rightCheekCenter: rightCheek,
      faceOval: contour(FaceMeshContourType.faceOval),
      isMirrored: isMirrored,
      headYawDeg: poseAndExpression.headYawDeg,
      headRollDeg: poseAndExpression.headRollDeg,
      headPitchDeg: poseAndExpression.headPitchDeg,
      leftEyeOpenProb: poseAndExpression.leftEyeOpenScore,
      rightEyeOpenProb: poseAndExpression.rightEyeOpenScore,
      meshPoints2D: meshPoints2D,
      meshDepthZ: meshDepthZ,
      meshTriangleIndices: triangleIndices,
      expression: poseAndExpression,
    );
  }

  /// 468 noktalı 3D yüz ağından (x, y, z) 3D baş açıları ve gerçek zamanlı
  /// mimik skorlarını hesaplar (birim test edilebilir saf geometri motoru).
  static FacialExpressionResult analyze3DPoseAndExpression({
    required Map<int, FaceMeshPoint> pointByIndex,
    required Rect boundingBox,
  }) {
    FaceMeshPoint? pt(int index) => pointByIndex[index];

    double dist2D(FaceMeshPoint a, FaceMeshPoint b) {
      final dx = a.x - b.x;
      final dy = a.y - b.y;
      return math.sqrt(dx * dx + dy * dy);
    }

    // Referans ölçek: iki dış göz köşesi arası mesafe (kamera uzaklığından bağımsız!)
    final leftEyeOuter = pt(33);
    final rightEyeOuter = pt(263);

    final interOcular = (leftEyeOuter != null && rightEyeOuter != null)
        ? dist2D(leftEyeOuter, rightEyeOuter).clamp(16.0, 4000.0)
        : (boundingBox.width * 0.58).clamp(16.0, 4000.0);

    // 1) 3D Baş Açıları (Roll, Yaw, Pitch)
    double rollDeg = 0.0;
    if (leftEyeOuter != null && rightEyeOuter != null) {
      rollDeg = (math.atan2(
                rightEyeOuter.y - leftEyeOuter.y,
                rightEyeOuter.x - leftEyeOuter.x,
              ) *
              180.0 /
              math.pi)
          .clamp(-45.0, 45.0);
    }

    double yawDeg = 0.0;
    final leftEdge = pt(234);
    final rightEdge = pt(454);
    final noseTip = pt(1);
    if (leftEdge != null && rightEdge != null) {
      final dx = (rightEdge.x - leftEdge.x).abs().clamp(10.0, 4000.0);
      final dz = rightEdge.z - leftEdge.z;
      final zYaw = math.atan2(dz, dx) * 180.0 / math.pi;
      if (noseTip != null) {
        final midX = (leftEdge.x + rightEdge.x) / 2.0;
        final asymYaw = ((noseTip.x - midX) / dx) * 90.0;
        yawDeg = (zYaw * 0.55 + asymYaw * 0.45).clamp(-50.0, 50.0);
      } else {
        yawDeg = zYaw.clamp(-50.0, 50.0);
      }
    }

    double pitchDeg = 0.0;
    final forehead = pt(10);
    final chin = pt(152);
    if (forehead != null && chin != null) {
      final dy = (chin.y - forehead.y).abs().clamp(10.0, 4000.0);
      final dz = chin.z - forehead.z;
      pitchDeg = (math.atan2(dz, dy) * 180.0 / math.pi).clamp(-40.0, 40.0);
    }

    // 2) Göz Açıklık Oranı (Eye Aspect Ratio - EAR) -> 0.0 kapalı .. 1.0 açık
    double computeEyeOpen(
      int outerIdx,
      int innerIdx,
      int top1Idx,
      int bot1Idx,
      int top2Idx,
      int bot2Idx,
    ) {
      final o = pt(outerIdx);
      final i = pt(innerIdx);
      final t1 = pt(top1Idx);
      final b1 = pt(bot1Idx);
      final t2 = pt(top2Idx);
      final b2 = pt(bot2Idx);
      if (o == null || i == null || t1 == null || b1 == null) return 1.0;

      final eyeW = dist2D(o, i).clamp(6.0, 1000.0);
      final v1 = dist2D(t1, b1);
      final v2 = (t2 != null && b2 != null) ? dist2D(t2, b2) : v1;
      final ear = ((v1 + v2) * 0.5) / eyeW;
      // EAR <= 0.11 kapalı, >= 0.27 tamamen açık
      return ((ear - 0.11) / (0.27 - 0.11)).clamp(0.0, 1.0);
    }

    final leftEyeOpen = computeEyeOpen(33, 133, 159, 145, 160, 144);
    final rightEyeOpen = computeEyeOpen(263, 362, 386, 374, 387, 373);

    // 3) Ağız Açıklığı (Mouth Open)
    double mouthOpenScore = 0.0;
    final upperInner = pt(13);
    final lowerInner = pt(14);
    if (upperInner != null && lowerInner != null) {
      final openRatio = dist2D(upperInner, lowerInner) / interOcular;
      mouthOpenScore = ((openRatio - 0.05) / 0.22).clamp(0.0, 1.0);
    }

    // 4) Gülümseme (Smile: ağız genişlemesi + dudak köşelerinin yukarı kalkması)
    double smileScore = 0.0;
    double lipPuckerScore = 0.0;
    final mouthLeft = pt(61);
    final mouthRight = pt(291);
    if (mouthLeft != null &&
        mouthRight != null &&
        upperInner != null &&
        lowerInner != null) {
      final mouthW = dist2D(mouthLeft, mouthRight);
      final widthRatio = mouthW / interOcular;
      final cornersMidY = (mouthLeft.y + mouthRight.y) * 0.5;
      final lipCenterY = (upperInner.y + lowerInner.y) * 0.5;
      // Gülümserken köşeler (y değeri) dudak merkezinden daha yukarıda olur
      final cornerLiftRatio = (lipCenterY - cornersMidY) / interOcular;

      final widthPart = ((widthRatio - 0.56) / 0.20).clamp(0.0, 1.0);
      final liftPart = ((cornerLiftRatio - 0.015) / 0.075).clamp(0.0, 1.0);
      smileScore = (widthPart * 0.50 + liftPart * 0.50).clamp(0.0, 1.0);

      // Dudak büzme (Pucker): ağız belirgin daralır ve Z olarak öne çıkar
      final narrowPart = ((0.50 - widthRatio) / 0.16).clamp(0.0, 1.0);
      final cornersMidZ = (mouthLeft.z + mouthRight.z) * 0.5;
      final zProtrusion = ((cornersMidZ - upperInner.z) / interOcular)
          .clamp(0.0, 0.4);
      final zPart = (zProtrusion / 0.14).clamp(0.0, 1.0);
      lipPuckerScore = (narrowPart * 0.72 + zPart * 0.28).clamp(0.0, 1.0);
    }

    // 5) Kaş Kaldırma (Brow Raise / Şaşkınlık)
    double browRaiseScore = 0.0;
    final leftBrow = pt(105);
    final rightBrow = pt(334);
    final leftTopEye = pt(159);
    final rightTopEye = pt(386);
    if (leftBrow != null &&
        rightBrow != null &&
        leftTopEye != null &&
        rightTopEye != null) {
      final leftGap = (leftTopEye.y - leftBrow.y).abs() / interOcular;
      final rightGap = (rightTopEye.y - rightBrow.y).abs() / interOcular;
      final avgGap = (leftGap + rightGap) * 0.5;
      browRaiseScore = ((avgGap - 0.23) / 0.13).clamp(0.0, 1.0);
    }

    // 6) Baskın Mimik Sınıflandırması
    final FacialExpressionType primary;
    if (leftEyeOpen < 0.25 && rightEyeOpen < 0.25) {
      primary = FacialExpressionType.blinking;
    } else if ((leftEyeOpen < 0.28 && rightEyeOpen > 0.65) ||
        (rightEyeOpen < 0.28 && leftEyeOpen > 0.65)) {
      primary = FacialExpressionType.winking;
    } else if (mouthOpenScore >= 0.48) {
      primary = FacialExpressionType.mouthOpen;
    } else if (smileScore >= 0.52) {
      primary = FacialExpressionType.smiling;
    } else if (lipPuckerScore >= 0.56 && mouthOpenScore < 0.35) {
      primary = FacialExpressionType.lipPucker;
    } else if (browRaiseScore >= 0.56) {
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
      meshPointCount: pointByIndex.length,
      headYawDeg: yawDeg,
      headPitchDeg: pitchDeg,
      headRollDeg: rollDeg,
    );
  }

  Future<void> dispose() async {
    if (_isClosed) return;
    _isClosed = true;
    await _detector.close();
  }
}
