import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_svg/flutter_svg.dart';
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
    double barHeight = 64;

    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.18),
              spreadRadius: 2,
              blurRadius: 20,
              offset: const Offset(0, -6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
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
                        Expanded(
                          child: NavigationButton(
                            onPressed:
                                onHomeTap ??
                                () => Get.offAllNamed('/dashboard'),
                            icon: "assets/Home.svg",
                            text: 'Home',
                            tab: 0,
                            currentTab: selectedIndex,
                          ),
                        ),
                        Expanded(
                          child: NavigationButton(
                            onPressed:
                                onOrderListTap ??
                                () => Get.offAllNamed('/order-list'),
                            icon: "assets/Order List.svg",
                            text: 'Order List',
                            tab: 1,
                            currentTab: selectedIndex,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Transform.translate(
                      // Move the right-side icons slightly towards the Menu side (away from the notch)
                      offset: const Offset(15, 0),
                      child: Padding(
                        padding: const EdgeInsets.only(right: 2),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Expanded(
                              child: NavigationButton(
                                onPressed:
                                    onReportsTap ??
                                    () => Get.offAllNamed('/reports'),
                                icon: "assets/Reports.svg",
                                text: 'Reports',
                                tab: 2,
                                currentTab: selectedIndex,
                              ),
                            ),
                            Expanded(
                              child: NavigationButton(
                                onPressed:
                                    onMenuTap ?? () => Get.offAllNamed('/menu'),
                                icon: "assets/Menu.svg",
                                text: 'Menu',
                                tab: 3,
                                currentTab: selectedIndex,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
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

    final bool isSelected = currentTab == tab;

    Color textColor = isSelected
        ? const Color(0xFF007AFF)
        : (isDisabled ? const Color(0xFFB0B0B0) : const Color(0xFF222222));

    Color iconColor = isSelected
        ? Colors.white
        : (isDisabled ? const Color(0xFFB0B0B0) : const Color(0xFF222222));

    return MaterialButton(
      minWidth: mediaQuery.size.width * 0.12,
      onPressed: onPressed,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: iconSize + 17,
              height: iconSize + 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected
                    ? const Color(0xFF007AFF)
                    : Colors.transparent,
              ),
              child: Center(
                child: SvgPicture.asset(
                  icon,
                  color: iconColor,
                  height: iconSize,
                  fit: BoxFit.fitHeight,
                ),
              ),
            ),
            SizedBox(height: mediaQuery.size.height * 0.005),
            Text(
              text,
              style: TextStyle(
                color: textColor,
                fontSize: fontSize,
                fontFamily: 'SF Pro Display',
                fontWeight: currentTab == tab
                    ? FontWeight.w700
                    : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LayoutFAB extends StatelessWidget {
  final String? from;
  final bool useOffAll;
  final bool useNavigatorRemoveUntil;
  final double horizontalOffset;

  const LayoutFAB({
    super.key,
    this.from,
    this.useOffAll = false,
    this.useNavigatorRemoveUntil = false,
    this.horizontalOffset = 6.0,
  });

  @override
  Widget build(BuildContext context) {
    void _openCreateOrder() {
      if (useNavigatorRemoveUntil) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => CreateOrderScreen(from: from)),
          (route) => false,
        );
      } else if (useOffAll) {
        Get.offAll(() => CreateOrderScreen(from: from));
      } else {
        Get.to(() => CreateOrderScreen(from: from));
      }
    }

    return Transform.translate(
      offset: Offset(horizontalOffset, 0),
      child: FloatingActionButton(
        heroTag: null,
        foregroundColor: Colors.transparent,
        backgroundColor: const Color(0xFF0A253B),
        onPressed: _openCreateOrder,
        shape: const CircleBorder(),
        child: SvgPicture.asset(
          'assets/Create Order.svg',
          width: 28,
          height: 28,
          color: Colors.white,
        ),
      ),
    );
  }
}

class OffsetCenterDockedFabLocation extends FloatingActionButtonLocation {
  final double offsetX;

  const OffsetCenterDockedFabLocation(this.offsetX);

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry geometry) {
    final base = FloatingActionButtonLocation.centerDocked.getOffset(geometry);
    return base.translate(offsetX, 5.0);
  }
}
