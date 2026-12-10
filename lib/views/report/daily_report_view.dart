import 'package:get/get.dart';
import 'package:kasirku/controllers/report_controller.dart';
import 'package:kasirku/helpers/currency_formatter.dart';
import 'package:kasirku/helpers/date_formatter.dart';
import 'package:kasirku/models/transaction_model.dart';
import 'package:kasirku/theme/app_colors.dart';
import 'package:kasirku/theme/app_theme.dart';
import 'package:kasirku/views/widgets/dashed_divider.dart';
import 'package:kasirku/views/widgets/empty_state.dart';
import 'package:kasirku/views/widgets/error_state.dart';
import 'package:kasirku/views/widgets/loading_state.dart';
import 'package:kasirku/views/widgets/neubrutal_card.dart';
import 'package:material_ui/material_ui.dart';

/// Daily Sales Report tab rendered inside `MainShellView`.
/// Uses `FittedBox(fit: BoxFit.scaleDown)` on KPI totals and 3-column stat bar
/// so large Rupiah figures never overflow narrow 360px viewports.
class DailyReportView extends GetView<ReportController> {
  const DailyReportView({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.ink,
          backgroundColor: AppColors.primary,
          onRefresh: () => controller.loadTransactions(showLoading: false),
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
                    _buildHeaderCard(context),
                    Obx(() => _buildStatusBanners()),
                    const SizedBox(height: AppSpacing.md),
                    _buildKpiHeroCard(),
                    const SizedBox(height: AppSpacing.lg),
                    _buildHistorySectionHeader(),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ),
              ),
              Obx(() => _buildTransactionListSliver()),
              const SliverToBoxAdapter(
                child: SizedBox(height: 120),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard(BuildContext context) {
    return Obx(() {
      final date = controller.selectedDate.value;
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
                    'Laporan Harian',
                    style: AppTextStyles.h1,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    DateFormatter.formatDayDate(date),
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
              onTap: () => controller.pickDate(context),
              child: Container(
                constraints: const BoxConstraints(
                  minHeight: AppSpacing.minTouchTarget,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryFixed,
                  borderRadius: AppBorders.pill,
                  border: Border.all(
                    color: AppColors.border,
                    width: AppBorders.width,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 16,
                      color: AppColors.ink,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      DateFormatter.formatRelativeDay(date),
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

  Widget _buildStatusBanners() {
    final offline = !controller.isOnline.value;
    final msg = controller.statusMessage.value;
    if (!offline && msg.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        if (offline) ...[
          const SizedBox(height: AppSpacing.sm),
          const KasirkuStatusBanner.offline(),
        ],
        if (msg.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          KasirkuStatusBanner(
            message: msg,
            icon: Icons.info_outline_rounded,
            backgroundColor: AppColors.primaryFixed,
            actionLabel: 'Tutup',
            onAction: controller.clearStatusMessage,
          ),
        ],
      ],
    );
  }

  Widget _buildKpiHeroCard() {
    return Obx(() {
      final revenue = controller.dailyRevenue;
      final trxCount = controller.transactionCount;
      final itemsSold = controller.totalItemsSold;
      final unsynced = controller.unsyncedCount;
      final syncing = controller.isSyncing.value;

      return NeubrutalCard(
        color: AppColors.secondary,
        radius: AppBorders.radiusXl,
        sharpCorner: NeubrutalSharpCorner.topRight,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Total Omzet',
                    style: AppTextStyles.labelLg.copyWith(color: AppColors.ink),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                GestureDetector(
                  onTap: syncing ? null : controller.syncPendingTransactions,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 38),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: unsynced > 0
                          ? AppColors.primary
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
                        if (syncing)
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                AppColors.ink,
                              ),
                            ),
                          )
                        else
                          const Icon(
                            Icons.cloud_sync_outlined,
                            size: 16,
                            color: AppColors.ink,
                          ),
                        const SizedBox(width: 6),
                        Text(
                          syncing ? 'Menyinkronkan...' : 'Sinkronkan',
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
            const SizedBox(height: AppSpacing.xs),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                CurrencyFormatter.format(revenue),
                style: AppTextStyles.headlineLg.copyWith(
                  color: AppColors.ink,
                  fontFeatures: AppTextStyles.tabularFeatures,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            // Nested White 3-Column Divided Stat Bar
            NeubrutalCard(
              color: AppColors.surface,
              radius: AppBorders.radiusLg,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: _StatColumn(
                      label: 'Transaksi',
                      value: '$trxCount',
                    ),
                  ),
                  const DashedDivider(
                    axis: Axis.vertical,
                    length: 36,
                    color: AppColors.dashedDivider,
                  ),
                  Expanded(
                    child: _StatColumn(
                      label: 'Item Terjual',
                      value: '$itemsSold',
                    ),
                  ),
                  const DashedDivider(
                    axis: Axis.vertical,
                    length: 36,
                    color: AppColors.dashedDivider,
                  ),
                  Expanded(
                    child: _StatColumn(
                      label: 'Belum Sync',
                      value: '$unsynced',
                      highlightDotColor: unsynced > 0
                          ? AppColors.tertiary
                          : AppColors.success,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildHistorySectionHeader() {
    return Obx(
      () => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              'Riwayat Transaksi',
              style: AppTextStyles.h2,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppBorders.pill,
              border: Border.all(
                color: AppColors.border,
                width: AppBorders.width,
              ),
            ),
            child: Text(
              '${controller.transactionCount} Struk',
              style: AppTextStyles.labelSm.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: AppTextStyles.tabularFeatures,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionListSliver() {
    if (controller.isLoading.value && controller.transactions.isEmpty) {
      return const SliverToBoxAdapter(
        child: LoadingState(
          itemCount: 4,
          message: 'Memuat riwayat transaksi...',
        ),
      );
    }

    if (controller.errorMessage.value.isNotEmpty &&
        controller.transactions.isEmpty) {
      return SliverToBoxAdapter(
        child: ErrorState(
          title: 'Gagal Memuat Laporan',
          message: controller.errorMessage.value,
          onRetry: controller.loadTransactions,
        ),
      );
    }

    if (controller.transactions.isEmpty) {
      return SliverToBoxAdapter(
        child: EmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'Belum Ada Transaksi',
          message:
              'Belum ada penjualan tercatat pada ${DateFormatter.formatDateFull(controller.selectedDate.value)}.',
          actionLabel: 'Buka Halaman Kasir',
          actionIcon: Icons.point_of_sale_outlined,
          onAction: controller.startNewTransaction,
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenMargin),
      sliver: SliverList.separated(
        itemCount: controller.transactions.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.gutter),
        itemBuilder: (_, index) {
          final trx = controller.transactions[index];
          return _TransactionHistoryCard(
            transaction: trx,
            onTap: () => controller.openReceiptDetail(trx),
          );
        },
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({
    required this.label,
    required this.value,
    this.highlightDotColor,
  });

  final String label;
  final String value;
  final Color? highlightDotColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (highlightDotColor != null) ...[
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: highlightDotColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.border),
                    ),
                  ),
                  const SizedBox(width: 5),
                ],
                Text(value, style: AppTextStyles.priceMd),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.labelSm.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionHistoryCard extends StatelessWidget {
  const _TransactionHistoryCard({
    required this.transaction,
    required this.onTap,
  });

  final TransactionModel transaction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return NeubrutalCard(
      color: AppColors.surface,
      radius: AppBorders.radiusLg,
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.invoiceCode,
                  style: AppTextStyles.monoMd.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '${DateFormatter.formatTime(transaction.tanggal)} • ${transaction.totalItems} Item',
                  style: AppTextStyles.bodySm.copyWith(
                    color: AppColors.textSecondary,
                    fontFeatures: AppTextStyles.tabularFeatures,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: DashedDivider(
              axis: Axis.vertical,
              length: 42,
              color: AppColors.dashedDivider,
            ),
          ),
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    CurrencyFormatter.format(transaction.total),
                    style: AppTextStyles.priceMd,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: transaction.isSynced
                        ? AppColors.success.withValues(alpha: 0.25)
                        : AppColors.tertiaryContainer,
                    borderRadius: AppBorders.pill,
                    border: Border.all(
                      color: AppColors.border,
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: transaction.isSynced
                              ? AppColors.success
                              : AppColors.tertiary,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.border),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        transaction.isSynced ? 'Synced' : 'Offline',
                        style: AppTextStyles.labelSm.copyWith(
                          fontSize: 11,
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
          const SizedBox(width: 4),
          const Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: AppColors.ink,
          ),
        ],
      ),
    );
  }
}
