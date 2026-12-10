import 'package:get/get.dart';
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

/// Product Management tab rendered inside `MainShellView`.
/// The yellow pill FAB sits inside this tab's `Scaffold.floatingActionButton`,
/// guaranteeing safe clearance above the shell's persistent bottom navigation dock.
class ProductListView extends GetView<ProductController> {
  const ProductListView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildTopAppBar(),
      floatingActionButton: NeubrutalButton(
        label: '+ Produk Baru',
        variant: NeubrutalButtonVariant.primary,
        minHeight: 48,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        onPressed: controller.openAddProduct,
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Column(
          children: [
            Obx(
              () => controller.isOnline.value
                  ? const SizedBox.shrink()
                  : const Padding(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.screenMargin,
                        AppSpacing.sm,
                        AppSpacing.screenMargin,
                        0,
                      ),
                      child: KasirkuStatusBanner.offline(),
                    ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.ink,
                backgroundColor: AppColors.primary,
                onRefresh: () => controller.loadProducts(showLoading: false),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screenMargin,
                        AppSpacing.md,
                        AppSpacing.screenMargin,
                        0,
                      ),
                      sliver: SliverList.list(
                        children: [
                          _buildSummaryHeaderCard(),
                          const SizedBox(height: AppSpacing.md),
                          _buildSearchAndScanBar(),
                          const SizedBox(height: AppSpacing.md),
                          _buildFilterChipsRow(),
                          const SizedBox(height: AppSpacing.md),
                        ],
                      ),
                    ),
                    Obx(() => _buildContentSliver(context)),
                    const SliverToBoxAdapter(
                      child: SizedBox(height: 140),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildTopAppBar() {
    return AppBar(
      backgroundColor: AppColors.surface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      leading: IconButton(
        tooltip: 'Sinkronkan Produk',
        onPressed: () => controller.loadProducts(showLoading: false),
        icon: const Icon(Icons.sync_rounded, color: AppColors.ink),
      ),
      title: Text('KASIRKU', style: AppTextStyles.displayBrand),
      actions: [
        Obx(() {
          final hasLowStock = controller.lowStockCount > 0;
          return IconButton(
            tooltip: 'Lihat Stok Menipis',
            onPressed: () =>
                controller.setFilter(ProductController.filterLowStock),
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(
                  Icons.notifications_outlined,
                  color: AppColors.ink,
                ),
                if (hasLowStock)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: AppColors.tertiary,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.border),
                      ),
                    ),
                  ),
              ],
            ),
          );
        }),
        const SizedBox(width: AppSpacing.xs),
      ],
    );
  }

  Widget _buildSummaryHeaderCard() {
    return Obx(() {
      final total = controller.totalProductCount;
      final lowCount = controller.lowStockCount;

      return NeubrutalCard(
        color: AppColors.surface,
        radius: AppBorders.radiusXl,
        sharpCorner: NeubrutalSharpCorner.bottomRight,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kelola Produk',
                    style: AppTextStyles.h1,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$total Produk Terdaftar',
                    style: AppTextStyles.bodySm.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            GestureDetector(
              onTap: () => controller.setFilter(
                lowCount > 0
                    ? ProductController.filterLowStock
                    : ProductController.filterAll,
              ),
              child: Container(
                constraints: const BoxConstraints(minHeight: 36),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: lowCount > 0
                      ? AppColors.tertiaryContainer
                      : AppColors.success,
                  borderRadius: AppBorders.pill,
                  border: Border.all(
                    color: AppColors.border,
                    width: AppBorders.width,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      lowCount > 0
                          ? Icons.warning_amber_rounded
                          : Icons.check_circle_outline_rounded,
                      size: 16,
                      color: AppColors.ink,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      lowCount > 0 ? '$lowCount Stok Menipis' : 'Stok Aman',
                      style: AppTextStyles.labelSm.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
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
                controller: controller.searchController,
                style: AppTextStyles.bodyMd,
                cursorColor: AppColors.ink,
                decoration: InputDecoration(
                  hintText: 'Cari nama atau kode barcode...',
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
              () => controller.searchQuery.value.isNotEmpty
                  ? IconButton(
                      tooltip: 'Hapus pencarian',
                      onPressed: () => controller.setSearchQuery(''),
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
              tooltip: 'Scan Barcode',
              onPressed: controller.scanBarcodeForSearch,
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

  Widget _buildFilterChipsRow() {
    return Obx(() {
      final options = controller.filterOptions;
      final selected = controller.selectedFilter.value;

      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: List.generate(options.length, (index) {
            final label = options[index];
            final isSelected = selected == label;
            return Padding(
              padding: EdgeInsets.only(
                right: index == options.length - 1 ? 0 : AppSpacing.sm,
              ),
              child: GestureDetector(
                onTap: () => controller.setFilter(label),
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
                          isSelected ? FontWeight.w700 : FontWeight.w600,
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

  Widget _buildContentSliver(BuildContext context) {
    if (controller.isLoading.value && controller.products.isEmpty) {
      return const SliverToBoxAdapter(
        child: LoadingState(
          itemCount: 4,
          message: 'Memuat katalog produk...',
        ),
      );
    }

    if (controller.errorMessage.value.isNotEmpty &&
        controller.products.isEmpty) {
      return SliverToBoxAdapter(
        child: ErrorState(
          title: 'Gagal Memuat Produk',
          message: controller.errorMessage.value,
          onRetry: controller.loadProducts,
        ),
      );
    }

    final items = controller.filteredProducts;
    if (items.isEmpty) {
      final filtered = controller.hasActiveFilter;
      return SliverToBoxAdapter(
        child: EmptyState(
          icon: filtered
              ? Icons.search_off_rounded
              : Icons.inventory_2_outlined,
          title: filtered ? 'Produk Tidak Ditemukan' : 'Belum Ada Produk',
          message: filtered
              ? 'Tidak ada produk yang cocok dengan kata kunci atau filter aktif.'
              : 'Tambahkan produk pertama warung Anda untuk mulai mencatat transaksi.',
          actionLabel: filtered ? 'Reset Filter' : '+ Produk Baru',
          actionIcon: filtered ? Icons.refresh_rounded : Icons.add_rounded,
          onAction: filtered
              ? controller.resetFilters
              : controller.openAddProduct,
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
          return _ProductInventoryCard(
            product: product,
            onEdit: () => controller.openEditProduct(product),
            onDelete: () => _confirmDelete(context, product),
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ProductModel product,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: NeubrutalCard(
            color: AppColors.surface,
            radius: AppBorders.radiusXl,
            sharpCorner: NeubrutalSharpCorner.topRight,
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.tertiaryContainer,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.border,
                          width: AppBorders.width,
                        ),
                      ),
                      child: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        'Hapus Produk?',
                        style: AppTextStyles.h2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Produk "${product.nama}" akan dihapus dari katalog warung Anda. Tindakan ini tidak dapat dibatalkan.',
                  style: AppTextStyles.bodyMd.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: NeubrutalButton(
                        label: 'Batal',
                        variant: NeubrutalButtonVariant.secondary,
                        onPressed: () => Navigator.of(dialogContext).pop(false),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: NeubrutalButton(
                        label: 'Hapus',
                        variant: NeubrutalButtonVariant.orange,
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    if (confirmed == true) {
      await controller.deleteProduct(product);
    }
  }
}

class _ProductInventoryCard extends StatelessWidget {
  const _ProductInventoryCard({
    required this.product,
    required this.onEdit,
    required this.onDelete,
  });

  final ProductModel product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isLow = product.isLowStock;

    return NeubrutalCard(
      color: AppColors.surface,
      radius: AppBorders.radiusLg,
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ProductThumbnail(
                imageUrl: product.imageUrl,
                category: product.kategori,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.nama,
                      style: AppTextStyles.h2,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          product.barcode.isNotEmpty
                              ? product.barcode
                              : 'Tanpa Barcode',
                          style: AppTextStyles.monoSm.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainer,
                            borderRadius: AppBorders.pill,
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            product.kategori,
                            style: AppTextStyles.labelSm.copyWith(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const DashedDivider(
            color: AppColors.borderMuted,
            margin: EdgeInsets.symmetric(vertical: AppSpacing.md),
          ),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        CurrencyFormatter.format(product.harga),
                        style: AppTextStyles.priceLg,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isLow
                            ? AppColors.tertiaryContainer
                            : AppColors.surface,
                        borderRadius: AppBorders.pill,
                        border: Border.all(
                          color: AppColors.border,
                          width: AppBorders.width,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (!isLow) ...[
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: AppColors.success,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.border),
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          Flexible(
                            child: Text(
                              isLow
                                  ? 'Stok: ${product.stok} (Min. ${product.minStok})'
                                  : 'Stok: ${product.stok}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.labelSm.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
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
              _CircleIconAction(
                tooltip: 'Edit produk',
                icon: Icons.edit_outlined,
                onTap: onEdit,
              ),
              const SizedBox(width: 6),
              _CircleIconAction(
                tooltip: 'Hapus produk',
                icon: Icons.delete_outline_rounded,
                onTap: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProductThumbnail extends StatelessWidget {
  const _ProductThumbnail({
    required this.imageUrl,
    required this.category,
  });

  final String? imageUrl;
  final String category;

  IconData _iconForCategory() {
    return switch (category.toLowerCase()) {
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
    return Container(
      width: 52,
      height: 52,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: AppBorders.thumbnail,
        border: Border.all(
          color: AppColors.border,
          width: AppBorders.width,
        ),
      ),
      child: imageUrl != null && imageUrl!.isNotEmpty
          ? Image.network(
              imageUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Icon(
                _iconForCategory(),
                size: 26,
                color: AppColors.ink,
              ),
            )
          : Icon(
              _iconForCategory(),
              size: 26,
              color: AppColors.ink,
            ),
    );
  }
}

class _CircleIconAction extends StatelessWidget {
  const _CircleIconAction({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: GestureDetector(
          onTap: onTap,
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
            child: Icon(icon, size: 18, color: AppColors.ink),
          ),
        ),
      ),
    );
  }
}
