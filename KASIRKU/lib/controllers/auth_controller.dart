import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:kasirku/controllers/cart_controller.dart';
import 'package:kasirku/controllers/main_nav_controller.dart';
import 'package:kasirku/controllers/product_controller.dart';
import 'package:kasirku/controllers/report_controller.dart';
import 'package:kasirku/helpers/form_validator.dart';
import 'package:kasirku/models/user_model.dart';
import 'package:kasirku/routes/app_routes.dart';
import 'package:kasirku/services/auth_service.dart';
import 'package:kasirku/services/local_db_service.dart';
import 'package:material_ui/material_ui.dart';

/// GetX controller managing authentication state, persistent session hydration,
/// form validation, Google Sign-In, focus management, and logout.
class AuthController extends GetxController {
  AuthController({AuthService? authService})
      : _authService = authService ??
            (Get.isRegistered<AuthService>()
                ? Get.find<AuthService>()
                : AuthService());

  final AuthService _authService;

  // Form keys
  final GlobalKey<FormState> loginFormKey = GlobalKey<FormState>();
  final GlobalKey<FormState> registerFormKey = GlobalKey<FormState>();

  // Login controllers & FocusNodes (managed here to prevent recreation on rebuilds)
  final TextEditingController loginEmailController = TextEditingController();
  final TextEditingController loginPasswordController = TextEditingController();
  final FocusNode loginEmailFocusNode = FocusNode();
  final FocusNode loginPasswordFocusNode = FocusNode();

  // Register controllers & FocusNodes
  final TextEditingController shopNameController = TextEditingController();
  final TextEditingController registerEmailController = TextEditingController();
  final TextEditingController registerPasswordController =
      TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();
  final FocusNode shopNameFocusNode = FocusNode();
  final FocusNode registerEmailFocusNode = FocusNode();
  final FocusNode registerPasswordFocusNode = FocusNode();
  final FocusNode confirmPasswordFocusNode = FocusNode();

  // Reactive UI state — separated per action to prevent cross-button stuck spinners
  final Rxn<UserModel> currentUser = Rxn<UserModel>();
  final RxBool isEmailLoading = false.obs;
  final RxBool isGoogleLoading = false.obs;
  final RxBool isLogoutLoading = false.obs;
  final RxString errorMessage = ''.obs;
  final RxString infoMessage = ''.obs;

  // Input UI toggles & live validation badges
  final RxBool obscureLoginPassword = true.obs;
  final RxBool obscureRegisterPassword = true.obs;
  final RxBool obscureConfirmPassword = true.obs;
  final RxBool rememberMe = true.obs;

  final RxBool isLoginEmailValid = false.obs;
  final RxBool isShopNameValid = false.obs;
  final RxBool isRegisterEmailValid = false.obs;
  final RxBool isConfirmPasswordValid = false.obs;

  StreamSubscription<User?>? _authSubscription;

  bool get isLoggedIn => _authService.isLoggedIn;

  bool get isAnyLoading =>
      isEmailLoading.value || isGoogleLoading.value || isLogoutLoading.value;

  String get initialRoute => isLoggedIn ? AppRoutes.main : AppRoutes.login;

  @override
  void onInit() {
    super.onInit();
    _resetAllLoadingStates();
    _attachFieldListeners();
    _listenToSessionChanges();
    hydrateCurrentUser();
  }

  void _resetAllLoadingStates() {
    isEmailLoading.value = false;
    isGoogleLoading.value = false;
    isLogoutLoading.value = false;
  }

  void _attachFieldListeners() {
    loginEmailController.addListener(() {
      final valid = FormValidator.email(loginEmailController.text) == null;
      if (isLoginEmailValid.value != valid) {
        isLoginEmailValid.value = valid;
      }
      _clearMessages();
    });
    loginPasswordController.addListener(_clearMessages);

    shopNameController.addListener(() {
      final valid = FormValidator.shopName(shopNameController.text) == null;
      if (isShopNameValid.value != valid) {
        isShopNameValid.value = valid;
      }
      _clearMessages();
    });
    registerEmailController.addListener(() {
      final valid = FormValidator.email(registerEmailController.text) == null;
      if (isRegisterEmailValid.value != valid) {
        isRegisterEmailValid.value = valid;
      }
      _clearMessages();
    });
    registerPasswordController.addListener(() {
      _updateConfirmPasswordValidity();
      _clearMessages();
    });
    confirmPasswordController.addListener(() {
      _updateConfirmPasswordValidity();
      _clearMessages();
    });
  }

  void _updateConfirmPasswordValidity() {
    final confirm = confirmPasswordController.text;
    final valid = confirm.isNotEmpty &&
        FormValidator.confirmPassword(
              confirm,
              registerPasswordController.text,
            ) ==
            null;
    if (isConfirmPasswordValid.value != valid) {
      isConfirmPasswordValid.value = valid;
    }
  }

  void _listenToSessionChanges() {
    _authSubscription = _authService.authStateChanges.listen((user) async {
      if (user == null) {
        currentUser.value = null;
      } else {
        if (Get.isRegistered<LocalDbService>() &&
            Get.find<LocalDbService>().activeUid != user.uid) {
          await Get.find<LocalDbService>().switchUser(user.uid);
        }
        if (currentUser.value?.uid != user.uid) {
          currentUser.value = await _authService.getCurrentUserProfile();
        }
      }
    });
  }

  /// Isolates local SQLite storage and resets/reloads in-memory controllers
  /// whenever the active account session changes (login, register, Google, logout).
  Future<void> _onAccountSessionChanged(String? uid) async {
    if (Get.isRegistered<LocalDbService>()) {
      await Get.find<LocalDbService>().switchUser(uid);
    }

    if (Get.isRegistered<CartController>()) {
      Get.find<CartController>().clearCart();
    }

    if (uid == null) {
      if (Get.isRegistered<ProductController>()) {
        Get.find<ProductController>().resetState();
      }
      if (Get.isRegistered<ReportController>()) {
        Get.find<ReportController>().resetState();
      }
    } else {
      if (Get.isRegistered<ProductController>()) {
        unawaited(Get.find<ProductController>().reloadForCurrentUser());
      }
      if (Get.isRegistered<ReportController>()) {
        unawaited(Get.find<ReportController>().reloadForCurrentUser());
      }
    }
  }

  Future<void> hydrateCurrentUser() async {
    if (!_authService.isLoggedIn) {
      currentUser.value = null;
      return;
    }
    currentUser.value = await _authService.getCurrentUserProfile();
  }

  void _clearMessages() {
    if (errorMessage.value.isNotEmpty) errorMessage.value = '';
    if (infoMessage.value.isNotEmpty) infoMessage.value = '';
  }

  // Validation delegates (keep views free of validation logic)
  String? validateLoginEmail(String? value) => FormValidator.email(value);
  String? validateLoginPassword(String? value) => FormValidator.password(value);
  String? validateShopName(String? value) => FormValidator.shopName(value);
  String? validateRegisterEmail(String? value) => FormValidator.email(value);
  String? validateRegisterPassword(String? value) =>
      FormValidator.password(value);
  String? validateConfirmPassword(String? value) =>
      FormValidator.confirmPassword(value, registerPasswordController.text);

  // Focus traversal helpers
  void focusLoginPassword() => loginPasswordFocusNode.requestFocus();
  void focusRegisterEmail() => registerEmailFocusNode.requestFocus();
  void focusRegisterPassword() => registerPasswordFocusNode.requestFocus();
  void focusConfirmPassword() => confirmPasswordFocusNode.requestFocus();

  // UI toggle actions
  void toggleLoginPasswordVisibility() =>
      obscureLoginPassword.value = !obscureLoginPassword.value;

  void toggleRegisterPasswordVisibility() =>
      obscureRegisterPassword.value = !obscureRegisterPassword.value;

  void toggleConfirmPasswordVisibility() =>
      obscureConfirmPassword.value = !obscureConfirmPassword.value;

  void toggleRememberMe() => rememberMe.value = !rememberMe.value;

  // Navigation actions
  void goToRegister() {
    _clearMessages();
    _resetAllLoadingStates();
    Get.toNamed(AppRoutes.register);
  }

  void goToLogin() {
    _clearMessages();
    _resetAllLoadingStates();
    if (Get.previousRoute == AppRoutes.login) {
      Get.back<void>();
    } else {
      Get.offNamed(AppRoutes.login);
    }
  }

  // ---------------------------------------------------------------------------
  // Authentication Operations
  // ---------------------------------------------------------------------------

  Future<void> login() async {
    if (isAnyLoading) return;
    _clearMessages();
    final isValid = loginFormKey.currentState?.validate() ?? false;
    if (!isValid) return;

    isEmailLoading.value = true;
    try {
      final profile = await _authService.loginWithEmail(
        email: loginEmailController.text,
        password: loginPasswordController.text,
      );
      currentUser.value = profile;
      loginPasswordController.clear();
      await _onAccountSessionChanged(profile.uid);
      _resetMainShellTab();
      // Reset all loading flags BEFORE navigating so destination screens never see stale spinners
      _resetAllLoadingStates();
      unawaited(Get.offAllNamed(AppRoutes.main));
    } on AuthFailureException catch (e) {
      errorMessage.value = e.message;
    } catch (_) {
      errorMessage.value = 'Gagal masuk akun. Periksa koneksi lalu coba lagi.';
    } finally {
      _resetAllLoadingStates();
    }
  }

  Future<void> register() async {
    if (isAnyLoading) return;
    _clearMessages();
    final isValid = registerFormKey.currentState?.validate() ?? false;
    if (!isValid) return;

    isEmailLoading.value = true;
    try {
      final profile = await _authService.registerWithEmail(
        email: registerEmailController.text,
        password: registerPasswordController.text,
        namaToko: shopNameController.text,
      );
      currentUser.value = profile;
      registerPasswordController.clear();
      confirmPasswordController.clear();
      await _onAccountSessionChanged(profile.uid);
      _resetMainShellTab();
      _resetAllLoadingStates();
      unawaited(Get.offAllNamed(AppRoutes.main));
    } on AuthFailureException catch (e) {
      errorMessage.value = e.message;
    } catch (_) {
      errorMessage.value =
          'Gagal mendaftarkan akun warung. Silakan coba kembali.';
    } finally {
      _resetAllLoadingStates();
    }
  }

  Future<void> loginWithGoogle() async {
    if (isAnyLoading) return;
    _clearMessages();

    isGoogleLoading.value = true;
    try {
      final profile = await _authService.signInWithGoogle();
      // User dismissed Google account chooser — exit quietly without error banner
      if (profile == null) return;

      currentUser.value = profile;
      loginPasswordController.clear();
      await _onAccountSessionChanged(profile.uid);
      _resetMainShellTab();
      _resetAllLoadingStates();
      unawaited(Get.offAllNamed(AppRoutes.main));
    } on AuthFailureException catch (e) {
      errorMessage.value = e.message;
    } catch (_) {
      errorMessage.value =
          'Gagal masuk dengan Google. Periksa koneksi internet lalu coba lagi.';
    } finally {
      _resetAllLoadingStates();
    }
  }

  Future<void> requestPasswordReset() async {
    if (isAnyLoading) return;
    _clearMessages();
    final email = loginEmailController.text.trim();
    final emailError = FormValidator.email(email);
    if (emailError != null) {
      errorMessage.value =
          'Masukkan alamat email yang valid terlebih dahulu untuk reset sandi.';
      return;
    }

    isEmailLoading.value = true;
    try {
      await _authService.sendPasswordResetEmail(email);
      infoMessage.value =
          'Tautan atur ulang kata sandi telah dikirim ke $email.';
    } on AuthFailureException catch (e) {
      errorMessage.value = e.message;
    } catch (_) {
      errorMessage.value = 'Gagal mengirim email reset kata sandi.';
    } finally {
      _resetAllLoadingStates();
    }
  }

  Future<void> logout() async {
    if (isLogoutLoading.value) return;
    _clearMessages();
    isLogoutLoading.value = true;

    try {
      await _authService.logout().timeout(
        const Duration(seconds: 5),
        onTimeout: () {},
      );
    } on AuthFailureException catch (e) {
      debugPrint('AuthController logout warning: ${e.message}');
    } catch (e) {
      debugPrint('AuthController logout unexpected warning: $e');
    } finally {
      await _onAccountSessionChanged(null);
      _resetMainShellTab();
      currentUser.value = null;
      loginPasswordController.clear();
      registerPasswordController.clear();
      confirmPasswordController.clear();
      _resetAllLoadingStates();
    }

    unawaited(Get.offAllNamed(AppRoutes.login));
  }

  void _resetMainShellTab() {
    if (Get.isRegistered<MainNavController>()) {
      Get.find<MainNavController>().currentIndex.value =
          MainNavController.tabPos;
    }
  }

  @override
  void onClose() {
    _authSubscription?.cancel();
    loginEmailController.dispose();
    loginPasswordController.dispose();
    loginEmailFocusNode.dispose();
    loginPasswordFocusNode.dispose();
    shopNameController.dispose();
    registerEmailController.dispose();
    registerPasswordController.dispose();
    confirmPasswordController.dispose();
    shopNameFocusNode.dispose();
    registerEmailFocusNode.dispose();
    registerPasswordFocusNode.dispose();
    confirmPasswordFocusNode.dispose();
    super.onClose();
  }
}
