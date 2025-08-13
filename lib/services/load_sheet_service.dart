import 'package:dio/dio.dart';
import '../models/load_sheet_model.dart';
import '../models/load_sheet_detail_model.dart';
import '../network/api_service.dart';
import '../services/auth_service.dart';
import '../config/api_config.dart';

class LoadSheetService {
  final ApiService _apiService = ApiService();
  final AuthService _authService = AuthService();

  LoadSheetService() {
    _apiService.init();
  }

  Future<List<LoadSheetModel>> getLoadSheets({
    String? acno,
    String? startDate,
    String? endDate,
    int? courierId,
    int? customerCourierId,
    int page = 1,
    int limit = 20,
    String? sortBy,
    String? sortOrder,
  }) async {
    try {
      
      final apiKey = await _authService.getApiKey();
      
      
      final Map<String, dynamic> requestData = {
        'acno': acno ?? '',
      };

      
      if (startDate != null && startDate.isNotEmpty) {
        requestData['start_date'] = startDate;
      }
      if (endDate != null && endDate.isNotEmpty) {
        requestData['end_date'] = endDate;
      }

      
      if (courierId != null) {
        requestData['courier_id'] = courierId;
      }
      if (customerCourierId != null) {
        requestData['customer_courier_id'] = customerCourierId;
      }
      if (page > 1) {
        requestData['page'] = page;
      }
      if (limit != 20) {
        requestData['limit'] = limit;
      }
      if (sortBy != null && sortBy.isNotEmpty) {
        requestData['sort_by'] = sortBy;
      }
      if (sortOrder != null && sortOrder.isNotEmpty) {
        requestData['sort_order'] = sortOrder;
      }

      
      final headers = <String, String>{};
      if (apiKey.isNotEmpty) {
        headers['Authorization'] = 'Bearer $apiKey';
      }

      final response = await _apiService.post(
        ApiConfig.loadSheetEndpoint,
        data: requestData,
        headers: headers,
      );

      if (response.statusCode == 200 && response.data['status'] == 1) {
        final List payload = response.data['payload'];
        return payload.map((e) => LoadSheetModel.fromJson(e)).toList();
      } else {
        throw Exception(response.data['message'] ?? 'Failed to load sheets');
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

  Future<LoadSheetModel?> getLoadSheetById(String id, {String? acno}) async {
    try {
      final apiKey = await _authService.getApiKey();
      
      final headers = <String, String>{};
      if (apiKey.isNotEmpty) {
        headers['Authorization'] = 'Bearer $apiKey';
      }

      final response = await _apiService.post(
        '${ApiConfig.loadSheetEndpoint}/$id',
        data: {
          'acno': acno ?? '',
        },
        headers: headers,
      );

      if (response.statusCode == 200 && response.data['status'] == 1) {
        return LoadSheetModel.fromJson(response.data['payload']);
      } else {
        throw Exception(response.data['message'] ?? 'Failed to load sheet details');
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

  Future<List<LoadSheetDetailModel>> getLoadSheetDetails({
    required String sheetNo,
    String? acno,
  }) async {
    try {
      
      final apiKey = await _authService.getApiKey();
      
      
      final headers = <String, String>{};
      if (apiKey.isNotEmpty) {
        headers['Authorization'] = 'Bearer $apiKey';
      }

      final requestData = {
        'sheet_no': int.tryParse(sheetNo) ?? 0, 
        if (acno != null && acno.isNotEmpty) 'acno': acno,
      };

      

      final response = await _apiService.post(
        ApiConfig.loadSheetSingleEndpoint,
        data: requestData,
        headers: headers,
      );

      

      if (response.statusCode == 200 && response.data['status'] == 1) {
        final List payload = response.data['payload'];
        return payload.map((e) => LoadSheetDetailModel.fromJson(e)).toList();
      } else {
        throw Exception(response.data['message'] ?? 'Failed to load sheet details');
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

  
  Future<List<LoadSheetModel>> getLoadSheetsByDateRange(
    String startDate, 
    String endDate, {
    String? acno,
    int? courierId,
    int? customerCourierId,
  }) async {
    return getLoadSheets(
      acno: acno,
      startDate: startDate,
      endDate: endDate,
      courierId: courierId,
      customerCourierId: customerCourierId,
    );
  }

  Future<List<LoadSheetModel>> getLoadSheetsByCourier(
    int courierId, {
    String? acno,
    String? startDate,
    String? endDate,
  }) async {
    return getLoadSheets(
      acno: acno,
      startDate: startDate,
      endDate: endDate,
      courierId: courierId,
    );
  }

  Future<List<LoadSheetModel>> getLoadSheetsByCustomerCourier(
    int customerCourierId, {
    String? acno,
    String? startDate,
    String? endDate,
  }) async {
    return getLoadSheets(
      acno: acno,
      startDate: startDate,
      endDate: endDate,
      customerCourierId: customerCourierId,
    );
  }

  Future<List<LoadSheetModel>> getRecentLoadSheets({
    String? acno,
    int days = 7,
  }) async {
    final now = DateTime.now();
    final startDate = now.subtract(Duration(days: days)).toIso8601String().split('T')[0];
    final endDate = now.toIso8601String().split('T')[0];
    
    return getLoadSheets(
      acno: acno,
      startDate: startDate,
      endDate: endDate,
    );
  }

  Future<List<LoadSheetModel>> getTodayLoadSheets({String? acno}) async {
    final today = DateTime.now().toIso8601String().split('T')[0];
    return getLoadSheets(
      acno: acno,
      startDate: today,
      endDate: today,
    );
  }

  Future<bool> deleteLoadSheet({
    required int orderId,
    required String consignmentNo,
    String? acno,
  }) async {
    try {
    
      
      
      final apiKey = await _authService.getApiKey();
      
      
      
      final headers = <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };
      if (apiKey.isNotEmpty) {
        headers['Authorization'] = 'Bearer $apiKey';
        
      } else {
        
      }

      
      final requestData = {
        'order_ids': [orderId.toString()], 
        'consignment_nos': [consignmentNo], 
        if (acno != null && acno.isNotEmpty) 'acno': acno,
      };
      
      
      
      final response = await _apiService.post(
        ApiConfig.loadSheetDeleteEndpoint,
        data: requestData,
        headers: headers,
      );

      

      if (response.statusCode == 200) {
        
        if (response.data['status'] == 1 || response.data['success'] == true) {
         
          return true;
        } else {
          final errorMessage = response.data['message'] ?? 'Failed to delete load sheet';
         
          throw Exception(errorMessage);
        }
      } else {
       
        throw Exception('Failed to delete load sheet');
      }
    } on DioException catch (e) {
      
      print('DioException response headers: ${e.response?.headers}');
      
      
      if (e.response?.statusCode == 403 && e.response?.data != null) {
        final responseData = e.response!.data;
        if (responseData['message'] != null) {
          throw Exception(responseData['message']);
        }
      }
      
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
      print('Unexpected error: $e');
      throw Exception(e.toString());
    }
  }
} 