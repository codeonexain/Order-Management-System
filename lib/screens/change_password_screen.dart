import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/auth_service.dart';
import '../utils/Layout/app_bottom_bar.dart';
import '../utils/custom_snackbar.dart';
import 'package:flutter_svg/flutter_svg.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({Key? key}) : super(key: key);

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController oldPasswordController = TextEditingController();
  final TextEditingController newPasswordController = TextEditingController();
  final TextEditingController confirmPasswordController = TextEditingController();
  final AuthService _authService = Get.find<AuthService>();
  
  bool obscureOld = true;
  bool obscureNew = true;
  bool obscureConfirm = true;
  bool _isLoading = false;
  String _userId = '';
  String _acno = '';

  
  bool _oldPasswordError = false;
  bool _newPasswordError = false;
  bool _confirmPasswordError = false;
  
  
  String _oldPasswordErrorMessage = '';
  String _newPasswordErrorMessage = '';
  String _confirmPasswordErrorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userId = prefs.getString('user_id') ?? '';
      _acno = prefs.getString('acno') ?? '';
    });
  }

  Future<void> _changePassword() async {
    
    setState(() {
      _oldPasswordError = false;
      _newPasswordError = false;
      _confirmPasswordError = false;
      _oldPasswordErrorMessage = '';
      _newPasswordErrorMessage = '';
      _confirmPasswordErrorMessage = '';
    });

    final oldPassword = oldPasswordController.text;
    final newPassword = newPasswordController.text;
    final confirmPassword = confirmPasswordController.text;

    bool hasError = false;

    
    if (oldPassword.isEmpty) {
      setState(() {
        _oldPasswordError = true;
        _oldPasswordErrorMessage = 'Old password is required';
      });
      hasError = true;
    }

    
    if (newPassword.isEmpty) {
      setState(() {
        _newPasswordError = true;
        _newPasswordErrorMessage = 'New password is required';
      });
      hasError = true;
    } else if (newPassword.length < 6) {
      setState(() {
        _newPasswordError = true;
        _newPasswordErrorMessage = 'Password must be at least 6 characters';
      });
      hasError = true;
    }

    
    if (confirmPassword.isEmpty) {
      setState(() {
        _confirmPasswordError = true;
        _confirmPasswordErrorMessage = 'Confirm password is required';
      });
      hasError = true;
    } else if (newPassword != confirmPassword) {
      setState(() {
        _confirmPasswordError = true;
        _confirmPasswordErrorMessage = 'Passwords do not match';
      });
      hasError = true;
    }

    if (hasError) {
      return; 
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final success = await _authService.changePassword(
        userId: _userId,
        acno: _acno,
        oldPassword: oldPasswordController.text,
        newPassword: newPasswordController.text,
        confirmPassword: confirmPasswordController.text,
      );

      if (success) {
        customSnackBar('Success', 'Password updated successfully');
        
        
        oldPasswordController.clear();
        newPasswordController.clear();
        confirmPasswordController.clear();
        
        
        Future.delayed(const Duration(seconds: 2), () {
          Get.back();
        });
      } else {
        customSnackBar('Error', _authService.errorMessage.value.isNotEmpty 
            ? _authService.errorMessage.value 
            : 'Failed to change password. Please try again.');
      }
    } catch (e) {
      customSnackBar('Error', _authService.errorMessage.value.isNotEmpty 
          ? _authService.errorMessage.value 
          : e.toString());
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        surfaceTintColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.black, size: 22),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          'Change Password',
          style: TextStyle(
            fontFamily: 'SF Pro Display',
            fontWeight: FontWeight.w600,
            fontSize: 20,
            color: Colors.black,
          ),
        ),
        centerTitle: false,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: Colors.grey[300],
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _passwordField('Old Password', oldPasswordController, obscureOld, () => setState(() => obscureOld = !obscureOld)),
              const SizedBox(height: 16),
              _passwordField('New Password', newPasswordController, obscureNew, () => setState(() => obscureNew = !obscureNew)),
              const SizedBox(height: 16),
              _passwordField('Confirm Password', confirmPasswordController, obscureConfirm, () => setState(() => obscureConfirm = !obscureConfirm)),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF007AFF),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: _isLoading ? null : _changePassword,
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text('Update Password', style: TextStyle(fontSize: 18, color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          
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
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
              bottomNavigationBar: const AppBottomBar(selectedIndex: 3),
    );
  }

  Widget _passwordField(String label, TextEditingController controller, bool obscure, VoidCallback toggle) {
    bool isError = false;
    String errorMessage = '';
    
    if (label == 'Old Password') {
      isError = _oldPasswordError;
      errorMessage = _oldPasswordErrorMessage;
    } else if (label == 'New Password') {
      isError = _newPasswordError;
      errorMessage = _newPasswordErrorMessage;
    } else if (label == 'Confirm Password') {
      isError = _confirmPasswordError;
      errorMessage = _confirmPasswordErrorMessage;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF7F8FA),
            borderRadius: BorderRadius.circular(10),
            border: isError ? Border.all(color: Colors.red, width: 1.5) : Border.all(color: Colors.transparent, width: 1),
          ),
          child: TextFormField(
            controller: controller,
            obscureText: obscure,
            decoration: InputDecoration(
              labelText: label,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
              filled: true,
              fillColor: Colors.transparent,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
              suffixIcon: IconButton(
                icon: Icon(obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                onPressed: toggle,
              ),
            ),
          ),
        ),
        if (isError && errorMessage.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 16, top: 4),
            child: Text(
              errorMessage,
              style: const TextStyle(color: Colors.red, fontSize: 12),
            ),
          ),
      ],
    );
  }
} 