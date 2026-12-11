import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:kasirku/controllers/cart_controller.dart';
import 'package:kasirku/helpers/currency_formatter.dart';
import 'package:kasirku/models/cart_item_model.dart';
import 'package:kasirku/theme/app_colors.dart';
import 'package:kasirku/theme/app_theme.dart';
import 'package:kasirku/views/widgets/dashed_divider.dart';
import 'package:kasirku/views/widgets/empty_state.dart';
import 'package:kasirku/views/widgets/error_state.dart';
import 'package:kasirku/views/widgets/neubrutal_button.dart';
import 'package:kasirku/views/widgets/neubrutal_card.dart';
import 'package:material_ui/material_ui.dart';

/// Cart & Cash Payment Checkout screen modeled strictly after Stitch reference
/// (`kasirku_keranjang_pembayaran_cart_checkout_screen`).
/// Zero business logic in view — all calculations & checkout delegate to [CartController].
class CartCheckoutView extends GetView<CartController> {
  const CartCheckoutView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: true,
      appBar: _buildHeader(context),
      body: SafeArea(
        top: false,
        child: Obx(() {
          if (controller.cartItems.isEmpty) {
            return EmptyState(
              icon: Icons.shopping_cart_outlined,
              title: 'Keranjang Masih Kosong',
              message:
                  'Tambahkan produk dari halaman kasir atau pindai barcode untuk memulai pembayaran.',
              actionLabel: 'Kembali ke Kasir',
              actionIcon: Icons.point_of_sale_outlined,
              onAction: () => Get.back<void>(),
            );
          }

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenMargin,
                    AppSpacing.lg,
                    AppSpacing.screenMargin,
                    AppSpacing.xl,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (controller.cartNotice.value.isNotEmpty) ...[
                        KasirkuStatusBanner.error(
                          message: controller.cartNotice.value,
                          actionLabel: 'Tutup',
                          onAction: controller.dismissCartNotice,
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      // 1. Cart Items List
                      ...List.generate(controller.cartItems.length, (index) {
                        final item = controller.cartItems[index];
                        return Padding(
                          padding: EdgeInsets.only(
                            bottom: index == controller.cartItems.length - 1
                                ? AppSpacing.lg
                                : AppSpacing.gutter,
                          ),
                          child: _CartItemCard(
                            item: item,
                            onIncrement: () =>
                                controller.incrementQty(item.product.id),
                            onDecrement: () =>
                                controller.decrementQty(item.product.id),
                            onRemove: () =>
                                controller.removeItem(item.product.id),
                          ),
                        );
                      }),
                      // 2. Cash Payment Input Card
                      _buildCashPaymentCard(),
                    ],
                  ),
                ),
              ),
              // 3. Bottom Split White-Blue Checkout Summary Panel
              _buildBottomSplitCheckoutPanel(),
            ],
          );
        }),
      ),
    );
  }

  PreferredSizeWidget _buildHeader(BuildContext context) {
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
            width: AppSpacing.minTouchTarget,
            height: AppSpacing.minTouchTarget,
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
          'Keranjang (${controller.totalItems} Item)',
          style: AppTextStyles.h2,
        ),
      ),
      actions: [
        Obx(() {
          if (controller.cartItems.isEmpty) {
            return const SizedBox(width: AppSpacing.lg);
          }
          return Padding(
            padding: const EdgeInsets.only(right: AppSpacing.md),
            child: Center(
              child: GestureDetector(
                onTap: controller.clearCart,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 38),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.tertiaryFixed,
                    borderRadius: AppBorders.pill,
                    border: Border.all(
                      color: AppColors.border,
                      width: AppBorders.width,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'Hapus Semua',
                    style: AppTextStyles.labelSm.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildCashPaymentCard() {
    final change = controller.changeAmount;
    final hasCashInput = controller.cashReceived.value > 0;
    final isShort = change < 0;

    return NeubrutalCard(
      color: AppColors.surface,
      radius: 20,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Form(
        key: controller.checkoutFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Pembayaran Tunai', style: AppTextStyles.h2),
                const Icon(
                  Icons.payments_outlined,
                  size: 22,
                  color: AppColors.ink,
                ),
              ],
            ),
            const DashedDivider(
              color: AppColors.dashedDivider,
              margin: EdgeInsets.symmetric(vertical: AppSpacing.md),
            ),
            if (controller.checkoutError.value.isNotEmpty) ...[
              KasirkuStatusBanner.error(
                message: controller.checkoutError.value,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            Text(
              'Uang Diterima',
              style: AppTextStyles.labelSm.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            // Flat 3px Marigold Yellow bottom-lip cash input
            Container(
              padding: const EdgeInsets.only(bottom: AppBorders.searchLipWidth),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextFormField(
                controller: controller.cashInputController,
                validator: controller.validateCashInput,
                onChanged: controller.onCashInputChanged,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                style: AppTextStyles.priceLg,
                cursorColor: AppColors.ink,
                decoration: InputDecoration(
                  hintText: '0',
                  hintStyle: AppTextStyles.priceLg.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  filled: true,
                  fillColor: AppColors.surface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  prefixIcon: Padding(
                    padding: const EdgeInsets.only(left: 14, right: 6),
                    child: Center(
                      widthFactor: 1,
                      child: Text('Rp', style: AppTextStyles.h2),
                    ),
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
            const SizedBox(height: AppSpacing.md),
            // Quick-Cash Denomination Pill Chips
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                _QuickCashChip(
                  label: 'Uang Pas',
                  isSelected: controller.selectedQuickCash.value == 'exact',
                  onTap: () => controller.selectQuickCash('exact'),
                ),
                _QuickCashChip(
                  label: 'Rp 20.000',
                  isSelected: controller.selectedQuickCash.value == '20000',
                  onTap: () => controller.selectQuickCash('20000'),
                ),
                _QuickCashChip(
                  label: 'Rp 50.000',
                  isSelected: controller.selectedQuickCash.value == '50000',
                  onTap: () => controller.selectQuickCash('50000'),
                ),
                _QuickCashChip(
                  label: 'Rp 100.000',
                  isSelected: controller.selectedQuickCash.value == '100000',
                  onTap: () => controller.selectQuickCash('100000'),
                ),
              ],
            ),
            const DashedDivider(
              color: AppColors.dashedDivider,
              margin: EdgeInsets.symmetric(vertical: AppSpacing.md),
            ),
            // Change Calculation Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Kembalian',
                  style: AppTextStyles.bodyMd.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: isShort && hasCashInput
                          ? AppColors.errorContainer
                          : AppColors.success.withValues(alpha: 0.25),
                      borderRadius: AppBorders.pill,
                      border: Border.all(
                        color: AppColors.border,
                        width: AppBorders.width,
                      ),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: isShort && hasCashInput
                                  ? AppColors.error
                                  : AppColors.success,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.border),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            !hasCashInput
                                ? 'Rp 0'
                                : isShort
                                    ? 'Kurang ${CurrencyFormatter.format(change.abs())}'
                                    : CurrencyFormatter.format(change),
                            style: AppTextStyles.labelLg.copyWith(
                              color: AppColors.ink,
                              fontFeatures: AppTextStyles.tabularFeatures,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomSplitCheckoutPanel() {
    return Container(
      color: AppColors.background,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenMargin,
        AppSpacing.sm,
        AppSpacing.screenMargin,
        AppSpacing.lg,
      ),
      child: NeubrutalCard(
        color: AppColors.surface,
        radius: AppBorders.radiusXl,
        padding: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Upper White Half
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total Belanja',
                    style: AppTextStyles.bodyMd.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        CurrencyFormatter.format(controller.totalPrice),
                        style: AppTextStyles.h1.copyWith(
                          fontFeatures: AppTextStyles.tabularFeatures,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(
              height: AppBorders.width,
              thickness: AppBorders.width,
              color: AppColors.border,
            ),
            // Lower Cerulean Blue Half
            Container(
              color: AppColors.secondary,
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: NeubrutalButton(
                label: 'Selesaikan & Cetak Struk',
                trailingIcon: Icons.arrow_forward_rounded,
                variant: NeubrutalButtonVariant.primary,
                isFullWidth: true,
                minHeight: 48,
                isLoading: controller.isProcessingCheckout.value,
                onPressed: controller.processCheckout,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartItemCard extends StatelessWidget {
  const _CartItemCard({
    required this.item,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
  });

  final CartItemModel item;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return NeubrutalCard(
      color: AppColors.surface,
      radius: AppBorders.radiusLg,
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 56,
            height: 56,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: AppBorders.thumbnail,
              border: Border.all(
                color: AppColors.border,
                width: AppBorders.width,
              ),
            ),
            child: item.product.imageUrl != null &&
                    item.product.imageUrl!.isNotEmpty
                ? Image.network(
                    item.product.imageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.inventory_2_outlined,
                      size: 26,
                      color: AppColors.ink,
                    ),
                  )
                : const Icon(
                    Icons.inventory_2_outlined,
                    size: 26,
                    color: AppColors.ink,
                  ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.product.nama,
                  style: AppTextStyles.labelLg,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${CurrencyFormatter.format(item.product.harga)} / pcs',
                  style: AppTextStyles.bodySm.copyWith(
                    color: AppColors.textSecondary,
                    fontFeatures: AppTextStyles.tabularFeatures,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Container(
                  height: AppSpacing.minTouchTarget,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppBorders.pill,
                    border: Border.all(
                      color: AppColors.border,
                      width: AppBorders.width,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Semantics(
                        button: true,
                        label: 'Kurangi jumlah',
                        child: GestureDetector(
                          onTap: onDecrement,
                          child: const SizedBox(
                            width: 36,
                            height: 36,
                            child: Icon(
                              Icons.remove_rounded,
                              size: 18,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 28,
                        child: Text(
                          '${item.qty}',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.labelLg.copyWith(
                            fontFeatures: AppTextStyles.tabularFeatures,
                          ),
                        ),
                      ),
                      Semantics(
                        button: true,
                        label: 'Tambah jumlah',
                        child: GestureDetector(
                          onTap: onIncrement,
                          child: const SizedBox(
                            width: 36,
                            height: 36,
                            child: Icon(
                              Icons.add_rounded,
                              size: 18,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                tooltip: 'Hapus item',
                onPressed: onRemove,
                constraints: const BoxConstraints(
                  minWidth: AppSpacing.minTouchTarget,
                  minHeight: AppSpacing.minTouchTarget,
                ),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 20,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                CurrencyFormatter.format(item.subtotal),
                style: AppTextStyles.labelLg.copyWith(
                  fontFeatures: AppTextStyles.tabularFeatures,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickCashChip extends StatelessWidget {
  const _QuickCashChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.surface,
          borderRadius: AppBorders.pill,
          border: Border.all(
            color: AppColors.border,
            width: AppBorders.width,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.labelSm.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
            fontFeatures: AppTextStyles.tabularFeatures,
          ),
        ),
      ),
    );
  }
}
