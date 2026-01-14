import 'dart:convert';
import '../services/auth_service.dart';
import '../config/api_config.dart';
import 'api_service.dart';
import 'package:get/get.dart';

class OrderService {
  static final ApiService _apiService = ApiService();

  static Future<List<Map<String, dynamic>>> fetchOrders({
    required int startLimit,
    required int endLimit,
    required String acno,
    required String startDate,
    required String endDate,
    String filterOrders = '',
    String? cityId,
    String? statusId, // sub status
    String? parentStatusId, // main status
    String? storeName,
    String? customerCourierId,
    Map<String, dynamic>? extraParams,
  }) async {
    final body = {
      "acno": acno,
      "start_date": startDate,
      "end_date": endDate,
      "start_limit": startLimit,
      "end_limit": endLimit,
      if (filterOrders.isNotEmpty) "filter_orders": filterOrders,
      if (cityId != null && cityId.isNotEmpty) "city_id": cityId,
      if (parentStatusId != null && parentStatusId.isNotEmpty)
        "parent_status_id": parentStatusId
      else if (statusId != null && statusId.isNotEmpty)
        "status_id": statusId,
      if (storeName != null && storeName.isNotEmpty) "store_name": storeName,
      if (customerCourierId != null && customerCourierId.isNotEmpty) "customer_courier_id": customerCourierId,
    };
    // Remove courier_ids if present, always use customer_courier_id
    body.remove('courier_ids');
    
    // Add extraParams after the individual parameters to allow override
    if (extraParams != null) {
      body.addAll(Map<String, Object>.from(extraParams));
    }

    // Remove status_id/status_ids from body if parent_status_id is present
    if (body.containsKey('parent_status_id')) {
      body.remove('status_id');
      body.remove('status_ids');
    }

    // Print only the actual body passed to the order list API, in pretty JSON format
    // ignore: avoid_print
    print('[DEBUG] fetchOrders API body:\n' + const JsonEncoder.withIndent('  ').convert(body));
    
   
   
    
    
    final apiKey = Get.find<AuthService>().currentUser.value?.apiKey;
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('API key is missing. Please log in again.');
    }
    
    try {
      final response = await _apiService.post(
        ApiConfig.orderOrder2Endpoint,
        data: jsonEncode(body),
        headers: ApiConfig.getAuthHeaders(apiKey),
      );
      if (response.statusCode == 200) {
        final responseData = response.data is String ? jsonDecode(response.data) : response.data;
        // If response is a List, return it directly
        if (responseData is List) {
          return List<Map<String, dynamic>>.from(responseData);
        }
        // If response is a Map with 'data' key as List, return that
        if (responseData is Map && responseData['data'] is List) {
          return List<Map<String, dynamic>>.from(responseData['data']);
        }
        throw Exception('Unexpected response format');
      } else {
        throw Exception('Failed to load orders');
      }
    } catch (e) {
      throw Exception('Failed to load orders: $e');
    }
  }

  static Future<Map<String, dynamic>> upsertOrderTags({
    required String acno,
    required int orderId,
    required String tagsCommaSeparated,
    required String type, 
    String checkLimit = 'N',
  }) async {
    
    final apiKey = Get.find<AuthService>().currentUser.value?.apiKey;
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('API key is missing. Please log in again.');
    }

    final List<Map<String, dynamic>> body = [
      {
        'acno': acno,
        'tags': tagsCommaSeparated,
        'order_id': orderId,
        'type': type, 
        'check_limit': checkLimit, 
      }
    ];

    try {
      final response = await _apiService.post(
        ApiConfig.orderTagsEndpoint,
        data: jsonEncode(body),
        headers: ApiConfig.getAuthHeaders(apiKey),
      );

      if (response.statusCode == 200) {
        return response.data is String ? jsonDecode(response.data) : response.data;
      } else {
        throw Exception('Failed to upsert order tags');
      }
    } catch (e) {
      throw Exception('Failed to upsert order tags: $e');
    }
  }
 
  static Future<Map<String, dynamic>> fetchReportSummary({
    required String acno,
    required String startDate,
    required String endDate,
    String module = 'ageing_report',
  }) async {
    final body = {
      "acno": acno,
      "start_date": startDate,
      "end_date": endDate,
      "module": module,
    };
    
    
    final apiKey = Get.find<AuthService>().currentUser.value?.apiKey;
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('API key is missing. Please log in again.');
    }
    
    try {
      final response = await _apiService.post(
        ApiConfig.commonReportSummaryEndpoint,
        data: jsonEncode(body),
        headers: ApiConfig.getAuthHeaders(apiKey),
      );
      
      if (response.statusCode == 200) {
        final data = response.data is String ? jsonDecode(response.data) : response.data;
        if (data['status'] == 1 && data['payload'] != null) {
          return data['payload'] as Map<String, dynamic>;
        } else {
          throw Exception('');
        }
      } else {
        throw Exception('Failed to load report summary');
      }
    } catch (e) {
      throw Exception('Failed to load report summary: $e');
    }
  }

  static Future<List<Map<String, dynamic>>> fetchAgeingReport({
    required String acno,
    required int startLimit,
    required int endLimit,
    required String startDate,
    required String endDate,
    String ageingType = 'order',
    String? filterCourierId,
    String? filterStatusId,
    String? filterDestinationCity,
  }) async {
    final body = {
      "acno": acno,
      "start_limit": startLimit,
      "end_limit": endLimit,
      "start_date": startDate,
      "end_date": endDate,
      "ageing_type": ageingType,
      if (filterCourierId != null) "filter_courier_id": filterCourierId,
      if (filterStatusId != null) "filter_status_id": filterStatusId,
      if (filterDestinationCity != null) "filter_destination_city": filterDestinationCity,
    };
    
    
    final apiKey = Get.find<AuthService>().currentUser.value?.apiKey;
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('API key is missing. Please log in again.');
    }
    
    try {
      final response = await _apiService.post(
        ApiConfig.reportAgeingReportEndpoint,
        data: jsonEncode(body),
        headers: ApiConfig.getAuthHeaders(apiKey),
      );
      
      if (response.statusCode == 200) {
        final data = response.data is String ? jsonDecode(response.data) : response.data;
        if (data is List) {
          return List<Map<String, dynamic>>.from(data);
        } else if (data['payload'] != null && data['payload'] is List) {
          return List<Map<String, dynamic>>.from(data['payload']);
        } else if (data['data'] != null && data['data'] is List) {
          return List<Map<String, dynamic>>.from(data['data']);
        } else {
          return [];
        }
      } else {
        throw Exception('Failed to load ageing report');
      }
    } catch (e) {
      throw Exception('Failed to load ageing report: $e');
    }
  }

  static Future<List<Map<String, dynamic>>> fetchCourierInsights({
    required String acno,
    required int startLimit,
    required int endLimit,
    required String startDate,
    required String endDate,
    String? filterCourierId,
    String? filterStatusId,
    List<String>? filterCities,
    String? filterPaymentStatus,
    String? filterPaymentMethod,
  }) async {
    final body = {
      "acno": acno,
      "start_limit": startLimit,
      "end_limit": endLimit,
      "start_date": startDate,
      "end_date": endDate,
      if (filterCourierId != null) "filter_courier_id": filterCourierId,
      if (filterStatusId != null) "filter_status_id": filterStatusId,
      if (filterCities != null && filterCities.isNotEmpty) "filter_destination_city": "'${filterCities.join("','")}'",
      if (filterPaymentStatus != null) "filter_payment_status": filterPaymentStatus,
      if (filterPaymentMethod != null) "filter_payment_method": filterPaymentMethod,
    };

   
    
    
    final apiKey = Get.find<AuthService>().currentUser.value?.apiKey;
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('API key is missing. Please log in again.');
    }
    
    try {
      final response = await _apiService.post(
        ApiConfig.reportCourierInsightsEndpoint,
        data: jsonEncode(body),
        headers: ApiConfig.getAuthHeaders(apiKey),
      );
      
      if (response.statusCode == 200) {
        final data = response.data is String ? jsonDecode(response.data) : response.data;
        if (data is List) {
          return List<Map<String, dynamic>>.from(data);
        } else if (data['payload'] != null && data['payload'] is List) {
          return List<Map<String, dynamic>>.from(data['payload']);
        } else if (data['data'] != null && data['data'] is List) {
          return List<Map<String, dynamic>>.from(data['data']);
        } else {
          return [];
        }
      } else {
        throw Exception('Failed to load courier insights');
      }
    } catch (e) {
      throw Exception('');
    }
  }

  Future<Map<String, dynamic>?> fetchTrackingDetails({
    required String acno,
    required int orderId,
    required String consignmentNo,
  }) async {
    
    final apiKey = Get.find<AuthService>().currentUser.value?.apiKey;
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('API key is missing. Please log in again.');
    }
    
    try {
      final response = await _apiService.post(
        ApiConfig.shipmentTrackingEndpoint,
        data: {
          'acno': acno,
          'order_id': orderId,
          'consigment_no': consignmentNo,
        },
        headers: ApiConfig.getAuthHeaders(apiKey),
      );
      
      final data = response.data;
      if (data['status'] == 1) {
        return data['payload'];
      } else {
        throw Exception('');
      }
    } catch (e) {
      throw Exception('');
    }
  }
}