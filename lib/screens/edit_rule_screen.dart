import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/Layout/app_bottom_bar.dart';
import '../services/auth_service.dart';
import '../services/rules_service.dart';
import '../services/courier_service.dart';
import '../utils/custom_snackbar.dart';
import '../network/api_service.dart';
import '../config/api_config.dart';
import 'create_order.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:dio/dio.dart';

class EditRuleScreen extends StatefulWidget {
  final Map<String, dynamic> ruleData;
  
  const EditRuleScreen({Key? key, required this.ruleData}) : super(key: key);

  @override
  State<EditRuleScreen> createState() => _EditRuleScreenState();
}

class _EditRuleScreenState extends State<EditRuleScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController ruleTitleController = TextEditingController();
  final TextEditingController serviceCodeController = TextEditingController();
  final AuthService _authService = Get.find<AuthService>();
  late final RulesService _rulesService;
  final ApiService _apiService = ApiService();
  
  
  String? selectedCourierId;
  String? selectedPickupId;
  String? selectedStatus;
  String? selectedServiceCode;
  
  // Helper function to get service display name
  String _getServiceDisplayName(String? serviceCode) {
    if (serviceCode == null) return '';
    final service = serviceCodes.firstWhere(
      (item) => item['service_code'] == serviceCode,
      orElse: () => {'service_code': serviceCode, 'service_name': serviceCode},
    );
    return service['service_name']?.toString() ?? service['service_code']?.toString() ?? serviceCode;
  }
  
  
  List<Map<String, dynamic>> couriers = [];
  List<String> courierAccounts = []; 
  List<Map<String, dynamic>> courierAccountsWithIds = []; 
  List<Map<String, dynamic>> pickups = [];
  List<Map<String, dynamic>> serviceCodes = []; // Changed to store both code and name
  final List<String> statusOptions = ['0', '1'];

  bool isLoading = false;
  bool isLoadingData = true;
  bool isLoadingPickup = false;
  bool isLoadingServiceCodes = false;

  @override
  void initState() {
    super.initState();
    _rulesService = RulesService(_authService);
    _apiService.init();
    _loadDropdownData();
  }

  Future<void> _loadDropdownData() async {
    try {
      setState(() {
        isLoadingData = true;
      });

      
      final acno = _authService.getCurrentAcno();
      if (acno == null) {
        customSnackBar('Error', 'Account number not found');
        return;
      }

      
      await _loadCouriers(acno);
      
      
      _populateFormData();
      
    } catch (e) {
      customSnackBar('Error', 'Failed to load dropdown data: ${e.toString()}');
    } finally {
      setState(() {
        isLoadingData = false;
      });
    }
  }

  Future<void> _loadCouriers(String acno) async {
    try {
      
      final courierService = CourierService();
      couriers = await courierService.getCouriers(acno);
      
      
      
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
      
      courierAccounts = courierNames;
      courierAccountsWithIds = couriersWithIds;
      
      
      
      
      if (courierAccounts.isEmpty) {
        courierAccounts = ['Default Courier'];
        courierAccountsWithIds = [
          {'id': '1', 'courier_name': 'Default Courier', 'display_name': 'Default Courier'},
        ];
      }
    } catch (e) {
      print('Error loading couriers using CourierService.getCouriers: $e');
      courierAccounts = ['Default Courier'];
      courierAccountsWithIds = [
        {'id': '1', 'courier_name': 'Default Courier', 'display_name': 'Default Courier'},
      ];
    }
  }

  Future<void> _fetchPickupLocations({int? courierId, String? customerCourierIdOverride, String? expectedPickupId, String? expectedPickupName}) async {
    setState(() { isLoadingPickup = true; });
    try {
      final acno = _authService.getCurrentAcno();
      if (acno == null) {
        setState(() {
          pickups = [];
          isLoadingPickup = false;
        });
        return;
      }
      
      
      String? customerCourierId = customerCourierIdOverride;
      if (customerCourierId == null && courierId != null) {
        Map<String, dynamic> courierData = {};
        try {
          courierData = courierAccountsWithIds.firstWhere(
            (c) => int.tryParse(c['courier_id']?.toString() ?? '') == courierId ||
                   int.tryParse(c['id']?.toString() ?? '') == courierId,
          );
        } catch (e) {
          
        }
        customerCourierId = courierData['id']?.toString();
      }
      

      final dio = Dio();
      final response = await dio.post(
        ApiConfig.getEndpointUrl(ApiConfig.pickupShowEndpoint),
        data: {
          "acno": acno,
          // Server expects courier_id to be platform courier id, ensure it is an int
          "courier_id": courierId ?? 1,
          // Server expects account/customer courier id here, ensure it is an int too
          "customer_courier_id": int.tryParse(customerCourierId ?? widget.ruleData['customer_courier_id']?.toString() ?? '55') ?? 55,
        },
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      
      
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        List<Map<String, dynamic>> pickupLocationsList = [];
        
        if (data is Map && data['payload'] is List) {
          pickupLocationsList = (data['payload'] as List).map((e) => {
            'id': e['id']?.toString() ?? '',
            'pickuplocation_name': e['pickuplocation_name']?.toString() ?? '',
          }).toList();
        } else if (data is Map && data['pickuplocation'] is List) {
          pickupLocationsList = (data['pickuplocation'] as List).map((e) => {
            'id': e['id']?.toString() ?? '',
            'pickuplocation_name': e['pickuplocation_name']?.toString() ?? '',
          }).toList();
        }
        
        setState(() {
          pickups = pickupLocationsList;
          if (pickups.isEmpty) {
            pickups = [{'id': '1', 'pickuplocation_name': 'Default Pickup'}];
          }
          
          bool matched = false;
          // If server returned exactly one pickup, prefer that id directly
          if (!matched && pickups.length == 1) {
            final only = pickups.first;
            if ((expectedPickupId != null && only['id']?.toString() == expectedPickupId) ||
                (expectedPickupName != null && (only['pickuplocation_name']?.toString() ?? '') == expectedPickupName)) {
              selectedPickupId = only['id']?.toString();
              matched = true;
              
            }
          }
          if (expectedPickupId != null) {
            

            if (pickups.any((e) => e['id']?.toString() == expectedPickupId)) {
              selectedPickupId = expectedPickupId;
              matched = true;
              
            }
          }
          if (!matched && expectedPickupName != null && expectedPickupName.isNotEmpty) {
           
            final byName = pickups.firstWhere(
              (e) => (e['pickuplocation_name']?.toString() ?? '').trim().toLowerCase() == expectedPickupName.trim().toLowerCase(),
              orElse: () => {},
            );
            if (byName.isNotEmpty) {
              selectedPickupId = byName['id']?.toString();
              matched = true;
              
            }
          }
          if (!matched) {
            
            if (pickups.isNotEmpty) {
              selectedPickupId = pickups.first['id']?.toString();

            }
          }
          
          isLoadingPickup = false;
        });
      } else {
        setState(() {
          pickups = [{'id': '1', 'pickuplocation_name': 'Default Pickup'}];
          isLoadingPickup = false;
        });
      }
    } catch (e) {
      print('Error fetching pickup locations: $e');
      setState(() {
        pickups = [{'id': '1', 'pickuplocation_name': 'Default Pickup'}];
        isLoadingPickup = false;
      });
    }
  }

  Future<void> _fetchServiceCodes({int? courierId, String? expectedServiceCode}) async {
    setState(() { isLoadingServiceCodes = true; });
    try {
      final acno = _authService.getCurrentAcno();
      if (acno == null) {
        setState(() {
          serviceCodes = [];
          selectedServiceCode = null;
          isLoadingServiceCodes = false;
        });
        return;
      }
      
      if (courierId == null) {
        setState(() {
          serviceCodes = [];
          selectedServiceCode = null;
          isLoadingServiceCodes = false;
        });
        return;
      }
      
      
      String? customerCourierId;
      Map<String, dynamic> courierData = {};
      try {
        courierData = courierAccountsWithIds.firstWhere(
          (c) => int.tryParse(c['courier_id']?.toString() ?? '') == courierId ||
                 int.tryParse(c['id']?.toString() ?? '') == courierId,
        );
      } catch (e) {
        
      }
      customerCourierId = courierData['id']?.toString();
      

      final dio = Dio();
      final response = await dio.post(
        ApiConfig.getEndpointUrl(ApiConfig.orderGetServiceCodeEndpoint),
        data: {
          "acno": acno,
          "courier_id": courierId,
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
              'service_name': e['service_name']?.toString() ?? '',
            }));
          } else {
            codes = List<Map<String, dynamic>>.from(rawList.map((e) => {
              'service_code': e.toString(),
              'service_name': '',
            }));
          }
        } else if (data is Map && data['payload'] is List) {
          final rawList = data['payload'];
          if (rawList.isNotEmpty && rawList.first is Map && rawList.first.containsKey('service_code')) {
            codes = List<Map<String, dynamic>>.from(rawList.map((e) => {
              'service_code': e['service_code']?.toString() ?? '',
              'service_name': e['service_name']?.toString() ?? '',
            }));
          } else {
            codes = List<Map<String, dynamic>>.from(rawList.map((e) => {
              'service_code': e.toString(),
              'service_name': '',
            }));
          }
        }
        
        setState(() {
          serviceCodes = codes;
          
          
          if (expectedServiceCode != null && serviceCodes.any((item) => item['service_code'] == expectedServiceCode)) {
            selectedServiceCode = expectedServiceCode;
            
          } else if (expectedServiceCode != null) {
            
            selectedServiceCode = expectedServiceCode;
           
          } else if (!serviceCodes.any((item) => item['service_code'] == selectedServiceCode)) {
            selectedServiceCode = null;
            
          }
          
          isLoadingServiceCodes = false;
        });
      } else {
        setState(() {
          serviceCodes = [];
          selectedServiceCode = null;
          isLoadingServiceCodes = false;
        });
      }
    } catch (e) {
      print('Error fetching service codes: $e');
      setState(() {
        serviceCodes = [];
        selectedServiceCode = null;
        isLoadingServiceCodes = false;
      });
    }
  }

  void _populateFormData() {
    
    ruleTitleController.text = widget.ruleData['rule_title'] ?? widget.ruleData['rule_name'] ?? '';
    
    
    final courierId = widget.ruleData['courier_id']?.toString();
    final customerCourierId = widget.ruleData['customer_courier_id']?.toString();
    final pickupId = widget.ruleData['pickup_id']?.toString();
    final status = widget.ruleData['status']?.toString();
    final serviceCode = widget.ruleData['service_code']?.toString();
    
   
    
    
    
    if (customerCourierId != null) {
     
      
      
      Map<String, dynamic> courierData = {};
      try {
        courierData = courierAccountsWithIds.firstWhere(
          (courier) {
            
            final accountIdFromData = courier['id']?.toString() ?? '';
            bool matchByAccountId = accountIdFromData == customerCourierId;
            
 
            
            return matchByAccountId;
          },
        );
      } catch (e) {
        
        print('DEBUG: No courier match found, using empty map');
      }
      
      if (courierData.isNotEmpty) {
        selectedCourierId = courierData['display_name']?.toString();
        
        
        
        
        final courierIdForApi = courierData['courier_id']?.toString() ?? courierId ?? '1';
        final courierIdInt = int.tryParse(courierIdForApi) ?? 1;
       
        _fetchPickupLocations(
          courierId: courierIdInt,
          customerCourierIdOverride: courierData['id']?.toString() ?? customerCourierId,
          expectedPickupId: pickupId,
          expectedPickupName: widget.ruleData['pickuplocation_name']?.toString(),
        );
        _fetchServiceCodes(courierId: courierIdInt, expectedServiceCode: serviceCode);
      } else {
       
        
        
        
        final ruleData = widget.ruleData;
        final courierName = ruleData['courier_name']?.toString() ?? 'Account ID: $customerCourierId';
        selectedCourierId = courierName;
       
        
        
        if (serviceCode != null && serviceCode.isNotEmpty) {
          selectedServiceCode = serviceCode;

        }

        // Ensure pickup locations are still fetched so we can resolve pickuplocation_name from pickup_id
        final fallbackCourierIdForApi = courierId ?? '1';
        final fallbackCourierIdInt = int.tryParse(fallbackCourierIdForApi) ?? 1;
        final customerCourierIdForApi = customerCourierId ?? widget.ruleData['customer_courier_id']?.toString();
        final expectedPickupName = widget.ruleData['pickuplocation_name']?.toString();
        _fetchPickupLocations(
          courierId: fallbackCourierIdInt,
          customerCourierIdOverride: customerCourierIdForApi,
          expectedPickupId: pickupId,
          expectedPickupName: expectedPickupName,
        );
      }
      
      
      setState(() {});
    }
    
    if (status != null && statusOptions.contains(status)) {
      selectedStatus = status;
      
    }
    
    
    
    if (selectedServiceCode == null && serviceCode != null && serviceCode.isNotEmpty) {
      selectedServiceCode = serviceCode;
     
    }
    
    
    
    if (selectedPickupId == null && pickupId != null && pickupId.isNotEmpty) {
      selectedPickupId = pickupId;
      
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
        shadowColor: Colors.white,
        foregroundColor: Colors.black,
        surfaceTintColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Edit Rule',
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
      body: isLoadingData 
        ? const Center(
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF007AFF)),
            ),
          )
        : Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12),
            child: Form(
              key: _formKey,
              child: ListView(
                children: [
                  
                  Container(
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
                        const Text(
                          'Rule ID: ',
                          style: TextStyle(
                            fontFamily: 'SF Pro Display',
                            fontWeight: FontWeight.w500,
                            fontSize: 15,
                            color: Colors.black,
                          ),
                        ),
                        Text(
                          widget.ruleData['id']?.toString() ?? 'N/A',
                          style: const TextStyle(
                            fontFamily: 'SF Pro Display',
                            fontWeight: FontWeight.w400,
                            fontSize: 15,
                            color: Colors.black,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  
                  TextFormField(
                    controller: ruleTitleController,
                    decoration: _inputDecoration('Rule Title'),
                    validator: (val) => val == null || val.isEmpty ? 'Enter rule title' : null,
                  ),
                  const SizedBox(height: 16),
                  
                  
                  _customSingleSelectField(
                    context: context,
                    title: 'Courier ID',
                    items: courierAccounts,
                    selectedItem: selectedCourierId,
                    onConfirm: (val) {
                      setState(() {
                        selectedCourierId = val;
                        selectedPickupId = null;
                        selectedServiceCode = null;
                      });
                      
                      
                      if (val != null) {
                        Map<String, dynamic> selectedCourier = {};
                        try {
                          selectedCourier = courierAccountsWithIds.firstWhere(
                            (c) => c['display_name']?.toString() == val,
                          );
                        } catch (e) {
                          
                        }
                        
                        if (selectedCourier.isNotEmpty) {
                          final courierIdInt = int.tryParse(selectedCourier['courier_id']?.toString() ?? selectedCourier['id']?.toString() ?? '1') ?? 1;
                          final customerCourierIdStr = selectedCourier['id']?.toString();
                          _fetchPickupLocations(courierId: courierIdInt, customerCourierIdOverride: customerCourierIdStr);
                          _fetchServiceCodes(courierId: courierIdInt);
                        }
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  
                  
                  
                  Builder(
                    builder: (context) {

                      return _customSingleSelectField(
                    context: context,
                    title: 'Pickup',
                    items: pickups.map((e) => e['pickuplocation_name']?.toString() ?? '').toList(),
                    selectedItem: pickups.isNotEmpty && selectedPickupId != null 
                        ? (() {
                            try {
                              final pickup = pickups.firstWhere(
                                (e) => e['id']?.toString() == selectedPickupId,
                              );
                              final pickupName = pickup['pickuplocation_name']?.toString();

                              return pickupName;
                            } catch (e) {
                              print('DEBUG: Pickup dropdown - no pickup found for selectedPickupId: $selectedPickupId');
                              return null;
                            }
                          })()
                        : null,
                    onConfirm: (val) {
                      if (val != null) {
                        Map<String, dynamic> pickup = {};
                        try {
                          pickup = pickups.firstWhere(
                            (e) => e['pickuplocation_name']?.toString() == val,
                          );
                        } catch (e) {
                          
                        }
                        setState(() => selectedPickupId = pickup['id']?.toString());
                      }
                    },
                    isLoading: isLoadingPickup,
                  );
                    },
                  ),
                  const SizedBox(height: 16),
                  
                  
                  _customSingleSelectField(
                    context: context,
                    title: 'Select Service',
                    items: serviceCodes.isNotEmpty 
                        ? serviceCodes.map((item) => item['service_name']?.toString() ?? item['service_code']?.toString() ?? '').toList().cast<String>()
                        : <String>[],
                    selectedItem: selectedServiceCode != null ? _getServiceDisplayName(selectedServiceCode) : null,
                    onConfirm: (val) {
                      if (val != null) {
                        final selectedService = serviceCodes.firstWhere(
                          (item) => item['service_name'] == val || item['service_code'] == val,
                          orElse: () => {'service_code': val, 'service_name': val},
                        );
                        setState(() => selectedServiceCode = selectedService['service_code']);
                      }
                    },
                    isLoading: isLoadingServiceCodes,
                  ),
                  const SizedBox(height: 16),
                  
                  
                  _customSingleSelectField(
                    context: context,
                    title: 'Status',
                    items: ['Inactive', 'Active'],
                    selectedItem: selectedStatus != null 
                        ? (selectedStatus == '0' ? 'Inactive' : 'Active')
                        : null,
                    onConfirm: (val) {
                      setState(() {
                        selectedStatus = val == 'Active' ? '1' : '0';
                      });
                    },
                  ),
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
                      onPressed: isLoading ? null : _updateRule,
                      child: isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Text('Update Rule', style: TextStyle(fontSize: 18, color: Colors.white)),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
      bottomNavigationBar: const AppBottomBar(selectedIndex: 2),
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
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }

  Widget _customSingleSelectField({
    required BuildContext context,
    required String title,
    required List<String> items,
    required String? selectedItem,
    required void Function(String?) onConfirm,
    bool isLoading = false,
  }) {
    return GestureDetector(
      onTap: isLoading ? null : () async {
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
                isLoading ? 'Loading...' : (selectedItem ?? title),
                style: GoogleFonts.poppins(
                  fontSize: 15, 
                  color: selectedItem == null ? Colors.grey : Colors.black
                ),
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

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
      ),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF007AFF), width: 2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
      ),
    );
  }

  Future<void> _updateRule() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        isLoading = true;
      });
      
      try {
        final ruleId = int.tryParse(widget.ruleData['id']?.toString() ?? '') ?? 0;
        if (ruleId == 0) {
          customSnackBar('Error', 'Invalid rule ID');
          return;
        }

        
        String actualCourierId = '1'; 
        if (selectedCourierId != null) {
          Map<String, dynamic> selectedCourier = {};
          try {
            selectedCourier = courierAccountsWithIds.firstWhere(
              (c) => c['display_name']?.toString() == selectedCourierId,
            );
          } catch (e) {
            
          }
          
          if (selectedCourier.isNotEmpty) {
            
            actualCourierId = selectedCourier['courier_id']?.toString() ?? selectedCourier['id']?.toString() ?? '1';
          } else {
            
            if (selectedCourierId!.startsWith('Courier ID: ')) {
              actualCourierId = selectedCourierId!.substring('Courier ID: '.length);
            } else {
              
              actualCourierId = widget.ruleData['courier_id']?.toString() ?? '1';
            }
          }
        }

        
        String customerCourierId = '55'; 
        if (selectedCourierId != null) {
          Map<String, dynamic> selectedCourier = {};
          try {
            selectedCourier = courierAccountsWithIds.firstWhere(
              (c) => c['display_name']?.toString() == selectedCourierId,
            );
          } catch (e) {
            
          }
          
          if (selectedCourier.isNotEmpty) {
            
            customerCourierId = selectedCourier['id']?.toString() ?? '55';
          } else {
            
            customerCourierId = widget.ruleData['customer_courier_id']?.toString() ?? '55';
          }
        }

        final success = await _rulesService.updateRule(
          ruleId: ruleId,
          ruleTitle: ruleTitleController.text.trim(),
          courierId: int.tryParse(actualCourierId) ?? 1,
          customerCourierId: int.tryParse(customerCourierId) ?? 55,
          pickupId: int.tryParse(selectedPickupId ?? '1') ?? 1,
          serviceCode: selectedServiceCode ?? '',
          status: int.tryParse(selectedStatus ?? '1') ?? 1,
        );
        
        if (success) {
          customSnackBar('Success', 'Rule updated successfully!');
          Navigator.of(context).pop(true);
        } else {
          customSnackBar('Error', _rulesService.errorMessage.value);
        }
      } catch (e) {
        customSnackBar('Error', 'Failed to update rule: ${e.toString()}');
      } finally {
        setState(() {
          isLoading = false;
        });
      }
    }
  }
}


class _CustomSingleSelectDialog extends StatefulWidget {
  final List<String> items;
  final String? initialValue;
  final void Function(String?) onConfirm;
  final String title;

  const _CustomSingleSelectDialog({
    required this.items,
    required this.initialValue,
    required this.onConfirm,
    required this.title,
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
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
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
        ],
      ),
    );
  }
} 