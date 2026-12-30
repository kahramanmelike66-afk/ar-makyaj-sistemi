import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../models/makeup_category.dart';
import '../models/makeup_palette.dart';
import '../models/makeup_state.dart';
import '../models/seasonal_color_profile.dart';
import '../services/backend_api_service.dart';
import '../services/personal_report_exporter.dart';
import '../services/skin_tone_analyzer.dart';
import '../services/skin_tone_recommender.dart';
import '../theme/app_theme.dart';

/// Üst çubuktaki cilt tonu etiketine dokunulunca açılan görsel CIE L*a*b* + ITA°
/// Cilt Alt Tonu Analiz Raporu ve online kozmetik alışveriş rehberi.
class CiltTonuOneriSayfasi extends StatefulWidget {
  final MakeupState state;
  final ValueChanged<MakeupPreset> onApplyPreset;
  final void Function(MakeupCategory category, Color color) onApplySingleColor;
  final VoidCallback? onOpenContrastColor;
  final void Function(String label, SkinToneResult result)? onSelectDemoTone;

  const CiltTonuOneriSayfasi({
    super.key,
    required this.state,
    required this.onApplyPreset,
    required this.onApplySingleColor,
    this.onOpenContrastColor,
    this.onSelectDemoTone,
  });

  @override
  State<CiltTonuOneriSayfasi> createState() => _CiltTonuOneriSayfasiState();
}

class _CiltTonuOneriSayfasiState extends State<CiltTonuOneriSayfasi> {
  late String _aktifEtiket;
  SkinToneResult? _aktifSonuc;
  bool _isAnalyzingPhoto = false;
  String? _backendAnalysisBadge;
  final ImagePicker _picker = ImagePicker();

  static const List<String> _ornekTonlar = [
    'Açık Ten · Soğuk Alt Ton',
    'Buğday Ten · Sıcak Alt Ton',
    'Buğday Ten · Zeytin Alt Ton',
    'Esmer Ten · Sıcak Alt Ton',
  ];

  @override
  void initState() {
    super.initState();
    _aktifEtiket = widget.state.skinToneLabel;
    _aktifSonuc = widget.state.skinAnalysis;
  }

  Future<void> _analyzePhotoWithBackend() async {
    if (_isAnalyzingPhoto) return;
    setState(() => _isAnalyzingPhoto = true);
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 960,
        maxHeight: 960,
        imageQuality: 88,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final res = await BackendApiService.analyzeCielabBase64(
        imageBytes: bytes,
        includeMesh: true,
      );
      if (!mounted) return;
      if (!res.ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Fotoğrafta yeterli cilt bölgesi algılanamadı.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      final lab = res.afterLab ?? res.beforeLab;
      if (lab == null) return;
      final analyzed = SkinToneAnalyzer.fromBackendLab(
        lab: lab,
        backendUndertone: res.undertone,
      );
      final badge = res.fromLiveBackend
          ? (res.meshPointCount > 0
              ? 'Python Backend Canlı · ${res.meshPointCount} Mesh Noktası'
              : 'Python Backend Canlı · OpenCV CIE L*a*b*')
          : 'Yerel CIE L*a*b* Yedek (Sunucu Kapalı)';

      setState(() {
        _aktifEtiket = analyzed.displayLabel;
        _aktifSonuc = analyzed;
        _backendAnalysisBadge = badge;
      });
      widget.onSelectDemoTone?.call(analyzed.displayLabel, analyzed);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$badge: ${analyzed.displayLabel}'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Fotoğraf seçilemedi veya analiz tamamlanamadı.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isAnalyzingPhoto = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sonuc = _aktifSonuc ?? SkinToneAnalyzer.sampleForLabel(_aktifEtiket);
    final canliVeriVar = _aktifSonuc != null;
    final oneri = SkinToneRecommender.recommendForLabel(_aktifEtiket);
    final mevsim = sonuc.seasonalProfile;
    final armocromia12 = sonuc.armocromia12;
    final health = sonuc.effectiveHealthReport;
    final contrast = sonuc.effectiveContrastReport;

    final lightColor = switch (sonuc.lightingQuality) {
      LightingQuality.ideal => Colors.greenAccent,
      LightingQuality.tooDim => Colors.amberAccent,
      LightingQuality.tooBright => Colors.orangeAccent,
    };

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.86,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(
            top: BorderSide(color: AppTheme.borderSubtle),
          ),
        ),
        child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Üst tutamaç çizgisi
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),

              // Başlık + Canlı Ten Rengi Halkası
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: sonuc.averageSkinColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.roseGold, width: 2.5),
                      boxShadow: [
                        BoxShadow(
                          color: sonuc.averageSkinColor.withValues(alpha: 0.45),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                    child: canliVeriVar
                        ? null
                        : const Icon(
                            Icons.auto_awesome_rounded,
                            color: Colors.white70,
                            size: 22,
                          ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Cilt Tonu Analizi & Öneri',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _aktifEtiket,
                          style: const TextStyle(
                            color: AppTheme.roseGold,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            _KucukRozet(
                              icon: Icons.spa_outlined,
                              text: sonuc.seasonType,
                              color: AppTheme.roseGold,
                            ),
                            _KucukRozet(
                              icon: Icons.wb_sunny_outlined,
                              text: sonuc.lightingQuality.label,
                              color: lightColor,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Soğuk ↔ Nötr ↔ Sıcak Alt Ton Görsel Skala Çubuğu + CIE Lab Verileri
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppTheme.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Alt Ton Skalası',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Flexible(
                          child: Text(
                            _backendAnalysisBadge ??
                                (canliVeriVar
                                    ? 'Canlı 4-Bölge Ölçümü'
                                    : 'Örnek Profil'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _backendAnalysisBadge != null
                                  ? (_backendAnalysisBadge!.contains('Canlı')
                                      ? Colors.greenAccent
                                      : Colors.amberAccent)
                                  : Colors.white54,
                              fontSize: 10.5,
                              fontWeight: _backendAnalysisBadge != null
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _AltTonSkalasi(warmthScore: sonuc.warmthScore),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _MetrikKutusu(
                          label: 'L*',
                          value: sonuc.labColor.l.toStringAsFixed(1),
                        ),
                        _MetrikKutusu(
                          label: 'a*',
                          value: sonuc.labColor.a.toStringAsFixed(1),
                        ),
                        _MetrikKutusu(
                          label: 'b*',
                          value: sonuc.labColor.b.toStringAsFixed(1),
                        ),
                        _MetrikKutusu(
                          label: 'ITA°',
                          value: '${sonuc.itaAngle.round()}°',
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.roseGold,
                          side: BorderSide(
                            color: AppTheme.roseGold.withValues(alpha: 0.45),
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed:
                            _isAnalyzingPhoto ? null : _analyzePhotoWithBackend,
                        icon: _isAnalyzingPhoto
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppTheme.roseGold,
                                ),
                              )
                            : const Icon(
                                Icons.photo_camera_back_outlined,
                                size: 17,
                              ),
                        label: Text(
                          _isAnalyzingPhoto
                              ? 'CIE L*a*b* Analiz Ediliyor...'
                              : 'Fotoğrafla Python CIE L*a*b* Analizi',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 4 Mevsim Renk Tipi Kartı (Cool Summer / Warm Autumn / Warm Spring / Cool Winter)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.roseAccent.withValues(alpha: 0.16),
                      AppTheme.surfaceElevated,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppTheme.roseGold.withValues(alpha: 0.38),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          mevsim.season.icon,
                          color: AppTheme.roseGold,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '4 Mevsim Tipin: ${mevsim.displayTitle}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13.8,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // 4 Mevsim göstergesi (Spring / Summer / Autumn / Winter)
                    Row(
                      children: SeasonalColorAnalyzer.fourMainSeasons.map((s) {
                        final isCurrent = s.season == mevsim.season;
                        return Expanded(
                          child: Container(
                            margin: const EdgeInsets.only(right: 4),
                            padding: const EdgeInsets.symmetric(
                              vertical: 5,
                              horizontal: 3,
                            ),
                            decoration: BoxDecoration(
                              color: isCurrent
                                  ? AppTheme.roseAccent
                                  : Colors.white.withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isCurrent
                                    ? AppTheme.roseGold
                                    : Colors.white12,
                              ),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  s.internationalName.split(' ').last,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: isCurrent
                                        ? Colors.white
                                        : Colors.white60,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  s.season.turkishName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: isCurrent
                                        ? Colors.white70
                                        : Colors.white38,
                                    fontSize: 9,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      mevsim.description,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Kişisel Mevsim Paletin',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'Takı: ${mevsim.metalHarmony}',
                          style: const TextStyle(
                            color: AppTheme.roseGold,
                            fontSize: 10.8,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: mevsim.bestPalette
                          .map(
                            (sw) => Expanded(
                              child: Column(
                                children: [
                                  Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: sw.color,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white54,
                                        width: 1.4,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    sw.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 9.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'Uzak Durulacak:',
                          style: TextStyle(
                            color: Colors.white60,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        ...mevsim.avoidPalette.map(
                          (sw) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: sw.color,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  sw.name,
                                  style: const TextStyle(
                                    color: Colors.white60,
                                    fontSize: 9.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Alt ton açıklaması
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      oneri.title,
                      style: const TextStyle(
                        color: AppTheme.roseGold,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      oneri.summary,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Online alışveriş için önerilen 6 ürün
              const Text(
                'Sana En Çok Yakışan Tonlar (Dokun & Yüzünde Dene)',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: _OnerilenRenkKarti(
                      kategori: 'Fondöten',
                      secenek: oneri.recommendedFoundation,
                      onTap: () {
                        widget.onApplySingleColor(
                          MakeupCategory.foundation,
                          oneri.recommendedFoundation.color,
                        );
                        Navigator.of(context).pop();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _OnerilenRenkKarti(
                      kategori: 'Kapatıcı',
                      secenek: oneri.recommendedConcealer,
                      onTap: () {
                        widget.onApplySingleColor(
                          MakeupCategory.concealer,
                          oneri.recommendedConcealer.color,
                        );
                        Navigator.of(context).pop();
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _OnerilenRenkKarti(
                      kategori: 'Ruj',
                      secenek: oneri.recommendedLip,
                      onTap: () {
                        widget.onApplySingleColor(
                          MakeupCategory.lip,
                          oneri.recommendedLip.color,
                        );
                        Navigator.of(context).pop();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _OnerilenRenkKarti(
                      kategori: 'Allık',
                      secenek: oneri.recommendedBlush,
                      onTap: () {
                        widget.onApplySingleColor(
                          MakeupCategory.blush,
                          oneri.recommendedBlush.color,
                        );
                        Navigator.of(context).pop();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _OnerilenRenkKarti(
                      kategori: 'Göz Farı',
                      secenek: oneri.recommendedEyeshadow,
                      onTap: () {
                        widget.onApplySingleColor(
                          MakeupCategory.eyeshadow,
                          oneri.recommendedEyeshadow.color,
                        );
                        Navigator.of(context).pop();
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // Kaçınılması gereken tonlar ipucu
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.amber.withValues(alpha: 0.28),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      color: Colors.amberAccent,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Alışveriş İpucu: ${oneri.avoidTip}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 12 Mevsim Armocromia Alt Tipi Kartı
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppTheme.roseGold.withValues(alpha: 0.36),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.auto_awesome_mosaic_outlined,
                          color: AppTheme.roseGold,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '12 Mevsim Armocromia: ${armocromia12.displayTitle}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13.2,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _KucukRozet(
                          icon: Icons.contrast_rounded,
                          text: 'Kontrast: ${armocromia12.contrastLevel}',
                          color: AppTheme.roseGold,
                        ),
                        _KucukRozet(
                          icon: Icons.blur_circular_rounded,
                          text: armocromia12.chromaLevel,
                          color: Colors.cyanAccent,
                        ),
                        _KucukRozet(
                          icon: Icons.diamond_outlined,
                          text: armocromia12.bestMetals,
                          color: Colors.amberAccent,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      armocromia12.stylingTip,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11.8,
                        height: 1.38,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: armocromia12.signatureColors
                          .map(
                            (sw) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.background.withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(10),
                                border:
                                    Border.all(color: AppTheme.borderSubtle),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 11,
                                    height: 11,
                                    decoration: BoxDecoration(
                                      color: sw.color,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    sw.name,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 10.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList(growable: false),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // AI Cilt Sağlığı & Doku Skoru Kartı
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.greenAccent.withValues(alpha: 0.30),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.health_and_safety_outlined,
                          color: Colors.greenAccent,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'AI Cilt Sağlığı: ${health.overallScore}/100',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          health.summaryLabel,
                          style: const TextStyle(
                            color: Colors.greenAccent,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _CiltSkorCubugu(
                      label: 'Ton Eşitliği',
                      score: health.toneEvennessScore,
                    ),
                    const SizedBox(height: 6),
                    _CiltSkorCubugu(
                      label: 'Kızarıklık Dengesi',
                      score: health.rednessBalanceScore,
                    ),
                    const SizedBox(height: 6),
                    _CiltSkorCubugu(
                      label: 'Işıltı & Canlılık',
                      score: health.radianceScore,
                    ),
                    const SizedBox(height: 9),
                    Text(
                      'Baz: ${health.primerAdvice}\nKapatıcı: ${health.concealerAdvice}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11.4,
                        height: 1.38,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Kişisel Kontrast Rengin & Yüz Kontrastı Özeti
              InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: widget.onOpenContrastColor,
                child: Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppTheme.roseGold.withValues(alpha: 0.36),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: contrast.primaryContrast.color,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white70, width: 1.8),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Kontrast Rengin: ${contrast.primaryContrast.name}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${contrast.level.title} (ΔL* ${contrast.deltaL.toStringAsFixed(1)}) · ${contrast.primaryContrast.hexCode}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppTheme.roseGold,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ...contrast.splitContrasts.map(
                        (s) => Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: Container(
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                              color: s.color,
                              shape: BoxShape.circle,
                              border:
                                  Border.all(color: Colors.white54, width: 1),
                            ),
                          ),
                        ),
                      ),
                      if (widget.onOpenContrastColor != null)
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppTheme.roseGold,
                        ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Önerilen tam stili uygula
              FilledButton.icon(
                onPressed: () {
                  widget.onApplyPreset(oneri.recommendedPreset);
                  Navigator.of(context).pop();
                },
                icon: const Icon(Icons.check_circle_outline_rounded),
                label: Text(
                  'Önerilen Stili Uygula: ${oneri.recommendedPreset.name}',
                ),
              ),

              const SizedBox(height: 8),

              // Kişisel Analiz Raporu Oluştur & Kopyala (HTML + Metin)
              OutlinedButton.icon(
                onPressed: () async {
                  final textReport = PersonalReportExporter.buildTextReport(
                    skinResult: sonuc,
                    state: widget.state,
                    faceShape: widget.state.faceShapeResult,
                  );
                  await Clipboard.setData(ClipboardData(text: textReport));
                  final savedPath =
                      await PersonalReportExporter.saveHtmlReportToDisk(
                    skinResult: sonuc,
                    state: widget.state,
                    faceShape: widget.state.faceShapeResult,
                  );
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        savedPath != null
                            ? 'Kişisel Analiz Raporu kopyalandı ve HTML olarak kaydedildi!'
                            : 'Kişisel Analiz Raporu panoya kopyalandı!',
                      ),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                icon: const Icon(Icons.description_outlined, size: 18),
                label: const Text('Kişisel Analiz Raporu Oluştur & Kopyala'),
              ),

              const SizedBox(height: 16),

              // Farklı cilt alt tonlarını incele
              const Text(
                'Farklı Alt Ton Profillerini Karşılaştır',
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: _ornekTonlar.map((ton) {
                  final secili = _aktifEtiket == ton;
                  return ChoiceChip(
                    label: Text(
                      ton,
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    selected: secili,
                    selectedColor: AppTheme.roseAccent,
                    backgroundColor: AppTheme.surfaceElevated,
                    onSelected: (_) {
                      final sample = SkinToneAnalyzer.sampleForLabel(ton);
                      setState(() {
                        _aktifEtiket = ton;
                        _aktifSonuc = sample;
                      });
                      widget.onSelectDemoTone?.call(ton, sample);
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }
}

class _CiltSkorCubugu extends StatelessWidget {
  final String label;
  final int score;

  const _CiltSkorCubugu({required this.label, required this.score});

  @override
  Widget build(BuildContext context) {
    final ratio = (score / 100.0).clamp(0.0, 1.0);
    final barColor = score >= 82
        ? Colors.greenAccent
        : (score >= 70 ? AppTheme.roseGold : Colors.amberAccent);

    return Row(
      children: [
        SizedBox(
          width: 112,
          child: Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 11.2),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 7,
              backgroundColor: Colors.white12,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 30,
          child: Text(
            '$score',
            textAlign: TextAlign.right,
            style: TextStyle(
              color: barColor,
              fontSize: 11.2,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _AltTonSkalasi extends StatelessWidget {
  final double warmthScore; // -1.0 .. +1.0

  const _AltTonSkalasi({required this.warmthScore});

  @override
  Widget build(BuildContext context) {
    final ratio = ((warmthScore.clamp(-1.0, 1.0) + 1.0) / 2.0).clamp(0.04, 0.96);

    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final markerX = constraints.maxWidth * ratio;
            return SizedBox(
              height: 22,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    height: 8,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFFD88CA8), // Soğuk Pembe
                          Color(0xFFDDC0A9), // Nötr Bej
                          Color(0xFFD99A5B), // Sıcak Altın
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: (markerX - 9).clamp(0.0, constraints.maxWidth - 18),
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppTheme.roseAccent,
                          width: 3,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.roseAccent.withValues(alpha: 0.6),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 4),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Soğuk', style: TextStyle(color: Colors.white60, fontSize: 10.5)),
            Text('Nötr', style: TextStyle(color: Colors.white60, fontSize: 10.5)),
            Text('Sıcak', style: TextStyle(color: Colors.white60, fontSize: 10.5)),
          ],
        ),
      ],
    );
  }
}

class _MetrikKutusu extends StatelessWidget {
  final String label;
  final String value;

  const _MetrikKutusu({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(color: AppTheme.roseGold, fontSize: 10),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _KucukRozet extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _KucukRozet({
    required this.icon,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _OnerilenRenkKarti extends StatelessWidget {
  final String kategori;
  final MakeupColorOption secenek;
  final VoidCallback onTap;

  const _OnerilenRenkKarti({
    required this.kategori,
    required this.secenek,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surfaceElevated,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.borderSubtle),
          ),
          child: Column(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: secenek.color,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white54, width: 1.4),
                ),
                child: Center(
                  child: Text(
                    secenek.code,
                    style: TextStyle(
                      color: secenek.color.computeLuminance() > 0.55
                          ? Colors.black87
                          : Colors.white,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                kategori,
                style: const TextStyle(
                  color: AppTheme.roseGold,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                secenek.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
