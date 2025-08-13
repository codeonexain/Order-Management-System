import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../models/courier_account.dart';
import '../services/courier_service.dart';
import '../services/auth_service.dart';
import '../services/connectivity_service.dart';
import '../widgets/connectivity_wrapper.dart';
import 'add_courier_company_screen.dart';
import '../utils/Layout/app_bottom_bar.dart';
import '../utils/custom_snackbar.dart';
import '../widgets/courier_logo_widget.dart';
import 'dart:convert';
import 'create_order.dart';
import 'order_list_screen.dart';
import 'report.dart' as report;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';

class CourierCompaniesScreen extends StatefulWidget {
  CourierCompaniesScreen({Key? key}) : super(key: key);

  
  static void clearAllCourierCompaniesCaches() {
    _CourierCompaniesScreenState.clearAllCourierCompaniesCaches();
  }

  @override
  State<CourierCompaniesScreen> createState() => _CourierCompaniesScreenState();
}

class _CourierCompaniesScreenState extends State<CourierCompaniesScreen> {
  final CourierService _courierService = CourierService();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final AuthService _authService = Get.find<AuthService>();
  List<CourierAccount> _allCompanies = [];
  List<CourierAccount> _filteredCompanies = [];
  bool _loading = true;
  String? _error;

  
  static Map<String, dynamic>? _lastParams;
  static List<CourierAccount>? _cachedCompanies;
  static bool _needsRefresh = false;

  
  static void clearAllCourierCompaniesCaches() {
    _lastParams = null;
    _cachedCompanies = null;
    _needsRefresh = true;
  }

  @override
  void initState() {
    super.initState();
    _restoreOrFetchCompanies();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    
    if (_lastParams == null || _cachedCompanies == null || _needsRefresh) {
      _needsRefresh = false; 
      _restoreOrFetchCompanies();
    }
  }





  
  void _restoreOrFetchCompanies() async {
    final acno = _authService.getCurrentAcno();
    final params = {
      'acno': acno,
    };
    if (_lastParams != null && _cachedCompanies != null && _lastParams.toString() == params.toString()) {
      setState(() {
        _allCompanies = List<CourierAccount>.from(_cachedCompanies!);
        _filteredCompanies = List<CourierAccount>.from(_cachedCompanies!);
        _loading = false;
      });
      
      // Clear search when restoring from cache
      _clearSearch();
      return;
    }
    await _loadUserDataAndFetchCompanies();
  }

  Future<void> _loadUserDataAndFetchCompanies() async {
    
    if (_authService.currentUser.value == null) {
      await _authService.loadUserData();
    }
    await _fetchCompanies();
  }

  Future<void> _fetchCompanies() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final acno = _authService.getCurrentAcno();
      if (acno == null) {
        setState(() {
          _error = 'User not logged in';
          _loading = false;
        });
        return;
      }

      final companies = await _courierService.getCourierAccounts(acno);
      
      _lastParams = {'acno': acno};
      _cachedCompanies = List<CourierAccount>.from(companies);
      setState(() {
        _allCompanies = companies;
        _filteredCompanies = companies;
        _loading = false;
      });
      
      // Clear search when companies are refreshed
      _clearSearch();
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  
  Future<void> _manualRefresh() async {
    await _fetchCompanies();
    // Search is already cleared in _fetchCompanies
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredCompanies = _allCompanies.where((company) {
        return company.accountTitle.toLowerCase().contains(query) ||
               company.courierAcno.toLowerCase().contains(query) ||
               company.courierName.toLowerCase().contains(query);
      }).toList();
    });
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _filteredCompanies = List<CourierAccount>.from(_allCompanies);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ConnectivityWrapper(
      showOfflineUI: true,
      child: Scaffold(
        backgroundColor: Colors.white,
        resizeToAvoidBottomInset: false,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          foregroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.black),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: const Text(
            'Courier Companies',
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
        body: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () {
            FocusScope.of(context).unfocus();
          },
          child: LayoutBuilder(
            builder: (context, constraints) => Stack(
              children: [
                _loading
                    ? const Center(child: CircularProgressIndicator(color: Color(0xFF007AFF)))
                    : _error != null
                        ? Center(child: Text('Error: $_error'))
                        : Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('Total Courier Companies: ${_filteredCompanies.length.toString().padLeft(2, '0')}',
                                        style: const TextStyle(fontWeight: FontWeight.w500)),
                                    GestureDetector(
                                      onTap: () async {
                                        final result = await Get.toNamed('/add-courier');
                                        if (result == true) {
                                          await _fetchCompanies();
                                          setState(() {});
                                        }
                                      },
                                      child: const Text(
                                        'Add Courier',
                                        style: TextStyle(
                                          color: Color(0xFF007AFF),
                                          fontWeight: FontWeight.w600,
                                          decoration: TextDecoration.none,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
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
                              Expanded(
                                child: _filteredCompanies.isEmpty
                                    ? const Center(child: Text('No courier companies found.'))
                                    : RefreshIndicator(
                                        onRefresh: _manualRefresh,
                                        child: AnimationLimiter(
                                          child: ListView.builder(
                                            padding: const EdgeInsets.only(left: 12, right: 12, top: 4, bottom: 90),
                                            itemCount: _filteredCompanies.length,
                                            itemBuilder: (context, index) {
                                              final company = _filteredCompanies[index];
                                              return AnimationConfiguration.staggeredList(
                                                position: index,
                                                duration: const Duration(milliseconds: 450),
                                                child: SlideAnimation(
                                                  verticalOffset: 50.0,
                                                  child: FadeInAnimation(
                                                    child: Column(
                                                      children: [
                                                        Container(
                                                          decoration: BoxDecoration(
                                                            color: const Color(0xFFF5F5F7),
                                                            borderRadius: BorderRadius.circular(12),
                                                          ),
                                                          margin: const EdgeInsets.only(top: 4, bottom: 4),
                                                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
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
                                                                        'S.No: ${(index + 1).toString().padLeft(2, '0')}',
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
                                                                          color: company.status.toLowerCase() == 'active'
                                                                              ? const Color(0xFF28C76F).withOpacity(0.1)
                                                                              : const Color(0xFFFF0000).withOpacity(0.1),
                                                                          borderRadius: BorderRadius.circular(16),
                                                                        ),
                                                                        alignment: Alignment.center,
                                                                        child: Text(
                                                                          company.status.toLowerCase() == 'active' ? 'Active' : 'Inactive',
                                                                          style: GoogleFonts.inter(
                                                                            color: company.status.toLowerCase() == 'active'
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
                                                                          child: Text('Account Title', style: GoogleFonts.inter(fontWeight: FontWeight.w400)),
                                                                        ),
                                                                        const SizedBox(width: 36),
                                                                        Expanded(
                                                                          child: Text(company.accountTitle, style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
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
                                                                          child: Text(company.courierAcno, style: GoogleFonts.inter(fontWeight: FontWeight.w300)),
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
                                                                          child: Text('Courier', style: GoogleFonts.inter(fontWeight: FontWeight.w400, color: Colors.black)),
                                                                        ),
                                                                        SizedBox(
                                                                          width: (() {
                                                                            final compactNames = {'blue ex', 'tcs', 'leopards', 'trax', 'postex', 'tqs', 'm&p', 'daewoo express', 'fly courier', 'barqraftar', 'postex partner','stallion'};
                                                                            final name = company.courierName?.trim().toLowerCase() ?? '';
                                                                            if (name == 'tqs' || name == 'm&p') {
                                                                              return 17.0;
                                                                            }
                                                                            if (name == 'trax' || name == 'daewoo express') {
                                                                              return 29.0;
                                                                            }
                                                                            if (name =='postex partner') {
                                                                              return 27.0;
                                                                            }
                                                                            return compactNames.contains(name) ? 24.0 : 34.0;
                                                                          })(),
                                                                        ),
                                                                        company.courierName != null && company.courierName.toString().isNotEmpty
                                                                            ? CourierLogoWidget(
                                                                                pngUrl: company.courierName.toString(),
                                                                                courierId: company.courierId,
                                                                                accountTitle: company.accountTitle,
                                                                                width: 78,
                                                                                height: 36,
                                                                                fit: BoxFit.contain,
                                                                              )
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
                                                                          child: Text('Default', style: GoogleFonts.inter(fontWeight: FontWeight.w400, color: Colors.black)),
                                                                        ),
                                                                        const SizedBox(width: 36),
                                                                        Container(
                                                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                                                          decoration: BoxDecoration(
                                                                            color: company.isDefault == '1'
                                                                                ? const Color(0xFF28C76F).withOpacity(0.1)
                                                                                : const Color(0xFFFF0000).withOpacity(0.1),
                                                                            borderRadius: BorderRadius.circular(16),
                                                                          ),
                                                                          child: Text(
                                                                            company.isDefault == '1' ? 'Yes' : 'No',
                                                                            style: GoogleFonts.inter(
                                                                              color: company.isDefault == '1'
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
                                                                  ),
                                                                ],
                                                              ),
                                                              const SizedBox(height: 20), 
                                                              if (company.accountTitle.toLowerCase().trim() != 'managed') ...[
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
                                                                                                                                                                     onTap: () async {
                                                                                                                                                                         final result = await Get.to(() => AddCourierCompanyScreen(courierAccount: company, isEdit: true));
                                                                                     if (result == true) {
                                                                                       await _fetchCompanies();
                                                                                       setState(() {});
                                                                                     }
                                                                                  },
                                                                                  child: Row(
                                                                                    children: [
                                                                                      SvgPicture.asset(
                                                                                        'assets/Edit.svg',
                                                                                        width: 20,
                                                                                        height: 20,
                                                                                        color: const Color(0xFF007AFF),
                                                                                      ),
                                                                                      const SizedBox(width: 4),
                                                                                      Text('Edit', style: GoogleFonts.inter(color: Colors.black, fontWeight: FontWeight.w500)),
                                                                                    ],
                                                                                  ),
                                                                                ),
                                                                                const SizedBox(width: 24),
                                                                                GestureDetector(
                                                                                  onTap: () {
                                                                                    _showDeleteConfirmation(context, () {
                                                                                      _deleteCourier(context, company);
                                                                                    });
                                                                                  },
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
                                                              ],
                                                              if (company.accountTitle.toLowerCase().trim() == 'managed')
                                                                const SizedBox(height: 0)
                                                              else ...[
                                                                const SizedBox(height: 8),
                                                                GestureDetector(
                                                                  onTap: () {
                                                                    _showCourierDetailsBottomSheet(context, company);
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
                                                            ],
                                                          ),
                                                        ),
                                                        SizedBox(
                                                          height: company.accountTitle.toLowerCase().trim() == 'managed' ? 2 : 8,
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                              ),
                            ],
                          ),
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
          onOrderListTap: () => Get.to(() => OrderListScreen(from: 'courier_companies')),
          onReportsTap: () => Get.to(() => report.ReportsScreen(from: 'courier_companies')),
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 100,
            child: Text(label, style: GoogleFonts.inter(fontWeight: FontWeight.w400), textAlign: TextAlign.left),
          ),
          const SizedBox(width: 36),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(value, style: GoogleFonts.inter(fontWeight: FontWeight.w300), textAlign: TextAlign.left),
            ),
          ),
        ],
      ),
    );
  }

  Widget _navBarItem(IconData icon, String label, String route) {
    return InkWell(
      onTap: () {
        Get.offAllNamed(route);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 28, color: const Color(0xFF0A2A3A)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF0A2A3A))),
        ],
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
                  'You want to delete this courier company',
                  style: TextStyle(fontWeight: FontWeight.w400, fontSize: 15, color: Color(0xFF8E8E93)),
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

  void _deleteCourier(BuildContext context, CourierAccount company) async {
    try {
      final acno = _authService.getCurrentAcno();
      if (acno == null) {
        customSnackBar('Error', 'User not logged in');
        return;
      }

      final success = await _courierService.deleteCourier(company.id.toString(), acno);
      if (success) {
        customSnackBar('Success', 'Courier company deleted successfully');
        await _fetchCompanies();
      } else {
        customSnackBar('Error', 'Failed to delete courier company');
      }
    } catch (e) {
      customSnackBar('Error', 'Failed to delete courier company: ${e.toString()}');
    }
  }

  void _showCourierDetailsBottomSheet(BuildContext context, CourierAccount company) async {
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return const Center(
          child: CircularProgressIndicator(color: Color(0xFF007AFF)),
        );
      },
    );

    try {
      
      Navigator.of(context).pop();

      
      final courierDetails = {
        'id': company.id,
        'account_title': company.accountTitle,
        'account_no': company.courierAcno,
        'account_user': company.courierUser,
        'account_password': company.courierPassword,
        'apikey': company.courierApikey,
        'status': company.status,
        'default': company.isDefault,
        'courier_name': company.courierName,
        'courier_id': company.courierId,
        'acno': company.acno,
        'created_at': 'N/A',
        'updated_at': 'N/A',
      };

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
                                Text(
                                  'Courier Details',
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
                                    color: company.status.toLowerCase() == 'active'
                                        ? const Color(0xFF28C76F).withOpacity(0.1)
                                        : const Color(0xFFFF0000).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    company.status.toLowerCase() == 'active' ? 'Active' : 'Inactive',
                                    style: GoogleFonts.inter(
                                      color: company.status.toLowerCase() == 'active'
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
                        _courierDetailRow('Account Title', courierDetails['account_title'] ?? ''),
                        SizedBox(height: 10),
                        // Only show account details if account is not managed
                        if (courierDetails['account_title']?.toString().toLowerCase().trim() != 'managed') ...[
                          _courierDetailRow('Account No', courierDetails['account_no'] ?? ''),
                          SizedBox(height: 10),
                          _courierDetailRow('Account User', courierDetails['account_user'] ?? ''),
                          SizedBox(height: 10),
                          _courierDetailRow('Account Password', courierDetails['account_password'] ?? ''),
                          SizedBox(height: 10),
                          _courierDetailRow('API Key', courierDetails['apikey'] ?? ''),
                          SizedBox(height: 10),
                        ],
                        _courierDetailRow('Default', courierDetails['default'] == '1' ? 'Y' : 'N'),
                        SizedBox(height: 10),
                        _courierDetailRow('Courier Name', courierDetails['courier_name'] ?? ''),
                        SizedBox(height: 10),
                        _courierDetailRow('Account Number', courierDetails['acno'] ?? ''),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
    } catch (e) {
      
      Navigator.of(context).pop();
      customSnackBar('Error', 'Failed to load courier details: ${e.toString()}');
    }
  }

  Widget _courierDetailRow(String label, String value) {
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
} 