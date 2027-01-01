import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import '../models/lighting_simulation.dart';
import '../models/live_telemetry.dart';
import '../models/makeup_category.dart';
import '../models/makeup_palette.dart';
import '../models/makeup_state.dart';
import '../models/makeup_texture.dart';
import '../models/psgan_transfer_models.dart';
import '../models/saved_look_entry.dart';
import '../models/shopping_list_item.dart';
import '../models/style_context.dart';
import '../screens/alisveris_listesi_ekrani.dart';
import '../screens/lookbook_ekrani.dart';
import '../services/psgan_makeup_transfer_service.dart';
import '../services/store_product_matcher.dart';
import '../widgets/ai_pipeline_sayfasi.dart';
import '../widgets/android_kamera_onizleme.dart';
import '../widgets/bolunmus_karsilastirma_cizgisi.dart';
import '../widgets/cilt_tonu_oneri_sayfasi.dart';
import '../widgets/kombin_lokasyon_sayfasi.dart';
import '../widgets/kontrast_renk_sayfasi.dart';
import '../widgets/magaza_eslesme_sayfasi.dart';
import '../widgets/mua_teknik_sayfasi.dart';
import '../widgets/makyaj_kontrol_paneli.dart';
import '../widgets/mesh_mimik_sayfasi.dart';
import '../widgets/psgan_transfer_sayfasi.dart';
import '../widgets/renk_tarayici_katmani.dart';
import '../widgets/ust_bilgi_cubugu.dart';
import '../widgets/yuz_sekli_rehber_sayfasi.dart';

/// AR Makyaj Sistemi ana ekranı.
///
/// Test edilebilirlik için [kameraOnizleme] dışarıdan verilebilir; verilmezse
/// varsayılan olarak gerçek zamanlı [AndroidKameraOnizleme] başlatılır.
class AnaEkran extends StatefulWidget {
  final Widget? kameraOnizleme;
  final MakeupState? initialState;
  final bool openSkinAnalysisOnStart;
  final bool openStyleContextOnStart;
  final bool openFaceShapeOnStart;
  final bool openPsganTransferOnStart;
  final bool openAiPipelineOnStart;
  final ShoppingListController? shoppingList;

  const AnaEkran({
    super.key,
    this.kameraOnizleme,
    this.initialState,
    this.openSkinAnalysisOnStart = false,
    this.openStyleContextOnStart = false,
    this.openFaceShapeOnStart = false,
    this.openPsganTransferOnStart = false,
    this.openAiPipelineOnStart = false,
    this.shoppingList,
  });

  @override
  State<AnaEkran> createState() => _AnaEkranState();
}

class _AnaEkranState extends State<AnaEkran> {
  late MakeupState _durum;
  late final ShoppingListController _shoppingList;
  OutfitColorOption? _selectedOutfit;
  LocationAmbience? _selectedLocation;
  PsganMakeupStyle? _activePsganStyle;
  PsganTransferConfig _psganConfig = const PsganTransferConfig();
  bool _useFrontCamera = true;
  bool _canSwitchCamera = false;
  bool _showLightingBar = false;
  bool _showTelemetryBar = false;
  bool _showColorScanner = false;
  final ValueNotifier<LiveTelemetrySnapshot> _telemetryNotifier =
      ValueNotifier<LiveTelemetrySnapshot>(const LiveTelemetrySnapshot());
  final ValueNotifier<Color> _scannedColorNotifier =
      ValueNotifier<Color>(const Color(0xFFB35D68));
  final GlobalKey _captureBoundaryKey = GlobalKey();
  bool _isCapturingLook = false;

  Future<void> _captureLook() async {
    if (_isCapturingLook) return;
    _isCapturingLook = true;
    String? savedPath;
    try {
      // Gerçek kamera modunda sahnenin yüksek çözünürlüklü PNG görüntüsünü al.
      if (widget.kameraOnizleme == null) {
        final ctx = _captureBoundaryKey.currentContext;
        final ro = ctx?.findRenderObject();
        if (ro is RenderRepaintBoundary && ro.hasSize) {
          final ui.Image image = await ro
              .toImage(pixelRatio: 2.0)
              .timeout(const Duration(seconds: 2));
          final byteData = await image
              .toByteData(format: ui.ImageByteFormat.png)
              .timeout(const Duration(seconds: 2));
          if (byteData != null) {
            final pngBytes = byteData.buffer.asUint8List();
            final docs = await getApplicationDocumentsDirectory();
            final lookDir = Directory('${docs.path}/lookbook');
            if (!await lookDir.exists()) {
              await lookDir.create(recursive: true);
            }
            final file = File(
              '${lookDir.path}/look_${DateTime.now().millisecondsSinceEpoch}.png',
            );
            await file.writeAsBytes(pngBytes, flush: true);
            savedPath = file.path;
          }
        }
      }
    } catch (_) {
      // Test ortamı veya platform kanalı yoksa görselsiz kayıt yine oluşturulur.
    } finally {
      _isCapturingLook = false;
    }

    final hexMap = <String, String>{};
    if (_durum.lipColor != null && _durum.effectiveLipIntensity > 0) {
      hexMap['Ruj'] = StoreProductMatcher.colorToHex(_durum.lipColor!);
    }
    if (_durum.blushColor != null && _durum.effectiveBlushIntensity > 0) {
      hexMap['Allık'] = StoreProductMatcher.colorToHex(_durum.blushColor!);
    }
    if (_durum.eyeshadowColor != null &&
        _durum.effectiveEyeshadowIntensity > 0) {
      hexMap['Far'] = StoreProductMatcher.colorToHex(_durum.eyeshadowColor!);
    }
    if (_durum.foundationColor != null &&
        _durum.effectiveFoundationIntensity > 0) {
      hexMap['Fondöten'] =
          StoreProductMatcher.colorToHex(_durum.foundationColor!);
    }
    if (_durum.contourColor != null && _durum.effectiveContourIntensity > 0) {
      hexMap['Kontür'] = StoreProductMatcher.colorToHex(_durum.contourColor!);
    }
    if (_durum.lipLinerColor != null && _durum.effectiveLipLinerIntensity > 0) {
      hexMap['Dudak Kalemi'] =
          StoreProductMatcher.colorToHex(_durum.lipLinerColor!);
    }

    final lookNumber = globalLookbook.count + 1;
    final entry = SavedLookEntry(
      id: 'look_${DateTime.now().millisecondsSinceEpoch}',
      title: _activePsganStyle != null
          ? _activePsganStyle!.name
          : 'Görünüm #$lookNumber',
      createdAtIso: DateTime.now().toIso8601String(),
      imagePath: savedPath,
      skinToneLabel: _durum.skinToneLabel,
      seasonTitle: _durum.skinAnalysis?.armocromia12.displayTitle ?? '',
      appliedHexCodes: hexMap,
      foundationColorValue: _durum.foundationColor?.toARGB32(),
      concealerColorValue: _durum.concealerColor?.toARGB32(),
      contourColorValue: _durum.contourColor?.toARGB32(),
      eyebrowColorValue: _durum.eyebrowColor?.toARGB32(),
      eyeshadowColorValue: _durum.eyeshadowColor?.toARGB32(),
      blushColorValue: _durum.blushColor?.toARGB32(),
      lipLinerColorValue: _durum.lipLinerColor?.toARGB32(),
      lipColorValue: _durum.lipColor?.toARGB32(),
      foundationIntensity: _durum.foundationIntensity,
      concealerIntensity: _durum.concealerIntensity,
      contourIntensity: _durum.contourIntensity,
      eyebrowIntensity: _durum.eyebrowIntensity,
      eyeshadowIntensity: _durum.eyeshadowIntensity,
      blushIntensity: _durum.blushIntensity,
      lipLinerIntensity: _durum.lipLinerIntensity,
      lipIntensity: _durum.lipIntensity,
    );
    globalLookbook.add(entry);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('"${entry.title}" Lookbook\'a kaydedildi!'),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'Görünümlerim',
          textColor: const Color(0xFFD9C3A3),
          onPressed: () {
            if (!mounted) return;
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => LookbookEkrani(
                  controller: globalLookbook,
                  onKameradaDene: (restored) {
                    Navigator.of(context).pop();
                    setState(() {
                      _durum = restored.copyWith(showOriginal: false);
                    });
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _telemetryNotifier.dispose();
    _scannedColorNotifier.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _durum = widget.initialState ?? const MakeupState();
    _shoppingList = widget.shoppingList ?? globalShoppingList;
    if (widget.openSkinAnalysisOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _ciltTonuOnerisiniAc();
      });
    } else if (widget.openStyleContextOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _kombinLokasyonAc();
      });
    } else if (widget.openFaceShapeOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _yuzSekliRehberiniAc();
      });
    } else if (widget.openPsganTransferOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _psganTransferAc();
      });
    } else if (widget.openAiPipelineOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _aiPipelineAc();
      });
    }
  }

  void _onCategorySelected(MakeupCategory category) {
    setState(() {
      _durum = _durum.copyWith(selectedCategory: category);
    });
  }

  void _onIntensityChanged(double value) {
    setState(() {
      _durum = _durum.withActiveIntensity(value);
    });
  }

  void _onColorSelected(Color? color) {
    setState(() {
      _durum = _durum.withCategoryColor(_durum.selectedCategory, color);
    });
  }

  void _onPresetSelected(MakeupPreset preset) {
    setState(() {
      _durum = _durum.applyPreset(preset);
    });
  }

  void _onClearAll() {
    setState(() {
      _activePsganStyle = null;
      _durum = _durum.clearAllMakeup();
    });
  }

  void _onToggleOriginal() {
    setState(() {
      final nextOriginal = !_durum.showOriginal;
      _durum = _durum.copyWith(
        showOriginal: nextOriginal,
        splitCompareMode: nextOriginal ? false : _durum.splitCompareMode,
      );
    });
  }

  void _onToggleSplitCompare() {
    setState(() {
      final nextSplit = !_durum.splitCompareMode;
      _durum = _durum.copyWith(
        splitCompareMode: nextSplit,
        showOriginal: nextSplit ? false : _durum.showOriginal,
      );
    });
  }

  void _onSplitPositionChanged(double position) {
    setState(() {
      _durum = _durum.copyWith(splitPosition: position);
    });
  }

  void _onToggleGuides() {
    setState(() {
      _durum = _durum.copyWith(showFaceGuides: !_durum.showFaceGuides);
    });
  }

  void _onSwitchCamera() {
    setState(() {
      _useFrontCamera = !_useFrontCamera;
    });
  }

  void _onToggleLightingBar() {
    setState(() {
      _showLightingBar = !_showLightingBar;
    });
  }

  void _onToggleTelemetryBar() {
    setState(() {
      _showTelemetryBar = !_showTelemetryBar;
    });
  }

  void _onToggleColorScanner() {
    setState(() {
      _showColorScanner = !_showColorScanner;
    });
  }

  void _onApplyScannedColor(MakeupCategory category, Color color) {
    final minIntensity = (category == MakeupCategory.lip ||
            category == MakeupCategory.blush ||
            category == MakeupCategory.eyeshadow)
        ? 0.75
        : 0.55;

    setState(() {
      _showColorScanner = false;
      var updated = _durum
          .copyWith(selectedCategory: category, showOriginal: false)
          .withCategoryColor(category, color);
      if (updated.activeIntensity < minIntensity) {
        updated = updated.withActiveIntensity(minIntensity);
      }
      _durum = updated;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Taranan renk ${category.label} olarak yüzüne uygulandı!',
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _onSelectLightingMode(LightingMode mode) {
    setState(() {
      _durum = _durum.copyWith(lightingMode: mode, showOriginal: false);
    });
  }

  void _onToggleAutoLightCalibration() {
    setState(() {
      _durum = _durum.copyWith(
        autoLightCalibration: !_durum.autoLightCalibration,
      );
    });
  }

  void _onTextureSelected(MakeupTexture texture) {
    setState(() {
      _durum = _durum.withActiveTexture(texture);
    });
  }

  void _onToggleRoiOverlay() {
    setState(() {
      _durum = _durum.copyWith(showRoiOverlay: !_durum.showRoiOverlay);
    });
  }

  void _aiPipelineAc() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AiPipelineSayfasi(
        state: _durum,
        activePsganStyle: _activePsganStyle,
        onToggleRoiOverlay: _onToggleRoiOverlay,
        onApplyPsganRecommended: (style) {
          final transferred = PsganMakeupTransferService.buildTransferredState(
            primaryStyle: style,
            config: _psganConfig,
            currentState: _durum,
          );
          setState(() {
            _activePsganStyle = style;
            _durum = transferred;
          });
        },
        onOpenFullPsganStudio: _psganTransferAc,
      ),
    );
  }

  void _psganTransferAc() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PsganTransferSayfasi(
        currentState: _durum,
        initialStyle: _activePsganStyle,
        initialConfig: _psganConfig,
        onApplyTransfer: (style, config, transferredState) {
          setState(() {
            _activePsganStyle = style;
            _psganConfig = config;
            _durum = transferredState;
          });
        },
      ),
    );
  }

  void _meshMimikAc() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MeshMimikSayfasi(
        state: _durum,
        onToggle3DMeshOverlay: _onToggleGuides,
      ),
    );
  }

  void _yuzSekliRehberiniAc() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => YuzSekliRehberSayfasi(
        state: _durum,
        onSelectFaceShape: (result) {
          setState(() {
            _durum = _durum.copyWith(faceShapeResult: result);
          });
        },
        onTryBlushNow: () {
          setState(() {
            _durum = _durum.copyWith(
              selectedCategory: MakeupCategory.blush,
              blushColor: _durum.blushColor ?? MakeupCatalog.blushColors[1].color,
              blushIntensity: _durum.blushIntensity < 0.45 ? 0.55 : _durum.blushIntensity,
              showOriginal: false,
            );
          });
        },
      ),
    );
  }

  Color? _defaultShadeForCategory(MakeupCategory cat) => switch (cat) {
        MakeupCategory.foundation => MakeupCatalog.foundationColors[3].color,
        MakeupCategory.concealer => MakeupCatalog.concealerColors[2].color,
        MakeupCategory.contour => MakeupCatalog.contourColors[3].color,
        MakeupCategory.eyebrow => MakeupCatalog.eyebrowColors[2].color,
        MakeupCategory.eyeshadow => MakeupCatalog.eyeshadowColors[1].color,
        MakeupCategory.blush => MakeupCatalog.blushColors[1].color,
        MakeupCategory.lipLiner => MakeupCatalog.lipLinerColors[2].color,
        MakeupCategory.lip => MakeupCatalog.lipColors[0].color,
        MakeupCategory.preset => null,
      };

  Color? _currentColorForCategory(MakeupCategory cat) => switch (cat) {
        MakeupCategory.foundation => _durum.foundationColor,
        MakeupCategory.concealer => _durum.concealerColor,
        MakeupCategory.contour => _durum.contourColor,
        MakeupCategory.eyebrow => _durum.eyebrowColor,
        MakeupCategory.eyeshadow => _durum.eyeshadowColor,
        MakeupCategory.blush => _durum.blushColor,
        MakeupCategory.lipLiner => _durum.lipLinerColor,
        MakeupCategory.lip => _durum.lipColor,
        MakeupCategory.preset => null,
      };

  void _muaRehberiniAc() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MuaTeknikSayfasi(
        state: _durum,
        onTryCategoryOnCamera: (cat) {
          final existing = _currentColorForCategory(cat);
          final colorToUse = existing ?? _defaultShadeForCategory(cat);
          setState(() {
            var next = _durum.copyWith(
              selectedCategory: cat,
              showOriginal: false,
            );
            if (existing == null && colorToUse != null) {
              next = next.withCategoryColor(cat, colorToUse);
            }
            _durum = next;
          });
        },
      ),
    );
  }

  void _kontrastRengiAc() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => KontrastRenkSayfasi(
        state: _durum,
        onApplyContrastMakeup: (recommendedState) {
          setState(() {
            _durum = recommendedState.copyWith(
              faceDetected: _durum.faceDetected,
              showFaceGuides: _durum.showFaceGuides,
              showRoiOverlay: _durum.showRoiOverlay,
              lightingMode: _durum.lightingMode,
              autoLightCalibration: _durum.autoLightCalibration,
              faceShapeResult: _durum.faceShapeResult,
              faceExpression: _durum.faceExpression,
              detectedOutfit: _durum.detectedOutfit,
              showOriginal: false,
            );
          });
        },
        onApplySingleColor: (category, color) {
          setState(() {
            _durum = _durum.copyWith(selectedCategory: category);
          });
          _onColorSelected(color);
        },
        onOpenStoreMatch: _magazaEslesmeAc,
        onSelectDemoTone: (label, result) {
          setState(() {
            _durum = _durum.copyWith(
              skinToneLabel: label,
              skinAnalysis: result,
              analysisStatus: SkinAnalysisStatus.ready,
            );
          });
        },
      ),
    );
  }

  void _ciltTonuOnerisiniAc() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CiltTonuOneriSayfasi(
        state: _durum,
        onApplyPreset: _onPresetSelected,
        onApplySingleColor: (category, color) {
          setState(() {
            _durum = _durum.copyWith(selectedCategory: category);
          });
          _onColorSelected(color);
        },
        onOpenContrastColor: () {
          Navigator.of(context).pop();
          _kontrastRengiAc();
        },
        onSelectDemoTone: (label, result) {
          setState(() {
            _durum = _durum.copyWith(
              skinToneLabel: label,
              skinAnalysis: result,
              analysisStatus: SkinAnalysisStatus.ready,
            );
          });
        },
      ),
    );
  }

  void _kombinLokasyonAc() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => KombinLokasyonSayfasi(
        state: _durum,
        initialOutfit: _selectedOutfit,
        initialLocation: _selectedLocation,
        shoppingList: _shoppingList,
        onContextSelected: (outfit, location) {
          setState(() {
            _selectedOutfit = outfit;
            _selectedLocation = location;
          });
        },
        onApplyPlan: (plan, outfit, location) {
          setState(() {
            _selectedOutfit = outfit;
            _selectedLocation = location;
            _durum = plan.recommendedState.copyWith(
              faceDetected: _durum.faceDetected,
              showFaceGuides: _durum.showFaceGuides,
              showRoiOverlay: _durum.showRoiOverlay,
              lightingMode: _durum.lightingMode,
              faceShapeResult: _durum.faceShapeResult,
              faceExpression: _durum.faceExpression,
              detectedOutfit: _durum.detectedOutfit,
            );
          });
        },
      ),
    );
  }

  void _magazaEslesmeAc(
    MakeupCategory category,
    Color color,
    String shadeName,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MagazaEslesmeSayfasi(
        state: _durum,
        focusCategory: category,
        focusColor: color,
        focusShadeName: shadeName,
      ),
    );
  }

  void _alisverisListesiniAc() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AlisverisListesiEkrani(
          controller: _shoppingList,
          onKameradaDene: (yeniDurum) {
            setState(() {
              _durum = yeniDurum.copyWith(
                skinToneLabel: _durum.skinToneLabel,
                skinAnalysis: _durum.skinAnalysis,
                analysisStatus: _durum.analysisStatus,
                faceDetected: _durum.faceDetected,
              );
            });
            Navigator.of(context).pop();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kameraKatmani = widget.kameraOnizleme ??
        AndroidKameraOnizleme(
          makeupState: _durum,
          useFrontCamera: _useFrontCamera,
          onFaceDetectionChanged: (detected) {
            if (!mounted) return;
            setState(() {
              _durum = _durum.copyWith(
                faceDetected: detected,
                skinToneLabel: detected
                    ? _durum.skinToneLabel
                    : 'Cilt tonu bekleniyor',
                analysisStatus: detected
                    ? _durum.analysisStatus
                    : SkinAnalysisStatus.idle,
              );
            });
          },
          onSkinToneUpdated: (status, label, result) {
            if (!mounted) return;
            setState(() {
              _durum = _durum.copyWith(
                analysisStatus: status,
                skinToneLabel: label,
                skinAnalysis: result ?? _durum.skinAnalysis,
              );
            });
          },
          onFaceShapeUpdated: (shapeResult) {
            if (!mounted) return;
            if (_durum.faceShapeResult?.shape == shapeResult.shape &&
                _durum.faceShapeResult?.confidencePercent ==
                    shapeResult.confidencePercent) {
              return;
            }
            setState(() {
              _durum = _durum.copyWith(faceShapeResult: shapeResult);
            });
          },
          onExpressionUpdated: (expression) {
            if (!mounted) return;
            setState(() {
              _durum = _durum.copyWith(faceExpression: expression);
            });
          },
          onOutfitColorDetected: (outfitResult) {
            if (!mounted) return;
            if (_durum.detectedOutfit?.matchedOption.id ==
                    outfitResult.matchedOption.id &&
                _durum.detectedOutfit?.confidencePercent ==
                    outfitResult.confidencePercent) {
              return;
            }
            setState(() {
              _durum = _durum.copyWith(detectedOutfit: outfitResult);
            });
          },
          onCameraSwitchAvailability: (available) {
            if (!mounted || _canSwitchCamera == available) return;
            setState(() {
              _canSwitchCamera = available;
            });
          },
          telemetryNotifier: _telemetryNotifier,
          colorScannerActive: _showColorScanner,
          centerSampledColorNotifier: _scannedColorNotifier,
        );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              key: _captureBoundaryKey,
              child: Stack(
                children: [
                  Positioned.fill(child: kameraKatmani),
                  if (!_durum.showOriginal &&
                      _durum.lightingMode != LightingMode.natural)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: _OrtamIsigiAtmosferi(mode: _durum.lightingMode),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (_durum.splitCompareMode && !_durum.showOriginal)
            Positioned.fill(
              child: BolunmusKarsilastirmaCizgisi(
                position: _durum.splitPosition,
                onPositionChanged: _onSplitPositionChanged,
              ),
            ),
          if (widget.kameraOnizleme == null &&
              !_durum.faceDetected &&
              !_showColorScanner)
            IgnorePointer(
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                    ),
                  ),
                  child: const Text(
                    'Yüzünüzü kameraya doğrultun',
                    style: TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ),
              ),
            ),
          if (_showColorScanner)
            Positioned.fill(
              child: RenkTarayiciKatmani(
                sampledColorListenable: _scannedColorNotifier,
                initialCategory: _durum.selectedCategory,
                onTryColorOnFace: _onApplyScannedColor,
                onOpenStoreMatches: _magazaEslesmeAc,
                onClose: _onToggleColorScanner,
              ),
            ),
          Align(
            alignment: Alignment.topCenter,
            child: AnimatedBuilder(
              animation: _shoppingList,
              builder: (context, _) => UstBilgiCubugu(
                state: _durum,
                onToggleOriginal: _onToggleOriginal,
                onToggleSplitCompare: _onToggleSplitCompare,
                onToggleGuides: _onToggleGuides,
                onTapSkinTone: _ciltTonuOnerisiniAc,
                onTapContrastColor: _kontrastRengiAc,
                onTapMuaGuide: _muaRehberiniAc,
                onTapStyleContext: _kombinLokasyonAc,
                hasActiveStyleContext:
                    _selectedOutfit != null || _selectedLocation != null,
                onTapShoppingList: _alisverisListesiniAc,
                shoppingListCount: _shoppingList.count,
                onTapFaceShape: _yuzSekliRehberiniAc,
                onTapMeshExpression: _meshMimikAc,
                onTapPsganTransfer: _psganTransferAc,
                onTapAiPipeline: _aiPipelineAc,
                hasActivePsganTransfer: _activePsganStyle != null,
                showLightingBar: _showLightingBar,
                onToggleLightingBar: _onToggleLightingBar,
                onSelectLightingMode: _onSelectLightingMode,
                onToggleAutoLightCalibration: _onToggleAutoLightCalibration,
                showTelemetryBar: _showTelemetryBar,
                onToggleTelemetryBar: _onToggleTelemetryBar,
                telemetryListenable: _telemetryNotifier,
                showColorScanner: _showColorScanner,
                onToggleColorScanner: _onToggleColorScanner,
                onCaptureLook: _captureLook,
                onSwitchCamera: _canSwitchCamera ? _onSwitchCamera : null,
                onBack: Navigator.of(context).canPop()
                    ? () => Navigator.of(context).pop()
                    : null,
              ),
            ),
          ),
          if (!_showColorScanner)
            Align(
              alignment: Alignment.bottomCenter,
              child: MakyajKontrolPaneli(
                state: _durum,
                onCategorySelected: _onCategorySelected,
                onIntensityChanged: _onIntensityChanged,
                onColorSelected: _onColorSelected,
                onPresetSelected: _onPresetSelected,
                onTextureSelected: _onTextureSelected,
                onOpenStoreMatch: _magazaEslesmeAc,
                onClearAll: _onClearAll,
                activeOutfit: _selectedOutfit,
                activeLocation: _selectedLocation,
                shoppingList: _shoppingList,
              ),
            ),
        ],
      ),
      ),
    );
  }
}

/// Seçili ortam ışığı moduna (Gün Işığı / Ofis / Akşam / Gece Flaş) göre
/// tüm sahneye hafif atmosferik renk sıcaklığı ve vinyet uygulayan katman.
class _OrtamIsigiAtmosferi extends StatelessWidget {
  final LightingMode mode;

  const _OrtamIsigiAtmosferi({required this.mode});

  @override
  Widget build(BuildContext context) {
    final vignette = mode.vignetteStrength;
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: mode.overlayTint),
        if (vignette > 0)
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.0, -0.08),
                radius: mode == LightingMode.nightFlash ? 0.78 : 0.92,
                colors: [
                  mode == LightingMode.nightFlash
                      ? Colors.white.withValues(alpha: 0.12)
                      : Colors.transparent,
                  Colors.transparent,
                  Colors.black.withValues(alpha: vignette),
                ],
                stops: const [0.0, 0.52, 1.0],
              ),
            ),
          ),
      ],
    );
  }
}
