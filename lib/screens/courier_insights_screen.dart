import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../network/order_service.dart';
import '../services/auth_service.dart';
import '../widgets/connectivity_wrapper.dart';
import 'dashboard_screen.dart' as dash;
import 'menu.dart' as menu;
import 'report.dart' as report;

import '../widgets/custom_date_selector.dart';
import 'courier_insights_filter_screen.dart';
import '../utils/custom_snackbar.dart';
import 'order_list_screen.dart';
import 'create_order.dart';
import '../widgets/courier_logo_widget.dart';
import '../utils/Layout/app_bottom_bar.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import '../widgets/tracking_details_dialog.dart';

class CourierInsightsScreen extends StatefulWidget {
  const CourierInsightsScreen({Key? key}) : super(key: key);

  @override
  State<CourierInsightsScreen> createState() => _CourierInsightsScreenState();
}

class _CourierInsightsScreenState extends State<CourierInsightsScreen> {
  int totalReports = 0;
  List<Map<String, dynamic>> reports = [];
  bool isLoading = true;
  final Set<int> expanded = {};
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 3));
  DateTime _endDate = DateTime.now();
  
  String? _searchQuery;
  List<Map<String, dynamic>> _filteredReports = [];
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final AuthService _authService = Get.find<AuthService>();
  
  List<String> filterStatuses = [];
  List<String> filterCouriers = [];
  // City names for display in UI
  List<String> filterCities = [];
  // City IDs for API filtering
  List<String> filterCityIds = [];
  String? filterPaymentMethod;
  String? filterPaymentStatus;

  
  static Map<String, dynamic>? _lastParams;
  static List<Map<String, dynamic>>? _cachedReports;

  
  static void clearAllCourierInsightsCaches() {
    _lastParams = null;
    _cachedReports = null;
  }

  @override
  void initState() {
    super.initState();
    _restoreOrFetchCourierInsights();
    _searchController.addListener(_onSearchChanged);
  }

  void _restoreOrFetchCourierInsights() async {
    final acno = _authService.getCurrentAcno();
      final params = {
      'acno': acno,
      'startDate': _startDate.toIso8601String().split('T')[0],
      'endDate': _endDate.toIso8601String().split('T')[0],
      'filterStatuses': filterStatuses.join(','),
      'filterCouriers': filterCouriers.join(','),
        'filterCities': filterCities.join(','), // names for readability
        'filterCityIds': filterCityIds.join(','),
      'filterPaymentMethod': filterPaymentMethod ?? '',
      'filterPaymentStatus': filterPaymentStatus ?? '',
    };
    if (_lastParams != null && _cachedReports != null && _lastParams.toString() == params.toString()) {
      setState(() {
        reports = List<Map<String, dynamic>>.from(_cachedReports!);
        totalReports = reports.length;
        _applySearch();
        isLoading = false;
      });
      return;
    }
    await _loadUserDataAndFetchInsights();
  }

  Future<void> _loadUserDataAndFetchInsights() async {
    
    if (_authService.currentUser.value == null) {
      await _authService.loadUserData();
    }
    await fetchCourierInsights();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    
  }

  void _onSearchChanged() {
    setState(() {
      _searchQuery = _searchController.text;
      _applySearch();
    });
  }

  Future<void> fetchCourierInsights() async {
    setState(() {
      isLoading = true;
    });
    
    final acno = _authService.getCurrentAcno();
    if (acno == null) {
      setState(() => isLoading = false);
      return;
    }
    
    final startDateStr = _startDate.toIso8601String().split('T')[0];
    final endDateStr = _endDate.toIso8601String().split('T')[0];
      final params = {
      'acno': acno,
      'startDate': startDateStr,
      'endDate': endDateStr,
      'filterStatuses': filterStatuses.join(','),
      'filterCouriers': filterCouriers.join(','),
        'filterCities': filterCities.join(','), // names for readability
        'filterCityIds': filterCityIds.join(','),
      'filterPaymentMethod': filterPaymentMethod ?? '',
      'filterPaymentStatus': filterPaymentStatus ?? '',
    };
    try {
      final data = await OrderService.fetchCourierInsights(
        acno: acno,
        startLimit: 1,
        endLimit: 50000,
        startDate: startDateStr,
        endDate: endDateStr,
        filterCities: filterCityIds.isNotEmpty ? filterCityIds : null,
      );
      
      
      List<Map<String, dynamic>> filteredData = List<Map<String, dynamic>>.from(data);
      
      
      if (filterStatuses.isNotEmpty) {
        filteredData = filteredData.where((report) {
          final reportStatus = report['status_name']?.toString() ?? '';
          return filterStatuses.any((status) => 
            reportStatus.toLowerCase().contains(status.toLowerCase()) ||
            status.toLowerCase().contains(reportStatus.toLowerCase())
          );
        }).toList();
      }
      
      
      if (filterCouriers.isNotEmpty) {
        filteredData = filteredData.where((report) {
          final reportCourierName = report['courier_name']?.toString() ?? '';
          final reportAccountTitle = report['account_title']?.toString() ?? '';
          
          
          bool hasMatch = filterCouriers.any((courier) {
            
            if (courier.toLowerCase().contains('managed')) {
              return reportAccountTitle.toLowerCase().contains('managed');
            }
            
            else {
              
              bool courierMatches = reportCourierName.toLowerCase().contains(courier.toLowerCase()) ||
                                   courier.toLowerCase().contains(reportCourierName.toLowerCase());
              
              
              if (courierMatches) {
                return !reportAccountTitle.toLowerCase().contains('managed');
              }
              return false;
            }
          });
          
          return hasMatch;
        }).toList();
      }
      
      
      // City filtering is now handled by the API call
      
      
      if (filterPaymentMethod != null && filterPaymentMethod!.isNotEmpty) {
        filteredData = filteredData.where((report) {
          final reportPaymentMethod = report['payment_type']?.toString() ?? '';
          return reportPaymentMethod.toLowerCase().contains(filterPaymentMethod!.toLowerCase()) ||
                 filterPaymentMethod!.toLowerCase().contains(reportPaymentMethod.toLowerCase());
        }).toList();
      }
      
      
      if (filterPaymentStatus != null && filterPaymentStatus!.isNotEmpty) {
        filteredData = filteredData.where((report) {
          final paymentStatus = report['payment_status']?.toString() ?? '';
          final reportPaymentStatus = report['payment_status']?.toString() ?? '';
          
          switch (filterPaymentStatus!.toLowerCase()) {
            case 'paid':
              return reportPaymentStatus == '1';
            case 'unpaid':
              return reportPaymentStatus == '0';
            case 'partial':
              return reportPaymentStatus == '2';
            default:
              return true;
          }
        }).toList();
      }
      
      setState(() {
        reports = filteredData;
        totalReports = filteredData.length;
        _cachedReports = List<Map<String, dynamic>>.from(filteredData); 
        _lastParams = params;
        _applySearch();
      });
    } catch (e) {
      
      setState(() {
        reports = [];
        totalReports = 0;
        _applySearch();
      });
    } finally {
      setState(() => isLoading = false);
    }
  }

  void _applySearch() {
    if (_searchQuery != null && _searchQuery!.isNotEmpty) {
      _filteredReports = reports.where((report) {
        return report.values.any((v) => v != null && v.toString().toLowerCase().contains(_searchQuery!.toLowerCase()));
      }).toList();
    } else {
      _filteredReports = reports;
    }
  }

  bool _hasActiveFilters() {
    return filterStatuses.isNotEmpty || 
           filterCouriers.isNotEmpty || 
           filterCities.isNotEmpty || 
           (filterPaymentMethod != null && filterPaymentMethod!.isNotEmpty) ||
           (filterPaymentStatus != null && filterPaymentStatus!.isNotEmpty);
  }

  String _getFilterSummary() {
    final summary = <String>[];
    if (filterStatuses.isNotEmpty) {
      summary.add('Status: ${filterStatuses.join(', ')}');
    }
    if (filterCouriers.isNotEmpty) {
      summary.add('Courier: ${filterCouriers.join(', ')}');
    }
    if (filterCities.isNotEmpty) {
      summary.add('City: ${filterCities.join(', ')}');
    }
    if (filterPaymentMethod != null && filterPaymentMethod!.isNotEmpty) {
      summary.add('Payment Method: ${filterPaymentMethod}');
    }
    if (filterPaymentStatus != null && filterPaymentStatus!.isNotEmpty) {
      summary.add('Payment Status: ${filterPaymentStatus}');
    }
    
    
    final currentList = (_searchQuery != null && _searchQuery!.isNotEmpty) ? _filteredReports : reports;
    final count = currentList.length;
    final summaryString = summary.where((s) => s.isNotEmpty).join(", ");
    return summaryString.isNotEmpty ? (summaryString + (count > 0 ? ' ($count)' : '')) : (count > 0 ? '($count)' : '');
  }

  void _showTrackingDialog(BuildContext context, Map<String, dynamic> report) async {
    final acno = _authService.getCurrentAcno();
    if (acno == null) {
      customSnackBar('Error', 'User account not found');
      return;
    }

    final orderId = int.tryParse(report['id']?.toString() ?? '0') ?? 0;
    final consignmentNo = report['consigment_no']?.toString() ?? '';
    
    if (consignmentNo.isEmpty) {
      customSnackBar('Error', 'Consignment No not found.');
      return;
    }

    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final orderService = OrderService();
      final payload = await orderService.fetchTrackingDetails(
        acno: acno,
        orderId: orderId,
        consignmentNo: consignmentNo,
      );
      
      Navigator.pop(context); 
      
      if (payload != null) {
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
              child: TrackingDetailsDialog(payload: payload),
            );
          },
        );
      } else {
        customSnackBar('Error', 'No tracking data available');
      }
    } catch (e) {
      Navigator.pop(context); 
      customSnackBar('Error', 'Failed to fetch tracking details: ${e.toString()}');
    }
  }



  void _showCourierInsightsDetailsBottomSheet(BuildContext context, Map<String, dynamic> report) {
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
                                'Courier Insights Details',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  fontFamily: 'SF Pro Display',
                                ),
                              ),
                              const SizedBox(width: 12),
                              Container(
                                constraints: const BoxConstraints(minWidth: 70, maxWidth: 100),
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: _statusColor(report['status_name'] ?? report['status']).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  (() {
                                    final status = (report['status_name'] ?? report['status'] ?? '').toString();
                                    return status.isNotEmpty ? status.capitalize : '';
                                  })().toString(),
                                  style: GoogleFonts.inter(color: _statusColor(report['status_name'] ?? report['status']), fontWeight: FontWeight.w500, fontSize: 15),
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
                      _orderDetailRow('Order ID', report['id']?.toString() ?? ''),
                      SizedBox(height: 10),
                      _orderDetailRow('Name', report['consignee_name'] ?? ''),
                      SizedBox(height: 10),
                      _orderDetailRow('Weight', report['weight']?.toString() ?? ''),
                      SizedBox(height: 10),
                      _orderDetailRow('Arrival Weight', report['arrival_weight']?.toString() ?? ''),
                      SizedBox(height: 10),
                      _orderDetailRow('City', report['destination_city'] ?? ''),
                      SizedBox(height: 10),
                      _orderDetailRow('Web Order ID', report['order_ref'] ?? ''),
                      SizedBox(height: 10),
                      _orderDetailRow('Amount', report['order_amount'] ?? ''),
                      SizedBox(height: 10),
                      _orderDetailRow('Charges', report['charges'] ?? report['shipping_charges'] ?? report['delivery_charges'] ?? report['courier_charges'] ?? report['service_charges'] ?? report['total_charges'] ?? '--'),
                      SizedBox(height: 10),
                      _orderDetailRow('Courier', report['courier_name'] ?? ''),
                      SizedBox(height: 10),
                      _orderDetailRow('Consignment No', report['consigment_no'] ?? ''),
                      SizedBox(height: 10),
                      _orderDetailRow('Payment Status', report['payment_status']?.toString() == '1' ? 'Paid' : 'Unpaid'),
                      SizedBox(height: 10),
                      _orderDetailRow('Created Date', _formatDate(report['created_date'])),
                      SizedBox(height: 10),
                      _orderDetailRow('Origin City', report['origin_city'] ?? ''),
                      SizedBox(height: 10),
                      _orderDetailRow('Tracking Remarks', report['tracking_remarks'] ?? ''),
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

  String _getDateRangeFormatted() {
    String format(DateTime d) =>
        '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';
    return '${format(_startDate)} to ${format(_endDate)}';
  }

  Color _statusColor(String? status) {
    final s = status?.toLowerCase().trim();
    if (s == 'cancelled' || s == 'deleted') return Colors.red;
    if (s == 'booked') return const Color(0xFF8e24aa); 
    if (s == 'new') return Color(0xFF1DA1F2); 
    if (s == 'pickup ready' || s == 'delivered') return Color(0xFF43A047);
    if(s == 'return to shipper' || s == 'ready to return') return Colors.red;
    if(s == 'arrived at courier facility') return const Color(0xFF8e24aa); 
    return Colors.red;
  }

  Color _statusTextColor(Color bg) {
    final brightness = ThemeData.estimateBrightnessForColor(bg);
    return brightness == Brightness.light ? Colors.black : Colors.white;
  }

  @override
  Widget build(BuildContext context) {
    return ConnectivityWrapper(
      showOfflineUI: true,
      child: Scaffold(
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
            'Courier Insights',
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
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: Stack(
                children: [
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
                          builder: (_) => CourierInsightsFilterScreen(
                            onApply: (filters) {
                              setState(() {
                                filterStatuses = List<String>.from(filters['status'] ?? []);
                                filterCouriers = List<String>.from(filters['courier'] ?? []);
                                filterCities = List<String>.from(filters['city'] ?? []); // names
                                filterCityIds = List<String>.from(filters['city_ids'] ?? []); // ids
                                filterPaymentMethod = filters['paymentMethod'];
                                filterPaymentStatus = filters['paymentStatus'];
                              });
                              fetchCourierInsights();
                              customSnackBar('Success', 'Filters applied successfully');
                            },
                            onReset: () {
                              setState(() {
                                filterStatuses = [];
                                filterCouriers = [];
                                filterCities = [];
                                filterPaymentMethod = null;
                                filterPaymentStatus = null;
                              });
                              fetchCourierInsights();
                              customSnackBar('Success', 'Filters reset successfully');
                            },
                            initialFilters: {
                              'status': filterStatuses,
                              'courier': filterCouriers,
                              'city': filterCities,
                              'paymentMethod': filterPaymentMethod,
                              'paymentStatus': filterPaymentStatus,
                            },
                          ),
                        ),
                      );
                    },
                  ),
                  if (_hasActiveFilters())
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Colors.blue,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            IconButton(
              icon: SvgPicture.asset(
                'assets/Calender.svg',
                width: 24,
                height: 24,
                color: Colors.black,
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
                  await fetchCourierInsights();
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
                      
                      Text(
                        'Total Courier Insights Reports: ${_searchQuery != null && _searchQuery!.isNotEmpty ? _filteredReports.length : totalReports}',
                        style: const TextStyle(
                          fontFamily: 'SF Pro Display',
                          fontWeight: FontWeight.w400,
                          fontSize: 15,
                          color: Colors.black,
                        ),
                      ),
                      
                      if (_hasActiveFilters()) ...[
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
                                  _getFilterSummary(),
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
                                    filterStatuses = [];
                                    filterCouriers = [];
                                    filterCities = [];
                                    filterPaymentMethod = null;
                                    filterPaymentStatus = null;
                                  });
                                  await fetchCourierInsights();
                                  customSnackBar('Success', 'Filters cleared');
                                },
                                child: Icon(Icons.clear_rounded, size: 16, color: Colors.blue[700]),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      
                      Expanded(
                        child: RefreshIndicator(
                          onRefresh: () async {
                            await fetchCourierInsights();
                          },
                          child: (_searchQuery != null && _searchQuery!.isNotEmpty ? _filteredReports : reports).isEmpty
                              ? const Center(child: Text('No courier insights found.'))
                              : AnimationLimiter(
                                  child: ListView.builder(
                                    physics: const AlwaysScrollableScrollPhysics(),
                                    padding: const EdgeInsets.only(bottom: 80, top: 8),
                                    itemCount: (_searchQuery != null && _searchQuery!.isNotEmpty ? _filteredReports : reports).length,
                              itemBuilder: (context, i) {
                                final report = (_searchQuery != null && _searchQuery!.isNotEmpty ? _filteredReports : reports)[i];
                                final isExpanded = expanded.contains(i);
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
                                                          'Order ID: ${report['id'] ?? ''}',
                                                          style: GoogleFonts.inter(fontWeight: FontWeight.w400, fontSize: 15),
                                                        ),
                                                      ),
                                                    ),
                                                    Column(
                                                      children: [
                                                        SizedBox(height: 6),
                                                        Builder(
                                                          builder: (context) {
                                                            final status = (report['status_name']?.toString() ?? report['status']?.toString() ?? '').trim();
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
                                                            child: Text((report['consignee_name'] ?? '').isEmpty ? '-' : (report['consignee_name'] ?? ''), style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 4),
                                                // Web Order ID (card) - moved after Name
                                                Row(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Expanded(
                                                      child: Row(
                                                        crossAxisAlignment: CrossAxisAlignment.center,
                                                        children: [
                                                          SizedBox(
                                                            width: 100,
                                                            child: Text('Web Order ID', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                                          ),
                                                          const SizedBox(width: 36),
                                                          Expanded(
                                                            child: Text((report['order_ref'] ?? '').isEmpty ? '-' : (report['order_ref'] ?? ''), style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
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
                                                            child: Text('City', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                                          ),
                                                          const SizedBox(width: 36),
                                                          Expanded(
                                                            child: Text((report['destination_city'] ?? '').isEmpty ? '-' : (report['destination_city'] ?? ''), style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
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
                                                            child: Text('Amount', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                                          ),
                                                          const SizedBox(width: 36),
                                                          Expanded(
                                                            child: Text((report['order_amount'] ?? '').isEmpty ? '-' : (report['order_amount'] ?? ''), style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 4),
                                                // Charges (card)
                                                Row(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Expanded(
                                                      child: Row(
                                                        crossAxisAlignment: CrossAxisAlignment.center,
                                                        children: [
                                                          SizedBox(
                                                            width: 100,
                                                            child: Text('Charges', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                                          ),
                                                          const SizedBox(width: 36),
                                                          Expanded(
                                                            child: Text(
                                                              (() {
                                                                final v = (report['charges'] ??
                                                                    report['shipping_charges'] ??
                                                                    report['delivery_charges'] ??
                                                                    report['courier_charges'] ??
                                                                    report['service_charges'] ??
                                                                    report['total_charges'] ??
                                                                    '').toString();
                                                                return v.isEmpty ? '--' : v;
                                                              })(),
                                                              style: GoogleFonts.inter(fontWeight: FontWeight.w300),
                                                            ),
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
                                                            child: Text('Weight', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                                          ),
                                                          const SizedBox(width: 36),
                                                          Expanded(
                                                            child: Text((report['weight'] ?? '').isEmpty ? '-' : (report['weight'] ?? ''), style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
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
                                                            child: Text('Arrival Weight', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                                          ),
                                                          const SizedBox(width: 36),
                                                          Expanded(
                                                            child: Text((report['arrival_weight'] ?? '').isEmpty ? '-' : (report['arrival_weight'] ?? ''), style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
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
                                                            child: Text('Consignment No', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                                          ),
                                                          const SizedBox(width: 36),
                                                          Expanded(
                                                            child: Text((report['consigment_no'] ?? '').isEmpty ? '-' : (report['consigment_no'] ?? ''), style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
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
                                                            child: Text('Payment Status', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                                          ),
                                                          const SizedBox(width: 36),
                                                          Builder(
                                                            builder: (context) {
                                                              final isPaid = report['payment_status']?.toString() == '1';
                                                              final bgColor = isPaid
                                                                  ? const Color(0xFF28C76F).withOpacity(0.1)
                                                                  : const Color(0xFFFF0000).withOpacity(0.1);
                                                              final txtColor = isPaid
                                                                  ? const Color(0xFF28C76F)
                                                                  : const Color(0xFFFF0000);
                                                              final txt = isPaid ? 'Paid' : 'Unpaid';
                                                              return Container(
                                                                constraints: const BoxConstraints(minWidth: 60, maxWidth: 90),
                                                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                                                decoration: BoxDecoration(
                                                                  color: bgColor,
                                                                  borderRadius: BorderRadius.circular(16),
                                                                ),
                                                                alignment: Alignment.center,
                                                                child: Text(
                                                                  txt,
                                                                  style: GoogleFonts.inter(color: txtColor, fontWeight: FontWeight.w500, fontSize: 15),
                                                                  overflow: TextOverflow.ellipsis,
                                                                ),
                                                              );
                                                            },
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
                                                            width: report['courier_name'] != null &&
                                                                   report['courier_name'].toString().length > 10
                                                                 ? 113
                                                                 : 98,
                                                            child: Text('Courier', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                                          ),
                                                          const SizedBox(width: 26),
                                                          report['courier_name'] != null && report['courier_name'].toString().isNotEmpty
                                                            ? CourierLogoWidget(
                                                                pngUrl: report['courier_name'].toString(),
                                                                courierId: report['courier_id']?.toString(),
                                                                accountTitle: report['account_title']?.toString(),
                                                                width: 78,
                                                                height: 36,
                                                                fit: BoxFit.contain,
                                                              )
                                                            : const SizedBox(height: 24),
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
                                                            child: Text('Actions', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                                          ),
                                                          const SizedBox(width: 36),
                                                                                                                  GestureDetector(
                                                          onTap: () {
                                                            _showTrackingDialog(context, report);
                                                          },
                                                            child: Row(
                                                              children: [
                                                                SvgPicture.asset('assets/Tracking.svg', width: 20, height: 20, color: const Color(0xFF007AFF)),
                                                                const SizedBox(width: 0),
                                                                Text('Tracking', style: GoogleFonts.inter(color: Colors.black, fontWeight: FontWeight.w500)),
                                                              ],
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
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
            Get.to(() => OrderListScreen(from: 'courier_insights'));
          },
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        floatingActionButton: MediaQuery.of(context).viewInsets.bottom == 0
            ? Transform.translate(
                offset: const Offset(8.0, 0),
                child: FloatingActionButton(
                  onPressed: () {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => CreateOrderScreen(from: 'courier_insights')),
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
                ),
              )
            : null,
      ),
    );
  }
}

Widget _insightDetailRow(String label, String value) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 2,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.w400, fontFamily: 'SF Pro Display', fontSize: 15)),
          ),
        ),
        Expanded(
          flex: 3,
          child: Align(
            alignment: Alignment.center,
            child: Text(value, style: const TextStyle(fontWeight: FontWeight.w300, fontFamily: 'SF Pro Display', fontSize: 15)),
          ),
        ),
      ],
    ),
  );
}

Widget _courierLogoOrText(String courierName) {
  final normalized = courierName.trim().toLowerCase().replaceAll(' ', '').replaceAll('-', '').replaceAll('_', '');
  final assetMap = {
    'blueex': 'assets/icon/bluex.jpeg',
    'tcs': 'assets/icon/tcs.png',
    
  };
  final asset = assetMap[normalized];
  if (asset != null) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Image.asset(asset, height: 24, width: 60, fit: BoxFit.contain),
    );
  }
  return Text(courierName, style: const TextStyle(fontWeight: FontWeight.w400, fontFamily: 'SF Pro Display', fontSize: 15));
}

String _formatDate(dynamic dateString) {
  if (dateString == null || dateString.toString().isEmpty || dateString == '--') return '-';
  try {
    final date = DateTime.parse(dateString.toString().split(' ')[0]);
    return '${date.day}-${date.month}-${date.year}';
  } catch (e) {
    return dateString.toString();
  }
} 

Widget _defListRowInsights(String label, dynamic value) {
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

// Status color functions for courier insights
Color _statusColor(String? status) {
  final s = status?.toLowerCase().trim();
  
  // Comprehensive status color mapping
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
  return const Color(0xFF1DA1F2);
} 

 