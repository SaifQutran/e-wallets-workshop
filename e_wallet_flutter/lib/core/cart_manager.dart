// Simple global cart manager
class CartManager {
  static final List<Map<String, dynamic>> items = [];

  static void addItem(Map<String, dynamic> product) {
    // Basic implementation: if already in cart, increment quantity
    int index = items.indexWhere((element) => element['id'] == product['id']);
    if (index != -1) {
      items[index]['quantity'] = (items[index]['quantity'] ?? 1) + 1;
    } else {
      items.add({
        ...product,
        'quantity': 1,
      });
    }
  }

  static void clear() {
    items.clear();
  }

  static double get totalAmount {
    double total = 0;
    for (var item in items) {
      total += (item['price'] as num) * (item['quantity'] as num);
    }
    return total;
  }
}
