import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'sign_in_screen.dart';
import 'package:google_fonts/google_fonts.dart';

class CreateAccountController extends GetxController {
  var obscurePassword = true.obs;
  var obscureRePassword = true.obs;
  var agreedToTerms = false.obs;
  
  
  final emailController = TextEditingController();
  final fullNameController = TextEditingController();
  final phoneController = TextEditingController();
  final passwordController = TextEditingController();
  final rePasswordController = TextEditingController();
  
  
  final emailError = false.obs;
  final fullNameError = false.obs;
  final phoneError = false.obs;
  final passwordError = false.obs;
  final rePasswordError = false.obs;
  
  
  final emailErrorMessage = ''.obs;
  final fullNameErrorMessage = ''.obs;
  final phoneErrorMessage = ''.obs;
  final passwordErrorMessage = ''.obs;
  final rePasswordErrorMessage = ''.obs;
  
  @override
  void onClose() {
    emailController.dispose();
    fullNameController.dispose();
    phoneController.dispose();
    passwordController.dispose();
    rePasswordController.dispose();
    super.onClose();
  }
  
  Future<void> createAccount() async {
    
    Get.focusScope?.unfocus();
    
    
    emailError.value = false;
    fullNameError.value = false;
    phoneError.value = false;
    passwordError.value = false;
    rePasswordError.value = false;
    emailErrorMessage.value = '';
    fullNameErrorMessage.value = '';
    phoneErrorMessage.value = '';
    passwordErrorMessage.value = '';
    rePasswordErrorMessage.value = '';
    
    final email = emailController.text.trim();
    final fullName = fullNameController.text.trim();
    final phone = phoneController.text.trim();
    final password = passwordController.text;
    final rePassword = rePasswordController.text;
    
    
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
    
    
    if (fullName.isEmpty) {
      fullNameError.value = true;
      fullNameErrorMessage.value = 'Full name is required';
      hasError = true;
    }
    
    
    if (phone.isEmpty) {
      phoneError.value = true;
      phoneErrorMessage.value = 'Phone number is required';
      hasError = true;
    }
    
    
    if (password.isEmpty) {
      passwordError.value = true;
      passwordErrorMessage.value = 'Password is required';
      hasError = true;
    } else if (password.length < 6) {
      passwordError.value = true;
      passwordErrorMessage.value = 'Password must be at least 6 characters';
      hasError = true;
    }
    
    
    if (rePassword.isEmpty) {
      rePasswordError.value = true;
      rePasswordErrorMessage.value = 'Please re-enter your password';
      hasError = true;
    } else if (password != rePassword) {
      rePasswordError.value = true;
      rePasswordErrorMessage.value = 'Passwords do not match';
      hasError = true;
    }
    
    
    if (!agreedToTerms.value) {
      Get.snackbar(
        'Error!',
        'Please agree to the Privacy Policy and Terms and Conditions',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
      );
      return;
    }
    
    if (hasError) {
      return; 
    }
    
    
    Get.snackbar(
      'Success!',
      'Account created successfully!',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.green,
      colorText: Colors.white,
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
    );
  }
}

class CreateAccountScreen extends StatelessWidget {
  CreateAccountScreen({Key? key}) : super(key: key);
  final CreateAccountController controller = Get.put(CreateAccountController());

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final width = size.width;
    final height = size.height;
    
    double blockH = height / 100;
    double blockW = width / 100;

    
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ));

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: blockW * 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: blockH * 8),
                Text(
                  'Create Account',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w600,
                    fontSize: blockW * 8.2, 
                    color: Colors.black,
                  ),
                  textAlign: TextAlign.left,
                ),
                SizedBox(height: blockH * 2),
                Obx(() => _buildTextField(
                  context,
                  'Email',
                  controller: controller.emailController,
                  keyboardType: TextInputType.emailAddress,
                  hasError: controller.emailError.value,
                )),
                if (controller.emailError.value)
                  Padding(
                    padding: EdgeInsets.only(left: blockW * 4, top: 2, bottom: 2),
                    child: Obx(() => Text(
                      controller.emailErrorMessage.value,
                      style: TextStyle(color: Colors.red, fontSize: blockW * 3.2),
                    )),
                  ),
                SizedBox(height: blockH * 1),
                Obx(() => _buildTextField(
                  context,
                  'Full Name',
                  controller: controller.fullNameController,
                  hasError: controller.fullNameError.value,
                )),
                if (controller.fullNameError.value)
                  Padding(
                    padding: EdgeInsets.only(left: blockW * 4, top: 2, bottom: 2),
                    child: Obx(() => Text(
                      controller.fullNameErrorMessage.value,
                      style: TextStyle(color: Colors.red, fontSize: blockW * 3.2),
                    )),
                  ),
                SizedBox(height: blockH * 1),
                Obx(() => _buildTextField(
                  context,
                  'Phone Number',
                  controller: controller.phoneController,
                  keyboardType: TextInputType.phone,
                  hasError: controller.phoneError.value,
                )),
                if (controller.phoneError.value)
                  Padding(
                    padding: EdgeInsets.only(left: blockW * 4, top: 2, bottom: 2),
                    child: Obx(() => Text(
                      controller.phoneErrorMessage.value,
                      style: TextStyle(color: Colors.red, fontSize: blockW * 3.2),
                    )),
                  ),
                SizedBox(height: blockH * 1),
                Obx(() => _buildTextField(
                  context,
                  'Password',
                  controller: controller.passwordController,
                  obscureText: controller.obscurePassword.value,
                  hasError: controller.passwordError.value,
                  suffixIcon: IconButton(
                    icon: Icon(
                      controller.obscurePassword.value ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                      color: Colors.black,
                      size: blockW * 6,
                    ),
                    onPressed: () => controller.obscurePassword.value = !controller.obscurePassword.value,
                  ),
                )),
                if (controller.passwordError.value)
                  Padding(
                    padding: EdgeInsets.only(left: blockW * 4, top: 2, bottom: 2),
                    child: Obx(() => Text(
                      controller.passwordErrorMessage.value,
                      style: TextStyle(color: Colors.red, fontSize: blockW * 3.2),
                    )),
                  ),
                SizedBox(height: blockH * 1),
                Obx(() => _buildTextField(
                  context,
                  'Re-Enter Password',
                  controller: controller.rePasswordController,
                  obscureText: controller.obscureRePassword.value,
                  hasError: controller.rePasswordError.value,
                  suffixIcon: IconButton(
                    icon: Icon(
                      controller.obscureRePassword.value ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                      color: Colors.black,
                      size: blockW * 6,
                    ),
                    onPressed: () => controller.obscureRePassword.value = !controller.obscureRePassword.value,
                  ),
                )),
                if (controller.rePasswordError.value)
                  Padding(
                    padding: EdgeInsets.only(left: blockW * 4, top: 2, bottom: 2),
                    child: Obx(() => Text(
                      controller.rePasswordErrorMessage.value,
                      style: TextStyle(color: Colors.red, fontSize: blockW * 3.2),
                    )),
                  ),
                SizedBox(height: blockH * 0.8),
                Obx(() => Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Checkbox(
                      value: controller.agreedToTerms.value,
                      onChanged: (val) => controller.agreedToTerms.value = val ?? false,
                      activeColor: const Color(0xFF007AFF),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                    SizedBox(width: blockW * 1),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(top: blockH * 0.2),
                        child: Text(
                          'I have read and agreed to the Privacy Policy and Terms and Conditions',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w400,
                            fontSize: 11,
                            color: const Color(0xFF222222),
                          ),
                        ),
                      ),
                    ),
                  ],
                )),
                SizedBox(height: blockH * 1.1),
                SizedBox(
                  height: blockH * 6.2, 
                  child: ElevatedButton(
                    onPressed: controller.createAccount,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF007AFF),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(blockW * 2), 
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'Create Account',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w600,
                        fontSize: blockW * 4.4, 
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: blockH * 3.1),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Already have an account? ',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w400,
                        fontSize: blockW * 3.6, 
                        color: Colors.black,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Get.to(() => SignInScreen()),
                      child: Text(
                        'Click here to Sign In',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w500,
                          fontSize: blockW * 3.6, 
                          color: const Color(0xFF007AFF),
                          decoration: TextDecoration.underline,
                          decorationColor: const Color(0xFF007AFF),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: blockH * 2.2),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(BuildContext context, String hint, {
    bool obscureText = false, 
    Widget? suffixIcon, 
    TextInputType keyboardType = TextInputType.text,
    TextEditingController? controller,
    bool hasError = false,
  }) {
    final size = MediaQuery.of(context).size;
    final width = size.width;
    final height = size.height;
    
    double blockH = height / 100;
    double blockW = width / 100;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(blockW * 2), 
        border: Border.all(
          color: hasError ? Colors.red : const Color(0xFFE0E0E0),
          width: 1.2,
        ),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        style: GoogleFonts.inter(
          fontWeight: FontWeight.w400,
          fontSize: blockW * 3.5, 
          color: Colors.black,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.inter(
            fontWeight: FontWeight.w400,
            fontSize: blockW * 3.5, 
            color: Colors.black,
          ),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(horizontal: blockW * 4, vertical: blockH * 2.2), 
          suffixIcon: suffixIcon,
        ),
      ),
    );
  }
} 