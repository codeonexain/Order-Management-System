import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:dio/dio.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';
import '../utils/custom_snackbar.dart';
import '../network/order_service.dart';
import '../utils/Layout/app_bottom_bar.dart';
import 'create_order.dart';
import '../widgets/courier_logo_widget.dart';
import 'order_list_screen.dart';
import 'report.dart' as report;
import '../config/api_config.dart';

class CreateLoadsheetScreen extends StatefulWidget {
  const CreateLoadsheetScreen({Key? key}) : super(key: key);

  @override
  State<CreateLoadsheetScreen> createState() => _CreateLoadsheetScreenState();
}

class _CreateLoadsheetScreenState extends State<CreateLoadsheetScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _cnController = TextEditingController();
  bool _isLoading = false;
  bool selectAll = false;
  final Set<String> selectedOrders = {};
  final List<Map<String, dynamic>> foundOrders = [];
  final AuthService _authService = Get.find<AuthService>();

  Future<void> _searchOrderByCN() async {
    final acno = _authService.getCurrentAcno();
    final cnText = _cnController.text.trim();
    if (acno == null || acno.isEmpty) {
      customSnackBar('Error', 'Account number not found. Please log in again.');
      return;
    }
    if (cnText.isEmpty) {
      customSnackBar('Error', 'Please enter a consignment/order ID.');
      return;
    }
    setState(() { _isLoading = true; });
    try {
      final now = DateTime.now();
      final startDate = DateTime(now.year, now.month, 1);
      final endDate = now;
      final orderResp = await OrderService.fetchOrders(
        startLimit: 1,
        endLimit: 100,
        acno: acno,
        startDate: startDate.toIso8601String().split('T')[0],
        endDate: endDate.toIso8601String().split('T')[0],
        extraParams: {"consigment_no": cnText},
      );
      final List<dynamic> orders = orderResp is List ? orderResp : [];
      final foundOrder = orders.firstWhere(
        (o) => (o['consigment_no']?.toString().trim().toLowerCase() ?? '') == cnText.trim().toLowerCase(),
        orElse: () => null,
      );
      if (foundOrder == null) {
        customSnackBar('Error', 'Invalid CN No');
        setState(() { _isLoading = false; });
        return;
      }
      
      if (foundOrders.any((o) => o['id'].toString() == foundOrder['id'].toString())) {
        customSnackBar('Info', 'Order already added.');
        setState(() { _isLoading = false; });
        return;
      }
      setState(() {
        foundOrders.add(foundOrder);
        _isLoading = false;
      });
    } catch (e) {
      // Handle DioError specifically to extract API error messages
      if (e is DioException) {
        String errorMessage = 'Network error occurred';
        
        if (e.response != null) {
          // API returned an error response
          final responseData = e.response?.data;
          if (responseData is Map) {
            errorMessage = responseData['message'] ?? 
                          responseData['error'] ?? 
                          responseData['detail'] ?? 
                          'Failed to search order';
          } else if (responseData is String) {
            errorMessage = responseData;
          } else {
            errorMessage = 'HTTP ${e.response?.statusCode}: ${e.response?.statusMessage ?? 'Request failed'}';
          }
        } else if (e.type == DioExceptionType.connectionTimeout) {
          errorMessage = 'Connection timeout. Please check your internet connection.';
        } else if (e.type == DioExceptionType.receiveTimeout) {
          errorMessage = 'Request timeout. Please try again.';
        } else if (e.type == DioExceptionType.connectionError) {
          errorMessage = 'Connection error. Please check your internet connection.';
        } else {
          errorMessage = 'Network error: ${e.message}';
        }
        
        customSnackBar('Error', errorMessage);
        
        if (e.response != null) {
          
        }
      } else {
        // Handle other types of errors
        customSnackBar('Error', 'Failed to search order: ${e.toString()}');
        
      }
      setState(() { _isLoading = false; });
    }
  }

  Future<void> _createLoadsheet() async {
    if (selectedOrders.isEmpty) return;
    final acno = _authService.getCurrentAcno()?.toString() ?? '';
    final selectedOrdersList = foundOrders.where((o) => selectedOrders.contains(o['id'].toString())).toList();
    if (acno.isEmpty || selectedOrdersList.isEmpty) {
      customSnackBar('Error', 'Order or account info missing.');
      return;
    }
    setState(() { _isLoading = true; });
    try {
      final orderIds = selectedOrdersList.map((o) => int.tryParse(o['id'].toString())).whereType<int>().toList();
      final status = selectedOrdersList.first['status']?.toString() ?? "active";
      final customerCourierId = int.tryParse(selectedOrdersList.first['customer_courier_id']?.toString() ?? '') ?? 0;
      final courierId = int.tryParse(selectedOrdersList.first['courier_id']?.toString() ?? '') ?? 0;
      
      
      final consignmentNos = selectedOrdersList
          .map((o) => o['consigment_no']?.toString() ?? '')
          .where((cn) => cn.isNotEmpty)
          .toList();
      
      
     
      
      final requestBody = {
        "acno": acno,
        "odids": orderIds,
        "status": status,
        "customer_courier_id": customerCourierId,
        "courier_id": courierId,
        "consignment_nos": consignmentNos,
      };
      
      
      
      final token = await _authService.getApiKey();
      final headers = {
        'Content-Type': 'application/json',
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      };
      
      final response = await Dio().post(
        ApiConfig.getEndpointUrl(ApiConfig.loadSheetCreateEndpoint),
        data: requestBody,
        options: Options(headers: headers),
      );
      
    
      
      if (response.statusCode == 200) {
        final responseData = response.data;
        if (responseData['status'] == 1) {
          customSnackBar('Success', responseData['message'] ?? 'Loadsheet created successfully!');
          Navigator.of(context).pop(true); 
        } else {
          // Show actual API error message
          final errorMessage = responseData['message'] ?? responseData['error'] ?? 'Failed to create loadsheet';
          customSnackBar('Error', errorMessage);
         
        }
      } else {
        // Show HTTP error status and message
        final errorMessage = 'HTTP ${response.statusCode}: ${response.statusMessage ?? 'Request failed'}';
        customSnackBar('Error', errorMessage);
        
      }
    } catch (e) {
      // Handle DioError specifically to extract API error messages
      if (e is DioException) {
        String errorMessage = 'Network error occurred';
        
        if (e.response != null) {
          // API returned an error response
          final responseData = e.response?.data;
          if (responseData is Map) {
            errorMessage = responseData['message'] ?? 
                          responseData['error'] ?? 
                          responseData['detail'] ?? 
                          'API request failed';
          } else if (responseData is String) {
            errorMessage = responseData;
          } else {
            errorMessage = 'HTTP ${e.response?.statusCode}: ${e.response?.statusMessage ?? 'Request failed'}';
          }
        } else if (e.type == DioExceptionType.connectionTimeout) {
          errorMessage = 'Connection timeout. Please check your internet connection.';
        } else if (e.type == DioExceptionType.receiveTimeout) {
          errorMessage = 'Request timeout. Please try again.';
        } else if (e.type == DioExceptionType.connectionError) {
          errorMessage = 'Connection error. Please check your internet connection.';
        } else {
          errorMessage = 'Network error: ${e.message}';
        }
        
        customSnackBar('Error', errorMessage);
       
        if (e.response != null) {
          
        }
      } else {
        // Handle other types of errors
        customSnackBar('Error', 'Failed to create loadsheet: ${e.toString()}');
        
      }
    } finally {
      setState(() { _isLoading = false; });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _cnController.dispose();
    super.dispose();
  }

  Widget _ordersList() {
    if (foundOrders.isEmpty) return const SizedBox.shrink();
    return Column(
      children: foundOrders.map((order) {
        final idStr = order['id'].toString();
        final checked = selectedOrders.contains(idStr);
        return Container(
          margin: const EdgeInsets.only(top: 4, bottom: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFF5F5F7),
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Transform.translate(
                    offset: Offset(-8, 0), 
                    child: Checkbox(
                      value: checked,
                      onChanged: (val) {
                        setState(() {
                          if (val == true) {
                            selectedOrders.add(idStr);
                          } else {
                            selectedOrders.remove(idStr);
                          }
                          
                          selectAll = selectedOrders.length == foundOrders.length;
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
                        'S.No: ${(foundOrders.indexOf(order) + 1).toString().padLeft(2, '0')}',
                        style: GoogleFonts.inter(fontWeight: FontWeight.w400, fontSize: 15),
                      ),
                    ),
                  ),
                  Column(
                    children: [
                      SizedBox(height: 6),
                      Container(
                        constraints: const BoxConstraints(minWidth: 60, maxWidth: 90),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: () {
                            final status = order['status']?.toString().toLowerCase();
                            if (status == 'cancelled') return Colors.red.withOpacity(0.1);
                            if (status == 'booked') return Color(0xFF8e24aa).withOpacity(0.1); 
                            if (status == 'new') return Color(0xFF1DA1F2).withOpacity(0.1); 
                            if (status == 'pickup ready') return Color(0xFF43A047).withOpacity(0.1); 
                            return Colors.grey.withOpacity(0.1);
                          }(),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          order['status']?.toString().capitalize ?? '',
                          style: GoogleFonts.inter(
                            color: () {
                              final status = order['status']?.toString().toLowerCase();
                              if (status== 'cancelled' || status == 'deleted') return Colors.red;
                              if (status == 'booked') return Color(0xFF8e24aa); 
                              if (status == 'new') return Color(0xFF1DA1F2); 
                              if (status == 'pickup ready') return Color(0xFF43A047); 
                              return Colors.grey;
                            }(),
                            fontWeight: FontWeight.w500, 
                            fontSize: 15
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
                          child: Text(order['id']?.toString() ?? '', style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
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
                          child: Text((order['consigment_no'] ?? '').isEmpty ? '-' : (order['consigment_no'] ?? ''), style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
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
                            
                              return CourierLogoWidget(
                                pngUrl: courierName,
                                courierId: order['courier_id']?.toString(),
                                accountTitle: order['account_title']?.toString(),
                                width: 78,
                                height: 36,
                                fit: BoxFit.contain,
                              );
                            })()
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
                          child: Text('Amount', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                        ),
                        const SizedBox(width: 36),
                        Expanded(
                          child: Text((order['order_amount'] ?? '').isEmpty ? '-' : (order['order_amount'] ?? ''), style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        shadowColor: Colors.white,
        foregroundColor: Colors.black,
        surfaceTintColor: Colors.white,
        title: const Text(
          'Create Loadsheet',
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
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(
                left: 16,
                right: 16,
                bottom: 80, // Add bottom padding to prevent FAB overlap
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
  labelText: 'Search',
  floatingLabelBehavior: FloatingLabelBehavior.auto,

  suffixIcon: const Icon(Icons.search_rounded),

  filled: true,
  fillColor: Colors.white,

  isDense: true,
  contentPadding: const EdgeInsets.symmetric(
    horizontal: 16,
    vertical: 14,
  ),


                                    
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                                    ),

  enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                                    ),

 focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(color: Colors.blue[300]!, width: 1.5),
                                    ),
)

                    ),
                  ),
                  const SizedBox(height: 16),
                  
           


TextField(
  controller: _cnController,
  keyboardType: TextInputType.text,
  decoration: InputDecoration(
    labelText: 'Enter CN',
    floatingLabelBehavior: FloatingLabelBehavior.auto,

    filled: true,
    fillColor: Colors.white,

    isDense: true,
    contentPadding: const EdgeInsets.symmetric(
      horizontal: 16,
      vertical: 14,
    ),

   border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                                    ),

  enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                                    ),

 focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(color: Colors.blue[300]!, width: 1.5),
                                    ),
  ),
)
,
                  const SizedBox(height: 8),
                  Center(
                    child: SizedBox(
                      width: 335, // Increased width
                      height: 44,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _searchOrderByCN,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF007AFF),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF007AFF)),
                              )
                            : const Text('Search', style: TextStyle(fontSize: 16, color: Colors.white)),
                      ),
                    ),
                  ),
                  
                  if (foundOrders.isNotEmpty) ...[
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
                                  selectedOrders.clear();
                                  for (int i = 0; i < foundOrders.length; i++) {
                                    selectedOrders.add(foundOrders[i]['id'].toString());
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
                              onTap: () {
                                _showDeleteConfirmation(context, () {
                                  _deleteSelectedOrders();
                                });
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
                  
                  _ordersList(),
                  
                  if (selectedOrders.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 24, bottom: 24),
                      child: SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _createLoadsheet,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF007AFF),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF007AFF)),
                                )
                              : const Text('Create Loadsheet', style: TextStyle(fontSize: 16, color: Colors.white)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: AppBottomBar(
        selectedIndex: 2,
        onHomeTap: () {
          Get.offAllNamed('/dashboard');
        },
        onOrderListTap: () {
          Get.to(() => OrderListScreen(from: 'create_loadsheet'));
        },
        onReportsTap: () {
          Get.to(() => report.ReportsScreen(from: 'create_loadsheet'));
        },
        onMenuTap: () {
          Get.offAllNamed('/menu');
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: Transform.translate(
        offset: const Offset(10.0, 0),
        child: FloatingActionButton(
          onPressed: () {
            Get.to(() => CreateOrderScreen());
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
    );
  }

  void _showDeleteConfirmation(BuildContext context, VoidCallback onConfirm) {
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
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFE6F0FF),
                    shape: BoxShape.circle,
                  ),
                  padding: const EdgeInsets.all(32),
                  child: SvgPicture.asset(
                    'assets/Delete.svg',
                    width: 48,
                    height: 48,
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
                  'You want to delete selected orders',
                  style: TextStyle(fontWeight: FontWeight.w400, fontSize: 15, color: Color(0xFF8E8E93)),
                ),
                const SizedBox(height: 28),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFF2F2F7),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text('No', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15, color: Colors.black)),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          onConfirm();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF007AFF),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text('Yes', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15, color: Colors.white)),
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

  void _deleteSelectedOrders() {
    setState(() {
      
      foundOrders.removeWhere((order) => selectedOrders.contains(order['id'].toString()));
      
      selectedOrders.clear();
      selectAll = false;
    });
    customSnackBar('Success', 'Selected orders removed successfully!');
  }
} 