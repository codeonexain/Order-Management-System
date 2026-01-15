import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'dashboard_screen.dart';
import '../services/auth_service.dart';
import 'sign_in_screen.dart';
import 'report.dart' as report;
import 'order_list_screen.dart';
import 'load_sheet_screen.dart';
import 'profile_screen.dart';
import 'package:dio/dio.dart';
import 'rules_screen.dart';
import 'general_settings_screen.dart';
import 'picklist_screen.dart';
import '../utils/Layout/app_bottom_bar.dart';
import '../controllers/sign_in_controller.dart';
import '../controllers/dashboard_controller.dart';
import '../controllers/courier_performance_controller.dart';
import '../controllers/help_video_controller.dart';
import '../config/api_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({Key? key}) : super(key: key);

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  bool _isDialogOpen = false;
  Map<String, dynamic>? profileData;
  bool isLoading = false; 
  String? error;
  final AuthService _authService = Get.find<AuthService>();

  
  static Map<String, dynamic>? _cachedProfileData;
  static String? _cachedUserId;

  @override
  void initState() {
    super.initState();
    _loadUserDataAndFetchProfile();
  }

  Future<void> _loadUserDataAndFetchProfile() async {
    
    if (_authService.currentUser.value == null) {
      await _authService.loadUserData();
    }
    final userId = _authService.currentUser.value?.userId;
    if (_cachedProfileData != null && _cachedUserId == userId) {
      setState(() {
        profileData = _cachedProfileData;
        isLoading = false;
        error = null;
      });
      return;
    }
    
    _fetchProfileInBackground();
  }

  Future<void> _fetchProfileInBackground() async {
    try {
      
      final userData = _authService.getCurrentUserData();
      if (userData == null) {
        setState(() {
          error = 'User not logged in.';
        });
        return;
      }

      final dio = Dio();
      final response = await dio.post(
        ApiConfig.getEndpointUrl(ApiConfig.profileEndpoint),
        data: userData,
      );
      if (response.data['status'] == 1 && response.data['payload'] is List && response.data['payload'].isNotEmpty) {
        setState(() {
          profileData = response.data['payload'][0];
          error = null;
        });
        
        _cachedProfileData = profileData;
        _cachedUserId = _authService.currentUser.value?.userId;
      } else {
        setState(() {
          error = 'No profile data found.';
        });
      }
    } catch (e) {
      setState(() {
        error = 'Failed to load profile.';
      });
    }
  }

  Future<void> fetchProfile() async {
    
    _fetchProfileInBackground();
  }

  Future<void> showSuccessDialog(BuildContext context, {String title = 'Success!', String message = 'Action completed successfully.'}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          width: double.infinity,
          padding: EdgeInsets.only(
            left: 0,
            right: 0,
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: Color(0xFFF5F5F7),
                    shape: BoxShape.circle,
                  ),
                  padding: EdgeInsets.all(32),
                  child: Icon(Icons.check_circle_rounded, color: Color(0xFF007AFF), size: 64),
                ),
                SizedBox(height: 24),
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700,
                    fontSize: 22,
                    color: Colors.black,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  message,
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w400,
                    fontSize: 15,
                    color: Color(0xFF8E8E93),
                  ),
                ),
                SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xFF007AFF),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(
                      'OK',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w500,
                        fontSize: 15,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: [SystemUiOverlay.top, SystemUiOverlay.bottom]);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarIconBrightness: Brightness.dark,
            systemNavigationBarDividerColor: Colors.transparent,
          ),
          child: Scaffold(
            backgroundColor: Colors.white,
            extendBody: true,
            body: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Profile header area (white background)
                  Container(
                    width: double.infinity,
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 54,
                              height: 54,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE5E5E5),
                                shape: BoxShape.circle,
                              ),
                              child: ClipOval(
                                child: Image.asset(
                                  'assets/Profile Icon.png',
                                  width: 54,
                                  height: 54,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    profileData?['first_name'] != null && profileData?['last_name'] != null
                                        ? '${profileData?['first_name']} ${profileData?['last_name']}'
                                        : error != null
                                            ? 'User'
                                            : 'Loading...',
                                    style: GoogleFonts.inter(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 18,
                                      color: Colors.black,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    profileData?['email'] ?? (error != null ? 'user@example.com' : 'Loading...'),
                                    style: GoogleFonts.inter(
                                      fontWeight: FontWeight.w400,
                                      fontSize: 14,
                                      color: const Color(0xFF8E8E93),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  SizedBox(
                                    height: 28,
                                    child: OutlinedButton(
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => const ProfileScreen(),
                                          ),
                                        );
                                      },
                                      style: OutlinedButton.styleFrom(
                                        side: const BorderSide(color: Colors.black, width: 1),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        padding: const EdgeInsets.symmetric(horizontal: 16),
                                        minimumSize: const Size(0, 28),
                                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                        backgroundColor: Colors.transparent,
                                        elevation: 0,
                                      ),
                                      child: Text(
                                        'Profile',
                                        style: GoogleFonts.inter(
                                          fontWeight: FontWeight.w500,
                                          fontSize: 13,
                                          color: Colors.black,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Grey rounded container for menu
                  Expanded(
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Color(0xFFF5F5F7),
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(24),
                          topRight: Radius.circular(24),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 24),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(
                              'Menu',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w700,
                                fontSize: 22,
                                color: Colors.black,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Expanded(
                            child: AnimationLimiter(
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: Column(
                                  children: AnimationConfiguration.toStaggeredList(
                                    duration: const Duration(milliseconds: 600),
                                    childAnimationBuilder: (widget) => SlideAnimation(
                                      horizontalOffset: 50.0,
                                      child: FadeInAnimation(child: widget),
                                    ),
                                    children: [
                                      _MenuItem(
                                        svgAsset: 'assets/PickList.svg',
                                        label: 'Picklist',
                                        onTap: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute(builder: (_) => const PicklistScreen()),
                                          );
                                        },
                                      ),
                                      _MenuItem(
                                        svgAsset: 'assets/Courier Companies.svg',
                                        label: 'Courier Companies',
                                        onTap: () {
                                          Get.toNamed('/courier-companies');
                                        },
                                      ),
                                      _MenuItem(
                                        svgAsset: 'assets/Loadsheet.svg',
                                        label: 'Load Sheet',
                                        onTap: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute(builder: (_) => const LoadSheetScreen()),
                                          );
                                        },
                                      ),
                                      _MenuItem(
                                        svgAsset: 'assets/Notifications.svg',
                                        label: 'Notifications',
                                        onTap: () {
                                          Get.toNamed('/notifications');
                                        },
                                      ),
                                      _MenuItem(
                                        svgAsset: 'assets/Rules.svg',
                                        label: 'Rules',
                                        onTap: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute(builder: (_) => const RulesScreen()),
                                          );
                                        },
                                      ),
                                      _MenuItem(
                                        svgAsset: 'assets/General Setting.svg',
                                        label: 'General Settings',
                                        onTap: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute(builder: (_) => const GeneralSettingsScreen()),
                                          );
                                        },
                                      ),
                                      _MenuItem(
                                        svgAsset: 'assets/Help Videos.svg',
                                        label: 'Help Videos',
                                        onTap: () {
                                          Get.toNamed('/help-videos');
                                        },
                                      ),
                                      _MenuItem(
                                        svgAsset: 'assets/Sign Out.svg',
                                        label: 'Sign Out',
                                        onTap: () => showLogoutBottomSheet(Get.context!),
                                        iconColor: const Color(0xFF007AFF),
                                      ),
                                      const SizedBox(height: 120),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            bottomNavigationBar: AppBottomBar(
              selectedIndex: 3,
              onHomeTap: () => Get.offAll(() => DashboardScreen()),
              onOrderListTap: () => Get.to(() => OrderListScreen(from: 'menu')),
              onReportsTap: () => Get.to(() => report.ReportsScreen(from: 'menu')),
              onMenuTap: () {},
            ),
            floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
            floatingActionButton: const LayoutFAB(
              from: 'menu',
              useOffAll: true,
            ),
          ),
        );
        bottomNavigationBar: AppBottomBar(
          selectedIndex: 3,
          onHomeTap: () => Get.offAll(() => DashboardScreen()),
          onOrderListTap: () => Get.to(() => OrderListScreen(from: 'menu')),
          onReportsTap: () => Get.to(() => report.ReportsScreen(from: 'menu')),
          onMenuTap: () {},
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        floatingActionButton: const LayoutFAB(
          from: 'menu',
          useOffAll: true,
        ),
      ),
    );
  }
}


Future<void> _clearAllAppCaches() async {
  
  _MenuScreenState._cachedProfileData = null;
  _MenuScreenState._cachedUserId = null;
  
  
  DashboardController.clearStaticCache();
  

  
  
  if (Get.isRegistered<DashboardController>()) {
    try {
      final dashboardController = Get.find<DashboardController>();
      dashboardController.clearCache();
    } catch (e) {
      
    }
  }
  
  
  try {
    final prefs = await SharedPreferences.getInstance();
    
    await prefs.remove('cached_dashboard_data');
    await prefs.remove('cached_filter_data');
    await prefs.remove('cached_order_data');
    await prefs.remove('cached_report_data');
    await prefs.remove('cached_ageing_report_data');
    await prefs.remove('cached_courier_insights_data');
    await prefs.remove('cached_cod_statement_data');
    await prefs.remove('cached_load_sheet_data');
    await prefs.remove('cached_platforms');
    await prefs.remove('cached_couriers');
    await prefs.remove('cached_cities');
    await prefs.remove('cached_statuses');
    await prefs.remove('cached_order_list_data');
    await prefs.remove('cached_order_list_params');
    await prefs.remove('cached_start_limit');
    await prefs.remove('cached_end_limit');
    await prefs.remove('cached_has_more');
    await prefs.remove('cached_profile_data');
    await prefs.remove('cached_user_id');
    await prefs.remove('dashboard_last_params');
    await prefs.remove('dashboard_cached_data');
    await prefs.remove('filter_cached_platforms');
    await prefs.remove('filter_cached_couriers');
    await prefs.remove('filter_cached_cities');
    await prefs.remove('filter_cached_statuses');
    await prefs.remove('ageing_report_last_params');
    await prefs.remove('ageing_report_cached_orders');
    await prefs.remove('courier_insights_last_params');
    await prefs.remove('courier_insights_cached_reports');
    await prefs.remove('cod_statement_last_params');
    await prefs.remove('cod_statement_cached_statements');
    await prefs.remove('load_sheet_last_params');
    await prefs.remove('load_sheet_cached_load_sheets');
    
    
  } catch (e) {
    
    print('SharedPreferences clearing error: $e');
  }
}

Future<void> showLogoutBottomSheet(BuildContext context) async {
  final state = context.findAncestorStateOfType<_MenuScreenState>();
  state?.setState(() => state._isDialogOpen = true);
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.only(
          left: 0,
          right: 0,
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: Color(0xFFF5F5F7),
                  shape: BoxShape.circle,
                ),
                padding: EdgeInsets.all(32),
                child: Icon(Icons.logout_rounded, color: Color(0xFFFF8A80), size: 64),
              ),
              SizedBox(height: 24),
              Text(
                'Are you Sure?',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w700,
                  fontSize: 22,
                  color: Colors.black,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'You want to logout',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w400,
                  fontSize: 15,
                  color: Color(0xFF8E8E93),
                ),
              ),
              SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFFF2F2F7),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text(
                        'No',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w500,
                          fontSize: 15,
                          color: Colors.black,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFF007AFF),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text(
                        'Yes',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w500,
                          fontSize: 15,
                          color: Colors.white,
                        ),
                      ),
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
  state?.setState(() => state._isDialogOpen = false);
  if (result == true) {
    await Get.find<AuthService>().logout();
    
    
    await _clearAllAppCaches();
    
    
    if (Get.isRegistered<DashboardController>()) {
      final dashboardController = Get.find<DashboardController>();
      dashboardController.clearCache(); 
      Get.delete<DashboardController>();
    }
    if (Get.isRegistered<CourierPerformanceController>()) Get.delete<CourierPerformanceController>();
    if (Get.isRegistered<HelpVideoController>()) Get.delete<HelpVideoController>();
    if (Get.isRegistered<SignInController>()) Get.delete<SignInController>();
    
    final signInController = Get.isRegistered<SignInController>() ? Get.find<SignInController>() : null;
    signInController?.emailController.clear();
    signInController?.passwordController.clear();
    state?.setState(() => state._isDialogOpen = true);
    await state?.showSuccessDialog(context, title: 'Logged out!', message: 'You have been logged out successfully.');
    state?.setState(() => state._isDialogOpen = false);
    if (!Get.isRegistered<SignInController>()) {
      Get.lazyPut<SignInController>(() => SignInController());
    }
    if (!Get.isRegistered<DashboardController>()) {
      Get.lazyPut<DashboardController>(() => DashboardController());
    }
    Get.offAll(() => SignInScreen());
  }
}

class _MenuItem extends StatelessWidget {
  final IconData? icon;
  final String? svgAsset;
  final String label;
  final VoidCallback onTap;
  final Color? iconColor;

  const _MenuItem({
    Key? key,
    this.icon,
    this.svgAsset,
    required this.label,
    required this.onTap,
    this.iconColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Container
            (
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (svgAsset != null)
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: SvgPicture.asset(
                      svgAsset!,
                      width: 22,
                      height: 22,
                      color: iconColor ?? const Color(0xFF007AFF),
                    ),
                  )
                else if (icon != null)
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: Icon(
                      icon!,
                      color: iconColor ?? const Color(0xFF007AFF),
                      size: 22,
                    ),
                  ),
                const SizedBox(width: 18),
                Expanded(
                  child: Text(
                    label,
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w500,
                      fontSize: 16,
                      color: Colors.black,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: Color(0xFF8E8E93), size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CustomBottomNavBar extends StatelessWidget {
  final int selectedIndex;
  final VoidCallback? onHomeTap;
  final VoidCallback? onReportsTap;
  final VoidCallback? onMenuTap;
  final VoidCallback? onOrderListTap;
  final VoidCallback? onPencilTap;
  const CustomBottomNavBar({Key? key, required this.selectedIndex, this.onHomeTap, this.onReportsTap, this.onMenuTap, this.onOrderListTap, this.onPencilTap}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        elevation: 0,
        color: Colors.white,
        child: SizedBox(
          height: 64,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavBarItem(
                icon:Icons.home_rounded,
                label: 'Home',
                selected: selectedIndex == 0,
                onTap: onHomeTap ?? () {},
              ),
              _NavBarItem(
                icon: Icons.shopping_bag_rounded,
                label: 'Order List',
                selected: selectedIndex == 1,
                onTap: onOrderListTap ?? () {},
              ),
              const SizedBox(width: 56), 
              _NavBarItem(
                icon: Icons.tune_rounded,
                label: 'Reports',
                selected: selectedIndex == 2,
                onTap: onReportsTap ?? () {},
              ),
              _NavBarItem(
                icon: Icons.menu_rounded,
                label: 'Menu',
                selected: selectedIndex == 4,
                onTap: onMenuTap ?? () {},
                selectedColor: const Color(0xFF007AFF),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? selectedColor;

  const _NavBarItem({
    Key? key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.selectedColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? (selectedColor ?? const Color(0xFF007AFF))
        : const Color(0xFF222222);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 2),
            Text(
              label,
              style: GoogleFonts.inter(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                fontSize: 12,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
} 