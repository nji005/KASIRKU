import 'package:get/get.dart';
import 'package:kasirku/controllers/auth_controller.dart';
import 'package:kasirku/controllers/cart_controller.dart';
import 'package:kasirku/controllers/product_controller.dart';
import 'package:kasirku/helpers/currency_formatter.dart';
import 'package:kasirku/models/product_model.dart';
import 'package:kasirku/theme/app_colors.dart';
import 'package:kasirku/theme/app_theme.dart';
import 'package:kasirku/views/widgets/dashed_divider.dart';
import 'package:kasirku/views/widgets/empty_state.dart';
import 'package:kasirku/views/widgets/error_state.dart';
import 'package:kasirku/views/widgets/loading_state.dart';
import 'package:kasirku/views/widgets/neubrutal_button.dart';
import 'package:kasirku/views/widgets/neubrutal_card.dart';
import 'package:material_ui/material_ui.dart';

/// Main Point-of-Sale tab rendered inside `MainShellView`.
/// Uses a structured [Column] (`Expanded` scroll list + bottom sticky cart bar)
/// so the sticky blue cart bar can never overlap the persistent bottom nav or list items.
class PosView extends GetView<CartController> {
  const PosView({super.key});

  ProductController get _productController => Get.find<ProductController>();

  AuthController? get _authController =>
      Get.isRegistered<AuthController>() ? Get.find<AuthController>() : null;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenMargin,
                AppSpacing.md,
                AppSpacing.screenMargin,
                AppSpacing.sm,
              ),
              child: _buildTopHeaderCard(),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.ink,
                backgroundColor: AppColors.primary,
                onRefresh: () =>
                    _productController.loadProducts(showLoading: false),
                child: CustomScrollView(
                  controller: _productController.posScrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screenMargin,
                        AppSpacing.xs,
                        AppSpacing.screenMargin,
                        0,
                      ),
                      sliver: SliverList.list(
                        children: [
                          _buildSearchAndScanBar(),
                          const SizedBox(height: AppSpacing.md),
                          _buildCategoryPillsRow(),
                          Obx(() => _buildStatusBanners()),
                          const SizedBox(height: AppSpacing.md),
                        ],
                      ),
                    ),
                    Obx(() => _buildProductCatalogSliver()),
                    const SliverToBoxAdapter(
                      child: SizedBox(height: 32),
                    ),
                  ],
                ),
              ),
            ),
            // Sticky Cerulean Blue Cart Summary Bar — structurally above KasirkuBottomNav
            Obx(() {
              if (controller.totalItems <= 0) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenMargin,
                  AppSpacing.sm,
                  AppSpacing.screenMargin,
                  AppSpacing.sm,
                ),
                child: _buildStickyCartBar(),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildTopHeaderCard() {
    return Obx(() {
      final isOnline = _productController.isOnline.value;
      final lowCount = _productController.lowStockCount;
      final shopName =
          _authController?.currentUser.value?.namaToko ?? 'KASIRKU';
      final initial = shopName.trim().isNotEmpty
          ? shopName.trim().substring(0, 1).toUpperCase()
          : 'K';

      return NeubrutalCard(
        color: AppColors.surface,
        radius: AppBorders.radiusXl,
        sharpCorner: NeubrutalSharpCorner.bottomRight,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            // Circular Coral Sync/Storefront button
            Semantics(
              button: true,
              label: 'Sinkronkan katalog',
              child: GestureDetector(
                onTap: () =>
                    _productController.loadProducts(showLoading: false),
                child: Container(
                  width: AppSpacing.minTouchTarget,
                  height: AppSpacing.minTouchTarget,
                  decoration: BoxDecoration(
                    color: AppColors.tertiaryContainer,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.border,
                      width: AppBorders.width,
                    ),
                  ),
                  child: const Icon(
                    Icons.storefront_outlined,
                    size: 22,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('KASIRKU', style: AppTextStyles.displayBrand),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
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
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: isOnline
                                ? AppColors.success
                                : AppColors.tertiary,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.border),
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          isOnline ? 'Online' : 'Offline',
                          style: AppTextStyles.labelSm.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            // Low-stock Notification Bell with Counter Badge
            Semantics(
              button: true,
              label: 'Notifikasi stok menipis',
              child: GestureDetector(
                onTap: controller.openLowStockProducts,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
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
                        Icons.notifications_outlined,
                        size: 22,
                        color: AppColors.ink,
                      ),
                    ),
                    if (lowCount > 0)
                      Positioned(
                        top: -3,
                        right: -3,
                        child: Container(
                          constraints: const BoxConstraints(
                            minWidth: 20,
                            minHeight: 20,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          decoration: BoxDecoration(
                            color: AppColors.error,
                            borderRadius: AppBorders.pill,
                            border: Border.all(
                              color: AppColors.border,
                              width: AppBorders.width,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '$lowCount',
                            style: AppTextStyles.labelSm.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onError,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Owner Avatar Badge
            Semantics(
              button: true,
              label: 'Profil akun',
              child: GestureDetector(
                onTap: controller.openAccountTab,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.primaryFixed,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.border,
                      width: AppBorders.width,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    initial,
                    style: AppTextStyles.labelLg.copyWith(color: AppColors.ink),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildSearchAndScanBar() {
    return Container(
      padding: const EdgeInsets.only(bottom: AppBorders.searchLipWidth),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: AppBorders.pill,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppBorders.pill,
          border: Border.all(
            color: AppColors.border,
            width: AppBorders.width,
          ),
        ),
        padding: const EdgeInsets.only(left: 16, right: 6, top: 2, bottom: 2),
        child: Row(
          children: [
            const Icon(Icons.search_rounded, size: 22, color: AppColors.ink),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: TextField(
                controller: _productController.searchController,
                style: AppTextStyles.bodyMd,
                cursorColor: AppColors.ink,
                decoration: InputDecoration(
                  hintText: 'Cari produk atau scan...',
                  hintStyle: AppTextStyles.bodyMd.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  isDense: true,
                ),
              ),
            ),
            Obx(
              () => _productController.searchQuery.value.isNotEmpty
                  ? IconButton(
                      tooltip: 'Hapus pencarian',
                      onPressed: () => _productController.setSearchQuery(''),
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: AppColors.ink,
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            Container(
              width: 1.5,
              height: 24,
              color: AppColors.borderMuted,
            ),
            const SizedBox(width: 4),
            IconButton(
              tooltip: 'Scan Barcode ke Keranjang',
              onPressed: controller.openCartScanner,
              constraints: const BoxConstraints(
                minWidth: AppSpacing.minTouchTarget,
                minHeight: AppSpacing.minTouchTarget,
              ),
              icon: const Icon(
                Icons.qr_code_scanner_rounded,
                size: 22,
                color: AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryPillsRow() {
    return Obx(() {
      final categories = _productController.filterOptions
          .where((f) => f != ProductController.filterLowStock)
          .toList();
      final selected = _productController.selectedFilter.value;

      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: List.generate(categories.length, (index) {
            final label = categories[index];
            final isSelected = selected == label;
            return Padding(
              padding: EdgeInsets.only(
                right: index == categories.length - 1 ? 0 : AppSpacing.sm,
              ),
              child: GestureDetector(
                onTap: () => _productController.setFilter(label),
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
                  alignment: Alignment.center,
                  child: Text(
                    label,
                    style: AppTextStyles.labelLg.copyWith(
                      color: AppColors.ink,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      );
    });
  }

  Widget _buildStatusBanners() {
    final showOffline = !_productController.isOnline.value;
    final notice = controller.cartNotice.value;

    if (!showOffline && notice.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        if (showOffline) ...[
          const SizedBox(height: AppSpacing.md),
          const KasirkuStatusBanner.offline(),
        ],
        if (notice.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          KasirkuStatusBanner.error(
            message: notice,
            actionLabel: 'Tutup',
            onAction: controller.dismissCartNotice,
          ),
        ],
      ],
    );
  }

  Widget _buildProductCatalogSliver() {
    if (_productController.isLoading.value &&
        _productController.products.isEmpty) {
      return const SliverToBoxAdapter(
        child: LoadingState(
          itemCount: 4,
          message: 'Memuat daftar produk kasir...',
        ),
      );
    }

    if (_productController.errorMessage.value.isNotEmpty &&
        _productController.products.isEmpty) {
      return SliverToBoxAdapter(
        child: ErrorState(
          title: 'Gagal Memuat Katalog',
          message: _productController.errorMessage.value,
          onRetry: _productController.loadProducts,
        ),
      );
    }

    final items = _productController.posDisplayProducts;
    if (items.isEmpty) {
      final filtered = _productController.hasActiveFilter;
      return SliverToBoxAdapter(
        child: EmptyState(
          icon: filtered
              ? Icons.search_off_rounded
              : Icons.point_of_sale_outlined,
          title: filtered ? 'Produk Tidak Ditemukan' : 'Katalog Masih Kosong',
          message: filtered
              ? 'Coba ubah kata kunci pencarian atau pilih kategori lain.'
              : 'Tambahkan produk terlebih dahulu agar dapat dijual di halaman kasir.',
          actionLabel: filtered ? 'Reset Filter' : '+ Tambah Produk',
          actionIcon: filtered ? Icons.refresh_rounded : Icons.add_rounded,
          onAction: filtered
              ? _productController.resetFilters
              : _productController.openAddProduct,
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenMargin),
      sliver: SliverList.separated(
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.gutter),
        itemBuilder: (_, index) {
          final product = items[index];
          return KeyedSubtree(
            key: ValueKey(product.id),
            child: Obx(() {
              final qtyInCart = controller.quantityOf(product.id);
              final isRecentlyScanned =
                  controller.isRecentlyScanned(product.id);
              return _PosProductCard(
                key: ValueKey(product.id),
                product: product,
                qtyInCart: qtyInCart,
                isRecentlyScanned: isRecentlyScanned,
                onAdd: () => controller.addToCart(product),
                onIncrement: () => controller.incrementQty(product.id),
                onDecrement: () => controller.decrementQty(product.id),
              );
            }),
          );
        },
      ),
    );
  }

  Widget _buildStickyCartBar() {
    return NeubrutalCard(
      color: AppColors.secondary,
      radius: AppBorders.radiusXl,
      sharpCorner: NeubrutalSharpCorner.topRight,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppBorders.pill,
              border: Border.all(
                color: AppColors.border,
                width: AppBorders.width,
              ),
            ),
            child: Text(
              '${controller.totalItems} Item',
              style: AppTextStyles.labelLg.copyWith(
                color: AppColors.ink,
                fontFeatures: AppTextStyles.tabularFeatures,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                CurrencyFormatter.format(controller.totalPrice),
                style: AppTextStyles.priceLg.copyWith(color: AppColors.ink),
              ),
            ),
          ),
          const SizedBox(width: 10),
          NeubrutalButton(
            label: 'Bayar',
            trailingIcon: Icons.arrow_forward_rounded,
            variant: NeubrutalButtonVariant.primary,
            minHeight: AppSpacing.minTouchTarget,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            onPressed: controller.openCart,
          ),
        ],
      ),
    );
  }
}

class _PosProductCard extends StatelessWidget {
  const _PosProductCard({
    super.key,
    required this.product,
    required this.qtyInCart,
    required this.isRecentlyScanned,
    required this.onAdd,
    required this.onIncrement,
    required this.onDecrement,
  });

  final ProductModel product;
  final int qtyInCart;
  final bool isRecentlyScanned;
  final VoidCallback onAdd;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  IconData _categoryIcon() {
    return switch (product.kategori.toLowerCase()) {
      'makanan' => Icons.ramen_dining_outlined,
      'minuman' => Icons.local_drink_outlined,
      'sembako' => Icons.shopping_bag_outlined,
      'kebutuhan' => Icons.cleaning_services_outlined,
      'rokok' => Icons.smoking_rooms_outlined,
      _ => Icons.inventory_2_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    final isOutOfStock = product.isOutOfStock;
    final isLowStock = product.isLowStock;

    return NeubrutalCard(
      color: AppColors.surface,
      radius: AppBorders.radiusLg,
      borderWidth: isRecentlyScanned
          ? AppBorders.widthThick
          : AppBorders.width,
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Row(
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
            child: product.imageUrl != null && product.imageUrl!.isNotEmpty
                ? Image.network(
                    product.imageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Icon(
                      _categoryIcon(),
                      size: 26,
                      color: AppColors.ink,
                    ),
                  )
                : Icon(_categoryIcon(), size: 26, color: AppColors.ink),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isRecentlyScanned) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: AppBorders.pill,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      'Baru Discan',
                      style: AppTextStyles.labelSm.copyWith(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                Text(
                  product.nama,
                  style: AppTextStyles.labelLg,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const DashedDivider(
                  color: AppColors.borderMuted,
                  margin: EdgeInsets.symmetric(vertical: 6),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (isOutOfStock)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.errorContainer,
                          borderRadius: AppBorders.pill,
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          'Stok Habis',
                          style: AppTextStyles.labelSm.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                      )
                    else if (isLowStock)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryFixed,
                          borderRadius: AppBorders.pill,
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: AppColors.tertiary,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.border),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                'Menipis: ${product.stok}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.labelSm.copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Text(
                        'Stok: ${product.stok}',
                        style: AppTextStyles.bodySm.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        CurrencyFormatter.format(product.harga),
                        style: AppTextStyles.priceMd,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          if (qtyInCart <= 0)
            NeubrutalButton(
              label: '+ Tambah',
              variant: NeubrutalButtonVariant.primary,
              minHeight: AppSpacing.minTouchTarget,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              onPressed: isOutOfStock ? null : onAdd,
            )
          else
            Container(
              padding: const EdgeInsets.all(2),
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
                    label: 'Kurangi ${product.nama}',
                    child: GestureDetector(
                      onTap: onDecrement,
                      child: const SizedBox(
                        width: 34,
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
                    width: 22,
                    child: Text(
                      '$qtyInCart',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.labelLg.copyWith(
                        fontFeatures: AppTextStyles.tabularFeatures,
                      ),
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: 'Tambah ${product.nama}',
                    child: GestureDetector(
                      onTap: onIncrement,
                      child: Container(
                        width: 34,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Icon(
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
    );
  }
}
