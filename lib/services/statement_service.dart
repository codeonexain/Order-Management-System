import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/statement_model.dart';
import '../network/api_service.dart';
import '../services/auth_service.dart';
import '../services/cities_service.dart';
import '../config/api_config.dart';
import 'dart:convert';

class StatementService {
  final ApiService _apiService = ApiService();
  final AuthService _authService = AuthService();

  Future<StatementModel> getStatement({
    required String startDate,
    required String endDate,
    String? acno,
    int? courierId,
    int? customerCourierId,
  }) async {
    try {
      
      final apiKey = await _authService.getApiKey();
      
      
      String accountNumber = acno ?? '';
      if (accountNumber.isEmpty) {
        final user = _authService.currentUser.value;
        if (user?.acno != null && user!.acno.isNotEmpty) {
          accountNumber = user.acno;
        } else {
          
          final prefs = await SharedPreferences.getInstance();
          accountNumber = prefs.getString('acno') ?? '';
        }
      }
      
      
      
      
      if (accountNumber.isEmpty) {
        throw Exception('Account number is required but not available');
      }
      
      
      if (startDate.isEmpty || endDate.isEmpty) {
        throw Exception('Start date and end date are required');
      }
      
      
      final Map<String, dynamic> requestData = {
        'acno': accountNumber,
        'start_date': startDate,
        'end_date': endDate,
      };

      
      if (courierId != null) {
        requestData['courier_id'] = courierId;
      }
      if (customerCourierId != null) {
        requestData['customer_courier_id'] = customerCourierId;
      }

      

      
      final headers = <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };
      if (apiKey.isNotEmpty) {
        headers['Authorization'] = 'Bearer $apiKey';
      }

      

      final response = await _apiService.post(
        ApiConfig.statementEndpoint,
        data: requestData,
        headers: headers,
      );

      

      if (response.statusCode == 200 && response.data['status'] == 1) {
        final payload = response.data['payload'];
        
        
        if (payload is List) {
          return StatementModel.fromApiResponse(
            payload,
            acno: accountNumber,
            startDate: startDate,
            endDate: endDate,
            courierId: courierId,
            customerCourierId: customerCourierId,
          );
        } else if (payload is Map<String, dynamic>) {
          return StatementModel.fromJson(payload);
        } else {
          throw Exception('Unexpected response format');
        }
      } else {
        throw Exception(response.data['message'] ?? 'Failed to load statement data');
      }
    } on DioException catch (e) {
      if (e.response != null && e.response!.data != null) {
        if (e.response!.data is Map<String, dynamic>) {
          final message = e.response!.data['message'] ?? 
                          e.response!.data['msg'] ?? 
                          e.response!.data['error'] ?? 
                          e.message ?? 'Network error occurred';
          throw Exception(message);
        } else if (e.response!.data is String) {
          throw Exception(e.response!.data);
        } else {
          throw Exception(e.message ?? 'Network error occurred');
        }
      } else {
        throw Exception(e.message ?? 'Network error occurred');
      }
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  Future<List<Map<String, dynamic>>> fetchShopNames(String acno) async {
    try {
      final response = await _apiService.post(
        ApiConfig.platformShopNamesEndpoint,
        data: {'acno': acno},
        headers: ApiConfig.defaultHeaders,
      );
      
      if (response.statusCode == 200) {
        final data = response.data;
        if (data is List) {
          return data.cast<Map<String, dynamic>>();
        } else if (data is Map && data['payload'] is List) {
          return (data['payload'] as List).cast<Map<String, dynamic>>();
        } else {
          throw Exception('Unexpected response format');
        }
      } else {
        throw Exception('Failed to load shop names');
      }
    } catch (e) {
      throw Exception('Failed to load shop names: $e');
    }
  }

  Future<List<Map<String, dynamic>>> fetchCityList(String acno) async {
    
    final cachedCities = CitiesService.getCachedCities();
    if (cachedCities != null) {
      return cachedCities;
    }
    
    
    try {
      final response = await _apiService.post(
        ApiConfig.citiesEndpoint,
        data: {'acno': acno},
        headers: ApiConfig.defaultHeaders,
      );
      
      if (response.statusCode == 200) {
        final data = response.data;
        
        if (data is List) {
          return data.cast<Map<String, dynamic>>();
        } else if (data is Map && data['payload'] is List) {
          return (data['payload'] as List).cast<Map<String, dynamic>>();
        } else {
          throw Exception('Unexpected response format');
        }
      } else {
        throw Exception('Failed to load city list');
      }
    } catch (e) {
      throw Exception('Failed to load city list: $e');
    }
  }

  Future<List<Map<String, dynamic>>> fetchBanks(int countryId) async {
    try {
      final response = await _apiService.post(
        ApiConfig.banksEndpoint,
        data: {'country_id': countryId},
        headers: ApiConfig.defaultHeaders,
      );
      
      if (response.statusCode == 200) {
        final data = response.data;
        
        if (data is List) {
          return data.cast<Map<String, dynamic>>();
        } else if (data is Map && data['payload'] is List) {
          return (data['payload'] as List).cast<Map<String, dynamic>>();
        } else {
          throw Exception('Unexpected response format');
        }
      } else {
        throw Exception('Failed to load banks');
      }
    } catch (e) {
      throw Exception('Failed to load banks: $e');
    }
  }

  Future<List<Map<String, dynamic>>> fetchProductSuggestions({
    required String acno,
    required int platformId,
    int? customerPlatformId,
  }) async {
    final Map<String, dynamic> requestBody = {
      'acno': acno,
      'platform_id': platformId,
    };
    
    
    if (platformId == 3 && customerPlatformId != null) {
      requestBody['customer_platform_id'] = customerPlatformId;
    }
    
    try {
      final response = await _apiService.post(
        ApiConfig.productSuggestProductEndpoint,
        data: requestBody,
        headers: ApiConfig.defaultHeaders,
      );
      
      if (response.statusCode == 200) {
        final data = response.data;
        
        if (data is List) {
          return data.cast<Map<String, dynamic>>();
        } else if (data is Map && data['payload'] is List) {
          return (data['payload'] as List).cast<Map<String, dynamic>>();
        } else {
          throw Exception('Unexpected response format');
        }
      } else {
        throw Exception('Failed to load product suggestions');
      }
    } catch (e) {
      throw Exception('Failed to load product suggestions: $e');
    }
  }

  
  Future<StatementModel> getCurrentMonthStatement({
    String? acno,
    int? courierId,
    int? customerCourierId,
  }) async {
    final now = DateTime.now();
    final startDate = DateTime(now.year, now.month, 1).toIso8601String().split('T')[0];
    final endDate = now.toIso8601String().split('T')[0];
    
    return getStatement(
      startDate: startDate,
      endDate: endDate,
      acno: acno,
      courierId: courierId,
      customerCourierId: customerCourierId,
    );
  }

  
  Future<StatementModel> getLast30DaysStatement({
    String? acno,
    int? courierId,
    int? customerCourierId,
  }) async {
    final now = DateTime.now();
    final startDate = now.subtract(const Duration(days: 29)).toIso8601String().split('T')[0];
    final endDate = now.toIso8601String().split('T')[0];
    
    return getStatement(
      startDate: startDate,
      endDate: endDate,
      acno: acno,
      courierId: courierId,
      customerCourierId: customerCourierId,
    );
  }

  
  Future<StatementModel> getCustomDateRangeStatement({
    required DateTime startDate,
    required DateTime endDate,
    String? acno,
    int? courierId,
    int? customerCourierId,
  }) async {
    final startDateStr = startDate.toIso8601String().split('T')[0];
    final endDateStr = endDate.toIso8601String().split('T')[0];
    
    return getStatement(
      startDate: startDateStr,
      endDate: endDateStr,
      acno: acno,
      courierId: courierId,
      customerCourierId: customerCourierId,
    );
  }

  
  Future<StatementModel> getStatementByCourier({
    required int courierId,
    required String startDate,
    required String endDate,
    String? acno,
  }) async {
    return getStatement(
      startDate: startDate,
      endDate: endDate,
      acno: acno,
      courierId: courierId,
    );
  }

  
  Future<StatementModel> getStatementByCustomerCourier({
    required int customerCourierId,
    required String startDate,
    required String endDate,
    String? acno,
  }) async {
    return getStatement(
      startDate: startDate,
      endDate: endDate,
      acno: acno,
      customerCourierId: customerCourierId,
    );
  }
} 