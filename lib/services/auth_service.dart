import 'package:dio/dio.dart' show DioException;
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../network/api_service.dart';
import '../config/api_config.dart';
import 'courier_service.dart';
import 'cities_service.dart';
import '../controllers/dashboard_controller.dart';


class AuthService extends GetxService {
  final ApiService _apiService = ApiService();
  
  
  final RxBool isLoading = false.obs;
  final Rx<User?> currentUser = Rx<User?>(null);
  final RxString errorMessage = ''.obs;

  @override
  void onInit() {
    super.onInit();
    _apiService.init();
  }

  
  Future<bool> login(String email, String password) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      
      final loginData = {
        'email': email,
        'password': password,
      };

      
      final response = await _apiService.post(ApiConfig.loginEndpoint, data: loginData);
      
      
      final loginResponse = LoginResponse.fromJson(response.data);
      
      if (loginResponse.status == 1 && loginResponse.payload.isNotEmpty) {
        
       
        currentUser.value = loginResponse.payload.first;
        
        
        await saveUserData(loginResponse.payload.first);
        
        
        _preloadCourierData(loginResponse.payload.first.acno);
        _preloadCitiesData();
        
        return true;
      } else {
        
       
        errorMessage.value = loginResponse.message.isNotEmpty 
            ? loginResponse.message 
            : 'Login failed. Please check your credentials.';
        return false;
      }
      
    } on DioException catch (e) {
      
      String errorMessageText = 'Connection failed';
      if (e.response?.data != null) {
        final responseData = e.response!.data;
        if (responseData is Map<String, dynamic>) {
          
          if (responseData['message'] != null) {
            errorMessageText = responseData['message'].toString();
          } else if (responseData['error'] != null) {
            errorMessageText = responseData['error'].toString();
          } else if (responseData['msg'] != null) {
            errorMessageText = responseData['msg'].toString();
          } else if (responseData['detail'] != null) {
            errorMessageText = responseData['detail'].toString();
          }
        } else if (responseData is String) {
          errorMessageText = responseData;
        }
      } else if (e.message != null && e.message!.isNotEmpty) {
        errorMessageText = e.message!;
      }
      errorMessage.value = errorMessageText;
      return false;
    } catch (e) {
      errorMessage.value = e.toString();
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  
  Future<Map<String, dynamic>> forgotPassword(String email) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final data = {'email': email};
      final response = await _apiService.post(ApiConfig.forgotPasswordEndpoint, data: data);

      

      if (response.statusCode == 200) {
        // Extract reset URL from response payload
        final payload = response.data['payload'];
        final resetUrl = payload?['reset_url'] ?? '';
      
        
        return {
          'success': true,
          'reset_url': resetUrl,
          'message': response.data['message'] ?? 'Password reset link sent successfully'
        };
      } else {
        errorMessage.value = response.data['message'] ?? 'Failed to send reset email.';
        return {
          'success': false,
          'reset_url': '',
          'message': response.data['message'] ?? 'Failed to send reset email.'
        };
      }
    } on DioException catch (e) {
      String errorMessageText = 'Connection failed';
      if (e.response?.data != null) {
        final responseData = e.response!.data;
        if (responseData is Map<String, dynamic>) {
          if (responseData['message'] != null) {
            errorMessageText = responseData['message'].toString();
          } else if (responseData['error'] != null) {
            errorMessageText = responseData['error'].toString();
          } else if (responseData['msg'] != null) {
            errorMessageText = responseData['msg'].toString();
          } else if (responseData['detail'] != null) {
            errorMessageText = responseData['detail'].toString();
          }
        } else if (responseData is String) {
          errorMessageText = responseData;
        }
      } else if (e.message != null && e.message!.isNotEmpty) {
        errorMessageText = e.message!;
      }
      errorMessage.value = errorMessageText;
      return {
        'success': false,
        'reset_url': '',
        'message': errorMessageText
      };
    } catch (e) {
      errorMessage.value = e.toString();
      return {
        'success': false,
        'reset_url': '',
        'message': e.toString()
      };
    } finally {
      isLoading.value = false;
    }
  }

  
  Future<bool> changePassword({
    required String userId,
    required String acno,
    required String oldPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final data = {
        'userid': int.tryParse(userId) ?? 0,
        'acno': acno,
        'old_password': oldPassword,
        'new_password': newPassword,
        'confirm_password': confirmPassword,
      };

      final response = await _apiService.post(ApiConfig.changePasswordEndpoint, data: data);

      if (response.statusCode == 200) {
        
        if (response.data['status'] == 1 || response.data['success'] == true) {
          return true;
        } else {
          errorMessage.value = response.data['message'] ?? 'Failed to change password.';
          return false;
        }
      } else {
        errorMessage.value = response.data['message'] ?? 'Failed to change password.';
        return false;
      }
    } on DioException catch (e) {
      
      String errorMessageText = 'Connection failed';
      if (e.response?.data != null) {
        final responseData = e.response!.data;
        if (responseData is Map<String, dynamic>) {
          
          if (responseData['message'] != null) {
            errorMessageText = responseData['message'].toString();
          } else if (responseData['error'] != null) {
            errorMessageText = responseData['error'].toString();
          } else if (responseData['msg'] != null) {
            errorMessageText = responseData['msg'].toString();
          } else if (responseData['detail'] != null) {
            errorMessageText = responseData['detail'].toString();
          }
        } else if (responseData is String) {
          errorMessageText = responseData;
        }
      } else if (e.message != null && e.message!.isNotEmpty) {
        errorMessageText = e.message!;
      }
      errorMessage.value = errorMessageText;
      return false;
    } catch (e) {
      errorMessage.value = e.toString();
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  
  Future<Map<String, dynamic>?> fetchProfileData() async {
    try {
      final userData = getCurrentUserData();
      if (userData == null) {
        return null;
      }

      
      final currentUser = this.currentUser.value;
      final apiKey = currentUser?.apiKey ?? '';
      
      
      final headers = ApiConfig.getAuthHeaders(apiKey);

      final response = await _apiService.post(ApiConfig.profileEndpoint, data: userData, headers: headers);
      
      if (response.statusCode == 200 && response.data['status'] == 1) {
        if (response.data['payload'] is List && response.data['payload'].isNotEmpty) {
          return response.data['payload'][0];
        }
      }
      return null;
    } catch (e) {
      print('Error fetching profile data: $e');
      return null;
    }
  }

  
  Future<bool> updateCustomerProfile(CustomerProfile profile, {String? onboardType}) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final data = profile.toJson();
      
      
      String finalOnboardType = onboardType ?? '1';
      if (onboardType == null) {
        final profileData = await fetchProfileData();
        if (profileData != null && profileData['onboard_type'] != null) {
          finalOnboardType = profileData['onboard_type'].toString();
        }
      }
      
      data['onboard_type'] = finalOnboardType;
      
      
      data.removeWhere((key, value) => 
        key == 'is_onboard' || key == 'courier_tnc' || key == 'onboard_courier'
      );
      
      
     
      data.forEach((key, value) {
        if (key == 'cnic_image') {
          print('  "$key": "data:image/jpeg;base64,${value.toString().substring(0, 100)}...",');
        } else {
          print('  "$key": "$value",');
        }
      });
      
      
      data.forEach((key, value) {
        print('  $key: ${value.runtimeType} = $value');
      });
      
      
      final currentUser = this.currentUser.value;
      final apiKey = currentUser?.apiKey ?? '';
      
      
      final headers = ApiConfig.getAuthHeaders(apiKey);
    
      
      final response = await _apiService.post(ApiConfig.updateProfileEndpoint, data: data, headers: headers);

      if (response.statusCode == 200) {
        
        if (response.data['status'] == 1 || response.data['success'] == true) {
          return true;
        } else {
          errorMessage.value = response.data['message'] ?? 'Failed to update profile.';
          return false;
        }
      } else {
        errorMessage.value = response.data['message'] ?? 'Failed to update profile.';
        return false;
      }
    } on DioException catch (e) {
      print('❌ DioException in updateCustomerProfile: ${e.message}');
      print('❌ DioException type: ${e.type}');
      print('❌ DioException response: ${e.response?.data}');
      
      
      String errorMessageText = 'Connection failed';
      if (e.response?.data != null) {
        final responseData = e.response!.data;
        if (responseData is Map<String, dynamic>) {
          
          if (responseData['message'] != null) {
            errorMessageText = responseData['message'].toString();
          } else if (responseData['error'] != null) {
            errorMessageText = responseData['error'].toString();
          } else if (responseData['msg'] != null) {
            errorMessageText = responseData['msg'].toString();
          } else if (responseData['detail'] != null) {
            errorMessageText = responseData['detail'].toString();
          }
        } else if (responseData is String) {
          errorMessageText = responseData;
        }
      } else if (e.message != null && e.message!.isNotEmpty) {
        errorMessageText = e.message!;
      }
      errorMessage.value = errorMessageText;
      return false;
    } catch (e) {
      print('❌ General Exception in updateCustomerProfile: $e');
      errorMessage.value = e.toString();
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  
  Future<void> saveUserData(User user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_id', user.userId);
      await prefs.setString('acno', user.acno);
      await prefs.setString('fullname', user.fullname);
      await prefs.setString('email', user.email);
      await prefs.setString('api_key', user.apiKey);
      await prefs.setString('customer_id', user.customerId);
      await prefs.setString('phone_no', user.phoneNo);
      await prefs.setString('otp', user.otp);
      await prefs.setBool('is_logged_in', true);
      
      
      
      
      final savedLoginStatus = prefs.getBool('is_logged_in') ?? false;
      
    } catch (e) {
      
    }
  }

  
  Future<User?> loadUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isLoggedIn = prefs.getBool('is_logged_in') ?? false;
      
      
      
      if (!isLoggedIn) {
        
        return null;
      }
      
      final user = User(
        userId: prefs.getString('user_id') ?? '',
        acno: prefs.getString('acno') ?? '',
        fullname: prefs.getString('fullname') ?? '',
        email: prefs.getString('email') ?? '',
        apiKey: prefs.getString('api_key') ?? '',
        customerId: prefs.getString('customer_id') ?? '',
        phoneNo: prefs.getString('phone_no') ?? '',
        otp: prefs.getString('otp') ?? '',
      );
      
      
      
      currentUser.value = user;
      return user;
    } catch (e) {
      
      return null;
    }
  }

  
  Future<void> logout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      await prefs.remove('cnic_image_path');
      
      
      final rememberMe = prefs.getBool('remember_me') ?? false;
      
      
      await prefs.remove('remember_email');
      await prefs.remove('remember_password');
      await prefs.setBool('remember_me', false);
      if (rememberMe) {
        
        await prefs.setBool('is_logged_in', false);
        currentUser.value = null;
      } else {
        
        await prefs.clear();
        currentUser.value = null;
      }
      
      
      CourierService.clearCourierCache();
      CitiesService.clearCitiesCache();
      DashboardController.clearDashboardCache();
      
      
    } catch (e) {
      
    }
  }

  
  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('is_logged_in') ?? false;
  }

  
  Future<String> getApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('api_key') ?? '';
  }

  
  String? getCurrentAcno() {
    return currentUser.value?.acno;
  }

  int? getCurrentUserId() {
    final userId = currentUser.value?.userId;
    return userId != null ? int.tryParse(userId) : null;
  }

  int? getCurrentCustomerId() {
    final customerId = currentUser.value?.customerId;
    return customerId != null ? int.tryParse(customerId) : null;
  }

  
  Map<String, dynamic>? getCurrentUserData() {
    final user = currentUser.value;
    if (user == null) return null;
    
    return {
      'acno': user.acno,
      'userid': int.tryParse(user.userId) ?? 0,
      'customer_id': int.tryParse(user.customerId) ?? 0,
    };
  }

  
  bool hasValidUserData() {
    final user = currentUser.value;
    return user != null && 
           user.acno.isNotEmpty && 
           user.userId.isNotEmpty && 
           user.customerId.isNotEmpty;
  }

  
  Future<void> clearRememberMe() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('remember_email');
      await prefs.remove('remember_password');
      await prefs.setBool('remember_me', false);
      await prefs.setBool('is_logged_in', false);
    } catch (e) {
      
    }
  }

  
  Future<void> _preloadCourierData(String acno) async {
    try {
      
      CourierService.preloadCouriers(acno);
    } catch (e) {
      
      print('Failed to preload courier data: $e');
    }
  }

  
  Future<void> _preloadCitiesData() async {
    try {
      
      CitiesService.preloadCities();
    } catch (e) {
      
      print('Failed to preload cities data: $e');
    }
  }
} 