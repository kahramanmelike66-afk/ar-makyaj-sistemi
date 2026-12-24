import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../models/makeup_state.dart';
import '../models/psgan_transfer_models.dart';
import '../services/psgan_makeup_transfer_service.dart';
import '../theme/app_theme.dart';

/// PSGAN (Pose and Expression Robust Spatial-Aware Makeup Transfer)
/// özelleştirilebilir makyaj transferi alt sayfası.
class PsganTransferSayfasi extends StatefulWidget {
  final MakeupState currentState;
  final PsganMakeupStyle? initialStyle;
  final PsganTransferConfig initialConfig;
  final void Function(
    PsganMakeupStyle style,
    PsganTransferConfig config,
    MakeupState transferredState,
  ) onApplyTransfer;

  const PsganTransferSayfasi({
    super.key,
    required this.currentState,
    this.initialStyle,
    this.initialConfig = const PsganTransferConfig(),
    required this.onApplyTransfer,
  });

  @override
  State<PsganTransferSayfasi> createState() => _PsganTransferSayfasiState();
}

class _PsganTransferSayfasiState extends State<PsganTransferSayfasi> {
  final ImagePicker _picker = ImagePicker();
  late List<PsganMakeupStyle> _references;
  late PsganMakeupStyle _primaryStyle;
  late PsganTransferConfig _config;
  bool _isExtracting = false;
  String? _statusError;

  @override
  void initState() {
    super.initState();
    _references = List<PsganMakeupStyle>.from(
      PsganReferenceCatalog.studioReferences,
    );
    if (widget.initialStyle != null &&
        !_references.any((r) => r.id == widget.initialStyle!.id)) {
      _references.insert(0, widget.initialStyle!);
    }
    _primaryStyle = widget.initialStyle ?? _references.first;
    _config = widget.initialConfig;
  }

  Future<void> _pickReferenceFromGallery() async {
    setState(() {
      _isExtracting = true;
      _statusError = null;
    });

    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1080,
        imageQuality: 90,
      );
      if (picked == null) {
        if (!mounted) return;
        setState(() => _isExtracting = false);
        return;
      }

      final outcome = await PsganMakeupTransferService.extractStyleFromImageFile(
        picked.path,
        customName: 'Seçilen Referans',
      );
      if (!mounted) return;

      if (outcome.isSuccess) {
        final extracted = outcome.style!;
        setState(() {
          _references.insert(0, extracted);
          _primaryStyle = extracted;
          _isExtracting = false;
          _statusError = null;
        });
      } else {
        setState(() {
          _isExtracting = false;
          _statusError = outcome.errorMessage;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isExtracting = false;
        _statusError = 'Galeri açılırken hata oluştu: $e';
      });
    }
  }

  PsganMakeupStyle get _previewStyle {
    if (_config.secondaryStyle != null && _config.interpolationWeight > 0.01) {
      return PsganMakeupTransferService.interpolateStyles(
        _primaryStyle,
        _config.secondaryStyle!,
        _config.interpolationWeight,
      );
    }
    return _primaryStyle;
  }

  void _applyNow() {
    final transferred = PsganMakeupTransferService.buildTransferredState(
      primaryStyle: _primaryStyle,
      config: _config,
      currentState: widget.currentState,
    );
    widget.onApplyTransfer(_primaryStyle, _config, transferred);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final preview = _previewStyle;
    final secondaryCandidates =
        _references.where((r) => r.id != _primaryStyle.id).toList();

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
                    Icons.auto_awesome_motion_rounded,
                    color: AppTheme.roseGold,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PSGAN Makyaj Transferi',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'MDNet Stil Damıtımı · AMM 468-Nokta 3D Aktarım',
                          style: TextStyle(
                            color: AppTheme.roseGold,
                            fontSize: 11.2,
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
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Canlı Poz & İfade Dayanıklılığı Durum Bandı (AMM 468-Nokta Kilit)
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: const Color(0xFF34D399).withValues(alpha: 0.11),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: const Color(0xFF34D399).withValues(alpha: 0.38),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.verified_user_outlined,
                            color: Color(0xFF34D399),
                            size: 18,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.currentState.faceExpression != null
                                      ? 'Poz & İfade Kilitli · ${widget.currentState.faceExpression!.shortHudLabel} · Yaw ${widget.currentState.faceExpression!.headYawDeg.toStringAsFixed(0)}°'
                                      : 'Poz & İfade Dayanıklı 468-Nokta Piksel Hizalama Hazır',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.8,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Yüzünüzü yana çevirseniz veya gülseniz bile dişlere taşmadan ve bozulmadan yüzünüze tam oturur.',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 10.8,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // 1) Galeriden gerçek referans fotoğraf yükleme butonu
                    OutlinedButton.icon(
                      onPressed: _isExtracting ? null : _pickReferenceFromGallery,
                      icon: _isExtracting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppTheme.roseGold,
                              ),
                            )
                          : const Icon(
                              Icons.add_photo_alternate_outlined,
                              color: AppTheme.roseGold,
                            ),
                      label: Text(
                        _isExtracting
                            ? 'MDNet referans yüzü analiz ediyor...'
                            : 'Galeriden Referans Makyaj Fotoğrafı Seç',
                      ),
                    ),

                    if (_statusError != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.redAccent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.redAccent.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          _statusError!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 14),

                    // 2) Referans Stil Seçici (Stüdyo + Galeriden çıkarılanlar)
                    const Text(
                      'Referans Makyaj Stili (Kaynak A)',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 92,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _references.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final ref = _references[index];
                          final selected = ref.id == _primaryStyle.id;
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                _primaryStyle = ref;
                                if (_config.secondaryStyle?.id == ref.id) {
                                  _config = _config.copyWith(
                                    clearSecondaryStyle: true,
                                    interpolationWeight: 0.0,
                                  );
                                }
                              });
                            },
                            child: Container(
                              width: 144,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppTheme.roseAccent.withValues(alpha: 0.24)
                                    : AppTheme.surfaceElevated,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: selected
                                      ? AppTheme.roseGold
                                      : AppTheme.borderSubtle,
                                  width: selected ? 1.5 : 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      if (ref.imagePath != null &&
                                          File(ref.imagePath!).existsSync())
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          child: Image.file(
                                            File(ref.imagePath!),
                                            width: 26,
                                            height: 26,
                                            fit: BoxFit.cover,
                                          ),
                                        )
                                      else
                                        _MiniRenkPaleti(style: ref),
                                      const Spacer(),
                                      if (selected)
                                        const Icon(
                                          Icons.check_circle_rounded,
                                          size: 16,
                                          color: AppTheme.roseGold,
                                        ),
                                    ],
                                  ),
                                  const Spacer(),
                                  Text(
                                    ref.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    ref.sourceLabel,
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
                    ),

                    const SizedBox(height: 14),

                    // 3) Damıtılmış (Distilled) MDNet Bölgesel Renk Özeti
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
                          color: AppTheme.roseGold.withValues(alpha: 0.34),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  preview.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      Colors.greenAccent.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'MDNet %${preview.confidencePercent}',
                                  style: const TextStyle(
                                    color: Colors.greenAccent,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            preview.subtitle,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _BolgeRenkNoktasi(
                                label: 'Ten',
                                color: preview.foundationColor,
                                active: _config.transferSkin,
                              ),
                              _BolgeRenkNoktasi(
                                label: 'Kaş',
                                color: preview.eyebrowColor,
                                active: _config.transferBrows,
                              ),
                              _BolgeRenkNoktasi(
                                label: 'Far',
                                color: preview.eyeshadowColor,
                                active: _config.transferEyes,
                              ),
                              _BolgeRenkNoktasi(
                                label: 'Allık',
                                color: preview.blushColor,
                                active: _config.transferBlush,
                              ),
                              _BolgeRenkNoktasi(
                                label: 'Ruj',
                                color: preview.lipColor,
                                active: _config.transferLips,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // 4) PSGAN Bölgesel Kısmi Transfer (Partial Transfer)
                    const Text(
                      'Kısmi Transfer (Hangi Bölgeler Aktarılsın?)',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _BolgeSecimCipi(
                          label: 'Dudak',
                          selected: _config.transferLips,
                          onTap: () => setState(
                            () => _config = _config.copyWith(
                              transferLips: !_config.transferLips,
                            ),
                          ),
                        ),
                        _BolgeSecimCipi(
                          label: 'Göz Farı',
                          selected: _config.transferEyes,
                          onTap: () => setState(
                            () => _config = _config.copyWith(
                              transferEyes: !_config.transferEyes,
                            ),
                          ),
                        ),
                        _BolgeSecimCipi(
                          label: 'Allık',
                          selected: _config.transferBlush,
                          onTap: () => setState(
                            () => _config = _config.copyWith(
                              transferBlush: !_config.transferBlush,
                            ),
                          ),
                        ),
                        _BolgeSecimCipi(
                          label: 'Ten',
                          selected: _config.transferSkin,
                          onTap: () => setState(
                            () => _config = _config.copyWith(
                              transferSkin: !_config.transferSkin,
                            ),
                          ),
                        ),
                        _BolgeSecimCipi(
                          label: 'Kaş',
                          selected: _config.transferBrows,
                          onTap: () => setState(
                            () => _config = _config.copyWith(
                              transferBrows: !_config.transferBrows,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // 5) Transfer Şiddeti (α)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Transfer Yoğunluğu (α)',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '%${(_config.transferStrength * 100).round()}',
                          style: const TextStyle(
                            color: AppTheme.roseGold,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: _config.transferStrength,
                      min: 0.15,
                      max: 1.0,
                      onChanged: (v) => setState(
                        () => _config = _config.copyWith(transferStrength: v),
                      ),
                    ),

                    // 6) İki Referans Stil Karışımı (Interpolated Transfer λ)
                    const Text(
                      'İki Stili Karıştır (PSGAN Stil İnterpolasyonu)',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: const Text('Kapalı'),
                            selected: _config.secondaryStyle == null,
                            selectedColor: AppTheme.roseAccent,
                            backgroundColor: AppTheme.surfaceElevated,
                            labelStyle: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                            ),
                            onSelected: (_) => setState(
                              () => _config = _config.copyWith(
                                clearSecondaryStyle: true,
                                interpolationWeight: 0.0,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          ...secondaryCandidates.map((cand) {
                            final selected =
                                _config.secondaryStyle?.id == cand.id;
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(cand.name),
                                selected: selected,
                                selectedColor: AppTheme.roseAccent,
                                backgroundColor: AppTheme.surfaceElevated,
                                labelStyle: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                ),
                                onSelected: (_) => setState(
                                  () => _config = _config.copyWith(
                                    secondaryStyle: cand,
                                    interpolationWeight:
                                        _config.interpolationWeight <= 0.01
                                            ? 0.5
                                            : _config.interpolationWeight,
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),

                    if (_config.secondaryStyle != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _primaryStyle.name,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11.5,
                            ),
                          ),
                          Text(
                            'λ = ${(_config.interpolationWeight * 100).round()}%',
                            style: const TextStyle(
                              color: AppTheme.roseGold,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            _config.secondaryStyle!.name,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: _config.interpolationWeight,
                        min: 0.0,
                        max: 1.0,
                        onChanged: (v) => setState(
                          () => _config =
                              _config.copyWith(interpolationWeight: v),
                        ),
                      ),
                    ],

                    const SizedBox(height: 14),

                    FilledButton.icon(
                      onPressed: _applyNow,
                      icon: const Icon(Icons.auto_fix_high_rounded),
                      label: const Text('PSGAN Makyajını Yüzüme Transfer Et'),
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

class _MiniRenkPaleti extends StatelessWidget {
  final PsganMakeupStyle style;

  const _MiniRenkPaleti({required this.style});

  @override
  Widget build(BuildContext context) {
    final colors = [
      style.lipColor ?? AppTheme.roseAccent,
      style.eyeshadowColor ?? Colors.brown,
      style.blushColor ?? AppTheme.roseGold,
    ];
    return Row(
      children: colors
          .map(
            (c) => Container(
              width: 16,
              height: 16,
              margin: const EdgeInsets.only(right: 4),
              decoration: BoxDecoration(
                color: c,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white54, width: 1),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _BolgeRenkNoktasi extends StatelessWidget {
  final String label;
  final Color? color;
  final bool active;

  const _BolgeRenkNoktasi({
    required this.label,
    required this.color,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: active && color != null ? 1.0 : 0.35,
      child: Column(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: color ?? Colors.white12,
              shape: BoxShape.circle,
              border: Border.all(
                color: active ? AppTheme.roseGold : Colors.white24,
                width: 1.6,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 10.5),
          ),
        ],
      ),
    );
  }
}

class _BolgeSecimCipi extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _BolgeSecimCipi({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      selectedColor: AppTheme.roseAccent,
      checkmarkColor: Colors.white,
      backgroundColor: AppTheme.surfaceElevated,
      labelStyle: TextStyle(
        color: selected ? Colors.white : Colors.white70,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      onSelected: (_) => onTap(),
    );
  }
}
