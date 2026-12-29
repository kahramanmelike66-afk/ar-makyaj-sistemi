import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../models/makeup_category.dart';
import '../services/color_scanner_service.dart';
import '../theme/app_theme.dart';

/// Canlı kamera üzerine yerleşen gerçek ürün / elbise / dergi renk okuyucu
/// (hedef halkası + anlık `#HEX / RGB / CIE Lab` kartı + "Yüzümde Dene" &
/// "Mağazada Bul" & "Fotoğraftan Tara" aksiyonları).
class RenkTarayiciKatmani extends StatefulWidget {
  final ValueListenable<Color> sampledColorListenable;
  final MakeupCategory initialCategory;
  final void Function(MakeupCategory category, Color color) onTryColorOnFace;
  final void Function(MakeupCategory category, Color color, String label)
      onOpenStoreMatches;
  final VoidCallback onClose;

  const RenkTarayiciKatmani({
    super.key,
    required this.sampledColorListenable,
    required this.initialCategory,
    required this.onTryColorOnFace,
    required this.onOpenStoreMatches,
    required this.onClose,
  });

  @override
  State<RenkTarayiciKatmani> createState() => _RenkTarayiciKatmaniState();
}

class _RenkTarayiciKatmaniState extends State<RenkTarayiciKatmani> {
  static const List<MakeupCategory> _scannableCategories = [
    MakeupCategory.lip,
    MakeupCategory.lipLiner,
    MakeupCategory.blush,
    MakeupCategory.contour,
    MakeupCategory.eyeshadow,
    MakeupCategory.foundation,
    MakeupCategory.concealer,
    MakeupCategory.eyebrow,
  ];

  late MakeupCategory _targetCategory;
  Color? _lockedColor;
  String? _photoSourceLabel;
  bool _isPickingPhoto = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _targetCategory = widget.initialCategory == MakeupCategory.preset
        ? MakeupCategory.lip
        : widget.initialCategory;
  }

  Future<void> _pickPhotoAndScan() async {
    if (_isPickingPhoto) return;
    setState(() => _isPickingPhoto = true);
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 720,
        maxHeight: 720,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final extracted = ColorScannerService.extractColorFromImageBytes(bytes);
      if (!mounted) return;
      if (extracted != null) {
        setState(() {
          _lockedColor = extracted;
          _photoSourceLabel = 'Fotoğraftan Okundu';
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Fotoğraftan renk okunamadı, farklı bir görsel dene.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Galeri açılamadı.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isPickingPhoto = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Color>(
      valueListenable: widget.sampledColorListenable,
      builder: (context, liveColor, _) {
        final activeColor = _lockedColor ?? liveColor;
        final report = ColorScannerService.buildReport(
          color: activeColor,
          category: _targetCategory,
        );
        final top = report.topMatch;

        return Stack(
          children: [
            // Merkezdeki canlı hedef halkası (ruj, elbise veya dergiyi buraya tut!)
            Align(
              alignment: const Alignment(0, -0.04),
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    if (_lockedColor == null) {
                      _lockedColor = liveColor;
                      _photoSourceLabel = 'Kameradan Kilitlendi';
                    } else {
                      _lockedColor = null;
                      _photoSourceLabel = null;
                    }
                  });
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.68),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(
                        _lockedColor != null
                            ? '${_photoSourceLabel ?? 'Renk Kilitli'} · Canlıya dönmek için dokun'
                            : 'Ruju, elbiseyi veya dergiyi halkaya tut (kilitlemek için dokun)',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: 82,
                      height: 82,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: activeColor, width: 5),
                        boxShadow: [
                          BoxShadow(
                            color: activeColor.withValues(alpha: 0.55),
                            blurRadius: 16,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: activeColor.withValues(alpha: 0.35),
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Alt renk analiz ve hızlı işlem paneli
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                top: false,
                child: Container(
                  margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                  decoration: BoxDecoration(
                    color: AppTheme.surface.withValues(alpha: 0.96),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: AppTheme.roseGold.withValues(alpha: 0.45),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.55),
                        blurRadius: 20,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: activeColor,
                              shape: BoxShape.circle,
                              border:
                                  Border.all(color: Colors.white70, width: 2),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Text(
                                      'Canlı Renk Okuyucu',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    GestureDetector(
                                      onTap: () {
                                        Clipboard.setData(
                                          ClipboardData(
                                            text:
                                                '${report.hexCode} (${report.rgbText})',
                                          ),
                                        );
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Renk kodu kopyalandı: ${report.hexCode}',
                                            ),
                                            behavior: SnackBarBehavior.floating,
                                            duration:
                                                const Duration(seconds: 1),
                                          ),
                                        );
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTheme.roseGold
                                              .withValues(alpha: 0.2),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          report.hexCode,
                                          style: const TextStyle(
                                            color: AppTheme.roseGold,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${report.rgbText}  ·  L*${report.labColor.l.toStringAsFixed(0)} a*${report.labColor.a.toStringAsFixed(0)} b*${report.labColor.b.toStringAsFixed(0)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Tarayıcıyı kapat',
                            onPressed: widget.onClose,
                            icon: const Icon(
                              Icons.close_rounded,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),

                      if (top != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceElevated,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.greenAccent.withValues(alpha: 0.30),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.storefront_outlined,
                                color: Colors.greenAccent,
                                size: 15,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'En yakın: ${top.product.brand} ${top.product.shadeName} · ₺${top.product.priceTl} (${top.product.storeName})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.2,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '%${top.matchPercent}',
                                style: const TextStyle(
                                  color: Colors.greenAccent,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 8),

                      // Hedef kategori seçimi (hangi makyaj katmanı olarak denensin?)
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: _scannableCategories.map((cat) {
                            final selected = _targetCategory == cat;
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(cat.label),
                                selected: selected,
                                selectedColor: AppTheme.roseAccent,
                                backgroundColor: AppTheme.surfaceElevated,
                                labelStyle: TextStyle(
                                  color:
                                      selected ? Colors.white : Colors.white70,
                                  fontSize: 11,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                                visualDensity: VisualDensity.compact,
                                onSelected: (_) =>
                                    setState(() => _targetCategory = cat),
                              ),
                            );
                          }).toList(growable: false),
                        ),
                      ),

                      const SizedBox(height: 10),

                      // 3 Hızlı Aksiyon: Yüzümde Dene | Mağazada Bul | Fotoğraftan Tara
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppTheme.roseAccent,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 10,
                                ),
                              ),
                              onPressed: () => widget.onTryColorOnFace(
                                _targetCategory,
                                activeColor,
                              ),
                              icon: const Icon(
                                Icons.face_retouching_natural,
                                size: 17,
                              ),
                              label: const Text(
                                'Yüzümde Dene',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: FilledButton.tonalIcon(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppTheme.surfaceElevated,
                                foregroundColor: AppTheme.roseGold,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 10,
                                ),
                              ),
                              onPressed: () => widget.onOpenStoreMatches(
                                _targetCategory,
                                activeColor,
                                'Taranan Renk (${report.hexCode})',
                              ),
                              icon: const Icon(
                                Icons.storefront_outlined,
                                size: 17,
                              ),
                              label: const Text(
                                'Mağazada Bul',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 7),
                          Tooltip(
                            message: 'Fotoğraftan / Dergiden Renk Tara',
                            child: IconButton.filledTonal(
                              style: IconButton.styleFrom(
                                backgroundColor: AppTheme.surfaceElevated,
                                foregroundColor: Colors.white,
                              ),
                              onPressed:
                                  _isPickingPhoto ? null : _pickPhotoAndScan,
                              icon: _isPickingPhoto
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.photo_library_outlined,
                                      size: 19,
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
