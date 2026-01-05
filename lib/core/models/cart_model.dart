class CartItem {
  final int productId;
  final String name;
  final String image;
  final double price;
  final String? size;
  final String? color;
  int quantity;
  final String productType; // 'apparel', 'vinyl', 'promotional', or 'beat'
  final int? licenceId; // New field for beat store
  final String? licenceName; // New field for beat store
  final String? audioFile; // New field for beat store

  CartItem({
    required this.productId,
    required this.name,
    required this.image,
    required this.price,
    this.size,
    this.color,
    this.quantity = 1,
    required this.productType,
    this.licenceId,
    this.licenceName,
    this.audioFile,
  });

  double get totalPrice => price * quantity;

  Map<String, dynamic> toJson() => {
    'productId': productId,
    'name': name,
    'image': image,
    'price': price,
    'size': size,
    'color': color,
    'quantity': quantity,
    'productType': productType,
    'licenceId': licenceId,
    'licenceName': licenceName,
    'audioFile': audioFile,
  };

  factory CartItem.fromJson(Map<String, dynamic> json) => CartItem(
    productId: json['productId'],
    name: json['name'],
    image: json['image'],
    price: json['price'],
    size: json['size'],
    color: json['color'],
    quantity: json['quantity'],
    productType: json['productType'],
    licenceId: json['licenceId'],
    licenceName: json['licenceName'],
    audioFile: json['audioFile'],
  );
}

class Cart {
  final List<CartItem> items;

  Cart({required this.items});

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);

  double get totalPrice =>
      items.fold(0.0, (sum, item) => sum + item.totalPrice);

  void addItem(CartItem newItem) {
    // For apparel: check if item with same id, size and color exists
    // For beats: check if item with same id and licence exists
    final existingIndex = items.indexWhere((item) {
      if (newItem.productType == 'beat') {
        return item.productId == newItem.productId &&
            item.licenceId == newItem.licenceId;
      } else {
        return item.productId == newItem.productId &&
            item.size == newItem.size &&
            item.color == newItem.color;
      }
    });

    if (existingIndex >= 0) {
      // Update quantity if item exists
      items[existingIndex].quantity += newItem.quantity;
    } else {
      // Add new item
      items.add(newItem);
    }
  }

  void removeItem(int index) {
    items.removeAt(index);
  }

  void clearCart() {
    items.clear();
  }

  Map<String, dynamic> toJson() => {
    'items': items.map((item) => item.toJson()).toList(),
  };

  factory Cart.fromJson(Map<String, dynamic> json) => Cart(
    items: List<CartItem>.from(
        json['items'].map((x) => CartItem.fromJson(x))),
  );
}