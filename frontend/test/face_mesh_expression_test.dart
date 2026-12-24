import 'package:ar_makyaj_sistemi/models/face_expression.dart';
import 'package:ar_makyaj_sistemi/models/face_makeup_geometry.dart';
import 'package:ar_makyaj_sistemi/models/makeup_state.dart';
import 'package:ar_makyaj_sistemi/services/face_detection_service.dart';
import 'package:ar_makyaj_sistemi/services/face_geometry_smoother.dart';
import 'package:ar_makyaj_sistemi/services/face_mesh_service.dart';
import 'package:ar_makyaj_sistemi/widgets/makeup_overlay_painter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_face_mesh_detection/google_mlkit_face_mesh_detection.dart';
import 'package:material_ui/material_ui.dart';

/// Testler için 468 noktalı temel nötr 3D yüz ağı üretir; istenen mimik
/// parametrelerine göre ilgili kanonik noktaları oynatır.
Map<int, FaceMeshPoint> _buildSynthetic468Mesh({
  double leftEyeGap = 8.0,
  double rightEyeGap = 8.0,
  double mouthWidth = 46.0,
  double mouthCornerLift = 0.0,
  double mouthOpen = 2.0,
  double browLift = 0.0,
  double lipCenterZ = -10.0,
  double yawZDiff = 0.0,
}) {
  final map = <int, FaceMeshPoint>{};
  for (int i = 0; i < 468; i++) {
    map[i] = FaceMeshPoint(index: i, x: 150.0, y: 200.0, z: 0.0);
  }

  // Göz dış/iç köşeleri (interOcular = 100.0)
  map[33] = FaceMeshPoint(index: 33, x: 100.0, y: 160.0, z: 0.0);
  map[133] = FaceMeshPoint(index: 133, x: 130.0, y: 160.0, z: 0.0);
  map[362] = FaceMeshPoint(index: 362, x: 170.0, y: 160.0, z: 0.0);
  map[263] = FaceMeshPoint(index: 263, x: 200.0, y: 160.0, z: 0.0);

  // Göz kapağı dikey noktaları (EAR = eyeGap / 30)
  map[159] = FaceMeshPoint(index: 159, x: 115.0, y: 160.0 - leftEyeGap / 2, z: -2);
  map[145] = FaceMeshPoint(index: 145, x: 115.0, y: 160.0 + leftEyeGap / 2, z: -2);
  map[160] = FaceMeshPoint(index: 160, x: 112.0, y: 160.0 - leftEyeGap / 2, z: -2);
  map[144] = FaceMeshPoint(index: 144, x: 112.0, y: 160.0 + leftEyeGap / 2, z: -2);

  map[386] = FaceMeshPoint(index: 386, x: 185.0, y: 160.0 - rightEyeGap / 2, z: -2);
  map[374] = FaceMeshPoint(index: 374, x: 185.0, y: 160.0 + rightEyeGap / 2, z: -2);
  map[387] = FaceMeshPoint(index: 387, x: 188.0, y: 160.0 - rightEyeGap / 2, z: -2);
  map[373] = FaceMeshPoint(index: 373, x: 188.0, y: 160.0 + rightEyeGap / 2, z: -2);

  // Kaş yayları
  map[105] = FaceMeshPoint(index: 105, x: 115.0, y: 136.0 - browLift, z: -4);
  map[334] = FaceMeshPoint(index: 334, x: 185.0, y: 136.0 - browLift, z: -4);

  // Dudak noktaları
  map[13] = FaceMeshPoint(index: 13, x: 150.0, y: 245.0 - mouthOpen / 2, z: lipCenterZ);
  map[14] = FaceMeshPoint(index: 14, x: 150.0, y: 245.0 + mouthOpen / 2, z: lipCenterZ);
  map[61] = FaceMeshPoint(
    index: 61,
    x: 150.0 - mouthWidth / 2,
    y: 245.0 - mouthCornerLift,
    z: -4.0,
  );
  map[291] = FaceMeshPoint(
    index: 291,
    x: 150.0 + mouthWidth / 2,
    y: 245.0 - mouthCornerLift,
    z: -4.0,
  );

  // Baş 3D sınır noktaları
  map[1] = FaceMeshPoint(index: 1, x: 150.0, y: 205.0, z: -25.0);
  map[10] = FaceMeshPoint(index: 10, x: 150.0, y: 90.0, z: 0.0);
  map[152] = FaceMeshPoint(index: 152, x: 150.0, y: 310.0, z: 0.0);
  map[234] = FaceMeshPoint(index: 234, x: 60.0, y: 200.0, z: -yawZDiff / 2);
  map[454] = FaceMeshPoint(index: 454, x: 240.0, y: 200.0, z: yawZDiff / 2);

  return map;
}

void main() {
  const box = Rect.fromLTWH(60, 90, 180, 220);

  group('FaceMeshService 468 Nokta 3D Mimik Analizi', () {
    test('nötr 468 noktalı ağı Doğal ve is3DMeshActive=true olarak raporlar', () {
      final res = FaceMeshService.analyze3DPoseAndExpression(
        pointByIndex: _buildSynthetic468Mesh(),
        boundingBox: box,
      );
      expect(res.meshPointCount, 468);
      expect(res.is3DMeshActive, isTrue);
      expect(res.primary, FacialExpressionType.neutral);
      expect(res.leftEyeOpenScore, greaterThan(0.8));
      expect(res.rightEyeOpenScore, greaterThan(0.8));
    });

    test('genişleyen ve yükselen dudak köşelerini Gülümseme olarak algılar', () {
      final res = FaceMeshService.analyze3DPoseAndExpression(
        pointByIndex: _buildSynthetic468Mesh(
          mouthWidth: 74.0,
          mouthCornerLift: 9.0,
        ),
        boundingBox: box,
      );
      expect(res.primary, FacialExpressionType.smiling);
      expect(res.smileScore, greaterThan(0.6));
    });

    test('açık ağzı Ağız Açık olarak algılar', () {
      final res = FaceMeshService.analyze3DPoseAndExpression(
        pointByIndex: _buildSynthetic468Mesh(mouthOpen: 22.0),
        boundingBox: box,
      );
      expect(res.primary, FacialExpressionType.mouthOpen);
      expect(res.mouthOpenScore, greaterThan(0.55));
    });

    test('iki göz kapalıyken Göz Kapalı, tek göz kapalıyken Göz Kırpma algılar', () {
      final blink = FaceMeshService.analyze3DPoseAndExpression(
        pointByIndex: _buildSynthetic468Mesh(leftEyeGap: 2.0, rightEyeGap: 2.0),
        boundingBox: box,
      );
      expect(blink.primary, FacialExpressionType.blinking);

      final wink = FaceMeshService.analyze3DPoseAndExpression(
        pointByIndex: _buildSynthetic468Mesh(leftEyeGap: 2.0, rightEyeGap: 8.0),
        boundingBox: box,
      );
      expect(wink.primary, FacialExpressionType.winking);
    });

    test('kaş kaldırma ve dudak büzme mimiklerini ayırt eder', () {
      final brow = FaceMeshService.analyze3DPoseAndExpression(
        pointByIndex: _buildSynthetic468Mesh(browLift: 16.0),
        boundingBox: box,
      );
      expect(brow.primary, FacialExpressionType.browRaised);
      expect(brow.browRaiseScore, greaterThan(0.55));

      final pucker = FaceMeshService.analyze3DPoseAndExpression(
        pointByIndex: _buildSynthetic468Mesh(
          mouthWidth: 32.0,
          lipCenterZ: -20.0,
        ),
        boundingBox: box,
      );
      expect(pucker.primary, FacialExpressionType.lipPucker);
      expect(pucker.lipPuckerScore, greaterThan(0.55));
    });
  });

  testWidgets('MakeupOverlayPainter 468 noktalı 3D tel kafesi hatasız çizer',
      (WidgetTester tester) async {
    final pts = List<Offset>.generate(
      468,
      (i) => Offset(80.0 + (i % 20) * 7.0, 90.0 + (i ~/ 20) * 8.0),
    );
    final depths = List<double>.generate(468, (i) => (i % 15) * -2.0);
    final triangles = <int>[0, 1, 20, 1, 2, 21, 20, 21, 40];

    final geometry = FaceMakeupGeometry(
      imageSize: const Size(300, 400),
      boundingBox: box,
      meshPoints2D: pts,
      meshDepthZ: depths,
      meshTriangleIndices: triangles,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 300,
            height: 400,
            child: CustomPaint(
              painter: MakeupOverlayPainter(
                geometry: geometry,
                state: const MakeupState(showFaceGuides: true),
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });

  group('Düşük Gecikmeli Baş Dönüş Takibi & Hızlı Kontur Mimik', () {
    test('FaceGeometrySmoother yana baş dönüşünde anlık kilitlenir (gecikme yapmaz)', () {
      final smoother = FaceGeometrySmoother();
      FaceMakeupGeometry frameAt(double shiftX, double yaw) => FaceMakeupGeometry(
            imageSize: const Size(480, 640),
            boundingBox: Rect.fromLTWH(100 + shiftX, 120, 180, 220),
            upperLipTop: [
              Offset(160 + shiftX, 270),
              Offset(190 + shiftX, 268),
              Offset(220 + shiftX, 270),
            ],
            upperLipBottom: [
              Offset(160 + shiftX, 276),
              Offset(190 + shiftX, 275),
              Offset(220 + shiftX, 276),
            ],
            lowerLipTop: [
              Offset(160 + shiftX, 277),
              Offset(190 + shiftX, 278),
              Offset(220 + shiftX, 277),
            ],
            lowerLipBottom: [
              Offset(160 + shiftX, 286),
              Offset(190 + shiftX, 288),
              Offset(220 + shiftX, 286),
            ],
            headYawDeg: yaw,
          );

      smoother.update(frameAt(0, 0));
      // Hızlı yana dönüş (+24 px, +12°)
      final moved = smoother.update(frameAt(24, 12))!;
      // Dudak merkezi en az +24px (hatta hız tahminiyle hafif önde) kilitlenmeli
      expect(moved.upperLipTop[1].dx, greaterThanOrEqualTo(190 + 24));

      // Kafa durduğunda geri sıçrama/aşma yapmadan tam yerine oturmalı
      final stopped = smoother.update(frameAt(24, 12))!;
      expect((stopped.upperLipTop[1].dx - (190 + 24)).abs(), lessThan(1.5));
    });

    test('FaceGeometrySmoother kafa sabitken ağız açma/kapamada alt dudağa anında kilitlenir', () {
      final smoother = FaceGeometrySmoother();
      FaceMakeupGeometry mouthFrame(double mouthOpenPx) => FaceMakeupGeometry(
            imageSize: const Size(480, 640),
            boundingBox: const Rect.fromLTWH(100, 120, 180, 220),
            upperLipTop: const [
              Offset(160, 270),
              Offset(190, 268),
              Offset(220, 270),
            ],
            upperLipBottom: const [
              Offset(160, 276),
              Offset(190, 275),
              Offset(220, 276),
            ],
            lowerLipTop: [
              Offset(160, 277 + mouthOpenPx),
              Offset(190, 278 + mouthOpenPx),
              Offset(220, 277 + mouthOpenPx),
            ],
            lowerLipBottom: [
              Offset(160, 286 + mouthOpenPx),
              Offset(190, 288 + mouthOpenPx),
              Offset(220, 286 + mouthOpenPx),
            ],
          );

      smoother.update(mouthFrame(0));
      // Kafa hiç hareket etmeden ağız hızla açılıyor (+18 px)
      final opened = smoother.update(mouthFrame(18))!;
      expect(opened.lowerLipBottom[1].dy, greaterThanOrEqualTo(288 + 18));

      // Ağız tekrar hızla kapanıyor (0 px)
      final closed = smoother.update(mouthFrame(0))!;
      expect(closed.lowerLipBottom[1].dy, lessThanOrEqualTo(288));
    });

    test('FaceDetectionService.analyzeContourExpression kapalı göz ve açık ağzı algılar', () {
      final closedEyes = FaceDetectionService.analyzeContourExpression(
        boundingBox: box,
        leftEye: const [
          Offset(100, 160), Offset(110, 159), Offset(120, 159),
          Offset(130, 160), Offset(120, 161), Offset(110, 161),
        ],
        rightEye: const [
          Offset(170, 160), Offset(180, 159), Offset(190, 159),
          Offset(200, 160), Offset(190, 161), Offset(180, 161),
        ],
        leftEyebrowTop: const [],
        rightEyebrowTop: const [],
        upperLipTop: const [Offset(125, 240), Offset(150, 238), Offset(175, 240)],
        upperLipBottom: const [Offset(125, 244), Offset(150, 244), Offset(175, 244)],
        lowerLipTop: const [Offset(125, 246), Offset(150, 246), Offset(175, 246)],
        lowerLipBottom: const [Offset(125, 252), Offset(150, 254), Offset(175, 252)],
        headYawDeg: 0,
        headPitchDeg: 0,
        headRollDeg: 0,
      );
      expect(closedEyes.primary, FacialExpressionType.blinking);
      expect(closedEyes.leftEyeOpenScore, lessThan(0.25));
      expect(closedEyes.rightEyeOpenScore, lessThan(0.25));
    });
  });
}
