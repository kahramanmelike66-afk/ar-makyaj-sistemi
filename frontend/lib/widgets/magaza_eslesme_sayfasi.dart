import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/makeup_category.dart';
import '../models/makeup_state.dart';
import '../services/store_product_matcher.dart';
import '../theme/app_theme.dart';

/// Beğenilen AR makyaj renginin RGB/HEX kodunu gerçek kozmetik mağazalarındaki
/// ürünlerle CIEDE2000 üzerinden eşleştiren e-ticaret alt sayfası.
class MagazaEslesmeSayfasi extends StatefulWidget {
  final MakeupState state;
  final MakeupCategory focusCategory;
  final Color focusColor;
  final String focusShadeName;

  const MagazaEslesmeSayfasi({
    super.key,
    required this.state,
    required this.focusCategory,
    required this.focusColor,
    required this.focusShadeName,
  });

  @override
  State<MagazaEslesmeSayfasi> createState() => _MagazaEslesmeSayfasiState();
}

class _MagazaEslesmeSayfasiState extends State<MagazaEslesmeSayfasi> {
  bool _showAllFaceLayers = false;
  PriceTier _selectedPriceTier = PriceTier.all;
  final Set<String> _orderedIds = <String>{};

  void _copyText(String text, String toastMessage) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(toastMessage),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _openExternalStore(StoreProduct product) async {
    final uri = Uri.tryParse(product.ecommerceUrl);
    bool launched = false;
    if (uri != null) {
      try {
        launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {
        launched = false;
      }
    }
    if (!mounted) return;
    if (!launched) {
      Clipboard.setData(ClipboardData(text: product.ecommerceUrl));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Tarayıcı açılamadı, ${product.storeName} ürün linki kopyalandı!',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _openEcommercePreview(StoreProductMatch match) {
    final p = match.product;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: AppTheme.roseGold.withValues(alpha: 0.4)),
        ),
        title: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: p.color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white60, width: 1.5),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${p.storeName} · E-Ticaret',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${p.brand} ${p.productName}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              'Ton: ${p.shadeName} · ${p.hexCode} · ${p.rgbText}',
              style: const TextStyle(color: AppTheme.roseGold, fontSize: 12),
            ),
            const SizedBox(height: 8),
            Text(
              'Fiyat: ₺${p.priceTl} · Renk Eşleşmesi: %${match.matchPercent} (ΔE₀₀: ${match.deltaE00.toStringAsFixed(1)})',
              style: const TextStyle(color: Colors.white70, fontSize: 12.2),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: AppTheme.background.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.borderSubtle),
              ),
              child: Text(
                p.ecommerceUrl,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.cyanAccent, fontSize: 10.5),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: p.ecommerceUrl));
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${p.storeName} ürün linki kopyalandı!'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: const Text(
              'Linki Kopyala',
              style: TextStyle(color: AppTheme.roseGold),
            ),
          ),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.of(ctx).pop();
              _openExternalStore(p);
            },
            icon: const Icon(Icons.open_in_new_rounded, size: 15),
            label: const Text('Mağazada Aç'),
          ),
          FilledButton(
            onPressed: () {
              setState(() => _orderedIds.add(p.id));
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    '${p.brand} ${p.shadeName} (${p.storeName}) e-ticaret sepetine eklendi!',
                  ),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: const Text('Sepete Ekle'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hex = StoreProductMatcher.colorToHex(widget.focusColor);
    final rgb = StoreProductMatcher.colorToRgbText(widget.focusColor);
    final dupeComparison = _showAllFaceLayers
        ? null
        : StoreProductMatcher.findDupeComparison(
            category: widget.focusCategory,
            targetColor: widget.focusColor,
          );
    final matches = _showAllFaceLayers
        ? StoreProductMatcher.matchActiveMakeupState(
            widget.state,
            priceTier: _selectedPriceTier,
          )
        : StoreProductMatcher.findTopMatches(
            category: widget.focusCategory,
            targetColor: widget.focusColor,
            limit: 6,
            priceTier: _selectedPriceTier,
          );

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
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
                    Icons.storefront_outlined,
                    color: AppTheme.roseGold,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'RGB / HEX Mağaza Eşleştirme',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'AR rengin CIEDE2000 ile gerçek e-ticaret ürünleriyle eşleşir',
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
                    // Seçili AR renginin RGB / HEX Kodu Kartı
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppTheme.roseAccent.withValues(alpha: 0.20),
                            AppTheme.surfaceElevated,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: AppTheme.roseGold.withValues(alpha: 0.38),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: widget.focusColor,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white70,
                                width: 2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${widget.focusCategory.label} · ${widget.focusShadeName}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'HEX: $hex  ·  $rgb',
                                  style: const TextStyle(
                                    color: AppTheme.roseGold,
                                    fontSize: 11.8,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'RGB / HEX kopyala',
                            onPressed: () => _copyText(
                              '$hex ($rgb)',
                              'Renk kodu kopyalandı: $hex',
                            ),
                            icon: const Icon(
                              Icons.copy_rounded,
                              color: Colors.white70,
                              size: 19,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Mod geçişi: Seçili Ürün vs Yüzdeki Tüm Makyaj
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: Text('${widget.focusCategory.label} Eşleşmeleri'),
                            selected: !_showAllFaceLayers,
                            selectedColor: AppTheme.roseAccent,
                            backgroundColor: AppTheme.surfaceElevated,
                            labelStyle: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                            onSelected: (_) =>
                                setState(() => _showAllFaceLayers = false),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ChoiceChip(
                            label: const Text('Yüzümdeki Tüm Makyaj'),
                            selected: _showAllFaceLayers,
                            selectedColor: AppTheme.roseAccent,
                            backgroundColor: AppTheme.surfaceElevated,
                            labelStyle: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                            onSelected: (_) =>
                                setState(() => _showAllFaceLayers = true),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Akıllı Muadil Bulucu (Dupe Finder): Lüks vs Ekonomik yan yana
                    if (dupeComparison != null) ...[
                      _DupeKarsilastirmaKarti(
                        comparison: dupeComparison,
                        onBuyLuxury: () =>
                            _openEcommercePreview(dupeComparison.luxuryMatch),
                        onBuyDupe: () =>
                            _openEcommercePreview(dupeComparison.budgetDupe),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Bütçe Filtresi
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: PriceTier.values.map((tier) {
                          final selected = _selectedPriceTier == tier;
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(tier.label),
                              selected: selected,
                              selectedColor: AppTheme.roseAccent,
                              backgroundColor: AppTheme.surfaceElevated,
                              labelStyle: TextStyle(
                                color: selected ? Colors.white : Colors.white70,
                                fontSize: 11,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                              visualDensity: VisualDensity.compact,
                              onSelected: (_) =>
                                  setState(() => _selectedPriceTier = tier),
                            ),
                          );
                        }).toList(growable: false),
                      ),
                    ),

                    const SizedBox(height: 10),

                    if (matches.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceElevated,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.borderSubtle),
                        ),
                        child: const Text(
                          'Bu bütçe aralığında ürün bulunamadı. Farklı bir bütçe filtresi seçebilirsin.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white70, fontSize: 12.5),
                        ),
                      ),

                    ...matches.map((m) {
                      final p = m.product;
                      final ordered = _orderedIds.contains(p.id);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceElevated,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: ordered
                                ? Colors.greenAccent.withValues(alpha: 0.55)
                                : AppTheme.borderSubtle,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                // AR Rengi vs Gerçek Mağaza Rengi yan yana
                                SizedBox(
                                  width: 44,
                                  height: 28,
                                  child: Stack(
                                    children: [
                                      Positioned(
                                        left: 0,
                                        child: _RenkDaire(color: m.queriedColor),
                                      ),
                                      Positioned(
                                        left: 16,
                                        child: _RenkDaire(color: p.color),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${p.brand} · ${p.productName}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        '${p.shadeName} · ${p.hexCode}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppTheme.roseGold,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.greenAccent
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '%${m.matchPercent} Eşleşme',
                                    style: const TextStyle(
                                      color: Colors.greenAccent,
                                      fontSize: 10.8,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    p.storeName,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '₺${p.priceTl}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'ΔE₀₀: ${m.deltaE00.toStringAsFixed(1)}',
                                  style: const TextStyle(
                                    color: Colors.white54,
                                    fontSize: 10.5,
                                  ),
                                ),
                                const Spacer(),
                                FilledButton.tonalIcon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: ordered
                                        ? Colors.greenAccent
                                            .withValues(alpha: 0.2)
                                        : AppTheme.roseAccent,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  onPressed: () => _openEcommercePreview(m),
                                  icon: Icon(
                                    ordered
                                        ? Icons.check_circle_rounded
                                        : Icons.shopping_cart_checkout_rounded,
                                    size: 15,
                                  ),
                                  label: Text(
                                    ordered ? 'Sepette' : 'Satın Al',
                                    style: const TextStyle(fontSize: 11.5),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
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

class _DupeKarsilastirmaKarti extends StatelessWidget {
  final DupeComparison comparison;
  final VoidCallback onBuyLuxury;
  final VoidCallback onBuyDupe;

  const _DupeKarsilastirmaKarti({
    required this.comparison,
    required this.onBuyLuxury,
    required this.onBuyDupe,
  });

  @override
  Widget build(BuildContext context) {
    final lux = comparison.luxuryMatch.product;
    final dupe = comparison.budgetDupe.product;

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.teal.withValues(alpha: 0.18),
            AppTheme.surfaceElevated,
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.greenAccent.withValues(alpha: 0.40),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.savings_outlined,
                color: Colors.greenAccent,
                size: 18,
              ),
              const SizedBox(width: 7),
              const Expanded(
                child: Text(
                  'Akıllı Muadil (Dupe) Bulucu',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.greenAccent.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '%${comparison.pairSimilarityPercent} Benzer',
                  style: const TextStyle(
                    color: Colors.greenAccent,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _DupeUrunKutusu(
                  badge: 'LÜKS KARŞILIK',
                  badgeColor: AppTheme.roseGold,
                  product: lux,
                  onTap: onBuyLuxury,
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Icon(
                  Icons.compare_arrows_rounded,
                  color: Colors.white54,
                  size: 18,
                ),
              ),
              Expanded(
                child: _DupeUrunKutusu(
                  badge: 'UYGUN MUADİL',
                  badgeColor: Colors.greenAccent,
                  product: dupe,
                  onTap: onBuyDupe,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.greenAccent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '₺${comparison.savingsTl} Tasarruf (%${comparison.savingsPercent}) · ΔE₀₀: ${comparison.pairDeltaE00.toStringAsFixed(1)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.greenAccent,
                      fontSize: 11.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.greenAccent.shade700,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: onBuyDupe,
                child: const Text(
                  'Muadili Al',
                  style: TextStyle(fontSize: 11.2, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DupeUrunKutusu extends StatelessWidget {
  final String badge;
  final Color badgeColor;
  final StoreProduct product;
  final VoidCallback onTap;

  const _DupeUrunKutusu({
    required this.badge,
    required this.badgeColor,
    required this.product,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: AppTheme.background.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: badgeColor.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: product.color,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white70, width: 1.2),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    badge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: badgeColor,
                      fontSize: 9.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              product.brand,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12.2,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              product.shadeName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white70, fontSize: 10.5),
            ),
            const SizedBox(height: 4),
            Text(
              '₺${product.priceTl} · ${product.storeName}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: badgeColor,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RenkDaire extends StatelessWidget {
  final Color color;

  const _RenkDaire({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white70, width: 1.5),
      ),
    );
  }
}
