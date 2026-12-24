import 'package:material_ui/material_ui.dart';
import '../models/face_expression.dart';
import '../models/makeup_state.dart';
import '../theme/app_theme.dart';

/// 468 noktalı 3D Face Mesh durumu, 3D baş açıları ve gerçek zamanlı mimik
/// skorlarını gösteren alt sayfa (BottomSheet).
class MeshMimikSayfasi extends StatelessWidget {
  final MakeupState state;
  final VoidCallback onToggle3DMeshOverlay;

  const MeshMimikSayfasi({
    super.key,
    required this.state,
    required this.onToggle3DMeshOverlay,
  });

  @override
  Widget build(BuildContext context) {
    final exp = state.faceExpression ?? const FacialExpressionResult();
    final is3D = exp.is3DMeshActive;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.84,
      ),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: AppTheme.roseGold.withValues(alpha: 0.35)),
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
                    Icons.hub_outlined,
                    color: AppTheme.roseGold,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      '3D Face Mesh (468 Nokta) & Mimik',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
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
                    // Aktif 3D Ağ + Baskın Mimik Kartı
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppTheme.roseAccent.withValues(alpha: 0.22),
                            AppTheme.surfaceElevated,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppTheme.roseGold.withValues(alpha: 0.40),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  color: AppTheme.roseAccent.withValues(alpha: 0.25),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppTheme.roseGold,
                                    width: 1.5,
                                  ),
                                ),
                                child: Icon(
                                  exp.primary.icon,
                                  color: Colors.white,
                                  size: 26,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          exp.primary.label,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 18,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: (is3D
                                                    ? Colors.greenAccent
                                                    : Colors.amberAccent)
                                                .withValues(alpha: 0.16),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            is3D
                                                ? '${exp.meshPointCount} 3D Nokta'
                                                : 'Yüz bekleniyor',
                                            style: TextStyle(
                                              color: is3D
                                                  ? Colors.greenAccent
                                                  : Colors.amberAccent,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      exp.primary.makeupInsight,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12.2,
                                        height: 1.38,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              _AciKutusu(
                                label: 'Yaw (Sağ/Sol)',
                                value: '${exp.headYawDeg.toStringAsFixed(0)}°',
                              ),
                              const SizedBox(width: 8),
                              _AciKutusu(
                                label: 'Pitch (Yukarı)',
                                value: '${exp.headPitchDeg.toStringAsFixed(0)}°',
                              ),
                              const SizedBox(width: 8),
                              _AciKutusu(
                                label: 'Roll (Eğim)',
                                value: '${exp.headRollDeg.toStringAsFixed(0)}°',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // 3D Wireframe Mesh Toggle Butonu
                    FilledButton.icon(
                      onPressed: () {
                        onToggle3DMeshOverlay();
                        Navigator.of(context).pop();
                      },
                      icon: Icon(
                        state.showFaceGuides
                            ? Icons.grid_off_rounded
                            : Icons.grid_on_rounded,
                      ),
                      label: Text(
                        state.showFaceGuides
                            ? '3D 468 Nokta Mesh Ağını Gizle'
                            : '3D 468 Nokta Mesh Ağını Yüzümde Göster',
                      ),
                    ),

                    const SizedBox(height: 18),

                    const Text(
                      'Canlı Mimik Yoğunlukları',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),

                    _MimikCubugu(
                      label: 'Gülümseme',
                      value: exp.smileScore,
                      color: AppTheme.roseAccent,
                    ),
                    _MimikCubugu(
                      label: 'Ağız Açıklığı / Konuşma',
                      value: exp.mouthOpenScore,
                      color: Colors.amberAccent,
                    ),
                    _MimikCubugu(
                      label: 'Kaş Kaldırma / Şaşkınlık',
                      value: exp.browRaiseScore,
                      color: Colors.cyanAccent,
                    ),
                    _MimikCubugu(
                      label: 'Dudak Büzme',
                      value: exp.lipPuckerScore,
                      color: AppTheme.roseGold,
                    ),
                    _MimikCubugu(
                      label: 'Sol Göz Açıklığı',
                      value: exp.leftEyeOpenScore,
                      color: Colors.greenAccent,
                    ),
                    _MimikCubugu(
                      label: 'Sağ Göz Açıklığı',
                      value: exp.rightEyeOpenScore,
                      color: Colors.greenAccent,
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

class _AciKutusu extends StatelessWidget {
  final String label;
  final String value;

  const _AciKutusu({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: AppTheme.background.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.borderSubtle),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: const TextStyle(color: Colors.white60, fontSize: 10.5),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MimikCubugu extends StatelessWidget {
  final String label;
  final double value;
  final Color color;

  const _MimikCubugu({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (value.clamp(0.0, 1.0) * 100).round();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(color: Colors.white70, fontSize: 12.5),
              ),
              Text(
                '%$pct',
                style: TextStyle(
                  color: color,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: value.clamp(0.0, 1.0),
              minHeight: 7,
              backgroundColor: Colors.white12,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }
}
