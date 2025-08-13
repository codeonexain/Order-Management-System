import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../widgets/courier_logo_widget.dart';
import '../utils/custom_snackbar.dart';
import '../utils/Layout/app_bottom_bar.dart';
import 'dashboard_screen.dart' as dash;
import 'menu.dart' as menu;
import 'report.dart' as report;
import 'order_list_screen.dart';
import 'create_order.dart';
import 'package:dio/dio.dart';
import '../config/api_config.dart';
import '../services/auth_service.dart';
import 'load_sheet_screen.dart';

class LoadsheetDetailsScreen extends StatefulWidget {
  final List<Map<String, dynamic>> loadsheetDataList;
  final VoidCallback? onRefresh;
  
  const LoadsheetDetailsScreen({
    Key? key,
    required this.loadsheetDataList,
    this.onRefresh,
  }) : super(key: key);

  @override
  State<LoadsheetDetailsScreen> createState() => _LoadsheetDetailsScreenState();
}

class _LoadsheetDetailsScreenState extends State<LoadsheetDetailsScreen> {
  bool isLoading = false;
  bool selectAll = false;
  final Set<String> selectedLoadsheets = {};

  Future<void> _deleteLoadsheet(Map<String, dynamic> details) async {
    try {
      setState(() {
        isLoading = true;
      });

      final orderId = int.tryParse(details['order_id']?.toString() ?? '');
      final consignmentNo = details['consignment_no']?.toString() ?? '';
      
      if (consignmentNo.isEmpty) {
        customSnackBar('Error', 'Consignment number not available for deletion');
        return;
      }

      if (orderId == null) {
        customSnackBar('Error', 'Invalid order ID for deletion');
        return;
      }

      print('Calling delete API with orderId: $orderId, consignmentNo: $consignmentNo');

      
      final authService = Get.find<AuthService>();
      final acno = authService.getCurrentAcno();
      
      
      final requestBody = {
        'order_ids': [orderId.toString()],
        'consignment_nos': [consignmentNo],
        'acno': acno ?? '',
      };
      
   
      
      final response = await Dio().post(
        ApiConfig.getEndpointUrl(ApiConfig.loadSheetDeleteEndpoint),
        data: requestBody,
        options: Options(headers: {'Content-Type': 'application/json'}),
      );

      

      if (response.statusCode == 200 && response.data['status'] == 1) {
        customSnackBar('Success', response.data['message'] ?? 'Loadsheet deleted successfully!');
        
        setState(() {
          widget.loadsheetDataList.remove(details);
        });
        
        // Call refresh callback if provided
        if (widget.onRefresh != null) {
          widget.onRefresh!();
        }
        
        Navigator.of(context).pop();
      } else {
        customSnackBar('Error', 'Failed to delete loadsheet');
      }
    } catch (e) {
      print('Exception in delete loadsheet: $e');
      customSnackBar('Error', 'Failed to delete loadsheet');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _deleteSelectedLoadsheets() async {
    if (selectedLoadsheets.isEmpty) return;
    
    try {
      setState(() {
        isLoading = true;
      });

      final selectedLoadsheetList = widget.loadsheetDataList
          .where((details) => selectedLoadsheets.contains(details['order_id']?.toString()))
          .toList();

      if (selectedLoadsheetList.isEmpty) {
        customSnackBar('Error', 'No loadsheets selected for deletion');
        return;
      }

      final orderIds = selectedLoadsheetList
          .map((details) => int.tryParse(details['order_id']?.toString() ?? ''))
          .whereType<int>()
          .toList();

      final consignmentNos = selectedLoadsheetList
          .map((details) => details['consignment_no']?.toString() ?? '')
          .where((cn) => cn.isNotEmpty)
          .toList();

      if (orderIds.isEmpty || consignmentNos.isEmpty) {
        customSnackBar('Error', 'Invalid data for deletion');
        return;
      }

      final authService = Get.find<AuthService>();
      final acno = authService.getCurrentAcno();

      final requestBody = {
        'order_ids': orderIds.map((id) => id.toString()).toList(),
        'consignment_nos': consignmentNos,
        'acno': acno ?? '',
      };

     

      final response = await Dio().post(
        ApiConfig.getEndpointUrl(ApiConfig.loadSheetDeleteEndpoint),
        data: requestBody,
        options: Options(headers: {'Content-Type': 'application/json'}),
      );


      if (response.statusCode == 200 && response.data['status'] == 1) {
        customSnackBar('Success', 'Selected loadsheets deleted successfully!');
        
        setState(() {
          widget.loadsheetDataList.removeWhere(
            (details) => selectedLoadsheets.contains(details['order_id']?.toString())
          );
          selectedLoadsheets.clear();
          selectAll = false;
        });
        
        // Call refresh callback if provided
        if (widget.onRefresh != null) {
          widget.onRefresh!();
        }
        
        Navigator.of(context).pop(true); // Return true to indicate successful deletion
      } else {
        customSnackBar('Error', 'Failed to delete selected loadsheets');
      }
    } catch (e) {
      print('Exception in bulk delete loadsheet: $e');
      customSnackBar('Error', 'Failed to delete selected loadsheets');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  void _showDeleteLoadsheetDialog(BuildContext context, VoidCallback onConfirm) {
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
                  child: SvgPicture.asset(
                    'assets/Delete.svg',
                    width: 56,
                    height: 56,
                    color: const Color(0xFF007AFF),
                  ),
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
                  'You want to delete this loadsheet',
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

    @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Get.to(() => const CreateOrderScreen());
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
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      appBar: AppBar(
        backgroundColor: Colors.white,
        shadowColor: Colors.white,
        foregroundColor: Colors.black,
        surfaceTintColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.black, size: 22),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Text(
            'Loadsheet Details',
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
       ),
               body: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: 80, // Add bottom padding to prevent FAB overlap
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  
                  if (widget.loadsheetDataList.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(
                        'Total Items: ${widget.loadsheetDataList.length}',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600,
                          fontSize: 18,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    
                    // Select All and Bulk Delete Section
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Checkbox(
                            value: selectAll,
                            onChanged: (val) {
                              setState(() {
                                selectAll = val ?? false;
                                if (val == true) {
                                  selectedLoadsheets.clear();
                                  for (int i = 0; i < widget.loadsheetDataList.length; i++) {
                                    selectedLoadsheets.add(widget.loadsheetDataList[i]['order_id']?.toString() ?? '');
                                  }
                                } else {
                                  selectedLoadsheets.clear();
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
                          if (selectedLoadsheets.isNotEmpty) ...[
                            GestureDetector(
                              onTap: () {
                                _showDeleteLoadsheetDialog(context, _deleteSelectedLoadsheets);
                              },
                              child: Container(
                                constraints: const BoxConstraints(minWidth: 60, maxWidth: 90),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.red.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  'Delete',
                                  style: GoogleFonts.inter(
                                    color: Colors.red,
                                    fontWeight: FontWeight.w500,
                                    fontSize: 15
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                  
                  ...widget.loadsheetDataList.asMap().entries.map((entry) {
                    final index = entry.key;
                    final details = entry.value;
                    return _buildLoadsheetCard(details, index + 1);
                  }).toList(),
                ],
              ),
            ),
            if (isLoading)
              Container(
                color: Colors.black.withOpacity(0.3),
                child: const Center(
                  child: CircularProgressIndicator(color: Color(0xFF007AFF)),
                ),
              ),
          ],
        ),
      bottomNavigationBar: AppBottomBar(
        selectedIndex: 1,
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
          Get.offAll(() => OrderListScreen());
        },
      ),
    );
    }

  Widget _buildLoadsheetCard(Map<String, dynamic> details, int serialNumber) {
    return Container(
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
              Transform.translate(
                offset: const Offset(-8, 0),
                child: Checkbox(
                  value: selectedLoadsheets.contains(details['order_id']?.toString()),
                  onChanged: (val) {
                    setState(() {
                      if (val == true) {
                        selectedLoadsheets.add(details['order_id']?.toString() ?? '');
                      } else {
                        selectedLoadsheets.remove(details['order_id']?.toString() ?? '');
                      }
                      
                      // Update select all checkbox
                      selectAll = selectedLoadsheets.length == widget.loadsheetDataList.length;
                    });
                  },
                  activeColor: const Color(0xFF007AFF),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                ),
              ),
              const SizedBox(width: 0),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'S.No: $serialNumber',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w400, fontSize: 15),
                  ),
                ),
              ),
              Column(
                children: [
                  SizedBox(height: 6),
                  Container(
                    constraints: const BoxConstraints(minWidth: 80, maxWidth: 120),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: () {
                        final orderStatus = details['order_status']?.toString().toLowerCase();
                        if (orderStatus == 'pickup ready') return Color(0xFF43A047).withOpacity(0.1);
                        if (orderStatus == 'delivered') return Color(0xFF007AFF).withOpacity(0.1);
                        if (orderStatus == 'in transit') return Color(0xFFFF9800).withOpacity(0.1);
                        if (orderStatus == 'pending') return Color(0xFF9E9E9E).withOpacity(0.1);
                        return Colors.grey.withOpacity(0.1);
                      }(),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      details['order_status']?.toString() ?? 'Unknown',
                      style: GoogleFonts.inter(
                        color: () {
                          final orderStatus = details['order_status']?.toString().toLowerCase();
                          if (orderStatus == 'pickup ready') return Color(0xFF43A047);
                          if (orderStatus == 'delivered') return Color(0xFF007AFF);
                          if (orderStatus == 'in transit') return Color(0xFFFF9800);
                          if (orderStatus == 'pending') return Color(0xFF9E9E9E);
                          return Colors.grey;
                        }(),
                        fontWeight: FontWeight.w500, 
                        fontSize: 12
                      ),
                      overflow: TextOverflow.ellipsis,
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
                      child: Text('Order ID', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                    ),
                    const SizedBox(width: 36),
                    Expanded(
                      child: Text((details['order_id'] ?? '').toString().isEmpty ? '-' : (details['order_id'] ?? '').toString(), style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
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
                      child: Text('CN', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                    ),
                    const SizedBox(width: 36),
                    Expanded(
                      child: Text((details['consignment_no'] ?? '').isEmpty ? '-' : (details['consignment_no'] ?? ''), style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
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
                      child: Text('Account No', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                    ),
                    const SizedBox(width: 36),
                    Expanded(
                      child: Text((details['acno'] ?? '').isEmpty ? '-' : (details['acno'] ?? ''), style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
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
                   
                    const SizedBox(width: 36),
                                                       GestureDetector(
                                     onTap: () {
                                       
                                       _showDeleteLoadsheetDialog(context, () => _deleteLoadsheet(details));
                                     },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          
                         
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
    );
  }
}  