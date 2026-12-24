import 'dart:async';
import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:material_ui/material_ui.dart';
import '../models/face_expression.dart';
import '../models/face_makeup_geometry.dart';
import '../models/live_telemetry.dart';
import '../models/makeup_state.dart';
import '../services/camera_image_converter.dart';
import '../services/color_calibration_service.dart';
import '../services/color_scanner_service.dart';
import '../services/face_detection_service.dart';
import '../services/face_geometry_smoother.dart';
import '../services/face_mesh_service.dart';
import '../services/face_shape_analyzer.dart';
import '../services/outfit_color_detector.dart';
import '../services/skin_tone_analyzer.dart';
import 'makeup_overlay_painter.dart';

/// Android cihaz kamerasını yöneten, Google ML Kit ile gerçek zamanlı yüz
/// konturlarını algılayan ve üzerine [MakeupOverlayPainter] çizen bileşen.
class AndroidKameraOnizleme extends StatefulWidget {
  final MakeupState makeupState;
  final bool useFrontCamera;
  final ValueChanged<bool>? onFaceDetectionChanged;
  final void Function(
    SkinAnalysisStatus status,
    String label,
    SkinToneResult? result,
  )? onSkinToneUpdated;
  final ValueChanged<FaceShapeResult>? onFaceShapeUpdated;
  final ValueChanged<FacialExpressionResult>? onExpressionUpdated;
  final ValueChanged<DetectedOutfitResult>? onOutfitColorDetected;
  final ValueChanged<bool>? onCameraSwitchAvailability;
  final ValueNotifier<LiveTelemetrySnapshot>? telemetryNotifier;
  final bool colorScannerActive;
  final ValueNotifier<Color>? centerSampledColorNotifier;

  const AndroidKameraOnizleme({
    super.key,
    required this.makeupState,
    this.useFrontCamera = true,
    this.onFaceDetectionChanged,
    this.onSkinToneUpdated,
    this.onFaceShapeUpdated,
    this.onExpressionUpdated,
    this.onOutfitColorDetected,
    this.onCameraSwitchAvailability,
    this.telemetryNotifier,
    this.colorScannerActive = false,
    this.centerSampledColorNotifier,
  });

  @override
  State<AndroidKameraOnizleme> createState() => _AndroidKameraOnizlemeState();
}

class _AndroidKameraOnizlemeState extends State<AndroidKameraOnizleme>
    with WidgetsBindingObserver {
  /// Birincil motor: 468 noktalı 3D Face Mesh + canlı mimik tespiti.
  final FaceMeshService _faceMeshService = FaceMeshService();

  /// Uzak mesafe (>2m) yedek yüz kontur motoru.
  final FaceDetectionService _fallbackFaceService = FaceDetectionService();
  final FaceGeometrySmoother _faceSmoother = FaceGeometrySmoother();

  CameraController? _controller;
  List<CameraDescription> _cameras = const [];
  CameraDescription? _activeCamera;

  final ValueNotifier<LiveOverlayFrame> _frameNotifier =
      ValueNotifier<LiveOverlayFrame>(const LiveOverlayFrame());
  bool _hadFace = false;
  FacialExpressionType? _lastReportedExpression;
  Color? _ambientSkinColor;
  InputImageRotation? _lockedRotation;
  int _consecutiveMisses = 0;
  int _probeIndex = 0;
  int _cameraGeneration = 0;
  bool _controllerReady = false;
  bool _isInitializing = true;
  bool _isProcessingFrame = false;
  String? _errorMessage;
  int _detectedFrameCounter = 0;
  int _processedFrameCounter = 0;
  int? _lastFrameTimestampUs;
  double _emaFps = 0.0;
  double _emaLatencyMs = 0.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeCamera();
  }

  @override
  void didUpdateWidget(covariant AndroidKameraOnizleme oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.useFrontCamera != widget.useFrontCamera) {
      _switchCamera();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      if (_controller != null || _isInitializing) {
        unawaited(_disposeController(updateUi: true));
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_controller == null && mounted) {
        unawaited(_initializeCamera());
      }
    }
  }

  Future<void> _initializeCamera() async {
    if (!mounted) return;
    setState(() {
      _isInitializing = true;
      _errorMessage = null;
    });

    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        if (!mounted) return;
        setState(() {
          _isInitializing = false;
          _errorMessage = 'Bu cihazda kullanılabilir kamera bulunamadı.';
        });
        return;
      }

      final hasFront = _cameras.any((c) => c.lensDirection == CameraLensDirection.front);
      final hasBack = _cameras.any((c) => c.lensDirection == CameraLensDirection.back);
      widget.onCameraSwitchAvailability?.call(hasFront && hasBack);

      final preferredDirection = widget.useFrontCamera
          ? CameraLensDirection.front
          : CameraLensDirection.back;

      final selected = _cameras.firstWhere(
        (c) => c.lensDirection == preferredDirection,
        orElse: () => _cameras.first,
      );

      await _startController(selected);
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _errorMessage = _turkishCameraError(e);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _errorMessage = 'Kamera başlatılırken bir hata oluştu: $e';
      });
    }
  }

  Future<void> _switchCamera() async {
    _faceSmoother.reset();
    _hadFace = false;
    _frameNotifier.value = const LiveOverlayFrame();
    _ambientSkinColor = null;
    _lockedRotation = null;
    _consecutiveMisses = 0;
    _probeIndex = 0;
    await _disposeController(updateUi: true);
    await _initializeCamera();
  }

  Future<void> _startController(CameraDescription camera) async {
    await _disposeController(updateUi: true);
    final generation = ++_cameraGeneration;

    final controller = CameraController(
      camera,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );

    await controller.initialize();
    if (!mounted || generation != _cameraGeneration) {
      try {
        await controller.dispose();
      } catch (_) {}
      return;
    }

    setState(() {
      _controller = controller;
      _activeCamera = camera;
      _controllerReady = true;
      _isInitializing = false;
    });

    // Önizleme yüzeyinin kararlı şekilde bağlanması için kısa gecikme sonrası akışı başlat.
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted || generation != _cameraGeneration || _controller != controller) {
      return;
    }

    try {
      await controller.startImageStream(_onCameraImage);
    } catch (_) {}
  }

  Future<void> _onCameraImage(CameraImage image) async {
    if (_isProcessingFrame || !mounted) return;
    final camera = _activeCamera;
    final controller = _controller;
    if (camera == null || controller == null) return;

    // Yapay bekleme (throttle) olmadan her yeni kare anında işlenir;
    // `_isProcessingFrame` zaten aynı anda yalnızca 1 kare işlenmesini garantiler.
    _isProcessingFrame = true;
    final frameWatch = Stopwatch()..start();

    try {
      final orientation = controller.value.deviceOrientation;
      final defaultRotation = CameraImageConverter.computeRotation(
        camera: camera,
        deviceOrientation: orientation,
      );
      if (defaultRotation == null) return;

      // Bazı emülatör webcam sürücüleri görüntüyü 0° dik verirken sensörü 90°
      // raporlayabilir; yüz bulunamazsa tüm yönelimleri otomatik tarayıp doğru
      // olanına kilitleniriz.
      final candidateRotations = <InputImageRotation>[
        defaultRotation,
        InputImageRotation.rotation0deg,
        InputImageRotation.rotation270deg,
        InputImageRotation.rotation90deg,
        InputImageRotation.rotation180deg,
      ];

      final InputImageRotation activeRotation;
      if (_lockedRotation != null && _consecutiveMisses < 18) {
        activeRotation = _lockedRotation!;
      } else {
        activeRotation =
            candidateRotations[_probeIndex % candidateRotations.length];
        _probeIndex++;
      }

      final fastInput = CameraImageConverter.toFastInputImageWithRotation(
        image: image,
        rotation: activeRotation,
      );
      if (fastInput == null) return;

      final uprightSize =
          CameraImageConverter.uprightImageSize(image, activeRotation);
      final isMirrored = camera.lensDirection == CameraLensDirection.front;

      FaceMakeupGeometry? rawFace;
      if (widget.makeupState.showFaceGuides) {
        // 3D 468-nokta tel kafes modu açıkken tam 3D Face Mesh çalışır;
        // hızlı baş dönüşünde ağ anlık kaçarsa aynı karede hızlı 2D kontur
        // motoruna düşerek 1 sn gecikme/donmayı tamamen önler.
        rawFace = await _faceMeshService.detectPrimaryMesh(
          inputImage: fastInput.inputImage,
          uprightImageSize: uprightSize,
          isMirrored: isMirrored,
          coordinateScale: fastInput.coordinateScale,
          includeTriangles: true,
        );
        rawFace ??= await _fallbackFaceService.detectPrimaryFace(
          inputImage: fastInput.inputImage,
          uprightImageSize: uprightSize,
          isMirrored: isMirrored,
          coordinateScale: fastInput.coordinateScale,
        );
      } else {
        // Normal canlı makyaj denemede ultra-düşük gecikmeli (~15-35ms)
        // hızlı yüz konturu + 0.02ms mimik motoru kullanılır -> yana baş
        // çevirmelerde gecikmesiz anlık kilitlenme!
        rawFace = await _fallbackFaceService.detectPrimaryFace(
          inputImage: fastInput.inputImage,
          uprightImageSize: uprightSize,
          isMirrored: isMirrored,
          coordinateScale: fastInput.coordinateScale,
        );
      }

      if (!mounted) return;

      if (rawFace != null) {
        _lockedRotation = activeRotation;
        _consecutiveMisses = 0;
      } else {
        _consecutiveMisses++;
      }

      final faceGeometry = _faceSmoother.update(rawFace);
      final hasFace = faceGeometry != null;
      if (_hadFace != hasFace) {
        _hadFace = hasFace;
        widget.onFaceDetectionChanged?.call(hasFace);
      }

      if (faceGeometry != null) {
        _detectedFrameCounter++;
        if (_detectedFrameCounter == 1) {
          widget.onSkinToneUpdated?.call(
            SkinAnalysisStatus.analyzing,
            'Cilt tonu analiz ediliyor...',
            null,
          );
        }
        // Canlı mimik değiştiğinde anında, aksi halde her 10 karede UI'yi güncelle
        final exp = faceGeometry.expression;
        if (exp != null &&
            (exp.primary != _lastReportedExpression ||
                _detectedFrameCounter % 10 == 0)) {
          _lastReportedExpression = exp.primary;
          widget.onExpressionUpdated?.call(exp);
        }
        // Ağır analizleri farklı karelere dağıtarak (staggered) hiçbir karede
        // CPU sıçraması/takılma oluşmamasını sağla.
        if (_detectedFrameCounter == 2 || _detectedFrameCounter % 36 == 2) {
          final shapeResult = FaceShapeAnalyzer.analyze(faceGeometry);
          if (shapeResult != null) {
            widget.onFaceShapeUpdated?.call(shapeResult);
          }
        }
        if (_detectedFrameCounter == 6 || _detectedFrameCounter % 36 == 14) {
          final outfitResult = OutfitColorDetector.detectFromCameraImage(
            image: image,
            rotation: activeRotation,
            geometry: faceGeometry,
            skinReferenceColor: _ambientSkinColor,
          );
          if (outfitResult != null) {
            widget.onOutfitColorDetected?.call(outfitResult);
          }
        }
        if (_detectedFrameCounter == 10 || _detectedFrameCounter % 36 == 26) {
          final tone = SkinToneAnalyzer.analyzeFromCameraImage(
            image: image,
            rotation: activeRotation,
            geometry: faceGeometry,
          );
          if (tone != null) {
            _ambientSkinColor = _ambientSkinColor == null
                ? tone.averageSkinColor
                : Color.lerp(_ambientSkinColor, tone.averageSkinColor, 0.35);
            if (_detectedFrameCounter >= 10) {
              widget.onSkinToneUpdated?.call(
                SkinAnalysisStatus.ready,
                tone.displayLabel,
                tone,
              );
            }
          }
        }
      }

      // Widget ağacını yeniden kurmadan (zero-rebuild) doğrudan CustomPaint'i yenile!
      _frameNotifier.value = LiveOverlayFrame(
        geometry: faceGeometry,
        ambientSkinColor: _ambientSkinColor,
        visibilityAlpha: _faceSmoother.visibility,
      );

      // Canlı performans ve akademik telemetri (FPS + takip gecikmesi ms + 3D açı)
      frameWatch.stop();
      final elapsedMs = frameWatch.elapsedMicroseconds / 1000.0;
      _emaLatencyMs = _emaLatencyMs == 0.0
          ? elapsedMs
          : _emaLatencyMs * 0.78 + elapsedMs * 0.22;

      final nowUs = DateTime.now().microsecondsSinceEpoch;
      if (_lastFrameTimestampUs != null) {
        final dtUs = nowUs - _lastFrameTimestampUs!;
        if (dtUs > 1000) {
          final instantFps = (1000000.0 / dtUs).clamp(1.0, 60.0);
          _emaFps = _emaFps == 0.0
              ? instantFps
              : _emaFps * 0.80 + instantFps * 0.20;
        }
      }
      _lastFrameTimestampUs = nowUs;
      _processedFrameCounter++;

      // Canlı Renk Okuyucu açıkken kamera merkezindeki ruj/kıyafet/dergi rengini oku
      final colorNotifier = widget.centerSampledColorNotifier;
      if (widget.colorScannerActive &&
          colorNotifier != null &&
          _processedFrameCounter % 2 == 0) {
        final sampled = ColorScannerService.sampleCenterColorFromCameraImage(
          image: image,
          neutralizeYellowCast: widget.makeupState.autoLightCalibration,
        );
        if (sampled != null) {
          colorNotifier.value =
              Color.lerp(colorNotifier.value, sampled, 0.65) ?? sampled;
        }
      }

      final telemetry = widget.telemetryNotifier;
      if (telemetry != null && _processedFrameCounter % 4 == 0) {
        telemetry.value = LiveTelemetrySnapshot(
          fps: _emaFps,
          trackingLatencyMs: _emaLatencyMs,
          headYawDeg: faceGeometry?.headYawDeg ?? 0.0,
          headPitchDeg: faceGeometry?.headPitchDeg ?? 0.0,
          headRollDeg: faceGeometry?.headRollDeg ?? 0.0,
          is3DMeshMode:
              widget.makeupState.showFaceGuides && (faceGeometry?.has3DMesh ?? false),
          skinLab: _ambientSkinColor != null
              ? ColorCalibrationService.srgbToLab(_ambientSkinColor!)
              : null,
          hasLiveSample: true,
        );
      }
    } catch (_) {
      // Tekil kare işleme hataları canlı akışı durdurmaz.
    } finally {
      _isProcessingFrame = false;
    }
  }

  String _turkishCameraError(CameraException e) {
    switch (e.code) {
      case 'CameraAccessDenied':
      case 'CameraAccessDeniedWithoutPrompt':
      case 'CameraAccessRestricted':
        return 'Kamera izni verilmedi. Lütfen uygulama ayarlarından kamera iznini açın.';
      default:
        return 'Kamera açılamadı (${e.code}): ${e.description ?? 'Bilinmeyen hata'}';
    }
  }

  Future<void> _disposeController({bool updateUi = false}) async {
    _cameraGeneration++;
    final controller = _controller;
    _controller = null;
    _controllerReady = false;
    if (controller == null) return;

    // CameraPreview'ı ağaçtan önce sök ki dispose edilmiş controller'da
    // buildPreview() asla çağrılmasın!
    if (updateUi && mounted) {
      setState(() {
        _isInitializing = true;
      });
      await WidgetsBinding.instance.endOfFrame;
    }

    try {
      if (controller.value.isStreamingImages) {
        await controller.stopImageStream();
      }
    } catch (_) {}

    try {
      await controller.dispose();
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _frameNotifier.dispose();
    unawaited(_disposeController(updateUi: false));
    unawaited(_faceMeshService.dispose());
    unawaited(_fallbackFaceService.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isInitializing) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: Colors.pinkAccent),
            SizedBox(height: 16),
            Text(
              'Kamera hazırlanıyor...',
              style: TextStyle(color: Colors.white70, fontSize: 15),
            ),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.videocam_off_rounded, color: Colors.white60, size: 52),
              const SizedBox(height: 14),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 15),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _initializeCamera,
                icon: const Icon(Icons.refresh),
                label: const Text('Tekrar Dene'),
              ),
            ],
          ),
        ),
      );
    }

    final controller = _controller;
    if (!_controllerReady ||
        controller == null ||
        !controller.value.isInitialized) {
      return const SizedBox.shrink();
    }

    final previewSize = controller.value.previewSize;
    final portraitPreviewWidth = previewSize?.height ?? 720;
    final portraitPreviewHeight = previewSize?.width ?? 1280;

    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: portraitPreviewWidth,
          height: portraitPreviewHeight,
          // CustomPaint'i doğrudan CameraPreview içine child olarak vererek
          // kamera pikselleriyle 1:1 birebir hizalama sağlıyoruz (baş hareketinde
          // en-boy oranı sapması ve yanağa kayma tamamen engellenir).
          child: CameraPreview(
            controller,
            key: ValueKey<int>(controller.cameraId),
            child: IgnorePointer(
              child: CustomPaint(
                painter: MakeupOverlayPainter(
                  frameListenable: _frameNotifier,
                  state: widget.makeupState,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
