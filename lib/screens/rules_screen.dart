import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/transition.dart';
import '../utils/Layout/app_bottom_bar.dart';
import '../services/rules_service.dart';
import '../services/auth_service.dart';
import '../services/courier_service.dart';
import '../services/connectivity_service.dart';
import '../widgets/connectivity_wrapper.dart';
import 'create_rule_screen.dart';
import 'edit_rule_screen.dart';
import '../widgets/courier_logo_widget.dart';
import '../utils/custom_snackbar.dart';
import 'create_order.dart';
import 'order_list_screen.dart';
import 'report.dart' as report;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:dio/dio.dart';
import '../config/api_config.dart';

class RulesScreen extends StatefulWidget {
  const RulesScreen({Key? key}) : super(key: key);

  @override
  State<RulesScreen> createState() => _RulesScreenState();
}

class _RulesScreenState extends State<RulesScreen> with WidgetsBindingObserver {
  late RulesService _rulesService;
  String? _acno;
  
  
  String? _searchQuery;
  List<Map<String, dynamic>> _filteredRules = [];
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  
  bool isLoading = false;
  bool _needsRefresh = false;

  
  static Map<String, dynamic>? _lastParams;
  static List<Map<String, dynamic>>? _cachedRules;
  
  
  static List<Map<String, dynamic>>? _cachedCourierAccounts;
  static String? _cachedCourierAccountsAcno;
  
  // Service code mapping cache
  static Map<String, String>? _cachedServiceCodeNames;
  static String? _cachedServiceCodeNamesAcno;

  
  static void clearAllRulesCaches() {
    _lastParams = null;
    _cachedRules = null;
    _cachedCourierAccounts = null;
    _cachedCourierAccountsAcno = null;
    _cachedServiceCodeNames = null;
    _cachedServiceCodeNamesAcno = null;
  }

  // Clear only rules cache to force refresh after deletion
  static void clearRulesCache() {
    _lastParams = null;
    _cachedRules = null;
  }

  @override
  void initState() {
    super.initState();
    
    // Add lifecycle observer
    WidgetsBinding.instance.addObserver(this);
    
    _filteredRules = [];
    _initializeService();
    _searchController.addListener(_onSearchChanged);
    _searchFocusNode.addListener(() {
      if (!_searchFocusNode.hasFocus) {
        
        setState(() {});
      }
    });
    
    final args = Get.arguments;
    if (args != null && args['message'] != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        customSnackBar('Success', args['message']);
      });
    }

    // Check if we need to refresh when coming back to this screen
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndRefreshIfNeeded();
    });


  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    
    // Check if we need to refresh when screen comes into focus
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndRefreshIfNeeded();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      // Refresh data when app is resumed to ensure cache is up to date
      clearRulesCache();
      _loadRules(force: true);
    }
  }

  // Method to refresh data when screen is focused again
  void _refreshOnFocus() {
    // Clear cache and refresh data to ensure we have the latest count
    clearRulesCache();
    _loadRules(force: true);
  }

  // Check if refresh is needed when screen comes into focus
  void _checkAndRefreshIfNeeded() {
    if (_needsRefresh) {
      _needsRefresh = false;
      _loadRules(force: true);
    }
  }

  @override
  void dispose() {
    // Remove lifecycle observer
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      _searchQuery = _searchController.text;
      _applySearch();
    });
  }

  void _initializeService() {
    try {
      _rulesService = Get.find<RulesService>();
    } catch (e) {
      
      _rulesService = Get.put(RulesService(Get.find<AuthService>()), permanent: true);
    }
    _restoreOrFetchRules();
  }

  
  void _restoreOrFetchRules() async {
    final acno = _acno ?? await _getAcno();
    if (acno == null) {
      await _loadAcnoAndFetchRules();
      return;
    }
    
    final params = {
      'acno': acno,
    };
    
    // Check if we need to refresh due to rule deletion or navigation back
    if (_needsRefresh) {
      _needsRefresh = false;
      clearRulesCache(); // Clear cache to ensure fresh data
      await _loadRules(force: true);
      return;
    }
    
    if (_lastParams != null && _cachedRules != null && _lastParams.toString() == params.toString()) {
      setState(() {
        _rulesService.rules.value = List<Map<String, dynamic>>.from(_cachedRules!);
        _applySearch();
      });
      return;
    }
    await _loadRules(force: true);
  }

  Future<String?> _getAcno() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('acno');
    } catch (e) {
      print('RulesScreen: Error getting acno: $e');
      return null;
    }
  }

  Future<void> _loadAcnoAndFetchRules() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _acno = prefs.getString('acno');
      
      if (_acno != null) {
        await _loadRules();
      } else {
       
      }
    } catch (e) {
      print('RulesScreen: Error loading acno: $e');
    }
  }

  Future<void> _loadRules({bool force = false}) async {
    final acno = _acno ?? await _getAcno();
    if (acno == null) return;

    
    if (_acno == null) {
      _acno = acno;
    }

    final params = {
      'acno': acno,
    };
    
    if (!force && _lastParams != null && _cachedRules != null &&
        _lastParams.toString() == params.toString()) {
      setState(() {
        _rulesService.rules.value = List<Map<String, dynamic>>.from(_cachedRules!);
        _applySearch();
      });
      return;
    }
    
    
    setState(() {
      isLoading = true;
    });
    
    _lastParams = params;
    try {
      await _rulesService.getRules(acno: acno);
      
      await _loadCourierAccounts();
      await _loadServiceCodeNames();
      setState(() {
        _cachedRules = List<Map<String, dynamic>>.from(_rulesService.rules);
        _applySearch();
      });
    } catch (e) {
      print('Error fetching rules: $e');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  void _applySearch() {
    if (_searchQuery != null && _searchQuery!.isNotEmpty) {
              _filteredRules = _rulesService.rules.where((rule) {
          final query = _searchQuery!.toLowerCase();
          final serviceName = _getServiceNameFromCode(rule['service_code']?.toString()).toLowerCase();
          return (rule['rule_name'] ?? '').toLowerCase().contains(query) ||
                 (rule['rule_title'] ?? '').toLowerCase().contains(query) ||
                 (rule['courier_name'] ?? '').toLowerCase().contains(query) ||
                 (rule['service_code'] ?? '').toLowerCase().contains(query) ||
                 serviceName.contains(query) ||
                 (rule['platform_name'] ?? '').toLowerCase().contains(query);
        }).toList();
    } else {
      _filteredRules = _rulesService.rules;
    }
  }

  Future<void> _manualRefresh() async {
    // Clear cache to ensure fresh data
    clearRulesCache();
    await _loadRules(force: true);
  }

  
  String? _getAccountTitleFromCustomerCourierId(String? customerCourierId) {
    if (customerCourierId == null) {
      
      return null;
    }
    
    if (_cachedCourierAccounts == null) {
     
      return null;
    }
    
   
    
    Map<String, dynamic> account = {};
    try {
      account = _cachedCourierAccounts!.firstWhere(
        (account) => account['id']?.toString() == customerCourierId,
      );
    } catch (e) {
      return null;
    }
    
    if (account.isNotEmpty) {
      final accountTitle = account['account_title']?.toString();
     
      return accountTitle;
    }
    
    return null;
  }

  String _getServiceNameFromCode(String? serviceCode) {
    if (serviceCode == null || serviceCode.isEmpty) {
      return 'N/A';
    }
    
    if (_cachedServiceCodeNames == null) {
      return serviceCode; // Fallback to code if names not loaded
    }
    
    return _cachedServiceCodeNames![serviceCode] ?? serviceCode;
  }

  
  Future<void> _loadServiceCodeNames() async {
    if (_acno == null) {
      
      return;
    }
    
    if (_cachedServiceCodeNames != null && _cachedServiceCodeNamesAcno == _acno) {
      return;
    }
    
    try {
      final dio = Dio();
      final response = await dio.post(
        ApiConfig.getEndpointUrl(ApiConfig.orderGetServiceCodeEndpoint),
        data: {
          "acno": _acno,
          "courier_id": 1, // Default courier ID
          "customer_courier_id": 55, // Default customer courier ID
        },
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        Map<String, String> serviceCodeNames = {};
        
        if (data is Map && data['service_code'] is List) {
          final rawList = data['service_code'];
          for (var item in rawList) {
            if (item is Map && item['service_code'] != null) {
              final code = item['service_code'].toString();
              final name = item['service_name']?.toString() ?? code;
              serviceCodeNames[code] = name;
            }
          }
        } else if (data is Map && data['payload'] is List) {
          final rawList = data['payload'];
          for (var item in rawList) {
            if (item is Map && item['service_code'] != null) {
              final code = item['service_code'].toString();
              final name = item['service_name']?.toString() ?? code;
              serviceCodeNames[code] = name;
            }
          }
        }
        
        _cachedServiceCodeNames = serviceCodeNames;
        _cachedServiceCodeNamesAcno = _acno;
        
      }
    } catch (e) {
      print('Error loading service code names: $e');
      _cachedServiceCodeNames = {};
    }
  }

  Future<void> _loadCourierAccounts() async {
    if (_acno == null) {
      
      return;
    }
    
    if (_cachedCourierAccounts != null && _cachedCourierAccountsAcno == _acno) {
      return; 
    }
    
    try {
      final courierService = CourierService();
      final accounts = await courierService.getCourierAccounts(_acno!);
      _cachedCourierAccounts = accounts.map((account) => {
        'id': account.id.toString(),
        'account_title': account.accountTitle,
        'courier_id': account.courierId,
        'courier_name': account.courierName,
      }).toList();
      _cachedCourierAccountsAcno = _acno;
     
    } catch (e) {
      print('Error loading courier accounts: $e');
      _cachedCourierAccounts = [];
    }
  }

  @override
  Widget build(BuildContext context) {
    // Check if we need to refresh when screen is built (comes into focus)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndRefreshIfNeeded();
    });
    
    return ConnectivityWrapper(
      showOfflineUI: true,
      child: Scaffold(
        backgroundColor: Colors.white,
        resizeToAvoidBottomInset: false,
        appBar: AppBar(
          backgroundColor: Colors.white,
          
          foregroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.black, size: 22),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: const Text(
            'Rules',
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
            if (_rulesService.rules.isNotEmpty)
              GestureDetector(
                onTap: () async {
                  final result = await Get.to(() => const CreateRuleScreen());
                  if (result == true) {
                    await _loadRules(force: true);
                    setState(() {});
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Text(
                    'Add Rule',
                    style: TextStyle(
                      fontFamily: 'SF Pro Display',
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                      color: Color(0xFF007AFF),
                    ),
                  ),
                ),
              ),
            if (_searchQuery != null && _searchQuery!.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.clear_rounded, color: Colors.grey),
                onPressed: () {
                  setState(() {
                    _searchController.clear();
                    _searchQuery = null;
                    _applySearch();
                  });
                },
              ),
          ],
        ),
        body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF007AFF)))
          : GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () {
                FocusScope.of(context).unfocus();
              },
              child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: TextField(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    decoration: InputDecoration(
                      hintText: 'Search',
                      suffixIcon: Icon(Icons.search_rounded),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF5F5F7),
                      contentPadding: EdgeInsets.symmetric(vertical: 0, horizontal: 14),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Color(0xFF007AFF), width: 2),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                
                const SizedBox(height: 8),
                
                Expanded(child: _buildBody()),
              ],
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton(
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
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        bottomNavigationBar: AppBottomBar(
          selectedIndex: 3,
          onOrderListTap: () => Get.to(() => OrderListScreen(from: 'rules')),
          onReportsTap: () => Get.to(() => report.ReportsScreen(from: 'rules')),
        ),
      ),
    );
  }

  Widget _buildBody() {
    return Obx(() {
      if (_rulesService.errorMessage.value.isNotEmpty) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline_rounded, size: 64, color: Colors.grey),
              const SizedBox(height: 12),
              Text(
                'Failed to load rules',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey,
              ),
            ),
            const SizedBox(height: 8),
              Text(
                _rulesService.errorMessage.value,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () async {
                  _rulesService.clearError();
                  await _loadRules(force: true);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF007AFF),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Retry'),
              ),
            ],
          ),
        );
      }

      final list = (_searchQuery != null && _searchQuery!.isNotEmpty) ? _filteredRules : _rulesService.rules;
      
      if (list.isEmpty) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.rule_rounded, size: 120, color: Colors.grey[300]),
              const SizedBox(height: 24),
              Text(
                'No rules available',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Create your first rule to get started',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[500],
                ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () async {
                  final result = await Get.to(() => const CreateRuleScreen());
                  if (result == true) {
                    await _loadRules(force: true);
                    setState(() {});
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF007AFF),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Create Rule'),
              ),
            ],
          ),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Text(
                'Total Rules: ${list.length.toString().padLeft(2, '0')}',
                style: const TextStyle(
                  fontFamily: 'SF Pro Display',
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                  color: Colors.black,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _manualRefresh,
              child: AnimatedListViewSeparated(
              itemCount: list.length,
              separatorBuilder: (context, i) => const SizedBox(height: 8),
              padding: const EdgeInsets.only(bottom: 80), 
              itemBuilder: (context, i) {
                final rule = list[i];
                return Container(
                    margin: const EdgeInsets.only(top: 4, bottom: 4),
                    decoration: BoxDecoration(
                    color: const Color(0xFFF3F3F3),
                    borderRadius: BorderRadius.circular(12),
                    ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  'Rule ID: ${rule['id']?.toString() ?? 'N/A'}',
                                  style: GoogleFonts.inter(fontWeight: FontWeight.w400, fontSize: 15),
                                ),
                              ),
                            ),
                            Column(
                              children: [
                                SizedBox(height: 2),
                                Container(
                                  constraints: const BoxConstraints(minWidth: 60, maxWidth: 90),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: rule['status'] == '1'
                                        ? const Color(0xFF28C76F).withOpacity(0.1)
                                        : const Color(0xFFFF0000).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    rule['status'] == '1' ? 'Active' : 'Inactive',
                                    style: GoogleFonts.inter(
                                      color: rule['status'] == '1'
                                          ? const Color(0xFF28C76F)
                                          : const Color(0xFFFF0000),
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
                                    child: Text('Rule Title', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                  ),
                                  const SizedBox(width: 36),
                                  Expanded(
                                    child: Text(rule['rule_title'] ?? rule['rule_name'] ?? 'Unnamed Rule', style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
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
                                    width: rule['courier_name'] != null &&
                                           rule['courier_name'].toString().length > 10
                                         ? 113
                                         : 98,
                                    child: Text('Courier', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                    ),
                                  const SizedBox(width: 26), 
                                    if ((rule['courier_name'] ?? '').toString().isNotEmpty)
                                      CourierLogoWidget(
                                        pngUrl: rule['courier_name']?.toString() ?? '',
                                        courierId: rule['courier_id']?.toString(),
                                        accountTitle: _getAccountTitleFromCustomerCourierId(rule['customer_courier_id']?.toString()),
                                        width: 78,
                                        height: 36,
                                        fit: BoxFit.contain,
                                    )
                                  else
                                    const SizedBox(height: 24),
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
                                    child: Text('Service Code', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                  ),
                                  const SizedBox(width: 36),
                                  Expanded(
                                    child: Text(_getServiceNameFromCode(rule['service_code']?.toString()), style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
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
                                    child: Text('Actions', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                  ),
                                  const SizedBox(width: 36),
                                  Expanded(
                                    child: Row(
                                      children: [
                                        
                                        GestureDetector(
                                          onTap: () => _navigateToEditRule(rule),
                                          child: Row(
                                            children: [
                                              SvgPicture.asset(
                                                'assets/Edit.svg',
                                                width: 18,
                                                height: 18,
                                                color: const Color(0xFF007AFF),
                                              ),
                                              const SizedBox(width: 4),
                                              Text('Edit', style: GoogleFonts.inter(color: Colors.black, fontWeight: FontWeight.w500)),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 20),
                                        
                                        GestureDetector(
                                          onTap: () => _showDeleteConfirmation(rule),
                                          child: Row(
                                            children: [
                                              SvgPicture.asset(
                                                'assets/Delete.svg',
                                                width: 18,
                                                height: 18,
                                                color: const Color(0xFF007AFF),
                                              ),
                                              const SizedBox(width: 4),
                                              Text('Delete', style: GoogleFonts.inter(color: Colors.black, fontWeight: FontWeight.w500)),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        
                        
                        GestureDetector(
                          onTap: () {
                            _showRuleDetailsBottomSheet(context, rule);
                          },
                          child: Text(
                            'View Details',
                            style: GoogleFonts.inter(
                              color: const Color(0xFF007AFF),
                              fontWeight: FontWeight.w500,
                              fontSize: 14,
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        ],
      );
    });
  }

  void _showRuleDetailsBottomSheet(BuildContext context, Map<String, dynamic> rule) {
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
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: AnimationLimiter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: AnimationConfiguration.toStaggeredList(
                    duration: const Duration(milliseconds: 500),
                    childAnimationBuilder: (widget) => SlideAnimation(
                      verticalOffset: 30.0,
                      child: FadeInAnimation(
                        child: widget,
                      ),
                    ),
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Text(
                                'Rule Details',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 18,
                                  fontFamily: 'SF Pro Display',
                                ),
                              ),
                              const SizedBox(width: 12),
                              Container(
                                constraints: const BoxConstraints(minWidth: 70, maxWidth: 100),
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: rule['status'] == '1'
                                      ? const Color(0xFF28C76F).withOpacity(0.1)
                                      : const Color(0xFFFF0000).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  rule['status'] == '1' ? 'Active' : 'Inactive',
                                  style: GoogleFonts.inter(
                                    color: rule['status'] == '1'
                                        ? const Color(0xFF28C76F)
                                        : const Color(0xFFFF0000),
                                    fontWeight: FontWeight.w500,
                                    fontSize: 15
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _ruleDetailRow('Rule ID', rule['id']?.toString() ?? ''),
                      SizedBox(height: 10),
                      _ruleDetailRow('Rule Name', rule['rule_name'] ?? ''),
                      SizedBox(height: 10),
                      _ruleDetailRow('Rule Title', rule['rule_title'] ?? ''),
                      SizedBox(height: 10),
                      _ruleDetailRow('Courier Name', rule['courier_name'] ?? ''),
                      SizedBox(height: 10),
                      _ruleDetailRow('Service Code', _getServiceNameFromCode(rule['service_code']?.toString())),
                      SizedBox(height: 10),
                      _ruleDetailRow('Platform', rule['platform_name'] ?? ''),
                      SizedBox(height: 10),
                      _ruleDetailRow('Order Value', '${rule['order_value_type'] ?? ''} ${rule['order_value'] ?? '0'}'),
                      SizedBox(height: 10),
                      _ruleDetailRow('Weight', '${rule['weight_type'] ?? ''} ${rule['weight_value'] ?? '0'} kg'),
                      SizedBox(height: 10),

                      if (rule['keywords_id'] != null) ...[
                        SizedBox(height: 10),
                        _ruleDetailRow('Keywords ID', rule['keywords_id']?.toString() ?? ''),
                      ],
                      if (rule['is_contain'] != null) ...[
                        SizedBox(height: 10),
                        _ruleDetailRow('Is Contain', (rule['is_contain']?.toString() ?? '') == '1' ? 'Yes' : 'No'),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _ruleDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: GoogleFonts.inter(fontWeight: FontWeight.w500, fontSize: 14),
          ),
        ),
        const SizedBox(width: 36),
        Expanded(
          child: Text(
            value.isEmpty ? '-' : value,
            style: GoogleFonts.inter(fontWeight: FontWeight.w300, fontSize: 13),
            textAlign: TextAlign.left,
          ),
        ),
      ],
    );
  }

  void _navigateToEditRule(Map<String, dynamic> rule) {
    
    Get.to(() => EditRuleScreen(ruleData: rule))?.then((result) {
      
      if (result == true) {
        _loadRules(force: true);
        customSnackBar('Success', 'Rule updated successfully!');
      }
    });
  }

  void _showDeleteConfirmation(Map<String, dynamic> rule) {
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
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  decoration: const BoxDecoration(
                    color: Color(0xFFE6F0FF),
                    shape: BoxShape.circle,
                  ),
                  padding: const EdgeInsets.all(20),
                  child: SvgPicture.asset('assets/Delete.svg', width: 64, height: 64, color: const Color(0xFF007AFF)),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Are you Sure?',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 22, color: Colors.black),
                ),
                const SizedBox(height: 8),
                Text(
                  'You want to delete "${rule['rule_name'] ?? 'this rule'}"',
                  style: const TextStyle(fontWeight: FontWeight.w400, fontSize: 15, color: Color(0xFF8E8E93)),
                  textAlign: TextAlign.center,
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
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        child: const Text('No', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15, color: Colors.black)),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          Navigator.of(context).pop();
                          
                         
                          
                          
                          String? acnoToUse = _acno ?? rule['acno']?.toString();
                          
                          if (acnoToUse != null && rule['id'] != null) {
                           
                            
                            final success = await _rulesService.deleteRule(
                              acno: acnoToUse,
                              ruleId: rule['id'].toString(),
                            );
                            
                            
                            
                            if (success) {
                              customSnackBar('Success', 'Rule deleted successfully');
                              // Clear cache and refresh data to show updated count
                              clearRulesCache();
                              _needsRefresh = true;
                              await _loadRules(force: true);
                            } else {
                              customSnackBar('Error', _rulesService.errorMessage.value);
                            }
                          } else {
                            
                            customSnackBar('Error', 'Missing required data for deletion');
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF007AFF),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 10),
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
} 