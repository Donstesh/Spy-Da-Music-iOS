import 'package:flutter/foundation.dart';
import '../core/models/cart_model.dart';

class CartProvider with ChangeNotifier {
  Cart _cart = Cart(items: []);

  Cart get cart => _cart;

  // Adds an item to the cart or updates quantity if it exists
  void addToCart(CartItem item) {
    _cart.addItem(item);
    notifyListeners();
    _persistCart();
  }

  // Removes an item from the cart by index
  void removeFromCart(int index) {
    _cart.removeItem(index);
    notifyListeners();
    _persistCart();
  }

  // Clears all items from the cart
  void clearCart() {
    _cart.clearCart();
    notifyListeners();
    _persistCart();
  }

  // Updates the quantity of a specific cart item
  void updateQuantity(int index, int newQuantity) {
    if (index >= 0 && index < _cart.items.length) {
      _cart.items[index].quantity = newQuantity;
      notifyListeners();
      _persistCart();
    }
  }

  // Loads cart from persistent storage
  void loadCart(Cart cart) {
    _cart = cart;
    notifyListeners();
  }

  // Gets the total number of items in cart (sum of quantities)
  int get itemCount => _cart.itemCount;

  // Gets the total price of all items in cart
  double get totalPrice => _cart.totalPrice;

  // Private method to persist cart to storage (e.g., SharedPreferences)
  Future<void> _persistCart() async {
    // Implement your persistence logic here
    // Example using shared_preferences:
    /*
    final prefs = await SharedPreferences.getInstance();
    final cartJson = jsonEncode(_cart.toJson());
    await prefs.setString('cart', cartJson);
    */
  }

  // Optional: Load cart from persistent storage
  Future<void> loadPersistedCart() async {
    // Implement your loading logic here
    /*
    final prefs = await SharedPreferences.getInstance();
    final cartJson = prefs.getString('cart');
    if (cartJson != null) {
      final cartMap = jsonDecode(cartJson);
      loadCart(Cart.fromJson(cartMap));
    }
    */
  }
}