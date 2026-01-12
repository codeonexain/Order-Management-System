import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:dio/dio.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../utils/Layout/app_bottom_bar.dart';
import '../config/api_config.dart';
import 'dashboard_screen.dart';
import 'order_list_screen.dart';
import 'report.dart';
import 'menu.dart';
import 'create_order.dart';

class BulkTrackingScreen extends StatefulWidget {
  final String? acno;
  final String? orderIds;
  final String? consignmentNos;
  const BulkTrackingScreen({Key? key, this.acno, this.orderIds, this.consignmentNos}) : super(key: key);

  @override
  State<BulkTrackingScreen> createState() => _BulkTrackingScreenState();
}

class _BulkTrackingScreenState extends State<BulkTrackingScreen> {
  bool isLoading = false;
  String? errorMessage;
  dynamic result;
  Set<int> expanded = {};

  @override
  void initState() {
    super.initState();
    
    if ((widget.acno ?? '').isNotEmpty && (widget.orderIds ?? '').isNotEmpty && (widget.consignmentNos ?? '').isNotEmpty) {
      _autoTrack();
    }
  }

  Future<void> _autoTrack() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
      result = null;
    });
    try {
      final dio = Dio();
      final response = await dio.post(
        ApiConfig.getEndpointUrl(ApiConfig.shipmentBulkTrackingEndpoint),
        data: {
          'acno': widget.acno,
          'order_id': widget.orderIds,
          'consigment_no': widget.consignmentNos,
        },
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      setState(() {
        result = response.data;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        errorMessage = 'No data found';
        isLoading = false;
      });
    }
  }

  @override
 Widget build(BuildContext context) {
  return Scaffold(
    backgroundColor: Colors.white,
    appBar: AppBar(
      title: const Text(
        'Bulk Shipment Tracking',
        style: TextStyle(
          fontFamily: 'SF Pro Display',
          fontWeight: FontWeight.w600,
          fontSize: 20,
          color: Colors.black,
        ),
      ),
      backgroundColor: Colors.white,
      elevation: 0,
      
      foregroundColor: Colors.black, 
      surfaceTintColor: Colors.white,
      bottom: PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Container(
          height: 1,
          color: Colors.grey[300],
        ),
      ),
    ),
    body: Container(
      color: Colors.white,
      child: Padding(
      padding: const EdgeInsets.all(16.0),
      child: isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF007AFF)))
          : errorMessage != null
              ? Center(
                  child: Text(
                    errorMessage!,
                    style: const TextStyle(color: Colors.black),
                  ),
                )
              : result != null
                  ? AnimationLimiter(
                      child: _buildResultList(),
                    )
                  : const Center(
                      child: Text('No tracking results found.'),
                    ),
      ),
    ),
    bottomNavigationBar: AppBottomBar(
      selectedIndex: -1, 
      onHomeTap: () => Get.to(() => DashboardScreen()),
      onOrderListTap: () => Get.to(() => const OrderListScreen(from: 'bulk_tracking')),
      onReportsTap: () => Get.to(() => const ReportsScreen(from: 'bulk_tracking')),
      onMenuTap: () => Get.to(() => const MenuScreen()),
    ),
    floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    floatingActionButton: FloatingActionButton(
      onPressed: () {
        Get.to(() => const CreateOrderScreen(from: 'bulk_tracking'));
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
  );
}



  Widget _buildResultList() {
    List<dynamic> shipments;
    if (result is Map && result['payload'] is List) {
      shipments = result['payload'];
    } else if (result is List) {
      shipments = result;
    } else if (result is Map && result['data'] is List) {
      shipments = result['data'];
    } else if (result is Map && result['shipments'] is List) {
      shipments = result['shipments'];
    } else if (result != null) {
      shipments = [result];
    } else {
      return const Text('No tracking results found.');
    }
    if (shipments.isEmpty) {
      return const Text('No tracking results found.');
    }
    return ListView.separated(
      itemCount: shipments.length,
      separatorBuilder: (context, i) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final shipment = shipments[i];
        final status = shipment['status_name']?.toString() ?? shipment['status']?.toString() ?? '-';
        final consignmentNo = shipment['consigment_no']?.toString() ?? '-';
        final date = shipment['booking_date']?.toString() ?? shipment['created_at']?.toString() ?? '-';
        final consignee = shipment['consignee_name']?.toString() ?? '-';
        final amount = shipment['order_amount']?.toString() ?? '-';
        final origin = shipment['origin']?.toString() ?? '-';
        final destination = shipment['destination']?.toString() ?? '-';
        final detailList = shipment['detail'] as List<dynamic>? ?? [];
        Color statusColor = (() {
          final s = status.toLowerCase().trim();
          if (s == 'cancelled' || s == 'deleted') return Colors.red;
          if (s == 'new') return const Color(0xFF1DA1F2);
          if (s == 'confirmed') return const Color.fromARGB(255, 36, 101, 170);
          if (s == 'booked') return const Color(0xFF8e24aa);
          if (s == 'pickup ready') return const Color(0xFF43A047);
          if (s == 'in transit') return const Color(0xFFea7317);
          if (s == 'delivered') return const Color(0xFF43A047);
          if (s == 'return to shipper') return const Color(0xFFf83245);
          if (s == 'failed attempt') return const Color(0xFFff7400);
          if (s == 'replacement') return const Color(0xFF66cccc);
          // Add more mappings if needed for consistency
          return const Color(0xFF1DA1F2);
        })();
        return AnimationConfiguration.staggeredList(
          position: i,
          duration: const Duration(milliseconds: 400),
          child: SlideAnimation(
            verticalOffset: 50.0,
            child: FadeInAnimation(
              child: Container(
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
                              'CN#: $consignmentNo',
                              style: GoogleFonts.inter(fontWeight: FontWeight.w400, fontSize: 15),
                            ),
                          ),
                        ),
                        Column(
                          children: [
                            SizedBox(height: 6),
                            Container(
                              constraints: const BoxConstraints(minWidth: 90, maxWidth: 130),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: statusColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                status,
                                style: GoogleFonts.inter(
                                  color: statusColor,
                                  fontWeight: FontWeight.w500, 
                                  fontSize: 15
                                ),
                               
                              ),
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
                                  child: Text('Date', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                ),
                                const SizedBox(width: 36),
                                Expanded(
                                  child: Text(date.isEmpty ? '-' : date, style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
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
                                  child: Text('Customer', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                ),
                                const SizedBox(width: 36),
                                Expanded(
                                  child: Text(consignee.isEmpty ? '-' : consignee, style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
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
                                  child: Text(amount.isEmpty ? '-' : amount, style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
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
                                  child: Text('From To', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                ),
                                const SizedBox(width: 36),
                                Expanded(
                                  child: Text('$origin   $destination', style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text('Courier Shipping Label: $consignmentNo', style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 15)),
                      const SizedBox(height: 4),
                      if (detailList.isEmpty)
                        Text('No tracking history available.', style: GoogleFonts.inter(fontWeight: FontWeight.w400, fontSize: 13, color: const Color(0xFF6B7280))),
                      ...detailList.map<Widget>((d) {
                        final status = d['status'] ?? '-';
                        final date = d['dateTime'] ?? '-';
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text(
                            '$date - $status',
                            style: GoogleFonts.inter(fontWeight: FontWeight.w400, fontSize: 13, color: const Color(0xFF6B7280)),
                          ),
                        );
                      }).toList(),
                    ],
                  ),
                ),
              ),
            ),
        );
      },
    );
  }
} 