import 'package:ar_makyaj_sistemi/models/makeup_category.dart';
import 'package:ar_makyaj_sistemi/models/makeup_palette.dart';
import 'package:ar_makyaj_sistemi/models/makeup_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MakeupState', () {
    test('varsayılan değerlerle doğru başlatılır', () {
      const state = MakeupState();
      expect(state.selectedCategory, MakeupCategory.lip);
      expect(state.lipIntensity, 0.6);
      expect(state.activeIntensity, 0.6);
      expect(state.showOriginal, isFalse);
      expect(state.analysisStatus, SkinAnalysisStatus.idle);
      expect(state.skinToneLabel, 'Cilt tonu bekleniyor');
      expect(state.hasAnyMakeup, isTrue);
    });

    test('aktif kategoriye göre yoğunluk güncellenir ve sınırlandırılır', () {
      const initial = MakeupState(selectedCategory: MakeupCategory.blush);
      final updated = initial.withActiveIntensity(1.5);
      expect(updated.blushIntensity, 1.0);
      expect(updated.activeIntensity, 1.0);

      final clampedLow = updated.withActiveIntensity(-0.2);
      expect(clampedLow.blushIntensity, 0.0);
    });

    test('hazır stil uygulandığında tüm katman renk ve yoğunlukları ayarlanır', () {
      const initial = MakeupState(showOriginal: true);
      final preset = MakeupCatalog.presets.first;
      final applied = initial.applyPreset(preset);

      expect(applied.selectedCategory, MakeupCategory.preset);
      expect(applied.selectedPresetId, preset.id);
      expect(applied.lipColor, preset.lipColor);
      expect(applied.blushColor, preset.blushColor);
      expect(applied.eyeshadowColor, preset.eyeshadowColor);
      expect(applied.showOriginal, isFalse);
      expect(applied.effectiveLipIntensity, closeTo(preset.lipIntensity, 0.001));

      final halfPreset = applied.withActiveIntensity(0.5);
      expect(
        halfPreset.effectiveLipIntensity,
        closeTo(preset.lipIntensity * 0.5, 0.001),
      );
    });

    test('clearAllMakeup tüm aktif renkleri ve hazır stili temizler', () {
      final presetApplied = const MakeupState().applyPreset(MakeupCatalog.presets[1]);
      final cleared = presetApplied.clearAllMakeup();

      expect(cleared.lipColor, isNull);
      expect(cleared.lipLinerColor, isNull);
      expect(cleared.blushColor, isNull);
      expect(cleared.contourColor, isNull);
      expect(cleared.eyeshadowColor, isNull);
      expect(cleared.selectedPresetId, isNull);
      expect(cleared.hasAnyMakeup, isFalse);
    });

    test('Kontür ve Dudak Kalemi renk ve yoğunluk güncellemeleri doğru çalışır',
        () {
      const initial = MakeupState();
      final withContour = initial
          .copyWith(selectedCategory: MakeupCategory.contour)
          .withCategoryColor(
            MakeupCategory.contour,
            MakeupCatalog.contourColors.first.color,
          )
          .withActiveIntensity(0.66);
      expect(withContour.contourColor, MakeupCatalog.contourColors.first.color);
      expect(withContour.contourIntensity, closeTo(0.66, 0.001));
      expect(withContour.effectiveContourIntensity, closeTo(0.66, 0.001));

      final withLiner = withContour
          .copyWith(selectedCategory: MakeupCategory.lipLiner)
          .withCategoryColor(
            MakeupCategory.lipLiner,
            MakeupCatalog.lipLinerColors[2].color,
          )
          .withActiveIntensity(0.72);
      expect(withLiner.lipLinerColor, MakeupCatalog.lipLinerColors[2].color);
      expect(withLiner.lipLinerIntensity, closeTo(0.72, 0.001));
      expect(withLiner.effectiveLipLinerIntensity, closeTo(0.72, 0.001));
    });
  });
}
