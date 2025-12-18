import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../controllers/courier_performance_controller.dart';
import '../models/courier_performance_model.dart';
import '../services/connectivity_service.dart';
import '../widgets/connectivity_wrapper.dart';
import '../utils/Layout/app_bottom_bar.dart';
import '../widgets/custom_date_selector.dart';
import '../utils/custom_snackbar.dart';
import '../widgets/courier_logo_widget.dart';

import 'dashboard_screen.dart';
import 'report.dart';
import 'order_list_screen.dart';
import 'create_order.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter/widgets.dart';
import 'load_sheet_screen.dart';




class CourierPerformanceScreen extends StatefulWidget {
  const CourierPerformanceScreen({Key? key}) : super(key: key);

  @override
  State<CourierPerformanceScreen> createState() => _CourierPerformanceScreenState();
}

class _CourierPerformanceScreenState extends State<CourierPerformanceScreen> {
  final CourierPerformanceController controller = Get.put(CourierPerformanceController());
  bool _isRefreshing = false;
  String _errorMessage = '';
  Map<String, String?>? _activeFilters;

  
  static Map<String, dynamic>? _lastParams;
  static CourierPerformanceModel? _cachedPerformanceData;

  String _formatToTwoDecimals(String? value) {
    try {
      if (value == null) return '0.00';
      final normalized = value.replaceAll(',', '').trim();
      final parsed = double.tryParse(normalized);
      if (parsed == null) return '0.00';
      return parsed.toStringAsFixed(2);
    } catch (_) {
      return '0.00';
    }
  }

  @override
  void initState() {
    super.initState();
    _fetchPerformance();
  }

  Future<void> _fetchPerformance() async {
    
    final params = {
      'courierId': _activeFilters?['courier_id'],
      'customerCourierId': _activeFilters?['customer_courier_id'],
    };
    
    if (_lastParams != null && _cachedPerformanceData != null &&
        _lastParams!['courierId'] == params['courierId'] &&
        _lastParams!['customerCourierId'] == params['customerCourierId']) {
      
      controller.performanceData.value = _cachedPerformanceData;
      controller.errorMessage.value = '';
      controller.isLoading.value = false;
      setState(() {
        _errorMessage = '';
      });
      return;
    }

    setState(() {
      _errorMessage = '';
    });
    try {
      
      String? courierId;
      String? customerCourierId;
      if (_activeFilters != null) {
        courierId = _activeFilters!['courier_id'];
        customerCourierId = _activeFilters!['customer_courier_id'];
      }

      await controller.fetchCourierPerformance(
        courierId: courierId,
        customerCourierId: customerCourierId,
      );
      
      
      _lastParams = params;
      _cachedPerformanceData = controller.performanceData.value;
      
      setState(() {
        _errorMessage = controller.errorMessage.value;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
    }
  }

  Future<void> _manualRefresh() async {
    setState(() => _isRefreshing = true);
    await _fetchPerformance();
    setState(() => _isRefreshing = false);
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: [SystemUiOverlay.top, SystemUiOverlay.bottom]);

        return ConnectivityWrapper(
          showOfflineUI: true,
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: const SystemUiOverlayStyle(
              statusBarColor: Colors.white,
              statusBarIconBrightness: Brightness.dark,
              statusBarBrightness: Brightness.light,
              systemNavigationBarColor: Colors.white,
              systemNavigationBarIconBrightness: Brightness.dark,
            ),
            child: Scaffold(
            backgroundColor: Colors.white,
            extendBody: true,
            appBar: AppBar(
              backgroundColor: Colors.white,
             
              foregroundColor: Colors.black,
              surfaceTintColor: Colors.white,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: Colors.black, size: 22),
                onPressed: () => Get.offAll(() => ReportsScreen()),
              ),
              title: const Text(
                'Courier Performance',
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
                IconButton(
              icon: SvgPicture.asset('assets/Filter.svg', width: 24, height: 24, color: Colors.black),
              onPressed: () async {
                final result = await Navigator.push<Map<String, String?>>(
                  context,
                  MaterialPageRoute(
                    fullscreenDialog: true,
                    builder: (context) => LoadSheetFilterScreen(
                      initialCourier: _activeFilters == null ? null : Map<String, String?>.from(_activeFilters!),
                      onApply: (courier) {
                        setState(() {
                          _activeFilters = courier;
                        });
                        _fetchPerformance();
                      },
                      onReset: () {
                        setState(() {
                          _activeFilters = null;
                        });
                        _fetchPerformance();
                        customSnackBar('Success', 'Filters cleared');
                      },
                    ),
                  ),
                );
                if (result != null) {
                  setState(() {
                    _activeFilters = result;
                  });
                  await _fetchPerformance();
                }
              },
            ),
            IconButton(
              icon: SvgPicture.asset('assets/Calender.svg', width: 24, height: 24),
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
                          initialStartDate: DateTime.parse(controller.selectedStartDate.value),
                          initialEndDate: DateTime.parse(controller.selectedEndDate.value),
                        ),
                      ),
                    );
                    if (picked != null) {
                      final start = '${picked.start.year}-${picked.start.month.toString().padLeft(2, '0')}-${picked.start.day.toString().padLeft(2, '0')}';
                      final end = '${picked.end.year}-${picked.end.month.toString().padLeft(2, '0')}-${picked.end.day.toString().padLeft(2, '0')}';
                      controller.updateDateRange(start, end);
                  await _fetchPerformance();
                    }
                  },
                ),
              ],
            ),
        body: Obx(() => controller.isLoading.value && !_isRefreshing
            ? const Center(child: CircularProgressIndicator(color: Color(0xFF007AFF)))
            : _isRefreshing
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF007AFF)))
                : _errorMessage.isNotEmpty
                    ? const Center(child: Text('No performance data found.'))
                    : SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(11),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                            
                            if (_activeFilters != null && (_activeFilters!['courier_name']?.toString().isNotEmpty ?? false)) ...[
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
                                        'Courier: ${_activeFilters!['courier_name']}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.blue[700],
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          _activeFilters = null;
                                        });
                                        _fetchPerformance();
                                        customSnackBar('Success', 'Filters cleared');
                                      },
                                      child: Icon(Icons.clear_rounded, size: 16, color: Colors.blue[700]),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2, top: 2),
                        child: Text(
                          _getDateRangeFormatted(controller),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                                                                    _buildSummaryCards(controller),
                       const SizedBox(height: 20),
                       _buildCourierWiseTable(controller),
                       const SizedBox(height: 20),
                       _buildProvinceWiseTable(controller),
                       const SizedBox(height: 20),
                       _buildCodAmountSummary(controller),
                      const SizedBox(height: 120), 
                    ],
                  ),
                      )),
            bottomNavigationBar: AppBottomBar(
              selectedIndex: 2,
              onOrderListTap: () => Get.to(() => OrderListScreen(from: 'courier_performance')),
            ),
            floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
            floatingActionButton: FloatingActionButton(
              onPressed: () {
                Get.to(() => CreateOrderScreen(from: 'courier_performance'));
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
          ),
        ),
    );
  }

  String _getDateRangeFormatted(CourierPerformanceController controller) {
    String format(String d) {
      final parts = d.split('-');
      if (parts.length == 3) {
        return '${parts[2]}-${parts[1]}-${parts[0]}';
      }
      return d;
    }
    return '${format(controller.selectedStartDate.value)} to ${format(controller.selectedEndDate.value)}';
  }

  Widget _buildDateFilter(CourierPerformanceController controller) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Date Range',
            style: GoogleFonts.inter(
              fontWeight: FontWeight.w500,
              fontSize: 16,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    final date = await showDatePicker(
                      context: Get.context!,
                      initialDate: DateTime.parse(controller.selectedStartDate.value),
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                      builder: (context, child) {
                        return SafeArea(
                          child: child ?? const SizedBox.shrink(),
                        );
                      },
                    );
                    if (date != null) {
                      final formattedDate = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
                      controller.updateDateRange(formattedDate, controller.selectedEndDate.value);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey[300]!),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Start Date',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          controller.selectedStartDate.value,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    final date = await showDatePicker(
                      context: Get.context!,
                      initialDate: DateTime.parse(controller.selectedEndDate.value),
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                      builder: (context, child) {
                        return SafeArea(
                          child: child ?? const SizedBox.shrink(),
                        );
                      },
                    );
                    if (date != null) {
                      final formattedDate = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
                      controller.updateDateRange(controller.selectedStartDate.value, formattedDate);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey[300]!),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'End Date',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          controller.selectedEndDate.value,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards(CourierPerformanceController controller) {
    final summary = controller.courierwiseSummary;
    if (summary.isEmpty) return const SizedBox.shrink();

    int totalBooked = 0;
    int totalDelivered = 0;
    int totalFailed = 0;
    double totalAmount = 0;

    for (var item in summary) {
      totalBooked += int.tryParse(item.bookedOrders) ?? 0;
      totalDelivered += int.tryParse(item.deliveredOrders) ?? 0;
      totalFailed += int.tryParse(item.failedOrders) ?? 0;
      totalAmount += double.tryParse(item.bookedAmount.replaceAll(',', '')) ?? 0;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Summary',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w600,
            fontSize: 18,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 6, bottom: 6),
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                     decoration: BoxDecoration(
             color: const Color(0xFFE6F1FF),
             borderRadius: BorderRadius.circular(12),
           ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _SummaryColumn(label: 'Total Orders', value: totalBooked.toString()),
              _SummaryColumn(label: 'Delivered', value: totalDelivered.toString()),
              _SummaryColumn(label: 'Failed', value: totalFailed.toString()),
              _SummaryColumn(label: 'Amount', value: 'Rs. ${totalAmount.toStringAsFixed(2)}'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCodAmountSummary(CourierPerformanceController controller) {
    final summary = controller.courierwiseSummary;
    if (summary.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'COD Amount wise Summary',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w600,
            fontSize: 18,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey[300]!),
            borderRadius: BorderRadius.circular(8),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
                         child: DataTable(
               columnSpacing: 16,
               headingRowColor: MaterialStateProperty.all(const Color(0xFFE6F1FF)),
               columns: const [
                 DataColumn(label: Text('COURIER')),
                 DataColumn(label: Text('BOOKED')),
                 DataColumn(label: Text('ARRIVED')),
                 DataColumn(label: Text('INPROCESS')),
                 DataColumn(label: Text('FAILED ATTEMPT')),
                 DataColumn(label: Text('DELIVERED')),
                 DataColumn(label: Text('RETURN')),
               ],
              rows: summary.map((item) {
                return DataRow(
                  cells: [
                    DataCell(
                      _buildCourierIcon(item.courierName),
                    ),
                    DataCell(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            item.bookedOrders,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            '(${_formatToTwoDecimals(item.bookedAmount)})',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                    DataCell(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            item.arrivedOrders,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            '(${_formatToTwoDecimals(item.arrivedAmount ?? '0.00')})',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                    DataCell(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            item.inprocessOrders,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            '(${_formatToTwoDecimals(item.inprocessAmount ?? '0.00')})',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                    DataCell(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            item.failedOrders,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            '(${_formatToTwoDecimals(item.failedAmount ?? '0.00')})',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                    DataCell(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            item.deliveredOrders,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            '(${_formatToTwoDecimals(item.deliveredAmount ?? '0.00')})',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                    DataCell(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            item.returnedOrders,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            '(${_formatToTwoDecimals(item.returnedAmount ?? '0.00')})',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCourierWiseTable(CourierPerformanceController controller) {
    final summary = controller.courierwiseSummary;
    if (summary.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Courier Performance',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w600,
            fontSize: 18,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey[300]!),
            borderRadius: BorderRadius.circular(8),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
                         child: DataTable(
               columnSpacing: 20,
               headingRowColor: MaterialStateProperty.all(const Color(0xFFE6F1FF)),
               columns: const [
                 DataColumn(label: Text('Courier')),
                 DataColumn(label: Text('Booked')),
                 DataColumn(label: Text('Arrived')),
                 DataColumn(label: Text('Delivered')),
                 DataColumn(label: Text('Failed')),
                 DataColumn(label: Text('In Process')),
                 DataColumn(label: Text('Returned')),
                 DataColumn(label: Text('Success %')),
                 DataColumn(label: Text('Failed %')),
                 DataColumn(label: Text('In Process %')),
                 DataColumn(label: Text('Avg Days')),
               ],
              rows: summary.map((item) {
                return DataRow(
                  cells: [
                    DataCell(
                      _buildCourierIcon(item.courierName),
                    ),
                    DataCell(Text(item.bookedOrders)),
                    DataCell(Text(item.arrivedOrders)),
                    DataCell(Text(item.deliveredOrders)),
                    DataCell(Text(item.failedOrders)),
                    DataCell(Text(item.inprocessOrders)),
                    DataCell(Text(item.returnedOrders)),
                    DataCell(
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                        decoration: BoxDecoration(
                          color: (double.tryParse(item.successRate) ?? 0) >= 80 ? Colors.green[100] : 
                                 (double.tryParse(item.successRate) ?? 0) >= 60 ? Colors.orange[100] : Colors.red[100],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${item.successRate}%',
                          style: TextStyle(
                            color: (double.tryParse(item.successRate) ?? 0) >= 80 ? Colors.green[700] : 
                                   (double.tryParse(item.successRate) ?? 0) >= 60 ? Colors.orange[700] : Colors.red[700],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    DataCell(Text('${item.failedRate}%')),
                    DataCell(Text('${item.inprocessRate}%')),
                    DataCell(Text('${item.avgDeliveryDays} days')),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDeliveryTimeChart(CourierPerformanceController controller) {
    final avgDeliveryGraph = controller.avgDeliveryGraph;
    if (avgDeliveryGraph.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Average Delivery Time',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w600,
            fontSize: 18,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: const Color(0xFFF8F9FA),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: Column(
            children: avgDeliveryGraph.entries.map((entry) {
              final courierName = entry.key;
              final avgDays = entry.value.avgDays;
              
                             return Padding(
                 padding: const EdgeInsets.symmetric(vertical: 4),
                 child: Row(
                   children: [
                     _buildCourierIconLarge(courierName),
                     const SizedBox(width: 12),
                     Expanded(
                       child: Container(
                         padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                         decoration: BoxDecoration(
                           color: avgDays <= 2 ? Colors.green[100] : 
                                  avgDays <= 4 ? Colors.orange[100] : Colors.red[100],
                           borderRadius: BorderRadius.circular(16),
                         ),
                         child: Text(
                           '$avgDays days',
                           style: TextStyle(
                             color: avgDays <= 2 ? Colors.green[700] : 
                                    avgDays <= 4 ? Colors.orange[700] : Colors.red[700],
                             fontWeight: FontWeight.w600,
                           ),
                         ),
                       ),
                     ),
                   ],
                 ),
               );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildSuccessRateChart(CourierPerformanceController controller) {
    final rateGraph = controller.rateGraph;
    if (rateGraph.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Success Rates',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w600,
            fontSize: 18,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFF8F9FA),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: Column(
            children: rateGraph.entries.map((entry) {
              final courierName = entry.key;
              final rates = entry.value;
              
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _buildCourierIconLarge(courierName),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _buildProgressBar('Success', rates.successRate, Colors.green),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildProgressBar('Failed', rates.failedRate, Colors.red),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildProgressBar('In Process', rates.inprocessRate, Colors.orange),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildProgressBar(String label, int percentage, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
        const SizedBox(height: 4),
        Container(
          height: 8,
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: BorderRadius.circular(4),
          ),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: percentage / 100,
            child: Container(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '$percentage%',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildProvinceWiseTable(CourierPerformanceController controller) {
    final summary = controller.provincewiseSummary;
    if (summary.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Regional Performance by Courier',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w600,
            fontSize: 18,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey[300]!),
            borderRadius: BorderRadius.circular(8),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
                         child: DataTable(
               columnSpacing: 16,
               headingRowColor: MaterialStateProperty.all(const Color(0xFFE6F1FF)),
               columns: const [
                 DataColumn(label: Text('Courier')),
                 DataColumn(label: Text('Province')),
                 DataColumn(label: Text('Booked')),
                 DataColumn(label: Text('Arrived')),
                 DataColumn(label: Text('Delivered')),
                 DataColumn(label: Text('Failed')),
                 DataColumn(label: Text('In Process')),
                 DataColumn(label: Text('Returned')),
                 DataColumn(label: Text('Success %')),
                 DataColumn(label: Text('Failed %')),
                 DataColumn(label: Text('In Process %')),
                 DataColumn(label: Text('Avg Days')),
               ],
              rows: summary.map((item) {
                return DataRow(
                  cells: [
                    DataCell(
                      _buildCourierIcon(item.courierName),
                    ),
                    DataCell(Text(item.provinceName)),
                    DataCell(Text(item.bookedOrders)),
                    DataCell(Text(item.arrivedOrders)),
                    DataCell(Text(item.deliveredOrders)),
                    DataCell(Text(item.failedOrders)),
                    DataCell(Text(item.inprocessOrders)),
                    DataCell(Text(item.returnedOrders)),
                    DataCell(
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                        decoration: BoxDecoration(
                          color: (double.tryParse(item.successRate ?? '0') ?? 0) >= 80 ? Colors.green[100] : 
                                 (double.tryParse(item.successRate ?? '0') ?? 0) >= 60 ? Colors.orange[100] : Colors.red[100],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          item.successRate ?? '0%',
                          style: TextStyle(
                            color: (double.tryParse(item.successRate ?? '0') ?? 0) >= 80 ? Colors.green[700] : 
                                   (double.tryParse(item.successRate ?? '0') ?? 0) >= 60 ? Colors.orange[700] : Colors.red[700],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    DataCell(Text(item.failedRate ?? '0%')),
                    DataCell(Text(item.inprocessRate ?? '0%')),
                    DataCell(Text(item.avgDeliveryDays ?? '0 days')),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCourierIcon(String courierName) {
    return CourierLogoWidget(
      pngUrl: courierName,
      courierId: null, 
      accountTitle: null, 
      width: 48,
      height: 48,
      fit: BoxFit.contain,
    );
  }

  Widget _buildCourierIconLarge(String courierName) {
    return CourierLogoWidget(
      pngUrl: courierName,
      courierId: null, 
      accountTitle: null, 
      width: 64,
      height: 64,
      fit: BoxFit.contain,
    );
  }

  
  static void clearAllCourierPerformanceCaches() {
    _CourierPerformanceScreenState._lastParams = null;
    _CourierPerformanceScreenState._cachedPerformanceData = null;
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
        Text(
          value, 
          style: const TextStyle(
            fontFamily: 'SF Pro Display', 
            fontWeight: FontWeight.w700, 
            fontSize: 16, 
            color: Colors.black
          )
        ),
        const SizedBox(height: 2),
        Text(
          label, 
          style: const TextStyle(
            fontFamily: 'SF Pro Display', 
            fontWeight: FontWeight.w400, 
            fontSize: 13, 
            color: Color(0xFF8E8E93)
          )
        ),
      ],
    );
  }
} 