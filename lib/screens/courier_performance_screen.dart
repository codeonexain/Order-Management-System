import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import '../controllers/courier_performance_controller.dart';
import '../models/courier_performance_model.dart';
import '../widgets/connectivity_wrapper.dart';
import '../utils/Layout/app_bottom_bar.dart';
import '../widgets/custom_date_selector.dart';
import '../utils/custom_snackbar.dart';
import '../widgets/courier_logo_widget.dart';
import 'report.dart';
import 'order_list_screen.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter/widgets.dart';
import 'load_sheet_screen.dart';

class CourierPerformanceScreen extends StatefulWidget {
  const CourierPerformanceScreen({Key? key}) : super(key: key);

  @override
  State<CourierPerformanceScreen> createState() =>
      _CourierPerformanceScreenState();
}

class _CourierPerformanceScreenState extends State<CourierPerformanceScreen> {
  final CourierPerformanceController controller = Get.put(
    CourierPerformanceController(),
  );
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

  String _formatAmountWithCommas(double amount) {
    final safeAmount = amount.isFinite ? amount : 0.0;
    final parts = safeAmount.toStringAsFixed(2).split('.');
    String intPart = parts[0];

    final buffer = StringBuffer();
    int count = 0;
    for (int i = intPart.length - 1; i >= 0; i--) {
      buffer.write(intPart[i]);
      count++;
      if (count == 3 && i != 0) {
        buffer.write(',');
        count = 0;
      }
    }

    final reversedInt = buffer.toString().split('').reversed.join();
    return '${reversedInt}.${parts[1]}';
  }

  @override
  void initState() {
    super.initState();
  }

  Future<void> _fetchPerformance() async {
    final params = {
      'courierId': _activeFilters?['courier_id'],
      'customerCourierId': _activeFilters?['customer_courier_id'],
    };

    if (_lastParams != null &&
        _cachedPerformanceData != null &&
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
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: [SystemUiOverlay.top, SystemUiOverlay.bottom],
    );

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
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: Colors.black,
                size: 22,
              ),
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
              child: Container(height: 1, color: Colors.grey[300]),
            ),
            actions: [
              IconButton(
                icon: SvgPicture.asset(
                  'assets/Filter.svg',
                  width: 24,
                  height: 24,
                  color: Colors.black,
                ),
                onPressed: () async {
                  final result = await Navigator.push<Map<String, String?>>(
                    context,
                    MaterialPageRoute(
                      fullscreenDialog: true,
                      builder: (context) => LoadSheetFilterScreen(
                        initialCourier: _activeFilters == null
                            ? null
                            : Map<String, String?>.from(_activeFilters!),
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
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(20),
                            ),
                          ),
                          child: CustomDateSelector(
                            initialStartDate: DateTime.parse(
                              controller.selectedStartDate.value,
                            ),
                            initialEndDate: DateTime.parse(
                              controller.selectedEndDate.value,
                            ),
                          ),
                        ),
                      );
                    },
                  );
                  if (picked != null) {
                    final start =
                        '${picked.start.year}-${picked.start.month.toString().padLeft(2, '0')}-${picked.start.day.toString().padLeft(2, '0')}';
                    final end =
                        '${picked.end.year}-${picked.end.month.toString().padLeft(2, '0')}-${picked.end.day.toString().padLeft(2, '0')}';
                    controller.updateDateRange(start, end);
                    await _fetchPerformance();
                  }
                },
              ),
            ],
          ),
          body: Obx(
            () {
              final bool hasData = controller.courierwiseSummary.isNotEmpty;

              if (controller.isLoading.value && !_isRefreshing) {
                return const Center(
                  child: CircularProgressIndicator(color: Color(0xFF007AFF)),
                );
              }

              if (_isRefreshing) {
                return const Center(
                  child: CircularProgressIndicator(color: Color(0xFF007AFF)),
                );
              }

              if (_errorMessage.isNotEmpty) {
                return const Center(child: Text('No performance data found.'));
              }

              if (!hasData) {
                return const Center(
                  child: Text('No data available in courier performance'),
                );
              }

              return SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(11),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_activeFilters != null &&
                            (_activeFilters!['courier_name']
                                    ?.toString()
                                    .isNotEmpty ??
                                false)) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.blue.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: Colors.blue.withOpacity(0.3),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.filter_list_rounded,
                                  size: 16,
                                  color: Colors.blue[700],
                                ),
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
                                    customSnackBar(
                                      'Success',
                                      'Filters cleared',
                                    );
                                  },
                                  child: Icon(
                                    Icons.clear_rounded,
                                    size: 16,
                                    color: Colors.blue[700],
                                  ),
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
                        _buildTopKpiCards(controller),
                        _buildSuccessRateByCourierChart(controller),
                        _buildAvgDeliveryTimeByCourierChart(controller),
                        _buildInProcessRateByCourierChart(controller),
                        const SizedBox(height: 20),
                        _buildCourierWiseTable(controller),
                        _buildCourierPerformanceSummary(controller),
                        const SizedBox(height: 20),
                        _buildProvinceWiseTable(controller),
                        _buildRegionalPerformanceSummary(controller),
                        const SizedBox(height: 20),
                        _buildCodAmountSummary(controller),
                        _buildCodAmountSummaryTotals(controller),
                        const SizedBox(height: 170),
                      ],
                    ),
                  );
            },
          ),
          bottomNavigationBar: AppBottomBar(
            selectedIndex: 2,
            onOrderListTap: () =>
                Get.to(() => OrderListScreen(from: 'courier_performance')),
          ),
          floatingActionButtonLocation:
              FloatingActionButtonLocation.centerDocked,
          floatingActionButton: const LayoutFAB(
            from: 'courier_performance',
            horizontalOffset: 8.0,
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
                      initialDate: DateTime.parse(
                        controller.selectedStartDate.value,
                      ),
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                      builder: (context, child) {
                        return SafeArea(
                          child: child ?? const SizedBox.shrink(),
                        );
                      },
                    );
                    if (date != null) {
                      final formattedDate =
                          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
                      controller.updateDateRange(
                        formattedDate,
                        controller.selectedEndDate.value,
                      );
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
                      initialDate: DateTime.parse(
                        controller.selectedEndDate.value,
                      ),
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                      builder: (context, child) {
                        return SafeArea(
                          child: child ?? const SizedBox.shrink(),
                        );
                      },
                    );
                    if (date != null) {
                      final formattedDate =
                          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
                      controller.updateDateRange(
                        controller.selectedStartDate.value,
                        formattedDate,
                      );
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

  Widget _buildCourierPerformanceSummary(CourierPerformanceController controller) {
    final summary = controller.courierwiseSummary;
    if (summary.isEmpty) return const SizedBox.shrink();

    int totalBooked = 0;
    int totalArrived = 0;
    int totalInProcess = 0;
    int totalFailedAttempt = 0;
    int totalDelivered = 0;
    int totalReturn = 0;

    for (var item in summary) {
      totalBooked += int.tryParse(item.bookedOrders) ?? 0;
      totalArrived += int.tryParse(item.arrivedOrders) ?? 0;
      totalInProcess += int.tryParse(item.inprocessOrders) ?? 0;
      totalFailedAttempt += int.tryParse(item.failedOrders) ?? 0;
      totalDelivered += int.tryParse(item.deliveredOrders) ?? 0;
      totalReturn += int.tryParse(item.returnedOrders) ?? 0;
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFE6F1FF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSummaryRow('Total Booked', totalBooked.toString()),
          _buildSummaryRow('Total Arrived', totalArrived.toString()),
          _buildSummaryRow('Total In-Process', totalInProcess.toString()),
          _buildSummaryRow('Total Failed Attempt', totalFailedAttempt.toString()),
          _buildSummaryRow('Total Delivered', totalDelivered.toString()),
          _buildSummaryRow('Total Return', totalReturn.toString()),
        ],
      ),
    );
  }

  Widget _buildTopKpiCards(CourierPerformanceController controller) {
    final summary = controller.courierwiseSummary;
    if (summary.isEmpty) return const SizedBox.shrink();

    int totalBooked = 0;
    int totalArrived = 0;
    int totalDelivered = 0;
    int totalFailed = 0;
    double weightedDeliveryDaysSum = 0;

    for (var item in summary) {
      final booked = int.tryParse(item.bookedOrders) ?? 0;
      final arrived = int.tryParse(item.arrivedOrders) ?? 0;
      final delivered = int.tryParse(item.deliveredOrders) ?? 0;
      final failed = int.tryParse(item.failedOrders) ?? 0;
      final avgDays = double.tryParse(item.avgDeliveryDays) ?? 0.0;

      totalBooked += booked;
      totalArrived += arrived;
      totalDelivered += delivered;
      totalFailed += failed;
      // Weight average delivery days by delivered orders to better reflect volume
      weightedDeliveryDaysSum += avgDays * delivered;
    }

    final arrivedRatio = totalBooked > 0 ? totalArrived / totalBooked : 0.0;
    final successRatio = totalBooked > 0 ? totalDelivered / totalBooked : 0.0;

    // Prefer API-provided overall avg_delivery_days (e.g., "2.57") if present
    String? overallAvgDaysStr;
    final perf = controller.performanceData.value;
    if (perf != null && perf.payload.courierwiseSummary.isNotEmpty) {
      overallAvgDaysStr = perf.payload.courierwiseSummary.first.avgDeliveryDays;
    }

    double avgDeliveryDays;
    if (overallAvgDaysStr != null && overallAvgDaysStr.isNotEmpty) {
      avgDeliveryDays =
          double.tryParse(overallAvgDaysStr.replaceAll(',', '')) ?? 0.0;
    } else {
      // Fallback: compute weighted average from courier-wise data
      avgDeliveryDays = totalDelivered > 0
          ? (weightedDeliveryDaysSum / totalDelivered)
          : 0.0;
    }

    final String avgDaysDisplay =
        (overallAvgDaysStr != null && overallAvgDaysStr.isNotEmpty)
        ? overallAvgDaysStr
        : avgDeliveryDays.toStringAsFixed(2);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ArrivedKpiCard(
          totalArrived: totalArrived,
          totalBooked: totalBooked,
          summary: summary,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _KpiCard(
                title: 'Avg Time Delivery',
                value: avgDaysDisplay,
                subtitle: 'Days (avg)',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SuccessRateCard(
                successRatio: successRatio,
                totalDelivered: totalDelivered,
                totalBooked: totalBooked,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildSuccessRateByCourierChart(
    CourierPerformanceController controller,
  ) {
    final summary = controller.courierwiseSummary;
    if (summary.isEmpty) return const SizedBox.shrink();

    final items = summary.take(4).toList();

    final groups = <BarChartGroupData>[];
    for (int i = 0; i < items.length; i++) {
      final success = double.tryParse(items[i].successRate) ?? 0;
      final failed = double.tryParse(items[i].failedRate) ?? 0;

      groups.add(
        BarChartGroupData(
          x: i,
          barsSpace: 4,
          barRods: [
            BarChartRodData(
              toY: success,
              color: const Color(0xFF34C759),
              width: 8,
              borderRadius: BorderRadius.circular(2),
            ),
            BarChartRodData(
              toY: failed,
              color: const Color(0xFFFF3B30),
              width: 8,
              borderRadius: BorderRadius.circular(2),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(top: 10, bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F7),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: const Color(0xFFE5E5EA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Text(
                'Success Rate By Courier',
                style: TextStyle(
                  fontFamily: 'SF Pro Display',
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: Colors.black,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: const [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _LegendDot(color: Color(0xFF34C759)),
                  SizedBox(height: 2),
                  Text(
                    'Success Rate (%)',
                    style: TextStyle(fontSize: 10, color: Colors.black87),
                  ),
                ],
              ),
              SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _LegendDot(color: Color(0xFFFF3B30)),
                  SizedBox(height: 2),
                  Text(
                    'Failure Attempt (%)',
                    style: TextStyle(fontSize: 10, color: Colors.black87),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 180,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                RotatedBox(
                  quarterTurns: 3,
                  child: const Text(
                    'Percentage',
                    style: TextStyle(fontSize: 10, color: Colors.black54),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: BarChart(
                    BarChartData(
                      maxY: 100,
                      barGroups: groups,
                      gridData: FlGridData(
                        show: true,
                        drawHorizontalLine: true,
                        horizontalInterval: 10,
                        getDrawingHorizontalLine: (value) => FlLine(
                          color: const Color(0xFFE5E5EA),
                          strokeWidth: 1,
                        ),
                        drawVerticalLine: false,
                      ),
                      borderData: FlBorderData(
                        show: true,
                        border: const Border(
                          left: BorderSide(color: Color(0xFFE5E5EA), width: 1),
                          bottom: BorderSide(
                            color: Color(0xFFE5E5EA),
                            width: 1,
                          ),
                          right: BorderSide(
                            color: Colors.transparent,
                            width: 0,
                          ),
                          top: BorderSide(color: Colors.transparent, width: 0),
                        ),
                      ),
                      titlesData: FlTitlesData(
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: 10,
                            reservedSize: 24,
                            getTitlesWidget: (value, meta) => Text(
                              value.toInt().toString(),
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.black54,
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        topTitles: AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                      ),
                      barTouchData: BarTouchData(enabled: false),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const SizedBox(width: 24),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: items.map((item) {
                    return SizedBox(
                      width: 50,
                      height: 24,
                      child: CourierLogoWidget(
                        pngUrl: item.courierName,
                        courierId: null,
                        accountTitle: null,
                        width: 50,
                        height: 24,
                        fit: BoxFit.contain,
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAvgDeliveryTimeByCourierChart(
    CourierPerformanceController controller,
  ) {
    final avgGraph = controller.avgDeliveryGraph;
    if (avgGraph.isEmpty) return const SizedBox.shrink();

    final entries = avgGraph.entries.toList();
    entries.sort((a, b) => a.key.compareTo(b.key));
    final items = entries.take(4).toList();

    double maxDays = 0;
    final groups = <BarChartGroupData>[];

    for (int i = 0; i < items.length; i++) {
      final days = (items[i].value.avgDays).toDouble();
      if (days > maxDays) maxDays = days;

      groups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: days,
              color: const Color(0xFF007AFF),
              width: 10,
              borderRadius: BorderRadius.circular(2),
            ),
          ],
        ),
      );
    }

    if (maxDays <= 0) {
      maxDays = 1;
    }
    // Fixed Y-axis range from 0 to 4.0 with 0.5 step as requested
    const double maxY = 4.0;

    return Container(
      margin: const EdgeInsets.only(top: 10, bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F7),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: const Color(0xFFE5E5EA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Average Delivery Time By Courier',
            style: TextStyle(
              fontFamily: 'SF Pro Display',
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: const [
              _LegendDot(color: Color(0xFF007AFF)),
              SizedBox(width: 4),
              Text(
                'Average Delivery Time (Days)',
                style: TextStyle(fontSize: 10, color: Colors.black87),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 180,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                RotatedBox(
                  quarterTurns: 3,
                  child: const Text(
                    'Days',
                    style: TextStyle(fontSize: 10, color: Colors.black54),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: BarChart(
                    BarChartData(
                      maxY: maxY,
                      barGroups: groups,
                      gridData: FlGridData(
                        show: true,
                        drawHorizontalLine: true,
                        horizontalInterval: 0.5,
                        getDrawingHorizontalLine: (value) => FlLine(
                          color: const Color(0xFFE5E5EA),
                          strokeWidth: 1,
                        ),
                        drawVerticalLine: false,
                      ),
                      borderData: FlBorderData(
                        show: true,
                        border: const Border(
                          left: BorderSide(color: Color(0xFFE5E5EA), width: 1),
                          bottom: BorderSide(
                            color: Color(0xFFE5E5EA),
                            width: 1,
                          ),
                          right: BorderSide(
                            color: Colors.transparent,
                            width: 0,
                          ),
                          top: BorderSide(color: Colors.transparent, width: 0),
                        ),
                      ),
                      titlesData: FlTitlesData(
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: 0.5,
                            reservedSize: 24,
                            getTitlesWidget: (value, meta) => Text(
                              value.toStringAsFixed(1),
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.black54,
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        topTitles: AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                      ),
                      barTouchData: BarTouchData(enabled: false),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const SizedBox(width: 24),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: items.map((entry) {
                    final courierName = entry.key;
                    return SizedBox(
                      width: 50,
                      height: 24,
                      child: CourierLogoWidget(
                        pngUrl: courierName,
                        courierId: null,
                        accountTitle: null,
                        width: 50,
                        height: 24,
                        fit: BoxFit.contain,
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInProcessRateByCourierChart(
    CourierPerformanceController controller,
  ) {
    final rateGraph = controller.rateGraph;
    if (rateGraph.isEmpty) return const SizedBox.shrink();

    final entries = rateGraph.entries.toList();
    entries.sort((a, b) => a.key.compareTo(b.key));
    final items = entries.take(4).toList();

    final groups = <BarChartGroupData>[];
    for (int i = 0; i < items.length; i++) {
      final inprocess = (items[i].value.inprocessRate).toDouble();

      groups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: inprocess,
              color: const Color(0xFFFF9500),
              width: 10,
              borderRadius: BorderRadius.circular(2),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(top: 10, bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F7),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: const Color(0xFFE5E5EA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Success Rate By Courier',
            style: TextStyle(
              fontFamily: 'SF Pro Display',
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: const [
              _LegendDot(color: Color(0xFFFF9500)),
              SizedBox(width: 4),
              Text(
                'In-Process Rate (%)',
                style: TextStyle(fontSize: 10, color: Colors.black87),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 180,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                RotatedBox(
                  quarterTurns: 3,
                  child: const Text(
                    'Percentage',
                    style: TextStyle(fontSize: 10, color: Colors.black54),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: BarChart(
                    BarChartData(
                      maxY: 100,
                      barGroups: groups,
                      gridData: FlGridData(
                        show: true,
                        drawHorizontalLine: true,
                        horizontalInterval: 10,
                        getDrawingHorizontalLine: (value) => FlLine(
                          color: const Color(0xFFE5E5EA),
                          strokeWidth: 1,
                        ),
                        drawVerticalLine: false,
                      ),
                      borderData: FlBorderData(
                        show: true,
                        border: const Border(
                          left: BorderSide(color: Color(0xFFE5E5EA), width: 1),
                          bottom: BorderSide(
                            color: Color(0xFFE5E5EA),
                            width: 1,
                          ),
                          right: BorderSide(
                            color: Colors.transparent,
                            width: 0,
                          ),
                          top: BorderSide(color: Colors.transparent, width: 0),
                        ),
                      ),
                      titlesData: FlTitlesData(
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: 10,
                            reservedSize: 24,
                            getTitlesWidget: (value, meta) => Text(
                              value.toInt().toString(),
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.black54,
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        topTitles: AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                      ),
                      barTouchData: BarTouchData(enabled: false),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const SizedBox(width: 24),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: items.map((entry) {
                    final courierName = entry.key;
                    return SizedBox(
                      width: 50,
                      height: 24,
                      child: CourierLogoWidget(
                        pngUrl: courierName,
                        courierId: null,
                        accountTitle: null,
                        width: 50,
                        height: 24,
                        fit: BoxFit.contain,
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ],
      ),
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
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: summary
                .map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: SizedBox(
                      width: 260,
                      child: _buildCodSummaryCard(item),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildCodSummaryCard(CourierWiseSummary item) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E5EA)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Courier: ${item.courierName}',
            style: const TextStyle(
              fontFamily: 'SF Pro Display',
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          _CourierStatRow(
            label: 'Booked',
            value:
                '${item.bookedOrders} (${_formatToTwoDecimals(item.bookedAmount)})',
          ),
          _CourierStatRow(
            label: 'Arrived',
            value:
                '${item.arrivedOrders} (${_formatToTwoDecimals(item.arrivedAmount ?? '0.00')})',
          ),
          _CourierStatRow(
            label: 'In-Process',
            value:
                '${item.inprocessOrders} (${_formatToTwoDecimals(item.inprocessAmount ?? '0.00')})',
          ),
          _CourierStatRow(
            label: 'Failed Attempt',
            value:
                '${item.failedOrders} (${_formatToTwoDecimals(item.failedAmount ?? '0.00')})',
          ),
          _CourierStatRow(
            label: 'Delivered',
            value:
                '${item.deliveredOrders} (${_formatToTwoDecimals(item.deliveredAmount ?? '0.00')})',
          ),
          _CourierStatRow(
            label: 'Return',
            value:
                '${item.returnedOrders} (${_formatToTwoDecimals(item.returnedAmount ?? '0.00')})',
          ),
        ],
      ),
    );
  }

  Widget _buildCodAmountSummaryTotals(CourierPerformanceController controller) {
    final summary = controller.courierwiseSummary;
    if (summary.isEmpty) return const SizedBox.shrink();

    int totalBookedOrders = 0;
    int totalArrivedOrders = 0;
    int totalInprocessOrders = 0;
    int totalFailedOrders = 0;
    int totalDeliveredOrders = 0;
    int totalReturnedOrders = 0;

    double totalBookedAmount = 0;
    double totalArrivedAmount = 0;
    double totalInprocessAmount = 0;
    double totalFailedAmount = 0;
    double totalDeliveredAmount = 0;
    double totalReturnedAmount = 0;

    for (final item in summary) {
      totalBookedOrders += int.tryParse(item.bookedOrders) ?? 0;
      totalArrivedOrders += int.tryParse(item.arrivedOrders) ?? 0;
      totalInprocessOrders += int.tryParse(item.inprocessOrders) ?? 0;
      totalFailedOrders += int.tryParse(item.failedOrders) ?? 0;
      totalDeliveredOrders += int.tryParse(item.deliveredOrders) ?? 0;
      totalReturnedOrders += int.tryParse(item.returnedOrders) ?? 0;

      totalBookedAmount +=
          double.tryParse(item.bookedAmount.replaceAll(',', '')) ?? 0;
      totalArrivedAmount +=
          double.tryParse((item.arrivedAmount ?? '0').replaceAll(',', '')) ?? 0;
      totalInprocessAmount +=
          double.tryParse((item.inprocessAmount ?? '0').replaceAll(',', '')) ??
          0;
      totalFailedAmount +=
          double.tryParse((item.failedAmount ?? '0').replaceAll(',', '')) ?? 0;
      totalDeliveredAmount +=
          double.tryParse((item.deliveredAmount ?? '0').replaceAll(',', '')) ??
          0;
      totalReturnedAmount +=
          double.tryParse((item.returnedAmount ?? '0').replaceAll(',', '')) ??
          0;
    }

    Widget buildRow(String label, int count, double amount) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'SF Pro Display',
                fontWeight: FontWeight.w500,
                fontSize: 13,
                color: Colors.black,
              ),
            ),
            Text(
              '${count.toString()}',
              style: const TextStyle(
                fontFamily: 'SF Pro Display',
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: Colors.black,
              ),
              textAlign: TextAlign.right,
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFE6F1FF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildRow('Total Booked', totalBookedOrders, totalBookedAmount),
          buildRow('Total Arrived', totalArrivedOrders, totalArrivedAmount),
          buildRow(
            'Total In-Process',
            totalInprocessOrders,
            totalInprocessAmount,
          ),
          buildRow(
            'Total Failed Attempt',
            totalFailedOrders,
            totalFailedAmount,
          ),
          buildRow(
            'Total Delivered',
            totalDeliveredOrders,
            totalDeliveredAmount,
          ),
          buildRow('Total Return', totalReturnedOrders, totalReturnedAmount),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'SF Pro Display',
              fontWeight: FontWeight.w500,
              fontSize: 13,
              color: Colors.black,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'SF Pro Display',
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: Colors.black,
            ),
            textAlign: TextAlign.right,
          ),
        ],
      ),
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
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: summary
                .map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: SizedBox(
                      width: 260,
                      child: _CourierPerformanceCard(item: item),
                    ),
                  ),
                )
                .toList(),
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
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: avgDays <= 2
                              ? Colors.green[100]
                              : avgDays <= 4
                              ? Colors.orange[100]
                              : Colors.red[100],
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          '$avgDays days',
                          style: TextStyle(
                            color: avgDays <= 2
                                ? Colors.green[700]
                                : avgDays <= 4
                                ? Colors.orange[700]
                                : Colors.red[700],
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
                    Row(children: [_buildCourierIconLarge(courierName)]),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _buildProgressBar(
                            'Success',
                            rates.successRate,
                            Colors.green,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildProgressBar(
                            'Failed',
                            rates.failedRate,
                            Colors.red,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildProgressBar(
                            'In Process',
                            rates.inprocessRate,
                            Colors.orange,
                          ),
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
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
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
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: summary
                .map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: SizedBox(
                      width: 260,
                      child: _ProvincePerformanceCard(item: item),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildRegionalPerformanceSummary(CourierPerformanceController controller) {
    final summary = controller.provincewiseSummary;
    if (summary.isEmpty) return const SizedBox.shrink();

    int totalBooked = 0;
    int totalArrived = 0;
    int totalInProcess = 0;
    int totalFailedAttempt = 0;
    int totalDelivered = 0;
    int totalReturn = 0;

    for (var item in summary) {
      totalBooked += int.tryParse(item.bookedOrders) ?? 0;
      totalArrived += int.tryParse(item.arrivedOrders) ?? 0;
      totalInProcess += int.tryParse(item.inprocessOrders) ?? 0;
      totalFailedAttempt += int.tryParse(item.failedOrders) ?? 0;
      totalDelivered += int.tryParse(item.deliveredOrders) ?? 0;
      totalReturn += int.tryParse(item.returnedOrders) ?? 0;
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFE6F1FF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSummaryRow('Total Booked', totalBooked.toString()),
          _buildSummaryRow('Total Arrived', totalArrived.toString()),
          _buildSummaryRow('Total In-Process', totalInProcess.toString()),
          _buildSummaryRow('Total Failed Attempt', totalFailedAttempt.toString()),
          _buildSummaryRow('Total Delivered', totalDelivered.toString()),
          _buildSummaryRow('Total Return', totalReturn.toString()),
        ],
      ),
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
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'SF Pro Display',
            fontWeight: FontWeight.w400,
            fontSize: 13,
            color: Color(0xFF8E8E93),
          ),
        ),
      ],
    );
  }
}

class _CourierPerformanceCard extends StatelessWidget {
  final CourierWiseSummary item;

  const _CourierPerformanceCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E5EA)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Courier: ${item.courierName}',
            style: const TextStyle(
              fontFamily: 'SF Pro Display',
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          _CourierStatRow(label: 'Booked', value: item.bookedOrders),
          _CourierStatRow(label: 'Arrived', value: item.arrivedOrders),
          _CourierStatRow(label: 'In-Process', value: item.inprocessOrders),
          _CourierStatRow(label: 'Failed Attempt', value: item.failedOrders),
          _CourierStatRow(label: 'Delivered', value: item.deliveredOrders),
          _CourierStatRow(label: 'Return', value: item.returnedOrders),
          _CourierStatRow(
            label: 'Success Rate (%)',
            value: '${item.successRate}',
          ),
          _CourierStatRow(
            label: 'Avg. Delivery Time (days)',
            value: item.avgDeliveryDays,
          ),
          _CourierStatRow(
            label: 'Within 1 Day',
            value: item.deliveredWithin1Day,
          ),
          _CourierStatRow(
            label: 'Within 2 Days',
            value: item.deliveredWithin2Days,
          ),
          _CourierStatRow(
            label: 'Within 3 Days',
            value: item.deliveredWithin3Days,
          ),
          _CourierStatRow(
            label: 'After 3 Days',
            value: item.deliveredAfter3Days,
          ),
        ],
      ),
    );
  }
}

class _CourierStatRow extends StatelessWidget {
  final String label;
  final String value;

  const _CourierStatRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: 'SF Pro Display',
                fontWeight: FontWeight.w400,
                fontSize: 12,
                color: Color(0xFF444444),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'SF Pro Display',
              fontWeight: FontWeight.w600,
              fontSize: 12,
              color: Colors.black,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProvincePerformanceCard extends StatelessWidget {
  final ProvinceWiseSummary item;

  const _ProvincePerformanceCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E5EA)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Courier: ${item.courierName}',
            style: const TextStyle(
              fontFamily: 'SF Pro Display',
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Province: ${item.provinceName}',
            style: const TextStyle(
              fontFamily: 'SF Pro Display',
              fontWeight: FontWeight.w400,
              fontSize: 12,
              color: Color(0xFF666666),
            ),
          ),
          const SizedBox(height: 8),
          _CourierStatRow(label: 'Booked', value: item.bookedOrders),
          _CourierStatRow(label: 'Arrived', value: item.arrivedOrders),
          _CourierStatRow(label: 'In-Process', value: item.inprocessOrders),
          _CourierStatRow(label: 'Failed Attempt', value: item.failedOrders),
          _CourierStatRow(label: 'Delivered', value: item.deliveredOrders),
          _CourierStatRow(label: 'Return', value: item.returnedOrders),
          _CourierStatRow(
            label: 'Success Rate (%)',
            value: item.successRate ?? '0',
          ),
          _CourierStatRow(
            label: 'Avg. Delivery Time (days)',
            value: item.avgDeliveryDays ?? '0',
          ),
          _CourierStatRow(
            label: 'Within 1 Day',
            value: item.deliveredWithin1Day,
          ),
          _CourierStatRow(
            label: 'Within 2 Days',
            value: item.deliveredWithin2Days,
          ),
          _CourierStatRow(
            label: 'Within 3 Days',
            value: item.deliveredWithin3Days,
          ),
          _CourierStatRow(
            label: 'After 3 Days',
            value: item.deliveredAfter3Days,
          ),
        ],
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;

  const _KpiCard({
    required this.title,
    required this.value,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      constraints: const BoxConstraints(minHeight: 90),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F7),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: const Color(0xFFE5E5EA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'SF Pro Display',
              fontWeight: FontWeight.w500,
              fontSize: 12,
              color: Color(0xFF8E8E93),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'SF Pro Display',
              fontWeight: FontWeight.w700,
              fontSize: 18,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'SF Pro Display',
              fontWeight: FontWeight.w400,
              fontSize: 11,
              color: Color(0xFF8E8E93),
            ),
          ),
        ],
      ),
    );
  }
}

class _ArrivedKpiCard extends StatelessWidget {
  final int totalArrived;
  final int totalBooked;
  final List<CourierWiseSummary> summary;

  const _ArrivedKpiCard({
    required this.totalArrived,
    required this.totalBooked,
    required this.summary,
  });

  @override
  Widget build(BuildContext context) {
    final data = summary.take(10).toList();
    final spots = <FlSpot>[];

    for (var entry in data.asMap().entries) {
      final index = entry.key;
      final item = entry.value;
      final y = double.tryParse(item.arrivedOrders) ?? 0.0;
      spots.add(FlSpot(index.toDouble(), y));
    }

    if (spots.isEmpty) {
      spots.add(const FlSpot(0, 0));
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      constraints: const BoxConstraints(minHeight: 90),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F7),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: const Color(0xFFE5E5EA)),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Arrived Shipment',
                style: TextStyle(
                  fontFamily: 'SF Pro Display',
                  fontWeight: FontWeight.w500,
                  fontSize: 12,
                  color: Color(0xFF8E8E93),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                totalArrived.toString(),
                style: const TextStyle(
                  fontFamily: 'SF Pro Display',
                  fontWeight: FontWeight.w700,
                  fontSize: 20,
                  color: Colors.black,
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: 40,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(show: false),
                  titlesData: FlTitlesData(show: false),
                  borderData: FlBorderData(show: false),
                  lineTouchData: LineTouchData(enabled: false),
                  minX: 0,
                  maxX: spots.length > 1 ? spots.length - 1 : 1,
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      color: const Color(0xFF007AFF),
                      barWidth: 2,
                      dotData: FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        color: const Color(0xFF007AFF).withOpacity(0.18),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SuccessRateCard extends StatelessWidget {
  final double successRatio;
  final int totalDelivered;
  final int totalBooked;

  const _SuccessRateCard({
    required this.successRatio,
    required this.totalDelivered,
    required this.totalBooked,
  });

  @override
  Widget build(BuildContext context) {
    final percentage = (successRatio * 100).clamp(0.0, 100.0);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      constraints: const BoxConstraints(minHeight: 90),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F7),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: const Color(0xFFE5E5EA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Success Rate',
            style: TextStyle(
              fontFamily: 'SF Pro Display',
              fontWeight: FontWeight.w500,
              fontSize: 12,
              color: Color(0xFF8E8E93),
            ),
          ),
          const SizedBox(height: 4),
          _SuccessGauge(percentage: percentage / 100),
        ],
      ),
    );
  }
}

class _SuccessGauge extends StatelessWidget {
  final double percentage; // 0.0 - 1.0

  const _SuccessGauge({required this.percentage});

  @override
  Widget build(BuildContext context) {
    final clamped = percentage.clamp(0.0, 1.0);

    return SizedBox(
      height: 50,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(double.infinity, double.infinity),
            painter: _SuccessGaugePainter(percentage: clamped),
          ),
          Text(
            '${(clamped * 100).toStringAsFixed(0)}%',
            style: const TextStyle(
              fontFamily: 'SF Pro Display',
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: Colors.black,
            ),
          ),
        ],
      ),
    );
  }
}

class _SuccessGaugePainter extends CustomPainter {
  final double percentage; // 0.0 - 1.0

  _SuccessGaugePainter({required this.percentage});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height);
    final radius = math.min(size.width, size.height * 2) / 2 - 4;

    final basePaint = Paint()
      ..color = const Color(0xFFF2F2F7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;

    final progressPaint = Paint()
      ..color = const Color(0xFF34C759)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;

    final rect = Rect.fromCircle(center: center, radius: radius);
    const startAngle = math.pi; // 180 degrees
    const sweepAngle = math.pi; // full semi-circle

    canvas.drawArc(rect, startAngle, sweepAngle, false, basePaint);

    final progressSweep = sweepAngle * percentage;
    canvas.drawArc(rect, startAngle, progressSweep, false, progressPaint);
  }

  @override
  bool shouldRepaint(covariant _SuccessGaugePainter oldDelegate) {
    return oldDelegate.percentage != percentage;
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  const _LegendDot({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
