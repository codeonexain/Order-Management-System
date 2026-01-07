import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dashboard_screen.dart' as dash;
import 'report.dart' as report;
import 'menu.dart' as menu;
import 'create_order.dart' as create_order;
import 'create_cn_screen.dart';
import '../network/order_service.dart';
import 'filter_screen.dart';
import 'quick_edit_screen.dart';
import '../utils/Layout/app_bottom_bar.dart';
import 'bulk_tracking_screen.dart';
import '../widgets/custom_date_selector.dart';
import '../services/auth_service.dart';
import '../utils/custom_snackbar.dart';
import '../widgets/connectivity_wrapper.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/courier_logo_widget.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'create_loadsheet_screen.dart';
import '../config/api_config.dart';
import '../widgets/tracking_details_dialog.dart';


class OrderListScreen extends StatefulWidget {
  final String? snackbarMessage;
  final String? from;
  const OrderListScreen({Key? key, this.snackbarMessage, this.from}) : super(key: key);

  @override
  State<OrderListScreen> createState() => _OrderListScreenState();
}

class _OrderListScreenState extends State<OrderListScreen> {
  List<dynamic> orders = [];
  int startLimit = 1;
  int endLimit = 25;
  final int pageSize = 25;
  bool isLoading = false;
  bool isPaginating = false;
  bool _isRefreshing = false; 
  bool hasMore = true;
  final ScrollController _scrollController = ScrollController();
  final Set<int> expanded = {};
  final AuthService _authService = Get.find<AuthService>();

  
  bool selectAll = false;
  final Set<int> selectedOrders = {};

  
  int totalOrders = 0;
  int fulfilledOrders = 0;
  int deliveredOrders = 0;
  int returnedOrders = 0;

  
  String? _searchQuery;
  List<dynamic> _filteredOrders = [];
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 3));
  DateTime _endDate = DateTime.now();
  bool _datesLoaded = false;
  
  Map<String, dynamic>? _activeFilters;
  String? _selectedOrderStatus; 

  
  static Map<String, dynamic>? _lastOrderListParams;
  static List<dynamic>? _cachedOrderList;
  static int? _cachedStartLimit;
  static int? _cachedEndLimit;
  static bool? _cachedHasMore;

  @override
  void initState() {
    super.initState();
    _loadSavedDateRange();
    _scrollController.addListener(() {
      final currentPixels = _scrollController.position.pixels;
      final maxScrollExtent = _scrollController.position.maxScrollExtent;
      final threshold = maxScrollExtent - 200;
      
      
      
      // Prevent multiple rapid triggers
      if (mounted && currentPixels >= threshold && !isLoading && !isPaginating && hasMore) {
      
        fetchOrders();
      } else if (mounted && currentPixels >= threshold) {
        
      }
    });
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    selectedOrders.clear(); 
    
    if (widget.snackbarMessage != null && widget.snackbarMessage!.isNotEmpty) {
      if (widget.snackbarMessage == 'refresh') {
        fetchOrders(reset: true, force: true);
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          customSnackBar('Success', widget.snackbarMessage!);
        });
        
      }
    }
  }

  Future<void> _loadSavedDateRange() async {
    final prefs = await SharedPreferences.getInstance();
    final startStr = prefs.getString('order_list_start_date');
    final endStr = prefs.getString('order_list_end_date');
    if (startStr != null && endStr != null) {
      setState(() {
        _startDate = DateTime.parse(startStr);
        _endDate = DateTime.parse(endStr);
      });
    }
    setState(() { _datesLoaded = true; });
    _restoreOrFetchOrders();
  }

  void _restoreOrFetchOrders() async {
    final acno = _authService.getCurrentAcno();
    final params = {
      'acno': acno,
      'startDate': _startDate.toIso8601String().split('T')[0],
      'endDate': _endDate.toIso8601String().split('T')[0],
      'filters': _activeFilters?.toString() ?? '',
      'startLimit': startLimit,
      'endLimit': endLimit,
    };
    if (_lastOrderListParams != null && _cachedOrderList != null && _lastOrderListParams.toString() == params.toString()) {
      setState(() {
        orders = List.from(_cachedOrderList!);
        startLimit = _cachedStartLimit ?? startLimit;
        endLimit = _cachedEndLimit ?? endLimit;
        hasMore = _cachedHasMore ?? hasMore;
        _applySearch();
      });
      await fetchReportSummary(); 
      return;
    }
    await _loadUserDataAndFetchData();
  }

  Future<void> _loadUserDataAndFetchData() async {
    
    if (_authService.currentUser.value == null) {
      await _authService.loadUserData();
    }
    await fetchReportSummary();
    await fetchOrders(reset: true);
  }

  Future<void> _saveDateRange(DateTime start, DateTime end) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('order_list_start_date', start.toIso8601String());
    await prefs.setString('order_list_end_date', end.toIso8601String());
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      _searchQuery = _searchController.text;
      _applySearch();
    });
  }

  void _applySearch() {
    List<dynamic> tempOrders = orders;
   
    
    
    if (_searchQuery != null && _searchQuery!.isNotEmpty) {
      tempOrders = tempOrders.where((order) {
        return order.values.any((v) => v != null && v.toString().toLowerCase().contains(_searchQuery!.toLowerCase()));
      }).toList();
      
    }
    
    
    if (_activeFilters != null) {
      tempOrders = tempOrders.where((order) {
        
        if (_activeFilters!['parent_status'] != null && (_activeFilters!['parent_status'] as List).isNotEmpty) {
          final parent_status = (order['parent_status']?.toString() ?? '').toLowerCase().trim();
          final statusFilters = (_activeFilters!['parent_status'] as List).map((s) => s.toString().toLowerCase().trim()).toList();
          
          if (!statusFilters.any((filter) => parent_status.contains(filter) || filter.contains(parent_status))) {
            return false;
          }
        }
        
        if (_activeFilters!['platform'] != null && (_activeFilters!['platform'] as List).isNotEmpty) {
          final store = order['store_name']?.toString() ?? '';
          if (!(_activeFilters!['platform'] as List).contains(store)) {
            return false;
          }
        }
        
        if (_activeFilters!['courier'] != null && (_activeFilters!['courier'] as List).isNotEmpty) {
          final courier = (order['courier_name']?.toString() ?? '').toLowerCase().trim();
          final courierFilters = (_activeFilters!['courier'] as List).map((c) => c.toString().toLowerCase().trim()).toList();
          if (!courierFilters.any((filter) => courier.contains(filter) || filter.contains(courier))) {
            return false;
          }
        }
        
        if (_activeFilters!['city_ids'] != null && (_activeFilters!['city_ids'] as List).isNotEmpty) {
          final orderCityId = order['origin_city_id']?.toString() ?? order['destination_city_id']?.toString() ?? '';
          final cityIds = (_activeFilters!['city_ids'] as List).map((e) => e.toString()).toList();
         
          if (!cityIds.contains(orderCityId)) {
            
            return false;
          }
        }
        return true;
      }).toList();
    }
    _filteredOrders = tempOrders;
   
  }

  Future<void> fetchReportSummary() async {
    try {
      final acno = _authService.getCurrentAcno();
      if (acno == null) {
        
        return;
      }
      final summary = await OrderService.fetchReportSummary(
        acno: acno,
        startDate: _startDate.toIso8601String().split('T')[0],
        endDate: _endDate.toIso8601String().split('T')[0],
        module: 'order_report',
      );
      setState(() {
        totalOrders = int.tryParse(summary['orders']?['total']?.toString() ?? '0') ?? 0;
        fulfilledOrders = int.tryParse(summary['booked_orders']?['total']?.toString() ?? '0') ?? 0;
        deliveredOrders = int.tryParse(summary['delivered_orders']?['total']?.toString() ?? '0') ?? 0;
        returnedOrders = int.tryParse(summary['returned_orders']?['total']?.toString() ?? '0') ?? 0;
      });
    } catch (e) {
      
    }
  }

  void _clearLoadingState() {
    if (mounted) {
      setState(() {
        isLoading = false;
        isPaginating = false;
      });
    
    }
  }

  Future<void> fetchOrders({bool reset = false, bool force = false}) async {
    // Prevent duplicate API calls, but allow filter resets
    if ((isLoading || isPaginating) && !reset && !force) {
      
      return;
    }
    
    // If this is a filter reset, clear any existing loading state
    if (reset) {
      
      setState(() {
        isLoading = false;
        isPaginating = false;
      });
    }
    
    final acno = _authService.getCurrentAcno();
    final params = {
      'acno': acno,
      'startDate': _startDate.toIso8601String().split('T')[0],
      'endDate': _endDate.toIso8601String().split('T')[0],
      'filters': _activeFilters == null ? 'CLEARED' : _activeFilters.toString(),
      'startLimit': startLimit,
      'endLimit': endLimit,
    };
    
    
    
    if (!force && !reset && _lastOrderListParams != null && _cachedOrderList != null) {
      if (_lastOrderListParams.toString() == params.toString()) {
       
        setState(() {
          orders = List.from(_cachedOrderList!);
          startLimit = _cachedStartLimit ?? startLimit;
          endLimit = _cachedEndLimit ?? endLimit;
          hasMore = _cachedHasMore ?? hasMore;
          _applySearch();
        });
        return;
      }
    }
    if (reset) {
     
      setState(() {
        orders = [];
        startLimit = 1;
        endLimit = pageSize;
        hasMore = true;
      });
    }
    if (!hasMore) {
      
      return;
    }
    if (orders.isEmpty) {
      setState(() {
        isLoading = true;
        isPaginating = false;
      });
     
    } else {
      setState(() {
        isPaginating = true;
        isLoading = false;
      });
      
    }
    try {
      if (acno == null) {
        setState(() => isLoading = false);
        return;
      }
      
      Map<String, dynamic> extraParams = {};
      if (_activeFilters != null && _activeFilters!['order'] != null) {
        if (_activeFilters!['order'] == 'Booked') {
          extraParams['filter_orders'] = '1';
        } else if (_activeFilters!['order'] == 'Unbooked') {
          extraParams['filter_orders'] = '0';
        }
      }
      
      if (_activeFilters != null && _activeFilters!['status_ids'] != null && (_activeFilters!['status_ids'] as List).isNotEmpty) {
        final ids = (_activeFilters!['status_ids'] as List).map((e) => "'${e.toString()}'").join(',');
        extraParams['status_id'] = ids;
      }
      
      if (_activeFilters != null && _activeFilters!['sub_status_ids'] != null && (_activeFilters!['sub_status_ids'] as List).isNotEmpty) {
        final ids = (_activeFilters!['sub_status_ids'] as List).map((e) => "'${e.toString()}'").join(',');
        extraParams['parent_status_id'] = ids;
      }
      
      if (_activeFilters != null && _activeFilters!['city_ids'] != null && (_activeFilters!['city_ids'] as List).isNotEmpty) {
        final cityIds = (_activeFilters!['city_ids'] as List).map((e) => "'${e.toString()}'").join(',');
        extraParams['city_id'] = cityIds;
        
        // Debug: Show city filter details
      
      } else {
        
        if (_activeFilters != null) {
         
        }
      }
      
      if (_activeFilters != null && _activeFilters!['platform'] != null && (_activeFilters!['platform'] as List).isNotEmpty) {
        final platforms = (_activeFilters!['platform'] as List).map((e) => "'${e.toString()}'").join(',');
        extraParams['store_name'] = platforms;
      }
      
      if (_activeFilters != null && _activeFilters!['courier_ids'] != null && (_activeFilters!['courier_ids'] as List).isNotEmpty) {
        final courierIds = (_activeFilters!['courier_ids'] as List).map((e) => "'${e.toString()}'").join(',');
        extraParams['courier_ids'] = courierIds;
      }
     
      
  
      
     
      if (_activeFilters != null) {
        _activeFilters!.forEach((key, value) {
        
        });
      } else {
       
      }
    
      extraParams.forEach((key, value) {
        
      });
      
      // Add timeout protection for the API call
      final data = await OrderService.fetchOrders(
        startLimit: startLimit,
        endLimit: endLimit,
        acno: acno,
        startDate: _startDate.toIso8601String().split('T')[0],
        endDate: _endDate.toIso8601String().split('T')[0],
        extraParams: extraParams,
      ).timeout(
        const Duration(seconds: 30),
        onTimeout: () {
        
          throw Exception('API call timed out');
        },
      );
      
      final List<dynamic> newOrders = data['data'] ?? [];
      
      // Debug: Show API response details for city filters
      if (_activeFilters != null && _activeFilters!['city_ids'] != null && (_activeFilters!['city_ids'] as List).isNotEmpty) {
       
        
        if (newOrders.isNotEmpty) {
          // Check first few orders to see their city information
          final sampleSize = newOrders.length > 5 ? 5 : newOrders.length;
         
          for (int i = 0; i < sampleSize; i++) {
            final order = newOrders[i];
            final originCityId = order['origin_city_id']?.toString();
            final destinationCityId = order['destination_city_id']?.toString();
            final orderId = order['id']?.toString();
           
          }
          
          // Check if any orders have city IDs that match our filter
          final appliedCityIds = (_activeFilters!['city_ids'] as List).map((e) => e.toString()).toList();
          final matchingOrders = newOrders.where((order) {
            final originCityId = order['origin_city_id']?.toString();
            final destinationCityId = order['destination_city_id']?.toString();
            return appliedCityIds.contains(originCityId) || appliedCityIds.contains(destinationCityId);
          }).toList();
          
          
          if (matchingOrders.isEmpty && newOrders.isNotEmpty) {
            
          }
        }
      }
      
      
      // Debug: Show filter-specific response info
      if (_activeFilters != null && _activeFilters!.isNotEmpty) {
    
        if (newOrders.isEmpty) {
          
        }
      }
      
      
      data.forEach((key, value) {
        if (value is List) {
          
          if (value.isNotEmpty && value.first is Map) {
            
          }
        } else if (value is Map) {
         
        } else {
          
        }
      });
      
      if (newOrders.isNotEmpty) {
        
        
        for (int i = 0; i < newOrders.length; i++) {
          final order = newOrders[i];
          final courierName = order['courier_name'];

          if (courierName?.toString().toLowerCase() == 'bluex') {
           
          }
        }
      }
    
      
      
      // Check for duplicate data
      if (orders.isNotEmpty && newOrders.isNotEmpty) {
        final firstNewOrderId = newOrders.first['id']?.toString();
        final lastExistingOrderId = orders.last['id']?.toString();
        
        if (firstNewOrderId == lastExistingOrderId) {
         
          return;
        }
      }
      
      setState(() {
        
        final processedOrders = newOrders.map((order) {
          
          final courierName = order['courier_name'];
          if (courierName == null || courierName.toString().isEmpty) {
           
          }
          return order;
        }).toList();
        
        orders.addAll(processedOrders);
        
        _lastOrderListParams = params;
        _cachedOrderList = List.from(orders);
        _cachedStartLimit = startLimit;
        _cachedEndLimit = endLimit;
        _cachedHasMore = hasMore;
        
        // Update pagination limits
        startLimit = endLimit + 1;
        endLimit += pageSize;
        hasMore = newOrders.length == pageSize;
        
       
        
        _applySearch();
      });
    } catch (e) {
      print('   - ❌ Error fetching orders: $e');
      print('   - Error type: ${e.runtimeType}');
      if (e is Exception) {
        
      }
      
      // Don't show API timeout errors to user
      if (mounted && !e.toString().contains('API call timed out')) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load orders. Please try again.'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      // Always reset loading state, regardless of success or failure
      if (mounted) {
        setState(() {
          isLoading = false;
          isPaginating = false;
        });
      }
    }
  }

  Future<void> _deleteOrder(String orderId, {dynamic order}) async {
    try {
      final user = _authService.currentUser.value;
      final acno = user?.acno ?? '';
      final userId = user?.userId ?? '';
      if (acno == null || acno.isEmpty) {
        customSnackBar('Error', 'User not logged in');
        return;
      }
      
      if (order != null && (order['is_shipment'] == 1 || order['is_shipment'] == '1')) {
        final dio = Dio();
        final consigmentNo = order['consigment_no'] ?? '';
        final orderIdInt = int.tryParse(orderId) ?? 0;
        final response = await dio.post(
          ApiConfig.getEndpointUrl(ApiConfig.cancelShipmentsEndpoint),
          data: {
            "acno": acno,
            "user_id": userId,
            "detail": [
              {
                "order_id": orderIdInt,
                "consigment_no": consigmentNo,
              }
            ]
          },
          options: Options(headers: {'Content-Type': 'application/json'}),
        );
        if (response.statusCode == 200 && (response.data['parent_status'] == 1 || response.data['success'] == true)) {
          
          customSnackBar('Success', 'Shipment cancelled successfully!');
          await fetchOrders(reset: true);
          await fetchReportSummary(); 
        } else {
         
          customSnackBar('Error', response.data['message'] ?? response.data['error'] ?? 'Failed to cancel shipment');
        }
        return;
      }
      
      if (order != null && (order['is_shipment'] == 0 || order['is_shipment'] == '0')) {
        final dio = Dio();
        final actualAcno = order['acno']?.toString() ?? acno;
        final actualOrderId = int.tryParse(order['id']?.toString() ?? '') ?? 0;
        final response = await dio.post(
          ApiConfig.getEndpointUrl(ApiConfig.orderUpdateEndpoint),
          data: {
            "acno": actualAcno,
            
            "orders": [actualOrderId],
            "parent_status": "active",
          },
          options: Options(
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer QoVDWMtOU9sUzi543rtAVcaeAiEoDH/lQMmuxj4JbjO54gmraIr8QwAloW2F8KEM4PEU9zibMkdCp5RMU3LFqg==',
            },
          ),
        );
        if (response.statusCode == 200 && (response.data['parent_status'] == 1 || response.data['success'] == true)) {
          customSnackBar('Success', 'Order deleted successfully!');
          
          _cachedOrderList = null;
          _lastOrderListParams = null;
          _cachedStartLimit = null;
          _cachedEndLimit = null;
          _cachedHasMore = null;
          await fetchOrders(reset: true);
          await fetchReportSummary(); 
        } else {
          customSnackBar('Error', response.data['message'] ?? response.data['error'] ?? 'Failed to delete order');
        }
        return;
      }
      
      final dio = Dio();
      final response = await dio.post(
        ApiConfig.getEndpointUrl(ApiConfig.orderUpdateEndpoint),
        data: {
          "acno": acno,
          "orders": [orderId],
          "parent_status": "inactive",
        },
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer QoVDWMtOU9sUzi543rtAVcaeAiEoDH/lQMmuxj4JbjO54gmraIr8QwAloW2F8KEM4PEU9zibMkdCp5RMU3LFqg==',
          },
        ),
      );
      if (response.statusCode == 200 && (response.data['parent_status'] == 1 || response.data['success'] == true)) {
        customSnackBar('Success', 'Order deleted successfully!');
        
        _cachedOrderList = null;
        _lastOrderListParams = null;
        _cachedStartLimit = null;
        _cachedEndLimit = null;
        _cachedHasMore = null;
        await fetchOrders(reset: true);
        await fetchReportSummary(); 
      } else {
        customSnackBar('Error', response.data['message'] ?? response.data['error'] ?? 'Failed to delete order');
      }
    } catch (e) {
      customSnackBar('Error', e.toString());
    }
  }

  
  static void clearAllOrderListCaches() {
    _cachedOrderList = null;
    _lastOrderListParams = null;
    _cachedStartLimit = null;
    _cachedEndLimit = null;
    _cachedHasMore = null;
  }

  void _showDeleteOrderDialog(BuildContext context, VoidCallback onConfirm) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          width: double.infinity,
          padding: EdgeInsets.only(
            left: 0,
            right: 0,
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    shape: BoxShape.circle,
                  ),
                  padding: const EdgeInsets.all(24),
                  child: Icon(Icons.delete_rounded, size: 56, color: Color(0xFF007AFF)),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Are you Sure?',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'SF Pro Display',
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  'You want to delete this order',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    fontFamily: 'SF Pro Display',
                    color: Color(0xFF6B7280),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Get.back(result: false),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFF3F4F6),
                          foregroundColor: const Color(0xFF111827),
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text('No', style: TextStyle(fontWeight: FontWeight.w500)),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Get.back(result: true);
                          onConfirm();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF007AFF),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text('Yes', style: TextStyle(fontWeight: FontWeight.w500)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  

  

  String _getCourierLogoUrl(String courierName) {
    if (courierName.isEmpty) return '';
    
    final encodedName = Uri.encodeComponent(courierName.trim());
    return '${ApiConfig.assetBaseUrl}$encodedName.svg';
  }

  String _getOrderListFilterSummary() {
    if (_activeFilters == null) return '';
    final summary = <String>[];
    
    if (_activeFilters!['parent_status'] != null && (_activeFilters!['parent_status'] is List)) {
      final statusList = _activeFilters!['parent_status'] as List;
      if (statusList.isNotEmpty && statusList.first is Map) {
        summary.add(statusList.map((e) => e['name']).join(", "));
      } else {
        summary.add(statusList.join(", "));
      }
    }
    
    if (_activeFilters!['platform'] != null && (_activeFilters!['platform'] as List).isNotEmpty) summary.add((_activeFilters!['platform'] as List).join(", "));
    
    if (_activeFilters!['courier'] != null && (_activeFilters!['courier'] as List).isNotEmpty) {
      final courierList = _activeFilters!['courier'] as List;
      if (courierList.isNotEmpty && courierList.first is Map) {
        summary.add(courierList.map((e) => e['name']).join(", "));
      } else {
        summary.add(courierList.join(", "));
      }
    }
    
    if (_activeFilters!['city'] != null && (_activeFilters!['city'] as List).isNotEmpty) {
      final cityList = _activeFilters!['city'] as List;
      if (cityList.isNotEmpty && cityList.first is Map) {
        summary.add(cityList.map((e) => e['name']).join(", "));
      } else {
        summary.add(cityList.join(", "));
      }
    }
    
    if (_activeFilters!['order'] != null && _activeFilters!['order'].toString().isNotEmpty) summary.add(_activeFilters!['order'].toString());
    
    final currentList = ((_searchQuery != null && _searchQuery!.isNotEmpty) || _activeFilters != null)
      ? _filteredOrders
      : orders;
    final count = currentList.length;
    final summaryString = summary.where((s) => s.isNotEmpty).join(", ");
    return summaryString.isNotEmpty ? (summaryString + (count > 0 ? ' ($count)' : '')) : (count > 0 ? '($count)' : '');
  }

  Widget _defListRowOrder(String label, Widget valueWidget) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 100, 
          child: Text(label, style: TextStyle(fontWeight: FontWeight.w400, fontSize: 14, color: Colors.black)),
        ),
        const SizedBox(width: 36), 
        Expanded(
          child: valueWidget,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_datesLoaded) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return ConnectivityWrapper(
      showOfflineUI: true,
      child: Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        surfaceTintColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.black, size: 22),
          onPressed: () {
          
            if (widget.from == 'create_loadsheet') {
              Get.offAll(() => CreateLoadsheetScreen());
            } else if (widget.from == 'create_order') {
              
              Get.offAll(() => create_order.CreateOrderScreen());
            } else {
              
              
              Navigator.of(context).maybePop();
            }
          },
        ),
        title: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: const Text(
            'Orders',
            style: TextStyle(
              fontFamily: 'SF Pro Display',
              fontWeight: FontWeight.w600,
              fontSize: 20,
              color: Colors.black,
            ),
          ),
        ),
        centerTitle: false,
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Container(
            height: 1,
            color: Colors.grey[300],
          ),
        ),
        actions: [
          if (_searchQuery != null && _searchQuery!.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear_rounded, color: Colors.grey),
              onPressed: () {
                setState(() {
                  _searchController.clear();
                  _searchQuery = null;
                  _applySearch();
                });
              },
            ),
          IconButton(
            icon: SvgPicture.asset(
    'assets/Filter.svg',
    width: 24,
    height: 24,
    color: Colors.black, 
  ),
            onPressed: () async {
              // Clear any existing loading state before opening filter
              _clearLoadingState();
              
              final result = await Get.to<Map<String, dynamic>>(() => FilterScreen(initialFilters: _activeFilters));
              if (result != null) {
                setState(() {
                  _activeFilters = result;
                  orders = [];
                  _filteredOrders = [];
                  selectedOrders.clear();
                });
                
               
                result.forEach((key, value) {
                  print('   - $key: $value (${value.runtimeType})');
                });
                
                // Debug: Show city filter specifically
                if (result['city_ids'] != null) {
                 
                  if ((result['city_ids'] as List).isNotEmpty) {
                   
                  }
                }
                
                // Add timeout protection for filter application
                try {
                  await fetchOrders(reset: true).timeout(
                    const Duration(seconds: 45),
                    onTimeout: () {
                    
                      _clearLoadingState();
                      throw Exception('Filter application timed out');
                    },
                  );
                  customSnackBar('Success', 'Filter applied'); 
                } catch (e) {
                  print('❌ Filter application failed: $e');
                  _clearLoadingState();
                  customSnackBar('Error', 'Failed to apply filter: ${e.toString()}');
                }
              } else {
                // Treat null result as reset from filter screen
                setState(() {
                  _activeFilters = null;
                  orders = [];
                  _filteredOrders = [];
                  selectedOrders.clear();
                });
                
                try {
                  await fetchOrders(reset: true, force: true).timeout(
                    const Duration(seconds: 45),
                    onTimeout: () {
                      print('⚠️ Filter clearing timed out after 45 seconds');
                      _clearLoadingState();
                      throw Exception('Filter clearing timed out');
                    },
                  );
                  customSnackBar('Success', 'Filters cleared');
                } catch (e) {
                  print('❌ Filter clearing failed: $e');
                  _clearLoadingState();
                  customSnackBar('Error', 'Failed to clear filters: ${e.toString()}');
                }
              }
            },
          ),
          IconButton(
            icon: SvgPicture.asset(
    'assets/Calender.svg', 
    width: 24,
    height: 24,
     
  ),
            onPressed: () async {
              final picked = await showModalBottomSheet<DateTimeRange>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (context) {
                  final media = MediaQuery.of(context);
                  return SafeArea(
                    top: false,
                    child: Container(
                      width: media.size.width,
                      height: media.size.height * 0.6,
                      padding: EdgeInsets.only(
                        bottom: media.viewPadding.bottom > 0
                            ? media.viewPadding.bottom
                            : 16,
                      ),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius:
                            BorderRadius.vertical(top: Radius.circular(20)),
                      ),
                      child: CustomDateSelector(
                        initialStartDate: _startDate,
                        initialEndDate: _endDate,
                      ),
                    ),
                  );
                },
              );
              if (picked != null) {
                setState(() {
                  _startDate = picked.start;
                  _endDate = picked.end;
                });
                await _saveDateRange(_startDate, _endDate);
                await fetchReportSummary();
                await fetchOrders(reset: true);
              }
            },
          ),
        ],
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () {
          FocusScope.of(context).unfocus();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              
              Padding(
                padding: const EdgeInsets.only(bottom: 4, top: 8),
                child: Text(
                  _getDateRangeText(),
                  style: const TextStyle(
                    fontFamily: 'SF Pro Display',
                    fontWeight: FontWeight.w400,
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
              ),
              
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: TextField(
                  controller: _searchController,
                  focusNode: _searchFocusNode,
                  decoration: InputDecoration(
                    hintText: 'Search',
                    suffixIcon: Icon(Icons.search_rounded),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF5F5F7),
                    contentPadding: EdgeInsets.symmetric(vertical: 0, horizontal: 14),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Color(0xFF007AFF), width: 2),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              
              
              if (_activeFilters != null && _activeFilters!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.filter_list_rounded, size: 16, color: Colors.blue[700]),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _getOrderListFilterSummary(),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.blue[700],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () async {
                          setState(() {
                            _activeFilters = null;
                            selectedOrders.clear();
                          });
                          await fetchOrders(reset: true); 
                          _applySearch();
                          customSnackBar('Success', 'Filters cleared');
                        },
                        child: Icon(Icons.clear_rounded, size: 16, color: Colors.blue[700]),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 8), 
              
              
              
              
              Container(
                width: MediaQuery.of(context).size.width,
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 18), 
                decoration: BoxDecoration(
                  color: const Color(0xFFE6F1FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _SummaryColumn(label: 'Total', value: totalOrders.toString()),
                    _SummaryColumn(label: 'Fulfilled', value: fulfilledOrders.toString()),
                    _SummaryColumn(label: 'Delivered', value: deliveredOrders.toString()),
                    _SummaryColumn(label: 'Returns', value: returnedOrders.toString()),
                  ],
                ),
              ),
              const SizedBox(height: 8), 
              
              Builder(
                builder: (context) {
                  final currentList = ((_searchQuery != null && _searchQuery!.isNotEmpty) || _activeFilters != null) ? _filteredOrders : orders;
                  if (!isLoading && currentList.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(child: Text('No data found', style: TextStyle(fontSize: 16, color: Colors.grey))),
                    );
                  }
                  if (currentList.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return Row(
                    children: [
                      Checkbox(
                        value: selectAll,
                        onChanged: (val) {
                          setState(() {
                            selectAll = val ?? false;
                            if (val == true) {
                              selectedOrders.clear();
                              for (int i = 0; i < currentList.length; i++) {
                                final parent_status = (currentList[i]['parent_status']?.toString().toLowerCase().trim() ?? '');
                                if (parent_status != 'cancelled') {
                                  selectedOrders.add(i);
                                }
                              }
                            } else {
                              selectedOrders.clear();
                            }
                          });
                        },
                        activeColor: const Color(0xFF007AFF),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                      ),
                      const Text('Select All', style: TextStyle(fontFamily: 'SF Pro Display', fontWeight: FontWeight.w400, fontSize: 15)),
                      const Spacer(),
                      if (selectedOrders.isNotEmpty) ...[
                        GestureDetector(
                          onTap: () async {
                            
                            if (_activeFilters != null && _activeFilters!['order'] == 'Booked') {
                              customSnackBar('Error', 'This order is already booked, please try another.');
                              return;
                            }
                            bool anyBooked = selectedOrders.any((idx) =>
                              (currentList[idx]['parent_status']?.toString().toLowerCase() == 'booked')
                            );
                            if (anyBooked) {
                              customSnackBar('Error', 'The order is already booked, please try another CN.');
                              return;
                            }
                            
                            bool anyShipment = selectedOrders.any((idx) =>
                              currentList[idx]['is_shipment'] == '1'
                            );
                            if (anyShipment) {
                              customSnackBar('Error', 'Consignment no already generated. Please try another cn');
                              return;
                            }
                            
                            final selectedOrdersList = selectedOrders.map((i) => currentList[i]).toList();
                            
                            setState(() {
                              selectedOrders.clear();
                              selectAll = false;
                            });
                            final result = await Get.to(() => CreateCnScreen(orders: selectedOrdersList));
                            
                            if (result == true) {
                              setState(() {
                                isLoading = true;
                              });
                              await fetchOrders(reset: true, force: true);
                              setState(() {
                                isLoading = false;
                              });
                            }
                          },
                          child: const Text('Create CN', style: TextStyle(fontFamily: 'SF Pro Display', fontWeight: FontWeight.w500, fontSize: 15, color: Color(0xFF007AFF), decoration: TextDecoration.none)),
                        ),
                        const SizedBox(width: 16),
                        GestureDetector(
                          onTap: () {
                            final selectedList = selectedOrders.map((idx) => currentList[idx]).toList();
                            
                            
                            bool allNoShipment = selectedList.every((order) => order['is_shipment'] == '0');
                            
                            if (allNoShipment) {
                              
                              _showChangeStatusDialog(context, selectedList);
                            } else {
                              
                              
                              bool anyNoShipment = selectedList.any((order) => order['is_shipment'] == '0');
                              if (anyNoShipment) {
                                customSnackBar('Error', 'Consignment no not found!');
                                return;
                              }
                              final orderIds = selectedList.map((order) => order['id']?.toString() ?? '').where((id) => id.isNotEmpty).join(',');
                              final consignmentNos = selectedList.map((order) => order['consigment_no']?.toString() ?? '').where((cn) => cn.isNotEmpty).join(',');
                              final acno = _authService.getCurrentAcno();
                              if (acno == null || acno.isEmpty) {
                                customSnackBar('Error', 'Account number not found. Please log in again.');
                                return;
                              }
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => BulkTrackingScreen(
                                    acno: acno,
                                    orderIds: orderIds,
                                    consignmentNos: consignmentNos,
                                  ),
                                ),
                              );
                            }
                          },
                          child: Text(
                            selectedOrders.isNotEmpty && selectedOrders.every((idx) => currentList[idx]['is_shipment'] == '0') 
                              ? 'Change Status' 
                              : 'Bulk Tracking', 
                            style: TextStyle(fontFamily: 'SF Pro Display', fontWeight: FontWeight.w500, fontSize: 15, color: selectedOrders.isNotEmpty && selectedOrders.every((idx) => currentList[idx]['is_shipment'] == '0') 
                              ? Color(0xFF007AFF)
                              : Color(0xFF007AFF), 
                              decoration: TextDecoration.none)
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: 8), 
              
              Expanded(
                child: isLoading && orders.isEmpty
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFF007AFF)))
                  : RefreshIndicator(
                      onRefresh: _manualRefresh,
                      child: AnimationLimiter(
                        child: ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.only(bottom: 80), 
                          itemCount: ((_searchQuery != null && _searchQuery!.isNotEmpty) || _activeFilters != null ? _filteredOrders.length : orders.length) + (isPaginating && hasMore ? 1 : 0),
                          itemBuilder: (context, i) {
                            final list = ((_searchQuery != null && _searchQuery!.isNotEmpty) || _activeFilters != null ? _filteredOrders : orders);
                            if (i >= list.length) {
                              if (hasMore && list.isNotEmpty) {
                                return Center(child: Padding(
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  child: CircularProgressIndicator(color: Color(0xFF007AFF)),
                                ));
                              } else {
                                return const SizedBox.shrink();
                              }
                            }
                            final order = list[i];
                            return AnimationConfiguration.staggeredList(
                              position: i,
                              duration: const Duration(milliseconds: 450),
                              child: SlideAnimation(
                                verticalOffset: 50.0,
                                child: FadeInAnimation(
                                  child: Column(
                                    children: [
                                      Container(
                                        width: double.infinity,
                                        margin: const EdgeInsets.only(top: 4, bottom: 4),
                                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16), 
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF5F5F7),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                if ((order['parent_status']?.toString().toLowerCase().trim() ?? '') != 'cancelled')
                                                  Transform.translate(
                                                    offset: Offset(-8, 0), 
                                                    child: Checkbox(
                                                      value: selectedOrders.contains(i),
                                                      onChanged: (val) {
                                                        setState(() {
                                                          if (val == true) {
                                                            selectedOrders.add(i);
                                                          } else {
                                                            selectedOrders.remove(i);
                                                          }
                                                        });
                                                      },
                                                      activeColor: const Color(0xFF007AFF),
                                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                                      visualDensity: VisualDensity.compact,
                                                    ),
                                                  ),
                                                const SizedBox(width: 0),
                                                Padding(
                                                  padding: const EdgeInsets.only(top: 8),
                                                  child: Text(
                                                    '${order['id'] ?? ''}',
                                                    style: GoogleFonts.inter(fontWeight: FontWeight.w400, fontSize: 15),
                                                  ),
                                                ),
                                                const SizedBox(width: 12),
                                                if (order['status'] != null && order['status'].toString().isNotEmpty) ...[
                                                  if (order['parent_status'] != null && order['parent_status'].toString().isNotEmpty)
                                                    Column(
                                                      children: [
                                                        SizedBox(height: 6),
                                                        Container(
                                                          constraints: const BoxConstraints(minWidth: 60, maxWidth: 90),
                                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                                          decoration: BoxDecoration(
                                                            color: () {
                                                              final parent_status = order['parent_status']?.toString().toLowerCase().trim();
                                                              if (parent_status == 'cancelled') return Colors.red.withOpacity(0.1);
                                                              if (parent_status == 'deleted') return Colors.red.withOpacity(0.1);
                                                              if (parent_status == 'new') return const Color(0xFF1DA1F2).withOpacity(0.1);
                                                              if (parent_status == 'confirmed') return const Color.fromARGB(255, 36, 101, 170).withOpacity(0.1);
                                                              if (parent_status == 'booked') return const Color(0xFF8e24aa).withOpacity(0.1);
                                                              if (parent_status == 'pickup ready') return const Color(0xFF43A047).withOpacity(0.1);
                                                              if (parent_status == 'in transit') return const Color(0xFFea7317).withOpacity(0.1);
                                                              if (parent_status == 'delivered') return const Color(0xFF43A047).withOpacity(0.1);
                                                              if (parent_status == 'return to shipper') return const Color(0xFFf83245).withOpacity(0.1);
                                                              if (parent_status == 'failed attempt') return const Color(0xFFff7400).withOpacity(0.1);
                                                              if (parent_status == 'replacement') return const Color(0xFF66cccc).withOpacity(0.1);
                                                              return const Color(0xFF1DA1F2).withOpacity(0.1);
                                                            }(),
                                                            borderRadius: BorderRadius.circular(16),
                                                          ),
                                                          alignment: Alignment.center,
                                                          child: Text(
                                                            order['parent_status']?.toString().capitalize ?? '',
                                                            style: GoogleFonts.inter(
                                                            color: () {
                                                              final parent_status = order['parent_status']?.toString().toLowerCase().trim();
                                                              if (parent_status == 'cancelled') return Colors.red;
                                                              if (parent_status == 'deleted') return Colors.red;
                                                              if (parent_status == 'new') return const Color(0xFF1DA1F2);
                                                              if (parent_status == 'confirmed') return const Color(0xFF1DA1F2);
                                                              if (parent_status == 'booked') return const Color(0xFF8e24aa);
                                                              if (parent_status == 'pickup ready') return const Color(0xFF43A047);
                                                              if (parent_status == 'in transit') return const Color(0xFFea7317);
                                                              if (parent_status == 'delivered') return const Color(0xFF43A047);
                                                              if (parent_status == 'return to shipper') return const Color(0xFFf83245);
                                                              if (parent_status == 'failed attempt') return const Color(0xFFff7400);
                                                              if (parent_status == 'replacement') return const Color(0xFF66cccc);
                                                              return const Color(0xFF1DA1F2);
                                                            }(),
                                                              fontWeight: FontWeight.w500, 
                                                              fontSize: 15
                                                          ),
                                                            overflow: TextOverflow.ellipsis,
                                                          ),
                                                        ),
                                                      ],
                                                    )
                                                  else
                                                    Padding(
                                                      padding: const EdgeInsets.only(top: 8),
                                                      child: Text('-', style: GoogleFonts.inter(fontWeight: FontWeight.w400, fontSize: 15)),
                                                    ),
                                                  const SizedBox(width: 8),
                                                  Column(
                                                    children: [
                                                      SizedBox(height: 6),
                                                      Container(
                                                        constraints: const BoxConstraints(minWidth: 60, maxWidth: 90),
                                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                                        decoration: BoxDecoration(
                                                          color: () {
                                                            final status = order['status']?.toString().toLowerCase().trim();
                                                            if (status == 'on hold') return const Color(0xFFf2d016).withOpacity(0.1);
                                                            if (status == 'not answered') return const Color(0xFFff7400).withOpacity(0.1);
                                                            if (status == 'first call attempt') return const Color(0xFF1DA1F2).withOpacity(0.1);
                                                            if (status == 'second call attempt') return const Color(0xFF8e24aa).withOpacity(0.1);
                                                            if (status == 'calling on process') return const Color(0xFF43A047).withOpacity(0.1);
                                                            if (status == 'third call attempt') return const Color(0xFFea7317).withOpacity(0.1);
                                                            return const Color(0xFF1DA1F2).withOpacity(0.1);
                                                          }(),
                                                          borderRadius: BorderRadius.circular(16),
                                                        ),
                                                        alignment: Alignment.center,
                                                        child: Text(
                                                          order['status']?.toString().capitalize ?? '',
                                                          style: GoogleFonts.inter(
                                                          color: () {
                                                            final status = order['status']?.toString().toLowerCase().trim();
                                                            if (status == 'on hold') return Colors.black87;
                                                            if (status == 'not answered') return const Color(0xFFff7400);
                                                            if (status == 'first call attempt') return const Color(0xFF1DA1F2);
                                                            if (status == 'second call attempt') return const Color(0xFF8e24aa);
                                                            if (status == 'calling on process') return const Color(0xFF43A047);
                                                            if (status == 'third call attempt') return const Color(0xFFea7317);
                                                            return const Color(0xFF1DA1F2);
                                                          }(),
                                                            fontWeight: FontWeight.w500, 
                                                            fontSize: 15
                                                        ),
                                                          overflow: TextOverflow.ellipsis,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ] else if (order['parent_status'] != null && order['parent_status'].toString().isNotEmpty)
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment: CrossAxisAlignment.center,
                                                      children: [
                                                        SizedBox(height: 6),
                                                        Container(
                                                          constraints: const BoxConstraints(minWidth: 60, maxWidth: 90),
                                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                                          decoration: BoxDecoration(
                                                            color: () {
                                                              final parent_status = order['parent_status']?.toString().toLowerCase().trim();
                                                              if (parent_status == 'cancelled') return Colors.red.withOpacity(0.1);
                                                              if (parent_status == 'deleted') return Colors.red.withOpacity(0.1);
                                                              if (parent_status == 'new') return const Color(0xFF1DA1F2).withOpacity(0.1);
                                                              if (parent_status == 'confirmed') return const Color.fromARGB(255, 36, 101, 170).withOpacity(0.1);
                                                              if (parent_status == 'booked') return const Color(0xFF8e24aa).withOpacity(0.1);
                                                              if (parent_status == 'pickup ready') return const Color(0xFF43A047).withOpacity(0.1);
                                                              if (parent_status == 'in transit') return const Color(0xFFea7317).withOpacity(0.1);
                                                              if (parent_status == 'delivered') return const Color(0xFF43A047).withOpacity(0.1);
                                                              if (parent_status == 'return to shipper') return const Color(0xFFf83245).withOpacity(0.1);
                                                              if (parent_status == 'failed attempt') return const Color(0xFFff7400).withOpacity(0.1);
                                                              if (parent_status == 'replacement') return const Color(0xFF66cccc).withOpacity(0.1);
                                                              return const Color(0xFF1DA1F2).withOpacity(0.1);
                                                            }(),
                                                            borderRadius: BorderRadius.circular(16),
                                                          ),
                                                          alignment: Alignment.center,
                                                          child: Text(
                                                            order['parent_status']?.toString().capitalize ?? '',
                                                            style: GoogleFonts.inter(
                                                            color: () {
                                                              final parent_status = order['parent_status']?.toString().toLowerCase().trim();
                                                              if (parent_status == 'cancelled') return Colors.red;
                                                              if (parent_status == 'deleted') return Colors.red;
                                                              if (parent_status == 'new') return const Color(0xFF1DA1F2);
                                                              if (parent_status == 'confirmed') return const Color(0xFF1DA1F2);
                                                              if (parent_status == 'booked') return const Color(0xFF8e24aa);
                                                              if (parent_status == 'pickup ready') return const Color(0xFF43A047);
                                                              if (parent_status == 'in transit') return const Color(0xFFea7317);
                                                              if (parent_status == 'delivered') return const Color(0xFF43A047);
                                                              if (parent_status == 'return to shipper') return const Color(0xFFf83245);
                                                              if (parent_status == 'failed attempt') return const Color(0xFFff7400);
                                                              if (parent_status == 'replacement') return const Color(0xFF66cccc);
                                                              return const Color(0xFF1DA1F2);
                                                            }(),
                                                              fontWeight: FontWeight.w500, 
                                                              fontSize: 15
                                                          ),
                                                            overflow: TextOverflow.ellipsis,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  )
                                                else
                                                  Padding(
                                                    padding: const EdgeInsets.only(top: 8),
                                                    child: Text('-', style: GoogleFonts.inter(fontWeight: FontWeight.w400, fontSize: 15)),
                                                  ),
                                                Spacer(),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Expanded(
                                                  child: Row(
                                                    crossAxisAlignment: CrossAxisAlignment.center,
                                                    children: [
                                                      SizedBox(
                                                        width: 100,
                                                        child: Text('Name', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                                      ),
                                                      const SizedBox(width: 36),
                                                      Expanded(
                                                        child: Text((order['consignee_name'] ?? '').isEmpty ? '-' : (order['consignee_name'] ?? ''), style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Expanded(
                                                  child: Row(
                                                    crossAxisAlignment: CrossAxisAlignment.center,
                                                    children: [
                                                      SizedBox(
                                                        width: 100,
                                                        child: Text(order['is_shipment'] == '1' ? 'Booking Date' : 'Order Date', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                                      ),
                                                      const SizedBox(width: 36),
                                                      Expanded(
                                                        child: Text((() {
                                                          final dateField = order['is_shipment'] == '1' ? order['booking_date'] : order['created_at'];
                                                          return (dateField ?? '').isEmpty ? '-' : (dateField ?? '');
                                                        })(), style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Expanded(
                                                  child: Row(
                                                    crossAxisAlignment: CrossAxisAlignment.center,
                                                    children: [
                                                      SizedBox(
                                                        width: 100,
                                                        child: Text('Order Ref', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                                      ),
                                                      const SizedBox(width: 36),
                                                      Expanded(
                                                        child: Text((order['order_ref'] ?? '').toString().isEmpty ? '-' : order['order_ref']?.toString() ?? '', style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Expanded(
                                                  child: Row(
                                                    crossAxisAlignment: CrossAxisAlignment.center,
                                                    children: [
                                                      SizedBox(
                                                        width: 100,
                                                        child: Text('Contact', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                                      ),
                                                      const SizedBox(width: 36),
                                                      Expanded(
                                                        child: Text((order['consignee_contact'] ?? '').toString().isEmpty ? '-' : order['consignee_contact']?.toString() ?? '', style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Expanded(
                                                  child: Row(
                                                    crossAxisAlignment: CrossAxisAlignment.center,
                                                    children: [
                                                      SizedBox(
                                                        width: 100,
                                                        child: Text('Order Amount', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                                      ),
                                                      const SizedBox(width: 36),
                                                      Expanded(
                                                        child: Text((order['order_amount'] ?? '').toString().isEmpty ? '-' : 'Rs. ${order['order_amount']?.toString() ?? ''}', style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                            if (order['is_shipment'] != '0') ...[
                                              const SizedBox(height: 4),
                                              Row(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Expanded(
                                                    child: Row(
                                                      crossAxisAlignment: CrossAxisAlignment.center,
                                                      children: [
                                                        SizedBox(
                                                          width: 100,
                                                          child: Text('CN', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                                        ),
                                                        const SizedBox(width: 36),
                                                        Expanded(
                                                          child: Text((() {
                                                            final consignmentNo = order['consigment_no'];
                                                            
                                                            return (consignmentNo ?? '').toString().isEmpty ? '-' : consignmentNo?.toString() ?? '';
                                                          })(), style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              if (order['is_shipment'] == '1' && order['account_title'] != null && order['account_title'].toString().isNotEmpty) ...[
                                                const SizedBox(height: 4),
                                                Row(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Expanded(
                                                      child: Row(
                                                        crossAxisAlignment: CrossAxisAlignment.center,
                                                        children: [
                                                          SizedBox(
                                                            width: 100,
                                                            child: Text('Account', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                                          ),
                                                          const SizedBox(width: 36),
                                                          Expanded(
                                                            child: Text(order['account_title'].toString(), style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                              const SizedBox(height: 4),
                                              Row(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Expanded(
                                                    child: Row(
                                                      crossAxisAlignment: CrossAxisAlignment.center,
                                                      children: [
                                                        SizedBox(
                                                          width: order['courier_name'] != null && 
                                                                 order['courier_name'].toString().length > 10 
                                                               ? 113 
                                                               : 98,
                                                          child: Text('Courier', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                                        ),
                                                        const SizedBox(width: 26),
                                                        order['courier_name'] != null && order['courier_name'].toString().isNotEmpty
                                                        ? (() {
                                                            final courierName = order['courier_name'].toString();
                                                            final pngUrl = '${ApiConfig.assetPngBaseUrl}${Uri.encodeComponent(courierName.trim())}.png';
                                                            
                                                            
                                                            if (courierName.toLowerCase() == 'bluex') {
                                                              
                                                              return const SizedBox(height: 24); 
                                                            }
                                                            return (() {
                                                              final isManaged = courierName.toLowerCase().trim() == 'managed';
                                                              final courierId = order['courier_id']?.toString();
                                                              
                                                              
                                                              
                                                              return CourierLogoWidget(
                                                                pngUrl: courierName,
                                                                courierId: courierId,
                                                                accountTitle: order['account_title']?.toString(),
                                                                width: 78,
                                                                height: 36,
                                                                fit: BoxFit.contain,
                                                              );
                                                            })();
                                                          })()
                                                        : const SizedBox(height: 24),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                            ],
                                            const SizedBox(height: 4),
                                            Row(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Expanded(
                                                  child: Row(
                                                    crossAxisAlignment: CrossAxisAlignment.center,
                                                    children: [
                                                      if ((order['is_shipment'] != '1' && (order['parent_status']?.toString().toLowerCase() != 'cancelled')) || 
                                                          (order['is_shipment'] == '1' && (order['parent_status']?.toString().toLowerCase() != 'cancelled')))
                                                        Row(
                                                          crossAxisAlignment: CrossAxisAlignment.center,
                                                          children: [
                                                            SizedBox(
                                                              width: 100,
                                                              child: Text('Actions', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                                            ),
                                                            const SizedBox(width: 36),
                                                            
                                                            if (order['is_shipment'] != '1')
                                                              GestureDetector(
                                                                onTap: () async {
                                                                  
                                                                  setState(() {
                                                                    selectedOrders.clear();
                                                                    selectAll = false;
                                                                  });
                                                                  final result = await Get.to(() => QuickEditScreen(order: order));
                                                                  if (result == true) {
                                                                    await fetchOrders(reset: true, force: true);
                                                                    setState(() {});
                                                                  }
                                                                },
                                                                child: Row(
                                                                  children: [
                                                                    SvgPicture.asset(
                                                                      'assets/Edit.svg',
                                                                      width: 20,
                                                                      height: 20,
                                                                      color: const Color(0xFF007AFF),
                                                                    ),
                                                                    const SizedBox(width: 4),
                                                                    Text('Edit', style: GoogleFonts.inter(color: Colors.black, fontWeight: FontWeight.w500)),
                                                                  ],
                                                                ),
                                                              ),
                                                            
                                                            if (order['is_shipment'] != '1')
                                                              const SizedBox(width: 24),
                                                            
                                                            GestureDetector(
                                                              onTap: () async {
                                                                final confirmed = await showModalBottomSheet<bool>(
                                                                  context: context,
                                                                  isScrollControlled: true,
                                                                  backgroundColor: Colors.transparent,
                                                                  builder: (context) => _DeleteConfirmationBottomSheet(),
                                                                );
                                                                if (confirmed == true) {
                                                                  await _deleteOrder(order['id'].toString(), order: order);
                                                                }
                                                              },
                                                              child: Row(
                                                                children: [
                                                                  SvgPicture.asset(
                                                                    'assets/Delete.svg',
                                                                    width: 18,
                                                                    height: 18,
                                                                    color: const Color(0xFF007AFF),
                                                                  ),
                                                                  const SizedBox(width: 4),
                                                                  Text('Delete', style: GoogleFonts.inter(color: Colors.black, fontWeight: FontWeight.w500)),
                                                                ],
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),

                                            const SizedBox(height: 12), 
                                            GestureDetector(
                                              onTap: () {
                                                _showOrderDetailsBottomSheet(context, order);
                                              },
                                              child: Text(
                                                'View Details',
                                                style: GoogleFonts.inter(
                                                  color: const Color(0xFF007AFF),
                                                  fontWeight: FontWeight.w500,
                                                  fontSize: 14,
                                                  decoration: TextDecoration.none,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 8), 
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
              bottomNavigationBar: AppBottomBar(
                selectedIndex: 1,
                onHomeTap: () => Get.offAll(() => dash.DashboardScreen()),
                onOrderListTap: () {}, 
                onReportsTap: () => Get.to(() => report.ReportsScreen(from: 'order_list')),
                onMenuTap: () => Get.offAll(() => menu.MenuScreen()),
              ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: MediaQuery.of(context).viewInsets.bottom == 0
          ? const LayoutFAB(
              from: 'order_list',
              useNavigatorRemoveUntil: true,
              horizontalOffset: 8.0,
            )
          : null,
    ),
    );
  }

  void _showOrderDetailsBottomSheet(BuildContext context, dynamic order) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          width: double.infinity,
          padding: EdgeInsets.only(
            left: 0,
            right: 0,
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: AnimationLimiter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: AnimationConfiguration.toStaggeredList(
                    duration: const Duration(milliseconds: 500),
                    childAnimationBuilder: (widget) => SlideAnimation(
                      verticalOffset: 30.0,
                      child: FadeInAnimation(
                        child: widget,
                      ),
                    ),
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Text(
                                'Order Details',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 18,
                                  fontFamily: 'SF Pro Display',
                                ),
                              ),
                              const SizedBox(width: 12),
                              Container(
                                constraints: const BoxConstraints(minWidth: 70, maxWidth: 100),
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: () {
                                    final parent_status = order['parent_status']?.toString().toLowerCase().trim();
                                    if (parent_status == 'cancelled') return Colors.red.withOpacity(0.1);
                                    if (parent_status == 'booked') return const Color(0xFF8e24aa).withOpacity(0.1);
                                    if (parent_status == 'new') return const Color(0xFF1DA1F2).withOpacity(0.1);
                                    if (parent_status == 'pickup ready') return const Color(0xFF43A047).withOpacity(0.1);
                                    if (parent_status == 'in transit') return const Color(0xFFea7317).withOpacity(0.1);
                                    if (parent_status == 'out for delivery') return const Color(0xFFf2d016).withOpacity(0.1);
                                    if (parent_status == 'delivered')  return const Color(0xFF43A047).withOpacity(0.1);
                                    if (parent_status == 'shipped') return const Color(0xFF4191ff).withOpacity(0.1);
                                    if (parent_status == 'onroute') return const Color(0xFFf2d016).withOpacity(0.1);
                                    if (parent_status == 'confirmed')return const Color.fromARGB(255, 36, 101, 170).withOpacity(0.1);
                                    if (parent_status == 'accepted') return const Color(0xFF9b51e0).withOpacity(0.1);
                                    if (parent_status == 'rejected') return const Color(0xFFff7400).withOpacity(0.1);
                                    if (parent_status == 'returned') return const Color(0xFFf83245).withOpacity(0.1);
                                    if (parent_status == 'replacement') return const Color(0xFF66cccc).withOpacity(0.1);
                                    if (parent_status == 'error' || parent_status == 'badge-error') return const Color(0xFFf64e60).withOpacity(0.1);
                                    return const Color(0xFF1DA1F2).withOpacity(0.1);                                            
                                  }(),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  order['parent_status']?.toString().capitalize ?? '',
                                  style: GoogleFonts.inter(
                                  color: () {
                                    final parent_status = order['parent_status']?.toString().toLowerCase();
                                    if (parent_status == 'cancelled') return Colors.red;
                                    if (parent_status == 'booked') return Color(0xFF8e24aa); 
                                    if (parent_status == 'new') return Color(0xFF1DA1F2); 
                                    if (parent_status == 'pickup ready') return Color(0xFF43A047);
                                    if (parent_status == 'in transit') return const Color(0xFFea7317);
                                    if (parent_status == 'out for delivery') return Colors.black87;
                                    if (parent_status == 'delivered')  return Color(0xFF43A047);
                                    if (parent_status == 'shipped') return const Color(0xFF4191ff);
                                    if (parent_status == 'onroute') return Colors.black87;
                                    if (parent_status == 'confirmed')return const Color(0xFF1DA1F2);
                                    if (parent_status == 'accepted') return const Color(0xFF9b51e0);
                                    if (parent_status == 'rejected') return const Color(0xFFff7400);
                                    if (parent_status == 'returned') return const Color(0xFFf83245);
                                    if (parent_status == 'replacement') return const Color(0xFF66cccc);
                                    if (parent_status == 'error' || parent_status == 'badge-error') return const Color(0xFFf64e60);
                                    return const Color(0xFF1DA1F2);
                                  }(),
                                    fontWeight: FontWeight.w500, 
                                    fontSize: 15
                                ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      
                      _orderDetailRow('Order ID', order['id']?.toString() ?? ''),
                      SizedBox(height: 10),
                      _orderDetailRow('Name', order['consignee_name'] ?? ''),
                      SizedBox(height: 10),
                      _orderDetailRow('Contact', order['consignee_contact'] ?? ''),
                      SizedBox(height: 10),
                      _orderDetailRow('Address', order['consignee_address'] ?? ''),
                      SizedBox(height: 10),
                      _orderDetailRow('CN', order['consigment_no'] ?? ''),
                      SizedBox(height: 10),
                      _orderDetailRow('Order Amount', order['order_amount'] ?? ''),
                      SizedBox(height: 10),
                      _orderDetailRow('Booking Date', order['booking_date'] ?? ''),
                      SizedBox(height: 10),
                      _orderDetailRow('Create Date', order['created_at'] ?? ''),
                      SizedBox(height: 10),
                      _orderDetailRow('Store Name', order['store_name'] ?? ''),
                      if (order['is_shipment'] != '0') ...[
                        SizedBox(height: 10),
                        _orderDetailRow('Courier Name', order['courier_name'] ?? ''),
                      ],
                      SizedBox(height: 10),
                      _orderDetailRow('Payment Type', order['payment_type'] ?? ''),
                      SizedBox(height: 10),
                      _orderDetailRow('Tags', order['tags_name'] ?? ''),
                      SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          if (order['is_shipment'] != '0') ...[
                            SizedBox(
                              width: 90,
                              child: Text('Actions', style: GoogleFonts.inter(fontWeight: FontWeight.w500, fontSize: 15)),
                            ),
                            const SizedBox(width: 36),
                            GestureDetector(
                              onTap: () async {
                                String? acno = Get.find<AuthService>().getCurrentAcno();
                                if (acno == null || acno.isEmpty) {
                                  customSnackBar('Error', 'Account number not found. Please log in again.');
                                  return;
                                }
                                final int orderId = int.tryParse(order['id']?.toString() ?? '') ?? 0;
                                final String consignmentNo = order['consigment_no']?.toString() ?? '';
                                if (orderId == 0) {
                                  customSnackBar('Error', 'Order ID not found.');
                                  return;
                                }
                                if (consignmentNo.isEmpty) {
                                  customSnackBar('Error', 'Consignment No not found.');
                                  return;
                                }
                                final orderService = OrderService();
                                showDialog(
                                  context: context,
                                  barrierDismissible: false,
                                  builder: (_) => Center(child: CircularProgressIndicator()),
                                );
                                try {
                                  final payload = await orderService.fetchTrackingDetails(
                                    acno: acno,
                                    orderId: orderId,
                                    consignmentNo: consignmentNo,
                                  );
                                  Navigator.pop(context); 
                                  showModalBottomSheet(
                                    context: context,
                                    isScrollControlled: true,
                                    backgroundColor: Colors.transparent,
                                    builder: (context) {
                                      return Container(
                                        width: double.infinity,
                                        padding: EdgeInsets.only(
                                          left: 0,
                                          right: 0,
                                          bottom: MediaQuery.of(context).viewInsets.bottom,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                                          boxShadow: [],
                                        ),
                                        child: TrackingDetailsDialog(payload: payload!),
                                      );
                                    },
                                  );
                                } catch (e) {
                                  Navigator.pop(context); 
                                  showDialog(
                                    context: context,
                                    builder: (_) => AlertDialog(
                                      title: Text('Error'),
                                      content: Text(e.toString()),
                                    ),
                                  );
                                }
                              },
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SvgPicture.asset(
                                    'assets/Tracking.svg',
                                    width: 20,
                                    height: 20,
                                    color: const Color(0xFF007AFF),
                                  ),
                                  const SizedBox(width: 4),
                                  Text('Tracking', style: GoogleFonts.inter(color: Color(0xFF007AFF), fontWeight: FontWeight.w500)),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _orderDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 100,
          child: Text(label, style: GoogleFonts.inter(fontWeight: FontWeight.w500, fontSize: 14)),
        ),
        const SizedBox(width: 36),
        Expanded(
          child: Text(
            value.isEmpty ? '-' : value,
            style: GoogleFonts.inter(fontWeight: FontWeight.w300, fontSize: 13),
            textAlign: TextAlign.left,
          ),
        ),
      ],
    );
  }

  String _getDateRangeText() {
    final days = _endDate.difference(_startDate).inDays;
    final start = '${_startDate.day.toString().padLeft(2, '0')}-${_startDate.month.toString().padLeft(2, '0')}-${_startDate.year}';
    final end = '${_endDate.day.toString().padLeft(2, '0')}-${_endDate.month.toString().padLeft(2, '0')}-${_endDate.year}';
    return ' $start to $end';
  }

  Future<void> _manualRefresh() async {
    setState(() { selectedOrders.clear(); });
    setState(() { _isRefreshing = true; });
    await fetchOrders(reset: true, force: true);
    setState(() { _isRefreshing = false; });
  }

  void _showChangeStatusDialog(BuildContext context, List<dynamic> orders) async {
    Map<String, dynamic>? selectedStatus;

    
    final statusResult = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _StatusSelectDialog(
        items: const [], 
        initialValue: null,
        title: 'Select Status',
      ),
    );

    if (statusResult == null) return; 

    selectedStatus = statusResult;

    
    final user = _authService.currentUser.value;
    final acno = user?.acno ?? '';

    if (acno.isEmpty) {
      customSnackBar('Error', 'Account number not found. Please log in again.');
      return;
    }

    try {
      final dio = Dio();
      
      
      for (final order in orders) {
        final orderId = int.tryParse(order['id']?.toString() ?? '');
        final statusId = selectedStatus!['id'] as int?;
        
        if (orderId == null || statusId == null) {
          customSnackBar('Error', 'Invalid order ID or parent_status ID.');
          return;
        }

        final requestBody = {
          "acno": acno,
          "order_id": orderId,
          "status_id": statusId,
        };

        final response = await dio.post(
          ApiConfig.getEndpointUrl(ApiConfig.updateStatusEndpoint),
          data: requestBody,
          options: Options(
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${user?.apiKey ?? ''}',
            },
          ),
        );

        if (response.statusCode != 200 || (response.data['parent_status'] != 1 && response.data['success'] != true)) {
          customSnackBar('Error', 'Failed to update parent_status for order ${order['id']}: ${response.data['message'] ?? response.data['error'] ?? 'Unknown error'}');
          return;
        }
      }

      customSnackBar('Success', 'Status updated successfully for ${orders.length} order${orders.length > 1 ? 's' : ''}!');
      
      setState(() {
        selectedOrders.clear();
        selectAll = false;
      });
      await fetchOrders(reset: true);
      await fetchReportSummary();
    } catch (e) {
      customSnackBar('Error', e.toString());
    }
  }
}

class _StatusSelectDialog extends StatefulWidget {
  final List<String> items;
  final String? initialValue;
  final String title;

  const _StatusSelectDialog({Key? key, required this.items, required this.initialValue, required this.title}) : super(key: key);

  @override
  State<_StatusSelectDialog> createState() => _StatusSelectDialogState();
}

class _StatusSelectDialogState extends State<_StatusSelectDialog> {
  String? selected;
  String _search = '';
  List<Map<String, dynamic>> statusOptions = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    selected = widget.initialValue;
    _fetchStatusOptions();
  }

  Future<void> _fetchStatusOptions() async {
    try {
      final response = await Dio().post(
        ApiConfig.getEndpointUrl(ApiConfig.commonStatusEndpoint),
        data: {"status_type": "Customer Service"},
        options: Options(
          headers: {'Content-Type': 'application/json'},
        ),
      );
      
      if (response.statusCode == 200 && response.data != null) {
        final List<dynamic> data = response.data is List
            ? response.data
            : (response.data['data'] ?? []);
        setState(() {
          statusOptions = data.map((s) => {
            'name': (s['name'] ?? s['status_name'] ?? '').toString(),
            'id': int.tryParse(s['id']?.toString() ?? '') ?? 0,
          }).where((s) => (s['name'] as String).isNotEmpty && (s['id'] as int) > 0).toList();
          isLoading = false;
        });
      } else {
        
        setState(() {
          statusOptions = [];
          isLoading = false;
        });
      }
    } catch (e) {
      
      setState(() {
        statusOptions = [];
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredItems = statusOptions.where((item) => item['name']!.toLowerCase().contains(_search.toLowerCase())).toList();
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          
          Container(
            margin: const EdgeInsets.only(top: 8),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          
          Flexible(
            child: AnimationLimiter(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: AnimationConfiguration.toStaggeredList(
                      duration: const Duration(milliseconds: 400),
                      childAnimationBuilder: (widget) => SlideAnimation(
                        verticalOffset: 30.0,
                        child: FadeInAnimation(
                          child: widget,
                        ),
                      ),
                      children: [
                        Text(widget.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black)),
                        const SizedBox(height: 12),
                        TextField(
                          decoration: InputDecoration(
                            hintText: 'Search parent_status...',
                            prefixIcon: const Icon(Icons.search_rounded, color: Colors.black),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          onChanged: (val) => setState(() => _search = val),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 300,
                          child: isLoading
                              ? const Center(child: CircularProgressIndicator())
                              : filteredItems.isEmpty
                                  ? const Center(child: Text('No parent_status options found'))
                                  : ListView.separated(
                                      itemCount: filteredItems.length,
                                      separatorBuilder: (_, __) => Container(
                                        height: 1,
                                        color: Colors.black.withOpacity(0.08),
                                        margin: const EdgeInsets.symmetric(horizontal: 8),
                                      ),
                                      itemBuilder: (context, i) {
                                        final item = filteredItems[i];
                                        final isSelected = selected == item['name'];
                                        return ListTile(
                                          title: Text(item['name']!),
                                          trailing: isSelected
                                              ? const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFF007AFF), size: 18)
                                              : null,
                                          onTap: () {
                                            setState(() {
                                              selected = item['name'];
                                            });
                                            Navigator.of(context).pop(item);
                                          },
                                          selected: isSelected,
                                          selectedTileColor: const Color(0xFFE6F0FF),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                        );
                                      },
                                    ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryColumn extends StatelessWidget {
  final String label;
  final String value;
  const _SummaryColumn({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontFamily: 'SF Pro Display', fontWeight: FontWeight.w500, fontSize: 16, color: Colors.black)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontFamily: 'SF Pro Display', fontWeight: FontWeight.w300, fontSize: 12, color: Color(0xFF8E8E93))),
      ],
    );
  }
}



class _DeleteConfirmationBottomSheet extends StatelessWidget {
  const _DeleteConfirmationBottomSheet({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        left: 0,
        right: 0,
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFE6F0FF),
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(32),
              child: SvgPicture.asset(
                'assets/Delete.svg',
                width: 64,
                height: 64,
                color: const Color(0xFF007AFF),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Are you Sure?',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 22, color: Colors.black),
            ),
            const SizedBox(height: 8),
            const Text(
              'You want to delete this order',
              style: TextStyle(fontWeight: FontWeight.w400, fontSize: 15, color: Color(0xFF8E8E93)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF3F4F6),
                      foregroundColor: const Color(0xFF111827),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15)),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF007AFF),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Delete', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15, color: Colors.white)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

 