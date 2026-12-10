import 'package:kasirku/models/product_model.dart';

/// Single line item inside the active POS cart or a completed transaction receipt.
class CartItemModel {
  const CartItemModel({
    required this.product,
    required this.qty,
  });

  final ProductModel product;
  final int qty;

  /// Line subtotal in Rupiah (`product.harga * qty`).
  int get subtotal => product.harga * qty;

  factory CartItemModel.fromJson(Map<String, dynamic> json) {
    final rawProduct = json['product'];
    final product = rawProduct is Map<String, dynamic>
        ? ProductModel.fromJson(rawProduct)
        : rawProduct is Map
            ? ProductModel.fromJson(Map<String, dynamic>.from(rawProduct))
            : ProductModel.fromJson({
                'id': json['productId'] ?? '',
                'barcode': json['barcode'] ?? '',
                'nama': json['nama'] ?? '',
                'kategori': json['kategori'] ?? 'Lainnya',
                'harga': json['harga'] ?? 0,
                'stok': json['stok'] ?? 0,
                'minStok': json['minStok'] ?? 5,
                'imageUrl': json['imageUrl'],
                'updatedAt': DateTime.now().toIso8601String(),
              });

    final rawQty = json['qty'];
    final parsedQty = rawQty is int
        ? rawQty
        : rawQty is num
            ? rawQty.toInt()
            : int.tryParse(rawQty?.toString() ?? '') ?? 1;

    return CartItemModel(
      product: product,
      qty: parsedQty < 1 ? 1 : parsedQty,
    );
  }

  factory CartItemModel.fromMap(Map<String, dynamic> map) =>
      CartItemModel.fromJson(map);

  Map<String, dynamic> toJson() {
    return {
      'product': product.toJson(),
      'qty': qty,
      'subtotal': subtotal,
    };
  }

  Map<String, dynamic> toMap() => toJson();

  CartItemModel copyWith({
    ProductModel? product,
    int? qty,
  }) {
    return CartItemModel(
      product: product ?? this.product,
      qty: qty ?? this.qty,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CartItemModel &&
        other.product == product &&
        other.qty == qty;
  }

  @override
  int get hashCode => Object.hash(product, qty);
}
