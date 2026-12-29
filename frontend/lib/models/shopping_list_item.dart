import 'package:material_ui/material_ui.dart';
import 'makeup_category.dart';
import 'makeup_palette.dart';

/// Kullanıcının internetten almayı düşündüğü ve beğendiği kozmetik ürün kaydı.
class ShoppingListItem {
  final MakeupCategory category;
  final MakeupColorOption option;
  final int compatibilityScore; // 0 - 100
  final String compatibilityNote;

  const ShoppingListItem({
    required this.category,
    required this.option,
    required this.compatibilityScore,
    required this.compatibilityNote,
  });

  String get uniqueKey => '${category.name}:${option.id}';

  Map<String, dynamic> toJson() => {
        'category': category.name,
        'id': option.id,
        'code': option.code,
        'name': option.name,
        'subtitle': option.subtitle,
        'colorValue': option.color.toARGB32(),
        'finish': option.finish.name,
        'compatibilityScore': compatibilityScore,
        'compatibilityNote': compatibilityNote,
      };

  factory ShoppingListItem.fromJson(Map<String, dynamic> json) {
    final catName = (json['category'] ?? 'lip').toString();
    final category = MakeupCategory.values.firstWhere(
      (c) => c.name == catName,
      orElse: () => MakeupCategory.lip,
    );
    final finishName = (json['finish'] ?? 'natural').toString();
    final finish = MakeupFinish.values.firstWhere(
      (f) => f.name == finishName,
      orElse: () => MakeupFinish.natural,
    );
    final colorValue = (json['colorValue'] as num?)?.toInt() ?? 0xFFAF5762;
    return ShoppingListItem(
      category: category,
      option: MakeupColorOption(
        id: (json['id'] ?? 'saved').toString(),
        code: (json['code'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        subtitle: (json['subtitle'] ?? '').toString(),
        color: Color(colorValue),
        finish: finish,
      ),
      compatibilityScore: (json['compatibilityScore'] as num?)?.toInt() ?? 80,
      compatibilityNote: (json['compatibilityNote'] ?? '').toString(),
    );
  }
}

/// Uygulama genelinde (Karşılama, Katalog, Canlı Kamera, Kombin/Ortam)
/// paylaşılan hafif alışveriş listesi yöneticisi.
class ShoppingListController extends ChangeNotifier {
  final List<ShoppingListItem> _items = [];
  VoidCallback? onChanged;

  List<ShoppingListItem> get items => List.unmodifiable(_items);

  int get count => _items.length;

  void loadItems(List<ShoppingListItem> items) {
    _items
      ..clear()
      ..addAll(items);
    notifyListeners();
  }

  bool contains(MakeupCategory category, String optionId) {
    final key = '${category.name}:$optionId';
    return _items.any((e) => e.uniqueKey == key);
  }

  /// Ürün listede yoksa ekler, varsa çıkarır. Eklendiyse `true` döndürür.
  bool toggle(ShoppingListItem item) {
    final idx = _items.indexWhere((e) => e.uniqueKey == item.uniqueKey);
    if (idx >= 0) {
      _items.removeAt(idx);
      notifyListeners();
      onChanged?.call();
      return false;
    }
    _items.insert(0, item);
    notifyListeners();
    onChanged?.call();
    return true;
  }

  void addIfAbsent(ShoppingListItem item) {
    if (!contains(item.category, item.option.id)) {
      _items.insert(0, item);
      notifyListeners();
      onChanged?.call();
    }
  }

  void removeByKey(String uniqueKey) {
    final before = _items.length;
    _items.removeWhere((e) => e.uniqueKey == uniqueKey);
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
}

/// Uygulama genelinde kullanılan paylaşımlı alışveriş listesi örneği.
final ShoppingListController globalShoppingList = ShoppingListController();
