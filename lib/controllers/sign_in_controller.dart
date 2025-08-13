import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:dio/dio.dart';
import '../services/auth_service.dart';
import '../network/api_service.dart';
import '../config/api_config.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/custom_snackbar.dart';
import '../controllers/dashboard_controller.dart';

class SignInController extends GetxController {
  var obscurePassword = true.obs;
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final authService = Get.find<AuthService>();
  final ApiService _apiService = ApiService();

  
  final emailError = false.obs;
  final passwordError = false.obs;
  
  
  final emailErrorMessage = ''.obs;
  final passwordErrorMessage = ''.obs;

  
  final rememberMe = false.obs;

  @override
  void onClose() {
    try {
      emailController.dispose();
    } catch (e) {
      
    }
    try {
      passwordController.dispose();
    } catch (e) {
      
    }
    super.onClose();
  }

  @override
  void onInit() {
    super.onInit();
    _loadRememberedCredentials();
  }

  
  void clearControllers() {
    try {
      emailController.clear();
      passwordController.clear();
    } catch (e) {
      
    }
  }

  Future<void> _loadRememberedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final savedEmail = prefs.getString('remember_email') ?? '';
    final savedPassword = prefs.getString('remember_password') ?? '';
    final savedRemember = prefs.getBool('remember_me') ?? false;
    if (savedRemember) {
      emailController.text = savedEmail;
      passwordController.text = savedPassword;
      rememberMe.value = true;
    }
  }

  Future<void> signIn() async {
    
    Get.focusScope?.unfocus();
    emailError.value = false;
    passwordError.value = false;
    emailErrorMessage.value = '';
    passwordErrorMessage.value = '';

    
    String email = '';
    String password = '';
    try {
      email = emailController.text.trim();
      password = passwordController.text;
    } catch (e) {
      
      return;
    }

    
    final emailValid = RegExp(r"^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}").hasMatch(email);
    bool hasError = false;
    
    
    if (email.isEmpty) {
      emailError.value = true;
      emailErrorMessage.value = 'Email is required';
      hasError = true;
    } else if (!emailValid) {
      emailError.value = true;
      emailErrorMessage.value = 'Invalid email';
      hasError = true;
    }
    
    
    if (password.isEmpty) {
      passwordError.value = true;
      passwordErrorMessage.value = 'Password is required';
      hasError = true;
    }
    
    if (hasError) {
      return; 
    }

    
    final prefs = await SharedPreferences.getInstance();
    if (rememberMe.value) {
      await prefs.setString('remember_email', email);
      await prefs.setString('remember_password', password);
      await prefs.setBool('remember_me', true);
    } else {
      await prefs.remove('remember_email');
      await prefs.remove('remember_password');
      await prefs.setBool('remember_me', false);
    }

    
    if (Get.isRegistered<DashboardController>()) {
      Get.delete<DashboardController>();
    }
    final success = await authService.login(email, password);
    if (success) {
      
      DashboardController.clearDashboardCache();
      
      
      Get.put(DashboardController());
      
      
      _preloadProfileData();
      
      Get.offAllNamed('/dashboard');
      Future.delayed(const Duration(milliseconds: 300), () {
        customSnackBar('Success', 'Login successful!');
      });
    } else {
      
      final errorMessage = authService.errorMessage.value.toLowerCase();
      
      // Handle specific error cases
      if (errorMessage.contains('wrong password') || errorMessage.contains('incorrect password')) {
        // Only password field gets error styling
        emailError.value = false;
        passwordError.value = true;
        emailErrorMessage.value = '';
        passwordErrorMessage.value = 'Invalid password';
      } else if (errorMessage.contains('wrong email') || errorMessage.contains('incorrect email') || errorMessage.contains('email not found')) {
        // Only email field gets error styling
        emailError.value = true;
        passwordError.value = false;
        emailErrorMessage.value = 'Invalid email';
        passwordErrorMessage.value = '';
      } else if (errorMessage.contains('incorrect') || errorMessage.contains('wrong') || errorMessage.contains('invalid') || errorMessage.contains('credentials')) {
        // Generic credential error - show on both fields
        emailError.value = true;
        passwordError.value = true;
        emailErrorMessage.value = 'Invalid email';
        passwordErrorMessage.value = 'Invalid password';
      } else {
        // Other errors - clear field errors
        emailError.value = false;
        passwordError.value = false;
        emailErrorMessage.value = '';
        passwordErrorMessage.value = '';
      }
      
      
      if (rememberMe.value) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('remember_email');
        await prefs.remove('remember_password');
        await prefs.setBool('remember_me', false);
        rememberMe.value = false;
      }
      
      customSnackBar('Error', authService.errorMessage.value);
    }
  }





  
  Future<void> _preloadProfileData() async {
    try {
      final userData = authService.getCurrentUserData();
      if (userData != null) {
        await _apiService.post(
          ApiConfig.profileEndpoint,
          data: userData,
        );
      }
    } catch (e) {
      
      print('Profile pre-load failed: $e');
    }
  }
} 