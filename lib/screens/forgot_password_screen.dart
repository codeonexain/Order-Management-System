import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import '../services/auth_service.dart';
import '../utils/custom_snackbar.dart';
import 'sign_in_screen.dart';
import 'splash_screen.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({Key? key}) : super(key: key);

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final TextEditingController _emailController = TextEditingController();
  final AuthService _authService = Get.find<AuthService>();
  bool _isLoading = false;
  final RxBool emailError = false.obs;
  final RxString emailErrorMessage = ''.obs;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _resetPassword() async {
    
    emailError.value = false;
    emailErrorMessage.value = '';
    
    
    if (_emailController.text.trim().isEmpty) {
      emailError.value = true;
      emailErrorMessage.value = 'Email is required';
      return;
    }
    
    
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(_emailController.text.trim())) {
      emailError.value = true;
      emailErrorMessage.value = 'Please enter a valid email address';
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
     
      final response = await _authService.forgotPassword(_emailController.text.trim());
      
      
      if (response['success'] == true) {
        final resetUrl = response['reset_url'] ?? '';
        
        
        if (resetUrl.isNotEmpty) {
          
          // Open the reset URL in a web view
          Get.to(() => ResetPasswordWebView(resetUrl: resetUrl));
        } else {
          
          customSnackBar('Success', 'Password reset link has been sent to your email');
        }
      } else {
        
        customSnackBar('Error', response['message'] ?? 'Failed to send reset email. Please try again.');
      }
    } catch (e) {
      
      customSnackBar('Error', 'Invalid email address');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ));

    final width = MediaQuery.of(context).size.width;
    final blockW = width / 100;
    final blockH = MediaQuery.of(context).size.height / 100;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            Align(
              alignment: Alignment.topLeft,
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.black, size: 28),
                onPressed: () {
                  Get.to(() => SignInScreen());
                },
              ),
            ),
            Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Builder(
                  builder: (context) {
                    return Padding(
                      padding: EdgeInsets.symmetric(horizontal: blockW * 6),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 110,
                            height: 110,
                            decoration: const BoxDecoration(
                              color: Color(0xFFE6F0FF),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Icon(
                                Icons.lock_outline,
                                color: Color(0xFF007AFF),
                                size: 56,
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),
                          Text(
                            'Forgot Password',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w700,
                              fontSize: 28,
                              color: const Color(0xFF183046),
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          Obx(() => Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(blockW * 2),
                                  border: Border.all(
                                    color: emailError.value ? Colors.red : const Color(0xFFE5E5EA),
                                    width: emailError.value ? 1.5 : 1,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.grey.withOpacity(0.08),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: TextField(
                                  controller: _emailController,
                                  autofillHints: null, 
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.w400,
                                    fontSize: blockW * 3.5,
                                    color: Colors.black,
                                  ),
                                  decoration: InputDecoration(
                                    hintText: 'Email',
                                    hintStyle: GoogleFonts.inter(
                                      fontWeight: FontWeight.w400,
                                      fontSize: blockW * 3.5,
                                      color: const Color(0xFFBDBDBD),
                                    ),
                                    border: InputBorder.none,
                                    contentPadding: EdgeInsets.symmetric(horizontal: blockW * 4, vertical: blockH * 1.5),
                                  ),
                                  keyboardType: TextInputType.emailAddress,
                                ),
                              ),
                              if (emailError.value)
                                Padding(
                                  padding: EdgeInsets.only(left: blockW * 4, top: 2, bottom: 2),
                                  child: Obx(() => Text(
                                    emailErrorMessage.value.isEmpty ? 'Email is required' : emailErrorMessage.value,
                                    style: TextStyle(color: Colors.red, fontSize: blockW * 3.2),
                                  )),
                                ),
                            ],
                          )),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _resetPassword,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF007AFF),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                elevation: 0,
                              ),
                              child: _isLoading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                      ),
                                    )
                                  : Text(
                                      'Reset Password',
                                      style: GoogleFonts.inter(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 17,
                                        color: Colors.white,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          GestureDetector(
                            onTap: () {
                              Get.offAll(() => SignInScreen());
                            },
                            child: Text(
                              "Can't reset your password?",
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w400,
                                fontSize: 15,
                                color: const Color(0xFF007AFF),
                                decoration: TextDecoration.none,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
} 

class ResetPasswordWebView extends StatefulWidget {
  final String resetUrl;

  const ResetPasswordWebView({required this.resetUrl});

  @override
  State<ResetPasswordWebView> createState() => _ResetPasswordWebViewState();
}

class _ResetPasswordWebViewState extends State<ResetPasswordWebView> {
  InAppWebViewController? webViewController;
  bool isLoading = true;
  String? errorMessage;
  bool _navigatedAway = false;

  bool _shouldNavigateToSplash(String url) {
    final u = url.toLowerCase();
    return u.contains('success') ||
        u.contains('completed') ||
        u.contains('done') ||
        u.contains('login') ||
        u.contains('signin');
  }

  void _navigateToSplashNow(InAppWebViewController controller) {
    if (_navigatedAway) return;
    _navigatedAway = true;
    controller.stopLoading();
    Get.offAll(() => SplashScreen());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reset Password'),
        backgroundColor: const Color(0xFF007AFF),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () {
              Get.offAll(() => SignInScreen());
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          InAppWebView(
            initialUrlRequest: URLRequest(url: WebUri(widget.resetUrl)),
            onWebViewCreated: (InAppWebViewController controller) {
              webViewController = controller;
            },
            shouldOverrideUrlLoading: (controller, action) async {
              final nextUrl = action.request.url?.toString() ?? '';
              if (_shouldNavigateToSplash(nextUrl)) {
                _navigateToSplashNow(controller);
                return NavigationActionPolicy.CANCEL;
              }
              return NavigationActionPolicy.ALLOW;
            },
            onLoadStart: (controller, url) {
              setState(() {
                isLoading = true;
                errorMessage = null;
              });
              final currentUrl = url?.toString() ?? '';
              if (_shouldNavigateToSplash(currentUrl)) {
                _navigateToSplashNow(controller);
              }
            },
            onLoadStop: (controller, url) {
              setState(() {
                isLoading = false;
              });
              final currentUrl = url?.toString() ?? '';
              if (_shouldNavigateToSplash(currentUrl)) {
                _navigateToSplashNow(controller);
              }
            },
            onLoadError: (controller, url, code, message) {
              setState(() {
                isLoading = false;
                errorMessage = 'Failed to load page: $message';
              });
            },
            onLoadHttpError: (controller, url, statusCode, description) {
              setState(() {
                isLoading = false;
                errorMessage = 'HTTP Error $statusCode: $description';
              });
            },
            onUpdateVisitedHistory: (controller, url, isReload) {
              // Monitor URL changes to detect completion
              final currentUrl = url?.toString() ?? '';
              if (_shouldNavigateToSplash(currentUrl)) {
                _navigateToSplashNow(controller);
              }
            },
          ),
          if (isLoading)
            const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF007AFF)),
              ),
            ),
          if (errorMessage != null)
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: Colors.red,
                    size: 64,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    errorMessage!,
                    style: const TextStyle(
                      color: Colors.red,
                      fontSize: 16,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        errorMessage = null;
                      });
                      webViewController?.reload();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF007AFF),
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
} 