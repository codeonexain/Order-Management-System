import 'package:dio/dio.dart';
import 'dart:convert';
import '../config/api_config.dart';
import '../models/courier_account.dart';
import '../network/api_service.dart';

class CourierService {
  final ApiService _apiService = ApiService();
  
  CourierService() {
    _apiService.init();
  }

  
  static List<Map<String, dynamic>>? _cachedCouriers;
  static String? _cachedAcno;
  static DateTime? _lastFetchTime;
  static const Duration _cacheValidity = Duration(minutes: 30); 

  
  static void clearCourierCache() {
    _cachedCouriers = null;
    _cachedAcno = null;
    _lastFetchTime = null;
  }

  
  static List<Map<String, dynamic>>? getCachedCouriers(String acno) {
    if (_cachedCouriers != null && 
        _cachedAcno == acno && 
        _lastFetchTime != null &&
        DateTime.now().difference(_lastFetchTime!) < _cacheValidity) {
      return _cachedCouriers;
    }
    return null;
  }

  
  static void setCachedCouriers(String acno, List<Map<String, dynamic>> couriers) {
    _cachedCouriers = couriers;
    _cachedAcno = acno;
    _lastFetchTime = DateTime.now();
  }

  
  static Future<List<Map<String, dynamic>>> preloadCouriers(String acno) async {
    try {
      final courierService = CourierService();
      final couriers = await courierService.getCouriers(acno);
      setCachedCouriers(acno, couriers);
      return couriers;
    } catch (e) {
      
      print('Failed to preload couriers: $e');
      return [];
    }
  }

  Future<List<CourierAccount>> getCourierAccounts(String acno) async {
    final response = await _apiService.post(
      ApiConfig.courierAccountsEndpoint,
      data: {"acno": acno},
    );
    if (response.statusCode == 200) {
      final List payload = response.data;
      return payload.map((e) => CourierAccount.fromJson(e)).toList();
    } else {
      throw Exception('Failed to load courier accounts');
    }
  }

  Future<Map<String, dynamic>> getCourierDetailById(int id, String acno) async {
    try {
      final response = await _apiService.post(
        ApiConfig.courierDetailEndpoint,
        data: {
          "id": id,
          "acno": acno,
        },
      );
      
      if (response.statusCode == 200) {
        
        if (response.data is bool) {
          
          if (response.data == true) {
            throw Exception('API returned success but no data. Please check the API endpoint.');
          } else {
            throw Exception('Failed to retrieve courier details');
          }
        } else if (response.data is List && response.data.isNotEmpty) {
          return response.data[0];
        } else if (response.data is Map) {
          return response.data;
        } else {
          throw Exception('Unexpected response format: ${response.data.runtimeType}');
        }
      } else {
        throw Exception('Failed to load courier details');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 400) {
        throw Exception('Bad request: Invalid data provided');
      } else if (e.response?.statusCode == 403) {
        throw Exception('Forbidden: Access denied or invalid credentials');
      } else if (e.response?.statusCode == 404) {
        throw Exception('Courier not found');
      } else if (e.response?.statusCode == 500) {
        throw Exception('Server error occurred');
      } else {
        throw Exception('Network error: ${e.message}');
      }
    } catch (e) {
      throw Exception('Unexpected error: $e');
    }
  }

  
  Future<Map<String, dynamic>?> getCourierAccountDetail(int id, String acno) async {
    try {
      final response = await _apiService.post(
        ApiConfig.courierAccountsEndpoint, 
        data: {
          "id": id,
          "acno": acno,
        },
      );
      
      if (response.statusCode == 200) {
        if (response.data is List && response.data.isNotEmpty) {
          return response.data[0];
        } else if (response.data is Map) {
          return response.data;
        } else {
         
          return null;
        }
      } else {
        
        return null;
      }
    } catch (e) {
      print('Error in getCourierAccountDetail: $e');
      return null;
    }
  }

  Future<bool> deleteCourier(String id, String acno) async {
    try {
      
      final int courierId = int.parse(id);
      
      final response = await _apiService.post(
        ApiConfig.courierDeleteEndpoint,
        data: {
          "id": courierId,
          "acno": acno,
        },
      );
      
      if (response.statusCode == 200) {
        return true;
      } else {
        throw Exception('Failed to delete courier');
      }
    } on FormatException {
      throw Exception('Invalid courier ID format');
    } on DioException catch (e) {
      if (e.response?.statusCode == 400) {
        throw Exception('Bad request: Invalid data provided');
      } else if (e.response?.statusCode == 403) {
        throw Exception('Forbidden: Access denied or invalid credentials');
      } else if (e.response?.statusCode == 404) {
        throw Exception('Courier not found');
      } else if (e.response?.statusCode == 500) {
        throw Exception('Server error occurred');
      } else {
        throw Exception('Network error: ${e.message}');
      }
    } catch (e) {
      throw Exception('Unexpected error: $e');
    }
  }

  Future<Map<String, dynamic>> updateCourier({
    required String acno,
    required int userId,
    required String id,
    required String courierId,
    required String accountTitle,
    required String accountNo,
    required String accountUser,
    required String accountPassword,
    required String apikey,
    required String status,
    required String isDefault,
  }) async {
    try {
      
      final int courierAccountId = int.parse(id);
      final int courierIdInt = int.parse(courierId);
      
      
      final requestData = {
        "acno": acno,
        "user_id": userId,
        "id": courierAccountId,
        "courier_id": courierIdInt,
        "account_title": accountTitle,
        "account_no": accountNo,
        "account_user": accountUser,
        "account_password": accountPassword,
        "apikey": apikey,
        "status": status,
        "default": isDefault,
      };
      
      
      
      
      final response = await _apiService.post(
        ApiConfig.courierUpdateEndpoint,
        data: requestData,
      );
      
    
      
      if (response.statusCode == 200) {
        // Extract API response message
        final responseData = response.data;
        String message = 'Courier updated successfully';
        bool success = true;
        
        if (responseData is Map) {
          message = responseData['message'] ?? responseData['msg'] ?? responseData['error'] ?? 'Courier updated successfully';
          success = responseData['success'] ?? responseData['status'] == 'success' || responseData['status'] == '1';
        
        } else if (responseData is String) {
          message = responseData;
         
        }
        
        return {
          'success': success,
          'message': message,
        };
      } else {
        // Extract error message from response
        final responseData = response.data;
        String message = 'Failed to update courier';
        
        if (responseData is Map) {
          message = responseData['message'] ?? responseData['msg'] ?? responseData['error'] ?? 'Failed to update courier';
        } else if (responseData is String) {
          message = responseData;
        }
        
        
        
        return {
          'success': false,
          'message': message,
        };
      }
    } on FormatException {
      return {
        'success': false,
        'message': 'Invalid ID format',
      };
    } on DioException catch (e) {
      String message = 'Network error occurred';
      
      if (e.response?.statusCode == 400) {
        // Extract error message from response body
        if (e.response?.data is Map) {
          message = e.response?.data['message'] ?? e.response?.data['msg'] ?? e.response?.data['error'] ?? 'Bad request: Invalid data provided';
        } else if (e.response?.data is String) {
          message = e.response?.data;
        } else {
          message = 'Bad request: Invalid data provided';
        }
      } else if (e.response?.statusCode == 403) {
        if (e.response?.data is Map) {
          message = e.response?.data['message'] ?? e.response?.data['msg'] ?? e.response?.data['error'] ?? 'Access denied';
        } else if (e.response?.data is String) {
          message = e.response?.data;
        } else {
          message = 'Access denied';
        }
      } else if (e.response?.statusCode == 404) {
        if (e.response?.data is Map) {
          message = e.response?.data['message'] ?? e.response?.data['msg'] ?? e.response?.data['error'] ?? 'Courier not found';
        } else if (e.response?.data is String) {
          message = e.response?.data;
        } else {
          message = 'Courier not found';
        }
      } else if (e.response?.statusCode == 500) {
        if (e.response?.data is Map) {
          message = e.response?.data['message'] ?? e.response?.data['msg'] ?? e.response?.data['error'] ?? 'Server error occurred';
        } else if (e.response?.data is String) {
          message = e.response?.data;
        } else {
          message = 'Server error occurred';
        }
      } else {
        message = e.message ?? 'Network error occurred';
      }
      
     
      
      return {
        'success': false,
        'message': message,
      };
    } catch (e) {
      // Handle string exceptions that might contain API response messages
      if (e is String) {
        return {
          'success': false,
          'message': e,
        };
      }
      
      // Handle other types of exceptions
      String errorMessage = e.toString();
      if (e.toString().contains('Invalid Credentials') || e.toString().contains('API Key')) {
        errorMessage = e.toString();
      }
      
      return {
        'success': false,
        'message': errorMessage,
      };
    }
  }

  Future<Map<String, dynamic>> storeCourier({
    required String acno,
    required int userId,
    required String courierId,
    required String accountTitle,
    required String accountNo,
    required String accountUser,
    required String accountPassword,
    required String apikey,
    required String status,
    required String isDefault,
  }) async {
    try {
      
      final int courierIdInt = int.parse(courierId);
      
      final response = await _apiService.post(
        ApiConfig.courierStoreEndpoint,
        data: {
          "acno": acno,
          "user_id": userId,
          "courier_id": courierIdInt,
          "account_title": accountTitle,
          "account_no": accountNo,
          "account_user": accountUser,
          "account_password": accountPassword,
          "apikey": apikey,
          "status": status,
          "default": isDefault,
        },
      );
      
     
      
      if (response.statusCode == 200) {
        // Extract API response message
        final responseData = response.data;
        String message = 'Courier added successfully';
        bool success = true;
        
        if (responseData is Map) {
          message = responseData['message'] ?? responseData['msg'] ?? responseData['error'] ?? 'Courier added successfully';
          success = responseData['success'] ?? responseData['status'] == 'success' || responseData['status'] == '1';
          
        } else if (responseData is String) {
          message = responseData;
          
        }
        
        return {
          'success': success,
          'message': message,
        };
      } else {
        // Extract error message from response
        final responseData = response.data;
        String message = 'Failed to store courier';
        
        if (responseData is Map) {
          message = responseData['message'] ?? responseData['msg'] ?? responseData['error'] ?? 'Failed to store courier';
        } else if (responseData is String) {
          message = responseData;
        }
        
        
        
        return {
          'success': false,
          'message': message,
        };
      }
    } on FormatException {
      return {
        'success': false,
        'message': 'Invalid courier ID format',
      };
    } on DioException catch (e) {
      print('DEBUG: DioException caught - Status: ${e.response?.statusCode}');
     
      
      String message = 'Network error occurred';
      
      if (e.response?.statusCode == 400) {
        // Extract error message from response body
        if (e.response?.data is Map) {
          message = e.response?.data['message'] ?? e.response?.data['msg'] ?? e.response?.data['error'] ?? 'Bad request: Invalid data provided';
        } else if (e.response?.data is String) {
          message = e.response?.data;
        } else {
          message = 'Bad request: Invalid data provided';
        }
      } else if (e.response?.statusCode == 403) {
        if (e.response?.data is Map) {
          message = e.response?.data['message'] ?? e.response?.data['msg'] ?? e.response?.data['error'] ?? 'Access denied';
        } else if (e.response?.data is String) {
          message = e.response?.data;
        } else {
          message = 'Access denied';
        }
      } else if (e.response?.statusCode == 409) {
        if (e.response?.data is Map) {
          message = e.response?.data['message'] ?? e.response?.data['msg'] ?? e.response?.data['error'] ?? 'Courier account already exists';
        } else if (e.response?.data is String) {
          message = e.response?.data;
        } else {
          message = 'Courier account already exists';
        }
      } else if (e.response?.statusCode == 500) {
        if (e.response?.data is Map) {
          message = e.response?.data['message'] ?? e.response?.data['msg'] ?? e.response?.data['error'] ?? 'Server error occurred';
        } else if (e.response?.data is String) {
          message = e.response?.data;
        } else {
          message = 'Server error occurred';
        }
      } else {
        message = e.message ?? 'Network error occurred';
      }
      
    
      
      return {
        'success': false,
        'message': message,
      };
    } catch (e) {
      print('DEBUG: Generic exception caught: $e');
      
      // Handle string exceptions that might contain API response messages
      if (e is String) {
        return {
          'success': false,
          'message': e,
        };
      }
      
      return {
        'success': false,
        'message': e.toString(),
      };
    }
  }

  Future<List<Map<String, dynamic>>> getCouriers(String acno) async {
    
    final cachedCouriers = getCachedCouriers(acno);
    if (cachedCouriers != null) {
      return cachedCouriers;
    }

    try {
      final response = await _apiService.post(
        ApiConfig.courierAccountsEndpoint,
        data: {"acno": acno},
      );
      
      if (response.statusCode == 200) {
        final List payload = response.data;
        final couriers = payload.map((e) => Map<String, dynamic>.from(e)).toList();
        
        
        setCachedCouriers(acno, couriers);
        
        return couriers;
      } else {
        throw Exception('Failed to load couriers');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 400) {
        throw Exception('Bad request: Invalid data provided');
      } else if (e.response?.statusCode == 403) {
        throw Exception('Forbidden: Access denied or invalid credentials');
      } else if (e.response?.statusCode == 500) {
        throw Exception('Server error occurred');
      } else {
        throw Exception('Network error: ${e.message}');
      }
    } catch (e) {
      throw Exception('Unexpected error: $e');
    }
  }

  
  Future<List<Map<String, dynamic>>> getAllAvailableCouriers(String acno) async {
    try {
      final response = await _apiService.post(
        ApiConfig.courierIndexEndpoint,
        data: {"acno": acno},
      );
      
      if (response.statusCode == 200) {
        final List payload = response.data;
        final couriers = payload.map((e) => Map<String, dynamic>.from(e)).toList();
        return couriers;
      } else {
        throw Exception('Failed to load available couriers');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 400) {
        throw Exception('Bad request: Invalid data provided');
      } else if (e.response?.statusCode == 403) {
        throw Exception('Forbidden: Access denied or invalid credentials');
      } else if (e.response?.statusCode == 500) {
        throw Exception('Server error occurred');
      } else {
        throw Exception('Network error: ${e.message}');
      }
    } catch (e) {
      throw Exception('Unexpected error: $e');
    }
  }
} 