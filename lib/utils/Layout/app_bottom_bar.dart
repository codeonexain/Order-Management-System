import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../screens/dashboard_screen.dart';
import '../../screens/order_list_screen.dart';
import '../../screens/report.dart';
import '../../screens/menu.dart';
import '../../screens/create_order.dart';

class AppBottomBar extends StatelessWidget {
  final int selectedIndex;
  final VoidCallback? onHomeTap;
  final VoidCallback? onOrderListTap;
  final VoidCallback? onReportsTap;
  final VoidCallback? onMenuTap;
  final VoidCallback? onFabTap;

  const AppBottomBar({
    Key? key,
    required this.selectedIndex,
    this.onHomeTap,
    this.onOrderListTap,
    this.onReportsTap,
    this.onMenuTap,
    this.onFabTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    double screenHeight = mediaQuery.size.height;
    double barHeight = screenHeight * 0.5;

    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: const Color.fromARGB(255, 205, 203, 203).withOpacity(0.2),
            spreadRadius: 5,
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: BottomAppBar(
        color: Colors.white,
        elevation: 18.0,
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        child: SizedBox(
          height: barHeight, 
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    NavigationButton(
                      onPressed: onHomeTap ?? () => Get.offAllNamed('/dashboard'),
                      icon: "assets/Home.svg",
                      text: 'Home',
                      tab: 0,
                      currentTab: selectedIndex,
                    ),
                    NavigationButton(
                      onPressed: onOrderListTap ?? () => Get.offAllNamed('/order-list'),
                      icon: "assets/Order List.svg",
                      text: 'Order List',
                      tab: 1,
                      currentTab: selectedIndex,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    NavigationButton(
                      onPressed: onReportsTap ?? () => Get.offAllNamed('/reports'),
                      icon: "assets/Reports.svg",
                      text: 'Reports',
                      tab: 2,
                      currentTab: selectedIndex,
                    ),
                    NavigationButton(
                      onPressed: onMenuTap ?? () => Get.offAllNamed('/menu'),
                      icon: "assets/Menu.svg",
                      text: 'Menu',
                      tab: 3,
                      currentTab: selectedIndex,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class NavigationButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String icon, text;
  final int tab, currentTab;
  final bool isDisabled;

  const NavigationButton({
    super.key,
    required this.onPressed,
    required this.icon,
    required this.text,
    required this.tab,
    required this.currentTab,
    this.isDisabled = false,
  });

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    double iconSize = mediaQuery.size.width * 0.06;
    double fontSize = mediaQuery.size.width * 0.032;

    Color color = currentTab == tab
        ? const Color(0xFF007AFF)
        : (isDisabled
            ? const Color(0xFFB0B0B0)
            : const Color(0xFF222222));

    return MaterialButton(
      minWidth: mediaQuery.size.width * 0.12,
      onPressed: onPressed,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SvgPicture.asset(
            icon,
            color: color,
            height: iconSize,
            fit: BoxFit.fitHeight,
          ),
          SizedBox(height: mediaQuery.size.height * 0.005),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: fontSize,
              fontFamily: 'SF Pro Display',
              fontWeight: currentTab == tab ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class LayoutFAB extends StatelessWidget {
  const LayoutFAB({super.key});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      heroTag: null,
      foregroundColor: Colors.transparent,
      backgroundColor: const Color(0xFF0A253B),
      onPressed: () {
        Get.to(() => const CreateOrderScreen());
      },
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(30),
      ),
      child: SvgPicture.asset(
        'assets/Create Order.svg',
        width: 28,
        height: 28,
        color: Colors.white,
      ),
    );
  }
}
