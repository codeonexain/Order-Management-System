import 'package:get/get.dart';
import '../services/dashboard_service.dart';
import '../models/dashboard_reporting_model.dart';
import '../models/courier_model.dart';

class DashboardController extends GetxController {
  final DashboardService _dashboardService = DashboardService();

  
  String _formatDateToISO(DateTime date) {
    String year = date.year.toString();
    String month = date.month.toString().padLeft(2, '0');
    String day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  
  var dashboardData = Rxn<DashboardReportingModel>();
  var outstandingAmount = 0.0.obs;
  var orders = 0.obs;
  var revenue = 0.obs;
  var productsSold = 0.obs;
  var customers = 0.obs;
  var totalOutstanding = 0.0.obs;
  var totalCurrentOutstanding = 0.0.obs;
  var last3DaysOutstanding = 0.0.obs;
  var isLoading = false.obs;
  var error = ''.obs;
  var courierPaymentData = <CourierPaymentData>[].obs;
  var bestSellingProducts = <BestSellingProduct>[].obs;
  var topCustomers = <TopCustomer>[].obs;
  var thirdPartyStatuses = <ThirdPartyStatus>[].obs;
  var courierData = <Courier>[].obs; 
  var mergedCourierData = <Map<String, dynamic>>[].obs; 
  var accountNumber = ''.obs;
  var orderStatusSummary = <OrderStatusDetail>[].obs;
  var totalOrders = 0.obs;
  var totalAmount = 0.obs;
  var failedStatusSummary = <OrderStatusDetail>[].obs;
  var totalFailedOrders = 0.obs;
  var totalFailedAmount = 0.obs;

  
  var orderGraph = <double>[].obs;
  var revenueGraph = <double>[].obs;
  var productsoldGraph = <double>[].obs;
  var customerGraph = <double>[].obs;
  var outstandingGraph = <double>[].obs;
  var currentOutstandingGraph = <double>[].obs;

  
  static Map<String, dynamic>? _lastDashboardParams;
  static DashboardReportingModel? _cachedDashboardData;

  
  static void clearDashboardCache() {
    _lastDashboardParams = null;
    _cachedDashboardData = null;
  }

  @override
  void onInit() {
    super.onInit();
    
    
    fetchCurrentMonthData(forceRefresh: true);
  }

  Future<void> fetchDashboardData({
    required String startDate,
    required String endDate,
    String? acno,
    bool forceRefresh = false,
  }) async {
    
    final params = {
      'startDate': startDate,
      'endDate': endDate,
      'acno': acno ?? '',
    };
    if (!forceRefresh && _lastDashboardParams != null && _cachedDashboardData != null) {
      if (_lastDashboardParams!['startDate'] == params['startDate'] &&
          _lastDashboardParams!['endDate'] == params['endDate'] &&
          _lastDashboardParams!['acno'] == params['acno']) {
        
        dashboardData.value = _cachedDashboardData;
        _updateObservables(_cachedDashboardData!);
        isLoading.value = false;
        error.value = '';
        return;
      }
    }
    isLoading.value = true;
    error.value = '';
    
    try {
      
      
      
      final data = await _dashboardService.getDashboardReporting(
        startDate: startDate,
        endDate: endDate,
        acno: acno,
      );
      
     
      
      
      
      dashboardData.value = data;
      _updateObservables(data);
      
      
      _lastDashboardParams = params;
      _cachedDashboardData = data;
      
      
    } catch (e) {
      error.value = e.toString();
      
      
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchCurrentWeekData() async {
    await fetchDashboardData(
      startDate: _formatDateToISO(DateTime.now().subtract(const Duration(days: 6))),
      endDate: _formatDateToISO(DateTime.now()),
    );
  }

  Future<void> fetchCurrentMonthData({bool forceRefresh = false}) async {
    final now = DateTime.now();
    await fetchDashboardData(
      startDate: _formatDateToISO(DateTime(now.year, now.month, 1)),
      endDate: _formatDateToISO(now),
      forceRefresh: forceRefresh,
    );
  }

  
  Future<void> forceRefreshDashboard() async {
    clearDashboardCache();
    await fetchCurrentMonthData(forceRefresh: true);
  }

  Future<void> fetchCustomDateRangeData(DateTime startDate, DateTime endDate) async {
    await fetchDashboardData(
      startDate: _formatDateToISO(startDate),
      endDate: _formatDateToISO(endDate),
    );
  }

  void _updateObservables(DashboardReportingModel data) {
    outstandingAmount.value = data.totalOutstanding;
    orders.value = data.orders;
    revenue.value = data.sales;
    productsSold.value = data.productsold;
    customers.value = data.customers;
    totalOutstanding.value = data.totalOutstanding;
    totalCurrentOutstanding.value = data.totalCurrentOutstanding;
    last3DaysOutstanding.value = data.last3DaysOutstanding;
    courierPaymentData.value = data.paymentCourierPayment; 
    thirdPartyStatuses.value = data.thirdPartyStatus;
    accountNumber.value = data.acno;
    bestSellingProducts.value = data.bestSellingProducts;
    topCustomers.value = data.customerReport;
    
    
    orderStatusSummary.value = data.statusSummary.orderStatusSummary.detail;
    totalOrders.value = data.statusSummary.orderStatusSummary.totalOrders;
    totalAmount.value = data.statusSummary.orderStatusSummary.totalAmount;
    failedStatusSummary.value = data.statusSummary.failedStatusSummary.detail;
    totalFailedOrders.value = data.statusSummary.failedStatusSummary.totalOrders;
    totalFailedAmount.value = data.statusSummary.failedStatusSummary.totalAmount;
    
    
    orderGraph.value = data.orderGraphAsNumbers;
    revenueGraph.value = data.revenueGraphAsNumbers;
    productsoldGraph.value = data.productsoldGraphAsNumbers;
    customerGraph.value = data.customerGraphAsNumbers;
    outstandingGraph.value = data.outstandingGraphAsNumbers;
    currentOutstandingGraph.value = data.currentOutstandingGraphAsNumbers;
  }

  
  void clearCache() {
    _lastDashboardParams = null;
    _cachedDashboardData = null;
    dashboardData.value = null;
    isLoading.value = false;
    error.value = '';
  }

  
  static void clearStaticCache() {
    _lastDashboardParams = null;
    _cachedDashboardData = null;
  }
} 