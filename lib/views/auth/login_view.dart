import 'package:get/get.dart';
import 'package:kasirku/controllers/auth_controller.dart';
import 'package:kasirku/theme/app_colors.dart';
import 'package:kasirku/views/widgets/dashed_divider.dart';
import 'package:kasirku/views/widgets/error_state.dart';
import 'package:kasirku/views/widgets/neubrutal_button.dart';
import 'package:kasirku/views/widgets/neubrutal_card.dart';
import 'package:kasirku/views/widgets/neubrutal_text_field.dart';
import 'package:material_ui/material_ui.dart';

/// KASIRKU Login screen modeled strictly after Stitch visual reference
/// (`kasirku_masuk_akun_login_screen`).
///
/// Performance-optimized for silky keyboard animations:
/// - No `LayoutBuilder` or `MediaQuery` height recalculations on keyboard open.
/// - Narrow `Obx` scopes on leaf reactive widgets only.
/// - `RepaintBoundary` + `const` around static header and dashed dividers.
/// - All styles sourced from cached `Theme.of(context).textTheme`.
class LoginView extends GetView<AuthController> {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenMargin,
            vertical: AppSpacing.xl,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const RepaintBoundary(
                    child: _BrandHeader(
                      subtitle: 'Kasir Praktis untuk Warung & UMKM',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  _buildAuthFrame(textTheme),
                  const SizedBox(height: AppSpacing.xl),
                  _buildFooter(textTheme),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAuthFrame(TextTheme textTheme) {
    return NeubrutalCard(
      color: AppColors.secondary,
      radius: AppBorders.radiusXl,
      sharpCorner: NeubrutalSharpCorner.topRight,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: NeubrutalCard(
        color: AppColors.surface,
        radius: 20,
        padding: const EdgeInsets.all(20),
        child: Form(
          key: controller.loginFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Narrow Obx: only status/error banner rebuilds when messages change
              Obx(() {
                final err = controller.errorMessage.value;
                final info = controller.infoMessage.value;
                if (err.isEmpty && info.isEmpty) {
                  return const SizedBox.shrink();
                }
                return Column(
                  children: [
                    if (err.isNotEmpty) ...[
                      KasirkuStatusBanner.error(message: err),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    if (info.isNotEmpty) ...[
                      KasirkuStatusBanner(
                        message: info,
                        icon: Icons.check_circle_outline_rounded,
                        backgroundColor: AppColors.success,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                  ],
                );
              }),
              // Email field: only the trailing green checkmark badge is reactive
              NeubrutalTextField(
                label: 'Email Pemilik',
                controller: controller.loginEmailController,
                focusNode: controller.loginEmailFocusNode,
                hintText: 'warung.berkah@gmail.com',
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                validator: controller.validateLoginEmail,
                onFieldSubmitted: (_) => controller.focusLoginPassword(),
                suffixWidget: Obx(
                  () => controller.isLoginEmailValid.value
                      ? const Padding(
                          padding: EdgeInsets.only(right: 10),
                          child: Center(
                            widthFactor: 1,
                            child: NeubrutalValidCheckBadge(),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              // Password field: tiny Obx strictly for obscureText toggle
              Obx(
                () => NeubrutalTextField(
                  label: 'Kata Sandi',
                  controller: controller.loginPasswordController,
                  focusNode: controller.loginPasswordFocusNode,
                  hintText: 'Masukkan kata sandi',
                  obscureText: controller.obscureLoginPassword.value,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  validator: controller.validateLoginPassword,
                  onToggleObscure: controller.toggleLoginPasswordVisibility,
                  onFieldSubmitted: (_) => controller.login(),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _buildRememberAndForgotRow(textTheme),
              const SizedBox(height: AppSpacing.sm),
              // Primary Email Login CTA — listens ONLY to isEmailLoading
              Obx(
                () => NeubrutalButton(
                  label: 'Masuk ke KASIRKU',
                  variant: NeubrutalButtonVariant.primary,
                  isFullWidth: true,
                  minHeight: 48,
                  isLoading: controller.isEmailLoading.value,
                  onPressed: controller.isGoogleLoading.value
                      ? null
                      : controller.login,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              RepaintBoundary(
                child: Row(
                  children: [
                    const Expanded(
                      child: DashedDivider(color: AppColors.borderMuted),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'atau',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const Expanded(
                      child: DashedDivider(color: AppColors.borderMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              // Google Sign-In Coral CTA — listens ONLY to isGoogleLoading
              Obx(
                () => NeubrutalButton(
                  label: 'Masuk dengan Google',
                  variant: NeubrutalButtonVariant.orange,
                  isFullWidth: true,
                  minHeight: 48,
                  isLoading: controller.isGoogleLoading.value,
                  leadingWidget: Text(
                    'G',
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  onPressed: controller.isEmailLoading.value
                      ? null
                      : controller.loginWithGoogle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRememberAndForgotRow(TextTheme textTheme) {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: controller.toggleRememberMe,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSpacing.minTouchTarget,
              ),
              child: Row(
                children: [
                  Obx(() {
                    final checked = controller.rememberMe.value;
                    return Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: checked ? AppColors.success : AppColors.surface,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: AppColors.border,
                          width: AppBorders.width,
                        ),
                      ),
                      child: checked
                          ? const Icon(
                              Icons.check_rounded,
                              size: 16,
                              color: AppColors.ink,
                            )
                          : null,
                    );
                  }),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Tetap masuk di perangkat ini',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        TextButton(
          onPressed: controller.requestPasswordReset,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            minimumSize: const Size(
              AppSpacing.minTouchTarget,
              AppSpacing.minTouchTarget,
            ),
          ),
          child: Text(
            'Lupa sandi?',
            style: textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
              decoration: TextDecoration.underline,
              decorationColor: AppColors.ink,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFooter(TextTheme textTheme) {
    return Column(
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Belum punya akun warung? ',
              style: textTheme.bodyMedium?.copyWith(color: AppColors.ink),
            ),
            GestureDetector(
              onTap: controller.goToRegister,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
                child: Text(
                  'Daftar Sekarang',
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                    decoration: TextDecoration.underline,
                    decorationColor: AppColors.ink,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Dengan masuk, Anda menyetujui Syarat & Kebijakan Privasi',
          textAlign: TextAlign.center,
          style: textTheme.labelSmall?.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader({required this.subtitle});

  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Container(
          width: 48,
          height: 48,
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
            size: 24,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'KASIRKU',
          style: textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          subtitle,
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
