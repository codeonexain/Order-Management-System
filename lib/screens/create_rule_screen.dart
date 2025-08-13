import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/Layout/app_bottom_bar.dart';
import '../services/auth_service.dart';
import '../services/rules_service.dart';
import '../services/courier_service.dart';
import '../services/statement_service.dart';
import '../utils/custom_snackbar.dart';
import 'create_order.dart';
import 'rules_screen.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:dio/dio.dart';
import 'package:multi_select_flutter/multi_select_flutter.dart';
import '../config/api_config.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';

class CreateRuleScreen extends StatefulWidget {
  const CreateRuleScreen({Key? key}) : super(key: key);

  @override
  State<CreateRuleScreen> createState() => _CreateRuleScreenState();
}

class _CreateRuleScreenState extends State<CreateRuleScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController ruleTitleController = TextEditingController();
  final AuthService _authService = Get.find<AuthService>();
  late final RulesService _rulesService;
  
  
  List<String> selectedStatusIds = [];
  List<Map<String, dynamic>> statusesWithIds = []; 
  String? weightType;
  final TextEditingController weightValueController = TextEditingController();
  String? paymentMethodId;
  String? customerCitylistId;
  String? orderType;
  final TextEditingController orderValueController = TextEditingController();
  final TextEditingController platformValueController = TextEditingController();
  String? platformType;
  String? selectedAddressKeyword;
  String? isContain;
  String? courierId;
  String? customerCourierId;
  String? pickupId;
  String? threePLType; 
  final TextEditingController serviceCodeController = TextEditingController();

  
  List<String> statuses = [];
  bool isLoadingStatuses = false;
  String? statusError;
  final List<String> weightTypes = ['>=', '<=', '=='];
  final List<String> paymentMethods = ['COD', 'CC', 'Jazz Cash','Easy Paisa']; 
  List<String> cities = []; 
  bool isLoadingCities = false;
  String? citiesError;
  final List<String> orderTypes = ['>=', '<=', '=='];
  List<String> platformTypes = []; 
  bool isLoadingPlatforms = false;
  String? platformsError;
  final List<String> containOptions = ['Contain', 'Not Contain']; 
  List<String> courierAccounts = [];
  bool isLoadingCouriers = false;
  String? courierError;
  final List<String> customerCouriers = ['55', '56', '57']; 
  
  
  List<String> pickupOptions = [];
  bool isLoadingPickups = false;
  List<Map<String, dynamic>> serviceCodes = [];
  bool isLoadingServiceCodes = false;
  List<Map<String, dynamic>> pickupLocationsWithIds = [];
  
  
  List<Map<String, dynamic>> courierAccountsWithIds = [];
  
  
  final CourierService _courierService = CourierService();

  
  List<Map<String, dynamic>> keywords = [];
  bool isLoadingKeywords = false;
  bool isLoading = false;

  // Enhanced validation system
  final Map<String, String?> _fieldErrors = <String, String?>{};
  bool _showValidationErrors = false;

  // Validation messages
  String? _getFieldError(String fieldName) {
    if (!_showValidationErrors) {
      
      return null;
    }
    final error = _fieldErrors[fieldName];
   
    return error;
  }

  bool _hasFieldError(String fieldName) {
    final result = _showValidationErrors && _fieldErrors[fieldName] != null;
    
    return result;
  }

  void _clearFieldError(String fieldName) {
    if (_fieldErrors.containsKey(fieldName)) {
      setState(() {
        _fieldErrors.remove(fieldName);
      });
    }
  }

  bool _validateFields() {
    final Map<String, String?> errors = <String, String?>{};

    // Rule title validation
    if (ruleTitleController.text.trim().isEmpty) {
      errors['rule_title'] = 'Rule title is required';
    }

    // Status validation
    if (selectedStatusIds.isEmpty) {
      errors['statuses'] = 'Please select at least one status';
    }

    // Conditions validation
    if (selectedConditions.isEmpty) {
      errors['conditions'] = 'Please select at least one condition';
    }

    // 3PL validation
    if (threePLType == null || threePLType!.isEmpty) {
      errors['three_pl'] = 'Please select 3PL option';
    }

    // Courier validation
    if (courierId == null || courierId!.isEmpty) {
      errors['courier'] = 'Please select a courier';
    }

    // Pickup validation
    if (pickupId == null || pickupId!.isEmpty) {
      errors['pickup'] = 'Please select a pickup location';
    }

    // Service code validation
    if (serviceCodeController.text.trim().isEmpty) {
      errors['service_code'] = 'Please select a service code';
    }

    // Conditional validations based on selected conditions
    if (selectedConditions.contains('Weight')) {
      if (weightType == null || weightType!.isEmpty) {
        errors['weight_type'] = 'Please select weight type';
      }
      if (weightValueController.text.trim().isEmpty) {
        errors['weight_value'] = 'Please enter weight value';
      } else if (double.tryParse(weightValueController.text.trim()) == null) {
        errors['weight_value'] = 'Please enter a valid number';
      }
    }

    if (selectedConditions.contains('Payment Method')) {
      if (paymentMethodId == null || paymentMethodId!.isEmpty) {
        errors['payment_method'] = 'Please select payment method';
    }
    }

    if (selectedConditions.contains('City List')) {
      if (customerCitylistId == null || customerCitylistId!.isEmpty) {
        errors['city_list'] = 'Please select a city';
    }
    }

    if (selectedConditions.contains('Order Value')) {
      if (orderType == null || orderType!.isEmpty) {
        errors['order_type'] = 'Please select order value type';
      }
      if (orderValueController.text.trim().isEmpty) {
        errors['order_value'] = 'Please enter order value';
      } else if (double.tryParse(orderValueController.text.trim()) == null) {
        errors['order_value'] = 'Please enter a valid number';
      }
    }

    if (selectedConditions.contains('Platform')) {
      if (platformType == null || platformType!.isEmpty) {
        errors['platform_type'] = 'Please select a platform';
    }
    }

    if (selectedConditions.contains('Address Keywords')) {
      if (isContain == null || isContain!.isEmpty) {
        errors['is_contain'] = 'Please select contain option';
      }
      if (selectedAddressKeyword == null || selectedAddressKeyword!.isEmpty) {
        errors['address_keyword'] = 'Please select an address keyword';
      }
    }

    setState(() {
      _fieldErrors.clear();
      _fieldErrors.addAll(errors);
      _showValidationErrors = true;
    });

    return errors.isEmpty;
  }

  void _clearAllErrors() {
   
    setState(() {
      _fieldErrors.clear();
      _showValidationErrors = false;
    });
    
  }

  
  final List<String> conditionOptions = [
    'Weight',
    'Payment Method',
    'City List',
    'Order Value',
    'Platform',
    'Address Keywords',
  ];
  List<String> selectedConditions = []; 

  @override
  void initState() {
    super.initState();
    _rulesService = RulesService(_authService);
    _loadUserDataAndFetchKeywords();
    _fetchStatuses();
    _fetchCouriers();
    _fetchCities();
    _fetchPlatforms();
    
    _fetchPickupLocations();
    _fetchServiceCodes();
  }

  Future<void> _loadUserDataAndFetchKeywords() async {
    
    if (_authService.currentUser.value == null) {
      await _authService.loadUserData();
    }
    await _fetchKeywords();
  }

  Future<void> _fetchKeywords() async {
    setState(() {
      isLoadingKeywords = true;
    });
    
    try {
      final keywordsData = await _rulesService.getKeywords();
      setState(() {
        keywords = keywordsData.where((k) => (k['status']?.toString() ?? '') == '1').toList();
        isLoadingKeywords = false;
      });
    } catch (e) {
      setState(() {
        isLoadingKeywords = false;
      });
      customSnackBar('Error', 'Failed to load keywords: ${e.toString()}');
    }
  }

  Future<void> _fetchStatuses() async {
   
    setState(() {
      isLoadingStatuses = true;
      statusError = null;
    });
    try {
      final apiUrl = ApiConfig.getEndpointUrl(ApiConfig.commonStatusEndpoint);

      
      final response = await Dio().post(
        apiUrl,
        data: {"status_type": ["Customer Service"]},
        options: Options(headers: {'Content-Type': 'application/json'}),
      );

      
      
      
      final List<dynamic> data = response.data;
      

      setState(() {
        statuses = data.map((e) => e['name']?.toString() ?? '').toList();
        statusesWithIds = data.map((e) => {
          'id': e['id']?.toString() ?? '',
          'name': e['name']?.toString() ?? '',
        }).toList();
        isLoadingStatuses = false;
      });

     
    } catch (e) {
      print('❌ Error fetching statuses: $e');
      setState(() {
        statusError = 'Failed to load statuses: $e';
        isLoadingStatuses = false;
      });
    }
  }

  Future<void> _fetchCities() async {
    setState(() {
      isLoadingCities = true;
      citiesError = null;
    });
    try {
      final acno = _authService.getCurrentAcno();
      if (acno == null) {
        setState(() {
          citiesError = 'User not logged in';
          isLoadingCities = false;
        });
        return;
      }

      final response = await Dio().post(
        ApiConfig.getEndpointUrl(ApiConfig.rulesCityListEndpoint),
        data: {"acno": acno},
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        List<String> cityNames = [];
        
        if (data is List) {
          for (var city in data) {
            if (city is Map && city['name'] != null) {
              cityNames.add(city['name'].toString());
            }
          }
        } else if (data is Map && data['payload'] is List) {
          final cityList = data['payload'];
          for (var city in cityList) {
            if (city is Map && city['name'] != null) {
              cityNames.add(city['name'].toString());
            }
          }
        }
        
        setState(() {
          cities = cityNames;
          isLoadingCities = false;
        });
      } else {
        setState(() {
          cities = [];
          isLoadingCities = false;
        });
      }
    } catch (e) {
      setState(() {
        citiesError = 'Failed to load cities';
        isLoadingCities = false;
      });
    }
  }

  Future<void> _fetchPlatforms() async {
    setState(() {
      isLoadingPlatforms = true;
      platformsError = null;
    });
    
    try {
      final acno = _authService.getCurrentAcno();
      if (acno == null) {
        setState(() {
          platformsError = 'User not logged in';
          isLoadingPlatforms = false;
        });
        return;
      }
      
      final service = StatementService();
      final shops = await service.fetchShopNames(acno);
      
      final loadedPlatforms = shops.map((e) =>
        (e['website_name']?.toString().isNotEmpty == true)
          ? e['website_name'].toString()
          : (e['platform_name']?.toString() ?? '')
      ).where((e) => e.isNotEmpty).toList();
      
      setState(() {
        platformTypes = loadedPlatforms;
        isLoadingPlatforms = false;
      });
    } catch (e) {
      setState(() {
        platformsError = 'Failed to load platforms';
        isLoadingPlatforms = false;
      });
    }
  }

  Future<void> _fetchCouriers() async {
    setState(() {
      isLoadingCouriers = true;
      courierError = null;
    });
    try {
      final acno = _authService.getCurrentAcno();
      if (acno == null) {
        setState(() {
          courierError = 'User not logged in';
          isLoadingCouriers = false;
        });
        return;
      }
      
      
      final couriers = await _courierService.getCouriers(acno);
      
     
      
      List<String> courierNames = [];
      List<Map<String, dynamic>> couriersWithIds = [];
      
      for (var courier in couriers) {
        
        final accountTitle = courier['account_title']?.toString() ?? '';
        final courierName = courier['courier_name']?.toString() ?? courier['name']?.toString() ?? '';
        
        String displayName;
        if (accountTitle.isNotEmpty && courierName.isNotEmpty) {
          displayName = '$accountTitle ($courierName)';
        } else if (accountTitle.isNotEmpty) {
          displayName = accountTitle;
        } else {
          displayName = courierName;
        }
        
        if (displayName.isNotEmpty) {
          courierNames.add(displayName);
          couriersWithIds.add({
            'id': courier['id']?.toString() ?? '',
            'courier_id': courier['courier_id']?.toString() ?? '',
            'courier_name': courier['courier_name']?.toString() ?? '',
            'account_title': accountTitle,
            'display_name': displayName,
          });
        }
      }
      
      setState(() {
        courierAccounts = courierNames;
        courierAccountsWithIds = couriersWithIds;
        isLoadingCouriers = false;
      });
    } catch (e) {
      setState(() {
        courierError = 'Failed to load couriers';
        isLoadingCouriers = false;
      });
    }
  }

  Future<void> _fetchPickupLocations({String? courierId, String? customerCourierId}) async {
    setState(() { 
      isLoadingPickups = true; 
    });
    try {
      final acno = _authService.getCurrentAcno();
      if (acno == null) {
        setState(() {
          pickupOptions = [];
          pickupLocationsWithIds = [];
          isLoadingPickups = false;
        });
        return;
      }
      
      final dio = Dio();
      final response = await dio.post(
        ApiConfig.getEndpointUrl(ApiConfig.pickupShowEndpoint),
        data: {
          "acno": acno,
          "courier_id": int.tryParse(courierId ?? '1') ?? 1,
          "customer_courier_id": int.tryParse(customerCourierId ?? '55') ?? 55,
        },
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        List<String> options = [];
        List<Map<String, dynamic>> locationsWithIds = [];
        
        if (data is Map && data['pickuplocation'] is List) {
          final locations = data['pickuplocation'];
          for (var location in locations) {
            if (location is Map && location['pickuplocation_name'] != null) {
              options.add(location['pickuplocation_name'].toString());
              locationsWithIds.add({
                'id': location['id']?.toString() ?? '',
                'name': location['pickuplocation_name']?.toString() ?? '',
              });
            }
          }
        } else if (data is Map && data['payload'] is List) {
          final locations = data['payload'];
          for (var location in locations) {
            if (location is Map && location['pickuplocation_name'] != null) {
              options.add(location['pickuplocation_name'].toString());
              locationsWithIds.add({
                'id': location['id']?.toString() ?? '',
                'name': location['pickuplocation_name']?.toString() ?? '',
              });
            }
          }
        }
        
        setState(() {
          pickupOptions = options;
          pickupLocationsWithIds = locationsWithIds;
          if (!pickupOptions.contains(pickupId)) {
            pickupId = null;
          }
          isLoadingPickups = false;
        });
      } else {
        setState(() {
          pickupOptions = [];
          pickupLocationsWithIds = [];
          pickupId = null;
          isLoadingPickups = false;
        });
      }
    } catch (e) {
      setState(() {
        pickupOptions = [];
        pickupLocationsWithIds = [];
        pickupId = null;
        isLoadingPickups = false;
      });
    }
  }

  String _getServiceDisplayName(String serviceCode) {
    final service = serviceCodes.firstWhere(
      (e) => e['service_code'] == serviceCode,
      orElse: () => {'service_code': serviceCode, 'service_name': serviceCode},
    );
    return service['service_name'] ?? serviceCode;
  }

  Future<void> _fetchServiceCodes({String? courierId, String? customerCourierId}) async {
    setState(() { 
      isLoadingServiceCodes = true; 
    });
    try {
      final acno = _authService.getCurrentAcno();
      if (acno == null) {
        setState(() {
          serviceCodes = [];
          isLoadingServiceCodes = false;
        });
        return;
      }
      
      final dio = Dio();
      final response = await dio.post(
        ApiConfig.getEndpointUrl(ApiConfig.orderGetServiceCodeEndpoint),
        data: {
          "acno": acno,
          "courier_id": int.tryParse(courierId ?? '1') ?? 1,
          "customer_courier_id": int.tryParse(customerCourierId ?? '55') ?? 55,
        },
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        List<Map<String, dynamic>> codes = [];
        
        if (data is Map && data['service_code'] is List) {
          final rawList = data['service_code'];
          if (rawList.isNotEmpty && rawList.first is Map && rawList.first.containsKey('service_code')) {
            codes = List<Map<String, dynamic>>.from(rawList.map((e) => {
              'service_code': e['service_code']?.toString() ?? '',
              'service_name': e['service_name']?.toString() ?? e['service_code']?.toString() ?? '',
            }));
          } else {
            codes = List<Map<String, dynamic>>.from(rawList.map((e) => {
              'service_code': e.toString(),
              'service_name': e.toString(),
            }));
          }
        } else if (data is Map && data['payload'] is List) {
          final rawList = data['payload'];
          if (rawList.isNotEmpty && rawList.first is Map && rawList.first.containsKey('service_code')) {
            codes = List<Map<String, dynamic>>.from(rawList.map((e) => {
              'service_code': e['service_code']?.toString() ?? '',
              'service_name': e['service_name']?.toString() ?? e['service_code']?.toString() ?? '',
            }));
          } else {
            codes = List<Map<String, dynamic>>.from(rawList.map((e) => {
              'service_code': e.toString(),
              'service_name': e.toString(),
            }));
          }
        }
        
        setState(() {
          serviceCodes = codes;
          if (serviceCodeController.text.isNotEmpty && !serviceCodes.any((e) => e['service_code'] == serviceCodeController.text)) {
            serviceCodeController.clear();
          }
          isLoadingServiceCodes = false;
        });
      } else {
        setState(() {
          serviceCodes = [];
          serviceCodeController.clear();
          isLoadingServiceCodes = false;
        });
      }
    } catch (e) {
      setState(() {
        serviceCodes = [];
        serviceCodeController.clear();
        isLoadingServiceCodes = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      extendBody: false,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.black, size: 22),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          'Create Rules',
          style: TextStyle(
            fontFamily: 'SF Pro Display',
            fontWeight: FontWeight.w600,
            fontSize: 20,
            color: Colors.black,
          ),
        ),
        centerTitle: false,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: Colors.grey[300],
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              const SizedBox(height: 16),
              
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 20),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF181A3D),
                  borderRadius: BorderRadius.circular(12),
                  image: const DecorationImage(
                    image: AssetImage('assets/rule_banner.png'),
                    fit: BoxFit.cover,
                    alignment: Alignment.centerRight,
                    opacity: 0.2,
                  ),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text('Attention!', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                    SizedBox(height: 4),
                    Text(
                      'Rules will automatically apply in intervals of 10 minutes after the rule is added.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ],
                ),
              ),
                             
               Container(
                 margin: const EdgeInsets.only(bottom: 8),
                 padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
                 decoration: BoxDecoration(
                   color: const Color(0xFFF5F5F7),
                   borderRadius: BorderRadius.circular(14),
                   border: Border.all(
                     color: _hasFieldError('rule_title') ? Colors.red : Colors.transparent, 
                     width: _hasFieldError('rule_title') ? 1.5 : 0
                   ),
                   boxShadow: [
                     BoxShadow(
                       color: Colors.grey.withOpacity(0.08),
                       blurRadius: 8,
                       offset: const Offset(0, 2),
                     ),
                   ],
                 ),
                 child: TextFormField(
                   controller: ruleTitleController,
                   decoration: InputDecoration(
                     hintText: 'Rule Title',
                     border: InputBorder.none,
                     contentPadding: const EdgeInsets.symmetric(vertical: 14),
                     hintStyle: GoogleFonts.poppins(fontSize: 15, color: Colors.grey),
                     errorText: null, // Remove errorText to prevent size changes
                   ),
                   style: GoogleFonts.poppins(fontSize: 15, color: Colors.black),
                   onChanged: (value) {
                     if (_hasFieldError('rule_title')) {
                       _clearFieldError('rule_title');
                     }
                   },
                 ),
               ),
               if (_hasFieldError('rule_title'))
                 Container(
                   margin: const EdgeInsets.only(bottom: 8, left: 16),
                   child: Text(
                     _getFieldError('rule_title')!,
                     style: GoogleFonts.poppins(
                       fontSize: 12,
                       color: Colors.red,
                     ),
                 ),
               ),
              const SizedBox(height: 2),
          
              
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F5F7),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _hasFieldError('statuses') ? Colors.red : Colors.transparent, 
                    width: _hasFieldError('statuses') ? 1.5 : 0
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: GestureDetector(
                  onTap: () async {
                    final result = await showModalBottomSheet<List<String>>(
                context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (ctx) => _CustomMultiSelectDialog(
                items: statuses.map((e) => MultiSelectItem<String>(e, e)).toList(),
                        initialValues: selectedStatusIds,
                onConfirm: (values) {
                          Navigator.of(ctx).pop(values);
                        },
                        title: 'Select Status',
                      ),
                    );
                    if (result != null) {
                  setState(() {
                        selectedStatusIds = result;
                        if (_hasFieldError('statuses')) {
                          _clearFieldError('statuses');
                        }
                      });
                    }
                  },
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          selectedStatusIds.isEmpty 
                              ? 'Select Status' 
                              : selectedStatusIds.join(', '),
                          style: GoogleFonts.poppins(
                            fontSize: 15, 
                            color: selectedStatusIds.isEmpty ? Colors.grey : Colors.black
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 2,
                        ),
                      ),
                      const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                    ],
                  ),
                ),
              ),
              if (_hasFieldError('statuses'))
                Container(
                  margin: const EdgeInsets.only(bottom: 8, left: 16),
                  child: Text(
                    _getFieldError('statuses')!,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Colors.red,
                    ),
                  ),
                ),
              const SizedBox(height: 2),
              
              
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F5F7),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _hasFieldError('conditions') ? Colors.red : Colors.transparent, 
                    width: _hasFieldError('conditions') ? 1.5 : 0
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: GestureDetector(
                  onTap: () async {
                    final result = await showModalBottomSheet<List<String>>(
                context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (ctx) => _CustomMultiSelectDialog(
                items: conditionOptions.map((e) => MultiSelectItem<String>(e, e)).toList(),
                        initialValues: selectedConditions,
                onConfirm: (values) {
                          Navigator.of(ctx).pop(values);
                        },
                        title: 'Select Conditions',
                      ),
                    );
                    if (result != null) {
                  setState(() {
                        selectedConditions = result;
                        // Clear related field errors when conditions change
                        _clearFieldError('weight_type');
                        _clearFieldError('weight_value');
                        _clearFieldError('payment_method');
                        _clearFieldError('city_list');
                        _clearFieldError('order_type');
                        _clearFieldError('order_value');
                        _clearFieldError('platform_type');
                        _clearFieldError('is_contain');
                        _clearFieldError('address_keyword');
                      });
                    }
                  },
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          selectedConditions.isEmpty 
                              ? 'Select Conditions' 
                              : selectedConditions.join(', '),
                          style: GoogleFonts.poppins(
                            fontSize: 15, 
                            color: selectedConditions.isEmpty ? Colors.grey : Colors.black
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 2,
                        ),
                      ),
                      const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                    ],
                  ),
                ),
              ),
              if (_hasFieldError('conditions'))
                Container(
                  margin: const EdgeInsets.only(bottom: 8, left: 16),
                  child: Text(
                    _getFieldError('conditions')!,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Colors.red,
                    ),
                  ),
              ),
              const SizedBox(height: 2),
              
              
              if (selectedConditions.contains('Weight')) ...[
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F5F7),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _hasFieldError('weight_type') ? Colors.red : Colors.transparent, 
                            width: _hasFieldError('weight_type') ? 1.5 : 0
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withOpacity(0.08),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: GestureDetector(
                          onTap: () async {
                            final result = await showModalBottomSheet<String>(
                        context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (ctx) => _CustomSingleSelectDialog(
                        items: [
                          '=',
                          '<',
                          '>',
                          '<=',
                          '>=',
                        ],
                                initialValue: weightType,
                        onConfirm: (value) {
                                  Navigator.of(ctx).pop(value);
                                },
                                title: 'Weight Type',
                              ),
                            );
                            if (result != null) {
                          setState(() {
                                weightType = result;
                                if (_hasFieldError('weight_type')) {
                                  _clearFieldError('weight_type');
                                }
                              });
                            }
                          },
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  weightType ?? 'Weight Type',
                                  style: GoogleFonts.poppins(
                                    fontSize: 15, 
                                    color: weightType == null ? Colors.grey : Colors.black
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                              ),
                              const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F5F7),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _hasFieldError('weight_value') ? Colors.red : Colors.transparent, 
                            width: _hasFieldError('weight_value') ? 1.5 : 0
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withOpacity(0.08),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: TextFormField(
                          controller: weightValueController,
                          decoration: InputDecoration(
                            hintText: 'Weight Value',
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 14),
                            hintStyle: GoogleFonts.poppins(fontSize: 15, color: Colors.grey),
                          ),
                          keyboardType: TextInputType.number,
                          style: GoogleFonts.poppins(fontSize: 15, color: Colors.black),
                          onChanged: (value) {
                            if (_hasFieldError('weight_value')) {
                              _clearFieldError('weight_value');
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                if (_hasFieldError('weight_type') || _hasFieldError('weight_value'))
                  Container(
                    margin: const EdgeInsets.only(bottom: 8, left: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_hasFieldError('weight_type'))
                          Text(
                            _getFieldError('weight_type')!,
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: Colors.red,
                            ),
                          ),
                        if (_hasFieldError('weight_value'))
                          Text(
                            _getFieldError('weight_value')!,
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: Colors.red,
                            ),
                          ),
                      ],
                    ),
                ),
                const SizedBox(height: 8),
              ],
              
              if (selectedConditions.contains('Payment Method')) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F5F7),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _hasFieldError('payment_method') ? Colors.red : Colors.transparent, 
                      width: _hasFieldError('payment_method') ? 1.5 : 0
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: GestureDetector(
                    onTap: () async {
                      final result = await showModalBottomSheet<String>(
                  context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (ctx) => _CustomSingleSelectDialog(
                  items: paymentMethods,
                          initialValue: paymentMethodId,
                  onConfirm: (value) {
                            Navigator.of(ctx).pop(value);
                          },
                          title: 'Select Payment Method',
                        ),
                      );
                      if (result != null) {
                    setState(() {
                          paymentMethodId = result;
                          if (_hasFieldError('payment_method')) {
                            _clearFieldError('payment_method');
                          }
                        });
                      }
                    },
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            paymentMethodId ?? 'Select Payment Method',
                            style: GoogleFonts.poppins(
                              fontSize: 15, 
                              color: paymentMethodId == null ? Colors.grey : Colors.black
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                        const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                      ],
                    ),
                  ),
                ),
                if (_hasFieldError('payment_method'))
                  Container(
                    margin: const EdgeInsets.only(bottom: 8, left: 16),
                    child: Text(
                      _getFieldError('payment_method')!,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.red,
                      ),
                    ),
                ),
                const SizedBox(height: 8),
              ],
              
              if (selectedConditions.contains('City List')) ...[
                isLoadingCities
                  ? Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F5F7),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.transparent, width: 0),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.08),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Row(
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 12),
                          Text('Loading cities...', style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    )
                  : cities.isEmpty
                    ? Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F5F7),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.transparent, width: 0),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withOpacity(0.08),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Text('No cities available', style: TextStyle(color: Colors.grey)),
                      )
                    : Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F5F7),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _hasFieldError('city_list') ? Colors.red : Colors.transparent, 
                            width: _hasFieldError('city_list') ? 1.5 : 0
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withOpacity(0.08),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: GestureDetector(
                          onTap: () async {
                            final result = await showModalBottomSheet<String>(
                        context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (ctx) => _CustomSingleSelectDialog(
                        items: cities,
                                initialValue: customerCitylistId,
                        onConfirm: (value) {
                                  Navigator.of(ctx).pop(value);
                                },
                                title: 'Select City',
                              ),
                            );
                            if (result != null) {
                          setState(() {
                                customerCitylistId = result;
                                if (_hasFieldError('city_list')) {
                                  _clearFieldError('city_list');
                                }
                              });
                            }
                          },
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  customerCitylistId ?? 'Select City',
                                  style: GoogleFonts.poppins(
                                    fontSize: 15, 
                                    color: customerCitylistId == null ? Colors.grey : Colors.black
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                              ),
                              const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                            ],
                          ),
                        ),
                      ),
                if (_hasFieldError('city_list'))
                  Container(
                    margin: const EdgeInsets.only(bottom: 8, left: 16),
                    child: Text(
                      _getFieldError('city_list')!,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.red,
                      ),
                    ),
                      ),
                const SizedBox(height: 8),
              ],
              
              if (selectedConditions.contains('Order Value')) ...[
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F5F7),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _hasFieldError('order_type') ? Colors.red : Colors.transparent, 
                            width: _hasFieldError('order_type') ? 1.5 : 0
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withOpacity(0.08),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: GestureDetector(
                          onTap: () async {
                            final result = await showModalBottomSheet<String>(
                        context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (ctx) => _CustomSingleSelectDialog(
                        items: [
                          '=',
                          '<',
                          '>',
                          '<=',
                          '>=',
                        ],
                                initialValue: orderType,
                        onConfirm: (value) {
                                  Navigator.of(ctx).pop(value);
                                },
                                title: 'Order Value',
                              ),
                            );
                            if (result != null) {
                          setState(() {
                                orderType = result;
                                if (_hasFieldError('order_type')) {
                                  _clearFieldError('order_type');
                                }
                              });
                            }
                          },
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  orderType ?? 'Order Value',
                                  style: GoogleFonts.poppins(
                                    fontSize: 15, 
                                    color: orderType == null ? Colors.grey : Colors.black
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                              ),
                              const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F5F7),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _hasFieldError('order_value') ? Colors.red : Colors.transparent, 
                            width: _hasFieldError('order_value') ? 1.5 : 0
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withOpacity(0.08),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: TextFormField(
                          controller: orderValueController,
                          decoration: InputDecoration(
                            hintText: 'Order Amount',
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 14),
                            hintStyle: GoogleFonts.poppins(fontSize: 15, color: Colors.grey),
                          ),
                          keyboardType: TextInputType.number,
                          style: GoogleFonts.poppins(fontSize: 15, color: Colors.black),
                          onChanged: (value) {
                            if (_hasFieldError('order_value')) {
                              _clearFieldError('order_value');
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                if (_hasFieldError('order_type') || _hasFieldError('order_value'))
                  Container(
                    margin: const EdgeInsets.only(bottom: 8, left: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_hasFieldError('order_type'))
                          Text(
                            _getFieldError('order_type')!,
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: Colors.red,
                            ),
                          ),
                        if (_hasFieldError('order_value'))
                          Text(
                            _getFieldError('order_value')!,
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: Colors.red,
                            ),
                          ),
                      ],
                    ),
                ),
                const SizedBox(height: 8),
              ],
              
              if (selectedConditions.contains('Platform')) ...[
                isLoadingPlatforms
                  ? Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F5F7),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.transparent, width: 0),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.08),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Row(
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 12),
                          Text('Loading platforms...', style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    )
                  : platformTypes.isEmpty
                    ? Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F5F7),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.transparent, width: 0),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withOpacity(0.08),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Text('No platforms available', style: TextStyle(color: Colors.grey)),
                      )
                    : Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F5F7),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _hasFieldError('platform_type') ? Colors.red : Colors.transparent, 
                            width: _hasFieldError('platform_type') ? 1.5 : 0
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withOpacity(0.08),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: GestureDetector(
                          onTap: () async {
                            final result = await showModalBottomSheet<String>(
                        context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (ctx) => _CustomSingleSelectDialog(
                        items: platformTypes,
                                initialValue: platformType,
                        onConfirm: (value) {
                                  Navigator.of(ctx).pop(value);
                                },
                                title: 'Select Platform',
                              ),
                            );
                            if (result != null) {
                          setState(() {
                                platformType = result;
                                if (_hasFieldError('platform_type')) {
                                  _clearFieldError('platform_type');
                                }
                              });
                            }
                          },
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  platformType ?? 'Select Platform',
                                  style: GoogleFonts.poppins(
                                    fontSize: 15, 
                                    color: platformType == null ? Colors.grey : Colors.black
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                              ),
                              const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                            ],
                          ),
                        ),
                      ),
                if (_hasFieldError('platform_type'))
                  Container(
                    margin: const EdgeInsets.only(bottom: 8, left: 16),
                    child: Text(
                      _getFieldError('platform_type')!,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.red,
                      ),
                    ),
                      ),
                const SizedBox(height: 8),
              ],
              
              if (selectedConditions.contains('Address Keywords')) ...[
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: isLoadingKeywords
                        ? Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF5F5F7),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.transparent, width: 0),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.grey.withOpacity(0.08),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Row(
                              children: [
                                SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                                SizedBox(width: 12),
                                Text('Loading keywords...', style: TextStyle(color: Colors.grey)),
                              ],
                            ),
                          )
                        : keywords.isEmpty
                          ? Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF5F5F7),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: Colors.transparent, width: 0),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.grey.withOpacity(0.08),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: const Text('No keywords available', style: TextStyle(color: Colors.grey)),
                            )
                          : Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF5F5F7),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: _hasFieldError('is_contain') ? Colors.red : Colors.transparent, 
                                  width: _hasFieldError('is_contain') ? 1.5 : 0
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.grey.withOpacity(0.08),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: GestureDetector(
                                onTap: () async {
                                  final result = await showModalBottomSheet<String>(
                              context: context,
                                    isScrollControlled: true,
                                    backgroundColor: Colors.transparent,
                                    builder: (ctx) => _CustomSingleSelectDialog(
                              items: containOptions,
                                      initialValue: isContain,
                              onConfirm: (value) {
                                        Navigator.of(ctx).pop(value);
                                      },
                                      title: 'Select Contain Option',
                                    ),
                                  );
                                  if (result != null) {
                                setState(() {
                                      isContain = result;
                                      if (_hasFieldError('is_contain')) {
                                        _clearFieldError('is_contain');
                                      }
                                    });
                                  }
                                },
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        isContain ?? 'Select Contain Option',
                                        style: GoogleFonts.poppins(
                                          fontSize: 15, 
                                          color: isContain == null ? Colors.grey : Colors.black
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                        maxLines: 1,
                                      ),
                                    ),
                                    const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                                  ],
                                ),
                              ),
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F5F7),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _hasFieldError('address_keyword') ? Colors.red : Colors.transparent, 
                            width: _hasFieldError('address_keyword') ? 1.5 : 0
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withOpacity(0.08),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: GestureDetector(
                          onTap: () async {
                            final result = await showModalBottomSheet<String>(
                        context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (ctx) => _CustomSingleSelectDialog(
                        items: keywords.map((k) => k['title']?.toString() ?? '').where((s) => s.isNotEmpty).toList(),
                                initialValue: selectedAddressKeyword != null 
                          ? keywords.firstWhere(
                              (k) => k['id'].toString() == selectedAddressKeyword,
                              orElse: () => {'title': ''},
                            )['title']?.toString()
                          : null,
                        onConfirm: (value) {
                                  Navigator.of(ctx).pop(value);
                                },
                                title: 'Select Keyword',
                              ),
                            );
                            if (result != null) {
                            final keyword = keywords.firstWhere(
                                (k) => k['title']?.toString() == result,
                              orElse: () => {'id': ''},
                            );
                            setState(() {
                              selectedAddressKeyword = keyword['id']?.toString();
                                if (_hasFieldError('address_keyword')) {
                                  _clearFieldError('address_keyword');
                                }
                            });
                          }
                        },
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  selectedAddressKeyword != null 
                                    ? keywords.firstWhere(
                                        (k) => k['id'].toString() == selectedAddressKeyword,
                                        orElse: () => {'title': ''},
                                      )['title']?.toString() ?? 'Select Keyword'
                                    : 'Select Keyword',
                                  style: GoogleFonts.poppins(
                                    fontSize: 15, 
                                    color: selectedAddressKeyword == null ? Colors.grey : Colors.black
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                              ),
                              const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_hasFieldError('is_contain') || _hasFieldError('address_keyword'))
                  Container(
                    margin: const EdgeInsets.only(bottom: 8, left: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_hasFieldError('is_contain'))
                          Text(
                            _getFieldError('is_contain')!,
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: Colors.red,
                            ),
                          ),
                        if (_hasFieldError('address_keyword'))
                          Text(
                            _getFieldError('address_keyword')!,
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: Colors.red,
                            ),
                          ),
                      ],
                    ),
                ),
                const SizedBox(height: 8),
              ],
              
              
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F5F7),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _hasFieldError('three_pl') ? Colors.red : Colors.transparent, 
                    width: _hasFieldError('three_pl') ? 1.5 : 0
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: GestureDetector(
                  onTap: () async {
                    final result = await showModalBottomSheet<String>(
                context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (ctx) => _CustomSingleSelectDialog(
                items: ['3PL'],
                        initialValue: threePLType,
                onConfirm: (value) {
                          Navigator.of(ctx).pop(value);
                        },
                        title: '3PL',
                      ),
                    );
                    if (result != null) {
                  setState(() {
                        threePLType = result;
                        if (_hasFieldError('three_pl')) {
                          _clearFieldError('three_pl');
                        }
                      });
                    }
                  },
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          threePLType ?? '3PL',
                          style: GoogleFonts.poppins(
                            fontSize: 15, 
                            color: threePLType == null ? Colors.grey : Colors.black
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                      const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                    ],
                  ),
                ),
              ),
              if (_hasFieldError('three_pl'))
                Container(
                  margin: const EdgeInsets.only(bottom: 8, left: 16),
                  child: Text(
                    _getFieldError('three_pl')!,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Colors.red,
                    ),
                  ),
              ),
              const SizedBox(height: 8),
              
                             
               Container(
                 margin: const EdgeInsets.only(bottom: 8),
                 padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                 decoration: BoxDecoration(
                   color: const Color(0xFFF5F5F7),
                   borderRadius: BorderRadius.circular(14),
                   border: Border.all(
                     color: _hasFieldError('courier') ? Colors.red : Colors.transparent, 
                     width: _hasFieldError('courier') ? 1.5 : 0
                   ),
                   boxShadow: [
                     BoxShadow(
                       color: Colors.grey.withOpacity(0.08),
                       blurRadius: 8,
                       offset: const Offset(0, 2),
                     ),
                   ],
                 ),
                 child: GestureDetector(
                   onTap: () async {
                     final result = await showModalBottomSheet<String>(
                 context: context,
                       isScrollControlled: true,
                       backgroundColor: Colors.transparent,
                       builder: (ctx) => _CustomSingleSelectDialog(
                 items: courierAccounts,
                         initialValue: courierId,
                 onConfirm: (value) {
                           Navigator.of(ctx).pop(value);
                         },
                         title: 'Select Courier',
                       ),
                     );
                     if (result != null) {
                   setState(() {
                         courierId = result;
                         if (_hasFieldError('courier')) {
                           _clearFieldError('courier');
                         }
                     
                     pickupId = null;
                     serviceCodeController.clear();
                   });
                   
                       // Fetch pickup locations and service codes for selected courier
                       if (result != null) {
                     final selectedCourier = courierAccountsWithIds.firstWhere(
                           (c) => c['display_name']?.toString() == result,
                       orElse: () => <String, Object>{},
                     );
                     
                     final courierId = selectedCourier['courier_id']?.toString();
                     final customerCourierId = selectedCourier['id']?.toString();
                     
                     setState(() {
                       this.customerCourierId = customerCourierId;
                     });
                     
                     if (courierId != null && customerCourierId != null) {
                       _fetchPickupLocations(courierId: courierId, customerCourierId: customerCourierId);
                       _fetchServiceCodes(courierId: courierId, customerCourierId: customerCourierId);
                     }
                   } else {
                     setState(() {
                       customerCourierId = null;
                       pickupOptions = [];
                       pickupLocationsWithIds = [];
                       pickupId = null;
                       serviceCodes = [];
                     });
                       }
                     }
                   },
                   child: Row(
                     children: [
                       Expanded(
                         child: Text(
                           courierId ?? 'Select Courier',
                           style: GoogleFonts.poppins(
                             fontSize: 15, 
                             color: courierId == null ? Colors.grey : Colors.black
                           ),
                           overflow: TextOverflow.ellipsis,
                           maxLines: 1,
                         ),
                       ),
                       const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                     ],
                   ),
                 ),
               ),
               if (_hasFieldError('courier'))
                 Container(
                   margin: const EdgeInsets.only(bottom: 8, left: 16),
                   child: Text(
                     _getFieldError('courier')!,
                     style: GoogleFonts.poppins(
                       fontSize: 12,
                       color: Colors.red,
                     ),
                   ),
                 ),
                               
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F5F7),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _hasFieldError('pickup') ? Colors.red : Colors.transparent, 
                      width: _hasFieldError('pickup') ? 1.5 : 0
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: GestureDetector(
                  onTap: (courierId == null || pickupOptions.isEmpty) 
                      ? () {
                          if (courierId == null) {
                            customSnackBar('Info', 'Please select a courier first to see pickup options');
                          } else if (pickupOptions.isEmpty) {
                            customSnackBar('Info', 'No pickup locations available for the selected courier');
                          }
                        }
                      : () async {
                          final result = await showModalBottomSheet<String>(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (ctx) => _PickupSelectDialog(
                              items: pickupOptions,
                              initialValue: pickupId,
                              title: 'Pickup',
                              isLoading: isLoadingPickups,
                            ),
                          );
                    if (result != null) {
                              setState(() {
                                pickupId = result;
                                if (_hasFieldError('pickup')) {
                                  _clearFieldError('pickup');
                                }
                              });
                      final pickupLocation = pickupLocationsWithIds.firstWhere(
                        (p) => (p['name']?.toString()?.trim() ?? '') == result.trim(),
                        orElse: () => <String, Object>{},
                      );
                            }
                          },
                   child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            pickupId ?? (courierId == null ? 'Pickup' : 'Pickup'),
                            style: GoogleFonts.poppins(
                              fontSize: 15, 
                              color: pickupId == null ? Colors.grey : Colors.black
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isLoadingPickups)
                          Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF007AFF)),
                            ),
                          ),
                        Icon(
                          Icons.keyboard_arrow_down_rounded, 
                          color: (courierId == null) ? Colors.grey : Color(0xFF222222)
                        ),
                      ],
                    ),
                  ),
                ),
                if (_hasFieldError('pickup'))
                  Container(
                    margin: const EdgeInsets.only(bottom: 8, left: 16),
                    child: Text(
                      _getFieldError('pickup')!,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.red,
                    ),
                 ),
               ),
                               
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F5F7),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _hasFieldError('service_code') ? Colors.red : Colors.transparent, 
                      width: _hasFieldError('service_code') ? 1.5 : 0
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: GestureDetector(
                  onTap: (courierId == null || serviceCodes.isEmpty || isLoadingServiceCodes)
                      ? null
                      : () async {
                          final options = serviceCodes.map((e) => e['service_name']?.toString() ?? e['service_code']?.toString() ?? '').toList().cast<String>();
                          final result = await showModalBottomSheet<String>(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (ctx) => _SingleSelectDialog(
                              items: options,
                              initialValue: serviceCodeController.text.isNotEmpty ? serviceCodeController.text : null,
                              title: 'Service Code',
                            ),
                          );
                          if (result != null) {
                            setState(() {
                              // Find the selected service and store its code
                              final selectedService = serviceCodes.firstWhere(
                                (e) => (e['service_name']?.toString() ?? e['service_code']?.toString() ?? '') == result,
                                orElse: () => {'service_code': result, 'service_name': result},
                              );
                              serviceCodeController.text = selectedService['service_code'] ?? result;
                                if (_hasFieldError('service_code')) {
                                  _clearFieldError('service_code');
                                }
                            });
                          }
                        },
                                       child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            (courierId == null) 
                                ? 'Service Code' 
                                : (serviceCodeController.text.isNotEmpty ? _getServiceDisplayName(serviceCodeController.text) : 'Service Code'),
                            style: GoogleFonts.poppins(
                              fontSize: 15, 
                              color: (courierId == null) 
                                  ? Colors.grey 
                                  : (serviceCodeController.text.isEmpty ? Colors.grey : Colors.black)
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isLoadingServiceCodes)
                          Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF007AFF)),
                            ),
                          ),
                        Icon(
                          Icons.keyboard_arrow_down_rounded, 
                          color: (courierId == null) ? Colors.grey : Color(0xFF222222)
                        ),
                      ],
                    ),
                  ),
                ),
                if (_hasFieldError('service_code'))
                  Container(
                    margin: const EdgeInsets.only(bottom: 8, left: 16),
                    child: Text(
                      _getFieldError('service_code')!,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.red,
                    ),
                 ),
               ),
              const SizedBox(height: 8),
              

             
             const SizedBox(height: 24),
              
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF007AFF),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: isLoading
                      ? null
                      : () async {
                          
                          
                          // Clear any previous errors first
                          _clearAllErrors();
                          
                          
                          // Validate on submit
                          final formOk = _formKey.currentState?.validate() ?? false;
                         
                          
                          final fieldsOk = _validateFields();
                          
                          
                          if (!formOk || !fieldsOk) {
                           
                            
                            // Force show validation errors
                            setState(() {
                              _showValidationErrors = true;
                            });
                            
                            
                            
                            // Show specific error message
                            if (!formOk) {
                            customSnackBar('Error', 'Please fill all required fields');
                            } else {
                              customSnackBar('Error', 'Please complete all required selections');
                            }
                            return;
                          }
                          
                          
                          await _createRule();
                        },
                  child: isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text('Create Rule', style: TextStyle(fontSize: 18, color: Colors.white)),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: MediaQuery.of(context).viewInsets.bottom == 0
          ? FloatingActionButton(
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
            )
          : null,
      bottomNavigationBar: const AppBottomBar(selectedIndex: 2),
    );
  }

  Widget _customMultiSelectField({
    required BuildContext context,
    required String title,
    required List<MultiSelectItem<String>> items,
    required List<String> selectedItems,
    required void Function(List<String>) onConfirm,
    bool hasError = false,
    String? errorMessage,
  }) {
    return GestureDetector(
      onTap: () async {
        final result = await showModalBottomSheet<List<String>>(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (ctx) => _CustomMultiSelectDialog(
            items: items,
            initialValues: selectedItems,
            onConfirm: (values) {
              Navigator.of(ctx).pop(values);
            },
            title: title,
          ),
        );
        if (result != null) {
          onConfirm(result);
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F5F7),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.transparent, width: 0),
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
                selectedItems.isEmpty 
                    ? title 
                    : selectedItems.join(', '),
                style: GoogleFonts.poppins(fontSize: 15, color: selectedItems.isEmpty ? Colors.grey : Colors.black),
                overflow: TextOverflow.ellipsis,
                maxLines: 2,
              ),
            ),
            const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
          ],
        ),
      ),
    );
  }

  Widget _customSingleSelectField({
    required BuildContext context,
    required String title,
    required List<String> items,
    required String? selectedItem,
    required void Function(String?) onConfirm,
    bool hasError = false,
    String? errorMessage,
  }) {
    return GestureDetector(
      onTap: () async {
        final result = await showModalBottomSheet<String>(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (ctx) => _CustomSingleSelectDialog(
            items: items,
            initialValue: selectedItem,
            onConfirm: (value) {
              Navigator.of(ctx).pop(value);
            },
            title: title,
            hasError: hasError,
            errorMessage: errorMessage,
          ),
        );
        if (result != null) {
          onConfirm(result);
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F5F7),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.transparent, width: 0),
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
                selectedItem ?? title,
                style: GoogleFonts.poppins(fontSize: 15, color: selectedItem == null ? Colors.grey : Colors.black),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
            const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
          ],
        ),
      ),
    );
  }

  Future<void> _createRule() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        isLoading = true;
      });
      
      try {
        print('📋 Selected Status Names: $selectedStatusIds');
       
        
        
        List<String> statusIds = selectedStatusIds.isNotEmpty 
          ? statusesWithIds
              .where((status) => selectedStatusIds.contains(status['name']))
              .map((status) => status['id'].toString())
              .toList()
          : [];
        
        // Prepare the data for API call
        final ruleData = {
          'title': ruleTitleController.text,
          'statusIds': statusIds,
          'weightType': selectedConditions.contains('Weight') ? weightType : null,
          'weightValue': selectedConditions.contains('Weight') ? weightValueController.text : null,
          'paymentMethodId': selectedConditions.contains('Payment Method') ? paymentMethodId : null,
          'customerCitylistId': selectedConditions.contains('City List') ? customerCitylistId : null,
          'orderType': selectedConditions.contains('Order Value') ? orderType : null,
          'orderValue': selectedConditions.contains('Order Value') ? orderValueController.text : null,
          'platformType': selectedConditions.contains('Platform') ? platformType : null,
          'platformValue': '7',
          'addressKeywords': selectedConditions.contains('Address Keywords') ? (selectedAddressKeyword ?? '') : null,
          'isContain': selectedConditions.contains('Address Keywords') ? (isContain == 'Contain' ? '1' : isContain == 'Not Contain' ? '0' : null) : null,
          'courierId': courierId,
          'customerCourierId': customerCourierId,
          'pickupId': pickupId,
          'serviceCode': serviceCodeController.text.isNotEmpty ? serviceCodeController.text : 'BG',
        };
        
       
        
        final success = await _rulesService.createRule(
          title: ruleData['title'] as String,
          statusIds: ruleData['statusIds'] as List<String>, 
          weightType: ruleData['weightType'] as String?,
          weightValue: ruleData['weightValue'] as String?,
          paymentMethodId: ruleData['paymentMethodId'] as String?,
          customerCitylistId: ruleData['customerCitylistId'] as String?,
          orderType: ruleData['orderType'] as String?,
          orderValue: ruleData['orderValue'] as String?,
          platformType: ruleData['platformType'] as String?,
          platformValue: ruleData['platformValue'] as String,
          addressKeywords: ruleData['addressKeywords'] as String?,
          isContain: ruleData['isContain'] as String?,
          courierId: ruleData['courierId'] as String?,
          customerCourierId: ruleData['customerCourierId'] as String?,
          pickupId: ruleData['pickupId'] as String?,
          serviceCode: ruleData['serviceCode'] as String,
        );
        
        if (success) {
          customSnackBar('Success', 'Rule created successfully!');
          
          Navigator.of(context).pop(true);
        } else {
          customSnackBar('Error', _rulesService.errorMessage.value);
        }
      } catch (e) {
        customSnackBar('Error', 'Failed to create rule: ${e.toString()}');
      } finally {
        setState(() {
          isLoading = false;
        });
      }
    }
  }
 } 


class _PickupSelectDialog extends StatefulWidget {
  final List<String> items;
  final String? initialValue;
  final String title;
  final bool isLoading;

  const _PickupSelectDialog({
    Key? key, 
    required this.items, 
    required this.initialValue, 
    required this.title, 
    this.isLoading = false
  }) : super(key: key);

  @override
  State<_PickupSelectDialog> createState() => _PickupSelectDialogState();
}

class _PickupSelectDialogState extends State<_PickupSelectDialog> {
  String? selected;
  String _search = '';

  @override
  void initState() {
    super.initState();
    selected = widget.initialValue;
  }

  @override
  Widget build(BuildContext context) {
    final filteredItems = widget.items.where((item) => item.toLowerCase().contains(_search.toLowerCase())).toList();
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
                            hintText: 'Search',
                            prefixIcon: const Icon(Icons.search_rounded, color: Colors.black),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          onChanged: (val) => setState(() => _search = val),
                        ),
                        if (widget.isLoading) ...[
                          const SizedBox(height: 16),
                          const Center(child: CircularProgressIndicator()),
                        ],
                        if (!widget.isLoading) ...[
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 300,
                            child: ListView.separated(
                              itemCount: filteredItems.length,
                              separatorBuilder: (_, __) => Container(
                                height: 1,
                                color: Colors.black.withOpacity(0.08),
                                margin: const EdgeInsets.symmetric(horizontal: 8),
                              ),
                              itemBuilder: (context, i) {
                                final item = filteredItems[i];
                                final isSelected = selected == item;
                                return ListTile(
                                  title: Text(item),
                                  trailing: isSelected
                                      ? const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFF007AFF), size: 18)
                                      : null,
                                  onTap: () {
                                    setState(() {
                                      selected = item;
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


class _SingleSelectDialog extends StatefulWidget {
  final List<String> items;
  final String? initialValue;
  final String title;

  const _SingleSelectDialog({
    Key? key, 
    required this.items, 
    required this.initialValue, 
    required this.title
  }) : super(key: key);

  @override
  State<_SingleSelectDialog> createState() => _SingleSelectDialogState();
}

class _SingleSelectDialogState extends State<_SingleSelectDialog> {
  String? selected;
  String _search = '';

  @override
  void initState() {
    super.initState();
    selected = widget.initialValue;
  }

  @override
  Widget build(BuildContext context) {
    final filteredItems = widget.items.where((item) => item.toLowerCase().contains(_search.toLowerCase())).toList();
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
                            hintText: 'Search',
                            prefixIcon: const Icon(Icons.search_rounded, color: Colors.black),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          onChanged: (val) => setState(() => _search = val),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 300,
                          child: ListView.separated(
                            itemCount: filteredItems.length,
                            separatorBuilder: (_, __) => Container(
                              height: 1,
                              color: Colors.black.withOpacity(0.08),
                              margin: const EdgeInsets.symmetric(horizontal: 8),
                            ),
                            itemBuilder: (context, i) {
                              final item = filteredItems[i];
                              final isSelected = selected == item;
                              return ListTile(
                                title: Text(item),
                                trailing: isSelected
                                    ? const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFF007AFF), size: 18)
                                    : null,
                                onTap: () {
                                  setState(() {
                                    selected = item;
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


class _CustomSingleSelectDialog extends StatefulWidget {
  final List<String> items;
  final String? initialValue;
  final void Function(String?) onConfirm;
  final String title;
  final bool hasError;
  final String? errorMessage;

  const _CustomSingleSelectDialog({
    required this.items,
    required this.initialValue,
    required this.onConfirm,
    required this.title,
    this.hasError = false,
    this.errorMessage,
    Key? key,
  }) : super(key: key);

  @override
  _CustomSingleSelectDialogState createState() => _CustomSingleSelectDialogState();
}

class _CustomSingleSelectDialogState extends State<_CustomSingleSelectDialog> {
  String? selected;
  String _search = '';

  @override
  void initState() {
    super.initState();
    selected = widget.initialValue;
  }

    @override
  Widget build(BuildContext context) {
    final filteredItems = widget.items
        .where((item) => item.toLowerCase().contains(_search.toLowerCase()))
        .toList();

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
                            hintText: 'Search',
                            prefixIcon: const Icon(Icons.search_rounded, color: Colors.black),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          onChanged: (val) => setState(() => _search = val),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 300,
                          child: filteredItems.isEmpty
                              ? const Center(child: Text('No items found.', style: TextStyle(color: Colors.grey)))
                              : ListView.separated(
                                  itemCount: filteredItems.length,
                                  separatorBuilder: (_, __) => Container(
                                    height: 1,
                                    color: Colors.black.withOpacity(0.08),
                                    margin: const EdgeInsets.symmetric(horizontal: 8),
                                  ),
                                  itemBuilder: (context, i) {
                                    final item = filteredItems[i];
                                    final isSelected = selected == item;
                                    return ListTile(
                                      title: Text(
                                        item,
                                        style: TextStyle(
                                          color: isSelected ? Colors.black : Colors.black,
                                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                        ),
                                      ),
                                      selected: isSelected,
                                      selectedTileColor: const Color(0xFFE6F0FF),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      onTap: () {
                                        Navigator.of(context).pop(item);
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


class MultiSelectItem<T> {
  final T value;
  final String label;
  MultiSelectItem(this.value, this.label);
}

class _CustomMultiSelectDialog extends StatefulWidget {
  final List<MultiSelectItem<String>> items;
  final List<String> initialValues;
  final void Function(List<String>) onConfirm;
  final String title;

  const _CustomMultiSelectDialog({
    required this.items,
    required this.initialValues,
    required this.onConfirm,
    required this.title,
    Key? key,
  }) : super(key: key);

  @override
  _CustomMultiSelectDialogState createState() => _CustomMultiSelectDialogState();
}

class _CustomMultiSelectDialogState extends State<_CustomMultiSelectDialog> {
  late List<String> _selected;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _selected = List<String>.from(widget.initialValues);
  }

  @override
  Widget build(BuildContext context) {
    final filteredItems = widget.items
        .where((item) => item.label.toLowerCase().contains(_search.toLowerCase()))
        .toList();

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
                            hintText: 'Search',
                            prefixIcon: const Icon(Icons.search_rounded, color: Colors.black),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          onChanged: (val) => setState(() => _search = val),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 300,
                          child: ListView.separated(
                            shrinkWrap: true,
                            itemCount: filteredItems.length,
                            separatorBuilder: (_, __) => Container(
                              height: 1,
                              color: Colors.black.withOpacity(0.08),
                              margin: const EdgeInsets.symmetric(horizontal: 8),
                            ),
                            itemBuilder: (context, i) {
                              final item = filteredItems[i];
                              final isChecked = _selected.contains(item.value);
                              return ListTile(
                                title: Text(item.label),
                                trailing: Checkbox(
                                  value: isChecked,
                                  activeColor: const Color(0xFF007AFF),
                                  onChanged: (checked) {
                                    setState(() {
                                      if (checked == true) {
                                        _selected.add(item.value);
                                      } else {
                                        _selected.remove(item.value);
                                      }
                                    });
                                  },
                                ),
                                onTap: () {
                                  setState(() {
                                    if (isChecked) {
                                      _selected.remove(item.value);
                                    } else {
                                      _selected.add(item.value);
                                    }
                                  });
                                },
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _selected.isEmpty ? Colors.grey : const Color(0xFF007AFF),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            onPressed: _selected.isEmpty ? null : () {
                              Navigator.of(context).pop(_selected);
                            },
                            child: const Text('OK', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15, color: Colors.white)),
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