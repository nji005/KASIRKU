import 'package:kasirku/helpers/currency_formatter.dart';

/// Centralized form validators with clear Indonesian error messages
/// for Login, Register, Add/Edit Product, and Cash Payment forms.
abstract final class FormValidator {
  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  static String? requiredField(String? value, {String fieldName = 'Kolom ini'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName wajib diisi';
    }
    return null;
  }

  static String? email(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Email wajib diisi';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Format email tidak valid';
    }
    return null;
  }

  static String? password(String? value, {int minLength = 6}) {
    final raw = value ?? '';
    if (raw.isEmpty) {
      return 'Kata sandi wajib diisi';
    }
    if (raw.length < minLength) {
      return 'Kata sandi minimal $minLength karakter';
    }
    return null;
  }

  static String? confirmPassword(String? value, String originalPassword) {
    final raw = value ?? '';
    if (raw.isEmpty) {
      return 'Konfirmasi kata sandi wajib diisi';
    }
    if (raw != originalPassword) {
      return 'Konfirmasi kata sandi tidak cocok';
    }
    return null;
  }

  static String? shopName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Nama warung / toko wajib diisi';
    }
    if (trimmed.length < 3) {
      return 'Nama warung minimal 3 karakter';
    }
    return null;
  }

  static String? productName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Nama produk wajib diisi';
    }
    if (trimmed.length < 2) {
      return 'Nama produk minimal 2 karakter';
    }
    return null;
  }

  static String? category(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Kategori produk wajib dipilih';
    }
    return null;
  }

  static String? barcode(String? value, {bool required = false}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required ? 'Kode barcode wajib diisi' : null;
    }
    if (trimmed.length < 4) {
      return 'Kode barcode minimal 4 karakter';
    }
    return null;
  }

  static String? price(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Harga produk wajib diisi';
    }
    final parsed = CurrencyFormatter.parse(trimmed);
    if (parsed == null || parsed <= 0) {
      return 'Harga harus lebih dari Rp 0';
    }
    return null;
  }

  static String? stock(String? value, {bool allowZero = true}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Jumlah stok wajib diisi';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null) {
      return 'Stok harus berupa angka bulat';
    }
    if (allowZero ? parsed < 0 : parsed <= 0) {
      return allowZero ? 'Stok tidak boleh negatif' : 'Stok minimal 1';
    }
    return null;
  }

  static String? minStock(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Batas stok minimum wajib diisi';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null || parsed < 0) {
      return 'Batas stok minimum tidak boleh negatif';
    }
    return null;
  }

  static String? cashPayment(String? value, int totalAmount) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Nominal uang tunai wajib diisi';
    }
    final paid = CurrencyFormatter.parse(trimmed);
    if (paid == null || paid <= 0) {
      return 'Nominal pembayaran tidak valid';
    }
    if (paid < totalAmount) {
      final kurang = CurrencyFormatter.format(totalAmount - paid);
      return 'Uang tunai kurang $kurang';
    }
    return null;
  }
}
