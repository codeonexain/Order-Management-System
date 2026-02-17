import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/dashboard_reporting_model.dart';
import '../models/courier_model.dart';
import '../network/api_service.dart';
import '../services/auth_service.dart';
import '../config/api_config.dart';
import 'dart:convert'; 

class DashboardService {
  final ApiService _apiService = ApiService();
  final AuthService _authService = AuthService();

  DashboardService() {
    _apiService.init();
  }

  
  String _formatDateToISO(DateTime date) {
    String year = date.year.toString();
    String month = date.month.toString().padLeft(2, '0');
    String day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  Future<DashboardReportingModel> getDashboardReporting({
    required String startDate,
    required String endDate,
    String? acno,
  }) async {
    try {
      
      final formattedStartDate = _validateAndFormatDate(startDate);
      final formattedEndDate = _validateAndFormatDate(endDate);
      
     
      
      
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
      
      
      if (formattedStartDate.isEmpty || formattedEndDate.isEmpty) {
        throw Exception('Start date and end date are required');
      }
      
      
      final Map<String, dynamic> requestData = {
        'acno': accountNumber,
        'start_date': formattedStartDate,
        'end_date': formattedEndDate,
      };

      

      
      final headers = <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };
      if (apiKey.isNotEmpty) {
        headers['Authorization'] = 'Bearer $apiKey';
      }

      

      final response = await _apiService.post(
        ApiConfig.dashboardEndpoint,
        data: requestData,
        headers: headers,
      );

    

      if (response.statusCode == 200 && response.data['status'] == 1) {
        final payload = response.data['payload'];
        print('DEBUG: Payload type: \'${payload.runtimeType}\'');
        print('DEBUG: Payload value: $payload');
        DashboardReportingModel dashboardData;
        if (payload is List && payload.isNotEmpty) {
          if (payload.first is Map<String, dynamic>) {
            dashboardData = DashboardReportingModel.fromJson(payload.first);
          } else {
            throw Exception('Payload list does not contain valid map data');
          }
        } else if (payload is Map<String, dynamic>) {
          dashboardData = DashboardReportingModel.fromJson(payload);
        } else {
          throw Exception('Unexpected payload format');
        }

        if (dashboardData.acno.isNotEmpty) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('acno', dashboardData.acno);
        }
        return dashboardData;
      } else {
        throw Exception('No data found');
      }
    } on DioException catch (e) {
      String errorMessage = 'Network error occurred';
      if (e.response?.data != null) {
        if (e.response!.data is Map<String, dynamic>) {
          errorMessage = e.response!.data['message'] ?? 
                        e.response!.data['msg'] ?? 
                        e.response!.data['error'] ?? 
                        errorMessage;
        } else if (e.response!.data is String) {
          errorMessage = e.response!.data;
        }
      } else if (e.message != null) {
        errorMessage = e.message!;
      }
      throw Exception(errorMessage);
    } catch (e) {
      String errorMessage = e.toString();
      if (e is String) {
        errorMessage = e;
      } else if (e.toString().contains('Invalid Credentials') || e.toString().contains('API Key')) {
        errorMessage = e.toString();
      }
      throw Exception(errorMessage);
    }
  }

  Future<CourierPaymentResponse> getCourierPaymentData({
    required String startDate,
    required String endDate,
    String? acno,
  }) async {
    try {
      final response = await _apiService.post(
        ApiConfig.courierPaymentEndpoint,
        data: {
          "start_date": startDate,
          "end_date": endDate,
          if (acno != null) "acno": acno,
        },
      );

      if (response.statusCode == 200) {
        final data = response.data is String ? jsonDecode(response.data) : response.data;
        
        final courierResponse = CourierPaymentResponse.fromJson(data);
        return courierResponse;
      } else {
        throw Exception('No data found');
      }
    } on DioException catch (e) {
      print('DioException in getCourierPaymentData: ${e.message}');
      String errorMessage = 'Network error occurred';
      if (e.response?.data != null) {
        if (e.response!.data is Map<String, dynamic>) {
          errorMessage = e.response!.data['message'] ?? 
                        e.response!.data['msg'] ?? 
                        e.response!.data['error'] ?? 
                        errorMessage;
        } else if (e.response!.data is String) {
          errorMessage = e.response!.data;
        }
      } else if (e.message != null) {
        errorMessage = e.message!;
      }
      throw Exception(errorMessage);
    } catch (e) {
      print('Exception in getCourierPaymentData: $e');
      String errorMessage = e.toString();
      if (e is String) {
        errorMessage = e;
      } else if (e.toString().contains('Invalid Credentials') || e.toString().contains('API Key')) {
        errorMessage = e.toString();
      }
      throw Exception(errorMessage);
    }
  }

  
  String _validateAndFormatDate(String dateStr) {
    try {
      
      if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(dateStr)) {
        return dateStr;
      }
      
      
      if (RegExp(r'^\d{1,2}-\d{1,2}-\d{4}$').hasMatch(dateStr)) {
        final parts = dateStr.split('-');
        final day = parts[0].padLeft(2, '0');
        final month = parts[1].padLeft(2, '0');
        final year = parts[2];
        return '$year-$month-$day';
      }
      
      
      final date = DateTime.parse(dateStr);
      return _formatDateToISO(date);
    } catch (_) {
      
      return dateStr;
    }
  }

  
  Future<DashboardReportingModel> getCurrentWeekReporting({String? acno}) async {
    final now = DateTime.now();
    final startDate = _formatDateToISO(now.subtract(const Duration(days: 6)));
    final endDate = _formatDateToISO(now);
    
    return getDashboardReporting(
      startDate: startDate,
      endDate: endDate,
      acno: acno,
    );
  }

  
  Future<DashboardReportingModel> getCurrentMonthReporting({String? acno}) async {
    final now = DateTime.now();
    final startDate = _formatDateToISO(DateTime(now.year, now.month, 1));
    final endDate = _formatDateToISO(now);
    
    return getDashboardReporting(
      startDate: startDate,
      endDate: endDate,
      acno: acno,
    );
  }

  
  Future<DashboardReportingModel> getCustomDateRangeReporting({
    required DateTime startDate,
    required DateTime endDate,
    String? acno,
  }) async {
    final startDateStr = _formatDateToISO(startDate);
    final endDateStr = _formatDateToISO(endDate);
    
    return getDashboardReporting(
      startDate: startDateStr,
      endDate: endDateStr,
      acno: acno,
    );
  }
} 