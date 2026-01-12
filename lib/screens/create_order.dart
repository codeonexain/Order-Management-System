import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dashboard_screen.dart' as dash;
import 'menu.dart' as menu;
import 'report.dart' as report;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter/services.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'add_product_screen.dart';
import '../services/statement_service.dart';
import '../services/auth_service.dart';
import '../services/cities_service.dart';
import 'dart:async';
import '../utils/custom_snackbar.dart';
import '../config/api_config.dart';
import 'package:google_fonts/google_fonts.dart';
import 'order_list_screen.dart';
import 'ageing_report_screen.dart' as ageing_report;
import 'courier_insights_screen.dart' as courier_insights;
import 'courier_performance_screen.dart' as courier_performance;
import 'package:dio/dio.dart';
import '../utils/Layout/app_bottom_bar.dart';

class OrderItem {
  final String name;
  final String sku;
  final String refCode;
  final int qty;
  final double price;
  final String productCode;
  final String variationId;
  final String productId;
  final String locationId;
  final double weight;
  OrderItem({
    required this.name,
    required this.sku,
    required this.refCode,
    required this.qty,
    required this.price,
    required this.productCode,
    required this.variationId,
    required this.productId,
    required this.locationId,
    required this.weight,
  });
}

class CreateOrderScreen extends StatefulWidget {
  final String? from;
  const CreateOrderScreen({Key? key, this.from}) : super(key: key);

  @override
  State<CreateOrderScreen> createState() => _CreateOrderScreenState();
}

class _CreateOrderScreenState extends State<CreateOrderScreen> {
  final List<OrderItem> _orders = [];
  final Set<int> _expandedOrders = {};
  bool _isDialogOpen = false;
  String selectedCountry = 'Pakistan';
  String? selectedCity;
  List<String> cityList = [];
  String selectedPaymentType = 'COD';
  final List<String> paymentTypes = ['COD','CC'];

  final AuthService _authService = Get.find<AuthService>();
  bool _isSaving = false;
  
  List<Map<String, dynamic>> _platforms = [];
  Map<String, dynamic>? _selectedPlatform;


  String _platformSearch = '';
  
  final List<GlobalKey<_OrderFieldState>> _orderFieldKeys = List.generate(9, (_) => GlobalKey<_OrderFieldState>());
  final List<TextEditingController> _controllers = List.generate(9, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(9, (_) => FocusNode());
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  List<Map<String, dynamic>> cityListData = [];
  
  Set<int> _missingRequiredFields = {};

  @override
  void initState() {
    super.initState();
    _fetchCities();
    _fetchPlatforms();
  }

  Future<void> _fetchCities() async {
    try {
      
      final cachedCities = CitiesService.getCachedCities();
      if (cachedCities != null) {
        List<String> cities = [];
        List<Map<String, dynamic>> cityObjs = [];
        cityObjs = List<Map<String, dynamic>>.from(cachedCities);
        
       
        
        
        // Use consistent field names - try both 'name' and 'city_name'
        cities = cachedCities.map<String>((c) => 
          (c['city_name'] ?? c['name'] ?? '').toString()
        ).where((c) => c.isNotEmpty).toList();
        
        setState(() {
          cityList = cities;
          cityListData = cityObjs;
          if (cityList.isNotEmpty) selectedCity = cityList.first;
        });
        return;
      }
      
      
      final countryId = 1;
      final dio = Dio();
      final response = await dio.post(
        ApiConfig.getEndpointUrl(ApiConfig.citiesEndpoint),
        data: {"country_id": countryId},
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        List<String> cities = [];
        List<Map<String, dynamic>> cityObjs = [];
        if (data is List) {
          cityObjs = List<Map<String, dynamic>>.from(data);
          cities = data.map<String>((c) => c['city_name']?.toString() ?? '').where((c) => c.isNotEmpty).toList();
          
          // Debug: Print API city structure
          if (data.isNotEmpty) {
            
          }
        } else if (data is Map && data['payload'] is List) {
          cityObjs = List<Map<String, dynamic>>.from(data['payload']);
          cities = (data['payload'] as List)
              .map<String>((c) => c['city_name']?.toString() ?? '')
              .where((c) => c.isNotEmpty)
              .toList();
          
          // Debug: Print API payload city structure
          if ((data['payload'] as List).isNotEmpty) {
            
          }
        }
        setState(() {
          cityList = cities;
          cityListData = cityObjs;
          if (cityList.isNotEmpty) selectedCity = cityList.first;
        });
      }
    } catch (e) {
      
    }
  }

  Future<void> _fetchPlatforms() async {
    try {
      final acno = _authService.getCurrentAcno();
      if (acno == null) {
        return;
      }
      final service = StatementService();
      final platformData = await service.fetchShopNames(acno);
      
      final filtered = platformData.where((e) => (e['platform_name']?.toString() ?? '').isNotEmpty).toList();
      setState(() {
        _platforms = filtered;
      });
    } catch (e) {
      
    }
  }

  void _addOrder(OrderItem item) {
    setState(() {
      final existingIndex = _orders.indexWhere((existingItem) =>
        existingItem.sku == item.sku &&
        existingItem.productId == item.productId &&
        existingItem.locationId == item.locationId
      );
      if (existingIndex != -1) {
        final existingItem = _orders[existingIndex];
        final newQuantity = existingItem.qty + item.qty;
        final newTotalPrice = (existingItem.price * existingItem.qty) + (item.price * item.qty);
        final newAveragePrice = newTotalPrice / newQuantity;
        _orders[existingIndex] = OrderItem(
          name: existingItem.name,
          sku: existingItem.sku,
          refCode: existingItem.refCode,
          qty: newQuantity,
          price: newAveragePrice,
          productCode: existingItem.productCode,
          variationId: existingItem.variationId,
          productId: existingItem.productId,
          locationId: existingItem.locationId,
          weight: existingItem.weight,
        );
      } else {
        _orders.add(item);
      }
      final totalWeight = _orders.fold<double>(0, (sum, orderItem) => sum + (orderItem.weight * orderItem.qty));
      _controllers[6].text = totalWeight.toStringAsFixed(2);
    });
    // Request focus on the full name field after adding a product
    FocusScope.of(context).requestFocus(_focusNodes[0]);
  }

  void _showSelectPlatformDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        String search = '';
        List<Map<String, dynamic>> filteredPlatforms = _platforms;
        return StatefulBuilder(
          builder: (context, setState) {
            filteredPlatforms = _platforms.where((p) => (p['platform_name']?.toString().toLowerCase() ?? '').contains(search.toLowerCase())).toList();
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
                                const Text('Select Platform', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black)),
                                const SizedBox(height: 12),
                                TextField(
                                  decoration: InputDecoration(
                                    hintText: 'Search',
                                    hintStyle: GoogleFonts.poppins(fontSize: 15, color: Color(0xFF6B6B6B)),
                                    prefixIcon: const Icon(Icons.search_rounded, color: Colors.black),
                                    filled: true,
                                    fillColor: Colors.white,
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                                  onChanged: (val) {
                                    setState(() {
                                      search = val;
                                    });
                                  },
                                ),
                                const SizedBox(height: 12),
                                SizedBox(
                                            height: 300,
                                            child: filteredPlatforms.isEmpty
                                                ? const Center(child: Text('No platforms found.', style: TextStyle(color: Colors.grey)))
                                                : ListView.separated(
                                                    itemCount: filteredPlatforms.length,
                                                    separatorBuilder: (_, __) => Container(
                                                      height: 1,
                                                      color: Colors.black.withOpacity(0.08),
                                                      margin: const EdgeInsets.symmetric(horizontal: 8),
                                                    ),
                                                    itemBuilder: (context, i) {
                                                      final platform = filteredPlatforms[i];
                                                      final platformName = platform['website_name']?.toString().isNotEmpty == true
                                                          ? platform['website_name'].toString()
                                                          : (platform['platform_name']?.toString() ?? 'Unknown Platform');
                                                      return ListTile(
                                                        title: Text(
                                                          platformName,
                                                          style: const TextStyle(
                                                            color: Colors.black,
                                                            fontWeight: FontWeight.normal,
                                                          ),
                                                        ),
                                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                                        onTap: () async {
                                                          
                                                          bool isDifferentPlatform = _selectedPlatform == null || 
                                                              _selectedPlatform!['id'] != platform['id'];
                                                          
                                                          
                                                          if (isDifferentPlatform && _orders.isNotEmpty) {
                                                            final shouldProceed = await showDialog<bool>(
                                                              context: context,
                                                              builder: (BuildContext context) {
                                                                return AlertDialog(
                                                                  title: const Text('Switch Platform'),
                                                                  content: const Text('Switching to a different platform will clear all existing products. Do you want to continue?'),
                                                                  actions: [
                                                                    TextButton(
                                                                      onPressed: () => Navigator.of(context).pop(false),
                                                                      child: const Text('Cancel'),
                                                                    ),
                                                                    TextButton(
                                                                      onPressed: () => Navigator.of(context).pop(true),
                                                                      child: const Text('Continue'),
                                                                    ),
                                                                  ],
                                                                );
                                                              },
                                                            );
                                                            
                                                            if (shouldProceed != true) {
                                                              return; 
                                                            }
                                                          }
                                                          
                                                          this.setState(() {
                                                            _selectedPlatform = platform;
                                                            
                                                            if (isDifferentPlatform && _orders.isNotEmpty) {
                                                              _orders.clear();
                                                              
                                                              _controllers[8].text = '';
                                                            }
                                                          });
                                                          Navigator.of(context).pop();
                                                          _showAddProductScreen(context);
                                                        },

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
          },
        );
      },
    );
  }

  void _showAddProductScreen(BuildContext context) async {
    final platformId = int.tryParse(_selectedPlatform?['platform_id']?.toString() ?? '');
    final customerPlatformId = _selectedPlatform?['id'] != null
        ? int.tryParse(_selectedPlatform?['id']?.toString() ?? '')
        : null;
    
    // Preload product suggestions for better performance
    if (platformId != null) {
      final acno = _authService.getCurrentAcno();
      if (acno != null) {
        // Preload in background without blocking UI
        Future.microtask(() async {
          try {
            final service = StatementService();
            await service.fetchProductSuggestions(
              acno: acno,
              platformId: platformId,
              customerPlatformId: customerPlatformId,
            ).timeout(const Duration(seconds: 60)); // Increased timeout to 30 seconds
          } catch (e) {
            // Ignore preload errors, they won't affect the main functionality
            if (e.toString().contains('TimeoutException')) {
              print('Preload timeout: Product suggestions took longer than expected');
            } else {
              print('Preload failed: $e');
            }
          }
        });
      }
    }
    
    final result = await Navigator.push<OrderItem>(
      context,
      MaterialPageRoute(
        builder: (_) => AddProductScreen(
          platformId: platformId,
          customerPlatformId: customerPlatformId,
          existingOrderItems: _orders, 
        ),
      ),
    );
    if (result is OrderItem) {
      _addOrder(result);
    }
  }

  Future<bool?> showDeleteProductDialog(BuildContext context) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          width: MediaQuery.of(context).size.width,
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
                    color: Color(0xFFF5F5F7),
                    shape: BoxShape.circle,
                  ),
                  padding: EdgeInsets.all(32),
                  child: SvgPicture.asset(
                    'assets/Delete.svg',
                    width: MediaQuery.of(context).size.width * 0.064,
                    height: MediaQuery.of(context).size.width * 0.064,
                    color: Color(0xFF007AFF),
                  ),
                ),
                SizedBox(height: 24),
                Text(
                  'Are you Sure?',
                  style: TextStyle(
                    fontFamily: 'SF Pro Display',
                    fontWeight: FontWeight.w700,
                    fontSize: MediaQuery.of(context).size.width * 0.045, 
                    color: Colors.black,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'You want to delete this product',
                  style: TextStyle(
                    fontFamily: 'SF Pro Display',
                    fontWeight: FontWeight.w400,
                    fontSize: MediaQuery.of(context).size.width * 0.035, 
                    color: Color(0xFF8E8E93),
                  ),
                ),
                SizedBox(height: 28),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xFFF2F2F7),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: Text(
                          'No',
                          style: TextStyle(
                            fontFamily: 'SF Pro Display',
                            fontWeight: FontWeight.w500,
                            fontSize: MediaQuery.of(context).size.width * 0.035, 
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xFF007AFF),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: Text(
                          'Yes',
                          style: TextStyle(
                            fontFamily: 'SF Pro Display',
                            fontWeight: FontWeight.w500,
                            fontSize: MediaQuery.of(context).size.width * 0.035, 
                            color: Colors.white,
                          ),
                        ),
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

  Future<void> showSuccessDialog(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          width: MediaQuery.of(context).size.width,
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
                    color: Color(0xFFF5F5F7),
                    shape: BoxShape.circle,
                  ),
                  padding: EdgeInsets.all(32),
                  child: Icon(Icons.check_circle_outline, color: Color(0xFF007AFF), size: MediaQuery.of(context).size.width * 0.064), 
                ),
                SizedBox(height: 24),
                Text(
                  'Deleted!',
                  style: TextStyle(
                    fontFamily: 'SF Pro Display',
                    fontWeight: FontWeight.w700,
                    fontSize: MediaQuery.of(context).size.width * 0.045, 
                    color: Colors.black,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Product has been deleted successfully.',
                  style: TextStyle(
                    fontFamily: 'SF Pro Display',
                    fontWeight: FontWeight.w400,
                    fontSize: MediaQuery.of(context).size.width * 0.035, 
                    color: Color(0xFF8E8E93),
                  ),
                ),
                SizedBox(height: 28),
                SizedBox(
                  width: MediaQuery.of(context).size.width,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xFF007AFF),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(
                      'OK',
                      style: TextStyle(
                        fontFamily: 'SF Pro Display',
                        fontWeight: FontWeight.w500,
                        fontSize: MediaQuery.of(context).size.width * 0.035, 
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }



  Future<void> _createOrder() async {
    if (_orders.isEmpty) {
      customSnackBar('Error', 'Please add at least one product');
      return;
    }
    
    bool hasError = false;
    for (final key in _orderFieldKeys) {
      final state = key.currentState;
      if (state != null && !state.validate()) {
        hasError = true;
      }
    }
    if (hasError) {
      setState(() {}); 
      return;
    }
    try {
      
      final remarks = _controllers[8].text.trim();
      final shippingCharges = double.tryParse(_controllers[7].text.trim()) ?? 0;
      
      final weight = _orders.fold<double>(0, (sum, orderItem) => sum + (orderItem.weight * orderItem.qty));
      final orderRef = _controllers[3].text.trim();
      final acno = _authService.getCurrentAcno();
      
      final platformId = int.tryParse(_selectedPlatform?['platform_id']?.toString() ?? '0') ?? 0;
      final customerPlatformId = int.tryParse(_selectedPlatform?['id']?.toString() ?? '0') ?? 0;
 
      final storeName = _selectedPlatform?['website_name']?.toString() ?? '';
      final dio = Dio();
      final paymentMethodId = selectedPaymentType == 'CC' ? 2 : 1;
      
      final shipperName = "DEMO";
      final shipperEmail = "demo@gmail.com";
      final shipperContact = "none";
      final shipperAddress = "Demo address";
      final billingName = "DEMO";
      final billingEmail = "demo@gmail.com";
      final billingContact = "none";
      final billingAddress = "Demo address";
      final orderDate = DateTime.now().toIso8601String().split('T')[0];
      
      // Aggregate order items by product identity to ensure a single line per product
      final Map<String, Map<String, dynamic>> aggregated = {};
      for (final item in _orders) {
        final key = '${item.productId}|${item.variationId}|${item.locationId}|${item.sku}|${item.productCode}';
        if (!aggregated.containsKey(key)) {
          aggregated[key] = {
            'name': item.name,
            'sku': item.sku,
            'refCode': item.refCode,
            'qty': item.qty,
            'totalAmount': item.price * item.qty,
            'productCode': item.productCode,
            'variationId': int.tryParse(item.variationId) ?? 0,
            'productId': int.tryParse(item.productId) ?? 0,
            'locationId': int.tryParse(item.locationId) ?? 0,
          };
        } else {
          final agg = aggregated[key]!;
          agg['qty'] = (agg['qty'] as int) + item.qty;
          agg['totalAmount'] = (agg['totalAmount'] as double) + (item.price * item.qty);
        }
      }
      // Build detail list with unit price (base price) and aggregated quantity
      final List<Map<String, dynamic>> detail = aggregated.values.map((agg) {
        final int qty = agg['qty'] as int;
        final double totalAmount = (agg['totalAmount'] as double);
        // For API, amount should be base price (unit price), not total amount
        final double basePrice = totalAmount / qty;
        return {
          "id": agg['productId'],
          "product_code": agg['productCode'],
          "product_name": agg['name'],
          "quantity": qty,
          "amount": basePrice,
          "image_url": "none",
          "refcode": agg['refCode'],
          "variation": "XL",
          "sku_code": agg['sku'],
          "discount_amount": 0,
          "variation_id": agg['variationId'],
          "product_id": agg['productId'],
          "location_id": agg['locationId'],
        };
      }).toList();
      
      final cityName = selectedCity ?? '';
      final selectedCityObj = cityListData.firstWhere(
        (c) => (c['city_name'] ?? c['name'] ?? '') == cityName,
        orElse: () => <String, dynamic>{},
      );
      
      
      
      final originCountryId = 1; 
      final originProvinceId = int.tryParse(selectedCityObj['province_id']?.toString() ?? '') ?? 1;
      final originCityId = int.tryParse(selectedCityObj['id']?.toString() ?? '') ?? 1;
      final destinationCountryId = 1; 
      final destinationProvinceId = int.tryParse(selectedCityObj['province_id']?.toString() ?? '') ?? 1;
      final destinationCityId = int.tryParse(selectedCityObj['id']?.toString() ?? '') ?? 1;
      
  
      final piece = _orders.fold<int>(0, (sum, item) => sum + item.qty);
      final orderAmount = _orders.fold<double>(0, (sum, item) => sum + (item.qty * item.price)) + shippingCharges;
      
      final consigneeName = _controllers[0].text.trim();
      final consigneeEmail = _controllers[1].text.trim();
      final consigneeContact = _controllers[2].text.trim();
      final consigneeAddress = _controllers[4].text.trim();
      final cnicNumber = "32323-2381822-3"; 
      
      final token = await _authService.getApiKey();
      
      final body = [
        {
          "acno": acno ?? "OR-00009",
          "shipper_name": "DEMO",
          "shipper_address": "Demo address",
          "shipper_email": "demo@gmail.com",
          "shipper_contact": "none",
          "billingperson_name": "DEMO",
          "billingperson_address": "Demo address",
          "billingperson_email": "demo@gmail.com",
          "billingperson_contact": "none",
          "consignee_name": consigneeName,
          "consignee_address": consigneeAddress,
          "consignee_email": consigneeEmail,
          "consignee_contact": consigneeContact,
          "consignee_latitude": 0,
          "consignee_longitude": 0,
          "cnic_number": cnicNumber,
          "origin_country_id": originCountryId,
          "city_name": cityName,
          "origin_province_id": originProvinceId,
          "origin_city_id": originCityId,
          "destination_country_id": destinationCountryId,
          "destination_province_id": destinationProvinceId,
          "destination_city_id": destinationCityId,
          "piece": piece,
          "weight": weight,
          "order_amount": orderAmount,
          "order_ref": orderRef,
          "detail": detail,
          "platform_id": platformId,
          "store_name": storeName,
          "payment_method_id": paymentMethodId,
          "remarks": remarks,
          "shipping_charges": shippingCharges,
          "order_date": orderDate,
          "customer_platform_id": customerPlatformId
        }
      ];
      
    
      
      
     
      
      final response = await dio.post(
        ApiConfig.getEndpointUrl(ApiConfig.orderCreateEndpoint),
        data: body,
        options: Options(headers: {
          'Content-Type': 'application/json',
          if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
        }),
      );
      
      if (response.statusCode == 200 && (response.data['status'] == 1 || response.data['success'] == true)) {
        
        await _showOrderSuccessDialog();
        
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => CreateOrderScreen()),
        );
        return;
      } else {
        customSnackBar('Error','Failed to create order');
      }
    } catch (e) {
      print('--- DEBUG: ERROR CAUGHT IN ORDER CREATE ---');
      print(e);
      customSnackBar('Error', 'Failed to create order: ${e.toString()}');
    }
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: [SystemUiOverlay.top, SystemUiOverlay.bottom]);

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: false, 
      extendBody: true,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        surfaceTintColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.black, size: 22),
          onPressed: () {
            if (widget.from == 'menu') {
              Get.offAll(() => menu.MenuScreen());
            } else if (widget.from == 'order_list') {
              Get.offAll(() => OrderListScreen());
            } else if (widget.from == 'ageing_report') {
              Get.offAll(() => ageing_report.AgeingReportScreen());
            } else if (widget.from == 'courier_insights') {
              Get.offAll(() => courier_insights.CourierInsightsScreen());
            } else if (widget.from == 'courier_performance') {
              Get.offAll(() => courier_performance.CourierPerformanceScreen());
            } else if (widget.from == 'quick_edit') {
              Get.offAll(() => OrderListScreen());
            } else if (widget.from == 'create_cn') {
              Get.offAll(() => OrderListScreen());
            } else {
              Navigator.of(context).maybePop();
            }
          },
        ),
        title: const Text(
          'Create Order',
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
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom + 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: AnimationLimiter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 15),
                        ...AnimationConfiguration.toStaggeredList(
                          duration: const Duration(milliseconds: 600),
                          childAnimationBuilder: (widget) => SlideAnimation(
                            verticalOffset: 50.0,
                            child: FadeInAnimation(
                              child: widget,
                            ),
                          ),
                          children: [
                          if (_orders.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              child: Column(
                                children: _orders.asMap().entries.map((entry) {
                                  final i = entry.key;
                                  final order = entry.value;
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF8F9FA),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: ExpansionTile(
                                      backgroundColor: Colors.transparent,
                                      collapsedBackgroundColor: Colors.transparent,
                                      tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 1), 
                                      childrenPadding: const EdgeInsets.only(bottom: 12),
                                      shape: const Border(),
                                      collapsedShape: const Border(),
                                      title: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              order.name,
                                              style: GoogleFonts.inter(
                                                fontWeight: FontWeight.w500,
                                                fontSize: 14,
                                                color: const Color(0xFF212529),
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 16),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              
                                             
                                              _buildProductDetailRow('SKU', order.sku),
                                              const SizedBox(height: 8),
                                              _buildProductDetailRow('REF-Code', order.refCode),
                                              const SizedBox(height: 8),
                                              _buildProductDetailRow('QTY', order.qty.toString()),
                                              const SizedBox(height: 8),
                                              _buildProductDetailRow('Price', '${order.price.toStringAsFixed(2)}'),
                                              const SizedBox(height: 8),
                                              _buildProductDetailRow('Subtotal', '${(order.qty * order.price).toStringAsFixed(2)}'),
                                              const SizedBox(height: 12),
                                              
                                              Row(
                                                children: [
                                                  SizedBox(
                                                    width: 80,
                                                    child: Text(
                                                      'Action',
                                                      style: GoogleFonts.inter(
                                                        fontWeight: FontWeight.w600,
                                                        fontSize: 14,
                                                        color: const Color(0xFF495057),
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 16),
                                                  GestureDetector(
                                                    onTap: () async {
                                                      setState(() => _isDialogOpen = true);
                                                      final confirm = await showDeleteProductDialog(context);
                                                      setState(() => _isDialogOpen = false);
                                                      if (confirm == true) {
                                                        setState(() {
                                                          _orders.removeAt(i);
                                                          
                                                          final totalWeight = _orders.fold<double>(0, (sum, orderItem) => sum + (orderItem.weight * orderItem.qty));
                                                          _controllers[6].text = totalWeight.toStringAsFixed(2);
                                                        });
                                                      }
                                                    },
                                                    child: Row(
                                                      children: [
                                                        SvgPicture.asset(
                                                          'assets/Delete.svg',
                                                          width: 16,
                                                          height: 16,
                                                                                                                  ),
                                                        const SizedBox(width: 8),
                                                        Text(
                                                          'Delete',
                                                          style: GoogleFonts.inter(
                                                            fontWeight: FontWeight.w500,
                                                            fontSize: 14,
                                                            color: Colors.black,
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
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          
                          _orders.isEmpty
                              ? Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  child: OutlinedButton(
                                    onPressed: () => _showSelectPlatformDialog(context),
                                    style: OutlinedButton.styleFrom(
                                      backgroundColor:Colors.grey.withOpacity(0.08),
                                      side: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                      shadowColor: Colors.grey.withOpacity(0.08),
                                      elevation: 2,
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          _selectedPlatform != null 
                                              ? 'Add Product'
                                              : 'Please add Product',
                                          style: const TextStyle(
                                            fontFamily: 'SF Pro Display',
                                            fontWeight: FontWeight.w500,
                                            fontSize: 16,
                                            color: Color(0xFF222222),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        const Icon(Icons.add_circle_outline, color: Color(0xFF222222), size: 22),
                                      ],
                                    ),
                                  ),
                                )
                              : Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                  child: Row(
                                    children: [
                                      const Text(
                                        'Customer Detail',
                                        style: TextStyle(
                                          fontFamily: 'SF Pro Display',
                                          fontWeight: FontWeight.w600,
                                          fontSize: 20,
                                          color: Colors.black,
                                        ),
                                      ),
                                      const Spacer(),
                                      IconButton(
                                        icon: const Icon(Icons.add_circle_outline, color: Color(0xFF222222), size: 22),
                                        onPressed: () => _showSelectPlatformDialog(context),
                                      ),
                                    ],
                                  ),
                                ),
                          
                          if (_orders.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: const Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Customer Detail',
                                  style: TextStyle(
                                    fontFamily: 'SF Pro Display',
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16,
                                    color: Colors.black,
                                  ),
                                ),
                              ),
                            ),
                          const SizedBox(height: 2),
                          Form(
                            key: _formKey,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Column(
                                children: [
                                  _OrderField(key: _orderFieldKeys[0], controller: _controllers[0], focusNode: _focusNodes[0], hint: 'Full Name', isRequired: true, showRedBorderAndLabel: _missingRequiredFields.contains(0)),
                                  const SizedBox(height: 4),
                                  _OrderField(key: _orderFieldKeys[1], controller: _controllers[1], focusNode: _focusNodes[1], hint: 'Email', isRequired: false, keyboardType: TextInputType.emailAddress, prefixIcon: Icons.email_outlined, fieldType: 'email'),
                                  const SizedBox(height: 2),
                                  _OrderField(key: _orderFieldKeys[2], controller: _controllers[2], hint: 'Phone No', keyboardType: TextInputType.phone, isRequired: true, prefixIcon: Icons.phone_outlined, fieldType: 'phone', showRedBorderAndLabel: _missingRequiredFields.contains(2)),
                                  const SizedBox(height: 8),
                                  _OrderField(key: _orderFieldKeys[3], controller: _controllers[3], hint: 'Order Reference Code', isRequired: true, prefixIcon: Icons.confirmation_number_outlined, showRedBorderAndLabel: _missingRequiredFields.contains(3)),
                                  const SizedBox(height: 8),
                                  _OrderField(key: _orderFieldKeys[4], controller: _controllers[4], hint: 'Address', isRequired: true, prefixIcon: Icons.location_on_outlined, showRedBorderAndLabel: _missingRequiredFields.contains(4)),
                                  const SizedBox(height: 8),
                                  _OrderField(key: _orderFieldKeys[5], controller: _controllers[5], hint: 'Landmark', isRequired: false, prefixIcon: Icons.landscape_outlined),
                                  const SizedBox(height: 8),
                                  
                                  Material(
                                    elevation: 0,
                                    shadowColor: Colors.transparent,
                                    borderRadius: BorderRadius.circular(14),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(14),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.grey.withOpacity(0.08),
                                            blurRadius: 8,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: TextFormField(
                                        enabled: false,
                                        controller: TextEditingController(text: selectedCountry),
                                        style: GoogleFonts.poppins(fontSize: 13, color: Colors.black),
                                        decoration: InputDecoration(
                                          labelText: 'Country',
                                          labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 13, color: Colors.grey[700]),
                                          filled: true,
                                          fillColor: Colors.white,
                                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(14),
                                            borderSide: BorderSide(color: Color(0xFFE5E5EA), width: 1),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(14),
                                            borderSide: BorderSide(color: Color(0xFFE5E5EA), width: 1),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(14),
                                            borderSide: BorderSide(color: Color(0xFF007AFF), width: 1.5),
                                          ),
                                          disabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(14),
                                            borderSide: BorderSide(color: Color(0xFFE5E5EA), width: 1),
                                          ),
                                          isDense: true,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  const SizedBox(height: 4),
                                  
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: GestureDetector(
                                      onTap: () async {
                                        final selected = await showModalBottomSheet<String>(
                                          context: context,
                                          isScrollControlled: true,
                                          backgroundColor: Colors.transparent,
                                          builder: (context) => _CitySearchDialog(
                                            cities: cityList,
                                            initialCity: selectedCity,
                                          ),
                                        );
                                        if (selected != null) {
                                          setState(() {
                                            selectedCity = selected;
                                          });
                                        }
                                      },
                                      child: AbsorbPointer(
                                        child: InputDecorator(
                                          isEmpty: selectedCity == null || selectedCity == '' || selectedCity == 'Select City',
                                          decoration: InputDecoration(
                                            labelText: 'City',
                                            labelStyle: GoogleFonts.poppins(
                                              fontSize: 13,
                                              color: const Color(0xFF8E8E93),
                                              fontWeight: FontWeight.w500,
                                            ),
                                            border: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(14),
                                              borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
                                            ),
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(14),
                                              borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
                                            ),
                                            focusedBorder: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(14),
                                              borderSide: const BorderSide(color: Color(0xFF007AFF), width: 1.5),
                                            ),
                                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                                            floatingLabelBehavior: FloatingLabelBehavior.auto,
                                            suffixIcon: Icon(
                                              Icons.keyboard_arrow_down_rounded,
                                              color: (selectedCity == null || selectedCity == '' || selectedCity == 'Select City') ? Colors.grey : Color(0xFF222222),
                                            ),
                                            filled: true,
                                            fillColor: Colors.white,
                                            isDense: true,
                                          ),
                                          child: Text(
                                            (selectedCity == null || selectedCity == '' || selectedCity == 'Select City')
                                                ? ''
                                                : selectedCity!,
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: (selectedCity == null || selectedCity == '' || selectedCity == 'Select City')
                                                  ? Colors.grey
                                                  : Colors.black,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  _OrderField(key: _orderFieldKeys[6], controller: _controllers[6], hint: 'Weight', keyboardType: TextInputType.number, isRequired: false, prefixIcon: Icons.scale_outlined, enabled: false),
                                  const SizedBox(height: 8),
                                  _OrderField(key: _orderFieldKeys[7], controller: _controllers[7], hint: 'Shipping Charges', keyboardType: TextInputType.number, isRequired: false, prefixIcon: Icons.local_shipping_outlined),
                                  const SizedBox(height: 8),
                                  
                                  GestureDetector(
                                    onTap: () async {
                                      final selected = await showModalBottomSheet<String>(
                                        context: context,
                                        isScrollControlled: true,
                                        backgroundColor: Colors.transparent,
                                        builder: (context) => _PaymentTypeDialog(
                                          paymentTypes: ['COD', 'CC'],
                                          selectedPaymentType: selectedPaymentType,
                                        ),
                                      );
                                      if (selected != null) {
                                        setState(() {
                                          selectedPaymentType = selected;
                                        });
                                      }
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(color: const Color(0xFFE5E5EA), width: 1),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.grey.withOpacity(0.08),
                                            blurRadius: 8,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              selectedPaymentType,
                                              style: TextStyle(
                                                fontSize: 15,
                                                color: Colors.black,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          Icon(
                                            Icons.keyboard_arrow_down_rounded,
                                            color: Color(0xFF222222),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  _OrderField(key: _orderFieldKeys[8], controller: _controllers[8], hint: 'Remarks', isRequired: false, prefixIcon: Icons.notes_outlined),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: SizedBox(
                              width: MediaQuery.of(context).size.width,
                              height: 48,
                              child: ElevatedButton(
                                onPressed: _isSaving
                                    ? null
                                    : () async {
                                        
                                        if (_orders.isEmpty) {
                                          customSnackBar('Error', 'Please add at least one product');
                                          return;
                                        }
                                        
                                        if (_controllers[0].text.trim().isEmpty || 
                                            _controllers[2].text.trim().isEmpty || 
                                            _controllers[3].text.trim().isEmpty || 
                                            _controllers[4].text.trim().isEmpty) { 
                                          setState(() {
                                            _missingRequiredFields = {
                                              if (_controllers[0].text.trim().isEmpty) 0,
                                              if (_controllers[2].text.trim().isEmpty) 2,
                                              if (_controllers[3].text.trim().isEmpty) 3,
                                              if (_controllers[4].text.trim().isEmpty) 4,
                                            };
                                          });
                                          customSnackBar('Error', 'Please fill required fields');
                                          return;
                                        }
                                        
                                        if (!_formKey.currentState!.validate()) {
                                          setState(() {}); 
                                          customSnackBar('Error', 'Please correct invalid fields');
                                          return;
                                        }
                                        setState(() { _isSaving = true; });
                                        await _createOrder();
                                        setState(() { _isSaving = false; });
                                      },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Color(0xFF007AFF),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  elevation: 0,
                                ),
                                child: _isSaving
                                    ? const SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                      )
                                    : const Text(
                                        'Create Order',
                                        style: TextStyle(
                                          fontFamily: 'SF Pro Display',
                                          fontWeight: FontWeight.w600,
                                          fontSize: 16,
                                          color: Colors.white,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 32), 
                          SafeArea(child: SizedBox()),
                        ],
                      ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: MediaQuery.of(context).viewInsets.bottom == 0
          ? const LayoutFAB(
              from: 'create_order',
              useNavigatorRemoveUntil: true,
              horizontalOffset: 8.0,
            )
          : null,
      bottomNavigationBar: _isDialogOpen ? null : AppBottomBar(
        selectedIndex: 1,
        onHomeTap: () {
          Get.offAll(() => dash.DashboardScreen());
        },
        onMenuTap: () {
          Get.offAll(() => menu.MenuScreen());
        },
        onReportsTap: () {
          Get.to(() => report.ReportsScreen(from: 'create_order'));
        },
        onOrderListTap: () => Get.offAll(() => OrderListScreen(from: 'create_order')),
      ),
    );
  }

  
  Future<void> _showOrderSuccessDialog() async {
    
    SystemSound.play(SystemSoundType.click);
    
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 800),
          tween: Tween(begin: 0.0, end: 1.0),
          builder: (context, value, child) {
            return Transform.scale(
              scale: 0.8 + (0.2 * value),
              child: Opacity(
                opacity: value,
                child: Dialog(
                  backgroundColor: Colors.transparent,
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        
                        TweenAnimationBuilder<double>(
                          duration: const Duration(milliseconds: 600),
                          tween: Tween(begin: 0.0, end: 1.0),
                          builder: (context, circleValue, child) {
                            return Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                color: const Color(0xFF007AFF).withOpacity(circleValue),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: TweenAnimationBuilder<double>(
                                  duration: const Duration(milliseconds: 400),
                                  tween: Tween(begin: 0.0, end: 1.0),
                                  builder: (context, checkValue, child) {
                                    return Transform.scale(
                                      scale: checkValue,
                                      child: const Icon(
                                        Icons.check,
                                        color: Colors.white,
                                        size: 40,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 24),
                        
                        TweenAnimationBuilder<double>(
                          duration: const Duration(milliseconds: 400),
                          tween: Tween(begin: 0.0, end: 1.0),
                          builder: (context, textValue, child) {
                            return Opacity(
                              opacity: textValue,
                              child: Transform.translate(
                                offset: Offset(0, 20 * (1 - textValue)),
                                child: const Text(
                                  'Order Created Successfully!',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                        
                        TweenAnimationBuilder<double>(
                          duration: const Duration(milliseconds: 400),
                          tween: Tween(begin: 0.0, end: 1.0),
                          builder: (context, subtitleValue, child) {
                            return Opacity(
                              opacity: subtitleValue,
                              child: Transform.translate(
                                offset: Offset(0, 20 * (1 - subtitleValue)),
                                child: const Text(
                                  'Your order has been created and is being processed.',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 32),
                        
                        TweenAnimationBuilder<double>(
                          duration: const Duration(milliseconds: 400),
                          tween: Tween(begin: 0.0, end: 1.0),
                          builder: (context, buttonValue, child) {
                            return Opacity(
                              opacity: buttonValue,
                              child: Transform.translate(
                                offset: Offset(0, 20 * (1 - buttonValue)),
                                child: SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: () {
                                      Navigator.of(context).pop();
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF007AFF),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 16),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      elevation: 0,
                                    ),
                                    child: const Text(
                                      'OK',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  
  Widget _buildProductDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: const Color(0xFF495057),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value.isEmpty ? '-' : value,
            style: GoogleFonts.inter(
              fontWeight: FontWeight.w400,
              fontSize: 14,
              color: value.isEmpty ? const Color(0xFF6C757D) : const Color(0xFF212529),
            ),
          ),
        ),
      ],
    );
  }

  
  Widget _orderDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 100,
          child: Text(label, style: GoogleFonts.inter(fontWeight: FontWeight.w500, fontSize: 15)),
        ),
        const SizedBox(width: 36),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.inter(fontWeight: FontWeight.w400, fontSize: 15),
            textAlign: TextAlign.left,
          ),
        ),
      ],
    );
  }
}

class _OrderField extends StatefulWidget {
  final String hint;
  final TextInputType? keyboardType;
  final bool isRequired;
  final TextEditingController? controller;
  final IconData? prefixIcon;
  final IconData? suffixIcon;
  final String? fieldType; 
  final bool showRedBorderAndLabel;
  final bool enabled;
  final FocusNode? focusNode;
  const _OrderField({Key? key, required this.hint, this.keyboardType, this.isRequired = false, this.controller, this.prefixIcon, this.suffixIcon, this.fieldType, this.showRedBorderAndLabel = false, this.enabled = true, this.focusNode}) : super(key: key);

  @override
  State<_OrderField> createState() => _OrderFieldState();
}

class _OrderFieldState extends State<_OrderField> {
  TextEditingController get _controller => widget.controller ?? _internalController;
  final TextEditingController _internalController = TextEditingController();
  bool _showError = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
  }

  bool validate() {
    if (!widget.isRequired) return true;
    final value = _controller.text.trim();
    bool isValid = value.isNotEmpty;
    String? errorText;
    if (isValid && widget.fieldType == 'email') {
      final emailRegex = RegExp(r"^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}");
      if (!emailRegex.hasMatch(value)) {
        isValid = false;
        errorText = 'Invalid email';
      }
    }
    if (isValid && widget.fieldType == 'phone') {
      final phoneRegex = RegExp(r"^(\+\d{1,3}[- ]?)?\d{10,15}$");
      if (!phoneRegex.hasMatch(value)) {
        isValid = false;
        errorText = 'Invalid phone number';
      }
    }
    setState(() {
      _showError = !isValid;
      _errorText = errorText;
    });
    return isValid;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4), 
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Material(
            elevation: 0,
            shadowColor: Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            child: TextFormField(
              controller: _controller,
              focusNode: widget.focusNode,
              keyboardType: widget.keyboardType,
              enabled: widget.enabled,
              style: GoogleFonts.poppins(fontSize: 13, color: widget.enabled ? Colors.black : Colors.grey[600]),
              decoration: InputDecoration(
                labelText: widget.isRequired ? widget.hint + ' *' : widget.hint,
                labelStyle: GoogleFonts.poppins(
                  fontWeight: FontWeight.w500,
                  fontSize: 13,
                  color: widget.showRedBorderAndLabel
                      ? Colors.red
                      : (widget.enabled ? Colors.grey[700] : Colors.grey[500]),
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: widget.showRedBorderAndLabel || _showError ? Colors.red : Color(0xFFE5E5EA), width: widget.showRedBorderAndLabel || _showError ? 1.5 : 1),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: widget.showRedBorderAndLabel || _showError ? Colors.red : Color(0xFFE5E5EA), width: widget.showRedBorderAndLabel || _showError ? 1.5 : 1),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFF007AFF), width: 1.5),
                ),
                disabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                ),
              ),
              autovalidateMode: AutovalidateMode.onUserInteraction,
            ),
          ),
          if (_showError)
            Padding(
              padding: const EdgeInsets.only(left: 12, top: 4),
              child: Text(
                _errorText ?? 'Required',
                style: TextStyle(color: Colors.red, fontSize: 12, fontFamily: 'SF Pro Display'),
              ),
            ),
        ],
      ),
    );
  }
}

class _OrderDropdownField extends StatelessWidget {
  final String hint;
  final List<String> items;
  final String? value;
  final void Function(String?)? onChanged;
  final IconData? prefixIcon;
  const _OrderDropdownField({required this.hint, required this.items, this.value, this.onChanged, this.prefixIcon});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6), 
      child: Material(
        elevation: 0,
        shadowColor: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: const Color(0xFFE5E5EA),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.08),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: DropdownButtonFormField<String>(
            value: value,
            items: items.map((e) => DropdownMenuItem(
              value: e,
              child: Text(e, style: GoogleFonts.poppins(fontSize: 13)), 
            )).toList(),
            onChanged: onChanged,
            decoration: InputDecoration(
              labelText: hint,
              labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 13, color: Colors.grey[700]),
              prefixIcon: prefixIcon != null ? Icon(prefixIcon, color: Colors.grey[600]) : null,
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.blue[300]!, width: 1.5),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.red[300]!, width: 1.5),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.red[300]!, width: 1.5),
              ),
            ),
            icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
          ),
        ),
      ),
    );
  }
}

class _OrderDetailRow extends StatelessWidget {
  final String label;
  final String value;
  const _OrderDetailRow({required this.label, required this.value});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(label, style: const TextStyle(fontWeight: FontWeight.w500, fontFamily: 'SF Pro Display', fontSize: 14)),
            ),
          ),
          Expanded(
            flex: 3,
            child: Align(
              alignment: Alignment.center,
              child: Text(value, style: const TextStyle(fontFamily: 'SF Pro Display', fontSize: 14)),
            ),
          ),
        ],
      ),
    );
  }
}

class _CitySearchDialog extends StatefulWidget {
  final List<String> cities;
  final String? initialCity;
  const _CitySearchDialog({Key? key, required this.cities, this.initialCity}) : super(key: key);

  @override
  State<_CitySearchDialog> createState() => _CitySearchDialogState();
}

class _CitySearchDialogState extends State<_CitySearchDialog> {
  late List<String> filteredCities;
  late TextEditingController searchController;
  String? selected;

  @override
  void initState() {
    super.initState();
    filteredCities = widget.cities;
    searchController = TextEditingController();
    selected = widget.initialCity;
    searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      final query = searchController.text.toLowerCase();
      filteredCities = widget.cities.where((c) => c.toLowerCase().contains(query)).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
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
                        const Text('Select City', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black)),
                        const SizedBox(height: 12),
                        TextField(
                          controller: searchController,
                          decoration: InputDecoration(
                            hintText: 'Search',
                            hintStyle: GoogleFonts.poppins(fontSize: 15, color: Color(0xFF6B6B6B)),
                            prefixIcon: const Icon(Icons.search_rounded, color: Colors.black),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: Colors.blue[300]!, width: 1.5),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 300,
                          child: filteredCities.isEmpty
                              ? const Center(child: Text('No cities found.', style: TextStyle(color: Colors.grey)))
                              : ListView.separated(
                                  itemCount: filteredCities.length,
                                  separatorBuilder: (_, __) => Container(
                                    height: 1,
                                    color: Colors.black.withOpacity(0.08),
                                    margin: const EdgeInsets.symmetric(horizontal: 8),
                                  ),
                                  itemBuilder: (context, i) {
                                    final city = filteredCities[i];
                                    final isSelected = city == selected;
                                    return ListTile(
                                      title: Text(
                                        city,
                                        style: TextStyle(
                                          color: isSelected ? Colors.black : Colors.black,
                                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                        ),
                                      ),
                                      selected: isSelected,
                                      selectedTileColor: const Color(0xFFE6F0FF),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      onTap: () {
                                        Navigator.of(context).pop(city);
                                      },
                                      trailing: isSelected ? const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFF007AFF), size: 18) : null,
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

class _PaymentTypeDialog extends StatefulWidget {
  final List<String> paymentTypes;
  final String selectedPaymentType;
  const _PaymentTypeDialog({Key? key, required this.paymentTypes, required this.selectedPaymentType}) : super(key: key);

  @override
  State<_PaymentTypeDialog> createState() => _PaymentTypeDialogState();
}

class _PaymentTypeDialogState extends State<_PaymentTypeDialog> {
  late List<String> filteredPaymentTypes;
  late TextEditingController searchController;
  String? selected;

  @override
  void initState() {
    super.initState();
    filteredPaymentTypes = widget.paymentTypes;
    searchController = TextEditingController();
    selected = widget.selectedPaymentType;
    searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      final query = searchController.text.toLowerCase();
      filteredPaymentTypes = widget.paymentTypes.where((p) => p.toLowerCase().contains(query)).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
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
                        const Text('Select Payment Type', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black)),
                        const SizedBox(height: 12),
                        TextField(
                          controller: searchController,
                          decoration: InputDecoration(
                            hintText: 'Search',
                            hintStyle: GoogleFonts.poppins(fontSize: 15, color: Color(0xFF6B6B6B)),
                            prefixIcon: const Icon(Icons.search_rounded, color: Colors.black),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: Colors.blue[300]!, width: 1.5),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 300,
                          child: filteredPaymentTypes.isEmpty
                              ? const Center(child: Text('No payment types found.', style: TextStyle(color: Colors.grey)))
                              : ListView.separated(
                                  itemCount: filteredPaymentTypes.length,
                                  separatorBuilder: (_, __) => Container(
                                    height: 1,
                                    color: Colors.black.withOpacity(0.08),
                                    margin: const EdgeInsets.symmetric(horizontal: 8),
                                  ),
                                  itemBuilder: (context, i) {
                                    final paymentType = filteredPaymentTypes[i];
                                    final isSelected = paymentType == selected;
                                    return ListTile(
                                      title: Text(
                                        paymentType,
                                        style: TextStyle(
                                          color: isSelected ? Colors.black : Colors.black,
                                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                        ),
                                      ),
                                      selected: isSelected,
                                      selectedTileColor: const Color(0xFFE6F0FF),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      onTap: () {
                                        Navigator.of(context).pop(paymentType);
                                      },
                                      trailing: isSelected ? const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFF007AFF), size: 18) : null,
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