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
import 'package:kasirku/views/widgets/neubrutal_button.dart';
import 'package:kasirku/views/widgets/neubrutal_card.dart';
import 'package:material_ui/material_ui.dart';

/// Daily & Monthly Sales Report tab rendered inside `MainShellView`.
/// Zero business logic in view — all grouping, averaging, and period changes
/// are handled inside [ReportController].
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
                    Obx(() => _buildMonthlyBreakdownSection()),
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
      final isMonthly = controller.isMonthly;
      final date = controller.selectedDate.value;
      final month = controller.selectedMonth.value;

      return NeubrutalCard(
        color: AppColors.surface,
        radius: AppBorders.radiusXl,
        sharpCorner: NeubrutalSharpCorner.bottomRight,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isMonthly ? 'Laporan Bulanan' : 'Laporan Harian',
                        style: AppTextStyles.h1,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isMonthly
                            ? DateFormatter.formatMonthYear(month)
                            : DateFormatter.formatDayDate(date),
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
                if (isMonthly)
                  _buildMonthStepperPill(context)
                else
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
            const SizedBox(height: AppSpacing.md),
            _buildPeriodSegmentedToggle(isMonthly: isMonthly),
          ],
        ),
      );
    });
  }

  Widget _buildMonthStepperPill(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
      padding: const EdgeInsets.symmetric(horizontal: 4),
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
          Semantics(
            button: true,
            label: 'Bulan sebelumnya',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: controller.previousMonth,
              child: const SizedBox(
                width: 34,
                height: 40,
                child: Icon(
                  Icons.chevron_left_rounded,
                  size: 22,
                  color: AppColors.ink,
                ),
              ),
            ),
          ),
          Semantics(
            button: true,
            label: 'Pilih bulan dan tahun',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _showMonthPickerDialog(context),
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppBorders.pill,
                  border: Border.all(color: AppColors.border),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.calendar_month_outlined,
                  size: 18,
                  color: AppColors.ink,
                ),
              ),
            ),
          ),
          Semantics(
            button: true,
            label: 'Bulan berikutnya',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: controller.nextMonth,
              child: const SizedBox(
                width: 34,
                height: 40,
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 22,
                  color: AppColors.ink,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodSegmentedToggle({required bool isMonthly}) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppBorders.pill,
        border: Border.all(
          color: AppColors.border,
          width: AppBorders.width,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _PeriodSegmentButton(
              label: 'Harian',
              isSelected: !isMonthly,
              onTap: () => controller.setPeriod(ReportPeriod.daily),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _PeriodSegmentButton(
              label: 'Bulanan',
              isSelected: isMonthly,
              onTap: () => controller.setPeriod(ReportPeriod.monthly),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showMonthPickerDialog(BuildContext context) async {
    final initial = controller.selectedMonth.value;
    var browsingYear = initial.year;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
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
                    Text(
                      'Pilih Bulan Laporan',
                      style: AppTextStyles.h2,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    // Year Switcher
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: AppBorders.pill,
                        border: Border.all(
                          color: AppColors.border,
                          width: AppBorders.width,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            tooltip: 'Tahun sebelumnya',
                            onPressed: () =>
                                setDialogState(() => browsingYear -= 1),
                            icon: const Icon(
                              Icons.chevron_left_rounded,
                              color: AppColors.ink,
                            ),
                          ),
                          Text(
                            '$browsingYear',
                            style: AppTextStyles.h2.copyWith(
                              fontFeatures: AppTextStyles.tabularFeatures,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Tahun berikutnya',
                            onPressed: () =>
                                setDialogState(() => browsingYear += 1),
                            icon: const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    // 3x4 Month Grid
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: 12,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        childAspectRatio: 2.1,
                      ),
                      itemBuilder: (_, index) {
                        final monthNum = index + 1;
                        final isSelected = browsingYear == initial.year &&
                            monthNum == initial.month;
                        return GestureDetector(
                          onTap: () {
                            Navigator.of(dialogContext).pop();
                            controller.selectMonth(browsingYear, monthNum);
                          },
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.surface,
                              borderRadius: AppBorders.pill,
                              border: Border.all(
                                color: AppColors.border,
                                width: AppBorders.width,
                              ),
                            ),
                            child: Text(
                              DateFormatter.monthsShort[index],
                              style: AppTextStyles.labelLg.copyWith(
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    NeubrutalButton(
                      label: 'Batal',
                      variant: NeubrutalButtonVariant.secondary,
                      isFullWidth: true,
                      onPressed: () => Navigator.of(dialogContext).pop(),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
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
      final isMonthly = controller.isMonthly;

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
            if (isMonthly) ...[
              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppBorders.pill,
                    border: Border.all(
                      color: AppColors.border,
                      width: 1.2,
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Rata-rata/Hari: ${CurrencyFormatter.format(controller.averageDailyRevenue)} • ${controller.activeDaysCount} Hari Aktif',
                      style: AppTextStyles.labelSm.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                        fontFeatures: AppTextStyles.tabularFeatures,
                      ),
                    ),
                  ),
                ),
              ),
            ],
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

  Widget _buildMonthlyBreakdownSection() {
    if (!controller.isMonthly) return const SizedBox.shrink();
    final breakdown = controller.dailyBreakdown;
    if (breakdown.isEmpty) return const SizedBox.shrink();
    final maxRevenue = controller.maxDailyRevenueInMonth;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.lg),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Rekap Per Hari',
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
                '${breakdown.length} Hari',
                style: AppTextStyles.labelSm.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: AppTextStyles.tabularFeatures,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ...List.generate(breakdown.length, (index) {
          final item = breakdown[index];
          final ratio = maxRevenue > 0 ? (item.revenue / maxRevenue) : 0.0;
          return Padding(
            padding: EdgeInsets.only(
              bottom: index == breakdown.length - 1 ? 0 : AppSpacing.sm,
            ),
            child: _DailyBreakdownCard(
              summary: item,
              widthRatio: ratio,
              onTap: () => controller.openDailyFromSummary(item.date),
            ),
          );
        }),
      ],
    );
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
      final isMonthly = controller.isMonthly;
      final periodLabel = isMonthly
          ? DateFormatter.formatMonthYear(controller.selectedMonth.value)
          : DateFormatter.formatDateFull(controller.selectedDate.value);
      return SliverToBoxAdapter(
        child: EmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'Belum Ada Transaksi',
          message: 'Belum ada penjualan tercatat pada $periodLabel.',
          actionLabel: 'Buka Halaman Kasir',
          actionIcon: Icons.point_of_sale_outlined,
          onAction: controller.startNewTransaction,
        ),
      );
    }

    final showDate = controller.isMonthly;
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenMargin),
      sliver: SliverList.separated(
        itemCount: controller.transactions.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.gutter),
        itemBuilder: (_, index) {
          final trx = controller.transactions[index];
          return _TransactionHistoryCard(
            transaction: trx,
            showDate: showDate,
            onTap: () => controller.openReceiptDetail(trx),
          );
        },
      ),
    );
  }
}

class _PeriodSegmentButton extends StatelessWidget {
  const _PeriodSegmentButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          constraints: const BoxConstraints(minHeight: 40),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.transparent,
            borderRadius: AppBorders.pill,
            border: Border.all(
              color: isSelected ? AppColors.border : Colors.transparent,
              width: AppBorders.width,
            ),
          ),
          child: Text(
            label,
            style: AppTextStyles.labelLg.copyWith(
              color: AppColors.ink,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _DailyBreakdownCard extends StatelessWidget {
  const _DailyBreakdownCard({
    required this.summary,
    required this.widthRatio,
    required this.onTap,
  });

  final DailySalesSummary summary;
  final double widthRatio;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final clampedRatio = widthRatio.clamp(0.06, 1.0);

    return NeubrutalCard(
      color: AppColors.surface,
      radius: AppBorders.radiusLg,
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                flex: 6,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormatter.formatDate(summary.date),
                      style: AppTextStyles.labelLg,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${summary.transactionCount} Transaksi • ${summary.itemsSold} Item',
                      style: AppTextStyles.bodySm.copyWith(
                        color: AppColors.textSecondary,
                        fontFeatures: AppTextStyles.tabularFeatures,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 5,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          CurrencyFormatter.format(summary.revenue),
                          style: AppTextStyles.priceMd,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: AppColors.ink,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Flat proportional revenue bar (zero gradients, zero shadows)
          Container(
            height: 10,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: AppBorders.pill,
              border: Border.all(color: AppColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: clampedRatio,
                heightFactor: 1.0,
                child: Container(
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: AppBorders.pill,
                  ),
                ),
              ),
            ),
          ),
        ],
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
    this.showDate = false,
  });

  final TransactionModel transaction;
  final VoidCallback onTap;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final subtitle = showDate
        ? '${DateFormatter.formatDate(transaction.tanggal)} • ${DateFormatter.formatTime(transaction.tanggal)} • ${transaction.totalItems} Item'
        : '${DateFormatter.formatTime(transaction.tanggal)} • ${transaction.totalItems} Item';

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
                  subtitle,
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
