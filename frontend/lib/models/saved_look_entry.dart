import 'package:material_ui/material_ui.dart';
import 'makeup_category.dart';
import 'makeup_state.dart';

/// Kullanıcının kameradan kaydettiği Öncesi/Sonrası makyaj görünümü (Lookbook).
class SavedLookEntry {
  final String id;
  final String title;
  final String createdAtIso;
  final String? imagePath;
  final String skinToneLabel;
  final String seasonTitle;
  final Map<String, String> appliedHexCodes;

  final int? foundationColorValue;
  final int? concealerColorValue;
  final int? eyebrowColorValue;
  final int? eyeshadowColorValue;
  final int? blushColorValue;
  final int? lipColorValue;

  final double foundationIntensity;
  final double concealerIntensity;
  final double eyebrowIntensity;
  final double eyeshadowIntensity;
  final double blushIntensity;
  final double lipIntensity;

  const SavedLookEntry({
    required this.id,
    required this.title,
    required this.createdAtIso,
    this.imagePath,
    required this.skinToneLabel,
    required this.seasonTitle,
    required this.appliedHexCodes,
    this.foundationColorValue,
    this.concealerColorValue,
    this.eyebrowColorValue,
    this.eyeshadowColorValue,
    this.blushColorValue,
    this.lipColorValue,
    this.foundationIntensity = 0.0,
    this.concealerIntensity = 0.0,
    this.eyebrowIntensity = 0.0,
    this.eyeshadowIntensity = 0.0,
    this.blushIntensity = 0.0,
    this.lipIntensity = 0.0,
  });

  MakeupState toMakeupState() {
    final activeCategory = lipColorValue != null
        ? MakeupCategory.lip
        : (blushColorValue != null
            ? MakeupCategory.blush
            : (eyeshadowColorValue != null
                ? MakeupCategory.eyeshadow
                : MakeupCategory.foundation));
    return MakeupState(
      selectedCategory: activeCategory,
      foundationColor:
          foundationColorValue != null ? Color(foundationColorValue!) : null,
      concealerColor:
          concealerColorValue != null ? Color(concealerColorValue!) : null,
      eyebrowColor:
          eyebrowColorValue != null ? Color(eyebrowColorValue!) : null,
      eyeshadowColor:
          eyeshadowColorValue != null ? Color(eyeshadowColorValue!) : null,
      blushColor: blushColorValue != null ? Color(blushColorValue!) : null,
      lipColor: lipColorValue != null ? Color(lipColorValue!) : null,
      foundationIntensity: foundationIntensity,
      concealerIntensity: concealerIntensity,
      eyebrowIntensity: eyebrowIntensity,
      eyeshadowIntensity: eyeshadowIntensity,
      blushIntensity: blushIntensity,
      lipIntensity: lipIntensity,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'createdAtIso': createdAtIso,
        'imagePath': imagePath,
        'skinToneLabel': skinToneLabel,
        'seasonTitle': seasonTitle,
        'appliedHexCodes': appliedHexCodes,
        'foundationColorValue': foundationColorValue,
        'concealerColorValue': concealerColorValue,
        'eyebrowColorValue': eyebrowColorValue,
        'eyeshadowColorValue': eyeshadowColorValue,
        'blushColorValue': blushColorValue,
        'lipColorValue': lipColorValue,
        'foundationIntensity': foundationIntensity,
        'concealerIntensity': concealerIntensity,
        'eyebrowIntensity': eyebrowIntensity,
        'eyeshadowIntensity': eyeshadowIntensity,
        'blushIntensity': blushIntensity,
        'lipIntensity': lipIntensity,
      };

  factory SavedLookEntry.fromJson(Map<String, dynamic> json) {
    final rawHex = json['appliedHexCodes'];
    final hexMap = <String, String>{};
    if (rawHex is Map) {
      rawHex.forEach((k, v) {
        hexMap[k.toString()] = v.toString();
      });
    }
    return SavedLookEntry(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Kayıtlı Görünüm').toString(),
      createdAtIso: (json['createdAtIso'] ?? '').toString(),
      imagePath: json['imagePath']?.toString(),
      skinToneLabel: (json['skinToneLabel'] ?? 'Cilt tonu bekleniyor').toString(),
      seasonTitle: (json['seasonTitle'] ?? '').toString(),
      appliedHexCodes: hexMap,
      foundationColorValue: (json['foundationColorValue'] as num?)?.toInt(),
      concealerColorValue: (json['concealerColorValue'] as num?)?.toInt(),
      eyebrowColorValue: (json['eyebrowColorValue'] as num?)?.toInt(),
      eyeshadowColorValue: (json['eyeshadowColorValue'] as num?)?.toInt(),
      blushColorValue: (json['blushColorValue'] as num?)?.toInt(),
      lipColorValue: (json['lipColorValue'] as num?)?.toInt(),
      foundationIntensity:
          (json['foundationIntensity'] as num?)?.toDouble() ?? 0.0,
      concealerIntensity:
          (json['concealerIntensity'] as num?)?.toDouble() ?? 0.0,
      eyebrowIntensity: (json['eyebrowIntensity'] as num?)?.toDouble() ?? 0.0,
      eyeshadowIntensity:
          (json['eyeshadowIntensity'] as num?)?.toDouble() ?? 0.0,
      blushIntensity: (json['blushIntensity'] as num?)?.toDouble() ?? 0.0,
      lipIntensity: (json['lipIntensity'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

/// Uygulama genelinde paylaşılan kalıcı Lookbook (Kayıtlı Görünümlerim) yöneticisi.
class LookbookController extends ChangeNotifier {
  final List<SavedLookEntry> _items = [];
  VoidCallback? onChanged;

  List<SavedLookEntry> get items => List.unmodifiable(_items);
  int get count => _items.length;

  void add(SavedLookEntry entry) {
    _items.insert(0, entry);
    notifyListeners();
    onChanged?.call();
  }

  void removeById(String id) {
    final before = _items.length;
    _items.removeWhere((e) => e.id == id);
    if (_items.length != before) {
      notifyListeners();
      onChanged?.call();
    }
  }

  void clear() {
    if (_items.isEmpty) return;
    _items.clear();
    notifyListeners();
    onChanged?.call();
  }

  void loadFromJsonList(List<dynamic> rawList) {
    _items.clear();
    for (final raw in rawList) {
      if (raw is Map<String, dynamic>) {
        _items.add(SavedLookEntry.fromJson(raw));
      } else if (raw is Map) {
        _items.add(SavedLookEntry.fromJson(Map<String, dynamic>.from(raw)));
      }
    }
    notifyListeners();
  }

  List<Map<String, dynamic>> toJsonList() =>
      _items.map((e) => e.toJson()).toList(growable: false);
}

final LookbookController globalLookbook = LookbookController();
