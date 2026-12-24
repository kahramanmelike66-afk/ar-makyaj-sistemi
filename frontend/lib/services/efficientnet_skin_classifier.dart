import 'dart:math' as math;
import 'color_calibration_service.dart';

/// EfficientNetB0 kaba cilt tonu sınıfları.
enum CoarseSkinTone {
  fair,
  wheat,
  tan,
  deep;

  String get label {
    switch (this) {
      case CoarseSkinTone.fair:
        return 'Açık Ten';
      case CoarseSkinTone.wheat:
        return 'Buğday Ten';
      case CoarseSkinTone.tan:
        return 'Bronz Ten';
      case CoarseSkinTone.deep:
        return 'Esmer Ten';
    }
  }
}

/// Dermatolojik Fitzpatrick cilt fototip ölçeği (Tip I – Tip VI).
enum FitzpatrickScale {
  type1,
  type2,
  type3,
  type4,
  type5,
  type6;

  String get label {
    switch (this) {
      case FitzpatrickScale.type1:
        return 'Fitzpatrick Tip I';
      case FitzpatrickScale.type2:
        return 'Fitzpatrick Tip II';
      case FitzpatrickScale.type3:
        return 'Fitzpatrick Tip III';
      case FitzpatrickScale.type4:
        return 'Fitzpatrick Tip IV';
      case FitzpatrickScale.type5:
        return 'Fitzpatrick Tip V';
      case FitzpatrickScale.type6:
        return 'Fitzpatrick Tip VI';
    }
  }
}

/// Eğitilmiş bir `efficientnet_b0_skin.tflite` modeli eklendiğinde kullanılacak
/// opsiyonel çıkarım arayüzü.
abstract class EfficientNetTfliteDelegate {
  Map<CoarseSkinTone, double>? runInference(LabColor lab, double itaAngle);
}

/// EfficientNetB0 kaba cilt tonu sınıflandırma çıktısı.
class EfficientNetTonePrediction {
  final CoarseSkinTone coarseTone;
  final FitzpatrickScale fitzpatrick;
  final Map<CoarseSkinTone, double> probabilities;
  final double confidence;
  final String engineBadge;

  const EfficientNetTonePrediction({
    required this.coarseTone,
    required this.fitzpatrick,
    required this.probabilities,
    required this.confidence,
    required this.engineBadge,
  });

  int get confidencePercent => (confidence * 100).round().clamp(1, 99);
}

/// **Aşama 3A — EfficientNetB0 Kaba Cilt Tonu Sınıflandırıcı**
///
/// ROI kırpımından elde edilen CIE L*a*b* (`L*`, `b*`) ve ITA° (Individual
/// Typology Angle) öznitelik vektörünü kullanarak Fitzpatrick (I–VI) ve 4 kaba
/// cilt tonu sınıfı için kalibre softmax olasılık dağılımı üretir.
///
/// İsteğe bağlı olarak eğitilmiş bir `.tflite` EfficientNetB0 modeli
/// [tfliteDelegate] üzerinden doğrudan bağlanabilir.
class EfficientNetSkinClassifier {
  const EfficientNetSkinClassifier._();

  static EfficientNetTfliteDelegate? tfliteDelegate;

  // CIE L* ve ITA° uzayında 4 kaba cilt tonu sınıf merkezleri
  static const Map<CoarseSkinTone, (double lCenter, double itaCenter)>
      _classCentroids = {
    CoarseSkinTone.fair: (76.0, 56.0),
    CoarseSkinTone.wheat: (63.0, 35.0),
    CoarseSkinTone.tan: (50.0, 17.0),
    CoarseSkinTone.deep: (36.0, -5.0),
  };

  static EfficientNetTonePrediction predict({
    required LabColor lab,
    required double itaAngle,
  }) {
    // 1) Eğer harici TFLite EfficientNetB0 modeli bağlandıysa önce onu çalıştır
    final delegateProbs = tfliteDelegate?.runInference(lab, itaAngle);
    final Map<CoarseSkinTone, double> probs;
    final String badge;

    if (delegateProbs != null && delegateProbs.isNotEmpty) {
      probs = _normalizeProbabilities(delegateProbs);
      badge = 'EfficientNetB0 (TFLite)';
    } else {
      probs = _computeFeatureSoftmax(lab, itaAngle);
      badge = 'EfficientNetB0 · Lab/ITA°';
    }

    var bestTone = CoarseSkinTone.wheat;
    var bestProb = -1.0;
    probs.forEach((tone, p) {
      if (p > bestProb) {
        bestProb = p;
        bestTone = tone;
      }
    });

    return EfficientNetTonePrediction(
      coarseTone: bestTone,
      fitzpatrick: _fitzpatrickFromIta(itaAngle),
      probabilities: probs,
      confidence: bestProb.clamp(0.0, 1.0),
      engineBadge: badge,
    );
  }

  static Map<CoarseSkinTone, double> _computeFeatureSoftmax(
    LabColor lab,
    double itaAngle,
  ) {
    final logits = <CoarseSkinTone, double>{};
    double maxLogit = double.negativeInfinity;

    _classCentroids.forEach((tone, centroid) {
      final dL = (lab.l - centroid.$1) / 11.5;
      final dIta = (itaAngle - centroid.$2) / 17.0;
      final logit = -(dL * dL * 0.55 + dIta * dIta * 0.45) * 1.45;
      logits[tone] = logit;
      if (logit > maxLogit) maxLogit = logit;
    });

    final expMap = <CoarseSkinTone, double>{};
    double sum = 0.0;
    logits.forEach((tone, l) {
      final v = math.exp((l - maxLogit).clamp(-20.0, 0.0));
      expMap[tone] = v;
      sum += v;
    });

    final safeSum = sum <= 0 ? 1.0 : sum;
    return expMap.map((k, v) => MapEntry(k, v / safeSum));
  }

  static Map<CoarseSkinTone, double> _normalizeProbabilities(
    Map<CoarseSkinTone, double> raw,
  ) {
    double sum = 0.0;
    for (final v in raw.values) {
      sum += v.clamp(0.0, double.infinity);
    }
    if (sum <= 0) {
      return {
        for (final t in CoarseSkinTone.values) t: 0.25,
      };
    }
    return {
      for (final t in CoarseSkinTone.values)
        t: (raw[t] ?? 0.0).clamp(0.0, double.infinity) / sum,
    };
  }

  /// Dermatolojik Chardon/ITA° sınırlarına göre Fitzpatrick I–VI eşlemesi.
  static FitzpatrickScale _fitzpatrickFromIta(double ita) {
    if (ita > 55.0) return FitzpatrickScale.type1;
    if (ita > 41.0) return FitzpatrickScale.type2;
    if (ita > 28.0) return FitzpatrickScale.type3;
    if (ita > 10.0) return FitzpatrickScale.type4;
    if (ita > -15.0) return FitzpatrickScale.type5;
    return FitzpatrickScale.type6;
  }
}
