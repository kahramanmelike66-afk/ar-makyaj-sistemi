import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import '../models/live_telemetry.dart';
import '../models/makeup_state.dart';
import '../services/color_calibration_service.dart';
import '../theme/app_theme.dart';

/// İsteğe bağlı açılabilen ince akademik/teknik performans şeridi:
/// Canlı FPS, takip gecikmesi (ms), CIE L*a*b* cilt değerleri, CIEDE2000 (ΔE₀₀)
/// renk doğruluğu ve 3D baş açılarını (Yaw/Pitch/Roll) gösterir.
class CanliTelemetriSeridi extends StatelessWidget {
  final MakeupState state;
  final ValueListenable<LiveTelemetrySnapshot> telemetryListenable;

  const CanliTelemetriSeridi({
    super.key,
    required this.state,
    required this.telemetryListenable,
  });

  @override
  Widget build(BuildContext context) {
    final colorMetric = LiveTelemetryCalculator.computeColorAccuracy(state);

    return ValueListenableBuilder<LiveTelemetrySnapshot>(
      valueListenable: telemetryListenable,
      builder: (context, snap, _) {
        final LabColor? lab = state.skinAnalysis?.labColor ?? snap.skinLab;
        final yaw = snap.hasLiveSample
            ? snap.headYawDeg
            : (state.faceExpression?.headYawDeg ?? 0.0);
        final pitch = snap.hasLiveSample
            ? snap.headPitchDeg
            : (state.faceExpression?.headPitchDeg ?? 0.0);
        final roll = snap.hasLiveSample
            ? snap.headRollDeg
            : (state.faceExpression?.headRollDeg ?? 0.0);

        final fpsText = snap.hasLiveSample
            ? '${snap.fps.toStringAsFixed(1)} FPS'
            : '-- FPS';
        final latencyText = snap.hasLiveSample
            ? '${snap.trackingLatencyMs.round()} ms'
            : '-- ms';
        final fpsColor = !snap.hasLiveSample
            ? Colors.white70
            : (snap.fps >= 15.0
                ? Colors.greenAccent
                : (snap.fps >= 8.0 ? Colors.amberAccent : Colors.orangeAccent));
        final latencyColor = !snap.hasLiveSample
            ? Colors.white70
            : (snap.trackingLatencyMs <= 65.0
                ? Colors.greenAccent
                : (snap.trackingLatencyMs <= 120.0
                    ? Colors.amberAccent
                    : Colors.orangeAccent));

        final labText = lab != null
            ? 'L*${lab.l.toStringAsFixed(1)}  a*${_signed(lab.a)}  b*${_signed(lab.b)}'
            : 'L*--  a*--  b*--';
        final poseText =
            'Y:${_signedInt(yaw)}°  P:${_signedInt(pitch)}°  R:${_signedInt(roll)}°';
        final modeLabel =
            (snap.is3DMeshMode || state.showFaceGuides) ? '3D 468' : 'Hızlı AR';

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: const Color(0xD60C0E14),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: Colors.cyanAccent.withValues(alpha: 0.34),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _MetrikRozet(
                      label: 'FPS',
                      value: fpsText,
                      color: fpsColor,
                    ),
                    const SizedBox(width: 6),
                    _MetrikRozet(
                      label: 'GECİKME',
                      value: latencyText,
                      color: latencyColor,
                    ),
                    const SizedBox(width: 6),
                    _MetrikRozet(
                      label: 'ΔE₀₀',
                      value:
                          '${colorMetric.deltaE00.toStringAsFixed(1)} (%${colorMetric.accuracyPercent})',
                      color: AppTheme.roseGold,
                    ),
                    const SizedBox(width: 6),
                    _MetrikRozet(
                      label: 'TAKİP',
                      value: modeLabel,
                      color: Colors.cyanAccent,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'CIE Lab: $labText',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 10.2,
                        fontWeight: FontWeight.w600,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '3D: $poseText',
                    style: const TextStyle(
                      color: Colors.cyanAccent,
                      fontSize: 10.2,
                      fontWeight: FontWeight.w600,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  static String _signed(double v) =>
      v >= 0 ? '+${v.toStringAsFixed(1)}' : v.toStringAsFixed(1);

  static String _signedInt(double v) {
    final r = v.round();
    return r >= 0 ? '+$r' : '$r';
  }
}

class _MetrikRozet extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MetrikRozet({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label ',
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 9.2,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
