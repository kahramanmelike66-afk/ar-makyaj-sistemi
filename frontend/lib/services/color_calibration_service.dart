import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/lighting_simulation.dart';

/// CIE 1931 XYZ (D65 2° standart insan gözü gözlemcisi) üçlü uyarım değerleri.
class XyzColor {
  final double x;
  final double y;
  final double z;

  const XyzColor(this.x, this.y, this.z);
}

/// CIE L*a*b* algısal renk uzayı koordinatları (D65 standart insan gözü modeli).
class LabColor {
  final double l; // Parlaklık: 0..100
  final double a; // Yeşil(-) <-> Kırmızı(+)
  final double b; // Mavi(-) <-> Sarı(+)

  const LabColor(this.l, this.a, this.b);

  /// CIE L*C*h° kroma (doygunluk) değeri.
  double get chroma => math.sqrt(a * a + b * b);

  /// CIE L*C*h° renk tonu açısı (derece, 0..360).
  double get hueDegrees {
    final deg = math.atan2(b, a) * 180.0 / math.pi;
    return deg < 0 ? deg + 360.0 : deg;
  }
}

/// Modern insan algısı renk uzayı OKLab (CIE Lab'daki mavi/kırmızı ton kaymasını
/// düzelten, koni tepkisi tabanlı algısal düzgün uzay).
class OklabColor {
  final double l; // 0..1
  final double a;
  final double b;

  const OklabColor(this.l, this.a, this.b);

  double get chroma => math.sqrt(a * a + b * b);

  double get hueRad => math.atan2(b, a);
}

/// İnsan gözünün algısal renk mekanizmasını (CIE 1931 XYZ -> İnsan Koni LMS
/// Bradford Kromatik Adaptasyonu -> Fiziksel Beer-Lambert/Kubelka-Munk Deri-Pigment
/// Optik Füzyonu -> OKLab/CIE L*C*h° Pointer Gerçek Yüzey Gamut Haritalaması ->
/// CIEDE2000) modelleyen ileri kozmetik renk kalibrasyon servisi.
class ColorCalibrationService {
  const ColorCalibrationService._();

  // D65 referans beyaz noktası (CIE 1931 2° gözlemci)
  static const XyzColor _d65White = XyzColor(0.95047, 1.00000, 1.08883);

  /// sRGB [Color] -> CIE 1931 XYZ (D65).
  static XyzColor srgbToXyz(Color color) {
    final r = _srgbChannelToLinear(color.r);
    final g = _srgbChannelToLinear(color.g);
    final b = _srgbChannelToLinear(color.b);

    return XyzColor(
      r * 0.4124564 + g * 0.3575761 + b * 0.1804375,
      r * 0.2126729 + g * 0.7151522 + b * 0.0721750,
      r * 0.0193339 + g * 0.1191920 + b * 0.9503041,
    );
  }

  /// CIE 1931 XYZ (D65) -> sRGB [Color].
  static Color xyzToSrgb(XyzColor xyz, {double alpha = 1.0}) {
    final lr = xyz.x * 3.2404542 - xyz.y * 1.5371385 - xyz.z * 0.4985314;
    final lg = -xyz.x * 0.9692660 + xyz.y * 1.8760108 + xyz.z * 0.0415560;
    final lb = xyz.x * 0.0556434 - xyz.y * 0.2040259 + xyz.z * 1.0572252;

    return Color.from(
      alpha: alpha.clamp(0.0, 1.0),
      red: _linearToSrgbChannel(lr),
      green: _linearToSrgbChannel(lg),
      blue: _linearToSrgbChannel(lb),
    );
  }

  /// sRGB [Color] -> CIE L*a*b* (D65 gün ışığı referansı).
  static LabColor srgbToLab(Color color) {
    final xyz = srgbToXyz(color);
    final fx = _labF(xyz.x / _d65White.x);
    final fy = _labF(xyz.y / _d65White.y);
    final fz = _labF(xyz.z / _d65White.z);

    return LabColor(
      (116.0 * fy - 16.0).clamp(0.0, 100.0),
      500.0 * (fx - fy),
      200.0 * (fy - fz),
    );
  }

  /// CIE L*a*b* -> sRGB [Color].
  static Color labToSrgb(LabColor lab, {double alpha = 1.0}) {
    final fy = (lab.l + 16.0) / 116.0;
    final fx = lab.a / 500.0 + fy;
    final fz = fy - lab.b / 200.0;

    return xyzToSrgb(
      XyzColor(
        _d65White.x * _labInvF(fx),
        _d65White.y * _labInvF(fy),
        _d65White.z * _labInvF(fz),
      ),
      alpha: alpha,
    );
  }

  /// sRGB [Color] -> OKLab (insan koni tepkisine göre ton kaymasız algısal uzay).
  static OklabColor srgbToOklab(Color color) {
    final r = _srgbChannelToLinear(color.r);
    final g = _srgbChannelToLinear(color.g);
    final b = _srgbChannelToLinear(color.b);

    final l = 0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b;
    final m = 0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b;
    final s = 0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b;

    final lCbrt = _cbrt(l);
    final mCbrt = _cbrt(m);
    final sCbrt = _cbrt(s);

    return OklabColor(
      (0.2104542553 * lCbrt + 0.7936177850 * mCbrt - 0.0040720468 * sCbrt)
          .clamp(0.0, 1.0),
      1.9779984951 * lCbrt - 2.4285922050 * mCbrt + 0.4505937099 * sCbrt,
      0.0259040371 * lCbrt + 0.7827717662 * mCbrt - 0.8086757660 * sCbrt,
    );
  }

  /// OKLab -> sRGB [Color].
  static Color oklabToSrgb(OklabColor ok, {double alpha = 1.0}) {
    final lCbrt = ok.l + 0.3963377774 * ok.a + 0.2158037573 * ok.b;
    final mCbrt = ok.l - 0.1055613458 * ok.a - 0.0638541728 * ok.b;
    final sCbrt = ok.l - 0.0894841775 * ok.a - 1.2914855480 * ok.b;

    final l = lCbrt * lCbrt * lCbrt;
    final m = mCbrt * mCbrt * mCbrt;
    final s = sCbrt * sCbrt * sCbrt;

    final lr = 4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s;
    final lg = -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s;
    final lb = -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s;

    return Color.from(
      alpha: alpha.clamp(0.0, 1.0),
      red: _linearToSrgbChannel(lr),
      green: _linearToSrgbChannel(lg),
      blue: _linearToSrgbChannel(lb),
    );
  }

  /// İnsan gözündeki L, M, S koni hücrelerinin ortam beyaz noktasına uyumunu
  /// (Bradford Chromatic Adaptation Transform) uygular.
  static XyzColor bradfordAdaptXyz({
    required XyzColor xyz,
    required XyzColor sourceWhite,
    required XyzColor targetWhite,
    double degreeOfAdaptation = 1.0,
  }) {
    final d = degreeOfAdaptation.clamp(0.0, 1.0);
    if (d <= 0.001) return xyz;

    final (l, m, s) = _xyzToBradfordLms(xyz);
    final (ls, ms, ss) = _xyzToBradfordLms(sourceWhite);
    final (lt, mt, st) = _xyzToBradfordLms(targetWhite);

    final gainL = 1.0 + d * ((lt / ls.clamp(0.01, 2.0)) - 1.0);
    final gainM = 1.0 + d * ((mt / ms.clamp(0.01, 2.0)) - 1.0);
    final gainS = 1.0 + d * ((st / ss.clamp(0.01, 2.0)) - 1.0);

    return _bradfordLmsToXyz(l * gainL, m * gainM, s * gainS);
  }

  /// İki CIE L*a*b* rengi arasındaki insan gözünün algıladığı gerçek renk farkı
  /// (**CIEDE2000 / ΔE00**). 1.0 altı insan gözüyle ayırt edilemez, < 5.0 çok yakın.
  static double deltaE2000(LabColor lab1, LabColor lab2) {
    final c1 = lab1.chroma;
    final c2 = lab2.chroma;
    final cBar = (c1 + c2) / 2.0;
    final cBar7 = math.pow(cBar, 7).toDouble();
    final g = 0.5 * (1.0 - math.sqrt(cBar7 / (cBar7 + 6103515625.0))); // 25^7

    final a1Prime = (1.0 + g) * lab1.a;
    final a2Prime = (1.0 + g) * lab2.a;
    final c1Prime = math.sqrt(a1Prime * a1Prime + lab1.b * lab1.b);
    final c2Prime = math.sqrt(a2Prime * a2Prime + lab2.b * lab2.b);

    double hueDeg(double b, double aP) {
      if (b == 0 && aP == 0) return 0.0;
      final deg = math.atan2(b, aP) * 180.0 / math.pi;
      return deg < 0 ? deg + 360.0 : deg;
    }

    final h1Prime = hueDeg(lab1.b, a1Prime);
    final h2Prime = hueDeg(lab2.b, a2Prime);

    final dLPrime = lab2.l - lab1.l;
    final dCPrime = c2Prime - c1Prime;

    double dhPrime;
    if (c1Prime * c2Prime == 0) {
      dhPrime = 0.0;
    } else {
      final diff = h2Prime - h1Prime;
      if (diff.abs() <= 180.0) {
        dhPrime = diff;
      } else if (diff > 180.0) {
        dhPrime = diff - 360.0;
      } else {
        dhPrime = diff + 360.0;
      }
    }

    final dHPrime =
        2.0 * math.sqrt(c1Prime * c2Prime) * math.sin((dhPrime * math.pi / 180.0) / 2.0);

    final lBarPrime = (lab1.l + lab2.l) / 2.0;
    final cBarPrime = (c1Prime + c2Prime) / 2.0;

    double hBarPrime;
    if (c1Prime * c2Prime == 0) {
      hBarPrime = h1Prime + h2Prime;
    } else if ((h1Prime - h2Prime).abs() <= 180.0) {
      hBarPrime = (h1Prime + h2Prime) / 2.0;
    } else if (h1Prime + h2Prime < 360.0) {
      hBarPrime = (h1Prime + h2Prime + 360.0) / 2.0;
    } else {
      hBarPrime = (h1Prime + h2Prime - 360.0) / 2.0;
    }

    final t = 1.0 -
        0.17 * math.cos(_degToRad(hBarPrime - 30.0)) +
        0.24 * math.cos(_degToRad(2.0 * hBarPrime)) +
        0.32 * math.cos(_degToRad(3.0 * hBarPrime + 6.0)) -
        0.20 * math.cos(_degToRad(4.0 * hBarPrime - 63.0));

    final l50Sq = (lBarPrime - 50.0) * (lBarPrime - 50.0);
    final sL = 1.0 + (0.015 * l50Sq) / math.sqrt(20.0 + l50Sq);
    final sC = 1.0 + 0.045 * cBarPrime;
    final sH = 1.0 + 0.015 * cBarPrime * t;

    final dTheta =
        30.0 * math.exp(-math.pow((hBarPrime - 275.0) / 25.0, 2.0));
    final cBarPrime7 = math.pow(cBarPrime, 7).toDouble();
    final rC = 2.0 * math.sqrt(cBarPrime7 / (cBarPrime7 + 6103515625.0));
    final rT = -rC * math.sin(_degToRad(2.0 * dTheta));

    final termL = dLPrime / sL;
    final termC = dCPrime / sC;
    final termH = dHPrime / sH;

    return math.sqrt(
      termL * termL + termC * termC + termH * termH + rT * termC * termH,
    );
  }

  /// İki rengi insan algısına uygun OKLab uzayında ton kayması olmadan harmanlar.
  static Color mixInLab(Color a, Color b, double t) {
    final tt = t.clamp(0.0, 1.0);
    final okA = srgbToOklab(a);
    final okB = srgbToOklab(b);
    return oklabToSrgb(
      OklabColor(
        okA.l + (okB.l - okA.l) * tt,
        okA.a + (okB.a - okA.a) * tt,
        okA.b + (okB.b - okA.b) * tt,
      ),
    );
  }

  /// Gerçek fiziksel kozmetik pigmentin insan derisi üzerindeki ışık soğurma
  /// (Beer-Lambert / Kubelka-Munk eksiltici optik yansıma) etkileşimini hesaplar.
  ///
  /// Dijital `srcOver` boyası yerine ışığın yarı saydam pigment katmanından geçip
  /// alttaki gerçek tenden ([ambientSkinColor]) yansıması modellenir; böylece
  /// makyaj "ekrana yapıştırılmış filtre" gibi değil, cildin dokusuyla bütünleşmiş
  /// gerçek kozmetik gibi algılanır.
  static Color fusePigmentWithSkin({
    required Color pigment,
    required Color? ambientSkinColor,
    double skinTransmittance = 0.34,
  }) {
    if (ambientSkinColor == null || skinTransmittance <= 0.001) return pigment;
    final tau = skinTransmittance.clamp(0.0, 0.85);

    final pr = _srgbChannelToLinear(pigment.r);
    final pg = _srgbChannelToLinear(pigment.g);
    final pb = _srgbChannelToLinear(pigment.b);

    final sr = _srgbChannelToLinear(ambientSkinColor.r);
    final sg = _srgbChannelToLinear(ambientSkinColor.g);
    final sb = _srgbChannelToLinear(ambientSkinColor.b);

    // Eksiltici (subtractive) pigment soğurması: ışık tenden yansırken pigment
    // spektrumundan süzülür, üstüne pigmentin kendi yüzey yansıması eklenir.
    double combine(double pLin, double sLin) {
      final filteredSkin = sLin * math.pow(pLin.clamp(0.002, 1.0), 0.72);
      final surfaceScatter = pLin;
      // Normalleştirilmiş yumuşak denge (koyulaşma aşırı çamurlaşmaz)
      final mixed = surfaceScatter * (1.0 - tau) +
          (filteredSkin * 1.22).clamp(0.0, 1.0) * tau;
      return mixed.clamp(0.0, 1.0);
    }

    return Color.from(
      alpha: 1.0,
      red: _linearToSrgbChannel(combine(pr, sr)),
      green: _linearToSrgbChannel(combine(pg, sg)),
      blue: _linearToSrgbChannel(combine(pb, sb)),
    );
  }

  /// Evdeki sarı tungsten ampul (2700K–3200K) kaynaklı aşırı sarı-turuncu renk
  /// kaymasını tespit eder ve Bradford LMS ters kromatik adaptasyonuyla doğal
  /// D65 gün ışığı beyaz dengesine kalibre eder.
  static Color neutralizeYellowBulbCast(
    Color ambientSkinColor, {
    bool enabled = true,
  }) {
    if (!enabled) return ambientSkinColor;
    final lab = srgbToLab(ambientSkinColor);
    // Doğal gün ışığındaki insan teni genelde b* ≈ 10..18 aralığındadır;
    // b* > 18.5 sarı ampul kaymasına işaret eder.
    final excessYellow = (lab.b - 18.0).clamp(0.0, 26.0);
    if (excessYellow <= 0.5) return ambientSkinColor;

    final strength = (excessYellow / 22.0).clamp(0.0, 0.85);
    // Sarı ampulün tahmini beyaz noktası -> D65'e ters Bradford adaptasyonu
    final warmBulbWhite = XyzColor(
      (_d65White.x + 0.14 * strength).clamp(0.95, 1.12),
      1.0,
      (_d65White.z - 0.52 * strength).clamp(0.45, 1.09),
    );
    final correctedXyz = bradfordAdaptXyz(
      xyz: srgbToXyz(ambientSkinColor),
      sourceWhite: warmBulbWhite,
      targetWhite: _d65White,
      degreeOfAdaptation: 0.72,
    );
    return xyzToSrgb(correctedXyz);
  }

  /// Ortam ışığında sarı ampul kayması şiddetini (0.0 .. 1.0) döndürür.
  static double yellowBulbCastLevel(Color? ambientSkinColor) {
    if (ambientSkinColor == null) return 0.0;
    final lab = srgbToLab(ambientSkinColor);
    return ((lab.b - 18.0) / 20.0).clamp(0.0, 1.0);
  }

  /// Bir kozmetik pigmentini insan gözü algısal renk uzayı zincirinden geçirir:
  /// 0. İsteğe bağlı sarı ampul (tungsten) beyaz denge telafisi
  /// 1. Fiziksel deri-pigment optik füzyonu (Kubelka-Munk / Beer-Lambert)
  /// 2. İnsan gözü L-M-S koni Bradford kromatik adaptasyonu
  /// 3. OKLab ton açısı (h°) korumalı Pointer gerçek-yüzey gamut sıkıştırması
  /// 4. Ortam ışığı parlaklık (L*) adaptasyonu
  static Color calibrateCosmeticColor({
    required Color pigment,
    Color? ambientSkinColor,
    double maxChroma = 34.0,
    double ambientLightWeight = 0.40,
    double warmthAdaptation = 0.16,
    bool allowBrighterThanSkin = false,
    double skinTransmittance = 0.28,
    bool autoLightCalibration = true,
  }) {
    final effectiveAmbient = ambientSkinColor != null
        ? neutralizeYellowBulbCast(
            ambientSkinColor,
            enabled: autoLightCalibration,
          )
        : null;
    final skin = effectiveAmbient ?? const Color(0xFFD5A98A);
    final skinLab = srgbToLab(skin);

    // 1) Fiziksel deri-pigment eksiltici yansıma füzyonu (kapatıcı hariç)
    final fused = allowBrighterThanSkin
        ? pigment
        : fusePigmentWithSkin(
            pigment: pigment,
            ambientSkinColor: effectiveAmbient,
            skinTransmittance: skinTransmittance,
          );

    // 2) İnsan konisi (LMS) Bradford kromatik adaptasyonu:
    // Canlı tenin ölçülen beyaz dengesi sapmasına göre ortam ışığına uyum sağlar.
    final fusedXyz = srgbToXyz(fused);
    final sceneWhite = _estimateSceneWhitePoint(skinLab);
    final adaptedXyz = bradfordAdaptXyz(
      xyz: fusedXyz,
      sourceWhite: _d65White,
      targetWhite: sceneWhite,
      degreeOfAdaptation: (warmthAdaptation * 1.35).clamp(0.0, 0.55),
    );
    final adaptedSrgb = xyzToSrgb(adaptedXyz);

    // 3) OKLab (ton kaymasız) + Pointer gerçek yüzey kroma zarfı:
    // Dijital ekran neonlarını fiziksel pigment sınırına yumuşakça çeker.
    final ok = srgbToOklab(adaptedSrgb);
    final labPre = srgbToLab(adaptedSrgb);

    // Pointer gerçek yüzey gamutu parlaklık zarfı: aşırı açık ve koyu tonlarda
    // doğal olarak daha düşük kroma sınırı (fosfor parlaklığını engeller).
    final lightnessBell = (4.0 * ok.l * (1.0 - ok.l)).clamp(0.32, 1.0);
    final okMaxChroma = ((maxChroma / 260.0) * (0.62 + 0.38 * lightnessBell))
        .clamp(0.04, 0.175);

    double okA = ok.a;
    double okB = ok.b;
    final okC = ok.chroma;
    if (okC > 0.0005) {
      final compressedOkC = okMaxChroma * _tanh(okC / (okMaxChroma * 1.12));
      final scale = compressedOkC / okC;
      okA = ok.a * scale;
      okB = ok.b * scale;
    }

    final gamutMapped = oklabToSrgb(OklabColor(ok.l, okA, okB));
    final mappedLab = srgbToLab(gamutMapped);

    // 4) CIE L*a*b* son parlaklık (L*) adaptasyonu + kroma üst emniyeti:
    final deltaAmbientL = (skinLab.l - 62.0).clamp(-30.0, 18.0);
    double adaptedL =
        (mappedLab.l * 0.94 + deltaAmbientL * ambientLightWeight).clamp(8.0, 86.0);
    if (!allowBrighterThanSkin) {
      final ceilingL = (skinLab.l - 3.5).clamp(16.0, 74.0);
      if (adaptedL > ceilingL) {
        adaptedL = ceilingL;
      }
    }

    double finalA = mappedLab.a;
    double finalB = mappedLab.b;
    final finalC = math.sqrt(finalA * finalA + finalB * finalB);
    if (finalC > maxChroma && finalC > 0.001) {
      final k = maxChroma / finalC;
      finalA *= k;
      finalB *= k;
    }

    // Düşük ışıkta insan gözünün Purkinje / Hunt etkisi: loş ortamda renk doygunluğu
    // algısal olarak hafifçe yumuşar.
    if (skinLab.l < 48.0 && labPre.chroma > 8.0) {
      final huntFactor = (0.78 + 0.22 * (skinLab.l / 48.0)).clamp(0.74, 1.0);
      finalA *= huntFactor;
      finalB *= huntFactor;
    }

    return labToSrgb(LabColor(adaptedL, finalA, finalB));
  }

  /// Ruj için dudak iç derinlik gölgesi (dudak birleşim çizgisine doğal 3D derinlik).
  static Color deepenInLab(
    Color color, {
    double deltaL = 9.0,
    double chromaFactor = 0.92,
  }) {
    final lab = srgbToLab(color);
    return labToSrgb(
      LabColor(
        (lab.l - deltaL).clamp(6.0, 92.0),
        lab.a * chromaFactor,
        lab.b * chromaFactor,
      ),
    );
  }

  /// Kalibre edilmiş kozmetik rengine seçili ortam ışığı simülasyonunu
  /// **Bradford LMS koni adaptasyonu** + algısal CIE L*a*b* parlaklık dengesiyle uygular.
  static Color applyLightingSimulation(Color color, LightingMode mode) {
    if (mode == LightingMode.natural) return color;

    // 1) Işık kaynağının gerçek Kelvin beyaz noktasına göre Bradford LMS adaptasyonu
    final targetWhite = _whitePointForLighting(mode);
    final adaptedXyz = bradfordAdaptXyz(
      xyz: srgbToXyz(color),
      sourceWhite: _d65White,
      targetWhite: targetWhite,
      degreeOfAdaptation: 0.62,
    );
    final lab = srgbToLab(xyzToSrgb(adaptedXyz));

    // 2) Ortam aydınlanma şiddetine (L*) ve hafif algısal kaymaya son ayar
    return labToSrgb(
      LabColor(
        (lab.l + mode.labDeltaL).clamp(6.0, 94.0),
        (lab.a + mode.labDeltaA * 0.45).clamp(-80.0, 80.0),
        (lab.b + mode.labDeltaB * 0.45).clamp(-80.0, 80.0),
      ),
    );
  }

  static XyzColor _whitePointForLighting(LightingMode mode) {
    switch (mode) {
      case LightingMode.natural:
        return _d65White;
      case LightingMode.daylight:
        // D55 / 5600K doğal öğlen gün ışığı
        return const XyzColor(0.95682, 1.00000, 0.92149);
      case LightingMode.office:
        // F2 / 4200K soğuk ofis beyaz ışığı (hafif mavi-yeşil floresan kayması)
        return const XyzColor(0.92000, 1.00000, 1.18000);
      case LightingMode.evening:
        // CIE Illuminant A / 2900K sıcak akşam restoran ışığı
        return const XyzColor(1.09850, 1.00000, 0.42500);
      case LightingMode.nightFlash:
        // 6500K net stüdyo flaş ışığı
        return const XyzColor(0.94200, 1.00000, 1.14000);
    }
  }

  static XyzColor _estimateSceneWhitePoint(LabColor skinLab) {
    // Tipik nötr cilt referansı (a≈10, b≈14) üzerinden ortam ışık sıcaklığı kestirimi
    final shiftA = ((skinLab.a - 10.0) / 140.0).clamp(-0.08, 0.09);
    final shiftB = ((skinLab.b - 14.0) / 110.0).clamp(-0.12, 0.14);
    return XyzColor(
      (_d65White.x + shiftA * 0.6 + shiftB * 0.35).clamp(0.82, 1.12),
      1.0,
      (_d65White.z - shiftB * 0.95).clamp(0.72, 1.24),
    );
  }

  static (double, double, double) _xyzToBradfordLms(XyzColor c) {
    final l = 0.8951 * c.x + 0.2664 * c.y - 0.1614 * c.z;
    final m = -0.7502 * c.x + 1.7135 * c.y + 0.0367 * c.z;
    final s = 0.0389 * c.x - 0.0685 * c.y + 1.0296 * c.z;
    return (l, m, s);
  }

  static XyzColor _bradfordLmsToXyz(double l, double m, double s) {
    return XyzColor(
      0.9869929 * l - 0.1470543 * m + 0.1599627 * s,
      0.4323053 * l + 0.5183603 * m + 0.0492912 * s,
      -0.0085287 * l + 0.0400428 * m + 0.9684867 * s,
    );
  }

  static double _srgbChannelToLinear(double c) {
    final v = c.clamp(0.0, 1.0);
    return v <= 0.04045
        ? v / 12.92
        : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  }

  static double _linearToSrgbChannel(double c) {
    final v = c.clamp(0.0, 1.0);
    return v <= 0.0031308
        ? 12.92 * v
        : (1.055 * math.pow(v, 1.0 / 2.4).toDouble() - 0.055).clamp(0.0, 1.0);
  }

  static double _labF(double t) {
    const delta = 6.0 / 29.0;
    const delta3 = delta * delta * delta;
    if (t > delta3) {
      return math.pow(t, 1.0 / 3.0).toDouble();
    }
    return t / (3.0 * delta * delta) + 4.0 / 29.0;
  }

  static double _labInvF(double t) {
    const delta = 6.0 / 29.0;
    if (t > delta) {
      return t * t * t;
    }
    return 3.0 * delta * delta * (t - 4.0 / 29.0);
  }

  static double _cbrt(double x) {
    if (x == 0) return 0;
    return x < 0
        ? -math.pow(-x, 1.0 / 3.0).toDouble()
        : math.pow(x, 1.0 / 3.0).toDouble();
  }

  static double _degToRad(double deg) => deg * math.pi / 180.0;

  static double _tanh(double x) {
    final clamped = x.clamp(-10.0, 10.0);
    final e2x = math.exp(2.0 * clamped);
    return (e2x - 1.0) / (e2x + 1.0);
  }
}
