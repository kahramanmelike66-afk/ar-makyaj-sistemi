import 'dart:math' as math;
import 'color_calibration_service.dart';

/// Subtone Engine (Alt Ton Motoru) sınıfları.
enum SubtoneClass {
  cool,
  neutral,
  warm,
  olive;

  String get label {
    switch (this) {
      case SubtoneClass.cool:
        return 'Soğuk Alt Ton';
      case SubtoneClass.neutral:
        return 'Nötr Alt Ton';
      case SubtoneClass.warm:
        return 'Sıcak Alt Ton';
      case SubtoneClass.olive:
        return 'Zeytin Alt Ton';
    }
  }

  String get shortLabel {
    switch (this) {
      case SubtoneClass.cool:
        return 'Soğuk';
      case SubtoneClass.neutral:
        return 'Nötr';
      case SubtoneClass.warm:
        return 'Sıcak';
      case SubtoneClass.olive:
        return 'Zeytin';
    }
  }
}

/// Subtone Engine analiz çıktısı.
class SubtonePrediction {
  final SubtoneClass primary;
  final Map<SubtoneClass, double> probabilities;
  final double confidence;
  final double chroma;
  final double hueDegrees;
  final String reasoning;

  const SubtonePrediction({
    required this.primary,
    required this.probabilities,
    required this.confidence,
    required this.chroma,
    required this.hueDegrees,
    required this.reasoning,
  });

  int get confidencePercent => (confidence * 100).round().clamp(1, 99);
}

/// **Aşama 3B — Subtone Engine (Alt Ton Motoru)**
///
/// ROI bölgesinden dönüştürülen CIE L*a*b* (`a*`: pembe-kırmızı ↔ yeşil-zeytin,
/// `b*`: sarı-altın ↔ mavi-soğuk) ve L*C*h° renk tonu açısı (`h°`) değerlerinden
/// kullanıcının gerçek alt tonunu ve olasılık dağılımını çıkarır.
class SubtoneEngine {
  const SubtoneEngine._();

  static SubtonePrediction analyze(LabColor lab) {
    final a = lab.a;
    final b = lab.b;
    final hue = lab.hueDegrees;
    final chroma = lab.chroma;

    // 4 alt ton sınıfının CIE (a*, b*) uzayındaki kalibre puanları
    // - Soğuk: düşük b* (<= 11) ve görece yüksek pembe a*
    // - Sıcak: belirgin altın/sarı b* (>= 17) ve dengeli sıcak a*
    // - Zeytin: sarı-yeşil eğilim (yüksek b* >= 13, düşük kırmızı a* <= 6.5)
    // - Nötr: dengeli orta bölge (a* ≈ 9..13, b* ≈ 11..16.5)
    double distScore(double da, double db, double scaleA, double scaleB) {
      final na = da / scaleA;
      final nb = db / scaleB;
      return -(na * na + nb * nb) * 1.15;
    }

    final rawLogits = <SubtoneClass, double>{
      SubtoneClass.cool: distScore(a - 12.5, b - 7.5, 5.2, 5.0),
      SubtoneClass.neutral: distScore(a - 10.5, b - 13.5, 4.5, 4.2),
      SubtoneClass.warm: distScore(a - 11.0, b - 21.5, 5.5, 5.6),
      SubtoneClass.olive: distScore(a - 3.8, b - 17.5, 3.6, 5.8),
    };

    // Keskin karar sınırlarıyla uyumlu ince ek önyargı (SkinToneAnalyzer tutarlılığı)
    if (b >= 13.0 && a <= 6.5) {
      rawLogits[SubtoneClass.olive] = rawLogits[SubtoneClass.olive]! + 1.35;
    } else if (b - a >= 6.0 || b >= 19.0) {
      rawLogits[SubtoneClass.warm] = rawLogits[SubtoneClass.warm]! + 1.10;
    } else if (b <= 10.5 || (a - b >= 2.0 && b < 13.5)) {
      rawLogits[SubtoneClass.cool] = rawLogits[SubtoneClass.cool]! + 1.10;
    } else {
      rawLogits[SubtoneClass.neutral] = rawLogits[SubtoneClass.neutral]! + 0.85;
    }

    double maxLogit = double.negativeInfinity;
    for (final v in rawLogits.values) {
      if (v > maxLogit) maxLogit = v;
    }

    final expMap = <SubtoneClass, double>{};
    double sum = 0.0;
    rawLogits.forEach((cls, logit) {
      final e = math.exp((logit - maxLogit).clamp(-20.0, 0.0));
      expMap[cls] = e;
      sum += e;
    });

    final safeSum = sum <= 0 ? 1.0 : sum;
    final probs = expMap.map((k, v) => MapEntry(k, v / safeSum));

    var primary = SubtoneClass.neutral;
    var bestProb = -1.0;
    probs.forEach((cls, p) {
      if (p > bestProb) {
        bestProb = p;
        primary = cls;
      }
    });

    final reasoning = _buildReasoning(primary, lab, hue);

    return SubtonePrediction(
      primary: primary,
      probabilities: probs,
      confidence: bestProb.clamp(0.0, 1.0),
      chroma: chroma,
      hueDegrees: hue,
      reasoning: reasoning,
    );
  }

  static String _buildReasoning(SubtoneClass primary, LabColor lab, double hue) {
    final aStr = lab.a.toStringAsFixed(1);
    final bStr = lab.b.toStringAsFixed(1);
    final hStr = hue.toStringAsFixed(0);
    switch (primary) {
      case SubtoneClass.cool:
        return 'Pembe-kırmızı bileşen (a*=$aStr) sarı bileşene (b*=$bStr) göre baskın; h°=$hStr° soğuk pembe/gül pigmentleriyle yüksek uyum verir.';
      case SubtoneClass.warm:
        return 'Altın-sarı bileşen (b*=$bStr, h°=$hStr°) belirgin; şeftali, mercan, bronz ve sıcak kiremit tonları cildi canlandırır.';
      case SubtoneClass.olive:
        return 'Düşük kırmızı (a*=$aStr) ve yüksek sarı-yeşil (b*=$bStr, h°=$hStr°) profili zeytin alt tonu gösterir; toprak, zeytin ve mürdüm tonları idealdir.';
      case SubtoneClass.neutral:
        return 'Kırmızı (a*=$aStr) ve sarı (b*=$bStr, h°=$hStr°) bileşenleri dengeli; hem soğuk gül hem sıcak şeftali paletleri doğal durur.';
    }
  }
}
