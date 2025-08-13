import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/help_video_model.dart';
import '../network/api_service.dart';
import '../services/auth_service.dart';
import '../config/api_config.dart';

class HelpVideoService {
  final ApiService _apiService = ApiService();
  final AuthService _authService = AuthService();

  HelpVideoService() {
    _apiService.init();
  }

  Future<List<HelpVideoModel>> getHelpVideos({
    String? searchQuery,
    String? type,
    String? status,
    int page = 1,
    int limit = 20,
    String? sortBy,
    String? sortOrder,
  }) async {
    try {
      
      final apiKey = await _authService.getApiKey();
      
      
      String acno = '';
      final user = _authService.currentUser.value;
      if (user?.acno != null && user!.acno.isNotEmpty) {
        acno = user.acno;
      } else {
        
        final prefs = await SharedPreferences.getInstance();
        acno = prefs.getString('acno') ?? '';
      }
      
      
      
      
      if (acno.isEmpty) {
        throw Exception('Account number is required but not available');
      }
      
      
      final Map<String, dynamic> requestData = {
        'acno': acno,
      };

      
      
      if (searchQuery != null && searchQuery.isNotEmpty) {
        requestData['search'] = searchQuery;
      }
      if (type != null && type.isNotEmpty) {
        requestData['type'] = type;
      }
      if (status != null && status.isNotEmpty) {
        requestData['status'] = status;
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

      
      final headers = <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };
      if (apiKey.isNotEmpty) {
        headers['Authorization'] = 'Bearer $apiKey';
      }

      

      final response = await _apiService.post(
        ApiConfig.helpVideosEndpoint,
        data: requestData,
        headers: headers,
      );

    
      
      if (response.statusCode == 200 && response.data['status'] == 1) {
        final List payload = response.data['payload'];
        
        return payload.map((e) => HelpVideoModel.fromJson(e)).toList();
      } else {
        throw Exception(response.data['message'] ?? 'Failed to load help videos');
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

  Future<HelpVideoModel?> getHelpVideoById(String id) async {
    try {
      final apiKey = await _authService.getApiKey();
      
      final headers = <String, String>{};
      if (apiKey.isNotEmpty) {
        headers['Authorization'] = 'Bearer $apiKey';
      }

      final response = await _apiService.get('${ApiConfig.helpVideoDetailEndpoint}/$id');

      if (response.statusCode == 200 && response.data['status'] == 1) {
        return HelpVideoModel.fromJson(response.data['payload']);
      } else {
        throw Exception(response.data['message'] ?? 'Failed to load help video');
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

  Future<List<HelpVideoModel>> getHelpVideosByType(String type) async {
    return getHelpVideos(type: type);
  }

  Future<List<HelpVideoModel>> searchHelpVideos(String query) async {
    return getHelpVideos(searchQuery: query);
  }

  Future<List<HelpVideoModel>> getActiveHelpVideos() async {
    return getHelpVideos(status: 'active');
  }
} 