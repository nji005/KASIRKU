import 'package:get/get.dart';
import 'package:kasirku/controllers/auth_controller.dart';
import 'package:kasirku/theme/app_colors.dart';
import 'package:kasirku/views/widgets/error_state.dart';
import 'package:kasirku/views/widgets/neubrutal_button.dart';
import 'package:kasirku/views/widgets/neubrutal_card.dart';
import 'package:kasirku/views/widgets/neubrutal_text_field.dart';
import 'package:material_ui/material_ui.dart';

/// KASIRKU Register screen styled consistently with [LoginView].
/// Optimized for smooth keyboard animations with narrow leaf `Obx` scopes,
/// cached theme typography, `RepaintBoundary` header, and managed `FocusNode`s.
class RegisterView extends GetView<AuthController> {
  const RegisterView({super.key});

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
            vertical: AppSpacing.lg,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildTopBar(),
                  const SizedBox(height: AppSpacing.md),
                  const RepaintBoundary(child: _RegisterHeader()),
                  const SizedBox(height: AppSpacing.xl),
                  _buildRegisterFrame(),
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

  Widget _buildTopBar() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        button: true,
        label: 'Kembali ke halaman masuk',
        child: GestureDetector(
          onTap: controller.goToLogin,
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
    );
  }

  Widget _buildRegisterFrame() {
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
          key: controller.registerFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Obx(() {
                final err = controller.errorMessage.value;
                if (err.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                  child: KasirkuStatusBanner.error(message: err),
                );
              }),
              NeubrutalTextField(
                label: 'Nama Warung',
                controller: controller.shopNameController,
                focusNode: controller.shopNameFocusNode,
                hintText: 'Contoh: Warung Berkah',
                keyboardType: TextInputType.name,
                textInputAction: TextInputAction.next,
                validator: controller.validateShopName,
                onFieldSubmitted: (_) => controller.focusRegisterEmail(),
                suffixWidget: Obx(
                  () => controller.isShopNameValid.value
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
              NeubrutalTextField(
                label: 'Email Pemilik',
                controller: controller.registerEmailController,
                focusNode: controller.registerEmailFocusNode,
                hintText: 'warung.berkah@gmail.com',
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                validator: controller.validateRegisterEmail,
                onFieldSubmitted: (_) => controller.focusRegisterPassword(),
                suffixWidget: Obx(
                  () => controller.isRegisterEmailValid.value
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
              Obx(
                () => NeubrutalTextField(
                  label: 'Kata Sandi',
                  controller: controller.registerPasswordController,
                  focusNode: controller.registerPasswordFocusNode,
                  hintText: 'Minimal 6 karakter',
                  obscureText: controller.obscureRegisterPassword.value,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  validator: controller.validateRegisterPassword,
                  onToggleObscure: controller.toggleRegisterPasswordVisibility,
                  onFieldSubmitted: (_) => controller.focusConfirmPassword(),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Obx(
                () => NeubrutalTextField(
                  label: 'Konfirmasi Kata Sandi',
                  controller: controller.confirmPasswordController,
                  focusNode: controller.confirmPasswordFocusNode,
                  hintText: 'Ulangi kata sandi',
                  obscureText: controller.obscureConfirmPassword.value,
                  textInputAction: TextInputAction.done,
                  validator: controller.validateConfirmPassword,
                  showValidBadge: controller.isConfirmPasswordValid.value,
                  onToggleObscure: controller.toggleConfirmPasswordVisibility,
                  onFieldSubmitted: (_) => controller.register(),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Obx(
                () => NeubrutalButton(
                  label: 'Daftar ke KASIRKU',
                  variant: NeubrutalButtonVariant.primary,
                  isFullWidth: true,
                  minHeight: 48,
                  isLoading: controller.isEmailLoading.value,
                  onPressed: controller.register,
                ),
              ),
            ],
          ),
        ),
      ),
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
              'Sudah punya akun warung? ',
              style: textTheme.bodyMedium?.copyWith(color: AppColors.ink),
            ),
            GestureDetector(
              onTap: controller.goToLogin,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
                child: Text(
                  'Masuk Sekarang',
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
          'Dengan mendaftar, Anda menyetujui Syarat & Kebijakan Privasi',
          textAlign: TextAlign.center,
          style: textTheme.labelSmall?.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _RegisterHeader extends StatelessWidget {
  const _RegisterHeader();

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
          'Daftar Akun Warung',
          style: textTheme.headlineMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Atur kasir, stok, dan struk warung Anda dalam satu aplikasi',
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
