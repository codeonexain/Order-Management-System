import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'dashboard_screen.dart';
import 'menu.dart';
import 'create_order.dart' as create_order;
import 'order_list_screen.dart';
import 'cod_statement_screen.dart';
import 'ageing_report_screen.dart';
import 'load_sheet_screen.dart';
import 'courier_companies_screen.dart' as courier_companies;
import 'rules_screen.dart' as rules;
import 'notification_screen.dart' as notification;
import 'help_videos_screen.dart' as help_videos;
import 'create_loadsheet_screen.dart' as create_loadsheet;
import 'add_courier_company_screen.dart' as add_courier_company;
import 'add_notification_screen.dart' as add_notification;
import 'profile_screen.dart' as profile;
import '../utils/Layout/app_bottom_bar.dart';

class ReportsScreen extends StatelessWidget {
  final String? from;
  const ReportsScreen({Key? key, this.from}) : super(key: key);

  @override
  Widget build(BuildContext context) {
     SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: [SystemUiOverlay.top, SystemUiOverlay.bottom]);


    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.white,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        extendBody: true,
        appBar: AppBar(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          surfaceTintColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.black, size: 22),
            onPressed: () {
              print('Back button pressed, from: $from');
              if (from == 'menu') {
                Get.offAll(() => MenuScreen());
              } else if (from == 'dashboard') {
                Get.offAll(() => DashboardScreen());
              } else if (from == 'order_list') {
                Get.offAll(() => OrderListScreen());
              } else if (from == 'create_order') {
                Get.offAll(() => create_order.CreateOrderScreen());
              } else if (from == 'courier_companies') {
                Get.offAll(() => courier_companies.CourierCompaniesScreen());
              } else if (from == 'loadsheet') {
                Get.offAll(() => LoadSheetScreen());
              } else if (from == 'rules') {
                Get.offAll(() => rules.RulesScreen());
              } else if (from == 'notifications') {
                Get.offAll(() => notification.NotificationScreen());
              } else if (from == 'help_videos') {
                Get.offAll(() => help_videos.HelpVideosScreen());
              } else if (from == 'create_loadsheet') {
                Get.offAll(() => create_loadsheet.CreateLoadsheetScreen());
              } else if (from == 'add_courier_company') {
                Get.offAll(() => add_courier_company.AddCourierCompanyScreen());
              } else if (from == 'add_notification') {
                Get.offAll(() => add_notification.AddNotificationScreen());
              } else if (from == 'profile') {
                Get.offAll(() => profile.ProfileScreen());
              } else {
                
                Navigator.of(context).maybePop();
              }
            },
          ),
          title: Padding(
            padding: const EdgeInsets.only(left: 8),
            child: const Text(
              'Reports',
              style: TextStyle(
                fontFamily: 'SF Pro Display',
                fontWeight: FontWeight.w600,
                fontSize: 20,
                color: Colors.black,
              ),
            ),
          ),
          centerTitle: false,
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Container(
              height: 1,
              color: Colors.grey[300],
            ),
          ),
        ),
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: AnimationLimiter(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 20,
                crossAxisSpacing: 20,
                childAspectRatio: 1.1,
              ),
              itemCount: 4,
              itemBuilder: (context, index) {
                final cards = [
                  _ReportCard(
                    svgAsset: 'assets/COD Statment.svg',
                    label: 'COD Statements',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => CODStatementScreen()),
                      );
                    },
                  ),
                  _ReportCard(
                    svgAsset: 'assets/Ageing Report.svg',
                    label: 'Ageing Report',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AgeingReportScreen()),
                      );
                    },
                  ),
                  _ReportCard(
                    svgAsset: 'assets/Courier Insights Report.svg',
                    label: 'Courier Insights Report',
                    onTap: () {
                      Get.toNamed('/courier-insights');
                    },
                  ),
                  _ReportCard(
                    svgAsset: 'assets/Courier Performance.svg',
                    label: 'Courier Performance',
                    onTap: () {
                      Get.toNamed('/courier-performance');
                    },
                  ),
                ];
                
                return AnimationConfiguration.staggeredList(
                  position: index,
                  duration: const Duration(milliseconds: 500),
                  child: ScaleAnimation(
                    scale: 0.8,
                    child: FadeInAnimation(
                      child: SlideAnimation(
                        verticalOffset: 50.0,
                        child: cards[index],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        bottomNavigationBar: AppBottomBar(
          selectedIndex: 2,
          onHomeTap: () => Get.offAll(() => DashboardScreen()),
                            onOrderListTap: () => Get.to(() => OrderListScreen(from: 'reports')),
          onReportsTap: () {}, 
          onMenuTap: () => Get.offAll(() => MenuScreen()),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        floatingActionButton: Transform.translate(
          offset: const Offset(8.0, 0),
          child: FloatingActionButton(
            onPressed: () {
              Get.to(() => const create_order.CreateOrderScreen());
            },
            backgroundColor: const Color(0xFF0A253B),
            elevation: 4,
            shape: const CircleBorder(),
            child: SvgPicture.asset(
              'assets/Create Order.svg',
              width: 28,
              height: 28,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  final IconData? icon;
  final String? svgAsset;
  final String label;
  final VoidCallback onTap;
  const _ReportCard({this.icon, this.svgAsset, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF5F5F7),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: 60,
              child: Center(
                child: svgAsset != null
                    ? SvgPicture.asset(
                        svgAsset!,
                width: 48,
                height: 48,
                fit: BoxFit.contain,
              )
                    : Icon(icon, color: Color(0xFF007AFF), size: 32),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
              label,
              textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                fontWeight: FontWeight.w500,
                  fontSize: 14,
                color: Colors.black,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CustomBottomNavBar extends StatelessWidget {
  final int selectedIndex;
  final VoidCallback? onMenuTap;
  final VoidCallback? onHomeTap;
  final VoidCallback? onReportsTap;
  final VoidCallback? onOrderListTap;
  final VoidCallback? onPencilTap;
  const CustomBottomNavBar({Key? key, required this.selectedIndex, this.onMenuTap, this.onHomeTap, this.onReportsTap, this.onOrderListTap, this.onPencilTap}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Stack(
        children: [
          
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 1,
              color: const Color(0xFFB0B0B0),
              
              child: DecoratedBox(
                decoration: BoxDecoration(
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x22000000), 
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ),
          
          BottomAppBar(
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
                    icon:Icons.shopping_bag_rounded,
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
                    icon:Icons.menu_rounded,
                    label: 'Menu',
                    selected: selectedIndex == 4,
                    onTap: onMenuTap ?? () {},
                    selectedColor: const Color(0xFF007AFF),
                  ),
                ],
              ),
            ),
          ),
        ],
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
              style: GoogleFonts.poppins(
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                fontSize: 11,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
} 