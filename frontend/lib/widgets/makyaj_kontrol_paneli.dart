import 'package:material_ui/material_ui.dart';
import '../models/makeup_category.dart';
import '../models/makeup_palette.dart';
import '../models/makeup_state.dart';
import '../models/makeup_texture.dart';
import '../models/shopping_list_item.dart';
import '../models/style_context.dart';
import '../services/makeup_compatibility_service.dart';
import '../services/store_product_matcher.dart';
import '../theme/app_theme.dart';
import 'kozmetik_renk_swatches.dart';

/// Alt kısımda cam efektli yoğunluk ayarı, canlı cilt/kombin uyum yüzdesi,
/// alışveriş listesine ekleme ve gerçekçi kozmetik renk paletlerini barındıran panel.
class MakyajKontrolPaneli extends StatelessWidget {
  final MakeupState state;
  final ValueChanged<MakeupCategory> onCategorySelected;
  final ValueChanged<double> onIntensityChanged;
  final ValueChanged<Color?> onColorSelected;
  final ValueChanged<MakeupPreset> onPresetSelected;
  final ValueChanged<MakeupTexture>? onTextureSelected;
  final void Function(MakeupCategory category, Color color, String shadeName)?
      onOpenStoreMatch;
  final VoidCallback onClearAll;
  final OutfitColorOption? activeOutfit;
  final LocationAmbience? activeLocation;
  final ShoppingListController? shoppingList;

  const MakyajKontrolPaneli({
    super.key,
    required this.state,
    required this.onCategorySelected,
    required this.onIntensityChanged,
    required this.onColorSelected,
    required this.onPresetSelected,
    this.onTextureSelected,
    this.onOpenStoreMatch,
    required this.onClearAll,
    this.activeOutfit,
    this.activeLocation,
    this.shoppingList,
  });

  Color? get _activeSelectedColor {
    switch (state.selectedCategory) {
      case MakeupCategory.foundation:
        return state.foundationColor;
      case MakeupCategory.concealer:
        return state.concealerColor;
      case MakeupCategory.contour:
        return state.contourColor;
      case MakeupCategory.eyebrow:
        return state.eyebrowColor;
      case MakeupCategory.eyeshadow:
        return state.eyeshadowColor;
      case MakeupCategory.blush:
        return state.blushColor;
      case MakeupCategory.lipLiner:
        return state.lipLinerColor;
      case MakeupCategory.lip:
        return state.lipColor;
      case MakeupCategory.preset:
        return null;
    }
  }

  List<MakeupColorOption> get _activePalette {
    switch (state.selectedCategory) {
      case MakeupCategory.foundation:
        return MakeupCatalog.foundationColors;
      case MakeupCategory.concealer:
        return MakeupCatalog.concealerColors;
      case MakeupCategory.contour:
        return MakeupCatalog.contourColors;
      case MakeupCategory.eyebrow:
        return MakeupCatalog.eyebrowColors;
      case MakeupCategory.eyeshadow:
        return MakeupCatalog.eyeshadowColors;
      case MakeupCategory.blush:
        return MakeupCatalog.blushColors;
      case MakeupCategory.lipLiner:
        return MakeupCatalog.lipLinerColors;
      case MakeupCategory.lip:
        return MakeupCatalog.lipColors;
      case MakeupCategory.preset:
        return const [];
    }
  }

  bool _isCategoryApplied(MakeupCategory category) {
    switch (category) {
      case MakeupCategory.foundation:
        return state.foundationColor != null &&
            state.effectiveFoundationIntensity > 0;
      case MakeupCategory.concealer:
        return state.concealerColor != null &&
            state.effectiveConcealerIntensity > 0;
      case MakeupCategory.contour:
        return state.contourColor != null &&
            state.effectiveContourIntensity > 0;
      case MakeupCategory.eyebrow:
        return state.eyebrowColor != null &&
            state.effectiveEyebrowIntensity > 0;
      case MakeupCategory.eyeshadow:
        return state.eyeshadowColor != null &&
            state.effectiveEyeshadowIntensity > 0;
      case MakeupCategory.blush:
        return state.blushColor != null && state.effectiveBlushIntensity > 0;
      case MakeupCategory.lipLiner:
        return state.lipLinerColor != null &&
            state.effectiveLipLinerIntensity > 0;
      case MakeupCategory.lip:
        return state.lipColor != null && state.effectiveLipIntensity > 0;
      case MakeupCategory.preset:
        return state.selectedPresetId != null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final percentage = (state.activeIntensity * 100).round();

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppTheme.surface.withValues(alpha: 0.88),
            AppTheme.background.withValues(alpha: 0.95),
          ],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(
            color: AppTheme.roseGold.withValues(alpha: 0.48),
            width: 1.1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.65),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 3.5,
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        gradient: AppTheme.goldGradient,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),

                  // Seçili ürünün canlı cilt/kombin/lokasyon uyum yüzdesi + Listeye Ekle şeridi
                  if (state.selectedCategory != MakeupCategory.preset)
                    _buildLiveCompatibilityStrip(),

                  // Üst satır: Yoğunluk bilgisi, durum uyarısı ve temizle
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Yoğunluk: %$percentage',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (state.showOriginal)
                        const Padding(
                          padding: EdgeInsets.only(right: 8),
                          child: Text(
                            'Orijinal görünüm açık',
                            style: TextStyle(
                              color: Colors.amber,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        )
                      else if (state.splitCompareMode)
                        const Padding(
                          padding: EdgeInsets.only(right: 8),
                          child: Text(
                            'Çizgiyi sağa/sola kaydır',
                            style: TextStyle(
                              color: AppTheme.roseGold,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      if (state.hasAnyMakeup)
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white70,
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          onPressed: onClearAll,
                          icon: const Icon(
                            Icons.delete_sweep_outlined,
                            size: 18,
                          ),
                          label: const Text('Temizle'),
                        ),
                    ],
                  ),

                  // Yoğunluk kaydırıcısı
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: AppTheme.roseGold,
                      inactiveTrackColor: Colors.white24,
                      thumbColor: AppTheme.roseAccent,
                      overlayColor: AppTheme.roseAccent.withValues(alpha: 0.22),
                      trackHeight: 3.5,
                    ),
                    child: Slider(
                      value: state.activeIntensity,
                      min: 0.0,
                      max: 1.0,
                      onChanged: onIntensityChanged,
                    ),
                  ),

                  const SizedBox(height: 2),

                  // Doku kontrolü (Mat / Parlak / Simli — Ruj, Göz Farı, Allık için)
                  if (state.supportsTextureControl && onTextureSelected != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          const Text(
                            'Doku:',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 8),
                          ...MakeupTexture.values.map((tex) {
                            final selected = state.activeTexture == tex;
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: GestureDetector(
                                onTap: () => onTextureSelected!(tex),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? AppTheme.roseAccent
                                        : AppTheme.surfaceElevated
                                            .withValues(alpha: 0.78),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: selected
                                          ? AppTheme.roseGold
                                          : AppTheme.borderSubtle,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        tex.icon,
                                        size: 12.5,
                                        color: selected
                                            ? Colors.white
                                            : AppTheme.roseGold,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        tex.label,
                                        style: TextStyle(
                                          color: selected
                                              ? Colors.white
                                              : Colors.white70,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),

                  // Seçili kategoriye göre kozmetik renk paleti veya hazır stiller
                  if (state.selectedCategory == MakeupCategory.preset)
                    _buildPresetSelector()
                  else
                    _buildColorSelector(),

                  const SizedBox(height: 10),

                  // Tüm 8 kategori için tek satır yatay kaydırılabilir çubuk
                  SizedBox(
                    height: 38,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: MakeupCategory.values.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final kategori = MakeupCategory.values[index];
                        final selected = state.selectedCategory == kategori;
                        final applied = _isCategoryApplied(kategori);
                        return ChoiceChip(
                          avatar: applied
                              ? Icon(
                                  Icons.check_circle,
                                  size: 15,
                                  color: selected
                                      ? Colors.white
                                      : AppTheme.roseAccent,
                                )
                              : Icon(
                                  kategori.icon,
                                  size: 15,
                                  color: selected
                                      ? Colors.white
                                      : Colors.white70,
                                ),
                          label: Text(kategori.label),
                          selected: selected,
                          selectedColor: AppTheme.roseAccent,
                          backgroundColor:
                              AppTheme.surfaceElevated.withValues(alpha: 0.8),
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : Colors.white70,
                            fontSize: 12.5,
                            fontWeight:
                                selected ? FontWeight.w600 : FontWeight.normal,
                          ),
                          side: BorderSide(
                            color: selected
                                ? AppTheme.roseGold
                                : AppTheme.borderSubtle,
                          ),
                          onSelected: (_) => onCategorySelected(kategori),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
  }

  MakeupColorOption? _resolveActiveOption() {
    final selectedColor = _activeSelectedColor;
    if (selectedColor == null || state.selectedCategory == MakeupCategory.preset) {
      return null;
    }
    final catalogMatch = MakeupCompatibilityService.findOptionForColor(
      state.selectedCategory,
      selectedColor,
    );
    if (catalogMatch != null) return catalogMatch;

    final hex = StoreProductMatcher.colorToHex(selectedColor);
    return MakeupColorOption(
      id: 'scanned_${state.selectedCategory.name}_$hex',
      code: 'TARA',
      name: 'Taranan $hex',
      subtitle: 'Kameradan',
      color: selectedColor,
      finish: MakeupFinish.satin,
    );
  }

  Widget _buildLiveCompatibilityStrip() {
    final activeOption = _resolveActiveOption();
    if (activeOption == null) return const SizedBox.shrink();

    final eval = MakeupCompatibilityService.evaluateShade(
      category: state.selectedCategory,
      option: activeOption,
      skinToneLabel: state.skinToneLabel,
      skinAnalysis: state.skinAnalysis,
      outfit: activeOutfit,
      location: activeLocation,
    );

    final scoreColor = eval.score >= 85
        ? Colors.greenAccent
        : (eval.score >= 72 ? AppTheme.roseGold : Colors.amberAccent);

    final listCtrl = shoppingList ?? globalShoppingList;

    return AnimatedBuilder(
      animation: listCtrl,
      builder: (context, _) {
        final inList = listCtrl.contains(state.selectedCategory, activeOption.id);
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: AppTheme.surfaceElevated.withValues(alpha: 0.86),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: scoreColor.withValues(alpha: 0.35)),
          ),
          child: Row(
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: activeOption.color,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white54, width: 1),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            '${activeOption.code} ${activeOption.name}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: scoreColor.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '%${eval.score} Uyumlu',
                            style: TextStyle(
                              color: scoreColor,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${StoreProductMatcher.colorToHex(activeOption.color)} · ${eval.explanation}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              if (onOpenStoreMatch != null) ...[
                const SizedBox(width: 5),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onOpenStoreMatch!(
                    state.selectedCategory,
                    activeOption.color,
                    '${activeOption.code} ${activeOption.name}',
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.roseGold.withValues(alpha: 0.20),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppTheme.roseGold.withValues(alpha: 0.55),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.storefront_outlined,
                          size: 13.5,
                          color: AppTheme.roseGold,
                        ),
                        SizedBox(width: 3),
                        Text(
                          'Mağaza',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10.8,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 5),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  listCtrl.toggle(
                    ShoppingListItem(
                      category: state.selectedCategory,
                      option: activeOption,
                      compatibilityScore: eval.score,
                      compatibilityNote: eval.explanation,
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: inList
                        ? Colors.greenAccent.withValues(alpha: 0.18)
                        : AppTheme.roseAccent.withValues(alpha: 0.24),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: inList
                          ? Colors.greenAccent.withValues(alpha: 0.6)
                          : AppTheme.roseGold.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        inList
                            ? Icons.check_rounded
                            : Icons.add_shopping_cart_rounded,
                        size: 14,
                        color: inList ? Colors.greenAccent : Colors.white,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        inList ? 'Listede' : 'Ekle',
                        style: TextStyle(
                          color: inList ? Colors.greenAccent : Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildColorSelector() {
    final selectedColor = _activeSelectedColor;
    final palette = _activePalette;
    final hasCustomScannedColor = selectedColor != null &&
        !palette.any((o) => o.color.toARGB32() == selectedColor.toARGB32());
    final customOption = hasCustomScannedColor ? _resolveActiveOption() : null;
    final leadingCount = customOption != null ? 2 : 1;

    return SizedBox(
      height: 82,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: palette.length + leadingCount,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          if (index == 0) {
            return KozmetikRenkKarti(
              option: null,
              selected: selectedColor == null,
              onTap: () => onColorSelected(null),
            );
          }

          if (customOption != null && index == 1) {
            return KozmetikRenkKarti(
              option: customOption,
              selected: true,
              onTap: () => onColorSelected(customOption.color),
            );
          }

          final option = palette[index - leadingCount];
          final isSelected =
              selectedColor?.toARGB32() == option.color.toARGB32();
          return KozmetikRenkKarti(
            option: option,
            selected: isSelected,
            onTap: () => onColorSelected(option.color),
          );
        },
      ),
    );
  }

  Widget _buildPresetSelector() {
    return SizedBox(
      height: 82,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: MakeupCatalog.presets.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final preset = MakeupCatalog.presets[index];
          final isSelected = state.selectedPresetId == preset.id;

          return InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => onPresetSelected(preset),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 158,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.roseAccent.withValues(alpha: 0.28)
                    : AppTheme.surfaceElevated.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected
                      ? AppTheme.roseGold
                      : AppTheme.borderSubtle,
                  width: isSelected ? 1.6 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      if (preset.foundationColor != null) ...[
                        _MiniTonNoktasi(color: preset.foundationColor!),
                        const SizedBox(width: 4),
                      ],
                      _MiniTonNoktasi(color: preset.lipColor),
                      const SizedBox(width: 4),
                      _MiniTonNoktasi(color: preset.blushColor),
                      const SizedBox(width: 4),
                      _MiniTonNoktasi(color: preset.eyeshadowColor),
                      const Spacer(),
                      if (isSelected)
                        const Icon(
                          Icons.check_circle,
                          size: 16,
                          color: AppTheme.roseGold,
                        ),
                    ],
                  ),
                  Text(
                    preset.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    preset.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white60,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MiniTonNoktasi extends StatelessWidget {
  final Color color;

  const _MiniTonNoktasi({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white54, width: 0.8),
      ),
    );
  }
}
