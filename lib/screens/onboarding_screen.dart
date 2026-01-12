import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({Key? key}) : super(key: key);

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final List<String> images = [
    'assets/1.png',
    'assets/2.png',
    'assets/3.png',
  ];
  int currentIndex = 0;
  final PageController _pageController = PageController();

  void _next() {
    if (currentIndex < images.length - 1) {
      _pageController.nextPage(duration: Duration(milliseconds: 300), curve: Curves.ease);
    } else {
      _finish();
    }
  }

  void _skip() {
    _finish();
  }

  void _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_complete', true);
    Get.offAllNamed('/sign-in');
  }

  String _getTitle(int index) {
    switch (index) {
      case 0:
        return 'Welcome to Orio';
      case 1:
        return 'How Does It Work?';
      case 2:
        return 'Multi-Platform Ready';
      default:
        return '';
    }
  }

  String _getDescription(int index) {
    switch (index) {
      case 0:
        return 'Easily manage your sales channels, products,and inventory with our order management system.';
      case 1:
        return 'Orio allows you to connect your sales channels to multiple shipping and Fulfillment options.';
      case 2:
        return 'Orio Plugs into any webstore.You can use it with your Magento,Shopify or Woocommerce store.';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: PageView.builder(
              controller: _pageController,
              itemCount: images.length,
              onPageChanged: (index) {
                setState(() {
                  currentIndex = index;
                });
              },
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.only(top: 0),
                  child: Image.asset(
                    images[index],
                    fit: BoxFit.contain,
                    alignment: index == 1
                      ? const Alignment(0, -0.3)
                      : index == 2
                        ? const Alignment(0.55, -1.0)
                        : const Alignment(0, -0.5),
                  ),
                );
              },
            ),
          ),
          Positioned(
            top: 40,
            right: 20,
            child: TextButton(
              onPressed: _skip,
              child: const Text('Skip', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            ),
          ),
          // Info card at the bottom
          Positioned(
            left: 0,
            right: 0,
            bottom: 32,
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 40, 24, 56),
              decoration: BoxDecoration(
                color: Color(0xFF1790FF),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _getTitle(currentIndex),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 24,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _getDescription(currentIndex),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(images.length, (index) => GestureDetector(
                      onTap: () {
                        _pageController.animateToPage(index, duration: Duration(milliseconds: 300), curve: Curves.ease);
                      },
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: currentIndex == index ? Colors.white : Colors.white.withOpacity(0.5),
                          shape: BoxShape.circle,
                        ),
                      ),
                    )),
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
