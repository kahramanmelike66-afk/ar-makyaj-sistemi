import 'package:material_ui/material_ui.dart';
import '../models/makeup_category.dart';
import '../models/makeup_palette.dart';
import '../models/makeup_state.dart';
import '../models/shopping_list_item.dart';
import '../models/style_context.dart';
import '../services/backend_api_service.dart';
import '../services/local_storage_service.dart';
import '../services/makeup_compatibility_service.dart';
import '../theme/app_theme.dart';

/// Kıyafet (kombin) rengi ve gidilecek lokasyonun ışık/ambiyansına göre
/// canlı cilt alt tonuyla 3'lü makyaj uyumu hesaplayan etkileşimli stil danışmanı.
class KombinLokasyonSayfasi extends StatefulWidget {
  final MakeupState state;
  final OutfitColorOption? initialOutfit;
  final LocationAmbience? initialLocation;
  final void Function(
    ContextMakeupPlan plan,
    OutfitColorOption outfit,
    LocationAmbience location,
  ) onApplyPlan;
  final void Function(OutfitColorOption outfit, LocationAmbience location)?
      onContextSelected;
  final ShoppingListController shoppingList;

  const KombinLokasyonSayfasi({
    super.key,
    required this.state,
    required this.onApplyPlan,
    required this.shoppingList,
    this.initialOutfit,
    this.initialLocation,
    this.onContextSelected,
  });

  @override
  State<KombinLokasyonSayfasi> createState() => _KombinLokasyonSayfasiState();
}

class _KombinLokasyonSayfasiState extends State<KombinLokasyonSayfasi> {
  late OutfitColorOption _selectedOutfit;
  late LocationAmbience _selectedLocation;
  bool _addedAll = false;
  final TextEditingController _occasionTextController = TextEditingController();
  BackendOccasionRecommendation? _backendRecommendation;
  bool _isQueryingBackend = false;

  @override
  void initState() {
    super.initState();
    _selectedOutfit = widget.initialOutfit ??
        widget.state.detectedOutfit?.matchedOption ??
        StyleContextCatalog.outfitColors.first;
    _selectedLocation =
        widget.initialLocation ?? StyleContextCatalog.locations[2];
  }

  @override
  void dispose() {
    _occasionTextController.dispose();
    super.dispose();
  }

  Future<void> _analyzeOccasionWithBackend() async {
    final text = _occasionTextController.text.trim();
    if (text.isEmpty || _isQueryingBackend) return;
    setState(() => _isQueryingBackend = true);
    final res = await BackendApiService.recommendOccasion(
      text: text,
      undertoneLabel: widget.state.skinToneLabel,
    );
    if (!mounted) return;
    final mappedLocation =
        BackendApiService.mapEnvironmentToLocation(res.detectedEnvironment);
    setState(() {
      _isQueryingBackend = false;
      _backendRecommendation = res;
      _selectedLocation = mappedLocation;
      _addedAll = false;
    });
    widget.onContextSelected?.call(_selectedOutfit, _selectedLocation);
  }

  void _openBackendUrlDialog() {
    final urlCtrl = TextEditingController(text: BackendApiService.activeBaseUrl);
    String? testStatus;
    bool testing = false;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: AppTheme.roseGold.withValues(alpha: 0.4)),
          ),
          title: const Row(
            children: [
              Icon(Icons.dns_outlined, color: AppTheme.roseGold, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Python Backend Sunucu Ayarı',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Emülatör: http://10.0.2.2:8000\nGerçek telefon (aynı Wi-Fi): http://192.168.1.X:8000',
                style: TextStyle(color: Colors.white60, fontSize: 11.2),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: urlCtrl,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'http://10.0.2.2:8000',
                  hintStyle: const TextStyle(color: Colors.white38),
                  filled: true,
                  fillColor: AppTheme.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              if (testStatus != null) ...[
                const SizedBox(height: 8),
                Text(
                  testStatus!,
                  style: TextStyle(
                    color: testStatus!.startsWith('Bağlı')
                        ? Colors.greenAccent
                        : Colors.amberAccent,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: testing
                  ? null
                  : () async {
                      setDialogState(() {
                        testing = true;
                        testStatus = 'Kontrol ediliyor...';
                      });
                      final ok = await BackendApiService.checkHealth(
                        baseUrl: urlCtrl.text.trim(),
                      );
                      setDialogState(() {
                        testing = false;
                        testStatus = ok
                            ? 'Bağlı: Python FastAPI sunucusu aktif!'
                            : 'Sunucuya ulaşılamadı (Yerel AI yedek devrede).';
                      });
                    },
              child: const Text(
                'Bağlantıyı Test Et',
                style: TextStyle(color: AppTheme.roseGold),
              ),
            ),
            FilledButton(
              onPressed: () {
                LocalStorageService.saveBackendBaseUrl(urlCtrl.text.trim());
                Navigator.of(ctx).pop();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Backend adresi kaydedildi: ${BackendApiService.activeBaseUrl}',
                      ),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
  }

  void _addAllToShoppingList(ContextMakeupPlan plan) {
    final entries = <(MakeupCategory, MakeupColorOption)>[
      (MakeupCategory.foundation, plan.foundation),
      (MakeupCategory.concealer, plan.concealer),
      (MakeupCategory.eyebrow, plan.eyebrow),
      (MakeupCategory.eyeshadow, plan.eyeshadow),
      (MakeupCategory.blush, plan.blush),
      (MakeupCategory.lip, plan.lip),
    ];

    for (final (cat, opt) in entries) {
      final eval = MakeupCompatibilityService.evaluateShade(
        category: cat,
        option: opt,
        skinToneLabel: widget.state.skinToneLabel,
        skinAnalysis: widget.state.skinAnalysis,
        outfit: _selectedOutfit,
        location: _selectedLocation,
      );
      widget.shoppingList.addIfAbsent(
        ShoppingListItem(
          category: cat,
          option: opt,
          compatibilityScore: eval.score,
          compatibilityNote: eval.explanation,
        ),
      );
    }

    setState(() => _addedAll = true);
  }

  @override
  Widget build(BuildContext context) {
    final plan = MakeupCompatibilityService.recommendForContext(
      skinToneLabel: widget.state.skinToneLabel,
      skinAnalysis: widget.state.skinAnalysis,
      outfit: _selectedOutfit,
      location: _selectedLocation,
    );

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: AppTheme.borderSubtle)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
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

                // Başlık
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.roseAccent.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.checkroom_rounded,
                        color: AppTheme.roseGold,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kombin & Lokasyon Uyumu',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Akıllı Öneri Motoru · Kıyafet algılama + mekan uyumu',
                            style: TextStyle(
                              color: Colors.white60,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Python Backend (ortam_onerici.py) Serbest Türkçe Etkinlik Asistanı
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppTheme.roseGold.withValues(alpha: 0.34),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.auto_awesome_rounded,
                            size: 15,
                            color: AppTheme.roseGold,
                          ),
                          const SizedBox(width: 6),
                          const Expanded(
                            child: Text(
                              'Etkinliğini Yaz (Python AI Öneri Motoru)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12.2,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Backend Sunucu Ayarı',
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 28,
                              minHeight: 28,
                            ),
                            onPressed: _openBackendUrlDialog,
                            icon: const Icon(
                              Icons.dns_outlined,
                              size: 16,
                              color: AppTheme.roseGold,
                            ),
                          ),
                          if (_backendRecommendation != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: (_backendRecommendation!.fromLiveBackend
                                        ? Colors.greenAccent
                                        : AppTheme.roseGold)
                                    .withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _backendRecommendation!.fromLiveBackend
                                    ? 'Backend Canlı'
                                    : 'Yerel AI',
                                style: TextStyle(
                                  color: _backendRecommendation!.fromLiveBackend
                                      ? Colors.greenAccent
                                      : AppTheme.roseGold,
                                  fontSize: 9.8,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _occasionTextController,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Örn: Akşam düğün var / Ofis toplantısı',
                                hintStyle: const TextStyle(
                                  color: Colors.white38,
                                  fontSize: 11.8,
                                ),
                                isDense: true,
                                filled: true,
                                fillColor:
                                    AppTheme.background.withValues(alpha: 0.65),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 9,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                    color: AppTheme.borderSubtle,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                    color: AppTheme.borderSubtle,
                                  ),
                                ),
                              ),
                              onSubmitted: (_) => _analyzeOccasionWithBackend(),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.roseAccent,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              minimumSize: Size.zero,
                            ),
                            onPressed: _isQueryingBackend
                                ? null
                                : _analyzeOccasionWithBackend,
                            child: _isQueryingBackend
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    'Analiz Et',
                                    style: TextStyle(fontSize: 12),
                                  ),
                          ),
                        ],
                      ),
                      if (_backendRecommendation != null) ...[
                        const SizedBox(height: 9),
                        Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: AppTheme.background.withValues(alpha: 0.58),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppTheme.borderSubtle),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${_backendRecommendation!.environmentTitle} · Yoğunluk ×${_backendRecommendation!.intensityMultiplier.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: AppTheme.roseGold,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Bitiş: ${_backendRecommendation!.finishRecommendation}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                ),
                              ),
                              Text(
                                'Göz: ${_backendRecommendation!.eyePalette.join(", ")} · Dudak: ${_backendRecommendation!.lipPalette.join(", ")}',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 10.8,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Kaçın: ${_backendRecommendation!.avoidNote}',
                                style: const TextStyle(
                                  color: Colors.amberAccent,
                                  fontSize: 10.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Canlı kameradan otomatik algılanan kıyafet rengi kartı
                if (widget.state.detectedOutfit != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF34D399).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFF34D399).withValues(alpha: 0.42),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: widget.state.detectedOutfit!.sampledColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white70, width: 1.8),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Kameradan Kıyafet Algılandı: ${widget.state.detectedOutfit!.matchedOption.name}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.2,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'Üst kıyafetinizden canlı okundu (%${widget.state.detectedOutfit!.confidencePercent} eşleşme)',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            final detectedOpt =
                                widget.state.detectedOutfit!.matchedOption;
                            setState(() {
                              _selectedOutfit = detectedOpt;
                              _addedAll = false;
                            });
                            widget.onContextSelected
                                ?.call(_selectedOutfit, _selectedLocation);
                          },
                          child: const Text(
                            'Kullan',
                            style: TextStyle(
                              color: Color(0xFF34D399),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.borderSubtle),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.camera_enhance_outlined,
                          size: 16,
                          color: AppTheme.roseGold,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Üst kıyafetiniz kamerada göründüğünde rengi otomatik algılanır; isterseniz aşağıdan manuel de seçebilirsiniz.',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // 1. Akıllı Öneri Sorusu: Bugün nereye gidiyorsun?
                const Text(
                  '1. Bugün nereye gidiyorsun? Gece daveti mi, ofis mi?',
                  style: TextStyle(
                    color: AppTheme.roseGold,
                    fontSize: 13.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: StyleContextCatalog.locations.map((loc) {
                    final selected = loc.id == _selectedLocation.id;
                    return ChoiceChip(
                      avatar: Icon(
                        loc.icon,
                        size: 16,
                        color: selected ? Colors.white : AppTheme.roseGold,
                      ),
                      label: Text(
                        loc.name,
                        style: const TextStyle(fontSize: 12),
                      ),
                      selected: selected,
                      selectedColor: AppTheme.roseAccent,
                      backgroundColor: AppTheme.surfaceElevated,
                      side: BorderSide(
                        color: selected
                            ? AppTheme.roseGold
                            : AppTheme.borderSubtle,
                      ),
                      onSelected: (_) {
                        setState(() {
                          _selectedLocation = loc;
                          _addedAll = false;
                        });
                        widget.onContextSelected
                            ?.call(_selectedOutfit, _selectedLocation);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 6),
                Text(
                  _selectedLocation.lightingSummary,
                  style: const TextStyle(color: Colors.white60, fontSize: 11.5),
                ),

                const SizedBox(height: 16),

                // 2. Kombin rengi seçimi
                const Text(
                  '2. Kombin / Kıyafet Rengin (Otomatik veya Manuel)',
                  style: TextStyle(
                    color: AppTheme.roseGold,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 68,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: StyleContextCatalog.outfitColors.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final outfit = StyleContextCatalog.outfitColors[index];
                      final selected = outfit.id == _selectedOutfit.id;
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedOutfit = outfit;
                            _addedAll = false;
                          });
                          widget.onContextSelected
                              ?.call(_selectedOutfit, _selectedLocation);
                        },
                        child: SizedBox(
                          width: 64,
                          child: Column(
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: outfit.color,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: selected
                                        ? AppTheme.roseGold
                                        : Colors.white30,
                                    width: selected ? 2.6 : 1.2,
                                  ),
                                  boxShadow: selected
                                      ? [
                                          BoxShadow(
                                            color: AppTheme.roseAccent
                                                .withValues(alpha: 0.45),
                                            blurRadius: 8,
                                          ),
                                        ]
                                      : null,
                                ),
                                child: selected
                                    ? Icon(
                                        Icons.check_rounded,
                                        size: 18,
                                        color: outfit.color.computeLuminance() >
                                                0.55
                                            ? Colors.black87
                                            : Colors.white,
                                      )
                                    : null,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                outfit.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color:
                                      selected ? Colors.white : Colors.white70,
                                  fontSize: 10.5,
                                  fontWeight: selected
                                      ? FontWeight.w600
                                      : FontWeight.normal,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 16),

                // 3. 3'lü Uyum Skoru & Otomatik Yoğunluk + Stilist Önerisi Kartı
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppTheme.roseGold.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [AppTheme.roseAccent, AppTheme.roseGold],
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              '%${plan.overallScore} Genel Uyum',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${_selectedOutfit.name} · ${_selectedLocation.name}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _UyumCubugu(
                              label: 'Cilt Tonu',
                              score: plan.skinHarmonyScore,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _UyumCubugu(
                              label: 'Kombin',
                              score: plan.outfitHarmonyScore,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _UyumCubugu(
                              label: 'Lokasyon',
                              score: plan.locationHarmonyScore,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        plan.stylistNote,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.background.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.borderSubtle),
                        ),
                        child: Text(
                          'Otomatik Yoğunluk: Ruj %${(plan.recommendedState.lipIntensity * 100).round()} · '
                          'Far %${(plan.recommendedState.eyeshadowIntensity * 100).round()} · '
                          'Allık %${(plan.recommendedState.blushIntensity * 100).round()} · '
                          'Ten %${(plan.recommendedState.foundationIntensity * 100).round()}',
                          style: const TextStyle(
                            color: AppTheme.roseGold,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _OneriHap(ad: 'Ten: ${plan.foundation.name}', color: plan.foundation.color),
                          _OneriHap(ad: 'Far: ${plan.eyeshadow.name}', color: plan.eyeshadow.color),
                          _OneriHap(ad: 'Allık: ${plan.blush.name}', color: plan.blush.color),
                          _OneriHap(ad: 'Ruj: ${plan.lip.name}', color: plan.lip.color),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                FilledButton.icon(
                  onPressed: () {
                    widget.onApplyPlan(plan, _selectedOutfit, _selectedLocation);
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.auto_awesome_rounded),
                  label: const Text('Kombin Makyajını Yüzümde Uygula'),
                ),

                const SizedBox(height: 10),

                OutlinedButton.icon(
                  onPressed: () => _addAllToShoppingList(plan),
                  icon: Icon(
                    _addedAll
                        ? Icons.check_circle_rounded
                        : Icons.shopping_bag_outlined,
                    color: _addedAll ? Colors.greenAccent : AppTheme.roseGold,
                  ),
                  label: Text(
                    _addedAll
                        ? 'Önerilen Ürünler Alışveriş Listene Eklendi'
                        : 'Önerilen 6 Ürünü Alışveriş Listeme Ekle',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UyumCubugu extends StatelessWidget {
  final String label;
  final int score;

  const _UyumCubugu({required this.label, required this.score});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(color: Colors.white60, fontSize: 10.5),
            ),
            Text(
              '%$score',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: (score / 100.0).clamp(0.0, 1.0),
            minHeight: 5,
            backgroundColor: Colors.white12,
            valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.roseGold),
          ),
        ),
      ],
    );
  }
}

class _OneriHap extends StatelessWidget {
  final String ad;
  final Color color;

  const _OneriHap({required this.ad, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 11,
            height: 11,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            ad,
            style: const TextStyle(color: Colors.white, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
