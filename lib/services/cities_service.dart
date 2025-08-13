import 'package:dio/dio.dart';
import '../config/api_config.dart';
import '../network/api_service.dart';

class CitiesService {
  final ApiService _apiService = ApiService();
  
  CitiesService() {
    _apiService.init();
  }

  
  static List<Map<String, dynamic>>? _cachedCities;
  static DateTime? _lastFetchTime;
  static const Duration _cacheValidity = Duration(minutes: 30); 

  
  static void clearCitiesCache() {
    _cachedCities = null;
    _lastFetchTime = null;
  }

  
  static List<Map<String, dynamic>>? getCachedCities() {
    if (_cachedCities != null && 
        _lastFetchTime != null &&
        DateTime.now().difference(_lastFetchTime!) < _cacheValidity) {
      return _cachedCities;
    }
    return null;
  }

  
  static void setCachedCities(List<Map<String, dynamic>> cities) {
    _cachedCities = cities;
    _lastFetchTime = DateTime.now();
  }

  
  static Future<List<Map<String, dynamic>>> preloadCities() async {
    try {
      final citiesService = CitiesService();
      final cities = await citiesService.getCities();
      setCachedCities(cities);
      return cities;
    } catch (e) {
      
      print('Failed to preload cities: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getCities() async {
    
    final cachedCities = getCachedCities();
    if (cachedCities != null) {
      return cachedCities;
    }

    try {
      final response = await _apiService.post(
        ApiConfig.citiesEndpoint,
        data: {"country_id": 1},
      );
      
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        List<dynamic> cityList;
        if (data is List) {
          cityList = data;
        } else if (data is Map && data['payload'] is List) {
          cityList = data['payload'];
        } else {
          cityList = [];
        }
        
        final cities = cityList.map((e) => {
          'id': e['id'].toString(), 
          'name': (e['name'] ?? e['city_name'] ?? '').toString()
        }).where((e) => (e['name']?.isNotEmpty ?? false)).toList();
        
        
        setCachedCities(cities);
        
        return cities;
      } else {
        throw Exception('Failed to load cities');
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