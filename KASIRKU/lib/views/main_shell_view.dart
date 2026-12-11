import 'package:get/get.dart';
import 'package:kasirku/controllers/main_nav_controller.dart';
import 'package:kasirku/theme/app_colors.dart';
import 'package:kasirku/views/auth/account_view.dart';
import 'package:kasirku/views/pos/pos_view.dart';
import 'package:kasirku/views/product/product_list_view.dart';
import 'package:kasirku/views/report/daily_report_view.dart';
import 'package:kasirku/views/widgets/kasirku_bottom_nav.dart';
import 'package:material_ui/material_ui.dart';

/// Persistent navigation shell holding the four primary KASIRKU tabs inside an
/// [IndexedStack] while keeping [KasirkuBottomNav] stationary in `bottomNavigationBar`.
///
/// Using `extendBody: false` mathematically reserves bottom space for the dock
/// so sticky bars, FABs, and list items inside tab views can never overlap it.
class MainShellView extends StatefulWidget {
  const MainShellView({super.key, this.initialTabIndex});

  final int? initialTabIndex;

  @override
  State<MainShellView> createState() => _MainShellViewState();
}

class _MainShellViewState extends State<MainShellView> {
  static const List<Widget> _pages = [
    PosView(),
    ProductListView(),
    DailyReportView(),
    AccountView(),
  ];

  MainNavController get _navController => Get.find<MainNavController>();

  @override
  void initState() {
    super.initState();
    final initial = widget.initialTabIndex;
    if (initial != null) {
      _navController.currentIndex.value = initial.clamp(
        MainNavController.tabPos,
        MainNavController.tabAccount,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: false,
      resizeToAvoidBottomInset: true,
      body: Obx(
        () => IndexedStack(
          index: _navController.currentIndex.value,
          children: _pages,
        ),
      ),
      bottomNavigationBar: ColoredBox(
        color: AppColors.background,
        child: Obx(
          () => KasirkuBottomNav(
            currentIndex: _navController.currentIndex.value,
            onTap: _navController.changeTab,
          ),
        ),
      ),
    );
  }
}
