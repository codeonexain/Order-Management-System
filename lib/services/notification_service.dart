import 'package:dio/dio.dart';
import '../models/notification_model.dart';
import '../network/api_service.dart';
import '../services/auth_service.dart';
import '../config/api_config.dart';

class NotificationService {
  final ApiService _apiService = ApiService();
  final AuthService _authService = AuthService();

  NotificationService() {
    _apiService.init();
  }

  Future<List<NotificationModel>> getNotifications({
    String? acno,
    String? searchQuery,
    String? status,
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

      
      if (searchQuery != null && searchQuery.isNotEmpty) {
        requestData['search'] = searchQuery;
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

      
      final headers = <String, String>{};
      if (apiKey.isNotEmpty) {
        headers['Authorization'] = 'Bearer $apiKey';
      }

      final response = await _apiService.post(
        ApiConfig.notificationsEndpoint,
        data: requestData,
        headers: headers,
      );
      
      if (response.statusCode == 200) {
        final List payload = response.data;
        List<NotificationModel> notifications = [];
        
        
        
        
        for (var notificationData in payload) {
          try {
            
            
            
            final basicNotification = NotificationModel.fromJson(notificationData);
            
            

            
            
            final detailedNotification = await getNotification(
              int.tryParse(basicNotification.id) ?? 0, 
              acno ?? ''
            );
            

            
            notifications.add(detailedNotification);
          } catch (e) {
            
            print('Detailed fetch failed for notification, using basic data: $e');
            notifications.add(NotificationModel.fromJson(notificationData));
          }
        }
        
        return notifications;
      } else {
        throw Exception('Failed to load notifications');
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

  Future<NotificationModel> getNotification(int id, String acno) async {
    try {
      
      final apiKey = await _authService.getApiKey();
      
      
      final headers = <String, String>{};
      if (apiKey.isNotEmpty) {
        headers['Authorization'] = 'Bearer $apiKey';
      }

      final response = await _apiService.post(
        ApiConfig.notificationDetailEndpoint,
        data: {
          "id": id,
          "acno": acno,
        },
        headers: headers,
      );
      
      if (response.statusCode == 200) {
        
        
        
        final notification = NotificationModel.fromJson(response.data);
        
        

        
        return notification;
      } else {
        throw Exception('Failed to get notification');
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

  Future<Map<String, dynamic>> createNotification({
    required String acno,
    required String message,
    required int statusId,
    required String subject,
    required String isEmail,
    required String isWhatsapp,
    required String isSms,
    required String status,
  }) async {
    try {
      
      final apiKey = await _authService.getApiKey();
      
      
      final headers = <String, String>{};
      if (apiKey.isNotEmpty) {
        headers['Authorization'] = 'Bearer $apiKey';
      }

      
      final requestBody = {
        "acno": acno,
        "message": message,
        "status_id": statusId,
        "subject": subject,
        "is_email": isEmail,
        "is_whatsapp": isWhatsapp,
        "is_sms": isSms,
        "status": status,
      };

      
      

      final response = await _apiService.post(
        ApiConfig.notificationCreateEndpoint,
        data: requestBody,
        headers: headers,
      );
      
      if (response.statusCode == 200) {
        
        if (response.data['status'] == 1 || response.data['success'] == true) {
          return {
            'success': true,
            'message': response.data['message'] ?? 'Notification created successfully!'
          };
        } else {
          return {
            'success': false,
            'message': response.data['message'] ?? 'Failed to create notification'
          };
        }
      } else {
        return {
          'success': false,
          'message': response.data['message'] ?? 'Failed to create notification'
        };
      }
    } on DioException catch (e) {
      
      String errorMessage = '';
      if (e.response?.data != null && e.response?.data['message'] != null) {
        errorMessage = e.response?.data['message'];
      } else if (e.message != null && e.message!.isNotEmpty) {
        errorMessage = e.message!;
      } else {
        errorMessage = 'Connection failed';
      }
      return {
        'success': false,
        'message': errorMessage
      };
    } catch (e) {
      return {
        'success': false,
        'message': e.toString()
      };
    }
  }

  Future<Map<String, dynamic>> editNotification({
    required int id,
    required String acno,
    required String message,
    required int statusId,
    required String subject,
    required String isEmail,
    required String isWhatsapp,
    required String isSms,
    required String status,
  }) async {
    try {
      
      final apiKey = await _authService.getApiKey();
      
      
      final headers = <String, String>{};
      if (apiKey.isNotEmpty) {
        headers['Authorization'] = 'Bearer $apiKey';
      }

      
      final requestBody = {
        "id": id,
        "acno": acno,
        "message": message,
        "status_id": statusId,
        "subject": subject,
        "is_email": isEmail,
        "is_whatsapp": isWhatsapp,
        "is_sms": isSms,
        "status": status,
      };

      
     

      final response = await _apiService.post(
        ApiConfig.notificationEditEndpoint,
        data: requestBody,
        headers: headers,
      );
      
      if (response.statusCode == 200) {
        
        if (response.data['status'] == 1 || response.data['success'] == true) {
          return {
            'success': true,
            'message': response.data['message'] ?? 'Notification updated successfully!'
          };
        } else {
          return {
            'success': false,
            'message': response.data['message'] ?? 'Failed to edit notification'
          };
        }
      } else {
        return {
          'success': false,
          'message': response.data['message'] ?? 'Failed to edit notification'
        };
      }
    } on DioException catch (e) {
      
      String errorMessage = '';
      if (e.response?.data != null && e.response?.data['message'] != null) {
        errorMessage = e.response?.data['message'];
      } else if (e.message != null && e.message!.isNotEmpty) {
        errorMessage = e.message!;
      } else {
        errorMessage = 'Connection failed';
      }
      return {
        'success': false,
        'message': errorMessage
      };
    } catch (e) {
      return {
        'success': false,
        'message': e.toString()
      };
    }
  }

  Future<Map<String, dynamic>> deleteNotification(int id, String acno) async {
    try {
      
      final apiKey = await _authService.getApiKey();
      
      
      final headers = <String, String>{};
      if (apiKey.isNotEmpty) {
        headers['Authorization'] = 'Bearer $apiKey';
      }

      final response = await _apiService.post(
        ApiConfig.notificationDeleteEndpoint,
        data: {
          "id": id,
          "acno": acno,
        },
        headers: headers,
      );
      
      if (response.statusCode == 200) {
        
        if (response.data['status'] == 1 || response.data['success'] == true) {
          return {
            'success': true,
            'message': response.data['message'] ?? 'Notification deleted successfully!'
          };
        } else {
          return {
            'success': false,
            'message': response.data['message'] ?? 'Failed to delete notification'
          };
        }
      } else {
        return {
          'success': false,
          'message': response.data['message'] ?? 'Failed to delete notification'
        };
      }
    } on DioException catch (e) {
      
      String errorMessage = '';
      if (e.response?.data != null && e.response?.data['message'] != null) {
        errorMessage = e.response?.data['message'];
      } else if (e.message != null && e.message!.isNotEmpty) {
        errorMessage = e.message!;
      } else {
        errorMessage = 'Connection failed';
      }
      return {
        'success': false,
        'message': errorMessage
      };
    } catch (e) {
      return {
        'success': false,
        'message': e.toString()
      };
    }
  }

  
  Future<List<NotificationModel>> getNotificationsByStatus(String status, {String? acno}) async {
    return getNotifications(status: status, acno: acno);
  }

  Future<List<NotificationModel>> searchNotifications(String query, {String? acno}) async {
    return getNotifications(searchQuery: query, acno: acno);
  }

  Future<List<NotificationModel>> getActiveNotifications({String? acno}) async {
    return getNotifications(status: 'active', acno: acno);
  }

  Future<List<NotificationModel>> getInactiveNotifications({String? acno}) async {
    return getNotifications(status: 'inactive', acno: acno);
  }
} 