import 'package:flutter/material.dart';
import 'dart:async';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({Key? key}) : super(key: key);

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  Timer? _timer;
  final List<String> images = [
    'assets/1.png',
    'assets/2.png',
    'assets/3.png',
  ];
  int currentIndex = 0;
  final PageController _pageController = PageController();


  void _startTimer() {
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 5), () {
      if (!mounted) return;
      if (currentIndex < images.length - 1) {
        _pageController.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.ease);
      } else {
        _finish();
      }
    });
  }

  void _next() {
    if (currentIndex < images.length - 1) {
      _pageController.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.ease);
    } else {
      _finish();
    }
    _startTimer();
  }

  void _skip() {
    _timer?.cancel();
    _finish();
  }

  void _finish() async {
    _timer?.cancel();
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
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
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
                _startTimer();
              },
              itemBuilder: (context, index) {
                // Move the first image a bit down
                double topPadding = index == 0 ? 40.0 : 0.0;
                final screenWidth = MediaQuery.of(context).size.width;
                // Responsive scale: base scale is 1.0, increase slightly for larger screens
                double scale = 1.0;
                if (index == 1 || index == 2) {
                  // Example: scale up to 1.15 for very wide screens, 1.05 for ~400px
                  scale = 1.0 + ((screenWidth - 360) / 1200).clamp(0.0, 0.15);
                }
                Widget imageWidget = Image.asset(
                  images[index],
                  fit: BoxFit.contain,
                  alignment: index == 1
                      ? const Alignment(0, -0.3)
                      : index == 2
                          ? const Alignment(0.55, -1.0)
                          : const Alignment(0, -0.5),
                );
                if (index == 1 || index == 2) {
                  imageWidget = Transform.scale(
                    scale: scale,
                    child: imageWidget,
                  );
                }
                return Padding(
                  padding: EdgeInsets.only(top: topPadding),
                  child: imageWidget,
                );
              },
            ),
          ),
          Positioned(
            top: 40,
            right: 20,
            child: currentIndex == images.length - 1
                ? TextButton(
                    onPressed: _finish,
                    child: const Text('Done', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                  )
                : TextButton(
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
