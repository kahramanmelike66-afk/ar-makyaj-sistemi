import 'dart:math' as math;
import 'color_calibration_service.dart';

/// 4 yüz ROI bölgesinden (alın, sol yanak, sağ yanak, çene) çıkarılan
/// AI Cilt Sağlığı ve Doku Dengesi raporu (ton eşitliği, kızarıklık dengesi, ışıltı).
class SkinHealthReport {
  final int overallScore; // 0 - 100
  final int toneEvennessScore; // 0 - 100 (L* standart sapması)
  final int rednessBalanceScore; // 0 - 100 (a* kırmızı eksen dengesi)
  final int radianceScore; // 0 - 100 (aydınlık ve canlılık dengesi)
  final String summaryLabel;
  final String primerAdvice;
  final String concealerAdvice;

  const SkinHealthReport({
    required this.overallScore,
    required this.toneEvennessScore,
    required this.rednessBalanceScore,
    required this.radianceScore,
    required this.summaryLabel,
    required this.primerAdvice,
    required this.concealerAdvice,
  });
}

/// CIE L*a*b* piksel dağılımından (gürültüsüz ROI örnekleri) kızarıklık,
/// ton eşitsizliği ve canlılık skorlarını hesaplayan cihaz içi analiz servisi.
class SkinHealthAnalyzer {
  const SkinHealthAnalyzer._();

  static SkinHealthReport analyzeFromLabSamples(List<LabColor> samples) {
    if (samples.isEmpty) {
      return estimateFromSingleLab(const LabColor(65.0, 10.0, 14.0));
    }
    if (samples.length < 3) {
      return estimateFromSingleLab(samples.first);
    }

    double sumL = 0;
    double sumA = 0;
    double peakA = samples.first.a;
    for (final s in samples) {
      sumL += s.l;
      sumA += s.a;
      if (s.a > peakA) peakA = s.a;
    }
    final meanL = sumL / samples.length;
    final meanA = sumA / samples.length;

    double varL = 0;
    for (final s in samples) {
      final d = s.l - meanL;
      varL += d * d;
    }
    final stdL = math.sqrt(varL / samples.length);

    // 1) Ton Eşitliği: L* standart sapması düşükse daha pürüzsüz ve homojen cilt
    final toneEvenness = (100.0 - stdL * 4.2).round().clamp(48, 98);

    // 2) Kızarıklık Dengesi: a* ortalaması ve lokal kızarıklık zirveleri
    final rednessExcess =
        math.max(0.0, meanA - 11.5) * 3.1 + math.max(0.0, peakA - meanA - 3.5) * 2.6;
    final rednessBalance = (96.0 - rednessExcess).round().clamp(46, 98);

    // 3) Işıltı / Canlılık Dengesi: çok loş veya aşırı parlama olmayan doğal L*
    final distFromIdealL = (meanL - 66.0).abs();
    final radiance = (95.0 - math.max(0.0, distFromIdealL - 10.0) * 1.15)
        .round()
        .clamp(52, 97);

    final overall = ((toneEvenness * 0.38) +
            (rednessBalance * 0.36) +
            (radiance * 0.26))
        .round()
        .clamp(50, 98);

    return _buildReport(
      overall: overall,
      toneEvenness: toneEvenness,
      rednessBalance: rednessBalance,
      radiance: radiance,
    );
  }

  static SkinHealthReport estimateFromSingleLab(LabColor lab) {
    final rednessExcess = math.max(0.0, lab.a - 11.0) * 3.0;
    final rednessBalance = (93.0 - rednessExcess).round().clamp(54, 96);
    final distFromIdealL = (lab.l - 66.0).abs();
    final radiance = (92.0 - math.max(0.0, distFromIdealL - 10.0) * 1.1)
        .round()
        .clamp(58, 96);
    final toneEvenness = 84;
    final overall =
        ((toneEvenness * 0.38) + (rednessBalance * 0.36) + (radiance * 0.26))
            .round()
            .clamp(56, 96);

    return _buildReport(
      overall: overall,
      toneEvenness: toneEvenness,
      rednessBalance: rednessBalance,
      radiance: radiance,
    );
  }

  static SkinHealthReport _buildReport({
    required int overall,
    required int toneEvenness,
    required int rednessBalance,
    required int radiance,
  }) {
    final String summary;
    if (overall >= 88) {
      summary = 'Çok Dengeli & Aydınlık';
    } else if (overall >= 76) {
      summary = 'Sağlıklı & Doğal Doku';
    } else {
      summary = 'Ton Dengeleme Önerilir';
    }

    final String primerAdvice;
    if (rednessBalance < 72) {
      primerAdvice =
          'Kızarıklık eğilimi görüldü: Yanak/burun çevresinde hafif yeşil alt tonlu eşitleyici baz önerilir.';
    } else if (toneEvenness < 74) {
      primerAdvice =
          'Ton farkını yumuşatmak için gözenek küçültücü, saten bitişli ince baz tercih et.';
    } else {
      primerAdvice =
          'Cilt dengen çok iyi: İnce nemlendirici baz ve doğal/saten bitişli hafif fondöten yeterli.';
    }

    final String concealerAdvice;
    if (radiance < 74) {
      concealerAdvice =
          'Göz altında 1 ton aydınlık şeftali/pembe nötralize edici kapatıcı canlılık katar.';
    } else if (rednessBalance < 72) {
      concealerAdvice =
          'Sarı-nötr alt tonlu lokal kapatıcıyı yalnızca kızarık noktalara ince kat uygula.';
    } else {
      concealerAdvice =
          'Teninle birebir veya yarım ton açık doğal kapatıcı yeterli olacaktır.';
    }

    return SkinHealthReport(
      overallScore: overall,
      toneEvennessScore: toneEvenness,
      rednessBalanceScore: rednessBalance,
      radianceScore: radiance,
      summaryLabel: summary,
      primerAdvice: primerAdvice,
      concealerAdvice: concealerAdvice,
    );
  }
}
