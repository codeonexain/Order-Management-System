import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../network/order_service.dart';
import '../services/auth_service.dart';
import '../services/connectivity_service.dart';
import '../widgets/connectivity_wrapper.dart';
import 'filter_screen.dart';
import 'dashboard_screen.dart' as dash;
import 'menu.dart' as menu;
import 'report.dart' as report;
import '../widgets/custom_date_selector.dart';
import 'ageing_report_filter_screen.dart';
import '../utils/custom_snackbar.dart';
import 'order_list_screen.dart';
import 'create_order.dart';
import '../utils/Layout/app_bottom_bar.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../widgets/courier_logo_widget.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import '../config/api_config.dart';

class AgeingReportScreen extends StatefulWidget {
  const AgeingReportScreen({Key? key}) : super(key: key);

  @override
  State<AgeingReportScreen> createState() => _AgeingReportScreenState();
}

class _AgeingReportScreenState extends State<AgeingReportScreen> {
  
  int booked = 0;
  int arrival = 0;
  int inTransit = 0;
  int failed = 0;

  List<Map<String, dynamic>> orders = [];
  bool isLoading = false; 
  final Set<int> expanded = {};
  
  String? _searchQuery;
  List<Map<String, dynamic>> _filteredOrders = [];
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final AuthService _authService = Get.find<AuthService>();

  
  DateTime startDate = DateTime.now().subtract(const Duration(days: 3));
  DateTime endDate = DateTime.now();

  
  String? filterAgeing;
  List<String> filterStatuses = []; 
  List<String> filterCouriers = []; 
  List<String> filterCities = []; 
  String? filterAgeingType = 'courier';

  
  static Map<String, dynamic>? _lastParams;
  static List<Map<String, dynamic>>? _cachedOrders;

  
  static void clearAllAgeingReportCaches() {
    _lastParams = null;
    _cachedOrders = null;
  }

  
  void _restoreOrFetchAgeingReport() async {
    final acno = _authService.getCurrentAcno();
    final params = {
      'acno': acno,
      'startDate': _formatDate(startDate),
      'endDate': _formatDate(endDate),
      'filterAgeing': filterAgeing,
      'filterStatuses': filterStatuses,
      'filterCouriers': filterCouriers,
      'filterCity': filterCities,
      'ageingType': filterAgeingType,
    };
    if (_lastParams != null && _cachedOrders != null && _lastParams.toString() == params.toString()) {
      setState(() {
        orders = List<Map<String, dynamic>>.from(_cachedOrders!);
        _applySearch();
      });
      await fetchSummary(); 
      return;
    }
    await fetchAllData(force: true);
  }

  @override
  void initState() {
    super.initState();
    
    _filteredOrders = [];
    _restoreOrFetchAgeingReport();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadUserDataAndFetchData() async {
    
    if (_authService.currentUser.value == null) {
      await _authService.loadUserData();
    }
    await fetchAllData();
  }

  void _onSearchChanged() {
    setState(() {
      _searchQuery = _searchController.text;
      _applySearch();
    });
  }

  Future<void> fetchAllData({bool force = false}) async {
    final acno = _authService.getCurrentAcno();
    final params = {
      'acno': acno,
      'startDate': _formatDate(startDate),
      'endDate': _formatDate(endDate),
      'filterAgeing': filterAgeing,
      'filterStatuses': filterStatuses,
      'filterCouriers': filterCouriers,
      'filterCity': filterCities,
      'ageingType': filterAgeingType,
    };
    if (!force && _lastParams != null && _cachedOrders != null &&
        _lastParams.toString() == params.toString()) {
      setState(() {
        orders = List<Map<String, dynamic>>.from(_cachedOrders!);
        _applySearch();
      });
      await fetchSummary(); 
      return;
    }
    
    
    setState(() {
      isLoading = true;
    });
    
    _lastParams = params;
    try {
      await Future.wait([
        fetchSummary(),
        fetchAgeingReport(force: force),
      ]);
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> fetchSummary() async {
    try {
      final acno = _authService.getCurrentAcno();
      if (acno == null) return;

      final summary = await OrderService.fetchReportSummary(
        acno: acno,
        startDate: _formatDate(startDate),
        endDate: _formatDate(endDate),
        module: 'ageing_report',
      );
      setState(() {
        booked = int.tryParse(summary['booked_orders_count'] ?? '0') ?? 0;
        arrival = int.tryParse(summary['arrival_orders_count'] ?? '0') ?? 0;
        inTransit = int.tryParse(summary['intransit_orders_count'] ?? '0') ?? 0;
        failed = int.tryParse(summary['failed_orders_count'] ?? '0') ?? 0;
      });
    } catch (e) {
      
    }
  }

  Future<void> fetchAgeingReport({bool force = false}) async {
    try {
      final acno = _authService.getCurrentAcno();
      if (acno == null) {
        return;
      }

      
              final ageingType = (filterAgeingType ?? 'courier').toLowerCase();

      
      final data = await OrderService.fetchAgeingReport(
        acno: acno,
        startLimit: 1,
        endLimit: 50000,
        startDate: _formatDate(startDate),
        endDate: _formatDate(endDate),
        ageingType: ageingType,
        
        
        
        
      );
      
      
      if (data.isNotEmpty) {
        
      }
      
      
      List<Map<String, dynamic>> filteredData = data;
      
      
      if (filterAgeing != null) {
        filteredData = filteredData.where((order) {
          final noOfDays = int.tryParse(order['no_of_days']?.toString() ?? '0') ?? 0;
          switch (filterAgeing!.toLowerCase()) {
            case '0-3 days':
              return noOfDays >= 0 && noOfDays <= 3;
            case '4-7 days':
              return noOfDays >= 4 && noOfDays <= 7;
            case '8-15 days':
              return noOfDays >= 8 && noOfDays <= 15;
            case '16+ days':
              return noOfDays >= 16;
            default:
              return true;
          }
        }).toList();
      }
      
      
      if (filterStatuses.isNotEmpty) {
        filteredData = filteredData.where((order) {
          final orderStatus = order['status_name']?.toString().toLowerCase().trim();
          return filterStatuses.any((status) => 
            orderStatus == status.toLowerCase().trim()
          );
        }).toList();
      }
      
      
      if (filterCouriers.isNotEmpty) {
        

        
        filteredData = filteredData.where((order) {
          final orderCourierName = order['courier_name']?.toString().toLowerCase().trim();
          final orderAccountTitle = order['account_title']?.toString().toLowerCase().trim();
          
          
          bool matches = false;
          for (final filterCourier in filterCouriers) {
            final filterCourierLower = filterCourier.toLowerCase().trim();
            
            
            if (filterCourierLower.contains('managed')) {
              if (orderAccountTitle != null && orderAccountTitle.contains('managed')) {
                matches = true;
              
                break;
              }
            }
            
            else {
              
              if (orderCourierName == filterCourierLower) {
                
                if (orderAccountTitle == null || !orderAccountTitle.contains('managed')) {
                  matches = true;
                  
                  break;
                }
              }
              
              
              if (!matches && filterCourierLower.contains('(') && filterCourierLower.contains(')')) {
                final regex = RegExp(r'\(([^)]+)\)');
                final match = regex.firstMatch(filterCourierLower);
                if (match != null) {
                  final extractedCourier = match.group(1)?.toLowerCase().trim();
                  if (orderCourierName == extractedCourier) {
                    
                    if (orderAccountTitle == null || !orderAccountTitle.contains('managed')) {
                      matches = true;
                      
                      break;
                    }
                  }
                }
              }
              
              
              if (!matches && orderCourierName != null && orderCourierName.isNotEmpty) {
                if (orderCourierName.contains(filterCourierLower) || filterCourierLower.contains(orderCourierName)) {
                  
                  if (orderAccountTitle == null || !orderAccountTitle.contains('managed')) {
                    matches = true;
                    
                    break;
                  }
                }
              }
            }
          }
          
          
          if (orderCourierName != null && orderCourierName.isNotEmpty) {
            
          }
          
          return matches;
        }).toList();
        
        
      }
      
      
      if (filterCities.isNotEmpty) {
        filteredData = filteredData.where((order) {
          final orderCity = order['city_name']?.toString().toLowerCase().trim();
          return filterCities.any((city) => 
            orderCity == city.toLowerCase().trim()
          );
        }).toList();
      }
      
      if (filteredData.isNotEmpty) {
       
      }
      
      setState(() {
        orders = filteredData;
        _cachedOrders = List<Map<String, dynamic>>.from(filteredData); 
        _applySearch();
      });
    } catch (e) {
      
     
    }
  }

  void _applySearch() {
    if (_searchQuery != null && _searchQuery!.isNotEmpty) {
      _filteredOrders = orders.where((order) {
        return order.values.any((v) => v != null && v.toString().toLowerCase().contains(_searchQuery!.toLowerCase()));
      }).toList();
    } else {
      _filteredOrders = orders;
    }
  }

  String _formatDate(DateTime date) {
    return " ${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
  }

  String _formatOrderDate(String? dateString) {
    if (dateString == null || dateString.isEmpty) return '-';
    
    try {
      // Try to parse the date string
      final date = DateTime.tryParse(dateString);
      if (date != null) {
        // Format to show only date (YYYY-MM-DD)
        return "${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
      }
      
      // If parsing fails, try to extract just the date part if it contains time
      if (dateString.contains(' ')) {
        final datePart = dateString.split(' ')[0];
        if (datePart.contains('-') && datePart.split('-').length == 3) {
          return datePart;
        }
      }
      
      // Return original if no parsing possible
      return dateString;
    } catch (e) {
      return dateString;
    }
  }

  Future<void> _openDateSelector() async {
    final picked = await showModalBottomSheet<DateTimeRange>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        width: MediaQuery.of(context).size.width,
        height: MediaQuery.of(context).size.height * 0.6,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: CustomDateSelector(
          initialStartDate: startDate,
          initialEndDate: endDate,
        ),
      ),
    );
    if (picked != null) {
      setState(() {
        startDate = picked.start;
        endDate = picked.end;
      });
      fetchAllData();
    }
  }

  String _getAgeingReportFilterSummary() {
    final summary = <String>[];
    
    if (filterAgeingType != null && filterAgeingType!.isNotEmpty) {
      final ageingTypeLabel = filterAgeingType![0].toUpperCase() + filterAgeingType!.substring(1);
      summary.add('Ageing Type: $ageingTypeLabel');
    }
    if (filterAgeing != null) summary.add('Ageing: $filterAgeing');
    if (filterStatuses.isNotEmpty) summary.add('Statuses: ${filterStatuses.join(", ")}');
    if (filterCouriers.isNotEmpty) summary.add('Couriers: ${filterCouriers.join(", ")}');
    if (filterCities.isNotEmpty) summary.add('Cities: ${filterCities.join(", ")}');
    
    
    final currentList = (_searchQuery != null && _searchQuery!.isNotEmpty) ? _filteredOrders : orders;
    final count = currentList.length;
    final summaryString = summary.where((s) => s.isNotEmpty).join(", ");
    return summaryString.isNotEmpty ? (summaryString + (count > 0 ? ' ($count)' : '')) : (count > 0 ? '($count)' : '');
  }

  String? _getCourierLogoUrl(String? courierName) {
    if (courierName == null || courierName.isEmpty) return null;
    return '${ApiConfig.assetBaseUrl}${Uri.encodeComponent(courierName.trim())}.svg';
  }

  Future<void> _manualRefresh() async {
    await fetchAllData(force: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          
          foregroundColor: Colors.black,
          surfaceTintColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.black, size: 22),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: const Text(
            'Ageing Report',
            style: TextStyle(
              fontFamily: 'SF Pro Display',
              fontWeight: FontWeight.w600,
              fontSize: 20,
              color: Colors.black,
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
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => AgeingReportFilterScreen(
                                             onApply: (filters) {
                         setState(() {
                           filterAgeing = filters['ageing'];
                           
                           final statusFilter = filters['status'];
                           if (statusFilter is String && statusFilter.isNotEmpty) {
                             filterStatuses = [statusFilter];
                           } else if (statusFilter is List<String>) {
                             filterStatuses = List<String>.from(statusFilter);
                           } else {
                             filterStatuses = [];
                           }
                           
                           final courierFilter = filters['courier'];
                           if (courierFilter is String && courierFilter.isNotEmpty) {
                             filterCouriers = [courierFilter];
                           } else if (courierFilter is List<String>) {
                             filterCouriers = List<String>.from(courierFilter);
                           } else {
                             filterCouriers = [];
                           }
                           
                           final cityFilter = filters['city'];
                           if (cityFilter is String && cityFilter.isNotEmpty) {
                             filterCities = [cityFilter];
                           } else if (cityFilter is List<String>) {
                             filterCities = List<String>.from(cityFilter);
                           } else {
                             filterCities = [];
                           }
                           filterAgeingType = (filters['ageingType'] as String?)?.toLowerCase() ?? 'courier';
                         });
                                                 

                        fetchAllData();
                        
                        customSnackBar('Success', 'Filters applied successfully');
                      },
                                             onReset: () {
                         setState(() {
                           filterAgeing = null;
                           filterStatuses.clear();
                           filterCouriers.clear();
                           filterCities.clear();
                           filterAgeingType = 'courier';
                         });
                        fetchAllData();
                        
                        customSnackBar('Success', 'Filters reset successfully');
                      },
                      initialFilters: {
                        'ageing': filterAgeing,
                        'status': filterStatuses,
                        'courier': filterCouriers,
                        'city': filterCities,
                        'ageingType': filterAgeingType,
                      },
                    ),
                  ),
                );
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
                  builder: (context) => Container(
                    width: MediaQuery.of(context).size.width,
                    height: MediaQuery.of(context).size.height * 0.6,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    child: CustomDateSelector(
                      initialStartDate: startDate,
                      initialEndDate: endDate,
                    ),
                  ),
                );
                if (picked != null) {
                  setState(() {
                    startDate = picked.start;
                    endDate = picked.end;
                  });
                  fetchAllData();
                }
              },
            ),
          ],
        ),
        body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF007AFF)))
          : GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () {
                FocusScope.of(context).unfocus();
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
                
                Padding(
                  padding: const EdgeInsets.only(bottom: 4, top: 8),
                  child: Text(
                    _getDateRangeFormatted(),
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
                
                                 
                 if (filterAgeing != null || filterStatuses.isNotEmpty || filterCouriers.isNotEmpty || filterCities.isNotEmpty || filterAgeingType != null) ...[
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
                      _getAgeingReportFilterSummary(),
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
                        filterAgeing = null;
                        filterStatuses.clear();
                        filterCouriers.clear();
                                                   filterCities.clear();
                        filterAgeingType = 'courier';
                      });
                      await fetchAllData();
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
                  _SummaryColumn(label: 'Booked', value: booked.toString()),
                  _SummaryColumn(label: 'Arrival', value: arrival.toString()),
                  _SummaryColumn(label: 'In Transit', value: inTransit.toString()),
                  _SummaryColumn(label: 'Failed', value: failed.toString()),
                ],
              ),
            ),
            const SizedBox(height: 8),
            
            Expanded(
              child: RefreshIndicator(
                        onRefresh: _manualRefresh,
                          child: AnimationLimiter(
                            child: ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.only(bottom: 80, top: 8),
                          itemCount: (_searchQuery != null && _searchQuery!.isNotEmpty ? _filteredOrders : orders).length,
                          itemBuilder: (context, i) {
                            final order = (_searchQuery != null && _searchQuery!.isNotEmpty ? _filteredOrders : orders)[i];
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
                                                    Expanded(
                                                      child: Padding(
                                                        padding: const EdgeInsets.only(top: 8),
                                                        child: Text(
                                                          'Order ID: ${order['id'] ?? ''}',
                                                          style: GoogleFonts.inter(fontWeight: FontWeight.w400, fontSize: 15),
                                                        ),
                                                      ),
                                                    ),
                                                    Column(
                                                      children: [
                                                        const SizedBox(height: 6),
                                          Builder(
                                            builder: (context) {
                                              final status = (order['status_name']?.toString() ?? order['status']?.toString() ?? '').trim();
                                                            final bgColor = _statusColor(status).withOpacity(0.1);
                                                            final txtColor = _statusColor(status);
                                              return Container(
                                                constraints: const BoxConstraints(minWidth: 60, maxWidth: 90),
                                                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: bgColor,
                                                  borderRadius: BorderRadius.circular(16),
                                                ),
                                                alignment: Alignment.center,
                                                child: Text(
                                                  status.isNotEmpty
                                                      ? (() {
                                                          final s = status.toLowerCase();
                                                          if (s == 'booked') return 'Booked';
                                                                        if (s == 'arrival') return 'Arrival';
                                                                        if (s == 'in transit') return 'In Transit';
                                                                        if (s == 'failed') return 'Failed';
                                                                        return status.capitalize ?? status;
                                                        })()
                                                                    : '-',
                                                                style: GoogleFonts.inter(color: txtColor, fontWeight: FontWeight.w500, fontSize: 15),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              );
                                            },
                                          ),
                                        ],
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
                                                            child: Text(() {
                                                              final status = (order['status_name']?.toString() ?? order['status']?.toString() ?? '').toLowerCase().trim();
                                                              return (status == 'booked' || status == 'pickup ready' || status == 'confirmed') ? 'Booking Date' : 'Order Date';
                                                            }(), style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                                ),
                                                          const SizedBox(width: 36),
                                                Expanded(
                                                            child: Text(() {
                                                              final status = (order['status_name']?.toString() ?? order['status']?.toString() ?? '').toLowerCase().trim();
                                                              if (status == 'booked' || status == 'pickup ready' || status == 'confirmed') {
                                                                return (order['shipment_date'] ?? '').isEmpty ? '-' : _formatOrderDate(order['shipment_date']);
                                                              } else {
                                                                return (order['order_date'] ?? '').isEmpty ? '-' : _formatOrderDate(order['order_date']);
                                                              }
                                                            }(), style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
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
                                                            child: Text(() {
                                                              final status = (order['status_name']?.toString() ?? order['status']?.toString() ?? '').toLowerCase().trim();
                                                              return (status == 'pickup' || status == 'booked' || status == 'confirmed' || status == 'pickup ready') ? 'CN' : 'City';
                                                            }(), style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                                          ),
                                                          const SizedBox(width: 36),
                                                          Expanded(
                                                            child: Text(() {
                                                              final status = (order['status_name']?.toString() ?? order['status']?.toString() ?? '').toLowerCase().trim();
                                                              if (status == 'pickup' || status == 'booked' || status == 'confirmed' || status == 'pickup ready') {
                                                                final consignmentNo = order['consigment_no'] ?? '';
                                                                return consignmentNo.toString().isEmpty ? '-' : consignmentNo.toString();
                                                              } else {
                                                                final cityName = order['city_name'] ?? '';
                                                                return cityName.toString().isEmpty ? '-' : cityName.toString();
                                                              }
                                                            }(), style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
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
                                                const SizedBox(height: 4),
                                                Row(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Expanded(
                                                      child: Row(
                                                        crossAxisAlignment: CrossAxisAlignment.center,
                                                        children: [
                                                          SizedBox(
                                                                                                                         width: (() {
                                                               final status = (order['status_name']?.toString() ?? order['status']?.toString() ?? '').toLowerCase().trim();
                                                               if (status == 'booked' || status == 'pickup ready' || status == 'confirmed') {
                                                                 return order['courier_name'] != null &&
                                                                        order['courier_name'].toString().length > 10
                                                                      ? 113.0
                                                                      : 98.0;
                                                               } else {
                                                                 return 107.0; 
                                                               }
                                                             }()),
                                                            child: Text(() {
                                                              final status = (order['status_name']?.toString() ?? order['status']?.toString() ?? '').toLowerCase().trim();
                                                              return (status == 'booked' || status == 'pickup ready' || status == 'confirmed') ? 'Courier' : 'Store';
                                                            }(), style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                                          ),
                                                                                                                     SizedBox(
                                                             width: (() {
                                                               final status = (order['status_name']?.toString() ?? order['status']?.toString() ?? '').toLowerCase().trim();
                                                               return (status == 'booked' || status == 'pickup ready' || status == 'confirmed') ? 26.0 : 30.0;
                                                             }()),
                                                           ),
                                                          (() {
                                                            final status = (order['status_name']?.toString() ?? order['status']?.toString() ?? '').toLowerCase().trim();
                                                            if (status == 'booked' || status == 'pickup ready' || status == 'confirmed') {
                                                              
                                                              if (order['courier_name'] != null && order['courier_name'].toString().isNotEmpty) {
                                                                final pngUrl = order['courier_name'].toString();
                                                                final isManaged = pngUrl.toLowerCase().trim() == 'managed';
                                                                final courierId = order['courier_id']?.toString();
                                                                
                                                                
                                                                
                                                                return CourierLogoWidget(
                                                                  pngUrl: pngUrl,
                                                                  courierId: courierId,
                                                                  accountTitle: order['account_title']?.toString(),
                                                                  width: 78,
                                                                  height: 36,
                                                                  fit: BoxFit.contain,
                                                                );
                                                              } else {
                                                                return const SizedBox(height: 24);
                                                              }
                                                                                                                         } else {
                                                               
                                                               final storeName = order['store_name'] ?? '';
                                                               return Expanded(
                                                                 child: Text(
                                                                   storeName.toString().isEmpty ? '-' : storeName.toString(),
                                                                   style: GoogleFonts.inter(fontWeight: FontWeight.w300),
                                                                 ),
                                                               );
                                                             }
                                                          })(),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 12),
                                                GestureDetector(
                                                  onTap: () {
                                                    _showAgeingReportDetailsBottomSheet(context, order);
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
        selectedIndex: 2,
        onHomeTap: () {
          Get.offAll(() => dash.DashboardScreen());
        },
        onMenuTap: () {
          Get.offAll(() => menu.MenuScreen());
        },
        onReportsTap: () {
          Get.offAll(() => report.ReportsScreen());
        },
        onOrderListTap: () {
          Get.to(() => OrderListScreen(from: 'ageing_report'));
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: MediaQuery.of(context).viewInsets.bottom == 0
          ? FloatingActionButton(
              onPressed: () {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => CreateOrderScreen(from: 'ageing_report')),
                  (route) => false,
                );
              },
              backgroundColor: const Color(0xFF0A253B),
              elevation: 4,
              shape: const CircleBorder(),
                child: SvgPicture.asset(
  'assets/Create Order.svg',
  width: 28,
  height: 28,
  color: Colors.white,
),
            )
          : null,
    );
  }

  Widget _infoRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('$label:', style: const TextStyle(fontWeight: FontWeight.w500)),
            ),
          ),
          Expanded(
            flex: 3,
            child: Align(
              alignment: Alignment.center,
              child: Text(value?.toString() ?? ''),
            ),
          ),
        ],
      ),
    );
  }

  String _getDateRangeFormatted() {
    String format(DateTime d) =>
        '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';
    return '${format(startDate)} to ${format(endDate)}';
  }

  void _showAgeingReportDetailsBottomSheet(BuildContext context, Map<String, dynamic> order) {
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
                                'Details',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 18,
                                  fontFamily: 'SF Pro Display',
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
                      _ageingReportDetailRow('Order ID', order['id']?.toString() ?? ''),
                      const SizedBox(height: 10),
                      _ageingReportDetailRow('Name', order['consignee_name']?.toString() ?? ''),
                      const SizedBox(height: 10),
                      _ageingReportDetailRow('Contact', order['consignee_contact']?.toString() ?? ''),
                      const SizedBox(height: 10),
                      _ageingReportDetailRow('Date', _formatOrderDate(order['order_date'])),
                      const SizedBox(height: 10),
                      _ageingReportDetailRow('Booking Date', _formatOrderDate(order['shipment_date'])),
                      const SizedBox(height: 10),
                      _ageingReportDetailRow('City', order['city_name']?.toString() ?? ''),
                      const SizedBox(height: 10),
                      _ageingReportDetailRow('Web Order ID', order['order_ref']?.toString() ?? ''),
                      const SizedBox(height: 10),
                      _ageingReportDetailRow('Store', order['store_name']?.toString() ?? ''),
                      const SizedBox(height: 10),
                      _ageingReportDetailRow(
                        'Payment Type',
                        order['payment_method_id'] == '1'
                            ? 'COD'
                            : order['payment_method_id'] == '2'
                                ? 'CC'
                                : (order['payment_type']?.toString() ?? ''),
                      ),
                      const SizedBox(height: 10),
                      if (order['payment_method_id'] == '1')
                        _ageingReportDetailRow('COD Amount', order['order_amount']?.toString() ?? '')
                      else if (order['payment_method_id'] == '2')
                        _ageingReportDetailRow('CC Amount', order['order_amount']?.toString() ?? ''),
                      const SizedBox(height: 10),
                      _ageingReportDetailRow('Account', order['account_title']?.toString() ?? ''),
                      const SizedBox(height: 10),
                      _ageingReportDetailRow('CN', order['consigment_no']?.toString() ?? ''),
                      const SizedBox(height: 10),
                      _ageingReportDetailRow(
                        'No of Days',
                        () {
                          if (filterAgeingType == 'order') {
                            final statusDays = order['status_activity_days']?.toString();
                            final orderDays = order['order_activity_days']?.toString();
                            if (statusDays != null && orderDays != null && statusDays.isNotEmpty && orderDays.isNotEmpty) {
                              return '$statusDays/$orderDays';
                            } else {
                              return statusDays ?? orderDays ?? '';
                            }
                          } else if (filterAgeingType == 'courier') {
                            final statusDays = order['status_activity_days']?.toString();
                            final bookingDays = order['booking_activity_days']?.toString();
                            if (statusDays != null && bookingDays != null && statusDays.isNotEmpty && bookingDays.isNotEmpty) {
                              return '$statusDays/$bookingDays';
                            } else {
                              return statusDays ?? bookingDays ?? '';
                            }
                          } else {
                            return order['no_of_days']?.toString() ?? '';
                          }
                        }(),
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

  Widget _ageingReportDetailRow(String label, String value) {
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
}

class _SummaryColumn extends StatelessWidget {
  final String label;
  final String value;
  const _SummaryColumn({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontFamily: 'SF Pro Display', fontWeight: FontWeight.w700, fontSize: 16, color: Colors.black)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontFamily: 'SF Pro Display', fontWeight: FontWeight.w300, fontSize: 13, color: Color(0xFF8E8E93))),
      ],
    );
  }
} 

Widget _defListRowAgeing(String label, dynamic value) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      SizedBox(
        width: 100,
        child: Text(label, style: TextStyle(fontWeight: FontWeight.w400, fontSize: 14, color: Colors.black)),
      ),
      const SizedBox(width: 36), 
      Expanded(
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(value?.toString() ?? '', style: TextStyle(fontWeight: FontWeight.w300, fontSize: 14)),
        ),
      ),
    ],
  );
} 

Color _statusColor(String? status) {
  final s = status?.toLowerCase().trim();
  
  // New comprehensive status color mapping
  if (s == 'cancelled' || s == 'deleted') return const Color(0xFF464646);
  if (s == 'booked') return const Color(0xFF8e24aa); 
  if (s == 'new') return const Color(0xFF1DA1F2); 
  if (s == 'pickup ready') return const Color(0xFF43A047); 
  if (s == 'in transit') return const Color(0xFFea7317);
  if (s == 'out for delivery') return const Color(0xFFf2d016);
  if (s == 'delivered') return const Color(0xFF15ad38);
  if (s == 'shipped') return const Color(0xFF4191ff);
  if (s == 'onroute') return const Color(0xFFf2d016);
  if (s == 'accepted') return const Color(0xFF9b51e0);
  if (s == 'rejected') return const Color(0xFFff7400);
  if (s == 'returned') return const Color(0xFFf83245);
  if (s == 'replacement') return const Color(0xFF66cccc);
  if (s == 'error' || s == 'badge-error') return const Color(0xFFf64e60);
  
  // Default color for unknown statuses
  return const Color(0xFF8e24aa);
}

Color _statusTextColor(Color bg) {
  
  final brightness = ThemeData.estimateBrightnessForColor(bg);
  return brightness == Brightness.light ? Colors.black : Colors.white;
}

Color _statusBackgroundColor(String? status) {
  final s = status?.toLowerCase().trim();
  
  // Background colors matching the CSS scheme
  if (s == 'cancelled' || s == 'deleted') return const Color(0xFF46464629);
  if (s == 'booked') return const Color(0xFF8e24aa); 
  if (s == 'new') return const Color(0xFF1DA1F2); 
  if (s == 'pickup ready') return const Color(0xFF43A047); 
  if (s == 'in transit') return const Color(0xFFf3b98cad);
  if (s == 'out for delivery') return const Color(0xFFf2d01636);
  if (s == 'delivered') return const Color(0xFF1bc9432b);
  if (s == 'shipped') return const Color(0xFF4191ff2e);
  if (s == 'onroute') return const Color(0xFFf2d01636);
  if (s == 'accepted') return const Color(0xFF9b51e029);
  if (s == 'rejected') return const Color(0xFFff740036);
  if (s == 'returned') return const Color(0xFFf832452e);
  if (s == 'replacement') return const Color(0xFF66cccc2e);
  if (s == 'error' || s == 'badge-error') return const Color(0xFFffe2e6);
  
  // Default background color for unknown statuses
  return const Color(0xFF8e24aa);
} 