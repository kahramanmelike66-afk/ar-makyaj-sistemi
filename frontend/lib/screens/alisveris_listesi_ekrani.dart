import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/makeup_state.dart';
import '../models/shopping_list_item.dart';
import '../services/store_product_matcher.dart';
import '../theme/app_theme.dart';

/// Kullanıcının yüzünde deneyip beğendiği makyaj ürünlerini ton kodu,
/// cilt uyum yüzdesi ve gerçek mağaza eşleşmesiyle gösteren Old Money listesi.
class AlisverisListesiEkrani extends StatelessWidget {
  final ShoppingListController controller;
  final ValueChanged<MakeupState> onKameradaDene;

  const AlisverisListesiEkrani({
    super.key,
    required this.controller,
    required this.onKameradaDene,
  });

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final items = controller.items;
          return Scaffold(
            backgroundColor: AppTheme.creamBg,
            appBar: AppBar(
              title: Text(
                'Alışveriş Listem (${items.length})',
                style: const TextStyle(fontFamily: 'serif'),
              ),
              actions: [
                if (items.isNotEmpty)
                  TextButton(
                    onPressed: controller.clear,
                    child: const Text(
                      'Temizle',
                      style: TextStyle(
                        color: AppTheme.antiqueBronze,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            body: Container(
              decoration:
                  const BoxDecoration(gradient: AppTheme.oldMoneyBackdrop),
              child: items.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.shopping_bag_outlined,
                              size: 54,
                              color: AppTheme.antiqueBronze,
                            ),
                            SizedBox(height: 14),
                            Text(
                              'Alışveriş listen henüz boş',
                              style: TextStyle(
                                fontFamily: 'serif',
                                color: AppTheme.espressoInk,
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Canlı kamerada veya Kombin & Lokasyon danışmanında beğendiğin tonları "Ekle" ile burada toplayabilirsin.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppTheme.taupeMuted,
                                fontSize: 13,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        final topMatches = StoreProductMatcher.findTopMatches(
                          category: item.category,
                          targetColor: item.option.color,
                          limit: 1,
                        );
                        final topMatch =
                            topMatches.isNotEmpty ? topMatches.first : null;
                        final hexCode =
                            StoreProductMatcher.colorToHex(item.option.color);
                        final rgbText = StoreProductMatcher.colorToRgbText(
                          item.option.color,
                        );
                        final scoreColor = item.compatibilityScore >= 85
                            ? const Color(0xFF2D6A4F)
                            : (item.compatibilityScore >= 72
                                ? AppTheme.antiqueBronze
                                : const Color(0xFF9E5A3C));

                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppTheme.creamSurface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppTheme.creamBorder),
                            boxShadow: [
                              BoxShadow(
                                color:
                                    AppTheme.espressoInk.withValues(alpha: 0.045),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: item.option.color,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppTheme.antiqueBronze,
                                    width: 1.6,
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    item.option.code,
                                    style: TextStyle(
                                      color: item.option.color
                                                  .computeLuminance() >
                                              0.55
                                          ? Colors.black87
                                          : Colors.white,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          item.category.label,
                                          style: const TextStyle(
                                            color: AppTheme.antiqueBronze,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: scoreColor
                                                .withValues(alpha: 0.12),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            '%${item.compatibilityScore} Uyumlu',
                                            style: TextStyle(
                                              color: scoreColor,
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${item.option.code} ${item.option.name} · ${item.option.subtitle}',
                                      style: const TextStyle(
                                        color: AppTheme.espressoInk,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '$hexCode · $rgbText',
                                      style: const TextStyle(
                                        color: AppTheme.heritageEspresso,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      item.compatibilityNote,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppTheme.taupeMuted,
                                        fontSize: 11,
                                      ),
                                    ),
                                    if (topMatch != null) ...[
                                      const SizedBox(height: 6),
                                      GestureDetector(
                                        onTap: () async {
                                          final uri = Uri.tryParse(
                                            topMatch.product.ecommerceUrl,
                                          );
                                          bool launched = false;
                                          if (uri != null) {
                                            try {
                                              launched = await launchUrl(
                                                uri,
                                                mode: LaunchMode
                                                    .externalApplication,
                                              );
                                            } catch (_) {
                                              launched = false;
                                            }
                                          }
                                          if (!launched) {
                                            Clipboard.setData(
                                              ClipboardData(
                                                text: topMatch
                                                    .product.ecommerceUrl,
                                              ),
                                            );
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    '${topMatch.product.storeName} (${topMatch.product.brand} ${topMatch.product.shadeName}) linki kopyalandı!',
                                                  ),
                                                  behavior:
                                                      SnackBarBehavior.floating,
                                                ),
                                              );
                                            }
                                          }
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppTheme.creamElevated,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                              color: AppTheme.creamBorder,
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(
                                                Icons.storefront_outlined,
                                                size: 13,
                                                color: AppTheme.antiqueBronze,
                                              ),
                                              const SizedBox(width: 5),
                                              Expanded(
                                                child: Text(
                                                  '${topMatch.product.storeName}: ${topMatch.product.brand} ${topMatch.product.shadeName} · ₺${topMatch.product.priceTl} (%${topMatch.matchPercent})',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    color: AppTheme.espressoInk,
                                                    fontSize: 10.8,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextButton(
                                    style: TextButton.styleFrom(
                                      foregroundColor: AppTheme.heritageEspresso,
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    onPressed: () {
                                      final state = const MakeupState(
                                        lipColor: null,
                                      ).copyWith(
                                        selectedCategory: item.category,
                                      ).withCategoryColor(
                                        item.category,
                                        item.option.color,
                                      );
                                      onKameradaDene(state);
                                    },
                                    child: const Text(
                                      'Dene',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    tooltip: 'Listeden çıkar',
                                    onPressed: () =>
                                        controller.removeByKey(item.uniqueKey),
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: AppTheme.taupeMuted,
                                      size: 19,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          );
        },
      ),
    );
  }
}
