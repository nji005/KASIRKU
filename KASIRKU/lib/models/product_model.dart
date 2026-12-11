import 'package:cloud_firestore/cloud_firestore.dart';

/// Product catalog item persisted in Firestore (`users/{uid}/products`)
/// and cached locally in SQLite (`products` table).
class ProductModel {
  const ProductModel({
    required this.id,
    required this.barcode,
    required this.nama,
    required this.kategori,
    required this.harga,
    required this.stok,
    this.minStok = 5,
    this.imageUrl,
    required this.updatedAt,
  });

  final String id;
  final String barcode;
  final String nama;
  final String kategori;
  final int harga;
  final int stok;
  final int minStok;
  final String? imageUrl;
  final DateTime updatedAt;

  bool get isLowStock => stok <= minStok;
  bool get isOutOfStock => stok <= 0;

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: (json['id'] ?? '').toString(),
      barcode: (json['barcode'] ?? '').toString(),
      nama: (json['nama'] ?? '').toString(),
      kategori: (json['kategori'] ?? 'Lainnya').toString(),
      harga: _parseInt(json['harga']),
      stok: _parseInt(json['stok']),
      minStok: _parseInt(json['minStok'], fallback: 5),
      imageUrl: (json['imageUrl'] as String?)?.trim().isEmpty == true
          ? null
          : json['imageUrl'] as String?,
      updatedAt: _parseDateTime(json['updatedAt']),
    );
  }

  factory ProductModel.fromMap(Map<String, dynamic> map) =>
      ProductModel.fromJson(map);

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'barcode': barcode,
      'nama': nama,
      'kategori': kategori,
      'harga': harga,
      'stok': stok,
      'minStok': minStok,
      'imageUrl': imageUrl,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  Map<String, dynamic> toMap() => toJson();

  ProductModel copyWith({
    String? id,
    String? barcode,
    String? nama,
    String? kategori,
    int? harga,
    int? stok,
    int? minStok,
    String? imageUrl,
    bool clearImageUrl = false,
    DateTime? updatedAt,
  }) {
    return ProductModel(
      id: id ?? this.id,
      barcode: barcode ?? this.barcode,
      nama: nama ?? this.nama,
      kategori: kategori ?? this.kategori,
      harga: harga ?? this.harga,
      stok: stok ?? this.stok,
      minStok: minStok ?? this.minStok,
      imageUrl: clearImageUrl ? null : (imageUrl ?? this.imageUrl),
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static int _parseInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }

  static DateTime _parseDateTime(dynamic value) {
    if (value is DateTime) return value;
    if (value is Timestamp) return value.toDate();
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value) ?? DateTime.now();
    }
    return DateTime.now();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ProductModel &&
        other.id == id &&
        other.barcode == barcode &&
        other.nama == nama &&
        other.kategori == kategori &&
        other.harga == harga &&
        other.stok == stok &&
        other.minStok == minStok &&
        other.imageUrl == imageUrl &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        barcode,
        nama,
        kategori,
        harga,
        stok,
        minStok,
        imageUrl,
        updatedAt,
      );
}
