import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:kasirku/controllers/product_controller.dart';
import 'package:kasirku/theme/app_colors.dart';
import 'package:kasirku/theme/app_theme.dart';
import 'package:kasirku/views/widgets/dashed_divider.dart';
import 'package:kasirku/views/widgets/error_state.dart';
import 'package:kasirku/views/widgets/neubrutal_button.dart';
import 'package:kasirku/views/widgets/neubrutal_card.dart';
import 'package:material_ui/material_ui.dart';

/// Add / Edit Product form modeled strictly after Stitch visual reference
/// (`kasirku_tambah_produk_add_edit_product_form`).
/// Zero business logic inside view — all validation & persistence delegate to [ProductController].
class ProductFormView extends GetView<ProductController> {
  const ProductFormView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: true,
      appBar: _buildHeader(),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenMargin,
                  AppSpacing.lg,
                  AppSpacing.screenMargin,
                  AppSpacing.xl,
                ),
                child: Form(
                  key: controller.formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildBarcodeHighlightCard(),
                      const SizedBox(height: AppSpacing.lg),
                      _buildMainProductFormCard(),
                    ],
                  ),
                ),
              ),
            ),
            _buildStickyActionBar(),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildHeader() {
    return AppBar(
      backgroundColor: AppColors.surface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      leadingWidth: 64,
      leading: Center(
        child: GestureDetector(
          onTap: () => Get.back<void>(),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.border,
                width: AppBorders.width,
              ),
            ),
            child: const Icon(
              Icons.arrow_back_rounded,
              size: 20,
              color: AppColors.ink,
            ),
          ),
        ),
      ),
      title: Obx(
        () => Text(
          controller.isEditMode ? 'Ubah Produk' : 'Tambah Produk Baru',
          style: AppTextStyles.h2,
        ),
      ),
    );
  }

  Widget _buildBarcodeHighlightCard() {
    return NeubrutalCard(
      color: AppColors.secondary,
      radius: AppBorders.radiusXl,
      sharpCorner: NeubrutalSharpCorner.topRight,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Kode Barcode Produk',
            style: AppTextStyles.labelLg.copyWith(color: AppColors.ink),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: controller.barcodeController,
                  validator: controller.validateBarcode,
                  style: AppTextStyles.monoMd.copyWith(color: AppColors.ink),
                  cursorColor: AppColors.ink,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    hintText: 'Masukkan kode barcode',
                    hintStyle: AppTextStyles.monoSm.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    filled: true,
                    fillColor: AppColors.surface,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: AppBorders.solid,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: AppBorders.solid,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: AppBorders.solidThick,
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.error,
                        width: AppBorders.width,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              NeubrutalButton(
                label: 'Scan',
                leadingIcon: Icons.qr_code_scanner_rounded,
                variant: NeubrutalButtonVariant.primary,
                minHeight: 48,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                onPressed: controller.scanBarcodeForForm,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMainProductFormCard() {
    return NeubrutalCard(
      color: AppColors.surface,
      radius: AppBorders.radiusLg,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Obx(
        () => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (controller.formErrorMessage.value.isNotEmpty) ...[
              KasirkuStatusBanner.error(
                message: controller.formErrorMessage.value,
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            // Field 1: Nama Produk + Green valid checkmark badge
            Text('Nama Produk', style: AppTextStyles.labelLg),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: controller.nameController,
                    validator: controller.validateName,
                    textInputAction: TextInputAction.next,
                    style: AppTextStyles.bodyMd.copyWith(color: AppColors.ink),
                    cursorColor: AppColors.ink,
                    decoration: const InputDecoration(
                      hintText: 'Contoh: Kopi Kapal Api 165g',
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                AnimatedOpacity(
                  opacity: controller.isProductNameValid.value ? 1.0 : 0.3,
                  duration: const Duration(milliseconds: 150),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.success,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.border,
                        width: AppBorders.width,
                      ),
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 22,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            // Field 2: Kategori Pill Chips
            Text('Kategori', style: AppTextStyles.labelLg),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: ProductController.defaultCategories.map((category) {
                final isSelected =
                    controller.selectedCategory.value == category;
                return GestureDetector(
                  onTap: () => controller.selectCategory(category),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    constraints: const BoxConstraints(
                      minHeight: AppSpacing.minTouchTarget,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary : AppColors.surface,
                      borderRadius: AppBorders.pill,
                      border: Border.all(
                        color: AppColors.border,
                        width: AppBorders.width,
                      ),
                    ),
                    child: Text(
                      category,
                      style: AppTextStyles.labelLg.copyWith(
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Field 3: Harga Jual (Rp)
            Text('Harga Jual (Rp)', style: AppTextStyles.labelLg),
            const SizedBox(height: 6),
            TextFormField(
              controller: controller.priceController,
              validator: controller.validatePrice,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              style: AppTextStyles.priceMd,
              cursorColor: AppColors.ink,
              decoration: InputDecoration(
                hintText: '0',
                hintStyle: AppTextStyles.priceMd.copyWith(
                  color: AppColors.textSecondary,
                ),
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(left: 16, right: 6),
                  child: Center(
                    widthFactor: 1,
                    child: Text('Rp', style: AppTextStyles.labelLg),
                  ),
                ),
              ),
            ),

            const DashedDivider(
              color: AppColors.borderMuted,
              margin: EdgeInsets.symmetric(vertical: AppSpacing.lg),
            ),

            // Field 4 & 5: 2-Column Grid — Stok Awal & Batas Stok Min.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        controller.isEditMode ? 'Stok Saat Ini' : 'Stok Awal',
                        style: AppTextStyles.labelLg,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: controller.stockController,
                        validator: controller.validateStock,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        textAlign: TextAlign.center,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        style: AppTextStyles.priceMd,
                        cursorColor: AppColors.ink,
                        decoration: const InputDecoration(hintText: '0'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.gutter),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Batas Stok Min.',
                        style: AppTextStyles.labelLg,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: controller.minStockController,
                        validator: controller.validateMinStock,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        textAlign: TextAlign.center,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        style: AppTextStyles.priceMd,
                        cursorColor: AppColors.ink,
                        decoration: const InputDecoration(hintText: '5'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            // Helper Notification Callout
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primaryFixed,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.border,
                  width: AppBorders.width,
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.notifications_active_outlined,
                    size: 18,
                    color: AppColors.ink,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Notifikasi otomatis muncul jika stok ≤ ${controller.minStockPreview.value}',
                      style: AppTextStyles.labelSm.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStickyActionBar() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: AppBorders.solid),
      ),
      child: Obx(
        () => Row(
          children: [
            Expanded(
              flex: 35,
              child: NeubrutalButton(
                label: 'Batal',
                variant: NeubrutalButtonVariant.secondary,
                isFullWidth: true,
                minHeight: 48,
                onPressed: controller.isSaving.value
                    ? null
                    : () => Get.back<void>(),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              flex: 65,
              child: NeubrutalButton(
                label: controller.isEditMode
                    ? 'Simpan Perubahan'
                    : 'Simpan Produk',
                variant: NeubrutalButtonVariant.primary,
                isFullWidth: true,
                minHeight: 48,
                isLoading: controller.isSaving.value,
                onPressed: controller.saveProduct,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
