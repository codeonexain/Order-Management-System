import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import '../controllers/dashboard_controller.dart';
import '../models/dashboard_reporting_model.dart';

import '../widgets/connectivity_wrapper.dart';
import 'menu.dart';
import 'report.dart';
import 'package:fl_chart/fl_chart.dart';
import 'order_list_screen.dart';
import '../widgets/courier_logo_widget.dart';
import '../widgets/custom_date_selector.dart';
import '../utils/Layout/app_bottom_bar.dart';


class DashboardScreen extends StatefulWidget {
  DashboardScreen({Key? key}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with WidgetsBindingObserver {
  late final DashboardController controller;
  
  // Static variable to preserve date range across screen navigations
  static DateTimeRange? _lastUserSelectedDateRange;
  
  final Rx<DateTimeRange> _currentDateRange = Rx<DateTimeRange>(
    _lastUserSelectedDateRange ?? DateTimeRange(
      start: DateTime.now().subtract(const Duration(days: 3)),
      end: DateTime.now(),
    ),
  );
  


  
  String _formatNumber(dynamic value) {
    if (value == null) return '0';
    
    
    String numStr = value.toString();
    
    
    List<String> parts = numStr.split('.');
    String integerPart = parts[0];
    String decimalPart = parts.length > 1 ? '.${parts[1]}' : '';
    
    
    String formattedInteger = '';
    for (int i = 0; i < integerPart.length; i++) {
      if (i > 0 && (integerPart.length - i) % 3 == 0) {
        formattedInteger += ',';
      }
      formattedInteger += integerPart[i];
    }
    
    return formattedInteger + decimalPart;
  }

  
  String _getDateRangeFormatted(DateTime start, DateTime end) {
    String format(DateTime d) =>
        '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';
    return '${format(start)} to ${format(end)}';
  }

  
  double _calculateAmplitude(double amount) {
    
    
    double baseAmplitude = 10.0;
    double scaleFactor = 0.0001;
    double additionalAmplitude = amount * scaleFactor;
    
    
    return math.min(baseAmplitude + additionalAmplitude, 25.0);
  }

  
  double _calculateFrequency(double amount) {
    
    
    double baseFrequency = 0.3;
    double scaleFactor = 0.00001;
    double additionalFrequency = amount * scaleFactor;
    
    
    return math.min(baseFrequency + additionalFrequency, 1.2);
  }




  @override
  void initState() {
    super.initState();
    
    // Register lifecycle observer
    WidgetsBinding.instance.addObserver(this);
    
    if (!Get.isRegistered<DashboardController>()) {
      try {
        Get.put(DashboardController());
      } catch (_) {
        Get.lazyPut<DashboardController>(() => DashboardController());
      }
    }
    controller = Get.find<DashboardController>();
    
    // Use preserved date range or default to last 4 days
    if (_lastUserSelectedDateRange != null) {
      _currentDateRange.value = _lastUserSelectedDateRange!;
      // Fetch data with the preserved date range
      _fetchDashboardDataWithRange(_lastUserSelectedDateRange!.start, _lastUserSelectedDateRange!.end);
    } else {
      // Only fetch default data if no preserved range exists
      _fetchDashboardData();
    }
    
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.white,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
      systemNavigationBarDividerColor: Colors.transparent,
    ));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.white,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
      systemNavigationBarDividerColor: Colors.transparent,
    ));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    
    // When app comes back into focus, restore the preserved date range
    if (state == AppLifecycleState.resumed) {
      if (_lastUserSelectedDateRange != null) {
        _currentDateRange.value = _lastUserSelectedDateRange!;
        // Refresh data with the preserved date range
        _fetchDashboardDataWithRange(_lastUserSelectedDateRange!.start, _lastUserSelectedDateRange!.end);
      }
    }
  }

  @override
  void dispose() {
    // Remove lifecycle observer
    WidgetsBinding.instance.removeObserver(this);
    
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.white,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
      systemNavigationBarDividerColor: Colors.transparent,
    ));
    super.dispose();
  }

  Future<void> _fetchDashboardData({bool forceRefresh = false}) async {
    
    final endDate = DateTime.now(); 
    final startDate = endDate.subtract(const Duration(days: 3));
    
    await _fetchDashboardDataWithRange(startDate, endDate, forceRefresh: forceRefresh);
  }

  Future<void> _fetchDashboardDataWithRange(DateTime startDate, DateTime endDate, {bool forceRefresh = false}) async {
    final startStr = '${startDate.year}-${startDate.month.toString().padLeft(2, '0')}-${startDate.day.toString().padLeft(2, '0')}';
    final endStr = '${endDate.year}-${endDate.month.toString().padLeft(2, '0')}-${endDate.day.toString().padLeft(2, '0')}';
    
    
    
    
    _currentDateRange.value = DateTimeRange(start: startDate, end: endDate);
    
    await controller.fetchDashboardData(startDate: startStr, endDate: endStr, forceRefresh: forceRefresh);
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
          systemNavigationBarDividerColor: Colors.transparent,
        ),
        child: Scaffold(
      extendBody: true,
      extendBodyBehindAppBar: false,
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        title: SvgPicture.asset(
          'assets/Frame.svg',
          width: 50,
          height: 30,
          color: Color(0xFF007AFF),
        ),
        actions: [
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
                          initialStartDate: _currentDateRange.value.start,
                          initialEndDate: _currentDateRange.value.end,
                        ),
                      ),
                    );
                  },
                );
                if (picked != null) {
                  await _fetchDashboardDataWithRange(picked.start, picked.end);
                }
              },
            ),
          ],
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Container(
              height: 1,
              color: Colors.grey[300],
            ),
        ),
      ),
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  
                  Container(
                    width: 80,
                    height: 80,
                    child: Stack(
                      children: [
                        
                        Center(
                          child: SizedBox(
                            width: 60,
                            height: 60,
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Color(0xFF007AFF).withOpacity(0.3),
                              ),
                            ),
                          ),
                        ),
                        
                        Center(
                          child: SizedBox(
                            width: 40,
                            height: 40,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Color(0xFF007AFF),
                              ),
                            ),
                          ),
                        ),
                        
                        Center(
                          child: TweenAnimationBuilder<double>(
                            duration: Duration(milliseconds: 1000),
                            tween: Tween(begin: 0.0, end: 1.0),
                            builder: (context, value, child) {
                              return Transform.scale(
                                scale: 0.5 + (0.5 * value),
                                child: Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: Color(0xFF007AFF),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 24),
                  
                  
                  
                  
                  SizedBox(height: 16),
                  Text(
                    '',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }
          
          if (controller.error.value.isNotEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline_rounded, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    '',
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    controller.error.value,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _fetchDashboardData,
                    child: Text('Retry'),
                  ),
                ],
              ),
            );
          }
          
          return RefreshIndicator(
            onRefresh: () async {
              await _fetchDashboardData(forceRefresh: true);
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: AnimationLimiter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(0, 0, 0, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: AnimationConfiguration.toStaggeredList(
                      duration: const Duration(milliseconds: 600),
                      childAnimationBuilder: (widget) => SlideAnimation(
                        verticalOffset: 50.0,
                        child: FadeInAnimation(
                          child: widget,
                        ),
                      ),
                      children: [
                        // Overlapping header and card using Stack
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            // Gradient background
                            Container(
                              width: MediaQuery.of(context).size.width,
                              height: 110,
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xFF7BBEFF), // slightly darker blue
                                    Color(0xFFB3D8FF), // lighter blue
                                    Color(0xFFEAF4FF), // very light blue
                                  ],
                                  stops: [0.0, 0.5, 1.0],
                                ),
                                borderRadius: BorderRadius.only(
                                  topLeft: Radius.circular(36),
                                  topRight: Radius.circular(36),
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Dashboard',
                                      style: GoogleFonts.inter(
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black,
                                      ),
                                    ),
                                    Obx(() {
                                      final range = _currentDateRange.value;
                                      final today = DateTime.now();
                                      final isEndDateToday = range.end.year == today.year && 
                                                          range.end.month == today.month && 
                                                          range.end.day == today.day;
                                      String displayText;
                                      if (isEndDateToday) {
                                        final days = range.end.difference(range.start).inDays + 1;
                                        displayText = 'Last $days Days';
                                      } else {
                                        displayText = _getDateRangeFormatted(range.start, range.end);
                                      }
                                      return Text(
                                        displayText,
                                        style: GoogleFonts.poppins(
                                          color: Colors.black,
                                          fontSize: isEndDateToday ? 12 : 10,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      );
                                    }),
                                  ],
                                ),
                              ),
                            ),
                            // Overlapping card
                            Positioned(
                              left: 16,
                              right: 16,
                              top: 80,
                              child: Material(
                                elevation: 8,
                                borderRadius: BorderRadius.circular(16),
                                shadowColor: Colors.black26,
                                child: Container(
                                  padding: EdgeInsets.fromLTRB(16, 20, 16, 20),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      // Move the label up
                                      Padding(
                                        padding: const EdgeInsets.only(top: 0, bottom: 2),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              'Total Outstanding',
                                              style: GoogleFonts.inter(
                                                fontSize: 14,
                                                color: Color(0xFF666666),
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            SvgPicture.asset(
                                              'assets/i.svg',
                                              width: 15,
                                              height: 15,
                                              color: Color(0xFF666666),
                                            ),
                                          ],
                                        ),
                                      ),
                                      // Add more space between label and amount
                                      const SizedBox(height: 16),
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: [
                                          // Move amount a bit down
                                          Padding(
                                            padding: const EdgeInsets.only(bottom: 6),
                                            child: Obx(() => Text(
                                              'Rs. ${_formatNumber(controller.totalCurrentOutstanding.value)}',
                                              style: GoogleFonts.inter(
                                                fontSize: 24,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.black,
                                              ),
                                            )),
                                          ),
                                          const Spacer(),
                                          // Make the graph dynamic based on totalCurrentOutstanding
                                          SizedBox(
                                            width: 70,
                                            height: 60,
                                            child: Obx(() {
                                              final num value = controller.totalCurrentOutstanding.value;
                                              final double safeValue = value < 0 ? 0.0 : value.toDouble();
                                              return CustomPaint(
                                                painter: SineWavePainter(
                                                  color: const Color(0xFF007AFF),
                                                  amplitude: _calculateAmplitude(safeValue),
                                                  frequency: _calculateFrequency(safeValue),
                                                ),
                                                size: const Size(70, 60),
                                              );
                                            }),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 130),

                        // Total Outstanding Card
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Container(
                            width: double.infinity,
                            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Current Outstanding',
                                      style: GoogleFonts.inter(
                                        fontSize: 14,
                                        color: Color(0xFF666666),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    SvgPicture.asset(
                                      'assets/i.svg',
                                      width: 15,
                                      height: 15,
                                      color: Color(0xFF666666),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 2),
                                Obx(() => Text(
                                  'PKR ${_formatNumber(controller.totalOutstanding.value)}',
                                  style: GoogleFonts.inter(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                )),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: 20),

                        // Estimated Available for Withdrawal Card
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Container(
                            width: double.infinity,
                            padding: EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        'Estimated Available for Withdrawal',
                                        style: GoogleFonts.inter(
                                          fontSize: 14,
                                          color: Color(0xFF666666),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    SvgPicture.asset(
                                      'assets/i.svg',
                                      width: 15,
                                      height: 15,
                                      color: Color(0xFF666666),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 2),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Obx(() {
                                        final available = controller.last3DaysOutstanding.value;
                                        final safeAvailable = available < 0 ? 0 : available;
                                        return Text(
                                          'PKR ${_formatNumber(safeAvailable)}',
                                          style: GoogleFonts.inter(
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                            color: const Color(0xFF1BB535),
                                          ),
                                        );
                                      }),
                                    ),
                                    SizedBox(
                                      width: 100,
                                      height: 50,
                                      child: Obx(() {
                                        final num available = controller.last3DaysOutstanding.value;
                                        final double safeAvailable =
                                            available < 0 ? 0.0 : available.toDouble();
                                        return CustomPaint(
                                          painter: SineWavePainter(
                                            color: const Color(0xFF1BB535),
                                            amplitude: _calculateAmplitude(safeAvailable),
                                            frequency: _calculateFrequency(safeAvailable),
                                          ),
                                          size: const Size(100, 50),
                                        );
                                      }),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: 20),

                        
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Container(
                            width: double.infinity,
                            padding: EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Orders',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF666666),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      SizedBox(height: 4),
                                      Obx(() => Text(
                                        controller.orders.value.toString(),
                                        style: GoogleFonts.inter(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black,
                                        ),
                                      )),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Revenue',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF666666),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      SizedBox(height: 4),
                                      Obx(() => Text(
                                        'PKR ${_formatNumber(controller.revenue.value)}',
                                        style: GoogleFonts.inter(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black,
                                        ),
                                      )),
                                    ],
                                  ),
                                ),
                                SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Product Sold',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF666666),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      SizedBox(height: 4),
                                      Obx(() => Text(
                                        controller.productsSold.value.toString(),
                                        style: GoogleFonts.inter(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black,
                                        ),
                                      )),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: 20),

                        
                        Obx(() {
                          final courierPaymentData = controller.courierPaymentData;
                          final isLoading = controller.isLoading.value;
                          
                          
                          
                          if (isLoading) {
                            return Column(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  child: Container(
                                    padding: EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: Colors.white, width: 2),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Container(
                                                width: 100,
                                                height: 14,
                                                decoration: BoxDecoration(
                                                  color: Colors.grey[300],
                                                  borderRadius: BorderRadius.circular(4),
                                                ),
                                              ),
                                              SizedBox(height: 8),
                                              Container(
                                                width: 80,
                                                height: 20,
                                                decoration: BoxDecoration(
                                                  color: Colors.grey[300],
                                                  borderRadius: BorderRadius.circular(4),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        SizedBox(width: 8),
                                        Container(
                                          width: 96,
                                          height: 60,
                                          decoration: BoxDecoration(
                                            color: Colors.grey[300],
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                SizedBox(height: 16),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  child: Container(
                                    padding: EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: Colors.white, width: 2),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Container(
                                                width: 100,
                                                height: 14,
                                                decoration: BoxDecoration(
                                                  color: Colors.grey[300],
                                                  borderRadius: BorderRadius.circular(4),
                                                ),
                                              ),
                                              SizedBox(height: 8),
                                              Container(
                                                width: 80,
                                                height: 20,
                                                decoration: BoxDecoration(
                                                  color: Colors.grey[300],
                                                  borderRadius: BorderRadius.circular(4),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        SizedBox(width: 8),
                                        Container(
                                          width: 96,
                                          height: 60,
                                          decoration: BoxDecoration(
                                            color: Colors.grey[300],
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            );
                          }
                          
                          if (courierPaymentData.isEmpty) {
                            
                            return Column(
                              children: [
                                Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  child: PaymentCard(
                                    title: 'Pending Payment',
                                    amount: 'Rs. 0',
                                    shipment: '0',
                                  ),
                                ),
                                SizedBox(height: 16),
                                Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  child: PaymentCard(
                                    title: 'Pending Payment',
                                    amount: 'Rs. 0',
                                    shipment: '0',
                                  ),
                                ),
                              ],
                            );
                          }
                          
                          
                          return Column(
                            children: courierPaymentData.map((courier) {
                               
                               
                               return Padding(
                                 padding: EdgeInsets.only(bottom: 16),
                                 child: Padding(
                                   padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                   child: PaymentCard(
                                     title: 'Pending Payment',
                                     amount: 'Rs. ${_formatNumber(courier.pendingPayment)}',
                                     shipment: '${courier.shipments}',
                                     logoUrl: courier.logo,
                                     pngUrl: courier.png,
                                     courierName: courier.courierName,
                                   ),
                                 ),
                               );
                             }).toList(),
                          );
                        }),
                        SizedBox(height: 20),

                        
                        Padding(
                          padding: const EdgeInsets.only(left: 15.0), // Move text to the right
                          child: Text(
                            'Order Status',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                        ),
                        SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Container(
                            width: double.infinity,
                            padding: EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [

                              Center(
                                child: SizedBox(
                                  width: 180,
                                  height: 180,
                                  child: Obx(() {
                                    final statusData = controller.orderStatusSummary;
                                    if (statusData.isEmpty) {
                                      return Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            'No Data',
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: Color(0xFF8E8E93),
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                          Text(
                                            '0',
                                            style: TextStyle(
                                              fontSize: 28,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.black,
                                            ),
                                          ),
                                        ],
                                      );
                                    }
                                    // Show all statuses, not just a filtered subset
                                    final dynamicColors = [
                                      Color(0xFF007AFF),
                                      Color(0xFFFFD1DC),
                                      Color(0xFFFFD60A),
                                      Color(0xFFA3FFB0),
                                      Color(0xFFB39DDB),
                                      Color(0xFF80CBC4),
                                      Color(0xFFFFAB91),
                                      Color(0xFFB0BEC5),
                                      Color(0xFFFFF59D),
                                      Color(0xFFEF9A9A),
                                      Color(0xFF81D4FA),
                                      Color(0xFFC5E1A5),
                                    ];
                                    final allStatuses = List.of(statusData);
                                    allStatuses.sort((a, b) => b.quantity.compareTo(a.quantity));
                                    final sections = <PieChartSectionData>[];
                                    int totalShownStatuses = 0;
                                    for (int i = 0; i < allStatuses.length; i++) {
                                      final item = allStatuses[i];
                                      final color = dynamicColors[i % dynamicColors.length];
                                      sections.add(
                                        PieChartSectionData(
                                          color: color,
                                          value: item.quantity.toDouble(),
                                          radius: 24,
                                          showTitle: false,
                                        ),
                                      );
                                      totalShownStatuses += item.quantity;
                                    }
                                    return Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        PieChart(
                                          PieChartData(
                                            sections: sections,
                                            centerSpaceRadius: 48,
                                            sectionsSpace: 0,
                                            startDegreeOffset: -90,
                                            borderData: FlBorderData(show: false),
                                          ),
                                        ),
                                        Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              'Total',
                                              style: TextStyle(
                                                fontSize: 14,
                                                color: Color(0xFF8E8E93),
                                                fontWeight: FontWeight.w400,
                                              ),
                                            ),
                                            Text(
                                              totalShownStatuses.toString(),
                                              style: TextStyle(
                                                fontSize: 28,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.black,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    );
                                  }),
                                ),
                              ),
                              SizedBox(height: 16),
                              
                              Obx(() {
                                final statusData = controller.orderStatusSummary;
                                if (statusData.isEmpty) {
                                  return Column(
                                    children: [
                                      _StatusRow(
                                        color: Color(0xFF007AFF),
                                        label: 'No Data',
                                        value: '0',
                                      ),
                                    ],
                                  );
                                }
                                // Show all statuses, not just a filtered subset
                                final dynamicColors = [
                                  Color(0xFF007AFF),
                                  Color(0xFFFFD1DC),
                                  Color(0xFFFFD60A),
                                  Color(0xFFA3FFB0),
                                  Color(0xFFB39DDB),
                                  Color(0xFF80CBC4),
                                  Color(0xFFFFAB91),
                                  Color(0xFFB0BEC5),
                                  Color(0xFFFFF59D),
                                  Color(0xFFEF9A9A),
                                  Color(0xFF81D4FA),
                                  Color(0xFFC5E1A5),
                                ];
                                final sortedStatuses = List.of(statusData);
                                sortedStatuses.sort((a, b) => b.quantity.compareTo(a.quantity));
                                return Column(
                                  children: List.generate(sortedStatuses.length, (i) {
                                    final item = sortedStatuses[i];
                                    final color = dynamicColors[i % dynamicColors.length];
                                    return Padding(
                                      padding: EdgeInsets.only(bottom: 8),
                                      child: _StatusRow(
                                        color: color,
                                        label: item.name,
                                        value: '${item.quantity}',
                                      ),
                                    );
                                  }),
                                );
                              }),
                            ],
                          ),
                        ),
                        ),
                        SizedBox(height: 24),
                        Padding(
                          padding: const EdgeInsets.only(left: 20.0), // Move text to the right
                          child: Text(
                            'Order Status Summary',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                        ),
                        SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Container(
                            width: MediaQuery.of(context).size.width, 
                            padding: EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Obx(() {
                                  final statusData = controller.orderStatusSummary;
                                  
                                  
                                  if (statusData.isEmpty) {
                                    return Column(
                                      children: [
                                        Text('No order status data available'),
                                        SizedBox(height: 8),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              'Total Orders:',
                                              style: TextStyle(
                                              fontSize: 15,
                                              color: Color(0xFF8E8E93),
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          Text(
                                            '0',
                                            style: TextStyle(
                                              fontSize: 18,
                                              color: Colors.black,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                      SizedBox(height: 4),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            'Total Amount:',
                                            style: TextStyle(
                                              fontSize: 15,
                                              color: Color(0xFF8E8E93),
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                          Obx(() => Text(
                                            'Rs ${_formatNumber(controller.totalAmount.value)}',
                                            style: TextStyle(
                                              fontSize: 16,
                                              color: Colors.black,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          )),
                                        ],
                                      ),
                                    ],
                                  );
                                }
                                
                                return Column(
                                  children: [
                                    ...statusData.map((item) {
                                      final progress = controller.totalOrders.value > 0 
                                          ? item.quantity / controller.totalOrders.value 
                                          : 0.0;
                                      
                                      return Padding(
                                        padding: const EdgeInsets.only(bottom: 16),
                                        child: _OrderStatusSummaryRow(
                                          label: item.name,
                                          progress: progress,
                                          amount: 'Rs. ${_formatNumber(item.amount)}',
                                          count: '${item.quantity}',
                                        ),
                                      );
                                    }),
                                    SizedBox(height: 8),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Total Orders:',
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: Colors.black,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Obx(() => Text(
                                          '${controller.totalOrders.value}',
                                          style: TextStyle(
                                            fontSize: 18,
                                            color: Colors.black,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        )),
                                      ],
                                    ),
                                    SizedBox(height: 4),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Total Amount:',
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: Colors.black,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Obx(() => Text(
                                          'Rs ${_formatNumber(controller.totalAmount.value)}',
                                          style: TextStyle(
                                            fontSize: 16,
                                            color: Colors.black,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        )),
                                      ],
                                    ),
                                  ],
                                );
                              }),
                            ],
                          ),
                        ),
                         ),
                        SizedBox(height: 24),
                        Padding(
                          padding: const EdgeInsets.only(left: 20.0), // Move text to the right
                          child: Text(
                            'Failed Attempt',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                        ),
                        SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Container(
                            width: MediaQuery.of(context).size.width, 
                            padding: EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Obx(() {
                                  final failedData = controller.failedStatusSummary;
                                  
                                  
                                  if (failedData.isEmpty) {
                                    return Column(
                                      children: [
                                        Text('No failed attempt data available'),
                                        SizedBox(height: 8),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              'Total Failed Attempt:',
                                              style: TextStyle(
                                              fontSize: 15,
                                              color: Colors.black,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          Obx(() => Text(
                                            '${controller.totalFailedOrders.value}',
                                            style: TextStyle(
                                              fontSize: 18,
                                              color: Colors.black,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          )),
                                        ],
                                      ),
                                      SizedBox(height: 4),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            'Total Amount:',
                                            style: TextStyle(
                                              fontSize: 15,
                                              color: Colors.black,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          Obx(() => Text(
                                            'Rs ${_formatNumber(controller.totalFailedAmount.value)}',
                                            style: TextStyle(
                                              fontSize: 16,
                                              color: Colors.black,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          )),
                                        ],
                                      ),
                                    ],
                                  );
                                }
                                
                                return Column(
                                  children: [
                                    ...failedData.map((item) {
                                      final progress = controller.totalFailedOrders.value > 0 
                                          ? item.quantity / controller.totalFailedOrders.value 
                                          : 0.0;
                                      
                                      return Padding(
                                        padding: const EdgeInsets.only(bottom: 16),
                                        child: _FailedAttemptRow(
                                          label: item.name,
                                          progress: progress,
                                          amount: 'Rs. ${_formatNumber(item.amount)}',
                                          count: '${item.quantity}',
                                        ),
                                      );
                                    }),
                                    SizedBox(height: 8),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Total Failed Attempt:',
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: Colors.black,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Obx(() => Text(
                                          '${controller.totalFailedOrders.value}',
                                          style: TextStyle(
                                            fontSize: 18,
                                            color: Colors.black,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        )),
                                      ],
                                    ),
                                    SizedBox(height: 4),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Total Amount:',
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: Colors.black,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Obx(() => Text(
                                          'Rs ${_formatNumber(controller.totalFailedAmount.value)}',
                                          style: TextStyle(
                                            fontSize: 16,
                                            color: Colors.black,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        )),
                                      ],
                                    ),
                                  ],
                                );
                              }),
                            ],
                          ),
                        ),
                        ),
                        SizedBox(height: 24),

                        // Top Customers card
                        Padding(
                          padding: const EdgeInsets.only(left: 20.0), // Move text to the right
                          child: Text(
                            'Top Customers',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                        ),
                        SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Container(
                            width: MediaQuery.of(context).size.width,
                            padding: EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.white, width: 2),
                              boxShadow: [],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: const [
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        'Name',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF111111),
                                        ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      'City',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF111111),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      'Order Value',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF111111),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 1,
                                    child: Text(
                                      'QTY',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF111111),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              const Divider(height: 1, color: Color(0xFFE5E5EA)),
                              const SizedBox(height: 8),
                              Obx(() {
                                final customers = controller.topCustomers;
                                if (customers.isEmpty) {
                                  return const Text(
                                    'No data available',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w400,
                                      color: Color(0xFF8E8E93),
                                    ),
                                  );
                                }
                                return Column(
                                  children: List.generate(customers.length, (index) {
                                    final c = customers[index];
                                    final orderValue = _formatNumber(c.orderAmount);
                                    final qty = c.totalOrder.toString();
                                    return Padding(
                                      padding: EdgeInsets.only(bottom: index == customers.length - 1 ? 0 : 8),
                                      child: _buildCustomerRow(
                                        c.consigneeName,
                                        c.cityName,
                                        orderValue,
                                        qty,
                                      ),
                                    );
                                  }),
                                );
                              }),
                            ],
                          ),
                        ),
                        ),

                        const SizedBox(height: 24),

                        // Best Selling Products card
                        Padding(
                          padding: const EdgeInsets.only(left: 20.0), // Move text to the right
                          child: Text(
                            'Best Selling Products',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                        ),
                        SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Container(
                            width: MediaQuery.of(context).size.width,
                            padding: EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.white, width: 2),
                              boxShadow: [],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: const [
                                    Expanded(
                                      flex: 3,
                                      child: Text(
                                        'Product Name',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF111111),
                                        ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      'SKU ID',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF111111),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      'Sales',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF111111),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 1,
                                    child: Text(
                                      'QTY',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF111111),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              const Divider(height: 1, color: Color(0xFFE5E5EA)),
                              const SizedBox(height: 8),
                              Obx(() {
                                final items = controller.bestSellingProducts;
                                if (items.isEmpty) {
                                  return const Text(
                                    'No best selling products data available',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF8E8E93),
                                    ),
                                  );
                                }

                                return Column(
                                  children: [
                                    for (int i = 0; i < items.length; i++) ...[
                                      _buildProductRow(
                                        items[i].name,
                                        items[i].skuCode,
                                        _formatNumber(items[i].amount),
                                        items[i].quantity.toString(),
                                      ),
                                      if (i != items.length - 1)
                                        const SizedBox(height: 8),
                                    ],
                                  ],
                                );
                              }),
                            ],
                          ),
                        ),
                        ),
                        const SizedBox(height: 24),

                        // 3PL Status card
                        Padding(
                          padding: const EdgeInsets.only(left: 20.0), // Move text to the right
                          child: Text(
                            '3PL Status',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                        ),
                        SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Obx(() {
                            final items = controller.thirdPartyStatuses;
                            if (items.isEmpty) {
                              return const _ThirdPartyPlaceholderCard();
                            }

                            final visibleItems = items.length > 3
                                ? items.sublist(0, 3)
                                : items;

                            return SizedBox(
                              height: 450,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: visibleItems.length,
                                separatorBuilder: (_, __) => const SizedBox(width: 16),
                                itemBuilder: (context, index) {
                                  return _ThirdPartyStatusCard(status: visibleItems[index]);
                                },
                              ),
                            );
                          }),
                        ),
                        
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
      bottomNavigationBar: AppBottomBar(
        selectedIndex: 0,
        onHomeTap: () {
          
        },
        onOrderListTap: () => Get.to(() => const OrderListScreen(from: 'dashboard')),
        onReportsTap: () {
          Get.to(() => const ReportsScreen(from: 'dashboard'));
        },
        onMenuTap: () {
          Get.to(() => const MenuScreen());
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: const LayoutFAB(),
    )),
    );
  }
}

class MetricCard extends StatelessWidget {
  final String title;
  final String value;

  const MetricCard({
    Key? key,
    required this.title,
    required this.value,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF666666),
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
        ],
      ),
    );
  }
}

class _ThirdPartyStatusCard extends StatelessWidget {
  final ThirdPartyStatus status;

  const _ThirdPartyStatusCard({Key? key, required this.status}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final delivered = _getShipmentsFor('Delivered');
    final returned = _getShipmentsFor('Return To Shipper');
    final inTransit = _getShipmentsFor('In Transit');

    // Build legend data and sort by value descending so that
    // Delivered / Return to Shipper / In Transit are shown
    // in the same order as their relative pie chart values.
    final List<Map<String, dynamic>> statusLegend = [
      {
        'label': 'Delivered',
        'color': const Color(0xFF007AFF),
        'value': delivered,
      },
      {
        'label': 'Returned to Shipper',
        'color': const Color(0xFFFF5A5F),
        'value': returned,
      },
      {
        'label': 'In Transit',
        'color': const Color(0xFFFFC107),
        'value': inTransit,
      },
    ];

    statusLegend.sort((a, b) => (b['value'] as int).compareTo(a['value'] as int));

    final sections = <PieChartSectionData>[];
    if (delivered > 0) {
      sections.add(PieChartSectionData(
        color: const Color(0xFF007AFF),
        value: delivered.toDouble(),
        showTitle: false,
        radius: 24,
      ));
    }
    if (returned > 0) {
      sections.add(PieChartSectionData(
        color: const Color(0xFFFF5A5F),
        value: returned.toDouble(),
        showTitle: false,
        radius: 24,
      ));
    }
    if (inTransit > 0 || sections.isEmpty) {
      // Always show at least one section so the chart is visible
      sections.add(PieChartSectionData(
        color: const Color(0xFFFFC107),
        value: math.max(inTransit.toDouble(), 1),
        showTitle: false,
        radius: 24,
      ));
    }

    final cardWidth = MediaQuery.of(context).size.width - 32;

    return Container(
      width: cardWidth,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 220,
            height: 220,
            child: PieChart(
              PieChartData(
                sectionsSpace: 0,
                centerSpaceRadius: 55,
                borderData: FlBorderData(show: false),
                startDegreeOffset: -90,
                sections: sections,
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (status.png.isNotEmpty || status.logo.isNotEmpty)
            SizedBox(
              height: 28,
              child: Image.network(
                status.png.isNotEmpty ? status.png : status.logo,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Text(
                  status.courierName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
              ),
            )
          else
            Text(
              status.courierName,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black,
              ),
            ),
          if (status.accountTitle.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              status.accountTitle,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: Color(0xFF666666),
              ),
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int i = 0; i < statusLegend.length; i++) ...[
                _LegendDot(color: statusLegend[i]['color'] as Color),
                const SizedBox(width: 4),
                Text(
                  statusLegend[i]['label'] as String,
                  style: const TextStyle(fontSize: 10, color: Color(0xFF111111)),
                ),
                if (i != statusLegend.length - 1) const SizedBox(width: 12),
              ],
            ],
          ),
          const SizedBox(height: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                'Total Shipments ${status.totalShipments}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF111111),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                'Total Amount ${status.totalAmount}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF111111),
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ],
      ),
    );
  }

  int _getShipmentsFor(String targetStatus) {
    final lowerTarget = targetStatus.toLowerCase();
    for (final d in status.detail) {
      if (d.statusName.toLowerCase() == lowerTarget) {
        return d.shipments;
      }
    }
    return 0;
  }
}

class _ThirdPartyPlaceholderCard extends StatelessWidget {
  const _ThirdPartyPlaceholderCard({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final cardWidth = MediaQuery.of(context).size.width - 32;

    return Container(
      width: cardWidth,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 8),
          // Simple light donut placeholder
          SizedBox(
            width: 160,
            height: 160,
            child: Center(
              child: Container(
                width: 140,
                height: 140,
                decoration: const BoxDecoration(
                  color: Color(0xFFF3F4F6),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
          Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: const [
              Text(
                'Total Shipments',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF111827),
                ),
              ),
              SizedBox(height: 4),
              Text(
                '0',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF111827),
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Total Amount',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF111827),
                ),
              ),
              SizedBox(height: 4),
              Text(
                'PKR 0',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF111827),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

Widget _buildCustomerRow(String name, String city, String orderValue, String qty) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        flex: 2,
        child: Text(
          name,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: Color(0xFF111111),
          ),
        ),
      ),
      Expanded(
        flex: 2,
        child: Text(
          city,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: Color(0xFF111111),
          ),
        ),
      ),
      Expanded(
        flex: 2,
        child: Text(
          orderValue,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: Color(0xFF111111),
          ),
        ),
      ),
      Expanded(
        flex: 1,
        child: Text(
          qty,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: Color(0xFF111111),
          ),
        ),
      ),
    ],
  );
}

Widget _buildProductRow(String product, String sku, String sales, String qty) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        flex: 3,
        child: Text(
          product,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: Color(0xFF111111),
          ),
        ),
      ),
      Expanded(
        flex: 2,
        child: Text(
          sku,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: Color(0xFF111111),
          ),
        ),
      ),
      Expanded(
        flex: 2,
        child: Text(
          sales,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: Color(0xFF111111),
          ),
        ),
      ),
      Expanded(
        flex: 1,
        child: Text(
          qty,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: Color(0xFF111111),
          ),
        ),
      ),
    ],
  );
}

class PaymentCard extends StatelessWidget {
  final String title;
  final String amount;
  final String shipment;
  final String? logoUrl;
  final String? pngUrl;
  final String? courierName;

  const PaymentCard({
    Key? key,
    required this.title,
    required this.amount,
    required this.shipment,
    this.logoUrl,
    this.pngUrl,
    this.courierName,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: MediaQuery.of(context).size.width, 
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
            children: [
                  Expanded(
                    flex: 2,
                    child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF666666),
                      fontWeight: FontWeight.w500,
                    ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                  ),
                  SizedBox(height: 4),
                  Text(
                    amount,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
        ),
                ],
              ),
                  ),
                  if (pngUrl != null && pngUrl!.isNotEmpty) ...[
                    SizedBox(width: 8),
                    Flexible(
                      child: CourierLogoWidget(
                        logoUrl: logoUrl,
                        pngUrl: pngUrl,
                        courierId: null, 
                        accountTitle: null, 
                        width: 96,
                        height: 60,
                      ),
                    ),
                  ],
            ],
          ),
          SizedBox(height: 12),
          Container(
            height: 1,
            color: Color(0xFFE0E0E0),
            margin: EdgeInsets.symmetric(vertical: 8),
          ),
          Row(
            children: [
              Text(
                'Shipment: ',
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF666666),
                ),
              ),
              Expanded(
                child: Text(
                shipment,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Color(0xFF007AFF)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final path = Path();
    
    
    final points = [
      Offset(0, size.height * 0.7),
      Offset(size.width * 0.2, size.height * 0.5),
      Offset(size.width * 0.4, size.height * 0.3),
      Offset(size.width * 0.6, size.height * 0.6),
      Offset(size.width * 0.8, size.height * 0.2),
      Offset(size.width, size.height * 0.4),
    ];

    path.moveTo(points[0].dx, points[0].dy);
    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }

    canvas.drawPath(path, paint);
    
    
    final dotPaint = Paint()
      ..color = Color(0xFF007AFF)
      ..style = PaintingStyle.fill;
    
    for (final point in points) {
      canvas.drawCircle(point, 3, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
} 



const TextStyle _legendTextStyle = TextStyle(
  fontSize: 14,
  color: Colors.black,
  fontWeight: FontWeight.w400,
);
const TextStyle _legendValueStyle = TextStyle(
  fontSize: 14,
  color: Colors.black,
  fontWeight: FontWeight.w700,
);

class _LegendDot extends StatelessWidget {
  final Color color;
  const _LegendDot({required this.color});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }
} 

class _StatusRow extends StatelessWidget {
  final Color color;
  final String label;
  final String value;
  const _StatusRow({
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _LegendDot(color: color),
        SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.black,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            color: Colors.black,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
} 

class _OrderStatusSummaryRow extends StatelessWidget {
  final String label;
  final double progress;
  final String amount;
  final String count;

  const _OrderStatusSummaryRow({
    required this.label,
    required this.progress,
    required this.amount,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    
    final isZeroValues = (amount.contains('Rs. 0') || amount.contains('0')) && count == '0';
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.black,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            
            if (!isZeroValues) ...[
              Text(
                amount,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.black,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(width: 8),
              Text('|', style: TextStyle(fontSize: 14, color: Colors.grey)),
              SizedBox(width: 8),
              Text(
                count,
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF8E8E93),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
        SizedBox(height: 4),
        
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: const Color(0xFFE0E0E0),
            valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF007AFF)),
          ),
        ),
      ],
    );
  }
} 

class _FailedAttemptRow extends StatelessWidget {
  final String label;
  final double progress;
  final String amount;
  final String count;

  const _FailedAttemptRow({
    required this.label,
    required this.progress,
    required this.amount,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    
    final isZeroValues = (amount.contains('Rs. 0') || amount.contains('0')) && count == '0';
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.black,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            
            if (!isZeroValues) ...[
              Text(
                amount,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.black,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(width: 8),
              Text('|', style: TextStyle(fontSize: 14, color: Colors.grey)),
              SizedBox(width: 8),
              Text(
                count,
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF8E8E93),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
        SizedBox(height: 4),
        
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: const Color(0xFFE0E0E0),
            valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFFF5A5F)),
          ),
        ),
      ],
    );
  }
} 

class _AnimatedDots extends StatefulWidget {
  @override
  State<_AnimatedDots> createState() => _AnimatedDotsState();
}

class _AnimatedDotsState extends State<_AnimatedDots>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late List<Animation<double>> _animations;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    
    _animations = List.generate(3, (index) {
      return Tween<double>(
        begin: 0.0,
        end: 1.0,
      ).animate(CurvedAnimation(
        parent: _controller,
        curve: Interval(
          index * 0.2,
          (index + 1) * 0.2,
          curve: Curves.easeInOut,
        ),
      ));
    });
    
    _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (index) {
        return AnimatedBuilder(
          animation: _animations[index],
          builder: (context, child) {
            return Transform.scale(
              scale: 0.5 + (0.5 * _animations[index].value),
              child: Container(
                width: 6,
                height: 6,
                margin: EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: Color(0xFF007AFF),
                  shape: BoxShape.circle,
                ),
              ),
            );
          },
        );
      }),
    );
  }
} 

class SineWavePainter extends CustomPainter {
  final Color color;
  final double amplitude;
  final double frequency;

  SineWavePainter({
    required this.color,
    required this.amplitude,
    required this.frequency,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final path = Path();
    final centerY = size.height / 2;
    
    
    path.moveTo(0, centerY);
    
    for (double x = 0; x <= size.width; x++) {
      final y = centerY + amplitude * math.sin(frequency * x * math.pi / 50);
      path.lineTo(x, y);
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
} 
