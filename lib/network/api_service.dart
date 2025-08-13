import 'package:dio/dio.dart';
import 'package:get/get.dart';
import '../config/api_config.dart';


class ApiResponse {
  final dynamic data;
  final int? statusCode;
  final Map<String, dynamic>? headers;

  ApiResponse({
    required this.data,
    this.statusCode,
    this.headers,
  });
}

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  late Dio _dio;
  
  
  static String get baseUrl => ApiConfig.baseUrl;

  
  static Dio getDioWithoutLogging() {
    return Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: Duration(seconds: ApiConfig.connectTimeout),
      receiveTimeout: Duration(seconds: ApiConfig.receiveTimeout),
      headers: ApiConfig.defaultHeaders,
    ));
  }

  void init() {
    
    
    _dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: Duration(seconds: ApiConfig.connectTimeout),
      receiveTimeout: Duration(seconds: ApiConfig.receiveTimeout),
      headers: ApiConfig.defaultHeaders,
    ));

   

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
      
        handler.next(options);
      },
      onError: (error, handler) {
        
        handler.next(error);
      },
    ));
  }

  Dio get dio => _dio;

  
  Future<ApiResponse> get(String endpoint, {Map<String, dynamic>? queryParameters}) async {
    try {
      final response = await _dio.get(endpoint, queryParameters: queryParameters);
      return ApiResponse(
        data: response.data,
        statusCode: response.statusCode,
        headers: _convertHeaders(response.headers),
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  
  Future<ApiResponse> post(String endpoint, {dynamic data, Map<String, String>? headers}) async {
    try {
      
      
      final options = headers != null ? Options(headers: headers) : null;
      
      
      final response = await _dio.post(endpoint, data: data, options: options);
      
      
      
      return ApiResponse(
        data: response.data,
        statusCode: response.statusCode,
        headers: _convertHeaders(response.headers),
      );
    } on DioException catch (e) {
      
      throw _handleDioError(e);
    }
  }

  
  Map<String, dynamic>? _convertHeaders(Headers? headers) {
    if (headers == null) return null;
    final Map<String, dynamic> result = {};
    headers.forEach((key, values) {
      result[key] = values.join(', ');
    });
    return result;
  }

  
  String _handleDioError(DioException error) {
    final errorType = error.type.toString();
    
    if (errorType.contains('connectionTimeout') || 
        errorType.contains('sendTimeout') || 
        errorType.contains('receiveTimeout')) {
      return 'Connection timeout. Please check your internet connection.';
    } else if (errorType.contains('badResponse')) {
      
      if (error.response?.data != null) {
        final responseData = error.response!.data;
        if (responseData is Map<String, dynamic>) {
          
          if (responseData['message'] != null) {
            return responseData['message'].toString();
          } else if (responseData['error'] != null) {
            return responseData['error'].toString();
          } else if (responseData['msg'] != null) {
            return responseData['msg'].toString();
          } else if (responseData['detail'] != null) {
            return responseData['detail'].toString();
          }
        } else if (responseData is String) {
          return responseData;
        }
      }
      
      return 'Error ${error.response?.statusCode}: ${error.response?.statusMessage ?? 'Unknown error'}';
    } else if (errorType.contains('cancel')) {
      return 'Request cancelled';
    } else if (errorType.contains('connectionError')) {
      return 'No internet connection';
    } else {
      return 'Something went wrong. Please try again.';
    }
  }
} 