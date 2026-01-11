import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../controllers/sign_in_controller.dart';
import '../widgets/connectivity_wrapper.dart';
import 'forgot_password_screen.dart';

class SignInScreen extends StatelessWidget {
  SignInScreen({Key? key}) : super(key: key);
  final SignInController controller = Get.put(SignInController());

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final width = size.width;
    final height = size.height;
    
    double blockH = height / 100;
    double blockW = width / 100;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.white,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: ConnectivityWrapper(
        showOfflineUI: true,
        child: Scaffold(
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
                      'Sign In',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        fontSize: blockW * 8.2, 
                        color: Colors.black,
                      ),
                      textAlign: TextAlign.left,
                    ),
                    SizedBox(height: blockH * 2.5),
                    Obx(() => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: controller.emailController,
                          keyboardType: TextInputType.emailAddress,
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w400,
                            fontSize: blockW * 3.5,
                            color: Colors.black,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Email',
                            labelStyle: GoogleFonts.inter(
                              fontWeight: FontWeight.w400,
                              fontSize: blockW * 3.5,
                              color: controller.emailError.value ? Colors.red : Colors.black,
                            ),
                            errorText: controller.emailError.value ? (controller.emailErrorMessage.value.isEmpty ? 'Email is required' : controller.emailErrorMessage.value) : null,
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(
                                color: controller.emailError.value ? Colors.red : const Color(0xFFE0E0E0),
                                width: 1.2,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(
                                color: controller.emailError.value ? Colors.red : const Color(0xFF007AFF),
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                        // Error text handled by InputDecoration
                      ],
                    )),
                    SizedBox(height: blockH * 2),
                    Obx(() => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: controller.passwordController,
                          obscureText: controller.obscurePassword.value,
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w400,
                            fontSize: blockW * 3.5,
                            color: Colors.black,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Password',
                            labelStyle: GoogleFonts.inter(
                              fontWeight: FontWeight.w400,
                              fontSize: blockW * 3.5,
                              color: controller.passwordError.value ? Colors.red : Colors.black,
                            ),
                            errorText: controller.passwordError.value ? (controller.passwordErrorMessage.value.isEmpty ? 'Password is required' : controller.passwordErrorMessage.value) : null,
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(
                                color: controller.passwordError.value ? Colors.red : const Color(0xFFE0E0E0),
                                width: 1.2,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(
                                color: controller.passwordError.value ? Colors.red : const Color(0xFF007AFF),
                                width: 1.5,
                              ),
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                controller.obscurePassword.value ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                                color: Colors.black,
                                size: blockW * 6,
                              ),
                              onPressed: () => controller.obscurePassword.value = !controller.obscurePassword.value,
                            ),
                          ),
                        ),
                        // Error text handled by InputDecoration
                      ],
                    )),
                    SizedBox(height: blockH * 1.1),
                    Obx(() => Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Checkbox(
                              value: controller.rememberMe.value,
                              onChanged: (val) => controller.rememberMe.value = val ?? false,
                              activeColor: const Color(0xFF007AFF),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              visualDensity: VisualDensity.compact,
                            ),
                            Text(
                              'Remember Me',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w500,
                                fontSize: blockW * 3.8,
                                color: Colors.black,
                              ),
                            ),
                          ],
                        ),
                        TextButton(
                          onPressed: () {
                            Get.to(() => const ForgotPasswordScreen());
                          },
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: Size(0, 0),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            alignment: Alignment.centerRight,
                          ),
                          child: Text(
                            'Forgot Password?',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w500,
                              fontSize: blockW * 3.8, 
                              color: Colors.black,
                            ),
                          ),
                        ),
                      ],
                    )),
                    SizedBox(height: blockH * 1.1),
                    Obx(() => SizedBox(
                      height: blockH * 6.2, 
                      child: ElevatedButton(
                        onPressed: controller.authService.isLoading.value ? null : controller.signIn,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF007AFF),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(blockW * 2),
                          ),
                          elevation: 0,
                        ),
                        child: controller.authService.isLoading.value
                            ? SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              )
                            : Text(
                                'Sign in',
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w600,
                                  fontSize: blockW * 4.4, 
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    )),
                    // Below UI (social sign-in, OR divider, sign-up prompt) commented out as requested
                    // SizedBox(height: blockH * 2.8),
                    // Row(
                    //   children: [
                    //     Expanded(
                    //       child: Container(
                    //         height: 1,
                    //         color: const Color(0xFFE0E0E0),
                    //       ),
                    //     ),
                    //     Padding(
                    //       padding: EdgeInsets.symmetric(horizontal: blockW * 2.4),
                    //       child: Text(
                    //         'OR',
                    //         style: GoogleFonts.inter(
                    //           fontWeight: FontWeight.w500,
                    //           fontSize: blockW * 3.4,
                    //           color: Colors.black,
                    //         ),
                    //       ),
                    //     ),
                    //     Expanded(
                    //       child: Container(
                    //         height: 1,
                    //         color: const Color(0xFFE0E0E0),
                    //       ),
                    //     ),
                    //   ],
                    // ),
                    // SizedBox(height: blockH * 2.4),
                    // SizedBox(
                    //   height: blockH * 6.2,
                    //   child: OutlinedButton(
                    //     onPressed: () {},
                    //     style: OutlinedButton.styleFrom(
                    //       backgroundColor: const Color(0xFFF3F3F3),
                    //       side: const BorderSide(color: Color(0xFFE0E0E0)),
                    //       shape: RoundedRectangleBorder(
                    //         borderRadius: BorderRadius.circular(blockW * 2),
                    //       ),
                    //     ),
                    //     child: Row(
                    //       mainAxisAlignment: MainAxisAlignment.center,
                    //       children: [
                    //         Image.asset(
                    //           'assets/icon/google.png',
                    //           height: blockH * 3,
                    //         ),
                    //         SizedBox(width: blockW * 2.4),
                    //         Text(
                    //           'Continue with Google',
                    //           style: GoogleFonts.inter(
                    //             fontWeight: FontWeight.w500,
                    //             fontSize: blockW * 3.6,
                    //             color: Colors.black,
                    //           ),
                    //         ),
                    //       ],
                    //     ),
                    //   ),
                    // ),
                    // SizedBox(height: blockH * 1.6),
                    // SizedBox(
                    //   height: blockH * 6.2,
                    //   child: OutlinedButton(
                    //     onPressed: () {},
                    //     style: OutlinedButton.styleFrom(
                    //       backgroundColor: const Color(0xFFF3F3F3),
                    //       side: const BorderSide(color: Color(0xFFE0E0E0)),
                    //       shape: RoundedRectangleBorder(
                    //         borderRadius: BorderRadius.circular(blockW * 2),
                    //       ),
                    //     ),
                    //     child: Row(
                    //       mainAxisAlignment: MainAxisAlignment.center,
                    //       children: [
                    //         Image.asset(
                    //           'assets/icon/facebook.png',
                    //           height: blockH * 3,
                    //         ),
                    //         SizedBox(width: blockW * 2.4),
                    //         Text(
                    //           'Continue with Facebook',
                    //           style: GoogleFonts.inter(
                    //             fontWeight: FontWeight.w500,
                    //             fontSize: blockW * 3.6,
                    //             color: Colors.black,
                    //           ),
                    //         ),
                    //       ],
                    //     ),
                    //   ),
                    // ),
                    // SizedBox(height: blockH * 2.6),
                    // Row(
                    //   mainAxisAlignment: MainAxisAlignment.center,
                    //   children: [
                    //     Text(
                    //       "Don't have an account? ",
                    //       style: GoogleFonts.inter(
                    //         fontWeight: FontWeight.w400,
                    //         fontSize: blockW * 3.6,
                    //         color: Colors.black,
                    //       ),
                    //     ),
                    //     GestureDetector(
                    //       onTap: () => Get.to(() => CreateAccountScreen()),
                    //       child: Text(
                    //         'Create an Account',
                    //         style: GoogleFonts.inter(
                    //           fontWeight: FontWeight.w500,
                    //           fontSize: blockW * 3.6,
                    //           color: const Color(0xFF007AFF),
                    //           decoration: TextDecoration.underline,
                    //           decorationColor: const Color(0xFF007AFF),
                    //         ),
                    //       ),
                    //     ),
                    //   ],
                    // ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ), 
    ); 
  }
} 