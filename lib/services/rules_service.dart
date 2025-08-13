import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'dart:convert';
import '../network/api_service.dart';
import '../config/api_config.dart';
import '../services/auth_service.dart';

class RulesService extends GetxService {
  final ApiService _apiService = ApiService();
  final AuthService _authService;
  
  
  final RxBool isLoading = false.obs;
  final RxList<Map<String, dynamic>> rules = <Map<String, dynamic>>[].obs;
  final RxString errorMessage = ''.obs;

  RulesService(this._authService);

  @override
  void onInit() {
    super.onInit();
    _apiService.init();
  }

  
  Future<bool> getRules({required String acno}) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      
      
      
      final requestData = {
        'acno': acno,
      };

      
      final response = await _apiService.post(ApiConfig.rulesIndexEndpoint, data: requestData);
      
      

      if (response.statusCode == 200) {
        final data = response.data;
        
        
        if (data['status'] == 1 && data['payload'] != null) {
          final rulesList = data['payload'] as List;
          rules.value = rulesList.map((rule) => rule as Map<String, dynamic>).toList();
          
          return true;
        } else {
          
          rules.value = [];
          
          return true;
        }
      } else {
        final data = response.data;
        errorMessage.value = data['message'] ?? 'Failed to load rules';
       
        return false;
      }
      
    } on DioException catch (e) {
      print('RulesService: DioException: ${e.message}');
      if (e.response != null && e.response!.data != null) {
        if (e.response!.data is Map<String, dynamic>) {
          errorMessage.value = e.response!.data['message'] ?? 
                              e.response!.data['msg'] ?? 
                              e.response!.data['error'] ?? 
                              e.message ?? 'Network error occurred';
        } else if (e.response!.data is String) {
          errorMessage.value = e.response!.data;
        } else {
          errorMessage.value = e.message ?? 'Network error occurred';
        }
      } else {
        errorMessage.value = e.message ?? 'Network error occurred';
      }
      return false;
    } catch (e) {
      errorMessage.value = e.toString();
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  
  Future<bool> createRule({
    required String title,
    required List<String>? statusIds,
    required String? weightType,
    required String? weightValue,
    required String? paymentMethodId,
    required String? customerCitylistId,
    required String? orderType,
    required String? orderValue,
    required String? platformType,
    required String platformValue,
    required String? addressKeywords,
    required String? isContain,
    required String? courierId,
    required String? customerCourierId,
    required String? pickupId,
    required String serviceCode,
  }) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';
      final acno = _authService.getCurrentAcno();
      if (acno == null) {
        errorMessage.value = 'User not logged in';
        return false;
      }
      final requestData = <String, dynamic>{
        'acno': acno,
        'rule_title': title,
      };
      if (statusIds != null && statusIds.isNotEmpty) {
        requestData['status_ids'] = statusIds; 
      }
      if (weightType != null && weightValue != null && weightValue.isNotEmpty) {
        requestData['weight_type'] = weightType;
        requestData['weight_value'] = int.tryParse(weightValue) ?? 1;
      } else {
        requestData['weight_type'] = null;
        requestData['weight_value'] = null;
      }
      
      requestData['paymentmethod_id'] = int.tryParse(paymentMethodId ?? '1') ?? 1;
      
      
      if (customerCitylistId != null && customerCitylistId.isNotEmpty) {
        requestData['customer_citylist_id'] = int.tryParse(customerCitylistId);
      } else {
        requestData['customer_citylist_id'] = null;
      }
      
      
      if (orderType != null && orderValue != null && orderValue.isNotEmpty) {
        requestData['order_type'] = orderType;
        requestData['order_value'] = int.tryParse(orderValue);
      } else {
        requestData['order_type'] = null;
        requestData['order_value'] = null;
      }
      if (platformType != null && platformType.isNotEmpty) {
        requestData['platform_type'] = platformType;
        if (platformValue.isNotEmpty) {
          requestData['platform_value'] = int.tryParse(platformValue) ?? 7;
        }
      }
      if (addressKeywords != null && addressKeywords.isNotEmpty) {
        requestData['address_keywords'] = int.tryParse(addressKeywords);
      } else {
        requestData['address_keywords'] = null;
      }
      if (isContain != null && isContain.isNotEmpty) {
        requestData['is_contain'] = isContain;
      }
      if (courierId != null && courierId.isNotEmpty) {
        requestData['courier_id'] = int.tryParse(courierId) ?? 1;
      }
      
      if (customerCourierId != null && customerCourierId.isNotEmpty) {
        final customerCourierIdInt = int.tryParse(customerCourierId);
        if (customerCourierIdInt != null) {
          requestData['customer_courier_id'] = customerCourierIdInt;
          print('🔍 Customer Courier ID converted to int: $customerCourierIdInt');
        } else {
          print('⚠️ Failed to convert customer_courier_id to int: $customerCourierId');
          requestData['customer_courier_id'] = null;
        }
      } else {
        requestData['customer_courier_id'] = null;
        print('🔍 Customer Courier ID is null or empty');
      }
      if (pickupId != null && pickupId.isNotEmpty) {
        requestData['pickup_id'] = int.tryParse(pickupId) ?? 1;
      }
      if (serviceCode.isNotEmpty) {
        requestData['service_code'] = serviceCode;
      }
      
      
      print('🚀 === CREATE RULE API REQUEST ===');
      print('📡 Endpoint: ${ApiConfig.rulesStoreEndpoint}');
      print('📡 Full URL: ${ApiConfig.baseUrl}${ApiConfig.rulesStoreEndpoint}');
      print('📦 EXACT REQUEST BODY:');
      print('{');
      requestData.forEach((key, value) {
        if (value is String) {
          print('  "$key": "$value",');
        } else if (value is List) {
          print('  "$key": $value,');
        } else {
          print('  "$key": $value,');
        }
      });
      print('}');
      print('📊 Request Body Type: ${requestData.runtimeType}');
      print('🔢 Total Parameters: ${requestData.length}');
      print('🔍 Parameter Details:');
      requestData.forEach((key, value) {
        print('  - $key: $value (${value.runtimeType})');
      });
      print('=====================================');
      
      
      final jsonString = jsonEncode(requestData);
      print('📄 EXACT JSON STRING BEING SENT:');
      print(jsonString);
      print('=====================================');
      
      final response = await _apiService.post(ApiConfig.rulesStoreEndpoint, data: requestData);
      
      
      print('📥 === CREATE RULE API RESPONSE ===');
      print('📡 Status Code: ${response.statusCode}');
      print('📦 Response Data: ${response.data}');
      print('=====================================');
      
      if (response.statusCode == 200) {
        final data = response.data;
        if (data['status'] == 1) {
          await getRules(acno: acno);
          return true;
        } else {
          errorMessage.value = data['message'] ?? 'Failed to create rule';
          return false;
        }
      } else {
        final data = response.data;
        errorMessage.value = data['message'] ?? 'Failed to create rule';
        return false;
      }
    } on DioException catch (e) {
      if (e.response != null && e.response!.data != null) {
        if (e.response!.data is Map<String, dynamic>) {
          errorMessage.value = e.response!.data['message'] ?? 
                              e.response!.data['msg'] ?? 
                              e.response!.data['error'] ?? 
                              e.message ?? 'Network error occurred';
        } else if (e.response!.data is String) {
          errorMessage.value = e.response!.data;
        } else {
          errorMessage.value = e.message ?? 'Network error occurred';
        }
      } else {
        errorMessage.value = e.message ?? 'Network error occurred';
      }
      return false;
    } catch (e) {
      errorMessage.value = e.toString();
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  
  Future<bool> updateRule({
    required int ruleId,
    required String ruleTitle,
    required int courierId,
    required int customerCourierId,
    required int pickupId,
    required String serviceCode,
    required int status,
  }) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      
      final acno = _authService.getCurrentAcno();
      if (acno == null) {
        errorMessage.value = 'User not logged in';
        return false;
      }

      
      
      
      final requestData = {
        'id': ruleId,
        'acno': acno,
        'rule_title': ruleTitle,
        'courier_id': courierId,
        'customer_courier_id': customerCourierId,
        'pickup_id': pickupId,
        'service_code': serviceCode,
        'status': status,
        'requestType': 'updateRule',
      };

      

      
      final response = await _apiService.post(ApiConfig.rulesUpdateEndpoint, data: requestData);
      
      

      if (response.statusCode == 200) {
        final data = response.data;
        
        if (data['status'] == 1) {
          
          
          await getRules(acno: acno);
          return true;
        } else {
          errorMessage.value = data['message'] ?? 'Failed to update rule';
          
          return false;
        }
      } else {
        final data = response.data;
        errorMessage.value = data['message'] ?? 'Failed to update rule';
       
        return false;
      }
      
    } on DioException catch (e) {
      if (e.response != null && e.response!.data != null) {
        if (e.response!.data is Map<String, dynamic>) {
          errorMessage.value = e.response!.data['message'] ?? 
                              e.response!.data['msg'] ?? 
                              e.response!.data['error'] ?? 
                              e.message ?? 'Network error occurred';
        } else if (e.response!.data is String) {
          errorMessage.value = e.response!.data;
        } else {
          errorMessage.value = e.message ?? 'Network error occurred';
        }
      } else {
        errorMessage.value = e.message ?? 'Network error occurred';
      }
      return false;
    } catch (e) {
      errorMessage.value = e.toString();
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  
  Future<bool> deleteRule({
    required String acno,
    required String ruleId,
  }) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      
      final requestData = {
        'id': int.tryParse(ruleId) ?? 0,
        'acno': acno,
      };

      
      final response = await _apiService.post(ApiConfig.rulesDestroyEndpoint, data: requestData);
      
      
     

      if (response.statusCode == 200) {
        final data = response.data;
        
        if (data['status'] == 1) {
          
          
          await getRules(acno: acno);
          return true;
        } else {
          errorMessage.value = data['message'] ?? 'Failed to destroy rule';
          return false;
        }
      } else {
        final data = response.data;
        errorMessage.value = data['message'] ?? 'Failed to destroy rule';
        return false;
      }
      
    } on DioException catch (e) {
      print('RulesService: Destroy rule DioException: ${e.message}');
      if (e.response != null && e.response!.data != null) {
        if (e.response!.data is Map<String, dynamic>) {
          errorMessage.value = e.response!.data['message'] ?? 
                              e.response!.data['msg'] ?? 
                              e.response!.data['error'] ?? 
                              e.message ?? 'Network error occurred';
        } else if (e.response!.data is String) {
          errorMessage.value = e.response!.data;
        } else {
          errorMessage.value = e.message ?? 'Network error occurred';
        }
      } else {
        errorMessage.value = e.message ?? 'Network error occurred';
      }
      return false;
    } catch (e) {
      print('RulesService: Destroy rule unexpected error: $e');
      errorMessage.value = e.toString();
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  
  void clearError() {
    errorMessage.value = '';
  }

  
  void clearRules() {
    rules.value = [];
  }

  
  Future<List<Map<String, dynamic>>> getKeywords() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      
      final acno = _authService.getCurrentAcno();
      if (acno == null) {
        errorMessage.value = 'User not logged in';
        
        return [];
      }

     
      
      
      final requestData = {
        'acno': acno,
      };

      
      final response = await _apiService.post(ApiConfig.rulesShowKeywordsEndpoint, data: requestData);
      
      if (response.statusCode == 200) {
        final data = response.data;
        
        
        List<Map<String, dynamic>> keywords = [];
        
        if (data['status'] == 1 && data['payload'] != null && data['payload'] is List) {
          final payloadList = data['payload'] as List;
          keywords = payloadList.map((item) => item as Map<String, dynamic>).toList();
        }
        
        return keywords;
      } else {
        final data = response.data;
        errorMessage.value = data['message'] ?? 'Failed to load keywords';
        
        return [];
      }
      
    } on DioException catch (e) {
      if (e.response != null && e.response!.data != null) {
        if (e.response!.data is Map<String, dynamic>) {
          errorMessage.value = e.response!.data['message'] ?? 
                              e.response!.data['msg'] ?? 
                              e.response!.data['error'] ?? 
                              e.message ?? 'Network error occurred';
        } else if (e.response!.data is String) {
          errorMessage.value = e.response!.data;
        } else {
          errorMessage.value = e.message ?? 'Network error occurred';
        }
      } else {
        errorMessage.value = e.message ?? 'Network error occurred';
      }
      return [];
    } catch (e) {
      errorMessage.value = e.toString();
      return [];
    } finally {
      isLoading.value = false;
    }
  }
} 