import 'dart:ui';
import '../models/face_makeup_geometry.dart';

/// Baş sabitken yalnızca mikro titremeyi (sub-pixel jitter) sönümleyen,
/// baş hareket ettiği anda **gecikmesiz (yüksek alpha + sönümlü hız tahmini)**
/// takip sağlayan gerçek zamanlı AR yüz kontur filtresi.
class FaceGeometrySmoother {
  FaceMakeupGeometry? _last;
  Offset? _lastRawCenter;
  Offset? _lastRawLowerLipRel;
  Offset _smoothedVelocity = Offset.zero;
  Offset _smoothedLowerLipVel = Offset.zero;
  int _missedFrames = 0;

  /// Yüz anlık kaybolduğunda makyajın yanıp sönmemesi için kısa koruma süresi.
  static const int _maxGraceFrames = 5;

  /// Yüz kısa süre kaybolduğunda ani kesilme yerine yumuşak görünürlük (0.0 - 1.0).
  double get visibility {
    if (_last == null) return 0.0;
    if (_missedFrames <= 2) return 1.0;
    final fadeProgress = (_missedFrames - 2) / (_maxGraceFrames - 2);
    return (1.0 - fadeProgress).clamp(0.0, 1.0);
  }

  FaceMakeupGeometry? update(FaceMakeupGeometry? current) {
    if (current == null) {
      if (_last != null && _missedFrames < _maxGraceFrames) {
        _missedFrames++;
        // Hareket halinde kısa kayıp olursa yüzü eski yerde dondurmak yerine
        // sönümlenen hızla 1-2 kare yumuşak taşı (gecikme hissini yok eder).
        if (_missedFrames <= 2 && _smoothedVelocity.distance > 0.5) {
          final carry = _smoothedVelocity * 0.40;
          _smoothedVelocity = _smoothedVelocity * 0.40;
          _last = _shiftGeometry(_last!, carry);
          if (_lastRawCenter != null) {
            _lastRawCenter = _lastRawCenter! + carry;
          }
        } else {
          _smoothedVelocity = Offset.zero;
        }
        return _last;
      }
      reset();
      return null;
    }

    _missedFrames = 0;
    final prev = _last;
    final rawCenter = current.boundingBox.center;
    final rawLowerLipRel = _relativeLipCenter(current.lowerLipBottom, rawCenter);
    if (prev == null ||
        prev.imageSize != current.imageSize ||
        prev.isMirrored != current.isMirrored) {
      _last = current;
      _lastRawCenter = rawCenter;
      _lastRawLowerLipRel = rawLowerLipRel;
      _smoothedVelocity = Offset.zero;
      _smoothedLowerLipVel = Offset.zero;
      return current;
    }

    final rawDelta = rawCenter - (_lastRawCenter ?? prev.boundingBox.center);
    _lastRawCenter = rawCenter;

    // Ağız açma/kapama hızını kafa hareketinden bağımsız olarak doğrudan ölç:
    // Kafa sabitken bile alt dudak hareket ettiği anda 0ms gecikmeli kilitlenme!
    Offset rawLowerLipDelta = Offset.zero;
    if (rawLowerLipRel != null && _lastRawLowerLipRel != null) {
      rawLowerLipDelta = rawLowerLipRel - _lastRawLowerLipRel!;
    }
    _lastRawLowerLipRel = rawLowerLipRel;

    final faceWidth = current.boundingBox.width.clamp(20.0, 4000.0);
    final moveRatio = rawDelta.distance / faceWidth;
    final lipDeformRatio = rawLowerLipDelta.distance / faceWidth;
    final yawDelta = (current.headYawDeg - prev.headYawDeg).abs();

    // Hız-duyarlı sıfır gecikmeli kilitlenme (One-Euro benzeri):
    // Baş sabitken hafif mikro titreme sönümlemesi (0.68 / 0.80),
    // baş hareketinde veya ağız açma/kapamada anında 1.0 kilitlenme!
    final speedFactor = (moveRatio * 48.0) + (yawDelta / 5.0);
    final lipSpeedFactor = speedFactor + (lipDeformRatio * 85.0);
    final alpha = (0.68 + speedFactor * 0.32).clamp(0.68, 1.0);
    final lipAlpha = (0.82 + lipSpeedFactor * 0.18).clamp(0.82, 1.0);

    // İleri hız tahmini (kamera + ML Kit çıkarım süresini telafi eder):
    // Hareket başladığı anda devreye girer, yön değişiminde anında terslenir,
    // baş durduğunda anında sıfırlanır.
    if (moveRatio > 0.008) {
      final dot = rawDelta.dx * _smoothedVelocity.dx +
          rawDelta.dy * _smoothedVelocity.dy;
      _smoothedVelocity = dot < 0
          ? rawDelta * 0.75
          : Offset.lerp(_smoothedVelocity, rawDelta, 0.65)!;
    } else {
      _smoothedVelocity = Offset.zero;
    }

    // Alt dudak için ağız açma/kapama yönünde ayrı ileri hız telafisi
    if (lipDeformRatio > 0.004) {
      final dotLip = rawLowerLipDelta.dx * _smoothedLowerLipVel.dx +
          rawLowerLipDelta.dy * _smoothedLowerLipVel.dy;
      _smoothedLowerLipVel = dotLip < 0
          ? rawLowerLipDelta * 0.75
          : Offset.lerp(_smoothedLowerLipVel, rawLowerLipDelta, 0.72)!;
    } else {
      _smoothedLowerLipVel = Offset.zero;
    }

    final maxLeadPx = faceWidth * 0.075;
    Offset leadOffset = _smoothedVelocity * 0.50;
    if (leadOffset.distance > maxLeadPx && leadOffset.distance > 0.001) {
      leadOffset = leadOffset * (maxLeadPx / leadOffset.distance);
    }
    if (moveRatio <= 0.008) {
      leadOffset = Offset.zero;
    }

    final maxLipLeadPx = faceWidth * 0.045;
    Offset lowerLipExtraLead = _smoothedLowerLipVel * 0.45;
    if (lowerLipExtraLead.distance > maxLipLeadPx &&
        lowerLipExtraLead.distance > 0.001) {
      lowerLipExtraLead =
          lowerLipExtraLead * (maxLipLeadPx / lowerLipExtraLead.distance);
    }
    if (lipDeformRatio <= 0.004) {
      lowerLipExtraLead = Offset.zero;
    }

    final delta = current.boundingBox.center - prev.boundingBox.center;
    final lowerLipTotalLead = leadOffset + lowerLipExtraLead;

    final smoothed = FaceMakeupGeometry(
      imageSize: current.imageSize,
      boundingBox:
          Rect.lerp(prev.boundingBox, current.boundingBox, alpha)!.shift(leadOffset),
      upperLipTop: _smoothOrCarry(
        prev.upperLipTop,
        current.upperLipTop,
        lipAlpha,
        delta,
        leadOffset,
      ),
      upperLipBottom: _smoothOrCarry(
        prev.upperLipBottom,
        current.upperLipBottom,
        lipAlpha,
        delta,
        leadOffset,
      ),
      lowerLipTop: _smoothOrCarry(
        prev.lowerLipTop,
        current.lowerLipTop,
        lipAlpha,
        delta,
        lowerLipTotalLead,
      ),
      lowerLipBottom: _smoothOrCarry(
        prev.lowerLipBottom,
        current.lowerLipBottom,
        lipAlpha,
        delta,
        lowerLipTotalLead,
      ),
      leftEye: _smoothOrCarry(
        prev.leftEye,
        current.leftEye,
        lipAlpha,
        delta,
        leadOffset,
      ),
      rightEye: _smoothOrCarry(
        prev.rightEye,
        current.rightEye,
        lipAlpha,
        delta,
        leadOffset,
      ),
      leftEyebrowTop: _smoothOrCarry(
        prev.leftEyebrowTop,
        current.leftEyebrowTop,
        alpha,
        delta,
        leadOffset,
      ),
      leftEyebrowBottom: _smoothOrCarry(
        prev.leftEyebrowBottom,
        current.leftEyebrowBottom,
        alpha,
        delta,
        leadOffset,
      ),
      rightEyebrowTop: _smoothOrCarry(
        prev.rightEyebrowTop,
        current.rightEyebrowTop,
        alpha,
        delta,
        leadOffset,
      ),
      rightEyebrowBottom: _smoothOrCarry(
        prev.rightEyebrowBottom,
        current.rightEyebrowBottom,
        alpha,
        delta,
        leadOffset,
      ),
      leftCheekCenter: _smoothPoint(
        prev.leftCheekCenter,
        current.leftCheekCenter,
        alpha,
        leadOffset,
      ),
      rightCheekCenter: _smoothPoint(
        prev.rightCheekCenter,
        current.rightCheekCenter,
        alpha,
        leadOffset,
      ),
      faceOval: _smoothOrCarry(
        prev.faceOval,
        current.faceOval,
        alpha,
        delta,
        leadOffset,
      ),
      isMirrored: current.isMirrored,
      headYawDeg: _lerpDouble(prev.headYawDeg, current.headYawDeg, lipAlpha),
      headRollDeg: _lerpDouble(prev.headRollDeg, current.headRollDeg, lipAlpha),
      headPitchDeg: _lerpDouble(prev.headPitchDeg, current.headPitchDeg, alpha),
      // Göz kırpma / kapama hızlı olduğu için anlık tepki (0.85)
      leftEyeOpenProb:
          _lerpDouble(prev.leftEyeOpenProb, current.leftEyeOpenProb, 0.85),
      rightEyeOpenProb:
          _lerpDouble(prev.rightEyeOpenProb, current.rightEyeOpenProb, 0.85),
      meshPoints2D: current.meshPoints2D.isEmpty
          ? const []
          : _smoothOrCarry(
              prev.meshPoints2D,
              current.meshPoints2D,
              alpha,
              delta,
              leadOffset,
            ),
      meshDepthZ:
          current.meshDepthZ.isNotEmpty ? current.meshDepthZ : const [],
      meshTriangleIndices: current.meshTriangleIndices.isNotEmpty
          ? current.meshTriangleIndices
          : const [],
      expression: current.expression ?? prev.expression,
    );

    // _last olarak tahminsiz (lead eklenmemiş) gerçek yumuşatılmış konumu saklamak
    // bir sonraki karede geri zıplamayı önler.
    _last = (leadOffset == Offset.zero && lowerLipExtraLead == Offset.zero)
        ? smoothed
        : _shiftGeometry(
            smoothed,
            -leadOffset,
            lowerLipShift: -lowerLipExtraLead,
          );
    return smoothed;
  }

  void reset() {
    _last = null;
    _lastRawCenter = null;
    _lastRawLowerLipRel = null;
    _smoothedVelocity = Offset.zero;
    _smoothedLowerLipVel = Offset.zero;
    _missedFrames = 0;
  }

  static Offset? _relativeLipCenter(List<Offset> lipPoints, Offset faceCenter) {
    if (lipPoints.isEmpty) return null;
    final mid = lipPoints[lipPoints.length ~/ 2];
    return mid - faceCenter;
  }

  static FaceMakeupGeometry _shiftGeometry(
    FaceMakeupGeometry g,
    Offset shift, {
    Offset lowerLipShift = Offset.zero,
  }) {
    List<Offset> shiftList(List<Offset> pts, [Offset extra = Offset.zero]) {
      final total = shift + extra;
      if (total == Offset.zero || pts.isEmpty) return pts;
      return pts.map((p) => p + total).toList(growable: false);
    }

    return FaceMakeupGeometry(
      imageSize: g.imageSize,
      boundingBox: g.boundingBox.shift(shift),
      upperLipTop: shiftList(g.upperLipTop),
      upperLipBottom: shiftList(g.upperLipBottom),
      lowerLipTop: shiftList(g.lowerLipTop, lowerLipShift),
      lowerLipBottom: shiftList(g.lowerLipBottom, lowerLipShift),
      leftEye: shiftList(g.leftEye),
      rightEye: shiftList(g.rightEye),
      leftEyebrowTop: shiftList(g.leftEyebrowTop),
      leftEyebrowBottom: shiftList(g.leftEyebrowBottom),
      rightEyebrowTop: shiftList(g.rightEyebrowTop),
      rightEyebrowBottom: shiftList(g.rightEyebrowBottom),
      leftCheekCenter:
          g.leftCheekCenter != null ? g.leftCheekCenter! + shift : null,
      rightCheekCenter:
          g.rightCheekCenter != null ? g.rightCheekCenter! + shift : null,
      faceOval: shiftList(g.faceOval),
      isMirrored: g.isMirrored,
      headYawDeg: g.headYawDeg,
      headRollDeg: g.headRollDeg,
      headPitchDeg: g.headPitchDeg,
      leftEyeOpenProb: g.leftEyeOpenProb,
      rightEyeOpenProb: g.rightEyeOpenProb,
      meshPoints2D: shiftList(g.meshPoints2D),
      meshDepthZ: g.meshDepthZ,
      meshTriangleIndices: g.meshTriangleIndices,
      expression: g.expression,
    );
  }

  static List<Offset> _smoothOrCarry(
    List<Offset> prev,
    List<Offset> curr,
    double alpha,
    Offset faceDelta,
    Offset leadOffset,
  ) {
    if (curr.length < 3 && prev.length >= 3) {
      final totalShift = faceDelta + leadOffset;
      return prev.map((p) => p + totalShift).toList(growable: false);
    }
    if (prev.length != curr.length || curr.isEmpty) {
      if (leadOffset == Offset.zero || curr.isEmpty) return curr;
      return curr.map((p) => p + leadOffset).toList(growable: false);
    }
    return List<Offset>.generate(
      curr.length,
      (i) => Offset.lerp(prev[i], curr[i], alpha)! + leadOffset,
      growable: false,
    );
  }

  static Offset? _smoothPoint(
    Offset? prev,
    Offset? curr,
    double alpha,
    Offset leadOffset,
  ) {
    if (curr == null) return null;
    if (prev == null) return curr + leadOffset;
    return Offset.lerp(prev, curr, alpha)! + leadOffset;
  }

  static double _lerpDouble(double a, double b, double t) => a + (b - a) * t;
}
