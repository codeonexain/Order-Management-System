import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../utils/Layout/app_bottom_bar.dart';
import '../widgets/custom_date_selector.dart';
import '../widgets/courier_logo_widget.dart';
import '../widgets/cropped_courier_logo_widget.dart';
import '../services/auth_service.dart';
import '../widgets/connectivity_wrapper.dart';
import 'load_sheet_screen.dart';
import 'create_order.dart';
import 'order_list_screen.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../config/api_config.dart';

class CODStatement {
  final String refNo;
  final String name;
  final String date;
  final String accountNo;
  final int shipments;
  final String codAmount;
  final String courier;
  final String? status;
  final String? accountTitle;
  final String? courierId;
  final String? statementRef;

  CODStatement({
    required this.refNo,
    required this.name,
    required this.date,
    required this.accountNo,
    required this.shipments,
    required this.codAmount,
    required this.courier,
    this.status,
    this.accountTitle,
    this.courierId,
    this.statementRef,
  });

  factory CODStatement.fromJson(Map<String, dynamic> json) {
    try {
      return CODStatement(
        refNo: json['invoice_no']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        date: json['invoice_date']?.toString() ?? '',
        accountNo: json['acno']?.toString() ?? '',
        shipments: int.tryParse(json['total_shipments']?.toString() ?? '0') ?? 0,
        codAmount: json['total_amount']?.toString() ?? '',
        courier: json['courier_name']?.toString() ?? '',
        status: json['status']?.toString() ?? json['statement_status']?.toString() ?? json['invoice_status']?.toString() ?? 'Active',
        accountTitle: json['account_title']?.toString(),
        courierId: json['courier_id']?.toString(),
        statementRef: json['statement_ref']?.toString(),
      );
    } catch (e) {
      print('Error parsing CODStatement from JSON: $e');
      print('JSON data: $json');
      
      return CODStatement(
        refNo: '',
        name: '',
        date: '',
        accountNo: '',
        shipments: 0,
        codAmount: '',
        courier: '',
        status: 'Active',
        accountTitle: null,
        courierId: null,
        statementRef: null,
      );
    }
  }
}

class CODStatementScreen extends StatefulWidget {
  const CODStatementScreen({Key? key}) : super(key: key);
  @override
  State<CODStatementScreen> createState() => _CODStatementScreenState();
}

class _CODStatementScreenState extends State<CODStatementScreen> {
  List<CODStatement> statements = [];
  bool isLoading = true;
  bool isRefreshing = false;
  String? error;
  
  static Map<String, dynamic>? _lastParams;
  static List<CODStatement>? _cachedStatements;

  
  static void clearAllCODStatementCaches() {
    _lastParams = null;
    _cachedStatements = null;
  }
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 3));
  DateTime _endDate = DateTime.now();
  
  String? _searchQuery;
  List<CODStatement> _filteredStatements = [];
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final AuthService _authService = Get.find<AuthService>();
  Map<String, dynamic>? _activeFilters;

  String _formatToTwoDecimals(String value) {
    try {
      final normalized = value.replaceAll(',', '').trim();
      final parsed = double.tryParse(normalized);
      if (parsed == null) return value;
      return parsed.toStringAsFixed(2);
    } catch (_) {
      return value;
    }
  }

  @override
  void initState() {
    super.initState();
    _restoreOrFetchStatements();
    _searchController.addListener(_onSearchChanged);
  }

  void _restoreOrFetchStatements({bool force = false}) {
    final acno = _authService.getCurrentAcno();
    final params = {
      'acno': acno,
      'startDate': _startDate.toIso8601String().split('T')[0],
      'endDate': _endDate.toIso8601String().split('T')[0],
    };
    if (!force && _lastParams != null && _cachedStatements != null && _lastParams.toString() == params.toString()) {
      setState(() {
        statements = List<CODStatement>.from(_cachedStatements!);
        isLoading = false;
        error = null;
        _applySearch();
      });
      return;
    }
    _loadUserDataAndFetchStatements();
  }

  Future<void> _manualRefresh() async {
    setState(() => isRefreshing = true);
    await _loadUserDataAndFetchStatements();
    setState(() => isRefreshing = false);
    
    final acno = _authService.getCurrentAcno();
    final params = {
      'acno': acno,
      'startDate': _startDate.toIso8601String().split('T')[0],
      'endDate': _endDate.toIso8601String().split('T')[0],
    };
    _lastParams = params;
    _cachedStatements = List<CODStatement>.from(statements);
  }

  Future<void> _loadUserDataAndFetchStatements() async {
    
    if (_authService.currentUser.value == null) {
      await _authService.loadUserData();
    }
    await fetchStatements();
  }

  @override
  void dispose() {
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

  Future<void> fetchStatements({bool reset = false}) async {
    if (reset) {
      setState(() {
        statements = [];
      });
    }
    setState(() {
      isLoading = true;
      error = null;
    });
    try {
      final acno = _authService.getCurrentAcno();
      final requestBody = {
        'acno': acno,
        'start_date': _startDate.toIso8601String().split('T')[0],
        'end_date': _endDate.toIso8601String().split('T')[0],
      };
      if (_activeFilters != null) {
        if (_activeFilters!['courier_id'] != null && _activeFilters!['courier_id'].toString().isNotEmpty) {
          requestBody['courier_id'] = _activeFilters!['courier_id'];
        }
        if (_activeFilters!['customer_courier_id'] != null && _activeFilters!['customer_courier_id'].toString().isNotEmpty) {
          requestBody['customer_courier_id'] = _activeFilters!['customer_courier_id'];
        }
      }
      final response = await GetConnect().post(
        ApiConfig.getEndpointUrl(ApiConfig.statementEndpoint),
        
        requestBody,
      );
      List<CODStatement> newStatements = [];
      if (response.body['status'] == 1 && response.body['payload'] is List) {
        try {
          newStatements = (response.body['payload'] as List)
              .map((e) => CODStatement.fromJson(e))
              .toList();
        } catch (e) {
          print('Error parsing COD statements from response: $e');
          print('Response payload: ${response.body['payload']}');
          
          newStatements = [];
        }
      }
      setState(() {
        statements = newStatements;
        _cachedStatements = List<CODStatement>.from(statements); 
        _lastParams = {
          'acno': acno,
          'startDate': _startDate.toIso8601String().split('T')[0],
          'endDate': _endDate.toIso8601String().split('T')[0],
        };
        _applySearch();
      });
    } catch (e) {
      setState(() {
        error = e.toString();
      });
    } finally {
      setState(() => isLoading = false);
    }
  }

  void _applySearch() {
    List<CODStatement> tempStatements = statements;
    
    if (_searchQuery != null && _searchQuery!.isNotEmpty) {
      tempStatements = tempStatements.where((s) {
        return s.refNo.toLowerCase().contains(_searchQuery!.toLowerCase()) ||
               (s.statementRef ?? '').toLowerCase().contains(_searchQuery!.toLowerCase()) ||
               s.date.toLowerCase().contains(_searchQuery!.toLowerCase()) ||
               s.accountNo.toLowerCase().contains(_searchQuery!.toLowerCase()) ||
               s.codAmount.toLowerCase().contains(_searchQuery!.toLowerCase()) ||
               s.courier.toLowerCase().contains(_searchQuery!.toLowerCase());
      }).toList();
    }
    
    if (_activeFilters != null) {
      tempStatements = tempStatements.where((s) {
        
        if (_activeFilters!['order'] != null) {
          final status = s.codAmount.toLowerCase(); 
          if (_activeFilters!['order'] == 'Booked') {
            if (status != 'booked') return false;
          } else if (_activeFilters!['order'] == 'Unbooked') {
            if (status == 'booked') return false;
          }
        }
        
        if (_activeFilters!['status'] != null) {
          final statusList = _activeFilters!['status'];
          if (statusList is List && statusList.isNotEmpty) {
            final status = s.codAmount; 
            if (!statusList.contains(status)) {
              return false;
            }
          }
        }
        
        if (_activeFilters!['platform'] != null) {
          final platformList = _activeFilters!['platform'];
          if (platformList is List && platformList.isNotEmpty) {
            final platform = s.accountNo;
            if (!platformList.contains(platform)) {
              return false;
            }
          }
        }
        
        if (_activeFilters!['courier'] != null) {
          final courierList = _activeFilters!['courier'];
          if (courierList is List && courierList.isNotEmpty) {
            final courier = s.courier;
            if (!courierList.contains(courier)) {
              return false;
            }
          }
        }
        
        if (_activeFilters!['city'] != null) {
          final cityList = _activeFilters!['city'];
          if (cityList is List && cityList.isNotEmpty) {
            
            
            
            
            
          }
        }
        return true;
      }).toList();
    }
    _filteredStatements = tempStatements;
  }

  String _getDateRangeText() {
    final now = DateTime.now();
    final difference = now.difference(_startDate).inDays;
    
    if (difference == 0) {
      return 'Today';
    } else if (difference == 1) {
      return 'Last 1 day';
    } else if (difference <= 7) {
      return 'Last $difference days';
    } else if (difference <= 30) {
      final weeks = (difference / 7).round();
      return 'Last $weeks week${weeks > 1 ? 's' : ''}';
    } else if (difference <= 365) {
      final months = (difference / 30).round();
      return 'Last $months month${months > 1 ? 's' : ''}';
    } else {
      final years = (difference / 365).round();
      return 'Last $years year${years > 1 ? 's' : ''}';
    }
  }

  String _getDateRangeFormatted() {
    final start = _startDate;
    final end = _endDate;
    String format(DateTime d) =>
        '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';
    return '${format(start)} to ${format(end)}';
  }

  String _formatDateOnly(String dateString) {
    try {
      // Parse the date string and format it to show only date without time
      final date = DateTime.parse(dateString);
      return '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}';
    } catch (e) {
      // If parsing fails, return the original string
      return dateString;
    }
  }

  String _getCODFilterSummary() {
    if (_activeFilters == null) return '';
    final summary = <String>[];
    if (_activeFilters!['order'] != null) summary.add('Order: ${_activeFilters!['order']}');
    
    final statusList = _activeFilters!['status'];
    if (statusList != null && statusList is List && statusList.isNotEmpty) {
      summary.add('Status: ${statusList.join(", ")}');
    }
    
    final platformList = _activeFilters!['platform'];
    if (platformList != null && platformList is List && platformList.isNotEmpty) {
      summary.add('Platform: ${platformList.join(", ")}');
    }
    
    final courierList = _activeFilters!['courier'];
    if (courierList != null && courierList is List && courierList.isNotEmpty) {
      summary.add('Courier: ${courierList.join(", ")}');
    }
    
    final cityList = _activeFilters!['city'];
    if (cityList != null && cityList is List && cityList.isNotEmpty) {
      summary.add('City: ${cityList.join(", ")}');
    }
    
    return summary.join(' | ');
  }

  @override
  Widget build(BuildContext context) {
    return ConnectivityWrapper(
      showOfflineUI: true,
      child: Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        
        foregroundColor: Colors.black,
        surfaceTintColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.black, size: 22),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          'COD Statements',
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
                    initialCourier: _activeFilters == null ? null : Map<String, String?>.from(_activeFilters!),
                    onApply: (courier) {
                      setState(() {
                        _activeFilters = courier;
                      });
                      fetchStatements(reset: true);
                    },
                    onReset: () {
                      setState(() {
                        _activeFilters = null;
                      });
                      fetchStatements(reset: true);
                    },
                  ),
  ),
);
              if (result != null) {
                setState(() {
                  _activeFilters = result;
                });
                await fetchStatements(reset: true);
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
                        borderRadius:
                            BorderRadius.vertical(top: Radius.circular(20)),
                      ),
                      child: CustomDateSelector(
                        initialStartDate: _startDate,
                        initialEndDate: _endDate,
                      ),
                    ),
                  );
                },
              );
              if (picked != null) {
                setState(() {
                  _startDate = picked.start;
                  _endDate = picked.end;
                });
                await fetchStatements(reset: true);
              }
            },
          ),
        ],
      ),
      body: isLoading || isRefreshing
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF007AFF)))
          : error != null
              ? Center(child: Text('Error: $error'))
              : GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4, top: 8),
                          child: Text(
                            _getDateRangeFormatted(),
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                              color: Colors.black,
                            ),
                          ),
                        ),
                        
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
                        
                        
                        if (_activeFilters != null && (_activeFilters!['courier_name']?.toString().isNotEmpty ?? false)) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.blue.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.blue.withOpacity(0.3)),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.filter_list_rounded, size: 16, color: Colors.blue[700]),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Courier: ${_activeFilters!['courier_name']} (${_filteredStatements.length})',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.blue[700],
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _activeFilters = null;
                                    });
                                    fetchStatements(reset: true);
                                    final rootContext = Navigator.of(context, rootNavigator: true).context;
                                    ScaffoldMessenger.of(rootContext).showSnackBar(
                                      const SnackBar(
                                        content: Text('Filters cleared'),
                                        backgroundColor: Colors.green,
                                        behavior: SnackBarBehavior.floating,
                                        margin: EdgeInsets.all(16),
                                        duration: Duration(seconds: 2),
                                      ),
                                    );
                                  },
                                  child: Icon(Icons.clear_rounded, size: 16, color: Colors.blue[700]),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Expanded(
                          child: (_searchQuery != null && _searchQuery!.isNotEmpty ? _filteredStatements : statements).isEmpty
                              ? const Center(child: Text('No COD statements found.'))
                              : RefreshIndicator(
                                  onRefresh: _manualRefresh,
                                  child: ListView.separated(
                                    itemCount: (_searchQuery != null && _searchQuery!.isNotEmpty ? _filteredStatements : statements).length,
                                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                                  padding: const EdgeInsets.only(bottom: 80), 
                                  itemBuilder: (context, i) {
                                    final list = (_searchQuery != null && _searchQuery!.isNotEmpty ? _filteredStatements : statements);
                                    final s = list[i];
                                    return Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(16),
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
                                                    s.name.isNotEmpty ? s.name : 'Statement-${s.refNo}',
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
                                                        final status = s.status?.toLowerCase() ?? '';
                                                        if (status == 'paid' || status == 'active') return Color(0xFF43A047).withOpacity(0.1); 
                                                        if (status == 'unpaid' || status == 'inactive') return Colors.red.withOpacity(0.1);
                                                        return Colors.grey.withOpacity(0.1);
                                                      }(),
                                                      borderRadius: BorderRadius.circular(16),
                                                    ),
                                                    alignment: Alignment.center,
                                                    child: Text(
                                                      () {
                                                        final status = s.status?.toLowerCase() ?? '';
                                                        if (status == 'active') return 'Paid';
                                                        if (status == 'inactive') return 'Unpaid';
                                                        if (status == 'paid') return 'Paid';
                                                        if (status == 'unpaid') return 'Unpaid';
                                                        return s.status?.isNotEmpty == true ? s.status![0].toUpperCase() + s.status!.substring(1).toLowerCase() : 'N/A';
                                                      }(),
                                                      style: GoogleFonts.inter(
                                                        color: () {
                                                          final status = s.status?.toLowerCase() ?? '';
                                                          if (status == 'paid' || status == 'active') return Color(0xFF43A047); 
                                                          if (status == 'unpaid' || status == 'inactive') return Colors.red;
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
                                          if ((s.accountTitle ?? '').toLowerCase().trim() == 'managed')
                                            _CODRow(label: 'Statement Ref', value: s.statementRef ?? '' )
                                          else
                                            _CODRow(label: 'Invoice No', value: s.refNo),
                                          _CODRow(label: 'Date', value: _formatDateOnly(s.date)),
                                          _CODRow(label: 'Account No', value: 'AC ${s.accountNo}'),
                                          _CODRow(label: 'Shipments', value: 'Shipments ${s.shipments}'),
                                          _CODRow(label: 'COD Amount', value: _formatToTwoDecimals(s.codAmount)),
                                          Row(
                                            crossAxisAlignment: CrossAxisAlignment.center,
                                            children: [
                                              s.courier.isNotEmpty
                                                  ? CroppedCourierLogoWidget(
                                                      pngUrl: s.courier,
                                                      accountTitle: s.accountTitle,
                                                      courierId: s.courierId,
                                                      width: 78,
                                                      height: 32,
                                                      fit: BoxFit.contain,
                                                      leftCrop: 8,
                                                    )
                                                  : const SizedBox(height: 24),
                                            ],
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              bottomNavigationBar: AppBottomBar(
                selectedIndex: 2,
                onOrderListTap: () => Get.to(() => OrderListScreen(from: 'cod_statement')),
              ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: MediaQuery.of(context).viewInsets.bottom == 0
          ? Transform.translate(
              offset: const Offset(8.0, 0),
              child: FloatingActionButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const CreateOrderScreen(),
                    ),
                  );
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
            )
          : null,
      ),
    );
  }
}

class _CODRow extends StatelessWidget {
  final String label;
  final String value;
  const _CODRow({required this.label, required this.value});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w400,
                fontSize: 15,
              ),
              textAlign: TextAlign.left,
            ),
          ),
        ],
      ),
    );
  }
}

Widget _courierLogoOrText(String courierName) {
  if (courierName.isEmpty) {
    return const SizedBox(height: 32, width: 64);
  }
  final logoUrl = '${ApiConfig.assetBaseUrl}${Uri.encodeComponent(courierName.trim())}.svg';
  return SizedBox(
    height: 32,
    width: 64,
    child: Image.network(
      logoUrl,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) => Text(courierName, style: GoogleFonts.inter(fontWeight: FontWeight.w300, fontSize: 15)),
    ),
  );
} 