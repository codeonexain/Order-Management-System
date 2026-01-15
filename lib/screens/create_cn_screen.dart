import 'package:flutter/material.dart';
import 'order_list_screen.dart';
import '../utils/Layout/app_bottom_bar.dart';
import '../services/auth_service.dart';
import '../services/cities_service.dart';
import '../widgets/connectivity_wrapper.dart';
import 'package:get/get.dart';
import 'package:dio/dio.dart';
import '../services/courier_service.dart';
import '../models/courier_account.dart';
import '../utils/custom_snackbar.dart';
import '../config/api_config.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';


const Color kBlue = Color(0xFF007AFF);

class _SearchDialog extends StatefulWidget {
  final String title;
  final List<String> options;
  final String? selectedValue;
  final ValueChanged<String> onSelected;

  const _SearchDialog({
    Key? key,
    required this.title,
    required this.options,
    required this.selectedValue,
    required this.onSelected,
  }) : super(key: key);

  @override
  State<_SearchDialog> createState() => _SearchDialogState();
}

class _SearchDialogState extends State<_SearchDialog> {
  late List<String> _filteredOptions;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _filteredOptions = widget.options;
    if (widget.options.length > 2) {
      _searchController.addListener(() {
        setState(() {
          final query = _searchController.text.toLowerCase();
          _filteredOptions = widget.options.where((option) => option.toLowerCase().contains(query)).toList();
        });
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
                        Text(widget.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black)),
                        if (widget.options.length > 2) ...[
                          const SizedBox(height: 12),
                          TextField(
                            controller: _searchController,
                            decoration: InputDecoration(
                              hintText: 'Search',
                              prefixIcon: const Icon(Icons.search_rounded, color: Colors.grey),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey, width: 2)),
                              contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 250,
                          child: _filteredOptions.isEmpty
                              ? const Center(child: Text('No options found.', style: TextStyle(color: Colors.grey)))
                              : ListView.separated(
                                  itemCount: _filteredOptions.length,
                                  separatorBuilder: (_, __) => Container(
                                    height: 1,
                                    color: Colors.grey.withOpacity(0.2),
                                    margin: const EdgeInsets.symmetric(horizontal: 8),
                                  ),
                                  itemBuilder: (context, i) {
                                    final option = _filteredOptions[i];
                                    final isSelected = option == widget.selectedValue;
                                    return ListTile(
                                      title: Text(option, style: TextStyle(color: isSelected ? Colors.black : Colors.black, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                                      selected: isSelected,
                                      selectedTileColor: Colors.grey.withOpacity(0.08),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      onTap: () {
                                        widget.onSelected(option);
                                        Navigator.of(context).pop();
                                      },
                                      trailing: isSelected ? const Icon(Icons.check_circle, color: Colors.black) : null,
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

Widget SearchableField({
  required BuildContext context,
  required String label,
  required String? value,
  required List<String> options,
  required ValueChanged<String> onSelected,
}) {
  return Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 0),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      boxShadow: [
        BoxShadow(
          color: Colors.grey.withOpacity(0.08),
          blurRadius: 8,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: InkWell(
      onTap: () async {
        final selected = await showModalBottomSheet<String>(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (context) => _SearchDialog(
            title: label,
            options: options,
            selectedValue: value,
            onSelected: onSelected,
          ),
        );
        if (selected != null) {
          onSelected(selected);
        }
      },
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                (value == null || value.isEmpty) ? label : value,
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  color: (value == null || value.isEmpty) ? const Color(0xFF6B6B6B) : Colors.black,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
          ],
        ),
      ),
    ),
  );
}

class _SingleSelectDialog extends StatefulWidget {
  final List<String> items;
  final String? initialValue;
  final String title;

  const _SingleSelectDialog({Key? key, required this.items, required this.initialValue, required this.title}) : super(key: key);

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
                           child: filteredItems.isEmpty
                               ? const Center(child: Text('No data', style: TextStyle(color: Colors.grey)))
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
                                         // No side/border for selected state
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

class CreateCnScreen extends StatefulWidget {
  final List<dynamic> orders;
  const CreateCnScreen({Key? key, required this.orders}) : super(key: key);

  @override
  State<CreateCnScreen> createState() => _CreateCnScreenState();
}

class _CreateCnScreenState extends State<CreateCnScreen> {
  
  String? selectedAccount = null; 
  String? selectedType = 'Parcel';
  String? selectedFragile = null; 
  String? selectedCourier = null; 
  String? selectedCity = null; 
  String? selectedInsurance = null; 
  List<String> cityList = [];
  bool _isLoadingCities = false;
  final AuthService _authService = Get.find<AuthService>();
  List<CourierAccount> _accounts = [];
  bool _isLoadingAccounts = false;
  final CourierService _courierService = CourierService();

  
  String fragileRequire = ''; 
  String insuranceRequire = ''; 
  String parcelType = ''; 
  bool isSubmitting = false;

  
  List<String> pickupOptions = [];
  String? selectedPickup = null; 
  bool _isLoadingPickup = false;
  String? selectedCityDropdown = null; 
  
  
  List<Map<String, dynamic>> pickupLocationsWithIds = [];
  List<Map<String, dynamic>> citiesWithIds = [];

  
  List<Map<String, dynamic>> serviceCodes = [];
  Map<String, dynamic>? selectedServiceCode;
  bool _isLoadingServiceCodes = false;

  
  int? selectedPickupLocationId;

  bool _isInitialLoading = true;
  int _loadingCount = 0;

  // OEX customer couriers
  List<Map<String, dynamic>> oexCustomerCouriers = [];
  String? selectedOexCustomerCourier;
  bool _isLoadingOexCouriers = false;
  bool _showOexField = false;

  
  bool _showValidationErrors = false;
  Map<String, bool> _fieldErrors = {
    'account': false,
    'pickup': false,
    'serviceCode': false,
    'fragile': false,
    'insurance': false,
    'parcelType': false,
    'city': false,
  };

  @override
  void initState() {
    super.initState();
    _startInitialLoad();
  }

  void _startInitialLoad() async {
    setState(() {
      _isInitialLoading = true;
      _loadingCount = 4; 
    });
    await Future.wait([
      _fetchAccountsWrapper(),
      _fetchCitiesWrapper(),
      _fetchServiceCodesWrapper(),
      _fetchPickupLocationsWrapper(),
    ]);
    setState(() {
      _isInitialLoading = false;
    });
  }

  Future<void> _fetchAccountsWrapper() async {
    await _fetchAccounts();
    setState(() { _loadingCount--; });
  }
  Future<void> _fetchCitiesWrapper() async {
    await _fetchCities();
    setState(() { _loadingCount--; });
  }
  Future<void> _fetchServiceCodesWrapper() async {
    await _fetchServiceCodes();
    setState(() { _loadingCount--; });
  }
  Future<void> _fetchPickupLocationsWrapper() async {
    await _fetchPickupLocations();
    setState(() { _loadingCount--; });
  }

  Future<void> _fetchCities() async {
    setState(() { _isLoadingCities = true; });
    try {
      
      String? destinationCityFromOrder;
      if (widget.orders.isNotEmpty) {
        destinationCityFromOrder = widget.orders.first['destination_city']?.toString();
        
      }

      
      final cachedCities = CitiesService.getCachedCities();
      if (cachedCities != null && cachedCities.isNotEmpty) {
        List<String> cities = [];
        List<Map<String, dynamic>> cityObjs = List<Map<String, dynamic>>.from(cachedCities);
        cities = cachedCities.map<String>((c) => c['name']?.toString() ?? '').where((c) => c.isNotEmpty).toList();
        setState(() {
          cityList = cities;
          citiesWithIds = cityObjs.map((c) => {
            'name': c['name']?.toString() ?? '',
            'id': int.tryParse(c['id']?.toString() ?? '0') ?? 0,
          }).where((c) => c['id'] != 0).toList();
          
          
          if (destinationCityFromOrder != null && cityList.contains(destinationCityFromOrder)) {
            selectedCityDropdown = destinationCityFromOrder;
          } else if (cityList.isNotEmpty && (selectedCityDropdown == null || !cityList.contains(selectedCityDropdown))) {
            selectedCityDropdown = cityList.first;
          }
          _isLoadingCities = false;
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
        } else if (data is Map && data['payload'] is List) {
          cityObjs = List<Map<String, dynamic>>.from(data['payload']);
          cities = (data['payload'] as List)
              .map<String>((c) => c['city_name']?.toString() ?? '')
              .where((c) => c.isNotEmpty)
              .toList();
        }
        setState(() {
          cityList = cities;
          citiesWithIds = cityObjs.map((c) => {
            'name': c['city_name']?.toString() ?? '',
            'id': int.tryParse(c['city_id']?.toString() ?? '0') ?? 0,
          }).where((c) => c['id'] != 0).toList();
          
          
          if (destinationCityFromOrder != null && cityList.contains(destinationCityFromOrder)) {
            selectedCityDropdown = destinationCityFromOrder;
          } else if (cityList.isNotEmpty && (selectedCityDropdown == null || !cityList.contains(selectedCityDropdown))) {
            selectedCityDropdown = cityList.first;
          }
          _isLoadingCities = false;
        });
      } else {
        setState(() {
          cityList = [];
          selectedCityDropdown = null;
          _isLoadingCities = false;
        });
      }
    } catch (e) {
      setState(() {
        cityList = [];
        selectedCityDropdown = null;
        _isLoadingCities = false;
      });
    }
  }

  Future<void> _fetchAccounts() async {
    setState(() { _isLoadingAccounts = true; });
    try {
      final acno = _authService.getCurrentAcno();
      if (acno == null || acno.isEmpty) {
        setState(() { _isLoadingAccounts = false; });
        return;
      }
      final accounts = await _courierService.getCourierAccounts(acno);
      setState(() {
        _accounts = accounts;
        
        if (_accounts.any((a) => _accountDropdownValue(a) == selectedAccount)) {
          
        } else {
          selectedAccount = null;
        }
        _isLoadingAccounts = false;
      });
    } catch (e) {
      setState(() { _isLoadingAccounts = false; });
    }
  }

  Future<void> _fetchOexCustomerCouriers(String acno, String courierId, String customerCourierId) async {
    setState(() { _isLoadingOexCouriers = true; });
    try {
      final dio = Dio();
      final response = await dio.post(
        ApiConfig.getEndpointUrl(ApiConfig.oexCustomerCouriersEndpoint),
        data: {
          'acno': acno,
          'courier_id': courierId,
          'customer_courier_id': customerCourierId,
        },
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        List<dynamic> couriersList = [];
        
        if (data is List) {
          couriersList = data;
        } else if (data is Map && data['data'] != null) {
          couriersList = data['data'] is List ? data['data'] : [];
        } else if (data is Map && data['payload'] != null) {
          couriersList = data['payload'] is List ? data['payload'] : [];
        }
        
        setState(() {
          oexCustomerCouriers = couriersList.map((e) => {
            'id': e['id']?.toString() ?? '',
            'courier_id': e['courier_id']?.toString() ?? '',
            'name': e['name']?.toString() ?? e['courier_name']?.toString() ?? '',
          }).where((e) => e['name']!.isNotEmpty).toList();
          _isLoadingOexCouriers = false;
        });
      } else {
        setState(() {
          oexCustomerCouriers = [];
          _isLoadingOexCouriers = false;
        });
      }
    } catch (e) {
      print('Error fetching OEX customer couriers: $e');
      setState(() {
        oexCustomerCouriers = [];
        _isLoadingOexCouriers = false;
      });
    }
  }

  Future<void> _fetchServiceCodes() async {
    setState(() { _isLoadingServiceCodes = true; });
    try {
      final user = _authService.currentUser.value;
      final acno = user?.acno ?? widget.orders.first['acno'] ?? '';
      
      
      String? courierId;
      String? customerCourierId;
      String? oexCustomerCourierId;
      
      print('DEBUG _fetchServiceCodes: selectedAccount = $selectedAccount');
      if (selectedAccount != null && selectedAccount != 'Select Your Account' && selectedAccount != 'Select your Account') {
        try {
          print('DEBUG _fetchServiceCodes: Account is selected, searching in _accounts');
          CourierAccount selectedAccountObj = _accounts.firstWhere(
            (account) => _accountDropdownValue(account) == selectedAccount,
            orElse: () => throw Exception('Account not found in _accounts list'),
          );
          print('DEBUG _fetchServiceCodes: Found account object');
          courierId = selectedAccountObj.courierId;
          customerCourierId = selectedAccountObj.id;
          print('DEBUG _fetchServiceCodes: courierId = $courierId, customerCourierId = $customerCourierId');
          
          // Check if OEX is enabled
          final isOexEnabled = selectedAccountObj.isOexCondition == '1';
          if (isOexEnabled) {
            print('DEBUG _fetchServiceCodes: OEX is enabled');
            print('DEBUG _fetchServiceCodes: selectedOexCustomerCourier = $selectedOexCustomerCourier');
            print('DEBUG _fetchServiceCodes: oexCustomerCouriers list = $oexCustomerCouriers');
            // If OEX is enabled, require OEX customer courier selection
            if (selectedOexCustomerCourier == null || selectedOexCustomerCourier!.isEmpty) {
              print('DEBUG _fetchServiceCodes: No OEX courier selected, returning early');
              setState(() {
                serviceCodes = [];
                selectedServiceCode = null;
                _isLoadingServiceCodes = false;
              });
              return;
            }
            // Get the OEX customer courier ID
            Map<String, dynamic>? oexCourier;
            for (final courier in oexCustomerCouriers) {
              if (courier['name'] == selectedOexCustomerCourier) {
                oexCourier = courier;
                break;
              }
            }
            if (oexCourier == null) {
              print('DEBUG _fetchServiceCodes: No matching OEX courier found, returning early');
              setState(() {
                serviceCodes = [];
                selectedServiceCode = null;
                _isLoadingServiceCodes = false;
              });
              return;
            }
            print('DEBUG _fetchServiceCodes: Found OEX courier = $oexCourier');
            oexCustomerCourierId = oexCourier['id']?.toString();
            print('DEBUG _fetchServiceCodes: oexCustomerCourierId = $oexCustomerCourierId');
            
            if (oexCustomerCourierId == null || oexCustomerCourierId.isEmpty) {
              print('DEBUG _fetchServiceCodes: OEX courier ID is null/empty, returning early');
              setState(() {
                serviceCodes = [];
                selectedServiceCode = null;
                _isLoadingServiceCodes = false;
              });
              return;
            }
            print('DEBUG _fetchServiceCodes: OEX courier ID is valid, continuing...');
          }
        } catch (e) {
          print('DEBUG _fetchServiceCodes: Exception in account parsing = $e');
          setState(() {
            serviceCodes = [];
            selectedServiceCode = null;
            _isLoadingServiceCodes = false;
          });
          return;
        }
      } else {
        print('DEBUG _fetchServiceCodes: No account selected, returning early');
        setState(() {
          serviceCodes = [];
          selectedServiceCode = null;
          _isLoadingServiceCodes = false;
        });
        return;
      }
      
      print('DEBUG _fetchServiceCodes: Before null check - courierId = $courierId, customerCourierId = $customerCourierId');
      if (courierId == null || customerCourierId == null) {
        print('DEBUG _fetchServiceCodes: Courier or customer courier ID is null, returning early');
        setState(() {
          serviceCodes = [];
          selectedServiceCode = null;
          _isLoadingServiceCodes = false;
        });
        return;
      }
      
      final dio = Dio();
      final requestBody = {
        "acno": acno,
        "courier_id": int.tryParse(courierId) ?? 1,
        "customer_courier_id": int.tryParse(customerCourierId) ?? 55,
      };
      
      // Add OEX customer courier ID if available (use courier_id for service code API)
      if (oexCustomerCourierId != null && oexCustomerCourierId.isNotEmpty) {
        Map<String, dynamic>? oexCourier;
        for (final courier in oexCustomerCouriers) {
          if (courier['id']?.toString() == oexCustomerCourierId) {
            oexCourier = courier;
            break;
          }
        }
        final courierIdValue = oexCourier?['courier_id']?.toString();
        print('DEBUG _fetchServiceCodes: OEX courier for API = $oexCourier, courierIdValue = $courierIdValue');
        if (courierIdValue != null && courierIdValue.isNotEmpty) {
          requestBody['oex_customer_courier_id'] = int.tryParse(courierIdValue) ?? 1;
        }
      }
      
      print('DEBUG _fetchServiceCodes: Final request body = $requestBody');
      final response = await dio.post(
        ApiConfig.getEndpointUrl(ApiConfig.orderGetServiceCodeEndpoint),
        data: requestBody,
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      print('DEBUG _fetchServiceCodes: Response status code = ${response.statusCode}');
      print('DEBUG _fetchServiceCodes: Response data = ${response.data}');
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        List<Map<String, dynamic>> codes = [];
        print('DEBUG _fetchServiceCodes: data type = ${data.runtimeType}');
        print('DEBUG _fetchServiceCodes: data keys = ${data is Map ? data.keys.toList() : "not a map"}');
        if (data is Map && data['service_code'] is List) {
          print('DEBUG _fetchServiceCodes: Using data["service_code"] branch');
          final rawList = data['service_code'];
          print('DEBUG _fetchServiceCodes: rawList length = ${rawList.length}');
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
          print('DEBUG _fetchServiceCodes: Using data["payload"] branch');
          final rawList = data['payload'];
          print('DEBUG _fetchServiceCodes: rawList length = ${rawList.length}');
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
        print('DEBUG _fetchServiceCodes: Final codes list = $codes');
        print('DEBUG _fetchServiceCodes: codes.length = ${codes.length}');
        setState(() {
          serviceCodes = codes;
          
          if (selectedServiceCode != null && !serviceCodes.any((e) => e['service_code'] == selectedServiceCode!['service_code'])) {
            selectedServiceCode = null;
          }
          _isLoadingServiceCodes = false;
        });
        print('DEBUG _fetchServiceCodes: serviceCodes after setState = $serviceCodes');
        print('DEBUG _fetchServiceCodes: _isLoadingServiceCodes after setState = $_isLoadingServiceCodes');
      } else {
        print('DEBUG _fetchServiceCodes: Response check failed - status: ${response.statusCode}, data null: ${response.data == null}');
        setState(() {
          serviceCodes = [];
          selectedServiceCode = null;
          _isLoadingServiceCodes = false;
        });
      }
    } catch (e) {
      print('DEBUG _fetchServiceCodes: Exception caught = $e');
      setState(() {
        serviceCodes = [];
        selectedServiceCode = null;
        _isLoadingServiceCodes = false;
      });
    }
  }

  Future<void> _fetchPickupLocations({int? courierId, int? customerCourierId}) async {
    setState(() { _isLoadingPickup = true; });
    try {
      final user = _authService.currentUser.value;
      final acno = user?.acno ?? widget.orders.first['acno'] ?? '';

      final dio = Dio();
      final response = await dio.post(
        ApiConfig.getEndpointUrl(ApiConfig.pickupShowEndpoint),
        data: {
          "acno": acno,
          "courier_id": courierId ?? 1,
          "customer_courier_id": customerCourierId ?? 55,
        },
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
     
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        List<String> pickups = [];
        List<Map<String, dynamic>> pickupLocationsWithIdsList = [];
        if (data is Map && data['pickuplocation'] is List) {
          
          pickups = List<String>.from(data['pickuplocation'].map((e) => e['pickuplocation_name'].toString()));
          pickupLocationsWithIdsList = List<Map<String, dynamic>>.from(data['pickuplocation'].map((e) => {
            'name': e['pickuplocation_name']?.toString() ?? '',
            'id': int.tryParse(e['id']?.toString() ?? '0') ?? 0,
          }).where((p) => p['id'] != 0).toList());
          
        } else if (data is Map && data['payload'] is List) {
          
          pickups = List<String>.from(data['payload'].map((e) => e['pickuplocation_name'].toString()));
          pickupLocationsWithIdsList = List<Map<String, dynamic>>.from(data['payload'].map((e) => {
            'name': e['pickuplocation_name']?.toString() ?? '',
            'id': int.tryParse(e['id']?.toString() ?? '0') ?? 0,
          }).where((p) => p['id'] != 0).toList());
          
        }
        setState(() {
          pickupOptions = pickups;
          pickupLocationsWithIds = pickupLocationsWithIdsList;
          
          if (!pickupOptions.contains(selectedPickup)) {
            selectedPickup = null;
            selectedPickupLocationId = null;
          }
          _isLoadingPickup = false;
        });
      } else {
        
        setState(() {
          pickupOptions = [];
          selectedPickup = null;
          selectedPickupLocationId = null;
          _isLoadingPickup = false;
        });
      }
    } catch (e) {
      print('Error fetching pickup locations: $e');
      setState(() {
        pickupOptions = [];
        selectedPickup = null;
        selectedPickupLocationId = null;
        _isLoadingPickup = false;
      });
    }
  }

  String _accountDropdownValue(CourierAccount account) {
    return '${account.accountTitle} (${account.courierName})';
  }

  
  bool _validateFields() {
    setState(() {
      _fieldErrors['account'] = selectedAccount == null || selectedAccount == 'Select your Account';
      _fieldErrors['pickup'] = selectedPickup == null || selectedPickup!.isEmpty;
              _fieldErrors['serviceCode'] = selectedServiceCode == null;
      _fieldErrors['fragile'] = fragileRequire.isEmpty;
      _fieldErrors['insurance'] = insuranceRequire.isEmpty;
      _fieldErrors['parcelType'] = parcelType.isEmpty;
      _fieldErrors['city'] = selectedCityDropdown == null || selectedCityDropdown!.isEmpty;
      _showValidationErrors = true;
    });

    return !_fieldErrors.values.any((error) => error);
  }

  
  void _clearFieldError(String fieldName) {
    if (_showValidationErrors && _fieldErrors[fieldName] == true) {
      setState(() {
        _fieldErrors[fieldName] = false;
      });
    }
  }

  Future<void> _showCitySearchDialog() async {
    if (_isLoadingCities) return;
    
    
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => _CitySearchDialog(
        cities: cityList,
        initialCity: selectedCityDropdown,
      ),
    );
    if (selected != null) {
      setState(() {
        selectedCityDropdown = selected;
      });
    }
  }

  void _showCnSuccessSheet(BuildContext context, List<String> cnList) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.4,
          minChildSize: 0.2,
          maxChildSize: 0.8,
          builder: (context, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check_circle, color: Colors.green, size: 48),
                  const SizedBox(height: 16),
                  const Text('CNs Created', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView.builder(
                      controller: scrollController,
                      itemCount: cnList.length,
                      itemBuilder: (context, i) => ListTile(
                        leading: const Icon(Icons.local_shipping, color: Colors.blue),
                        title: Text('CN: ${cnList[i]}'),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Close'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showCnStatusDialog(BuildContext context, List<Map<String, String>> cnStatusList, [List<Map<String, dynamic>>? fullPayload]) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('CN Creation Status', textAlign: TextAlign.center),
          content: SizedBox(
            width: 340,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (fullPayload != null && fullPayload.isNotEmpty)
                    ...[for (int i = 0; i < fullPayload.length; i++) ...[
                        if (i != 0) const Divider(color: Color(0xFF000000), thickness: 2.0, height: 16.0),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Text(
                                    'Order ID: '
                                    + (fullPayload[i]['order_id']?.toString() ?? '-'),
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(width: 16),
                                  Icon(
                                    (fullPayload[i]['consigment_no'] != null && fullPayload[i]['consigment_no'].toString().isNotEmpty)
                                        ? Icons.check_circle
                                        : Icons.error,
                                    color: (fullPayload[i]['consigment_no'] != null && fullPayload[i]['consigment_no'].toString().isNotEmpty)
                                        ? Colors.green
                                        : Colors.red,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    (fullPayload[i]['consigment_no'] != null && fullPayload[i]['consigment_no'].toString().isNotEmpty)
                                        ? 'Success'
                                        : 'Failed',
                                    style: TextStyle(
                                      color: (fullPayload[i]['consigment_no'] != null && fullPayload[i]['consigment_no'].toString().isNotEmpty)
                                          ? Colors.green
                                          : Colors.red,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ...fullPayload[i].entries.where((entry) => entry.key.toLowerCase() != 'order_id').map((entry) {
                                final isRemarks = entry.key.toLowerCase() == 'remarks';
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 2),
                                      child: isRemarks
                                          ? Text('${entry.key}: ${entry.value}', style: const TextStyle(fontWeight: FontWeight.bold))
                                          : Row(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text('${entry.key}: ', style: const TextStyle(fontWeight: FontWeight.bold)),
                                                Expanded(child: Text('${entry.value}')),
                                              ],
                                            ),
                                    ),
                                  ],
                                );
                              }),
                            ],
                          ),
                        ),
                      ]],
                  if (fullPayload == null || fullPayload.isEmpty)
                    ...[for (int i = 0; i < cnStatusList.length; i++) ...[
                      if (i != 0) const Divider(color: Color(0xFF000000), thickness: 2.0, height: 16.0),
                      ListTile(
                        leading: Icon(
                          cnStatusList[i]['status'] == 'success' ? Icons.check_circle : Icons.error,
                          color: cnStatusList[i]['status'] == 'success' ? Colors.green : Colors.red,
                        ),
                        title: Text('Order: [${'cnStatusList[i][\'order_id\'] ?? \'-\''}]'),
                        subtitle: Text('CN: ${cnStatusList[i]['cn'] ?? '-'}'),
                        trailing: Text(
                          cnStatusList[i]['status'] == 'success' ? 'Success' : 'Failed',
                          style: TextStyle(
                            color: cnStatusList[i]['status'] == 'success' ? Colors.green : Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ]],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  
  Future<void> _refreshOrderListInBackground() async {
    try {
      
      final acno = _authService.getCurrentAcno();
      
      if (acno?.isEmpty ?? true) {
        
        return;
      }

      
      final dio = Dio();
      final response = await dio.post(
        ApiConfig.getEndpointUrl(ApiConfig.orderIndexEndpoint),
        data: {
          "acno": acno,
          "start_limit": 1,
          "end_limit": 15,
          "start_date": DateTime.now().subtract(const Duration(days: 30)).toIso8601String().split('T')[0],
          "end_date": DateTime.now().toIso8601String().split('T')[0],
        },
        options: Options(headers: {'Content-Type': 'application/json'}),
      );

      if (response.statusCode == 200) {
        
      } else {
      
      }
    } catch (e) {
      print('CN Creation: Error refreshing order list in background: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isInitialLoading) {
      
      return ConnectivityWrapper(
        showOfflineUI: true,
        child: const Scaffold(
          backgroundColor: Colors.white,
          body: Center(
            child: CircularProgressIndicator(
              color:Color(0xFF007AFF), 
              strokeWidth: 4,
            ),
          ),
        ),
      );
    }
    return ConnectivityWrapper(
      showOfflineUI: true,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          
          foregroundColor: Colors.black,
          surfaceTintColor: Colors.white,
          title: const Text(
            'Create CN',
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
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: AnimationLimiter(
            child: ListView(
              children: AnimationConfiguration.toStaggeredList(
                duration: const Duration(milliseconds: 500),
                childAnimationBuilder: (widget) => SlideAnimation(
                  verticalOffset: 50.0,
                  child: FadeInAnimation(
                    child: widget,
                  ),
                ),
                children: [
                  
                  GestureDetector(
                    onTap: () async {
                      _clearFieldError('account');
                      final options = _accounts.map((a) => _accountDropdownValue(a)).toList();
                      final result = await showModalBottomSheet<String>(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (ctx) => _SingleSelectDialog(
                          items: options,
                          initialValue: selectedAccount,
                          title: 'Select Account',
                        ),
                      );
                      if (result != null) {
                        setState(() => selectedAccount = result);
                        if (result != null && result != 'Select your Account') {
                          final selectedAccountObj = _accounts.firstWhere(
                            (account) => _accountDropdownValue(account) == result,
                          );
                          final courierId = int.tryParse(selectedAccountObj.courierId) ?? 1;
                          final customerCourierId = int.tryParse(selectedAccountObj.id) ?? 55;
                          
                          // Check if OEX condition is enabled
                          final isOexEnabled = selectedAccountObj.isOexCondition == '1';
                          print('DEBUG: isOexCondition value: ${selectedAccountObj.isOexCondition}, isOexEnabled: $isOexEnabled');
                          setState(() {
                            _showOexField = isOexEnabled;
                            selectedOexCustomerCourier = null;
                            oexCustomerCouriers = [];
                            // Clear service codes if OEX is enabled (will be fetched after OEX courier selection)
                            if (isOexEnabled) {
                              serviceCodes = [];
                              selectedServiceCode = null;
                            }
                          });
                          
                          // Fetch OEX customer couriers if enabled
                          if (isOexEnabled) {
                            final user = _authService.currentUser.value;
                            final acno = user?.acno ?? widget.orders.first['acno'] ?? '';
                            _fetchOexCustomerCouriers(acno, selectedAccountObj.courierId, selectedAccountObj.id);
                          }
                          
                          _fetchPickupLocations(courierId: courierId, customerCourierId: customerCourierId);
                          
                          // Only fetch service codes if OEX is not enabled
                          // For OEX accounts, service codes will be fetched after selecting OEX customer courier
                          if (!isOexEnabled) {
                            _fetchServiceCodes();
                          }
                        }
                      }
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _showValidationErrors && _fieldErrors['account']!
                              ? Colors.red
                              : const Color(0xFFE5E5EA),
                          width: _showValidationErrors && _fieldErrors['account']! ? 1.5 : 1,
                        ),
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
                              (selectedAccount == null || selectedAccount!.isEmpty)
                                  ? 'Select Account'
                                  : selectedAccount!,
                              style: TextStyle(
                                fontSize: 15,
                                color: (selectedAccount == null || selectedAccount!.isEmpty || selectedAccount == 'Select your Account')
                                    ? Colors.black
                                    : Colors.black,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                        ],
                      ),
                    ),
                  ),
                  
                  // OEX Customer Courier field (conditionally shown)
                  if (_showOexField)
                    GestureDetector(
                      onTap: (oexCustomerCouriers.isEmpty || _isLoadingOexCouriers)
                          ? null
                          : () async {
                              final options = oexCustomerCouriers.map((e) => e['name'] as String).toList();
                              if (options.isEmpty) {
                                customSnackBar('Info', 'No OEX customer couriers available');
                                return;
                              }
                              final result = await showModalBottomSheet<String>(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: Colors.transparent,
                                builder: (ctx) => _SingleSelectDialog(
                                  items: options,
                                  initialValue: selectedOexCustomerCourier,
                                  title: 'Select OEX Customer Courier',
                                ),
                              );
                              if (result != null) {
                                setState(() {
                                  selectedOexCustomerCourier = result;
                                });
                                // Fetch service codes after OEX courier selection
                                await _fetchServiceCodes();
                              }
                            },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                (selectedOexCustomerCourier == null || selectedOexCustomerCourier!.isEmpty)
                                    ? 'Select OEX Customer Courier'
                                    : selectedOexCustomerCourier!,
                                style: TextStyle(
                                  fontSize: 15,
                                  color: (selectedOexCustomerCourier == null || selectedOexCustomerCourier!.isEmpty)
                                      ? Colors.black
                                      : Colors.black,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (_isLoadingOexCouriers)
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
                              color: (oexCustomerCouriers.isEmpty || _isLoadingOexCouriers)
                                  ? Colors.grey
                                  : Color(0xFF222222),
                            ),
                          ],
                        ),
                      ),
                    ),
                  
                  GestureDetector(
                    onTap: (selectedAccount == null || selectedAccount == 'Select your Account') ? null : () async {
                      _clearFieldError('pickup');
                      final options = pickupOptions.isNotEmpty ? pickupOptions : ['Pickup 1', 'Hazari'];
                      final result = await showModalBottomSheet<String>(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (ctx) => _PickupSelectDialog(
                          items: options,
                          initialValue: selectedPickup,
                          title: 'Pickup',
                          isLoading: _isLoadingPickup,
                        ),
                      );
                      if (result != null) {
                        setState(() => selectedPickup = result);
                        Map<String, dynamic>? pickupLocation;
                        for (final location in pickupLocationsWithIds) {
                          final name = location['name']?.toString().trim() ?? '';
                          if (name == result.trim()) {
                            pickupLocation = location;
                            break;
                          }
                        }
                        selectedPickupLocationId = int.tryParse(pickupLocation?['id']?.toString() ?? '0') ?? 0;
                      }
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _showValidationErrors && _fieldErrors['pickup']!
                              ? Colors.red
                              : const Color(0xFFE5E5EA),
                          width: _showValidationErrors && _fieldErrors['pickup']! ? 1.5 : 1,
                        ),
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
                              (selectedAccount == null || selectedAccount == 'Select your Account')
                                  ? 'Pickup'
                                  : (selectedPickup == null || selectedPickup!.isEmpty)
                                      ? 'Pickup'
                                      : selectedPickup!,
                              style: TextStyle(
                                fontSize: 15,
                                color: (selectedAccount == null || selectedAccount == 'Select your Account')
                                    ? Colors.black
                                    : (selectedPickup == null || selectedPickup!.isEmpty)
                                        ? Colors.black
                                        : Colors.black,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (_isLoadingPickup)
                            Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF007AFF)),
                              ),
                            ),
                          Icon(Icons.keyboard_arrow_down_rounded, color: (selectedAccount == null || selectedAccount == 'Select your Account') ? Colors.grey : Color(0xFF222222)),
                        ],
                      ),
                    ),
                  ),
                  
                  Column(
                    children: [
                      
                      
                      GestureDetector(
                        onTap: (serviceCodes.isEmpty || _isLoadingServiceCodes)
                            ? null
                            : () async {
                                _clearFieldError('serviceCode');
                                final options = serviceCodes
                                    .map((e) => (e['service_name']?.toString() ?? e['service_code']?.toString() ?? ''))
                                    .map((s) => s.trim())
                                    .where((s) => s.isNotEmpty)
                                    .toList();
                                if (options.isEmpty) {
                                  await showModalBottomSheet<void>(
                                    context: context,
                                    backgroundColor: Colors.transparent,
                                    builder: (ctx) => _SingleSelectDialog(
                                      items: const [],
                                      initialValue: null,
                                      title: 'Service Code',
                                    ),
                                  );
                                  return;
                                }
                                final result = await showModalBottomSheet<String>(
                                  context: context,
                                  isScrollControlled: true,
                                  backgroundColor: Colors.transparent,
                                  builder: (ctx) => _SingleSelectDialog(
                                    items: options,
                                    initialValue: selectedServiceCode?['service_name']?.toString() ?? selectedServiceCode?['service_code']?.toString(),
                                    title: 'Service Code',
                                  ),
                                );
                                if (result != null) {
                                  Map<String, dynamic>? matched;
                                  for (final code in serviceCodes) {
                                    final nameOrCode = (code['service_name']?.toString() ?? code['service_code']?.toString() ?? '').trim();
                                    if (nameOrCode == result) {
                                      matched = code;
                                      break;
                                    }
                                  }
                                  matched ??= {
                                    'service_code': result,
                                    'service_name': result,
                                  };
                                  setState(() => selectedServiceCode = matched);
                                }
                              },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _showValidationErrors && _fieldErrors['serviceCode']!
                                  ? Colors.red
                                  : const Color(0xFFE5E5EA),
                              width: _showValidationErrors && _fieldErrors['serviceCode']! ? 1.5 : 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.withOpacity(0.08),
                                blurRadius: 8,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  (selectedServiceCode == null)
                                      ? 'Service Code'
                                      : selectedServiceCode!['service_name'] ?? selectedServiceCode!['service_code'] ?? 'Service Code',
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: (selectedServiceCode == null)
                                        ? Colors.black
                                        : Colors.black,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (_isLoadingServiceCodes)
                                Padding(
                                  padding: const EdgeInsets.only(left: 8),
                                  child: SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF007AFF)),
                                  ),
                                ),
                              Icon(Icons.keyboard_arrow_down_rounded, color: (selectedServiceCode == null) ? Colors.grey : Color(0xFF222222)),
                            ],
                          ),
                        ),
                      ),
                      
                      GestureDetector(
                        onTap: () async {
                          _clearFieldError('fragile');
                          final options = ['Yes', 'No'];
                          final result = await showModalBottomSheet<String>(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (ctx) => _SingleSelectDialog(
                              items: options,
                              initialValue: fragileRequire == 'Y' ? 'Yes' : fragileRequire == 'N' ? 'No' : null,
                              title: 'Fragile',
                            ),
                          );
                          if (result != null) {
                            setState(() => fragileRequire = result == 'Yes' ? 'Y' : result == 'No' ? 'N' : '');
                          }
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _showValidationErrors && _fieldErrors['fragile']!
                                  ? Colors.red
                                  : const Color(0xFFE5E5EA),
                              width: _showValidationErrors && _fieldErrors['fragile']! ? 1.5 : 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.withOpacity(0.08),
                                blurRadius: 8,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  fragileRequire.isEmpty ? 'Fragile' : (fragileRequire == 'Y' ? 'Yes' : 'No'),
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: fragileRequire.isEmpty ? Colors.black : Colors.black,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Icon(Icons.keyboard_arrow_down_rounded, color: fragileRequire.isEmpty ? Colors.grey : Color(0xFF222222)),
                            ],
                          ),
                        ),
                      ),
                      
                      GestureDetector(
                        onTap: () async {
                          _clearFieldError('insurance');
                          final options = ['Yes', 'No'];
                          final result = await showModalBottomSheet<String>(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (ctx) => _SingleSelectDialog(
                              items: options,
                              initialValue: insuranceRequire == 'Y' ? 'Yes' : insuranceRequire == 'N' ? 'No' : null,
                              title: 'Insurance',
                            ),
                          );
                          if (result != null) {
                            setState(() => insuranceRequire = result == 'Yes' ? 'Y' : result == 'No' ? 'N' : '');
                          }
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _showValidationErrors && _fieldErrors['insurance']!
                                  ? Colors.red
                                  : const Color(0xFFE5E5EA),
                              width: _showValidationErrors && _fieldErrors['insurance']! ? 1.5 : 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.withOpacity(0.08),
                                blurRadius: 8,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  insuranceRequire.isEmpty ? 'Insurance' : (insuranceRequire == 'Y' ? 'Yes' : 'No'),
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: insuranceRequire.isEmpty ? Colors.black : Colors.black,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Icon(Icons.keyboard_arrow_down_rounded, color: insuranceRequire.isEmpty ? Colors.grey : Color(0xFF222222)),
                            ],
                          ),
                        ),
                      ),
                      
                      GestureDetector(
                        onTap: () async {
                          _clearFieldError('parcelType');
                          final options = ['Parcel', 'Document'];
                          final result = await showModalBottomSheet<String>(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (ctx) => _SingleSelectDialog(
                              items: options,
                              initialValue: parcelType.isEmpty ? null : parcelType,
                              title: 'Parcel Type',
                            ),
                          );
                          if (result != null) {
                            setState(() => parcelType = result);
                          }
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _showValidationErrors && _fieldErrors['parcelType']!
                                  ? Colors.red
                                  : const Color(0xFFE5E5EA),
                              width: _showValidationErrors && _fieldErrors['parcelType']! ? 1.5 : 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.withOpacity(0.08),
                                blurRadius: 8,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  parcelType.isEmpty ? 'Parcel Type' : parcelType,
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: parcelType.isEmpty ? Colors.black : Colors.black,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Icon(Icons.keyboard_arrow_down_rounded, color: parcelType.isEmpty ? Colors.grey : Color(0xFF222222)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  if (widget.orders.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Text(
                      'Selected Orders',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 12),
                      ...widget.orders.map((order) => Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F5F7),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.08),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Text('Order ID', style: TextStyle(fontWeight: FontWeight.w700)),
                                  const SizedBox(width: 8),
                                  Text(order['id']?.toString() ?? '', style: TextStyle(fontWeight: FontWeight.w400)),
                                ],
                              ),
                              GestureDetector(
                                onTap: () {
                                  setState(() {
                                    widget.orders.remove(order);
                                  });
                                  if (widget.orders.isEmpty) {
                                    Navigator.of(context).pop(true);
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFF3B30).withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: SvgPicture.asset(
                                    'assets/Delete.svg',
                                    width: 20,
                                    height: 20,
                                    color: const Color(0xFFFF3B30),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          _summaryRow('Name', order['consignee_name'] ?? ''),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              children: [
                                const Text('Destination City', style: TextStyle(fontWeight: FontWeight.w700)),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _isLoadingCities
                                      ? const Center(child: SizedBox(height: 24, width: 24, child: CircularProgressIndicator(strokeWidth: 2)))
                                      : GestureDetector(
                                          onTap: () async {
                                            _clearFieldError('city');
                                            if (_isLoadingCities) return;
                                            final selected = await showModalBottomSheet<String>(
                                              context: context,
                                              isScrollControlled: true,
                                              backgroundColor: Colors.transparent,
                                              builder: (context) => _CitySearchDialog(
                                                cities: cityList,
                                                initialCity: selectedCityDropdown,
                                              ),
                                            );
                                            if (selected != null) {
                                              setState(() {
                                                selectedCityDropdown = selected;
                                              });
                                            }
                                          },
                                          child: Container(
                                            margin: const EdgeInsets.only(bottom: 8),
                                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius: BorderRadius.circular(14),
                                              border: Border.all(
                                                color: _showValidationErrors && _fieldErrors['city']!
                                                    ? Colors.red
                                                    : const Color(0xFFE5E5EA),
                                                width: _showValidationErrors && _fieldErrors['city']! ? 1.5 : 1,
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.grey.withOpacity(0.08),
                                                  blurRadius: 8,
                                                  offset: Offset(0, 2),
                                                ),
                                              ],
                                            ),
                                            child: Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    (selectedCityDropdown == null || selectedCityDropdown == '' || selectedCityDropdown == 'Select City')
                                                        ? 'Select City'
                                                        : selectedCityDropdown!,
                                                    style: TextStyle(
                                                      fontSize: 15,
                                                      color: (selectedCityDropdown == null || selectedCityDropdown == '' || selectedCityDropdown == 'Select City')
                                                          ? Colors.black
                                                          : Colors.black,
                                                    ),
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                Icon(Icons.keyboard_arrow_down_rounded, color: (selectedCityDropdown == null || selectedCityDropdown == '' || selectedCityDropdown == 'Select City') ? Colors.grey : Color(0xFF222222)),
                                              ],
                                            ),
                                          ),
                                        ),
                                ),
                              ],
                            ),
                          ),
                          _summaryRow('Weight', order['weight']?.toString() ?? ''),
                          const SizedBox(height: 6),
                        ],
                      ),
                    )).toList(),
                  ],
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: isSubmitting ? null : () async {
                        
                        if (!_validateFields() || widget.orders.isEmpty) {
                          customSnackBar('Error', 'Please fill all required fields');
                          return;
                        }
                        setState(() { isSubmitting = true; });
                        
                        try {
                          final user = _authService.currentUser.value;
                          final acno = user?.acno ?? '';
                          final userId = int.tryParse(user?.userId?.toString() ?? '0') ?? 0;
                          final customerId = int.tryParse(user?.customerId?.toString() ?? '0') ?? 0;
                          final order = widget.orders.first;
                          
                          
                          int courierId = 1;
                          int customerCourierId = 55;
                          
                          if (selectedAccount != null && selectedAccount != 'Select your Account') {
                            try {
                              final selectedAccountObj = _accounts.firstWhere(
                                (account) => _accountDropdownValue(account) == selectedAccount,
                              );
                              courierId = int.tryParse(selectedAccountObj.courierId) ?? 1;
                              customerCourierId = int.tryParse(selectedAccountObj.id) ?? 55;
                            } catch (e) {
                              if (_accounts.isNotEmpty) {
                                courierId = int.tryParse(_accounts.first.courierId) ?? 1;
                                customerCourierId = int.tryParse(_accounts.first.id) ?? 55;
                              }
                            }
                          }
                          
                          
                          final serviceCode = selectedServiceCode?['service_code'] ?? '';
                          
                          
                          final fragileRequireValue = this.fragileRequire == 'Y' ? 'Y' : 'N';
                          final insuranceRequireValue = this.insuranceRequire == 'Y' ? 'Y' : 'N';
                          
                          
                          final parcelTypeValue = this.parcelType == 'Parcel' ? 'P' : 'D';
                          
                          
                          final pickupLocationIdInt = selectedPickupLocationId ?? 0;
                          
                          
                          final orderId = int.tryParse(order?['id']?.toString() ?? order?['order_id']?.toString() ?? '0') ?? 0;
                          
                          
                          int destinationCityId = 655; 
                          if (selectedCityDropdown != null && selectedCityDropdown!.isNotEmpty) {
                            Map<String, dynamic>? cityMatch;
                            for (final city in citiesWithIds) {
                              if (city['name'] == selectedCityDropdown) {
                                cityMatch = city;
                                break;
                              }
                            }
                            destinationCityId = (cityMatch?['id'] as int?) ?? 655;
                          }
                          
                          
                          final detailEntries = widget.orders.map((order) => {
                            "order_id": int.tryParse(order?['id']?.toString() ?? order?['order_id']?.toString() ?? '0') ?? 0,
                            "destination_city_id": destinationCityId,
                          }).toList();
                          
                          final body = {
                            "acno": acno,
                            "user_id": userId,
                            "customer_id": customerId,
                            "courier_id": courierId,
                            "customer_courier_id": customerCourierId,
                            "service_code": serviceCode,
                            "fragile_require": fragileRequireValue,
                            "insurance_require": insuranceRequireValue,
                            "insurance_value": 0,
                            "parcel_type": parcelTypeValue,
                            "pickup_location_id": pickupLocationIdInt,
                            "detail": detailEntries
                          };

                          // Add oex_customer_courier parameter only if OEX is enabled
                          if (_showOexField && selectedOexCustomerCourier != null && selectedOexCustomerCourier!.isNotEmpty) {
                            Map<String, dynamic>? oexCourier;
                            for (final courier in oexCustomerCouriers) {
                              if (courier['name'] == selectedOexCustomerCourier) {
                                oexCourier = courier;
                                break;
                              }
                            }
                            final oexCustomerCourierId = oexCourier?['id']?.toString();
                            if (oexCustomerCourierId != null && oexCustomerCourierId.isNotEmpty) {
                              // Pass as string as required by API
                              body['oex_customer_courier'] = oexCustomerCourierId;
                            }
                          }
                          
                          print('DEBUG shipmentCreate body (after OEX): $body');
                          
                          
                          
                          final dio = Dio();
                          final response = await dio.post(
                            ApiConfig.getEndpointUrl(ApiConfig.shipmentCreateEndpoint),
                            data: body,
                            options: Options(headers: {'Content-Type': 'application/json'}),
                          );
                          
                          
                          
                          if (response.data['is_shipment'] == '1') {
                            customSnackBar('Error', 'Consignment no already generated. Please try another cn');
                          }
                          
                          if (response.statusCode == 200 && (response.data['status'] == 1 || response.data['success'] == true)) {
                            
                            final List<Map<String, dynamic>> fullPayload = response.data['payload'] is List
                                ? List<Map<String, dynamic>>.from(response.data['payload'])
                                : [];
                            
                            
                            final Set<String> successOrderIds = fullPayload
                                .where((item) => (item['cnno'] != null && item['cnno'].toString().isNotEmpty))
                                .map((item) => item['order_id']?.toString() ?? '')
                                .where((id) => id.isNotEmpty)
                                .toSet();
                            
                            final List<Map<String, dynamic>> dialogList = widget.orders.map((order) {
                              final orderId = order['id']?.toString() ?? order['order_id']?.toString() ?? '';
                              Map<String, dynamic>? payloadItem;
                              for (final item in fullPayload) {
                                if ((item['order_id']?.toString() ?? '') == orderId) {
                                  payloadItem = item;
                                  break;
                                }
                              }
                              payloadItem ??= <String, dynamic>{};
                              return {
                                'order_id': orderId,
                                ...payloadItem,
                                'status': (payloadItem['cnno'] != null && payloadItem['cnno'].toString().isNotEmpty)
                                    ? 'success'
                                    : 'failed',
                              };
                            }).toList();
                            
                            
                            setState(() { isSubmitting = false; });
                            
                            
                            await showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (context) => _CnStatusDialog(
                                dialogList: dialogList,
                                onClose: () {
                                  
                                  setState(() {
                                    widget.orders.removeWhere((order) {
                                      final orderId = order['id']?.toString() ?? order['order_id']?.toString() ?? '';
                                      return successOrderIds.contains(orderId);
                                    });
                                  });
                                  
                                  
                                  _refreshOrderListInBackground();
                                  
                                  
                                  final allSucceeded = widget.orders.isEmpty;
                                  if (allSucceeded) {
                                    
                                    setState(() {
                                      selectedAccount = null;
                                      selectedType = 'Parcel';
                                      selectedFragile = null;
                                      selectedCourier = null;
                                      selectedCity = null;
                                      selectedInsurance = null;
                                      cityList = [];
                                      fragileRequire = '';
                                      insuranceRequire = '';
                                      parcelType = '';
                                      pickupOptions = [];
                                      selectedPickup = null;
                                      _isLoadingPickup = false;
                                      selectedCityDropdown = null;
                                      pickupLocationsWithIds = [];
                                      citiesWithIds = [];
                                      serviceCodes = [];
                                      selectedServiceCode = null;
                                      _isLoadingServiceCodes = false;
                                      selectedPickupLocationId = null;
                                    });
                                    Navigator.of(context).pop(true);
                                  }
                                  
                                },
                              ),
                            );
                          } else {
                            
                          }
                        } catch (e) {
                          print('Error creating shipment: $e');
                          
                        } finally {
                          setState(() { isSubmitting = false; });
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF007AFF),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: isSubmitting
                          ? Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: const [
                                SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    color: Color(0xFF007AFF),
                                    strokeWidth: 2.5,
                                  ),
                                ),
                                SizedBox(width: 12),
                                Text('Creating CN...', style: TextStyle(fontSize: 18, color: Colors.white)),
                              ],
                            )
                          : const Text('Create CN', style: TextStyle(fontSize: 18, color: Colors.white)),
                    ),
                  ),
                  
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        floatingActionButton: MediaQuery.of(context).viewInsets.bottom == 0
            ? const LayoutFAB(
                from: 'create_cn',
                useNavigatorRemoveUntil: true,
                horizontalOffset: 8.0,
              )
            : null,
        bottomNavigationBar: const AppBottomBar(selectedIndex: 1),
      ),
    );
  }

  Widget _dropdown(String label, String? value, List<String> items, ValueChanged<String?> onChanged, {bool dense = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey[300]!, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.08),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: DropdownButtonFormField<String>(
        value: value,
        items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
        onChanged: onChanged,
        decoration: InputDecoration(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey, width: 2)),
          isDense: dense,
          contentPadding: EdgeInsets.symmetric(vertical: dense ? 8 : 14, horizontal: 12),
        ),
        style: const TextStyle(fontSize: 15, color: Colors.black),
        icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(width: 8),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w400)),
        ],
      ),
    );
  }
}

class _CnSuccessBottomSheet extends StatelessWidget {
  const _CnSuccessBottomSheet({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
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
                color: const Color(0xFFE6F0FF),
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(32),
              child: const Icon(Icons.check_rounded, color: Color(0xFF007AFF), size: 64),
            ),
            const SizedBox(height: 24),
            const Text(
              'Success!',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 22, color: Colors.black),
            ),
            const SizedBox(height: 8),
            const Text(
              'CN are successfully generated',
              style: TextStyle(fontWeight: FontWeight.w400, fontSize: 15, color: Color(0xFF8E8E93)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const OrderListScreen()),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF007AFF),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text('Ok', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15, color: Colors.white)),
              ),
            ),
          ],
        ),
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
                            prefixIcon: const Icon(Icons.search_rounded, color: Colors.black),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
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

class _CnStatusDialog extends StatelessWidget {
  final List<Map<String, dynamic>> dialogList;
  final Function()? onClose;
  const _CnStatusDialog({Key? key, required this.dialogList, this.onClose}) : super(key: key);

  @override
  Widget build(BuildContext context) {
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
          
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'CN Creation Status',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () {
                    Navigator.of(context).pop();
                    onClose?.call();
                  },
                ),
              ],
            ),
          ),
          
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: dialogList.map((item) {
                  final cn = item['cnno']?.toString() ?? '';
                  final isBooked = cn.isNotEmpty;
                  final statusText = isBooked ? 'Success' : 'Failed';
                  final statusColor = isBooked ? const Color(0xFF4CAF50) : const Color(0xFFF44336);
                  
                  
                  final remarks = _formatApiResponse(item);
                  
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Text('Order ID: ', style: TextStyle(fontWeight: FontWeight.bold)),
                                        Text(item['order_id']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.w400)),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        const Text('CN: ', style: TextStyle(fontWeight: FontWeight.bold)),
                                        Text(cn.isNotEmpty ? cn : '-', style: const TextStyle(fontWeight: FontWeight.w400)),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                decoration: BoxDecoration(
                                  color: statusColor,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  statusText,
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          
                          const Text('Remarks:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          const SizedBox(height: 4),
                          Text(
                            remarks,
                            style: const TextStyle(
                              fontSize: 12,
                              fontFamily: 'monospace',
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    
                
                  );
                }).toList(),
              ),
            ),
          ),
          
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  String _formatApiResponse(Map<String, dynamic> item) {
    
    final message = item['message']?.toString() ?? '';
    final error = item['error']?.toString() ?? '';
    final remarks = item['remarks']?.toString() ?? '';
    
    
    String text = '';
    if (message.isNotEmpty) text = message;
    else if (error.isNotEmpty) text = error;
    else if (remarks.isNotEmpty) text = remarks;
    else return 'No message available';
    
    
    text = text.trim();
    if (text.isNotEmpty) {
      
      text = text[0].toUpperCase() + text.substring(1);
      
      
      text = text.replaceAll(RegExp(r'[,\s]*$'), '');
      
      
      if (!text.endsWith('.') && !text.endsWith('!') && !text.endsWith('?')) {
        text += '.';
      }
    }
    
    return text;
  }
} 

class _PickupSelectDialog extends StatefulWidget {
  final List<String> items;
  final String? initialValue;
  final String title;
  final bool isLoading;

  const _PickupSelectDialog({Key? key, required this.items, required this.initialValue, required this.title, this.isLoading = false}) : super(key: key);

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