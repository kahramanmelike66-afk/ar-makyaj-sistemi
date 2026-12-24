import 'package:ar_makyaj_sistemi/models/live_telemetry.dart';
import 'package:ar_makyaj_sistemi/models/makeup_state.dart';
import 'package:ar_makyaj_sistemi/services/color_calibration_service.dart';
import 'package:ar_makyaj_sistemi/widgets/canli_telemetri_seridi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('LiveTelemetryCalculator geçerli ΔE00 ve % doğruluk skoru üretir', () {
    const state = MakeupState(lipColor: Color(0xFFA91B2B));
    final metric = LiveTelemetryCalculator.computeColorAccuracy(state);

    expect(metric.deltaE00, lessThan(2.0));
    expect(metric.accuracyPercent, greaterThanOrEqualTo(95));
  });

  testWidgets('CanliTelemetriSeridi canlı FPS, ms, CIE Lab ve 3D poz günceller',
      (WidgetTester tester) async {
    final notifier = ValueNotifier<LiveTelemetrySnapshot>(
      const LiveTelemetrySnapshot(
        fps: 24.5,
        trackingLatencyMs: 28.0,
        headYawDeg: 8.0,
        headPitchDeg: -3.0,
        headRollDeg: 2.0,
        skinLab: LabColor(68.2, 11.4, 16.5),
        hasLiveSample: true,
      ),
    );
    addTearDown(notifier.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CanliTelemetriSeridi(
            state: const MakeupState(),
            telemetryListenable: notifier,
          ),
        ),
      ),
    );

    expect(find.text('24.5 FPS'), findsOneWidget);
    expect(find.text('28 ms'), findsOneWidget);
    expect(find.textContaining('L*68.2'), findsOneWidget);
    expect(find.textContaining('Y:+8°'), findsOneWidget);
    expect(find.textContaining('P:-3°'), findsOneWidget);

    notifier.value = const LiveTelemetrySnapshot(
      fps: 29.0,
      trackingLatencyMs: 21.0,
      headYawDeg: -14.0,
      headPitchDeg: 4.0,
      headRollDeg: -1.0,
      is3DMeshMode: true,
      skinLab: LabColor(65.0, 10.0, 15.0),
      hasLiveSample: true,
    );
    await tester.pump();

    expect(find.text('29.0 FPS'), findsOneWidget);
    expect(find.text('21 ms'), findsOneWidget);
    expect(find.text('3D 468'), findsOneWidget);
    expect(find.textContaining('Y:-14°'), findsOneWidget);
  });
}
