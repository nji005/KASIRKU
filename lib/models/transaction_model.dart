import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:kasirku/models/cart_item_model.dart';

/// Completed POS sales transaction stored offline-first in SQLite
/// (`transactions` table) and synced to Firestore (`users/{uid}/transactions`).
class TransactionModel {
  const TransactionModel({
    required this.id,
    required this.invoiceCode,
    required this.items,
    required this.total,
    required this.bayar,
    required this.kembalian,
    required this.tanggal,
    this.isSynced = false,
  });

  final String id;
  final String invoiceCode;
  final List<CartItemModel> items;
  final int total;
  final int bayar;
  final int kembalian;
  final DateTime tanggal;
  final bool isSynced;

  /// Sum of quantities across all items in this transaction.
  int get totalItems => items.fold(0, (totalQty, item) => totalQty + item.qty);

  /// Parses from Firestore / JSON map (`items` as List or JSON string, `isSynced` as bool or 0/1).
  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: (json['id'] ?? '').toString(),
      invoiceCode: (json['invoiceCode'] ?? '').toString(),
      items: _parseItems(json['items']),
      total: _parseInt(json['total']),
      bayar: _parseInt(json['bayar']),
      kembalian: _parseInt(json['kembalian']),
      tanggal: _parseDateTime(json['tanggal']),
      isSynced: _parseBool(json['isSynced']),
    );
  }

  /// Parses from SQLite row map (`items` as JSON string, `isSynced` as 0/1).
  factory TransactionModel.fromMap(Map<String, dynamic> map) =>
      TransactionModel.fromJson(map);

  /// Serializes for Firestore / JSON (`items` as list of maps, `isSynced` as bool).
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'invoiceCode': invoiceCode,
      'items': items.map((item) => item.toJson()).toList(),
      'total': total,
      'bayar': bayar,
      'kembalian': kembalian,
      'tanggal': tanggal.toIso8601String(),
      'isSynced': isSynced,
    };
  }

  /// Serializes for SQLite `transactions` table (`items` as JSON string, `isSynced` as 0 or 1).
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'invoiceCode': invoiceCode,
      'items': jsonEncode(items.map((item) => item.toJson()).toList()),
      'total': total,
      'bayar': bayar,
      'kembalian': kembalian,
      'tanggal': tanggal.toIso8601String(),
      'isSynced': isSynced ? 1 : 0,
    };
  }

  TransactionModel copyWith({
    String? id,
    String? invoiceCode,
    List<CartItemModel>? items,
    int? total,
    int? bayar,
    int? kembalian,
    DateTime? tanggal,
    bool? isSynced,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      invoiceCode: invoiceCode ?? this.invoiceCode,
      items: items ?? this.items,
      total: total ?? this.total,
      bayar: bayar ?? this.bayar,
      kembalian: kembalian ?? this.kembalian,
      tanggal: tanggal ?? this.tanggal,
      isSynced: isSynced ?? this.isSynced,
    );
  }

  static List<CartItemModel> _parseItems(dynamic raw) {
    if (raw == null) return const [];
    dynamic decoded = raw;
    if (raw is String) {
      if (raw.trim().isEmpty) return const [];
      try {
        decoded = jsonDecode(raw);
      } catch (_) {
        return const [];
      }
    }
    if (decoded is List) {
      return decoded
          .whereType<Map>()
          .map((e) => CartItemModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return const [];
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static bool _parseBool(dynamic value) {
    if (value is bool) return value;
    if (value is int) return value == 1;
    if (value is String) return value == '1' || value.toLowerCase() == 'true';
    return false;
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
    if (other is! TransactionModel) return false;
    if (other.items.length != items.length) return false;
    for (var i = 0; i < items.length; i++) {
      if (other.items[i] != items[i]) return false;
    }
    return other.id == id &&
        other.invoiceCode == invoiceCode &&
        other.total == total &&
        other.bayar == bayar &&
        other.kembalian == kembalian &&
        other.tanggal == tanggal &&
        other.isSynced == isSynced;
  }

  @override
  int get hashCode => Object.hash(
        id,
        invoiceCode,
        Object.hashAll(items),
        total,
        bayar,
        kembalian,
        tanggal,
        isSynced,
      );
}
