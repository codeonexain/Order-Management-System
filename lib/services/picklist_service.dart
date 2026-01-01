import 'package:dio/dio.dart';
import '../network/api_service.dart';
import '../services/auth_service.dart';
import '../config/api_config.dart';

class PicklistService {
  final ApiService _apiService = ApiService();
  final AuthService _authService = AuthService();

  PicklistService() {
    _apiService.init();
  }

  Future<Map<String, dynamic>?> fetchGeneralSettings({
    required String acno,
  }) async {
    try {
      final apiKey = await _authService.getApiKey();

      final Map<String, dynamic> requestData = {
        'acno': acno,
      };

      final headers = <String, String>{};
      if (apiKey.isNotEmpty) {
        headers['Authorization'] = 'Bearer $apiKey';
      }

      final response = await _apiService.post(
        ApiConfig.pickListShowManageEndpoint,
        data: requestData,
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map<String, dynamic>) {
          if (data['status'] == 1 || data['success'] == true) {
            final payload = data['payload'] ?? data['data'];
            if (payload is Map<String, dynamic>) {
              return Map<String, dynamic>.from(payload);
            }
            return null;
          }
          // If API returns status != 1, treat as no settings configured yet
          return null;
        } else {
          throw Exception('Unexpected response format');
        }
      } else {
        throw Exception('Failed to load picklist settings');
      }
    } on DioException catch (e) {
      if (e.response != null && e.response!.data != null) {
        final resp = e.response!.data;
        if (resp is Map<String, dynamic>) {
          final message = resp['message'] ??
              resp['msg'] ??
              resp['error'] ??
              e.message ??
              'Network error occurred';
          throw Exception(message);
        } else if (resp is String) {
          throw Exception(resp);
        }
      }
      throw Exception(e.message ?? 'Network error occurred');
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  Future<List<Map<String, dynamic>>> getPicklists({
    required String acno,
    required String startDate,
    required String endDate,
  }) async {
    try {
      final apiKey = await _authService.getApiKey();

      final Map<String, dynamic> requestData = {
        'acno': acno,
        'start_date': startDate,
        'end_date': endDate,
      };

      final headers = <String, String>{};
      if (apiKey.isNotEmpty) {
        headers['Authorization'] = 'Bearer $apiKey';
      }

      final response = await _apiService.post(
        ApiConfig.pickListEndpoint,
        data: requestData,
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map<String, dynamic>) {
          if (data['status'] == 1 || data['success'] == true) {
            final payload = data['payload'] ?? data['data'] ?? [];
            if (payload is List) {
              return payload
                  .whereType<Map<String, dynamic>>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList();
            }
          }
          throw Exception(data['message'] ?? 'Failed to load picklists');
        } else if (data is List) {
          return data
              .whereType<Map<String, dynamic>>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        } else {
          throw Exception('Unexpected response format');
        }
      } else {
        throw Exception('Failed to load picklists');
      }
    } on DioException catch (e) {
      if (e.response != null && e.response!.data != null) {
        final resp = e.response!.data;
        if (resp is Map<String, dynamic>) {
          final message = resp['message'] ??
              resp['msg'] ??
              resp['error'] ??
              e.message ??
              'Network error occurred';
          throw Exception(message);
        } else if (resp is String) {
          throw Exception(resp);
        }
      }
      throw Exception(e.message ?? 'Network error occurred');
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  Future<void> deletePicklist({
    required String acno,
    required int picklistId,
  }) async {
    try {
      final apiKey = await _authService.getApiKey();

      final Map<String, dynamic> requestData = {
        'acno': acno,
        'picklist_id': picklistId,
      };

      final headers = <String, String>{};
      if (apiKey.isNotEmpty) {
        headers['Authorization'] = 'Bearer $apiKey';
      }

      final response = await _apiService.post(
        ApiConfig.pickListDeleteEndpoint,
        data: requestData,
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map<String, dynamic>) {
          if (data['status'] == 1 || data['success'] == true) {
            return;
          }
          throw Exception(data['message'] ?? data['error'] ?? 'Failed to delete picklist');
        } else {
          throw Exception('Unexpected response format');
        }
      } else {
        throw Exception('Failed to delete picklist');
      }
    } on DioException catch (e) {
      if (e.response != null && e.response!.data != null) {
        final resp = e.response!.data;
        if (resp is Map<String, dynamic>) {
          final message = resp['message'] ??
              resp['msg'] ??
              resp['error'] ??
              e.message ??
              'Network error occurred';
          throw Exception(message);
        } else if (resp is String) {
          throw Exception(resp);
        }
      }
      throw Exception(e.message ?? 'Network error occurred');
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  Future<void> saveGeneralSettings({
    required String acno,
    required String picklistType,
    required String showProducts,
    required int skuOnPrint,
    required int printTypeOptions,
    required int printType,
    int? id,
  }) async {
    try {
      final apiKey = await _authService.getApiKey();

      final Map<String, dynamic> requestData = {
        'acno': acno,
        'picklist_type': picklistType,
        'show_products': showProducts,
        'sku_on_print': skuOnPrint,
        'print_type_options': printTypeOptions,
        'print_type': printType,
      };

      if (id != null) {
        requestData['id'] = id;
      }

      final headers = <String, String>{};
      if (apiKey.isNotEmpty) {
        headers['Authorization'] = 'Bearer $apiKey';
      }

      final response = await _apiService.post(
        ApiConfig.pickListGeneralSettingsEndpoint,
        data: requestData,
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map<String, dynamic>) {
          if (data['status'] == 1 || data['success'] == true) {
            return;
          }
          throw Exception(data['message'] ?? data['error'] ?? 'Failed to save picklist settings');
        } else {
          throw Exception('Unexpected response format');
        }
      } else {
        throw Exception('Failed to save picklist settings');
      }
    } on DioException catch (e) {
      if (e.response != null && e.response!.data != null) {
        final resp = e.response!.data;
        if (resp is Map<String, dynamic>) {
          final message = resp['message'] ??
              resp['msg'] ??
              resp['error'] ??
              e.message ??
              'Network error occurred';
          throw Exception(message);
        } else if (resp is String) {
          throw Exception(resp);
        }
      }
      throw Exception(e.message ?? 'Network error occurred');
    } catch (e) {
      throw Exception(e.toString());
    }
  }
}
