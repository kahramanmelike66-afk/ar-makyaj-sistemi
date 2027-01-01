import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import '../models/lighting_simulation.dart';
import '../models/live_telemetry.dart';
import '../models/makeup_state.dart';
import '../theme/app_theme.dart';
import 'canli_telemetri_seridi.dart';

/// Ekranın üst kısmında yarı saydam kozmetik cam görünümlü cilt tonu rozeti,
/// kılavuz, bölünmüş ayna karşılaştırması, kamera çevirme ve Öncesi-Sonrası çubuğu.
class UstBilgiCubugu extends StatelessWidget {
  final MakeupState state;
  final VoidCallback onToggleOriginal;
  final VoidCallback onToggleSplitCompare;
  final VoidCallback onToggleGuides;
  final VoidCallback? onTapSkinTone;
  final VoidCallback? onTapContrastColor;
  final VoidCallback? onTapMuaGuide;
  final VoidCallback? onTapStyleContext;
  final bool hasActiveStyleContext;
  final VoidCallback? onTapShoppingList;
  final int shoppingListCount;
  final VoidCallback? onTapFaceShape;
  final VoidCallback? onTapMeshExpression;
  final VoidCallback? onTapPsganTransfer;
  final VoidCallback? onTapAiPipeline;
  final bool hasActivePsganTransfer;
  final bool showLightingBar;
  final VoidCallback? onToggleLightingBar;
  final ValueChanged<LightingMode>? onSelectLightingMode;
  final VoidCallback? onToggleAutoLightCalibration;
  final bool showTelemetryBar;
  final VoidCallback? onToggleTelemetryBar;
  final ValueListenable<LiveTelemetrySnapshot>? telemetryListenable;
  final bool showColorScanner;
  final VoidCallback? onToggleColorScanner;
  final VoidCallback? onCaptureLook;
  final VoidCallback? onSwitchCamera;
  final VoidCallback? onBack;

  const UstBilgiCubugu({
    super.key,
    required this.state,
    required this.onToggleOriginal,
    required this.onToggleSplitCompare,
    required this.onToggleGuides,
    this.onTapSkinTone,
    this.onTapContrastColor,
    this.onTapMuaGuide,
    this.onTapStyleContext,
    this.hasActiveStyleContext = false,
    this.onTapShoppingList,
    this.shoppingListCount = 0,
    this.onTapFaceShape,
    this.onTapMeshExpression,
    this.onTapPsganTransfer,
    this.onTapAiPipeline,
    this.hasActivePsganTransfer = false,
    this.showLightingBar = false,
    this.onToggleLightingBar,
    this.onSelectLightingMode,
    this.onToggleAutoLightCalibration,
    this.showTelemetryBar = false,
    this.onToggleTelemetryBar,
    this.telemetryListenable,
    this.showColorScanner = false,
    this.onToggleColorScanner,
    this.onCaptureLook,
    this.onSwitchCamera,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = state.faceDetected
        ? Colors.greenAccent
        : (state.analysisStatus == SkinAnalysisStatus.analyzing
            ? Colors.amberAccent
            : Colors.white54);

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (onBack != null) ...[
                  _CamIkonButonu(
                    tooltip: 'Geri dön',
                    icon: Icons.arrow_back_ios_new_rounded,
                    onPressed: onBack!,
                  ),
                  const SizedBox(width: 4),
                ],
                Expanded(
                  child: GestureDetector(
                    onTap: onTapSkinTone,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppTheme.surfaceElevated.withValues(alpha: 0.82),
                            AppTheme.background.withValues(alpha: 0.78),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: AppTheme.roseGold.withValues(alpha: 0.34),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: statusColor,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: statusColor.withValues(alpha: 0.6),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              state.skinToneLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          if (onTapSkinTone != null) ...[
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.auto_awesome_rounded,
                              size: 14,
                              color: AppTheme.roseGold,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                if (onTapStyleContext != null) ...[
                  _CamIkonButonu(
                    tooltip: 'Kombin & Lokasyon Uyumu',
                    icon: Icons.checkroom_rounded,
                    active: hasActiveStyleContext,
                    onPressed: onTapStyleContext!,
                  ),
                  const SizedBox(width: 3),
                ],
                if (onTapShoppingList != null) ...[
                  _RozetliIkonButonu(
                    tooltip: 'Alışveriş Listem',
                    icon: Icons.shopping_bag_outlined,
                    badgeCount: shoppingListCount,
                    onPressed: onTapShoppingList!,
                  ),
                  const SizedBox(width: 3),
                ],
                _CamIkonButonu(
                  tooltip: state.splitCompareMode
                      ? 'Bölünmüş karşılaştırmayı kapat'
                      : 'Bölünmüş ayna karşılaştırması',
                  icon: Icons.compare_rounded,
                  active: state.splitCompareMode,
                  onPressed: onToggleSplitCompare,
                ),
                const SizedBox(width: 3),
                _CamIkonButonu(
                  tooltip: state.showFaceGuides
                      ? '3D 468 Nokta Mesh ağını gizle'
                      : '3D 468 Nokta Mesh ağını göster',
                  icon: state.showFaceGuides
                      ? Icons.grid_on_rounded
                      : Icons.grid_off_rounded,
                  active: state.showFaceGuides,
                  onPressed: onToggleGuides,
                ),
                if (onSwitchCamera != null) ...[
                  const SizedBox(width: 3),
                  _CamIkonButonu(
                    tooltip: 'Kamerayı çevir',
                    icon: Icons.cameraswitch_rounded,
                    onPressed: onSwitchCamera!,
                  ),
                ],
                const SizedBox(width: 4),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: state.showOriginal
                        ? Colors.amber.shade700
                        : AppTheme.roseAccent,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  onPressed: onToggleOriginal,
                  child: Text(
                    state.showOriginal ? 'Sonrası' : 'Öncesi',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),

            // İkinci satır: 4 Aşamalı AI Hattı + PSGAN Transfer + Yüz Şekli + 3D 468 + Ortam Işığı
            if (onTapAiPipeline != null ||
                onTapContrastColor != null ||
                onTapMuaGuide != null ||
                onTapPsganTransfer != null ||
                onTapFaceShape != null ||
                onTapMeshExpression != null ||
                onToggleLightingBar != null ||
                onToggleTelemetryBar != null ||
                onToggleColorScanner != null ||
                onCaptureLook != null) ...[
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    if (onToggleColorScanner != null) ...[
                      _KucukAksiyonHapi(
                        icon: Icons.colorize_rounded,
                        label: showColorScanner ? 'Tarama Açık' : 'Renk Tara',
                        active: showColorScanner,
                        onTap: onToggleColorScanner!,
                      ),
                      const SizedBox(width: 6),
                    ],
                    if (onCaptureLook != null) ...[
                      _KucukAksiyonHapi(
                        icon: Icons.camera_alt_outlined,
                        label: 'Fotoğraf Çek',
                        onTap: onCaptureLook!,
                      ),
                      const SizedBox(width: 6),
                    ],
                    if (onTapContrastColor != null) ...[
                      _KucukAksiyonHapi(
                        icon: Icons.contrast_rounded,
                        label: 'Kontrast Rengim',
                        active: state.skinAnalysis != null,
                        onTap: onTapContrastColor!,
                      ),
                      const SizedBox(width: 6),
                    ],
                    if (onTapMuaGuide != null) ...[
                      _KucukAksiyonHapi(
                        icon: Icons.auto_fix_high_rounded,
                        label: 'MUA Tiyoları',
                        onTap: onTapMuaGuide!,
                      ),
                      const SizedBox(width: 6),
                    ],
                    if (onTapAiPipeline != null) ...[
                      _KucukAksiyonHapi(
                        icon: Icons.account_tree_outlined,
                        label: state.showRoiOverlay
                            ? 'AI Hattı · ROI Açık'
                            : 'AI Hattı (4 Aşama)',
                        active: state.showRoiOverlay,
                        onTap: onTapAiPipeline!,
                      ),
                      const SizedBox(width: 6),
                    ],
                    if (onTapPsganTransfer != null) ...[
                      _KucukAksiyonHapi(
                        icon: Icons.auto_awesome_motion_rounded,
                        label: hasActivePsganTransfer
                            ? 'PSGAN Aktif'
                            : 'PSGAN Transfer',
                        active: hasActivePsganTransfer,
                        onTap: onTapPsganTransfer!,
                      ),
                      const SizedBox(width: 6),
                    ],
                    if (onTapFaceShape != null) ...[
                      _KucukAksiyonHapi(
                        icon: state.faceShapeResult?.shape.icon ??
                            Icons.face_retouching_natural,
                        label: state.faceShapeResult != null
                            ? '${state.faceShapeResult!.shape.title} · Rehber'
                            : 'Yüz Şekli Analizi',
                        active: state.faceShapeResult != null,
                        onTap: onTapFaceShape!,
                      ),
                      const SizedBox(width: 6),
                    ],
                    if (onTapMeshExpression != null) ...[
                      _KucukAksiyonHapi(
                        icon: state.faceExpression?.primary.icon ??
                            Icons.hub_outlined,
                        label: state.faceExpression != null
                            ? state.faceExpression!.shortHudLabel
                            : '3D 468 · Mimik',
                        active: state.showFaceGuides ||
                            (state.faceExpression?.is3DMeshActive ?? false),
                        onTap: onTapMeshExpression!,
                      ),
                      const SizedBox(width: 6),
                    ],
                    if (onToggleLightingBar != null) ...[
                      _KucukAksiyonHapi(
                        icon: state.lightingMode.icon,
                        label: state.lightingMode == LightingMode.natural
                            ? 'Ortam Işığı'
                            : '${state.lightingMode.shortLabel} (${state.lightingMode.kelvinLabel})',
                        active: showLightingBar ||
                            state.lightingMode != LightingMode.natural,
                        onTap: onToggleLightingBar!,
                      ),
                      const SizedBox(width: 6),
                    ],
                    if (onToggleTelemetryBar != null)
                      _KucukAksiyonHapi(
                        icon: Icons.speed_rounded,
                        label: showTelemetryBar
                            ? 'Metrikler Açık'
                            : 'Canlı Metrikler',
                        active: showTelemetryBar,
                        onTap: onToggleTelemetryBar!,
                      ),
                  ],
                ),
              ),
            ],

            // İsteğe bağlı açılabilen Canlı Teknik & Akademik Metrik Şeridi
            if (showTelemetryBar && telemetryListenable != null) ...[
              const SizedBox(height: 8),
              CanliTelemetriSeridi(
                state: state,
                telemetryListenable: telemetryListenable!,
              ),
            ],

            // Açılabilir Canlı Ortam Işığı Simülatörü çubuğu
            if (showLightingBar && onSelectLightingMode != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.surfaceElevated.withValues(alpha: 0.90),
                      AppTheme.background.withValues(alpha: 0.86),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppTheme.roseGold.withValues(alpha: 0.32),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: LightingMode.values.map((mode) {
                          final selected = state.lightingMode == mode;
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: GestureDetector(
                              onTap: () => onSelectLightingMode!(mode),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? AppTheme.roseAccent
                                      : Colors.white.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: selected
                                        ? Colors.white54
                                        : Colors.white12,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      mode.icon,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      mode.shortLabel,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${state.lightingMode.title} · ${state.lightingMode.description}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 10.8,
                              ),
                            ),
                          ),
                          if (onToggleAutoLightCalibration != null) ...[
                            const SizedBox(width: 6),
                            GestureDetector(
                              onTap: onToggleAutoLightCalibration,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: state.autoLightCalibration
                                      ? const Color(0xFF34D399)
                                          .withValues(alpha: 0.22)
                                      : Colors.white.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: state.autoLightCalibration
                                        ? const Color(0xFF34D399)
                                        : Colors.white24,
                                  ),
                                ),
                                child: Text(
                                  state.autoLightCalibration
                                      ? 'Sarı Ampul Telafisi: Açık'
                                      : 'Sarı Ampul Telafisi: Kapalı',
                                  style: TextStyle(
                                    color: state.autoLightCalibration
                                        ? const Color(0xFF34D399)
                                        : Colors.white60,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _KucukAksiyonHapi extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _KucukAksiyonHapi({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? AppTheme.roseAccent.withValues(alpha: 0.85)
              : AppTheme.background.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: active
                ? Colors.white.withValues(alpha: 0.48)
                : AppTheme.roseGold.withValues(alpha: 0.30),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: active ? Colors.white : AppTheme.roseGold),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CamIkonButonu extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final bool active;
  final VoidCallback onPressed;

  const _CamIkonButonu({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: active
            ? AppTheme.roseAccent.withValues(alpha: 0.9)
            : AppTheme.surface.withValues(alpha: 0.82),
        shape: CircleBorder(
          side: BorderSide(
            color: active
                ? Colors.white.withValues(alpha: 0.55)
                : AppTheme.roseGold.withValues(alpha: 0.25),
          ),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.all(6.5),
            child: Icon(icon, color: Colors.white, size: 17),
          ),
        ),
      ),
    );
  }
}

class _RozetliIkonButonu extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final int badgeCount;
  final VoidCallback onPressed;

  const _RozetliIkonButonu({
    required this.tooltip,
    required this.icon,
    required this.badgeCount,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        _CamIkonButonu(
          tooltip: tooltip,
          icon: icon,
          active: badgeCount > 0,
          onPressed: onPressed,
        ),
        if (badgeCount > 0)
          Positioned(
            right: -3,
            top: -3,
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: Colors.greenAccent.shade400,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.background, width: 1.2),
                ),
                child: Text(
                  '$badgeCount',
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
