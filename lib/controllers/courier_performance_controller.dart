import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/courier_performance_model.dart';
import '../services/courier_performance_service.dart';

class CourierPerformanceController extends GetxController {
  final CourierPerformanceService _service = CourierPerformanceService();
  
  final Rx<CourierPerformanceModel?> performanceData = Rx<CourierPerformanceModel?>(null);
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;
  
  final RxString selectedStartDate = ''.obs;
  final RxString selectedEndDate = ''.obs;
  final RxString accountNumber = ''.obs;

  
  Map<String, String>? _lastParams;
  CourierPerformanceModel? _cachedResult;

  @override
  void onInit() {
    super.onInit();
    _initController();
    
  }

  void _initController() async {
    await _loadAccountNumber();
    _setDefaultDates();
  }

  Future<void> _loadAccountNumber() async {
    final prefs = await SharedPreferences.getInstance();
    final acno = prefs.getString('acno') ?? '';
    accountNumber.value = acno;
  }

  void _setDefaultDates() {
    final now = DateTime.now();
    final threeDaysAgo = now.subtract(const Duration(days: 3));
    selectedStartDate.value = _formatDate(threeDaysAgo);
    selectedEndDate.value = _formatDate(now);
    
    
    
    
      fetchCourierPerformance();
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  Future<void> fetchCourierPerformance({String? courierId, String? customerCourierId}) async {
    if (accountNumber.value.isEmpty) {
      errorMessage.value = 'Account number not found';
     
      return;
    }

    if (selectedStartDate.value.isEmpty || selectedEndDate.value.isEmpty) {
      errorMessage.value = 'Date range not set';
    
      return;
    }
    
    final params = <String, String>{
      'acno': accountNumber.value,
      'startDate': selectedStartDate.value,
      'endDate': selectedEndDate.value,
      'courierId': courierId ?? '',
      'customerCourierId': customerCourierId ?? '',
    };
    if (_lastParams != null && _cachedResult != null &&
        _lastParams!['acno'] == params['acno'] &&
        _lastParams!['startDate'] == params['startDate'] &&
        _lastParams!['endDate'] == params['endDate'] &&
        _lastParams!['courierId'] == params['courierId'] &&
        _lastParams!['customerCourierId'] == params['customerCourierId']) {
      performanceData.value = _cachedResult;
      errorMessage.value = '';
      isLoading.value = false;
      return;
    }

    isLoading.value = true;
    errorMessage.value = '';

    

    try {
      final result = await _service.getCourierPerformance(
        acno: accountNumber.value,
        startDate: selectedStartDate.value,
        endDate: selectedEndDate.value,
        courierId: courierId,
        customerCourierId: customerCourierId,
      );

      if (result != null) {
        performanceData.value = result;
        
        _lastParams = params;
        _cachedResult = result;
     
      } else {
        errorMessage.value = 'Failed to fetch performance data';
        
      }
    } catch (e) {
      errorMessage.value = 'Error: ${e.toString()}';
      print('Exception occurred: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void updateDateRange(String startDate, String endDate) {
  
    selectedStartDate.value = startDate;
    selectedEndDate.value = endDate;
    fetchCourierPerformance();
  }

  List<CourierWiseSummary> get courierwiseSummary => 
      performanceData.value?.payload.courierwiseSummary ?? [];

  List<ProvinceWiseSummary> get provincewiseSummary => 
      performanceData.value?.payload.provincewiseSummary ?? [];

  Map<String, CourierAvgDeliveryGraph> get avgDeliveryGraph => 
      performanceData.value?.payload.courierAvgdeliveryGraph ?? {};

  Map<String, CourierRateGraph> get rateGraph => 
      performanceData.value?.payload.courierRateGraph ?? {};

  
} 
