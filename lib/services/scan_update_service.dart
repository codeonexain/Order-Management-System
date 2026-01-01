import 'package:dio/dio.dart';

import '../config/api_config.dart';
import '../network/api_service.dart';
import '../services/auth_service.dart';

class ScanUpdateService {
  final ApiService _apiService = ApiService();
  final AuthService _authService = AuthService();

  ScanUpdateService() {
    _apiService.init();
  }

  /// Fetch Scan & Update settings for the given account.
  ///
  /// Request body:
  ///   { "acno": "OR-00009" }
  ///
  /// Expected response shape:
  /// {
  ///   "status": 1,
  ///   "message": "Success",
  ///   "payload": [
  ///     { "id": "12", "status_id": "29", "tags": "return received" },
  ///     { "id": "63", "status_id": "8",  "tags": "order packed" }
  ///   ]
  /// }
  Future<List<Map<String, dynamic>>> fetchScanUpdateSettings({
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
        ApiConfig.settingsScanUpdateGetEndpoint,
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
            return <Map<String, dynamic>>[];
          }
          throw Exception(data['message'] ?? data['error'] ?? 'Failed to load scan & update settings');
        } else {
          throw Exception('Unexpected response format');
        }
      } else {
        throw Exception('Failed to load scan & update settings');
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

  /// Update Scan & Update settings for the given account.
  ///
  /// Body shape:
  /// {
  ///   "acno": "OR-00009",
  ///   "details": {
  ///     "status_values": ["29", "8"],
  ///     "tags_values": ["return received", "order packed"],
  ///     "scanupdate_id": ["12", "63"]
  ///   }
  /// }
  Future<void> updateScanUpdateSettings({
    required String acno,
    required List<String> statusValues,
    required List<String> tagsValues,
    required List<String> scanupdateIds,
  }) async {
    try {
      final apiKey = await _authService.getApiKey();

      final Map<String, dynamic> requestData = {
        'acno': acno,
        'details': {
          'status_values': statusValues,
          'tags_values': tagsValues,
          'scanupdate_id': scanupdateIds,
        },
      };

      final headers = <String, String>{};
      if (apiKey.isNotEmpty) {
        headers['Authorization'] = 'Bearer $apiKey';
      }

      final response = await _apiService.post(
        ApiConfig.settingsScanUpdateEditEndpoint,
        data: requestData,
        headers: headers,
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to update scan & update settings');
      }

      final data = response.data;
      if (data is Map<String, dynamic>) {
        if (data['status'] != 1 && data['success'] != true) {
          throw Exception(data['message'] ?? data['error'] ?? 'Failed to update scan & update settings');
        }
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

  /// Add new Scan & Update settings for the given account.
  ///
  /// Uses the same body shape as update:
  /// {
  ///   "acno": "OR-00009",
  ///   "details": {
  ///     "status_values": ["29", "8"],
  ///     "tags_values": ["return received", "order packed"],
  ///     "scanupdate_id": ["12", "63"]
  ///   }
  /// }
  Future<void> addScanUpdateSettings({
    required String acno,
    required List<String> statusValues,
    required List<String> tagsValues,
    required List<String> scanupdateIds,
  }) async {
    try {
      final apiKey = await _authService.getApiKey();

      final Map<String, dynamic> requestData = {
        'acno': acno,
        'details': {
          'status_values': statusValues,
          'tags_values': tagsValues,
          'scanupdate_id': scanupdateIds,
        },
      };

      final headers = <String, String>{};
      if (apiKey.isNotEmpty) {
        headers['Authorization'] = 'Bearer $apiKey';
      }

      final response = await _apiService.post(
        ApiConfig.settingsScanUpdateAddEndpoint,
        data: requestData,
        headers: headers,
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to add scan & update settings');
      }

      final data = response.data;
      if (data is Map<String, dynamic>) {
        if (data['status'] != 1 && data['success'] != true) {
          throw Exception(data['message'] ?? data['error'] ?? 'Failed to add scan & update settings');
        }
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
