import 'package:get/get.dart';
import 'package:kasirku/controllers/cart_controller.dart';
import 'package:kasirku/controllers/product_controller.dart';
import 'package:kasirku/helpers/currency_formatter.dart';
import 'package:kasirku/models/product_model.dart';
import 'package:kasirku/routes/app_routes.dart';
import 'package:kasirku/theme/app_colors.dart';
import 'package:kasirku/theme/app_theme.dart';
import 'package:kasirku/views/widgets/dashed_divider.dart';
import 'package:kasirku/views/widgets/neubrutal_button.dart';
import 'package:kasirku/views/widgets/neubrutal_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Dual-mode barcode scanner modeled after Stitch visual reference
/// (`kasirku_pindai_barcode_barcode_scanner_screen`).
///
/// Supported `Get.arguments`:
/// - `'input'` — immediately returns the scanned code via `Get.back(result: code)`.
/// - `'cart'` (default) — looks up the product via [ProductController.findByBarcode],
///   shows an asymmetric preview sheet, and supports manual entry or adding unknown items.
class ScannerView extends StatefulWidget {
  const ScannerView({super.key});

  @override
  State<ScannerView> createState() => _ScannerViewState();
}

class _ScannerViewState extends State<ScannerView>
    with SingleTickerProviderStateMixin {
  late final MobileScannerController _scannerController;
  late final AnimationController _scanLineController;
  late final Animation<double> _scanLineOffset;

  late final String _mode;
  void Function(ProductModel product)? _onCartProductScanned;

  String? _lastScannedCode;
  DateTime? _lastScannedAt;
  ProductModel? _scannedProduct;
  bool _notFound = false;
  bool _addedToCartSuccess = false;
  bool _hasReturnedInput = false;

  bool get _isInputMode => _mode == 'input';

  ProductController get _productController => Get.find<ProductController>();

  CartController get _cartController => Get.find<CartController>();

  @override
  void initState() {
    super.initState();
    _parseArguments();

    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      detectionTimeoutMs: 600,
    );

    _scanLineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _scanLineOffset = Tween<double>(begin: -56, end: 56).animate(
      CurvedAnimation(parent: _scanLineController, curve: Curves.easeInOut),
    );
  }

  void _parseArguments() {
    final args = Get.arguments;
    if (args is String && (args == 'input' || args == 'cart')) {
      _mode = args;
    } else if (args is Map) {
      final rawMode = args['mode']?.toString();
      _mode = rawMode == 'input' ? 'input' : 'cart';
      final cb = args['onProductScanned'];
      if (cb is void Function(ProductModel)) {
        _onCartProductScanned = cb;
      }
    } else {
      _mode = 'cart';
    }
  }

  @override
  void dispose() {
    _scanLineController.dispose();
    _scannerController.dispose();
    super.dispose();
  }

  void _handleBarcodeCapture(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final rawValue = barcode.rawValue?.trim();
      if (rawValue != null && rawValue.isNotEmpty) {
        _processScannedCode(rawValue);
        break;
      }
    }
  }

  void _processScannedCode(String code, {bool bypassDebounce = false}) {
    final now = DateTime.now();
    if (!bypassDebounce &&
        _lastScannedCode == code &&
        _lastScannedAt != null &&
        now.difference(_lastScannedAt!) < const Duration(milliseconds: 1600)) {
      return;
    }

    _lastScannedCode = code;
    _lastScannedAt = now;

    if (_isInputMode) {
      if (_hasReturnedInput) return;
      _hasReturnedInput = true;
      Get.back<String>(result: code);
      return;
    }

    final found = _productController.findByBarcode(code);
    var added = false;
    if (found != null) {
      added = _cartController.addToCart(found, fromScan: true);
      _productController.ensureProductVisibleAfterScan(found);
      if (added) {
        _onCartProductScanned?.call(found);
      }
    }

    setState(() {
      _scannedProduct = found;
      _notFound = found == null;
      _addedToCartSuccess = added;
    });
  }

  Future<void> _toggleFlashlight() async {
    try {
      await _scannerController.toggleTorch();
    } catch (e) {
      debugPrint('ScannerView torch toggle warning: $e');
    }
  }

  Future<void> _openManualEntryDialog() async {
    final formKey = GlobalKey<FormState>();
    final manualController = TextEditingController(text: _lastScannedCode ?? '');

    final submittedCode = await showDialog<String>(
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
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Ketik Kode Barcode', style: AppTextStyles.h2),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Masukkan angka barcode secara manual jika kamera sulit membaca kemasan.',
                    style: AppTextStyles.bodySm.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: manualController,
                    autofocus: true,
                    style: AppTextStyles.monoMd,
                    cursorColor: AppColors.ink,
                    validator: _productController.validateBarcode,
                    decoration: const InputDecoration(
                      hintText: 'Contoh: 8998866200578',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(
                        child: NeubrutalButton(
                          label: 'Batal',
                          variant: NeubrutalButtonVariant.secondary,
                          onPressed: () => Navigator.of(dialogContext).pop(),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: NeubrutalButton(
                          label: 'Cari',
                          variant: NeubrutalButtonVariant.primary,
                          onPressed: () {
                            if (formKey.currentState?.validate() ?? false) {
                              Navigator.of(dialogContext)
                                  .pop(manualController.text.trim());
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    manualController.dispose();
    if (submittedCode != null && submittedCode.isNotEmpty) {
      _processScannedCode(submittedCode, bypassDebounce: true);
    }
  }

  Future<void> _addUnknownAsNewProduct() async {
    final code = _lastScannedCode;
    if (code == null || code.isEmpty) return;

    await _scannerController.stop();
    final created = await _productController.openAddProduct(
      prefillBarcode: code,
    );
    if (!mounted) return;
    await _scannerController.start();

    if (created != null) {
      _processScannedCode(created.barcode, bypassDebounce: true);
    }
  }

  void _openCartFromScanner() {
    Get.offNamed(AppRoutes.cart);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ink,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Live Camera Feed with Permission & Error Handling
          MobileScanner(
            controller: _scannerController,
            onDetect: _handleBarcodeCapture,
            errorBuilder: (context, error) => _buildCameraErrorView(error),
          ),
          // Flat translucent dark overlay for high contrast HUD legibility
          IgnorePointer(
            child: Container(
              color: AppColors.ink.withValues(alpha: 0.32),
            ),
          ),
          // 2. HUD, Reticle, and Asymmetric Bottom Feedback Sheet
          SafeArea(
            child: Column(
              children: [
                _buildTopHudBar(),
                Expanded(child: _buildCenterReticle()),
                _buildBottomFeedbackSheet(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopHudBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenMargin,
        AppSpacing.md,
        AppSpacing.screenMargin,
        0,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Left: Circular white close button
          Semantics(
            button: true,
            label: 'Tutup pemindai',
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
                  Icons.close_rounded,
                  size: 22,
                  color: AppColors.ink,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          // Center: Cerulean Blue mode indicator pill
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.secondary,
                borderRadius: AppBorders.pill,
                border: Border.all(
                  color: AppColors.border,
                  width: AppBorders.width,
                ),
              ),
              child: Text(
                _isInputMode
                    ? 'Mode: Pindai Barcode Produk'
                    : 'Mode: Tambah ke Keranjang',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelLg.copyWith(color: AppColors.ink),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          // Right: Flashlight toggle button
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: _scannerController,
            builder: (context, state, _) {
              final isOn = state.torchState == TorchState.on;
              return Semantics(
                button: true,
                label: isOn ? 'Matikan senter' : 'Nyalakan senter',
                child: GestureDetector(
                  onTap: _toggleFlashlight,
                  child: Container(
                    width: AppSpacing.minTouchTarget,
                    height: AppSpacing.minTouchTarget,
                    decoration: BoxDecoration(
                      color: isOn ? AppColors.secondary : AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.border,
                        width: AppBorders.width,
                      ),
                    ),
                    child: Icon(
                      isOn
                          ? Icons.flashlight_off_rounded
                          : Icons.flashlight_on_rounded,
                      size: 22,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCenterReticle() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 280,
            height: 170,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.ink.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                // 4px Marigold Yellow corner brackets
                const _ReticleCorners(),
                // Animated Coral Orange horizontal scan line
                AnimatedBuilder(
                  animation: _scanLineOffset,
                  builder: (context, child) {
                    return Transform.translate(
                      offset: Offset(0, _scanLineOffset.value),
                      child: child,
                    );
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 14),
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.tertiary,
                      borderRadius: AppBorders.pill,
                      border: Border.all(color: AppColors.border, width: 0.8),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppBorders.pill,
              border: Border.all(
                color: AppColors.border,
                width: AppBorders.width,
              ),
            ),
            child: Text(
              'Arahkan kamera ke barcode kemasan',
              style: AppTextStyles.labelSm.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomFeedbackSheet() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenMargin,
        0,
        AppSpacing.screenMargin,
        AppSpacing.lg,
      ),
      child: NeubrutalCard(
        color: AppColors.surface,
        radius: AppBorders.radiusXl,
        sharpCorner: NeubrutalSharpCorner.topRight,
        borderWidth: AppBorders.widthThick,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: _isInputMode
            ? _buildInputModeSheetContent()
            : _buildCartModeSheetContent(),
      ),
    );
  }

  Widget _buildInputModeSheetContent() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.primaryFixed,
                borderRadius: AppBorders.pill,
                border: Border.all(
                  color: AppColors.border,
                  width: AppBorders.width,
                ),
              ),
              child: Text(
                'Siap Memindai',
                style: AppTextStyles.labelSm.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Spacer(),
            Text(
              'Otomatis terisi ke form',
              style: AppTextStyles.labelSm.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        NeubrutalButton(
          label: 'Ketik Manual',
          leadingIcon: Icons.keyboard_alt_outlined,
          variant: NeubrutalButtonVariant.secondary,
          isFullWidth: true,
          onPressed: _openManualEntryDialog,
        ),
      ],
    );
  }

  Widget _buildCartModeSheetContent() {
    final product = _scannedProduct;
    final code = _lastScannedCode;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Top Status Strip
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: product != null
                    ? AppColors.success
                    : _notFound
                        ? AppColors.tertiaryContainer
                        : AppColors.primaryFixed,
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
                    product != null
                        ? Icons.check_circle_outline_rounded
                        : _notFound
                            ? Icons.warning_amber_rounded
                            : Icons.qr_code_scanner_rounded,
                    size: 16,
                    color: AppColors.ink,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    product != null
                        ? 'Berhasil Dipindai'
                        : _notFound
                            ? 'Tidak Ditemukan'
                            : 'Siap Memindai',
                    style: AppTextStyles.labelSm.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            if (code != null)
              Flexible(
                child: Text(
                  code,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.monoSm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
          ],
        ),

        const DashedDivider(
          color: AppColors.borderMuted,
          margin: EdgeInsets.symmetric(vertical: AppSpacing.md),
        ),

        if (product != null) ...[
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: AppBorders.thumbnail,
                  border: Border.all(
                    color: AppColors.border,
                    width: AppBorders.width,
                  ),
                ),
                child: const Icon(
                  Icons.inventory_2_outlined,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.nama,
                      style: AppTextStyles.bodyMd.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${CurrencyFormatter.format(product.harga)} • Stok: ${product.stok}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySm.copyWith(
                        color: AppColors.textSecondary,
                        fontFeatures: AppTextStyles.tabularFeatures,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _addedToCartSuccess
                        ? AppColors.primary
                        : AppColors.tertiaryContainer,
                    borderRadius: AppBorders.pill,
                    border: Border.all(
                      color: AppColors.border,
                      width: AppBorders.width,
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _addedToCartSuccess
                          ? '+1 Masuk Keranjang'
                          : 'Batas Stok Tercapai',
                      style: AppTextStyles.labelSm.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Obx(
            () => Row(
              children: [
                Expanded(
                  child: NeubrutalButton(
                    label: 'Ketik Manual',
                    leadingIcon: Icons.keyboard_alt_outlined,
                    variant: NeubrutalButtonVariant.secondary,
                    onPressed: _openManualEntryDialog,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: NeubrutalButton(
                    label: 'Lihat Keranjang (${_cartController.totalItems})',
                    trailingIcon: Icons.arrow_forward_rounded,
                    variant: NeubrutalButtonVariant.primary,
                    onPressed: _openCartFromScanner,
                  ),
                ),
              ],
            ),
          ),
        ] else if (_notFound) ...[
          Text(
            'Barcode "$code" belum terdaftar di katalog produk warung Anda.',
            style: AppTextStyles.bodyMd.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          NeubrutalButton(
            label: '+ Tambah sebagai Produk Baru',
            variant: NeubrutalButtonVariant.primary,
            isFullWidth: true,
            onPressed: _addUnknownAsNewProduct,
          ),
          const SizedBox(height: AppSpacing.sm),
          NeubrutalButton(
            label: 'Ketik Manual',
            leadingIcon: Icons.keyboard_alt_outlined,
            variant: NeubrutalButtonVariant.secondary,
            isFullWidth: true,
            onPressed: _openManualEntryDialog,
          ),
        ] else ...[
          Text(
            'Arahkan barcode kemasan ke dalam kotak kuning untuk menambah produk ke keranjang secara instan.',
            style: AppTextStyles.bodySm.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Obx(
            () => Row(
              children: [
                Expanded(
                  child: NeubrutalButton(
                    label: 'Ketik Manual',
                    leadingIcon: Icons.keyboard_alt_outlined,
                    variant: NeubrutalButtonVariant.secondary,
                    onPressed: _openManualEntryDialog,
                  ),
                ),
                if (_cartController.totalItems > 0) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: NeubrutalButton(
                      label: 'Lihat Keranjang (${_cartController.totalItems})',
                      trailingIcon: Icons.arrow_forward_rounded,
                      variant: NeubrutalButtonVariant.primary,
                      onPressed: _openCartFromScanner,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCameraErrorView(MobileScannerException error) {
    final isPermissionDenied =
        error.errorCode == MobileScannerErrorCode.permissionDenied;

    return Container(
      color: AppColors.background,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: NeubrutalCard(
        color: AppColors.surface,
        radius: AppBorders.radiusXl,
        sharpCorner: NeubrutalSharpCorner.topRight,
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.tertiaryContainer,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.border,
                  width: AppBorders.width,
                ),
              ),
              child: Icon(
                isPermissionDenied
                    ? Icons.no_photography_outlined
                    : Icons.videocam_off_outlined,
                size: 38,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              isPermissionDenied
                  ? 'Izin Kamera Ditolak'
                  : 'Kamera Tidak Tersedia',
              style: AppTextStyles.h2,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              isPermissionDenied
                  ? 'KASIRKU membutuhkan izin kamera untuk memindai barcode produk. Aktifkan izin kamera di pengaturan perangkat atau gunakan input manual.'
                  : 'Kamera gagal dibuka pada perangkat ini. Anda tetap dapat memasukkan kode barcode secara manual.',
              style: AppTextStyles.bodyMd.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            NeubrutalButton(
              label: 'Coba Lagi',
              leadingIcon: Icons.refresh_rounded,
              variant: NeubrutalButtonVariant.primary,
              isFullWidth: true,
              onPressed: () => _scannerController.start(),
            ),
            const SizedBox(height: AppSpacing.sm),
            NeubrutalButton(
              label: 'Ketik Manual',
              leadingIcon: Icons.keyboard_alt_outlined,
              variant: NeubrutalButtonVariant.secondary,
              isFullWidth: true,
              onPressed: _openManualEntryDialog,
            ),
          ],
        ),
      ),
    );
  }
}

class _ReticleCorners extends StatelessWidget {
  const _ReticleCorners();

  @override
  Widget build(BuildContext context) {
    const stroke = BorderSide(color: AppColors.primary, width: 4);
    const size = 28.0;
    const radius = Radius.circular(12);

    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          child: Container(
            width: size,
            height: size,
            decoration: const BoxDecoration(
              border: Border(top: stroke, left: stroke),
              borderRadius: BorderRadius.only(topLeft: radius),
            ),
          ),
        ),
        Positioned(
          top: 0,
          right: 0,
          child: Container(
            width: size,
            height: size,
            decoration: const BoxDecoration(
              border: Border(top: stroke, right: stroke),
              borderRadius: BorderRadius.only(topRight: radius),
            ),
          ),
        ),
        Positioned(
          bottom: 0,
          left: 0,
          child: Container(
            width: size,
            height: size,
            decoration: const BoxDecoration(
              border: Border(bottom: stroke, left: stroke),
              borderRadius: BorderRadius.only(bottomLeft: radius),
            ),
          ),
        ),
        Positioned(
          bottom: 0,
          right: 0,
          child: Container(
            width: size,
            height: size,
            decoration: const BoxDecoration(
              border: Border(bottom: stroke, right: stroke),
              borderRadius: BorderRadius.only(bottomRight: radius),
            ),
          ),
        ),
      ],
    );
  }
}
