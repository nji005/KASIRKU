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
import 'package:kasirku/views/widgets/neubrutal_button.dart';
import 'package:kasirku/views/widgets/neubrutal_card.dart';
import 'package:material_ui/material_ui.dart';

/// Thermal Receipt Preview screen modeled strictly after Stitch reference
/// (`kasirku_detail_struk_receipt_preview_screen`).
/// Zero business logic inside view — all PDF share/print/nav actions delegate to [ReportController].
class ReceiptDetailView extends GetView<ReportController> {
  const ReceiptDetailView({super.key});

  TransactionModel? get _transaction {
    final args = Get.arguments;
    if (args is TransactionModel) return args;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final trx = _transaction;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildHeader(),
      body: SafeArea(
        top: false,
        child: trx == null
            ? EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'Data Struk Tidak Ditemukan',
                message: 'Kembali ke kasir atau pilih transaksi dari laporan harian.',
                actionLabel: 'Ke Halaman Kasir',
                onAction: controller.startNewTransaction,
              )
            : Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screenMargin,
                        20,
                        AppSpacing.screenMargin,
                        AppSpacing.xl,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Obx(
                            () => controller.statusMessage.value.isNotEmpty
                                ? Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: AppSpacing.md,
                                    ),
                                    child: KasirkuStatusBanner.error(
                                      message: controller.statusMessage.value,
                                      actionLabel: 'Tutup',
                                      onAction: controller.clearStatusMessage,
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                          _buildThermalReceiptCard(trx),
                        ],
                      ),
                    ),
                  ),
                  _buildBottomActionDock(trx),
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
      title: Text('Struk Transaksi', style: AppTextStyles.h2),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: AppSpacing.screenMargin),
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.success,
                borderRadius: AppBorders.pill,
                border: Border.all(
                  color: AppColors.border,
                  width: AppBorders.width,
                ),
              ),
              child: Text(
                '✓ Lunas',
                style: AppTextStyles.labelSm.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildThermalReceiptCard(TransactionModel trx) {
    return NeubrutalCard(
      color: AppColors.surface,
      radius: 20,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Receipt Shop Header
          Column(
            children: [
              Text(
                controller.shopName.toUpperCase(),
                style: AppTextStyles.h2.copyWith(fontWeight: FontWeight.w800),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: AppBorders.pill,
                  border: Border.all(
                    color: AppColors.border,
                    width: AppBorders.width,
                  ),
                ),
                child: Text(
                  'KASIRKU',
                  style: AppTextStyles.labelSm.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              if (controller.shopAddress.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  controller.shopAddress,
                  style: AppTextStyles.labelSm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
          const DashedDivider(
            color: AppColors.ink,
            margin: EdgeInsets.symmetric(vertical: AppSpacing.lg),
          ),

          // Metadata 2-Column Grid
          Row(
            children: [
              Expanded(
                child: _MetaItem(
                  label: 'No. Struk',
                  value: trx.invoiceCode,
                  isMono: true,
                ),
              ),
              const Expanded(
                child: _MetaItem(
                  label: 'Kasir',
                  value: 'Pemilik',
                  alignEnd: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _MetaItem(
                  label: 'Tanggal',
                  value: DateFormatter.formatDateTime(trx.tanggal),
                  isTabular: true,
                ),
              ),
              Expanded(
                child: _MetaItem(
                  label: 'Status',
                  value: trx.isSynced ? 'Tersimpan Cloud' : 'Tersimpan Lokal',
                  alignEnd: true,
                ),
              ),
            ],
          ),
          const DashedDivider(
            color: AppColors.ink,
            margin: EdgeInsets.symmetric(vertical: AppSpacing.lg),
          ),

          // Itemized List
          ...List.generate(trx.items.length, (index) {
            final item = trx.items[index];
            return Padding(
              padding: EdgeInsets.only(
                bottom: index == trx.items.length - 1 ? 0 : AppSpacing.md,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.product.nama,
                          style: AppTextStyles.bodyMd.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${item.qty} × ${CurrencyFormatter.format(item.product.harga)}',
                          style: AppTextStyles.labelSm.copyWith(
                            color: AppColors.textSecondary,
                            fontFeatures: AppTextStyles.tabularFeatures,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Text(
                    CurrencyFormatter.format(item.subtotal),
                    style: AppTextStyles.bodyMd.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppTextStyles.tabularFeatures,
                    ),
                  ),
                ],
              ),
            );
          }),
          const DashedDivider(
            color: AppColors.ink,
            margin: EdgeInsets.symmetric(vertical: AppSpacing.lg),
          ),

          // Totals Breakdown
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total (${trx.totalItems} Item)',
                style: AppTextStyles.bodyMd.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    CurrencyFormatter.format(trx.total),
                    style: AppTextStyles.priceMd,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tunai',
                style: AppTextStyles.bodyMd.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                CurrencyFormatter.format(trx.bayar),
                style: AppTextStyles.bodyMd.copyWith(
                  fontWeight: FontWeight.w600,
                  fontFeatures: AppTextStyles.tabularFeatures,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.primaryFixed.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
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
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      CurrencyFormatter.format(trx.kembalian),
                      style: AppTextStyles.bodyLg.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: AppTextStyles.tabularFeatures,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const DashedDivider(
            color: AppColors.ink,
            margin: EdgeInsets.symmetric(vertical: AppSpacing.lg),
          ),

          // Footer
          Column(
            children: [
              Text(
                'Terima kasih sudah berbelanja!',
                style: AppTextStyles.bodySm.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                'Dicetak via Aplikasi KASIRKU',
                style: AppTextStyles.labelSm.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActionDock(TransactionModel trx) {
    return Container(
      color: AppColors.background,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenMargin,
        AppSpacing.sm,
        AppSpacing.screenMargin,
        AppSpacing.lg,
      ),
      child: NeubrutalCard(
        color: AppColors.secondary,
        radius: AppBorders.radiusXl,
        sharpCorner: NeubrutalSharpCorner.topRight,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Obx(
          () => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NeubrutalButton(
                label: 'Bagikan Struk (PDF / WhatsApp)',
                leadingIcon: Icons.share_outlined,
                variant: NeubrutalButtonVariant.primary,
                isFullWidth: true,
                minHeight: 48,
                isLoading: controller.isExportingReceipt.value,
                onPressed: () => controller.shareReceipt(trx),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: NeubrutalButton(
                      label: 'Cetak Struk',
                      leadingIcon: Icons.print_outlined,
                      variant: NeubrutalButtonVariant.secondary,
                      isFullWidth: true,
                      minHeight: AppSpacing.minTouchTarget,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                      onPressed: controller.isExportingReceipt.value
                          ? null
                          : () => controller.printReceipt(trx),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: NeubrutalButton(
                      label: 'Transaksi Baru',
                      leadingIcon: Icons.add_rounded,
                      variant: NeubrutalButtonVariant.secondary,
                      isFullWidth: true,
                      minHeight: AppSpacing.minTouchTarget,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                      onPressed: controller.startNewTransaction,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({
    required this.label,
    required this.value,
    this.alignEnd = false,
    this.isMono = false,
    this.isTabular = false,
  });

  final String label;
  final String value;
  final bool alignEnd;
  final bool isMono;
  final bool isTabular;

  @override
  Widget build(BuildContext context) {
    final valueStyle = isMono
        ? AppTextStyles.monoSm.copyWith(fontWeight: FontWeight.w700)
        : AppTextStyles.labelSm.copyWith(
            fontWeight: FontWeight.w700,
            fontFeatures: isTabular ? AppTextStyles.tabularFeatures : null,
          );

    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.labelSm.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: valueStyle,
          textAlign: alignEnd ? TextAlign.right : TextAlign.left,
        ),
      ],
    );
  }
}
