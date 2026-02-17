import 'package:dio/dio.dart';
import '../models/courier_performance_model.dart';
import '../network/api_service.dart';
import '../config/api_config.dart';

class CourierPerformanceService {
  final ApiService _apiService = ApiService();

  CourierPerformanceService() {
    _apiService.init();
  }

  Future<CourierPerformanceModel?> getCourierPerformance({
    required String acno,
    required String startDate,
    required String endDate,
    String? courierId,
    String? customerCourierId,
  }) async {
    try {
      final body = {'acno': acno, 'start_date': startDate, 'end_date': endDate};
      if (customerCourierId != null && customerCourierId.isNotEmpty) {
        body['filter_courier_id'] = customerCourierId;
      }

      final response = await _apiService
          .post(ApiConfig.courierPerformanceEndpoint, data: body)
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        if (data is Map<String, dynamic>) {
          return CourierPerformanceModel.fromJson(data);
        } else if (data is List &&
            data.isNotEmpty &&
            data.first is Map<String, dynamic>) {
          return CourierPerformanceModel.fromJson(
            data.first as Map<String, dynamic>,
          );
        } else {
          print(
            'Unexpected courier performance response shape: ${data.runtimeType}',
          );
          return null;
        }
      } else {}
      return null;
    } on DioException catch (e) {
      print('');
      if (e.response != null) {}
      return null;
    } catch (e, stack) {
      print('General Exception: $e');
      print('Stack trace: $stack');
      return null;
    }
  }
}
