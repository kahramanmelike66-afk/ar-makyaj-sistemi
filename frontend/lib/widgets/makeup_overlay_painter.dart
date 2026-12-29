import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import '../models/face_makeup_geometry.dart';
import '../models/makeup_state.dart';
import '../models/makeup_texture.dart';
import '../services/color_calibration_service.dart';

/// Her kamera karesinde widget ağacını yeniden kurmadan doğrudan [CustomPaint]
/// katmanını güncelleyen canlı yüz/ışık paketi.
class LiveOverlayFrame {
  final FaceMakeupGeometry? geometry;
  final Color? ambientSkinColor;
  final double visibilityAlpha;

  const LiveOverlayFrame({
    this.geometry,
    this.ambientSkinColor,
    this.visibilityAlpha = 1.0,
  });
}

/// Algılanan yüz konturları üzerine insan gözünün algıladığı CIE L*a*b*
/// optik pigment kalibrasyonu ve 3D baş açısı (yaw/roll) telafisiyle
/// gerçek kozmetik dokusu çizen [CustomPainter].
///
/// [CameraPreview] içine doğrudan child olarak yerleştirildiğinde kamera
/// pikselleriyle 1:1 birebir hizalı çalışır ve baş hareketlerinde kaymaz.
class MakeupOverlayPainter extends CustomPainter {
  final ValueListenable<LiveOverlayFrame>? frameListenable;
  final FaceMakeupGeometry? geometry;
  final MakeupState state;

  /// Canlı kameradan örneklenen ortam ten rengi (CIE Lab kalibrasyonu için).
  final Color? ambientSkinColor;

  /// Kısa süreli yüz kayıplarında ani yanıp sönme yerine yumuşak görünürlük (0..1).
  final double visibilityAlpha;

  const MakeupOverlayPainter({
    this.frameListenable,
    this.geometry,
    required this.state,
    this.ambientSkinColor,
    this.visibilityAlpha = 1.0,
  }) : super(repaint: frameListenable);

  @override
  void paint(Canvas canvas, Size size) {
    final live = frameListenable?.value;
    final face = live != null ? live.geometry : geometry;
    final skinColor = live != null ? live.ambientSkinColor : ambientSkinColor;
    final visGlobal =
        (live != null ? live.visibilityAlpha : visibilityAlpha).clamp(0.0, 1.0);
    if (face == null || size.isEmpty || visGlobal <= 0.01) return;

    if (state.showFaceGuides) {
      _drawFaceGuides(canvas, size, face);
    }

    if (state.showRoiOverlay) {
      _drawRoiOverlay(canvas, size, face);
    }

    if (state.showOriginal) return;

    final faceWidth = face.mappedFaceWidth(size);
    if (faceWidth <= 0) return;

    final useSplitClip = state.splitCompareMode;
    if (useSplitClip) {
      canvas.save();
      final splitX = size.width * state.splitPosition;
      canvas.clipRect(
        Rect.fromLTWH(splitX, 0, size.width - splitX, size.height),
      );
    }

    final Path? faceClipPath = face.hasFaceOval
        ? _buildClosedSmoothPolygon(face.mapPointsToCanvas(face.faceOval, size))
        : null;

    final double rollRad = (face.isMirrored ? -1.0 : 1.0) *
        (face.headRollDeg.clamp(-45.0, 45.0) * math.pi / 180.0);
    final double yawDeg = face.headYawDeg.clamp(-50.0, 50.0);
    final double yawRad = yawDeg * math.pi / 180.0;
    final double yawCos = math.cos(yawRad).clamp(0.45, 1.0);

    // 1. Fondöten (fiziksel ten geçirgenlikli OKLab + LMS kalibrasyonu)
    if (state.foundationColor != null &&
        state.effectiveFoundationIntensity > 0) {
      final calibrated = ColorCalibrationService.applyLightingSimulation(
        ColorCalibrationService.calibrateCosmeticColor(
          pigment: state.foundationColor!,
          ambientSkinColor: skinColor,
          maxChroma: 18.0,
          ambientLightWeight: 0.44,
          warmthAdaptation: 0.34,
          skinTransmittance: 0.42,
          autoLightCalibration: state.autoLightCalibration,
        ),
        state.lightingMode,
      );
      _drawFoundation(
        canvas: canvas,
        size: size,
        face: face,
        faceOvalPath: faceClipPath,
        color: calibrated,
        intensity: state.effectiveFoundationIntensity * visGlobal,
        faceWidth: faceWidth,
      );
    }

    if (faceClipPath != null) {
      canvas.save();
      canvas.clipPath(faceClipPath);
    }

    // 2. Kapatıcı (aydınlatıcı LMS + CIE Lab)
    if (state.concealerColor != null && state.effectiveConcealerIntensity > 0) {
      final calibrated = ColorCalibrationService.applyLightingSimulation(
        ColorCalibrationService.calibrateCosmeticColor(
          pigment: state.concealerColor!,
          ambientSkinColor: skinColor,
          maxChroma: 16.0,
          ambientLightWeight: 0.38,
          warmthAdaptation: 0.28,
          allowBrighterThanSkin: true,
          autoLightCalibration: state.autoLightCalibration,
        ),
        state.lightingMode,
      );
      _drawConcealer(
        canvas: canvas,
        size: size,
        face: face,
        color: calibrated,
        intensity: state.effectiveConcealerIntensity * visGlobal,
        faceWidth: faceWidth,
        rollRad: rollRad,
        yawDeg: yawDeg,
      );
    }

    // 2.5. Kontür / Bronzer (elmacık altı ve şakak boyutlandırma — 3D yaw uyumlu)
    if (state.contourColor != null && state.effectiveContourIntensity > 0) {
      final calibrated = ColorCalibrationService.applyLightingSimulation(
        ColorCalibrationService.calibrateCosmeticColor(
          pigment: state.contourColor!,
          ambientSkinColor: skinColor,
          maxChroma: 20.0,
          ambientLightWeight: 0.40,
          warmthAdaptation: 0.28,
          skinTransmittance: 0.46,
          autoLightCalibration: state.autoLightCalibration,
        ),
        state.lightingMode,
      );
      _drawContour(
        canvas: canvas,
        size: size,
        face: face,
        color: calibrated,
        intensity: state.effectiveContourIntensity * visGlobal,
        faceWidth: faceWidth,
        rollRad: rollRad,
        yawDeg: yawDeg,
        yawCos: yawCos,
      );
    }

    // 3. Allık (yarı saydam pudra deri-pigment füzyonu + yüz şekli + doku kontrolü)
    if (state.blushColor != null && state.effectiveBlushIntensity > 0) {
      final calibrated = ColorCalibrationService.applyLightingSimulation(
        ColorCalibrationService.calibrateCosmeticColor(
          pigment: state.blushColor!,
          ambientSkinColor: skinColor,
          maxChroma: 30.0,
          ambientLightWeight: 0.42,
          warmthAdaptation: 0.30,
          skinTransmittance: 0.44,
          autoLightCalibration: state.autoLightCalibration,
        ),
        state.lightingMode,
      );
      _drawBlush(
        canvas: canvas,
        size: size,
        face: face,
        color: calibrated,
        intensity: state.effectiveBlushIntensity * visGlobal,
        faceWidth: faceWidth,
        rollRad: rollRad,
        yawDeg: yawDeg,
        yawCos: yawCos,
      );
    }

    // 4. Kaş
    if (state.eyebrowColor != null && state.effectiveEyebrowIntensity > 0) {
      final calibrated = ColorCalibrationService.applyLightingSimulation(
        ColorCalibrationService.calibrateCosmeticColor(
          pigment: state.eyebrowColor!,
          ambientSkinColor: skinColor,
          maxChroma: 15.0,
          ambientLightWeight: 0.26,
          warmthAdaptation: 0.20,
          skinTransmittance: 0.20,
          autoLightCalibration: state.autoLightCalibration,
        ),
        state.lightingMode,
      );
      _drawEyebrows(
        canvas: canvas,
        size: size,
        face: face,
        color: calibrated,
        intensity: state.effectiveEyebrowIntensity * visGlobal,
        faceWidth: faceWidth,
      );
    }

    // 5. Göz Farı (göz kapağı ten geçirgenlikli OKLab + LMS + doku + 3D poz)
    if (state.eyeshadowColor != null && state.effectiveEyeshadowIntensity > 0) {
      final calibrated = ColorCalibrationService.applyLightingSimulation(
        ColorCalibrationService.calibrateCosmeticColor(
          pigment: state.eyeshadowColor!,
          ambientSkinColor: skinColor,
          maxChroma: 30.0,
          ambientLightWeight: 0.38,
          warmthAdaptation: 0.28,
          skinTransmittance: 0.36,
          autoLightCalibration: state.autoLightCalibration,
        ),
        state.lightingMode,
      );
      _drawEyeshadow(
        canvas: canvas,
        size: size,
        face: face,
        color: calibrated,
        intensity: state.effectiveEyeshadowIntensity * visGlobal,
        faceWidth: faceWidth,
        yawDeg: yawDeg,
      );
    }

    if (faceClipPath != null) {
      canvas.restore();
    }

    // 6. Ruj (dudak dokusuyla optik bütünleşen Pointer-gamut + Mat/Parlak)
    if (state.lipColor != null && state.effectiveLipIntensity > 0) {
      final calibrated = ColorCalibrationService.applyLightingSimulation(
        ColorCalibrationService.calibrateCosmeticColor(
          pigment: state.lipColor!,
          ambientSkinColor: skinColor,
          maxChroma: 36.0,
          ambientLightWeight: 0.40,
          warmthAdaptation: 0.26,
          skinTransmittance: 0.26,
          autoLightCalibration: state.autoLightCalibration,
        ),
        state.lightingMode,
      );
      _drawLipstick(
        canvas: canvas,
        size: size,
        face: face,
        color: calibrated,
        intensity: state.effectiveLipIntensity * visGlobal,
        faceWidth: faceWidth,
      );
    }

    // 7. Dudak Kalemi / Ombré Dudak Çerçevesi (rujla yumuşak geçiş + diş maskeli)
    if (state.lipLinerColor != null && state.effectiveLipLinerIntensity > 0) {
      final calibrated = ColorCalibrationService.applyLightingSimulation(
        ColorCalibrationService.calibrateCosmeticColor(
          pigment: state.lipLinerColor!,
          ambientSkinColor: skinColor,
          maxChroma: 32.0,
          ambientLightWeight: 0.36,
          warmthAdaptation: 0.24,
          skinTransmittance: 0.22,
          autoLightCalibration: state.autoLightCalibration,
        ),
        state.lightingMode,
      );
      _drawLipLiner(
        canvas: canvas,
        size: size,
        face: face,
        color: calibrated,
        intensity: state.effectiveLipLinerIntensity * visGlobal,
        faceWidth: faceWidth,
      );
    }

    if (useSplitClip) {
      canvas.restore();
    }
  }

  double _sideVisibility({required bool isLeftSide, required double yawDeg}) {
    final signedYaw = isLeftSide ? yawDeg : -yawDeg;
    if (signedYaw <= 10.0) return 1.0;
    final t = ((signedYaw - 10.0) / 35.0).clamp(0.0, 1.0);
    return 1.0 - 0.62 * t;
  }

  // --- 1. FONDÖTEN ---
  void _drawFoundation({
    required Canvas canvas,
    required Size size,
    required FaceMakeupGeometry face,
    required Path? faceOvalPath,
    required Color color,
    required double intensity,
    required double faceWidth,
  }) {
    if (faceOvalPath == null) return;

    var foundationPath = faceOvalPath;

    if (face.leftEye.length >= 4) {
      final leftEyePath = _buildClosedSmoothPolygon(
        face.mapPointsToCanvas(face.leftEye, size),
      );
      foundationPath =
          Path.combine(PathOperation.difference, foundationPath, leftEyePath);
    }
    if (face.rightEye.length >= 4) {
      final rightEyePath = _buildClosedSmoothPolygon(
        face.mapPointsToCanvas(face.rightEye, size),
      );
      foundationPath =
          Path.combine(PathOperation.difference, foundationPath, rightEyePath);
    }
    if (face.hasLipContours) {
      final mouthOuter = _buildBandPath(
        face.mapPointsToCanvas(face.upperLipTop, size),
        face.mapPointsToCanvas(face.lowerLipBottom, size),
      );
      foundationPath =
          Path.combine(PathOperation.difference, foundationPath, mouthOuter);
    }

    final blurSigma = (faceWidth * 0.042).clamp(6.0, 20.0);

    final veilPaint = Paint()
      ..color = color.withValues(alpha: (0.10 + 0.26 * intensity).clamp(0.0, 0.36))
      ..style = PaintingStyle.fill
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, blurSigma);

    canvas.drawPath(foundationPath, veilPaint);
  }

  // --- 2. KAPATICI ---
  void _drawConcealer({
    required Canvas canvas,
    required Size size,
    required FaceMakeupGeometry face,
    required Color color,
    required double intensity,
    required double faceWidth,
    required double rollRad,
    required double yawDeg,
  }) {
    final blurSigma = (faceWidth * 0.038).clamp(5.0, 18.0);

    void drawUnderEye(List<Offset> rawEye, bool isLeft) {
      if (rawEye.length < 4) return;
      final vis = _sideVisibility(isLeftSide: isLeft, yawDeg: yawDeg);
      final eyePts = face.mapPointsToCanvas(rawEye, size);
      final bounds = _boundsOf(eyePts);
      final center = Offset(
        bounds.center.dx,
        bounds.bottom + bounds.height * 0.55,
      );
      final rx = (bounds.width * 0.60 * (0.65 + 0.35 * vis)).clamp(10.0, 62.0);
      final ry = (bounds.height * 0.78).clamp(7.0, 34.0);

      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(rollRad);

      final rect =
          Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2);

      final alpha = ((0.12 + 0.28 * intensity) * vis).clamp(0.0, 0.40);
      final veilPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: alpha * 0.42),
            color.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(rect)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blurSigma);

      canvas.drawOval(rect, veilPaint);
      canvas.restore();
    }

    drawUnderEye(face.leftEye, true);
    drawUnderEye(face.rightEye, false);
  }

  // --- 2.5. KONTÜR / BRONZER (ELMACIK ALTI & ŞAKAK BOYUTLANDIRMA) ---
  void _drawContour({
    required Canvas canvas,
    required Size size,
    required FaceMakeupGeometry face,
    required Color color,
    required double intensity,
    required double faceWidth,
    required double rollRad,
    required double yawDeg,
    required double yawCos,
  }) {
    final blurSigma = (faceWidth * 0.068).clamp(9.0, 28.0);
    final sign = face.isMirrored ? -1.0 : 1.0;

    void drawCheekHollow(Offset? rawCheekCenter, bool isLeft) {
      if (rawCheekCenter == null) return;
      final vis = _sideVisibility(isLeftSide: isLeft, yawDeg: yawDeg);
      final mapped = face.mapPointToCanvas(rawCheekCenter, size);
      final outerSign = (isLeft ? -1.0 : 1.0) * sign;

      // Elmacık kemiğinin hafif altında ve dışa/şakağa doğru diyagonal gölge
      final center = Offset(
        mapped.dx + outerSign * faceWidth * 0.08,
        mapped.dy + faceWidth * 0.085,
      );
      final rx = (faceWidth * 0.20 * (0.58 + 0.42 * vis * yawCos)).clamp(16.0, 108.0);
      final ry = (faceWidth * 0.085).clamp(9.0, 44.0);
      final tilt = (isLeft ? -0.44 : 0.44) * sign;

      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(tilt + rollRad);

      final rect =
          Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2);
      final alpha = ((0.14 + 0.34 * intensity) * vis).clamp(0.0, 0.48);
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: alpha * 0.40),
            color.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.56, 1.0],
        ).createShader(rect)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blurSigma);
      canvas.drawOval(rect, paint);
      canvas.restore();
    }

    drawCheekHollow(face.leftCheekCenter, true);
    drawCheekHollow(face.rightCheekCenter, false);

    // Hafif şakak / saç çizgisi bronzer yumuşatması (yüz ovaliyle kırpılıdır)
    final box = face.boundingBox;
    if (box.width > 1 && box.height > 1) {
      void drawTemple(double fracX, bool isLeft) {
        final vis = _sideVisibility(isLeftSide: isLeft, yawDeg: yawDeg);
        final pt = face.mapPointToCanvas(
          Offset(box.left + box.width * fracX, box.top + box.height * 0.16),
          size,
        );
        final rx = (faceWidth * 0.18 * (0.65 + 0.35 * vis)).clamp(14.0, 90.0);
        final ry = (faceWidth * 0.11).clamp(10.0, 56.0);
        final rect =
            Rect.fromCenter(center: pt, width: rx * 2, height: ry * 2);
        final alpha = ((0.08 + 0.20 * intensity) * vis).clamp(0.0, 0.28);
        final paint = Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 1.0],
          ).createShader(rect)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, blurSigma * 1.15);
        canvas.drawOval(rect, paint);
      }

      drawTemple(0.14, true);
      drawTemple(0.86, false);
    }
  }

  // --- 3. ALLIK (YÜZ ŞEKLİNE GÖRE OTOMATİK KONUMLANDIRILMIŞ) ---
  void _drawBlush({
    required Canvas canvas,
    required Size size,
    required FaceMakeupGeometry face,
    required Color color,
    required double intensity,
    required double faceWidth,
    required double rollRad,
    required double yawDeg,
    required double yawCos,
  }) {
    final profile = state.faceShapeResult?.blushProfile;
    final smileLift = (face.expression?.smileScore ?? 0.0).clamp(0.0, 1.0);
    final baseRadiusX =
        (faceWidth * 0.17 * (profile?.radiusXScale ?? 1.0)).clamp(16.0, 98.0);
    final radiusY = baseRadiusX *
        0.68 *
        (profile?.radiusYScale ?? 1.0) *
        (1.0 + 0.08 * smileLift);
    final blurSigma = (faceWidth * 0.08).clamp(11.0, 34.0);
    // Gülümseme anında elmacık kemikleri fiziksel olarak yukarı kalkar (PSGAN ifade uyumu)
    final dyOffset = faceWidth * ((profile?.offsetYFactor ?? 0.0) - 0.022 * smileLift);
    final dxOuterOffset = faceWidth * (profile?.offsetXOuterFactor ?? 0.0);
    final extraTilt = profile?.extraTiltRad ?? 0.0;

    void drawCheek(Offset? rawCenter, bool isLeft, double baseTilt) {
      if (rawCenter == null) return;
      final vis = _sideVisibility(isLeftSide: isLeft, yawDeg: yawDeg);
      final mapped = face.mapPointToCanvas(rawCenter, size);
      // Sol/sağ yanak için dışa doğru yönü aynalamaya göre belirle
      final outerSign = (isLeft ? -1.0 : 1.0) * (face.isMirrored ? -1.0 : 1.0);
      final center = Offset(
        mapped.dx + outerSign * dxOuterOffset,
        mapped.dy + dyOffset,
      );
      final radiusX = baseRadiusX * (0.55 + 0.45 * vis * yawCos);

      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(baseTilt + rollRad);

      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: radiusX * 2,
        height: radiusY * 2,
      );

      final alpha = ((0.14 + 0.32 * intensity) * vis).clamp(0.0, 0.46);
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: alpha * 0.38),
            color.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(rect)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blurSigma);

      canvas.drawOval(rect, paint);

      // Doku kontrolü: Parlak (cam-cilt ıslak ışıltı)
      if (state.blushTexture == MakeupTexture.glossy) {
        final dewyColor = ColorCalibrationService.mixInLab(
          color,
          const Color(0xFFFFF4EC),
          0.62,
        );
        final glossRect = Rect.fromCenter(
          center: Offset(0, -radiusY * 0.34),
          width: radiusX * 0.92,
          height: radiusY * 0.36,
        );
        final glossPaint = Paint()
          ..shader = RadialGradient(
            colors: [
              dewyColor.withValues(alpha: (0.16 * intensity * vis).clamp(0.0, 0.18)),
              dewyColor.withValues(alpha: 0.0),
            ],
          ).createShader(glossRect)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, blurSigma * 0.55);
        canvas.drawOval(glossRect, glossPaint);
      }

      canvas.restore();
    }

    final sign = face.isMirrored ? -1.0 : 1.0;
    final tiltMagnitude = (0.22 + extraTilt).clamp(0.02, 0.52);
    drawCheek(face.leftCheekCenter, true, -tiltMagnitude * sign);
    drawCheek(face.rightCheekCenter, false, tiltMagnitude * sign);
  }

  // --- 4. KAŞ ---
  void _drawEyebrows({
    required Canvas canvas,
    required Size size,
    required FaceMakeupGeometry face,
    required Color color,
    required double intensity,
    required double faceWidth,
  }) {
    final blurSigma = (faceWidth * 0.01).clamp(1.2, 3.2);

    final paint = Paint()
      ..color = color.withValues(alpha: (0.22 + 0.42 * intensity).clamp(0.0, 0.64))
      ..style = PaintingStyle.fill
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, blurSigma);

    if (face.hasLeftEyebrow) {
      final top = face.mapPointsToCanvas(face.leftEyebrowTop, size);
      final bottom = face.mapPointsToCanvas(face.leftEyebrowBottom, size);
      canvas.drawPath(_buildBandPath(top, bottom), paint);
    }

    if (face.hasRightEyebrow) {
      final top = face.mapPointsToCanvas(face.rightEyebrowTop, size);
      final bottom = face.mapPointsToCanvas(face.rightEyebrowBottom, size);
      canvas.drawPath(_buildBandPath(top, bottom), paint);
    }
  }

  // --- 5. GÖZ FARI (GÖZ KAPAĞI KAPANINCA TÜM KAPAĞI ÖRTER + 3D POZ TELAFİSİ) ---
  void _drawEyeshadow({
    required Canvas canvas,
    required Size size,
    required FaceMakeupGeometry face,
    required Color color,
    required double intensity,
    required double faceWidth,
    required double yawDeg,
  }) {
    final baseBlurSigma = (faceWidth * 0.032).clamp(3.6, 13.0);

    void drawOneEye(
      List<Offset> rawEye,
      List<Offset> rawBrow,
      double eyeOpenProb,
      bool isLeft,
    ) {
      final eyePts = face.mapPointsToCanvas(rawEye, size);
      final browPts = face.mapPointsToCanvas(rawBrow, size);
      final path = _buildEyeshadowPath(eyePts, browPts, eyeOpenProb);
      if (path == null) return;

      final bounds = path.getBounds();
      if (bounds.isEmpty) return;

      // Yana çevrilen başta uzak gözde taşmayı önlemek için blur ve opaklığı 3D pozla dengele
      final sideVis = _sideVisibility(isLeftSide: isLeft, yawDeg: yawDeg);
      final blurSigma = baseBlurSigma * (0.62 + 0.38 * sideVis);
      final alpha =
          ((0.18 + 0.40 * intensity) * (0.74 + 0.26 * sideVis)).clamp(0.0, 0.58);
      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: alpha * 0.42),
            color.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.56, 1.0],
        ).createShader(bounds)
        ..style = PaintingStyle.fill
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blurSigma);

      canvas.drawPath(path, paint);

      // Göz Farı Doku Kontrolü: Parlak (ıslak saten göz kapağı)
      if (state.eyeshadowTexture == MakeupTexture.glossy) {
        final lidSheen = ColorCalibrationService.mixInLab(
          color,
          const Color(0xFFFFF5EE),
          0.56,
        );
        final yawShift = (face.headYawDeg / 45.0).clamp(-0.30, 0.30);
        final glossRect = Rect.fromCenter(
          center: Offset(
            bounds.center.dx - bounds.width * 0.16 * yawShift,
            bounds.bottom - bounds.height * 0.28,
          ),
          width: bounds.width * 0.52,
          height: bounds.height * 0.28,
        );
        canvas.save();
        canvas.clipPath(path);
        final glossPaint = Paint()
          ..shader = RadialGradient(
            colors: [
              lidSheen.withValues(alpha: (0.22 * intensity * sideVis).clamp(0.0, 0.24)),
              lidSheen.withValues(alpha: (0.08 * intensity * sideVis).clamp(0.0, 0.10)),
              lidSheen.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.55, 1.0],
          ).createShader(glossRect)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, blurSigma * 0.45);
        canvas.drawOval(glossRect, glossPaint);
        canvas.restore();
      }
    }

    if (face.hasLeftEyeMakeupArea) {
      drawOneEye(face.leftEye, face.leftEyebrowBottom, face.leftEyeOpenProb, true);
    }
    if (face.hasRightEyeMakeupArea) {
      drawOneEye(face.rightEye, face.rightEyebrowBottom, face.rightEyeOpenProb, false);
    }
  }

  // --- 6. RUJ (DUDAKLA BÜTÜNLEŞEN 3D GÖLGELİ CIE LAB KADİFE KATMAN) ---
  void _drawLipstick({
    required Canvas canvas,
    required Size size,
    required FaceMakeupGeometry face,
    required Color color,
    required double intensity,
    required double faceWidth,
  }) {
    if (!face.hasLipContours) return;

    final upperTop = face.mapPointsToCanvas(face.upperLipTop, size);
    final upperBottom = face.mapPointsToCanvas(face.upperLipBottom, size);
    final lowerTop = face.mapPointsToCanvas(face.lowerLipTop, size);
    final lowerBottom = face.mapPointsToCanvas(face.lowerLipBottom, size);

    final upperLipPath = _buildBandPath(upperTop, upperBottom);
    final lowerLipPath = _buildBandPath(lowerTop, lowerBottom);

    // Yana çevrilen başta (yaw) ve geniş gülümsemede kenar bulanıklığını daraltarak
    // dudak sınırını jilet gibi keskin koru
    final yawFactor = math.cos(face.headYawDeg.clamp(-45.0, 45.0) * math.pi / 180.0).clamp(0.55, 1.0);
    final smileTighten = 1.0 - 0.18 * (face.expression?.smileScore ?? 0.0).clamp(0.0, 1.0);
    final coreBlur = (faceWidth * 0.014 * yawFactor * smileTighten).clamp(1.0, 3.6);

    // PSGAN İfade Dayanıklılığı: Gülümseme veya konuşmada ağız açıldığında
    // iç ağız boşluğunu PathFillType.evenOdd ile (ağır Path.combine olmadan 100x
    // daha hızlı!) maskeleyerek rujun dişlere taşmasını piksel bazında engelle!
    final innerMouthPath = _buildBandPath(upperBottom, lowerTop);
    final innerMouthHeight = innerMouthPath.getBounds().height;
    final maskOpenMouth = innerMouthHeight > faceWidth * 0.012;
    if (maskOpenMouth) {
      canvas.save();
      final lipBounds = upperLipPath
          .getBounds()
          .expandToInclude(lowerLipPath.getBounds())
          .inflate(coreBlur * 2.5 + 8.0);
      final teethSafeClip = Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(lipBounds)
        ..addPath(innerMouthPath, Offset.zero);
      canvas.clipPath(teethSafeClip, doAntiAlias: false);
    }

    // Parlak (Glossy) dokuda ince yağ filmi yüzey pürüzünü azalttığı için
    // alttaki pigment insan gözüne biraz daha doygun ve ıslak derinlikte görünür.
    final baseLipColor = state.lipTexture == MakeupTexture.glossy
        ? ColorCalibrationService.deepenInLab(
            color,
            deltaL: 3.5,
            chromaFactor: 1.07,
          )
        : color;

    // Dudak birleşim çizgisi için CIE Lab uzayında derinleştirilmiş doğal gölge tonu
    final innerSeamColor = ColorCalibrationService.deepenInLab(
      baseLipColor,
      deltaL: 11.0,
      chromaFactor: 0.94,
    );

    // 1) Üst dudak 3D hacim degradeli ana pigment:
    // Ağız birleşiminde daha derin, üst dudak yayında gerçek kozmetik tonu.
    final coreAlpha = (0.28 + 0.46 * intensity).clamp(0.0, 0.74);
    final upperBounds = upperLipPath.getBounds();
    if (!upperBounds.isEmpty) {
      final upperPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            baseLipColor.withValues(alpha: coreAlpha * 0.84),
            baseLipColor.withValues(alpha: coreAlpha),
            innerSeamColor.withValues(alpha: (coreAlpha * 1.12).clamp(0.0, 0.74)),
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(upperBounds)
        ..style = PaintingStyle.fill
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, coreBlur);
      canvas.drawPath(upperLipPath, upperPaint);
    }

    // 3) Alt dudak 3D hacim degradeli ana pigment:
    // Üst birleşim çizgisinde derin gölge, ortada dolgun renk, alt kenarda yumuşak erime.
    final lowerBounds = lowerLipPath.getBounds();
    if (!lowerBounds.isEmpty) {
      final lowerPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            innerSeamColor.withValues(alpha: (coreAlpha * 1.10).clamp(0.0, 0.72)),
            baseLipColor.withValues(alpha: coreAlpha),
            baseLipColor.withValues(alpha: coreAlpha * 0.80),
          ],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(lowerBounds)
        ..style = PaintingStyle.fill
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, coreBlur);
      canvas.drawPath(lowerLipPath, lowerPaint);
    }

    // 4) Dudak Doku Kontrolü: Gerçek Fresnel ıslak yansıma (Parlak / Glossy)
    if (state.lipTexture == MakeupTexture.glossy) {
      _drawLipGlossHighlight(
        canvas: canvas,
        upperTop: upperTop,
        upperBottom: upperBottom,
        lowerTop: lowerTop,
        lowerBottom: lowerBottom,
        upperLipPath: upperLipPath,
        lowerLipPath: lowerLipPath,
        baseLipColor: baseLipColor,
        intensity: intensity,
        faceWidth: faceWidth,
        yawDeg: face.headYawDeg,
      );
    }

    if (maskOpenMouth) {
      canvas.restore();
    }
  }

  // --- 7. DUDAK KALEMİ / OMBRÉ ÇERÇEVE (DİŞ MASKELİ, ÇİFT KATMAN YUMUŞAK + NET) ---
  void _drawLipLiner({
    required Canvas canvas,
    required Size size,
    required FaceMakeupGeometry face,
    required Color color,
    required double intensity,
    required double faceWidth,
  }) {
    if (!face.hasLipContours) return;

    final upperTop = face.mapPointsToCanvas(face.upperLipTop, size);
    final upperBottom = face.mapPointsToCanvas(face.upperLipBottom, size);
    final lowerTop = face.mapPointsToCanvas(face.lowerLipTop, size);
    final lowerBottom = face.mapPointsToCanvas(face.lowerLipBottom, size);

    final yawFactor =
        math.cos(face.headYawDeg.clamp(-45.0, 45.0) * math.pi / 180.0).clamp(0.55, 1.0);
    final innerMouthPath = _buildBandPath(upperBottom, lowerTop);
    final innerMouthHeight = innerMouthPath.getBounds().height;
    final maskOpenMouth = innerMouthHeight > faceWidth * 0.012;

    if (maskOpenMouth) {
      canvas.save();
      final bounds = _boundsOf(<Offset>[...upperTop, ...lowerBottom])
          .inflate(faceWidth * 0.05 + 8.0);
      final teethSafeClip = Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(bounds)
        ..addPath(innerMouthPath, Offset.zero);
      canvas.clipPath(teethSafeClip, doAntiAlias: false);
    }

    Path smoothOpenCurve(List<Offset> pts) {
      final path = Path();
      if (pts.length < 2) return path;
      path.moveTo(pts.first.dx, pts.first.dy);
      for (int i = 1; i < pts.length - 1; i++) {
        final mid = Offset(
          (pts[i].dx + pts[i + 1].dx) / 2,
          (pts[i].dy + pts[i + 1].dy) / 2,
        );
        path.quadraticBezierTo(pts[i].dx, pts[i].dy, mid.dx, mid.dy);
      }
      path.lineTo(pts.last.dx, pts.last.dy);
      return path;
    }

    final upperCurve = smoothOpenCurve(upperTop);
    final lowerCurve = smoothOpenCurve(lowerBottom);

    // 1) İç ombré kaynaştırma şeridi (rujla doğal geçiş sağlar)
    final blendPaint = Paint()
      ..color = color.withValues(alpha: (0.14 + 0.24 * intensity).clamp(0.0, 0.38))
      ..style = PaintingStyle.stroke
      ..strokeWidth = (faceWidth * 0.018 * yawFactor).clamp(1.6, 4.6)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter =
          MaskFilter.blur(BlurStyle.normal, (faceWidth * 0.012).clamp(1.2, 3.0));
    canvas.drawPath(upperCurve, blendPaint);
    canvas.drawPath(lowerCurve, blendPaint);

    // 2) Keskin doğal dudak çerçevesi (kalem izi)
    final linerPaint = Paint()
      ..color = color.withValues(alpha: (0.28 + 0.44 * intensity).clamp(0.0, 0.72))
      ..style = PaintingStyle.stroke
      ..strokeWidth = (faceWidth * 0.0085 * yawFactor).clamp(0.9, 2.2)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter =
          MaskFilter.blur(BlurStyle.normal, (faceWidth * 0.004).clamp(0.5, 1.2));
    canvas.drawPath(upperCurve, linerPaint);
    canvas.drawPath(lowerCurve, linerPaint);

    if (maskOpenMouth) {
      canvas.restore();
    }
  }

  /// Gerçek ıslak dudak parlatıcısı (dielectric Fresnel + dudak kıvrımı mikro
  /// speküler şeritleri): düz beyaz oval yerine dudak yayını takip eden ve baş
  /// açısıyla ([yawDeg]) kayan ince kırıklı ıslak ışık yansımaları çizer.
  void _drawLipGlossHighlight({
    required Canvas canvas,
    required List<Offset> upperTop,
    required List<Offset> upperBottom,
    required List<Offset> lowerTop,
    required List<Offset> lowerBottom,
    required Path upperLipPath,
    required Path lowerLipPath,
    required Color baseLipColor,
    required double intensity,
    required double faceWidth,
    required double yawDeg,
  }) {
    // Rujun kendi OKLab tonuyla harmanlanmış sıcak doğal ışık yansıması
    // (tebeşir gibi çiğ beyaz değil!)
    final softSpecular = ColorCalibrationService.mixInLab(
      baseLipColor,
      const Color(0xFFFFF6F2),
      0.74,
    );
    final crispSpecular = ColorCalibrationService.mixInLab(
      baseLipColor,
      const Color(0xFFFFFAF8),
      0.88,
    );

    final yawShift = (yawDeg / 50.0).clamp(-0.22, 0.22);
    final softBlur = (faceWidth * 0.0085).clamp(0.9, 2.6);
    final crispBlur = (faceWidth * 0.0038).clamp(0.5, 1.3);
    final peakAlpha = (0.14 + 0.20 * intensity).clamp(0.0, 0.34);

    // Alt dudak: kıvrım boyunca kırıklı ince ıslak ışık şeritleri
    if (lowerTop.length >= 3 && lowerBottom.length >= 3) {
      canvas.save();
      canvas.clipPath(lowerLipPath);

      final sortedTop = List<Offset>.from(lowerTop)
        ..sort((a, b) => a.dx.compareTo(b.dx));
      final sortedBot = List<Offset>.from(lowerBottom)
        ..sort((a, b) => a.dx.compareTo(b.dx));

      Offset lipCushionPoint(double u, double vFrac) {
        final tPt = _samplePolyline(sortedTop, u);
        final bPt = _samplePolyline(sortedBot, u);
        return Offset.lerp(tPt, bPt, vFrac)!;
      }

      // 1) Alt dudak yastığı boyunca ince şeffaf ıslak film şeridi
      final ribbonStart = (0.24 - yawShift * 0.5).clamp(0.12, 0.45);
      final ribbonEnd = (0.76 - yawShift * 0.5).clamp(0.55, 0.88);
      final ribbonPath = Path();
      const steps = 10;
      for (int i = 0; i <= steps; i++) {
        final u = ribbonStart + (ribbonEnd - ribbonStart) * (i / steps);
        final p = lipCushionPoint(u, 0.44);
        if (i == 0) {
          ribbonPath.moveTo(p.dx, p.dy);
        } else {
          ribbonPath.lineTo(p.dx, p.dy);
        }
      }

      final lipHeight =
          (lipCushionPoint(0.5, 1.0) - lipCushionPoint(0.5, 0.0)).distance;
      final softRibbonPaint = Paint()
        ..color = softSpecular.withValues(alpha: peakAlpha * 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (lipHeight * 0.24).clamp(1.6, 5.2)
        ..strokeCap = StrokeCap.round
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, softBlur);
      canvas.drawPath(ribbonPath, softRibbonPaint);

      // 2) Gerçek dudak çizgileriyle bölünmüş 4 ince keskin ıslak parıltı (micro-glints)
      final segments = <(double u0, double u1, double weight)>[
        (0.28, 0.36, 0.62),
        (0.41, 0.50, 1.00),
        (0.54, 0.62, 0.90),
        (0.66, 0.72, 0.55),
      ];
      for (final (u0, u1, w) in segments) {
        final a = lipCushionPoint((u0 - yawShift * 0.55).clamp(0.14, 0.86), 0.40);
        final b = lipCushionPoint((u1 - yawShift * 0.55).clamp(0.14, 0.86), 0.42);
        final glintPaint = Paint()
          ..color = crispSpecular.withValues(alpha: (peakAlpha * w).clamp(0.0, 0.34))
          ..style = PaintingStyle.stroke
          ..strokeWidth = (lipHeight * 0.11).clamp(1.0, 2.4)
          ..strokeCap = StrokeCap.round
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, crispBlur);
        canvas.drawLine(a, b, glintPaint);
      }

      canvas.restore();
    }

    // Üst dudak: yalnızca Cupid yayının iki tepesinde çok ince Fresnel kenar ışığı
    if (upperTop.length >= 3 && upperBottom.length >= 3) {
      canvas.save();
      canvas.clipPath(upperLipPath);

      final sortedTop = List<Offset>.from(upperTop)
        ..sort((a, b) => a.dx.compareTo(b.dx));
      final sortedBot = List<Offset>.from(upperBottom)
        ..sort((a, b) => a.dx.compareTo(b.dx));

      Offset upperPoint(double u, double vFrac) {
        final tPt = _samplePolyline(sortedTop, u);
        final bPt = _samplePolyline(sortedBot, u);
        return Offset.lerp(tPt, bPt, vFrac)!;
      }

      final upperH = (upperPoint(0.5, 1.0) - upperPoint(0.5, 0.0)).distance;
      final bowArcs = <(double u0, double u1)>[
        (0.32, 0.44),
        (0.56, 0.68),
      ];
      for (final (u0, u1) in bowArcs) {
        final p0 = upperPoint((u0 - yawShift * 0.4).clamp(0.15, 0.85), 0.28);
        final p1 = upperPoint((u1 - yawShift * 0.4).clamp(0.15, 0.85), 0.28);
        final bowPaint = Paint()
          ..color = softSpecular.withValues(alpha: (peakAlpha * 0.55).clamp(0.0, 0.22))
          ..style = PaintingStyle.stroke
          ..strokeWidth = (upperH * 0.15).clamp(0.9, 2.2)
          ..strokeCap = StrokeCap.round
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, softBlur * 0.8);
        canvas.drawLine(p0, p1, bowPaint);
      }

      canvas.restore();
    }
  }

  /// Göz açıklık olasılığına ([eyeOpenProb]: 0 kapalı -> 1 açık) göre üst göz
  /// kapağı yayını dinamik olarak alt göz kapağına doğru indirir.
  List<Offset> _extractDynamicUpperEyelid(
    List<Offset> eyePoints,
    double eyeOpenProb,
  ) {
    final (upperArc, lowerArc) = _extractEyeArcs(eyePoints);
    if (upperArc.length < 3 || lowerArc.length < 3) return upperArc;

    // Göz kapandıkça üst kapak alt kapağa doğru yumuşakça iner (%0 -> %94).
    final closeAmount = (1.0 - eyeOpenProb).clamp(0.0, 1.0) * 0.94;
    if (closeAmount <= 0.02) return upperArc;

    // İki yayın aynı köşeden başlayıp aynı köşede bittiğinden emin ol.
    final alignedLower = (upperArc.first - lowerArc.first).distance <=
            (upperArc.first - lowerArc.last).distance
        ? lowerArc
        : lowerArc.reversed.toList();

    final count = upperArc.length;
    return List<Offset>.generate(count, (i) {
      final t = count == 1 ? 0.5 : i / (count - 1);
      final lowerPt = _samplePolyline(alignedLower, t);
      // Köşeler sabit kalır, göz kapağının ortası tamamen aşağı kapanır (sinüs profili).
      final lidDropWeight = closeAmount * math.sin(t * math.pi);
      return Offset.lerp(upperArc[i], lowerPt, lidDropWeight)!;
    }, growable: false);
  }

  /// ML Kit göz konturu döngüsünden (üst kapak, alt kapak) yay çiftini çıkarır.
  (List<Offset>, List<Offset>) _extractEyeArcs(List<Offset> eyePoints) {
    if (eyePoints.length >= 12) {
      final half = eyePoints.length ~/ 2;
      final arcA = eyePoints.sublist(0, half + 1);
      final arcB = <Offset>[...eyePoints.sublist(half), eyePoints.first];

      double avgY(List<Offset> pts) {
        double sum = 0;
        for (final p in pts) {
          sum += p.dy;
        }
        return sum / pts.length;
      }

      return avgY(arcA) <= avgY(arcB) ? (arcA, arcB) : (arcB, arcA);
    }

    double avgY = 0;
    for (final p in eyePoints) {
      avgY += p.dy;
    }
    avgY /= eyePoints.length;
    final upper = eyePoints.where((p) => p.dy <= avgY + 1.5).toList()
      ..sort((a, b) => a.dx.compareTo(b.dx));
    final lower = eyePoints.where((p) => p.dy >= avgY - 1.5).toList()
      ..sort((a, b) => a.dx.compareTo(b.dx));
    return (upper, lower);
  }

  Path? _buildEyeshadowPath(
    List<Offset> eyePoints,
    List<Offset> browPoints,
    double eyeOpenProb,
  ) {
    if (eyePoints.length < 4 || browPoints.length < 3) return null;

    final upperEye = List<Offset>.from(
      _extractDynamicUpperEyelid(eyePoints, eyeOpenProb),
    )..sort((a, b) => a.dx.compareTo(b.dx));
    if (upperEye.length < 3) return null;

    final sortedBrow = List<Offset>.from(browPoints)
      ..sort((a, b) => a.dx.compareTo(b.dx));

    final creaseCurve = <Offset>[];
    final sampleCount = upperEye.length;
    for (int i = 0; i < sampleCount; i++) {
      final t = sampleCount == 1 ? 0.5 : i / (sampleCount - 1);
      final eyePt = upperEye[i];
      final browPt = _samplePolyline(sortedBrow, t);

      final archWeight = 0.22 + 0.40 * math.sin(t * math.pi);
      final creasePt = Offset.lerp(eyePt, browPt, archWeight)!;
      creaseCurve.add(creasePt);
    }

    return _buildBandPath(creaseCurve, upperEye);
  }

  Path _buildBandPath(List<Offset> topPoints, List<Offset> bottomPoints) {
    final path = Path();
    if (topPoints.isEmpty || bottomPoints.isEmpty) return path;

    final combined = <Offset>[...topPoints, ...bottomPoints.reversed];
    return _buildClosedSmoothPolygon(combined);
  }

  Path _buildClosedSmoothPolygon(List<Offset> pts) {
    final path = Path();
    if (pts.length < 3) return path;

    path.moveTo(pts.first.dx, pts.first.dy);
    for (int i = 0; i < pts.length; i++) {
      final current = pts[i];
      final next = pts[(i + 1) % pts.length];
      final mid = Offset((current.dx + next.dx) / 2, (current.dy + next.dy) / 2);
      path.quadraticBezierTo(current.dx, current.dy, mid.dx, mid.dy);
    }
    path.close();
    return path;
  }

  Rect _boundsOf(List<Offset> pts) {
    double minX = pts.first.dx;
    double maxX = pts.first.dx;
    double minY = pts.first.dy;
    double maxY = pts.first.dy;
    for (final p in pts) {
      if (p.dx < minX) minX = p.dx;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dy > maxY) maxY = p.dy;
    }
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  Offset _samplePolyline(List<Offset> pts, double t) {
    if (pts.length == 1) return pts.first;
    final scaled = t.clamp(0.0, 1.0) * (pts.length - 1);
    final idx = scaled.floor().clamp(0, pts.length - 2);
    final localT = scaled - idx;
    return Offset.lerp(pts[idx], pts[idx + 1], localT)!;
  }

  /// Aşama 1: ROI (Region of Interest) — Alın, Sol Yanak, Sağ Yanak ve Çene
  /// örnekleme bölgelerini göz/dudak/saç hariç şekilde canlı olarak çizer.
  void _drawRoiOverlay(Canvas canvas, Size size, FaceMakeupGeometry face) {
    final box = face.boundingBox;
    if (box.width <= 1 || box.height <= 1) return;

    final zones = <(String label, Offset rawCenter, double halfW, double halfH)>[
      (
        'ROI-1 Alın',
        Offset(box.center.dx, box.top + box.height * 0.20),
        box.width * 0.14,
        box.height * 0.06,
      ),
      (
        'ROI-2 Sol Yanak',
        face.leftCheekCenter ??
            Offset(box.left + box.width * 0.28, box.top + box.height * 0.58),
        box.width * 0.095,
        box.height * 0.065,
      ),
      (
        'ROI-3 Sağ Yanak',
        face.rightCheekCenter ??
            Offset(box.left + box.width * 0.72, box.top + box.height * 0.58),
        box.width * 0.095,
        box.height * 0.065,
      ),
      (
        'ROI-4 Çene',
        Offset(box.center.dx, box.bottom - box.height * 0.11),
        box.width * 0.10,
        box.height * 0.048,
      ),
    ];

    final fillPaint = Paint()
      ..color = const Color(0xFF34D399).withValues(alpha: 0.16)
      ..style = PaintingStyle.fill;
    final borderPaint = Paint()
      ..color = const Color(0xFF34D399).withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final cornerPaint = Paint()
      ..color = const Color(0xFFF6C6A8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    for (final (label, rawCenter, halfW, halfH) in zones) {
      final topLeftRaw = Offset(rawCenter.dx - halfW, rawCenter.dy - halfH);
      final bottomRightRaw = Offset(rawCenter.dx + halfW, rawCenter.dy + halfH);
      final p1 = face.mapPointToCanvas(topLeftRaw, size);
      final p2 = face.mapPointToCanvas(bottomRightRaw, size);
      final rect = Rect.fromPoints(p1, p2);
      if (rect.width < 6 || rect.height < 6) continue;

      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(6));
      canvas.drawRRect(rrect, fillPaint);
      canvas.drawRRect(rrect, borderPaint);

      // Bilgisayarlı görü köşe ayraçları (corner brackets)
      final cLen = math.min(rect.width, rect.height) * 0.30;
      final corners = Path()
        // Sol üst
        ..moveTo(rect.left, rect.top + cLen)
        ..lineTo(rect.left, rect.top)
        ..lineTo(rect.left + cLen, rect.top)
        // Sağ üst
        ..moveTo(rect.right - cLen, rect.top)
        ..lineTo(rect.right, rect.top)
        ..lineTo(rect.right, rect.top + cLen)
        // Sol alt
        ..moveTo(rect.left, rect.bottom - cLen)
        ..lineTo(rect.left, rect.bottom)
        ..lineTo(rect.left + cLen, rect.bottom)
        // Sağ alt
        ..moveTo(rect.right - cLen, rect.bottom)
        ..lineTo(rect.right, rect.bottom)
        ..lineTo(rect.right, rect.bottom - cLen);
      canvas.drawPath(corners, cornerPaint);

      // Etiket
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10.0,
            fontWeight: FontWeight.w700,
            shadows: [Shadow(color: Colors.black87, blurRadius: 4)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(
          rect.center.dx - tp.width / 2,
          (rect.top - tp.height - 3).clamp(4.0, size.height - tp.height - 4.0),
        ),
      );
    }
  }

  void _drawFaceGuides(Canvas canvas, Size size, FaceMakeupGeometry face) {
    // 468 noktalı 3D Face Mesh aktifse gerçek üçgen tel kafes + derinlik (Z)
    // renkli 468 nokta bulutunu çiz!
    if (face.has3DMesh) {
      final mappedPts = face.mapPointsToCanvas(face.meshPoints2D, size);
      final tri = face.meshTriangleIndices;

      if (tri.length >= 3) {
        final meshPath = Path();
        for (int i = 0; i + 2 < tri.length; i += 3) {
          final a = mappedPts[tri[i]];
          final b = mappedPts[tri[i + 1]];
          final c = mappedPts[tri[i + 2]];
          meshPath
            ..moveTo(a.dx, a.dy)
            ..lineTo(b.dx, b.dy)
            ..lineTo(c.dx, c.dy)
            ..close();
        }
        final wirePaint = Paint()
          ..color = const Color(0xFF7BE8FF).withValues(alpha: 0.32)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.75;
        canvas.drawPath(meshPath, wirePaint);
      }

      // Z derinliğine göre 3D nokta renklendirme (yakın = pembe-altın, uzak = camgöbeği)
      final depths = face.meshDepthZ;
      if (depths.length == mappedPts.length && depths.isNotEmpty) {
        double minZ = depths.first;
        double maxZ = depths.first;
        for (final z in depths) {
          if (z < minZ) minZ = z;
          if (z > maxZ) maxZ = z;
        }
        final span = (maxZ - minZ).abs().clamp(1.0, 10000.0);
        final nearPts = <Offset>[];
        final midPts = <Offset>[];
        final farPts = <Offset>[];
        for (int i = 0; i < mappedPts.length; i++) {
          final norm = (depths[i] - minZ) / span; // 0 = kameraya en yakın
          if (norm < 0.33) {
            nearPts.add(mappedPts[i]);
          } else if (norm < 0.66) {
            midPts.add(mappedPts[i]);
          } else {
            farPts.add(mappedPts[i]);
          }
        }
        final nearPaint = Paint()
          ..color = const Color(0xFFFF88B7).withValues(alpha: 0.92)
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round;
        final midPaint = Paint()
          ..color = const Color(0xFFF6C6A8).withValues(alpha: 0.80)
          ..strokeWidth = 2.1
          ..strokeCap = StrokeCap.round;
        final farPaint = Paint()
          ..color = const Color(0xFF6AE3FF).withValues(alpha: 0.72)
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round;
        if (farPts.isNotEmpty) {
          canvas.drawPoints(ui.PointMode.points, farPts, farPaint);
        }
        if (midPts.isNotEmpty) {
          canvas.drawPoints(ui.PointMode.points, midPts, midPaint);
        }
        if (nearPts.isNotEmpty) {
          canvas.drawPoints(ui.PointMode.points, nearPts, nearPaint);
        }
      } else {
        final dotPaint = Paint()
          ..color = Colors.cyanAccent.withValues(alpha: 0.85)
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round;
        canvas.drawPoints(ui.PointMode.points, mappedPts, dotPaint);
      }
      return;
    }

    final linePaint = Paint()
      ..color = Colors.cyanAccent.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    void drawContour(List<Offset> raw, {bool close = false}) {
      if (raw.length < 2) return;
      final pts = face.mapPointsToCanvas(raw, size);
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (int i = 1; i < pts.length; i++) {
        path.lineTo(pts[i].dx, pts[i].dy);
      }
      if (close) path.close();
      canvas.drawPath(path, linePaint);
    }

    drawContour(face.faceOval, close: true);
    drawContour(face.upperLipTop);
    drawContour(face.lowerLipBottom);
    drawContour(face.leftEye, close: true);
    drawContour(face.rightEye, close: true);
    drawContour(face.leftEyebrowTop);
    drawContour(face.rightEyebrowTop);

    final dotPaint = Paint()..color = Colors.pinkAccent.withValues(alpha: 0.8);
    if (face.leftCheekCenter != null) {
      canvas.drawCircle(
        face.mapPointToCanvas(face.leftCheekCenter!, size),
        4,
        dotPaint,
      );
    }
    if (face.rightCheekCenter != null) {
      canvas.drawCircle(
        face.mapPointToCanvas(face.rightCheekCenter!, size),
        4,
        dotPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant MakeupOverlayPainter oldDelegate) {
    return oldDelegate.frameListenable != frameListenable ||
        oldDelegate.geometry != geometry ||
        oldDelegate.state != state ||
        oldDelegate.ambientSkinColor != ambientSkinColor ||
        oldDelegate.visibilityAlpha != visibilityAlpha;
  }
}
