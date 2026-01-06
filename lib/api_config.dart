class ApiConfig {
  // Base URLs for different environments
  static const String _devBaseUrl = 'https://dev-oms.getorio.com/api/';
  static const String _stagingBaseUrl = 'https://staging-oms.getorio.com/api/';
  static const String _productionBaseUrl = 'https://oms.getorio.com/api/';
  
  // Current environment
  static const Environment _currentEnvironment = Environment.production;
  
  // API endpoints
  static const String loginEndpoint = 'login';
  static const String forgotPasswordEndpoint = 'forgetpassword';
  static const String changePasswordEndpoint = 'auth/change_password';
  static const String updateProfileEndpoint = 'customer/updateProfile';
  static const String citiesEndpoint = 'cities';
  static const String helpVideosEndpoint = 'helps/list';
  static const String helpVideoDetailEndpoint = 'helps/detail';
  static const String notificationsEndpoint = 'notification/index';
  static const String notificationDetailEndpoint = 'notification/get_notification';
  static const String notificationCreateEndpoint = 'notification/create';
  static const String notificationEditEndpoint = 'notification/edit';
  static const String notificationDeleteEndpoint = 'notification/delete';
  static const String loadSheetEndpoint = 'loadsheet/show';
  static const String loadSheetDeleteEndpoint = 'loadsheet/delete';
  static const String loadSheetSingleEndpoint = 'loadsheet/single';
  static const String loadSheetCreateEndpoint = 'loadsheet/create';
  static const String courierAccountsEndpoint = 'courier/getcourieraccounts';
  static const String courierDetailEndpoint = 'courier/getDetailbyId';
  static const String courierDeleteEndpoint = 'courier/delete';
  static const String courierUpdateEndpoint = 'courier/update';
  static const String courierStoreEndpoint = 'courier/store';
  static const String courierIndexEndpoint = 'courier/index';
  static const String courierPerformanceEndpoint = 'report/couriers_performance';
  static const String rulesIndexEndpoint = 'rules/index';
  static const String rulesStoreEndpoint = 'rules/store';
  static const String rulesUpdateEndpoint = 'rules/update';
  static const String rulesDestroyEndpoint = 'rules/destroy';
  static const String rulesShowKeywordsEndpoint = 'rules/showkeywords';
  static const String rulesCityListEndpoint = 'rules/citylist';
  static const String profileEndpoint = 'profile';
  static const String dashboardEndpoint = 'dashboard-reporting';
  static const String statementEndpoint = 'statement/index';
  static const String commonStatusEndpoint = 'common/status';
  static const String orderCreateEndpoint = 'order/create';
  static const String orderUpdateEndpoint = 'order/update';
  static const String updateStatusEndpoint = 'updatestatus';
  static const String orderIndexEndpoint = 'order/index';
  static const String orderGetServiceCodeEndpoint = 'order/getServiceCode';
  static const String orderQuickEditEndpoint = 'order/quick_edit';
  static const String orderTagsEndpoint = 'order/tags';
  static const String shipmentCreateEndpoint = 'shipment/create';
  static const String shipmentBulkTrackingEndpoint = 'shipment/bulktracking';
  static const String pickupShowEndpoint = 'pickup/show';
  static const String cancelShipmentsEndpoint = 'cancelshipments';
  static const String settingsScanUpdateGetEndpoint = 'settings/scanupdate_get';
  static const String orderOrder2Endpoint = 'order/order2';
  static const String commonReportSummaryEndpoint = 'common/report_summary';
  static const String reportAgeingReportEndpoint = 'report/ageingreport';
  static const String reportCourierInsightsEndpoint = 'report/courierinsights';
  static const String shipmentTrackingEndpoint = 'shipment/tracking';
  static const String platformShopNamesEndpoint = 'platform/shopnames';
  static const String banksEndpoint = 'banks';
  static const String productSuggestProductEndpoint = 'product/suggestproduct';
  static const String courierPaymentEndpoint = 'dashboard-reporting/img/shipping-icons/';
  static const String pickListEndpoint = 'picklist/index';
  static const String pickListDeleteEndpoint = 'picklist/delete';
  static const String pickListGeneralSettingsEndpoint = 'picklist/generalsettings';
  static const String pickListShowManageEndpoint = 'picklist/show_manage';
  
  // Asset URLs
  static const String assetBaseUrl = 'https://oms.getorio.com/assets/img/shipping-icons/';
  static const String assetPngBaseUrl = 'https://oms.getorio.com/assets/img/shipping-icons/png/';
  
 
  static const int connectTimeout = 30; 
  static const int receiveTimeout = 30; 
  
 
  static const int defaultPageSize = 20;
  static const int maxPageSize = 100;
  
  // Get base URL based on current environment
  static String get baseUrl {
    switch (_currentEnvironment) {
      case Environment.development:
        return _devBaseUrl;
      case Environment.staging:
        return _stagingBaseUrl;
      case Environment.production:
        return _productionBaseUrl;
    }
  }
  
  // Get full endpoint URL
  static String getEndpointUrl(String endpoint) {
    return '$baseUrl$endpoint';
  }
  
  // Check if we're in development mode
  static bool get isDevelopment => _currentEnvironment == Environment.development;
  
  // Check if we're in production mode
  static bool get isProduction => _currentEnvironment == Environment.production;
  
  // Get API headers
  static Map<String, String> get defaultHeaders => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    'User-Agent': 'Orio-OMS-App/1.0',
  };
  
  // Get headers with authentication
  static Map<String, String> getAuthHeaders(String apiKey) {
    final headers = Map<String, String>.from(defaultHeaders);
    if (apiKey.isNotEmpty) {
      headers['Authorization'] = 'Bearer $apiKey';
    }
    return headers;
  }
}

enum Environment {
  development,
  staging,
  production,
} 