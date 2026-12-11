import 'package:get/get.dart';
import 'package:kasirku/controllers/auth_controller.dart';
import 'package:kasirku/controllers/report_controller.dart';
import 'package:kasirku/theme/app_colors.dart';
import 'package:kasirku/theme/app_theme.dart';
import 'package:kasirku/views/widgets/dashed_divider.dart';
import 'package:kasirku/views/widgets/error_state.dart';
import 'package:kasirku/views/widgets/neubrutal_button.dart';
import 'package:kasirku/views/widgets/neubrutal_card.dart';
import 'package:material_ui/material_ui.dart';

/// Account & Settings tab rendered inside `MainShellView`.
/// Displays shop owner profile, offline sync status, low-stock notification test,
/// and Logout action — zero business logic inside view.
class AccountView extends GetView<AuthController> {
  const AccountView({super.key});

  ReportController get _reportController => Get.find<ReportController>();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenMargin,
            AppSpacing.md,
            AppSpacing.screenMargin,
            120,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(),
              const SizedBox(height: AppSpacing.md),
              _buildProfileHeroCard(),
              Obx(
                () => _reportController.statusMessage.value.isNotEmpty
                    ? Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.md),
                        child: KasirkuStatusBanner(
                          message: _reportController.statusMessage.value,
                          icon: Icons.info_outline_rounded,
                          backgroundColor: AppColors.primaryFixed,
                          actionLabel: 'Tutup',
                          onAction: _reportController.clearStatusMessage,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(height: AppSpacing.md),
              _buildSyncStatusCard(),
              const SizedBox(height: AppSpacing.md),
              _buildNotificationTestCard(),
              const SizedBox(height: AppSpacing.lg),
              Obx(
                () => NeubrutalButton(
                  label: 'Keluar Akun (Logout)',
                  leadingIcon: Icons.logout_rounded,
                  variant: NeubrutalButtonVariant.orange,
                  isFullWidth: true,
                  minHeight: 48,
                  isLoading: controller.isLogoutLoading.value,
                  onPressed: () => _confirmLogout(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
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
                  'Akun Warung',
                  style: AppTextStyles.h1,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  'Profil pemilik & pengaturan sinkronisasi',
                  style: AppTextStyles.bodySm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.primary,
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
        ],
      ),
    );
  }

  Widget _buildProfileHeroCard() {
    return Obx(() {
      final user = controller.currentUser.value;
      final shopName = user?.namaToko ?? _reportController.shopName;
      final email = user?.email ?? 'Mode Lokal / Belum Login';
      final isOnline = _reportController.isOnline.value;
      final initial = shopName.trim().isNotEmpty
          ? shopName.trim().substring(0, 1).toUpperCase()
          : 'K';

      return NeubrutalCard(
        color: AppColors.secondary,
        radius: AppBorders.radiusXl,
        sharpCorner: NeubrutalSharpCorner.topRight,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: NeubrutalCard(
          color: AppColors.surface,
          radius: AppBorders.radiusLg,
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.border,
                    width: AppBorders.width,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  initial,
                  style: AppTextStyles.h1.copyWith(color: AppColors.ink),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shopName,
                      style: AppTextStyles.h2,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      email,
                      style: AppTextStyles.bodySm.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isOnline
                            ? AppColors.success.withValues(alpha: 0.25)
                            : AppColors.tertiaryContainer,
                        borderRadius: AppBorders.pill,
                        border: Border.all(color: AppColors.border),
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
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              isOnline ? 'Terhubung ke Cloud' : 'Mode Offline',
                              style: AppTextStyles.labelSm.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildSyncStatusCard() {
    return Obx(() {
      final unsynced = _reportController.unsyncedCount;
      final syncing = _reportController.isSyncing.value;

      return NeubrutalCard(
        color: AppColors.surface,
        radius: AppBorders.radiusLg,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Status Sinkronisasi',
                    style: AppTextStyles.h2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: unsynced > 0
                        ? AppColors.tertiaryContainer
                        : AppColors.success.withValues(alpha: 0.25),
                    borderRadius: AppBorders.pill,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    unsynced > 0 ? '$unsynced Belum Sync' : 'Semua Tersinkron',
                    style: AppTextStyles.labelSm.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ],
            ),
            const DashedDivider(
              color: AppColors.borderMuted,
              margin: EdgeInsets.symmetric(vertical: AppSpacing.md),
            ),
            Text(
              unsynced > 0
                  ? 'Ada $unsynced transaksi lokal yang menunggu diunggah ke Firestore saat koneksi tersedia.'
                  : 'Seluruh transaksi lokal sudah tersimpan aman di Firestore.',
              style: AppTextStyles.bodySm.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            NeubrutalButton(
              label: 'Sinkronkan Sekarang',
              leadingIcon: Icons.cloud_sync_outlined,
              variant: NeubrutalButtonVariant.primary,
              isFullWidth: true,
              isLoading: syncing,
              onPressed: _reportController.syncPendingTransactions,
            ),
          ],
        ),
      );
    });
  }

  Widget _buildNotificationTestCard() {
    return NeubrutalCard(
      color: AppColors.surface,
      radius: AppBorders.radiusLg,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.notifications_active_outlined,
                size: 20,
                color: AppColors.ink,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Peringatan Stok Menipis',
                  style: AppTextStyles.h2,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const DashedDivider(
            color: AppColors.borderMuted,
            margin: EdgeInsets.symmetric(vertical: AppSpacing.md),
          ),
          Text(
            'Uji tampilan notifikasi lokal KASIRKU saat stok barang mencapai batas minimum.',
            style: AppTextStyles.bodySm.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          NeubrutalButton(
            label: 'Tes Notifikasi Stok',
            leadingIcon: Icons.notification_add_outlined,
            variant: NeubrutalButtonVariant.secondary,
            isFullWidth: true,
            onPressed: _reportController.sendTestLowStockNotification,
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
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
                Text('Keluar dari KASIRKU?', style: AppTextStyles.h2),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Anda perlu masuk kembali menggunakan email dan kata sandi pemilik warung.',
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
                        label: 'Keluar',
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
      await controller.logout();
    }
  }
}
