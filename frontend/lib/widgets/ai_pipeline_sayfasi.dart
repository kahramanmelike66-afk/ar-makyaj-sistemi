import 'package:material_ui/material_ui.dart';
import '../models/ai_pipeline_report.dart';
import '../models/makeup_state.dart';
import '../models/psgan_transfer_models.dart';
import '../models/seasonal_color_profile.dart';
import '../services/efficientnet_skin_classifier.dart';
import '../services/subtone_engine.dart';
import '../theme/app_theme.dart';

/// Bitirme sunumu vaadini canlı olarak adım adım gösteren 4 Aşamalı AI Hattı:
/// 1. ROI (Yüz Bölgesi Seçimi)
/// 2. CIE L*a*b* Algısal Renk Uzayı Dönüşümü
/// 3. EfficientNetB0 (Kaba Ton) + Subtone Engine (Alt Ton Motoru)
/// 4. PSGAN AR Makyaj Aktarımı
class AiPipelineSayfasi extends StatelessWidget {
  final MakeupState state;
  final PsganMakeupStyle? activePsganStyle;
  final VoidCallback onToggleRoiOverlay;
  final ValueChanged<PsganMakeupStyle> onApplyPsganRecommended;
  final VoidCallback onOpenFullPsganStudio;

  const AiPipelineSayfasi({
    super.key,
    required this.state,
    this.activePsganStyle,
    required this.onToggleRoiOverlay,
    required this.onApplyPsganRecommended,
    required this.onOpenFullPsganStudio,
  });

  @override
  Widget build(BuildContext context) {
    final report = AiPipelineReport.fromState(
      state,
      activePsganStyle: activePsganStyle,
    );
    final seasonal = SeasonalColorAnalyzer.classify(
      lab: report.labColor,
      undertone: report.subtone.primary.label,
      luminance: report.sampledSkinColor.computeLuminance() * 255.0,
    );
    final hexColor =
        '#${report.sampledSkinColor.toARGB32().toRadixString(16).substring(2).toUpperCase()}';

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: AppTheme.roseGold.withValues(alpha: 0.38)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 14, 10),
              child: Row(
                children: [
                  const Icon(
                    Icons.account_tree_outlined,
                    color: AppTheme.roseGold,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '4 Aşamalı AI Hattı',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'ROI → CIE L*a*b* → EfficientNetB0 + Subtone → PSGAN',
                          style: TextStyle(
                            color: AppTheme.roseGold,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: Colors.white70),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Canlı ROI Kutuları Aç/Kapat Düğmesi
                    OutlinedButton.icon(
                      onPressed: () {
                        onToggleRoiOverlay();
                        Navigator.of(context).pop();
                      },
                      icon: Icon(
                        state.showRoiOverlay
                            ? Icons.crop_free_rounded
                            : Icons.center_focus_strong_rounded,
                        color: const Color(0xFF34D399),
                      ),
                      label: Text(
                        state.showRoiOverlay
                            ? 'Kameradaki Canlı ROI Kutularını Gizle'
                            : 'Kamerada 4 Canlı ROI Bölgesini Göster',
                      ),
                    ),

                    const SizedBox(height: 14),

                    // AŞAMA 1: ROI (Region of Interest)
                    _AsamaKarti(
                      stepNumber: '1',
                      title: 'ROI · Yüz Bölgesi Seçimi',
                      badge: report.isLiveCameraData
                          ? 'Canlı Örnekleme'
                          : 'Örnek Profil',
                      badgeColor: report.isLiveCameraData
                          ? Colors.greenAccent
                          : Colors.amberAccent,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: report.sampledSkinColor,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppTheme.roseGold,
                                    width: 2,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Göz, kaş, dudak ve saç dışarıda bırakılarak 4 temiz cilt bölgesinden ortalama renk ($hexColor) çıkarıldı.',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                    height: 1.38,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: report.roiZones
                                .map(
                                  (z) => Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF34D399)
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: const Color(0xFF34D399)
                                            .withValues(alpha: 0.4),
                                      ),
                                    ),
                                    child: Text(
                                      z,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // AŞAMA 2: CIE L*a*b* Renk Uzayı
                    _AsamaKarti(
                      stepNumber: '2',
                      title: 'CIE L*a*b* Algısal Renk Uzayı',
                      badge: 'D65 İnsan Gözü',
                      badgeColor: Colors.cyanAccent,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'ROI pikselleri sRGB → CIE XYZ → CIE L*a*b* uzayına dönüştürülerek ışık parlaklığı ile renk pigmenti ayrıştırıldı.',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              height: 1.38,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              _MetrikKutusu(
                                label: 'L* (Parlaklık)',
                                value: report.labColor.l.toStringAsFixed(1),
                              ),
                              const SizedBox(width: 6),
                              _MetrikKutusu(
                                label: 'a* (Pembe/Yeşil)',
                                value: report.labColor.a.toStringAsFixed(1),
                              ),
                              const SizedBox(width: 6),
                              _MetrikKutusu(
                                label: 'b* (Sarı/Mavi)',
                                value: report.labColor.b.toStringAsFixed(1),
                              ),
                              const SizedBox(width: 6),
                              _MetrikKutusu(
                                label: 'ITA°',
                                value: '${report.itaAngle.toStringAsFixed(0)}°',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // AŞAMA 3: EfficientNetB0 + Subtone Engine
                    _AsamaKarti(
                      stepNumber: '3',
                      title: 'EfficientNetB0 + Subtone Engine',
                      badge:
                          '${report.efficientNet.coarseTone.label} · ${report.subtone.primary.shortLabel}',
                      badgeColor: AppTheme.roseGold,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 3A: EfficientNetB0 Kaba Ton
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'EfficientNetB0 · Kaba Cilt Tonu',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${report.efficientNet.fitzpatrick.label} (%${report.efficientNet.confidencePercent})',
                                style: const TextStyle(
                                  color: AppTheme.roseGold,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ...CoarseSkinTone.values.map((tone) {
                            final p =
                                report.efficientNet.probabilities[tone] ?? 0.0;
                            final isBest =
                                tone == report.efficientNet.coarseTone;
                            return _OlasilikSatiri(
                              label: tone.label,
                              value: p,
                              color: isBest
                                  ? AppTheme.roseAccent
                                  : Colors.white38,
                            );
                          }),

                          const SizedBox(height: 12),
                          Divider(color: Colors.white.withValues(alpha: 0.10)),
                          const SizedBox(height: 10),

                          // 3B: Subtone Engine
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Subtone Engine · Alt Ton Motoru',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${report.subtone.primary.label} (%${report.subtone.confidencePercent})',
                                style: const TextStyle(
                                  color: Colors.greenAccent,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ...SubtoneClass.values.map((sub) {
                            final p = report.subtone.probabilities[sub] ?? 0.0;
                            final isBest = sub == report.subtone.primary;
                            return _OlasilikSatiri(
                              label: sub.shortLabel,
                              value: p,
                              color: isBest
                                  ? Colors.greenAccent
                                  : Colors.white38,
                            );
                          }),
                          const SizedBox(height: 6),
                          Text(
                            report.subtone.reasoning,
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 11.5,
                              height: 1.38,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.roseAccent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppTheme.roseGold.withValues(alpha: 0.34),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  seasonal.season.icon,
                                  color: AppTheme.roseGold,
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '4 Mevsim Renk Tipi: ${seasonal.displayTitle}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // AŞAMA 4: PSGAN AR Makyaj Aktarımı
                    _AsamaKarti(
                      stepNumber: '4',
                      title: 'PSGAN · Artırılmış Gerçeklik Aktarımı',
                      badge: report.isPsganActive
                          ? 'Aktif'
                          : '468-Nokta 3D Hazır',
                      badgeColor: AppTheme.roseAccent,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Cilt tonu (${report.efficientNet.coarseTone.label}) ve alt ton (${report.subtone.primary.label}) için önerilen PSGAN stili: ${report.recommendedPsganStyle.name}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12.2,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _RenkNoktasi(
                                label: 'Ten',
                                color:
                                    report.recommendedPsganStyle.foundationColor,
                              ),
                              _RenkNoktasi(
                                label: 'Kaş',
                                color:
                                    report.recommendedPsganStyle.eyebrowColor,
                              ),
                              _RenkNoktasi(
                                label: 'Far',
                                color:
                                    report.recommendedPsganStyle.eyeshadowColor,
                              ),
                              _RenkNoktasi(
                                label: 'Allık',
                                color: report.recommendedPsganStyle.blushColor,
                              ),
                              _RenkNoktasi(
                                label: 'Ruj',
                                color: report.recommendedPsganStyle.lipColor,
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            onPressed: () {
                              onApplyPsganRecommended(
                                report.recommendedPsganStyle,
                              );
                              Navigator.of(context).pop();
                            },
                            icon: const Icon(Icons.auto_fix_high_rounded),
                            label: Text(
                              'Aşama 4: ${report.recommendedPsganStyle.name} PSGAN Uygula',
                            ),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: () {
                              Navigator.of(context).pop();
                              onOpenFullPsganStudio();
                            },
                            icon: const Icon(
                              Icons.add_photo_alternate_outlined,
                              color: AppTheme.roseGold,
                            ),
                            label: const Text(
                              'Fotoğraftan Özel PSGAN Transferi Aç',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AsamaKarti extends StatelessWidget {
  final String stepNumber;
  final String title;
  final String badge;
  final Color badgeColor;
  final Widget child;

  const _AsamaKarti({
    required this.stepNumber,
    required this.title,
    required this.badge,
    required this.badgeColor,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppTheme.roseAccent,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  stepNumber,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    color: badgeColor,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _MetrikKutusu extends StatelessWidget {
  final String label;
  final String value;

  const _MetrikKutusu({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
        decoration: BoxDecoration(
          color: AppTheme.background.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.borderSubtle),
        ),
        child: Column(
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white60, fontSize: 9.5),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OlasilikSatiri extends StatelessWidget {
  final String label;
  final double value;
  final Color color;

  const _OlasilikSatiri({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (value.clamp(0.0, 1.0) * 100).round();
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 78,
            child: Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 11.5),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: LinearProgressIndicator(
                value: value.clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: Colors.white12,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 34,
            child: Text(
              '%$pct',
              textAlign: TextAlign.right,
              style: TextStyle(
                color: color,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RenkNoktasi extends StatelessWidget {
  final String label;
  final Color? color;

  const _RenkNoktasi({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: color ?? Colors.white12,
            shape: BoxShape.circle,
            border: Border.all(color: AppTheme.roseGold, width: 1.5),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 10.5),
        ),
      ],
    );
  }
}
