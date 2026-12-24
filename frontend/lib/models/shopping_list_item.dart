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
}

/// Uygulama genelinde (Karşılama, Katalog, Canlı Kamera, Kombin/Ortam)
/// paylaşılan hafif alışveriş listesi yöneticisi.
class ShoppingListController extends ChangeNotifier {
  final List<ShoppingListItem> _items = [];

  List<ShoppingListItem> get items => List.unmodifiable(_items);

  int get count => _items.length;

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
      return false;
    }
    _items.insert(0, item);
    notifyListeners();
    return true;
  }

  void addIfAbsent(ShoppingListItem item) {
    if (!contains(item.category, item.option.id)) {
      _items.insert(0, item);
      notifyListeners();
    }
  }

  void removeByKey(String uniqueKey) {
    _items.removeWhere((e) => e.uniqueKey == uniqueKey);
    notifyListeners();
  }

  void clear() {
    if (_items.isEmpty) return;
    _items.clear();
    notifyListeners();
  }
}

/// Uygulama genelinde kullanılan paylaşımlı alışveriş listesi örneği.
final ShoppingListController globalShoppingList = ShoppingListController();
