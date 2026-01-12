import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../models/courier_account.dart';
import '../services/courier_service.dart';
import '../services/auth_service.dart';
import '../widgets/connectivity_wrapper.dart';
import 'add_courier_company_screen.dart';
import '../utils/Layout/app_bottom_bar.dart';
import '../utils/custom_snackbar.dart';
import '../widgets/courier_logo_widget.dart';
import '../widgets/cropped_courier_logo_widget.dart';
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
                                                            padding: const EdgeInsets.only(top: 24, bottom: 12, left: 16, right: 16),
                                                          child: Stack(
                                                            children: [
                                                              // Top right status badge
                                                              Positioned(
                                                                top: 0,
                                                                right: 0,
                                                                child: Container(
                                                                  constraints: const BoxConstraints(minWidth: 60, maxWidth: 90),
                                                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                                                  decoration: BoxDecoration(
                                                                    color: company.status.toLowerCase() == 'active'
                                                                        ? const Color(0xFF28C76F).withOpacity(0.15)
                                                                        : const Color(0xFFFF0000).withOpacity(0.12),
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
                                                              ),
                                                              // Main content
                                                              Column(
                                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                                children: [
                                                                  // Add extra spacing to match Add Courier Company
                                                                  const SizedBox(height: 8),
                                                                  Row(
                                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                                    children: [
                                                                      // Account Title
                                                                      Expanded(
                                                                        child: Text(
                                                                          company.accountTitle,
                                                                          style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 16, color: Colors.black),
                                                                          maxLines: 1,
                                                                          overflow: TextOverflow.ellipsis,
                                                                        ),
                                                                      ),
                                                                      // (Status badge handled by Positioned)
                                                                    ],
                                                                  ),
                                                                  const SizedBox(height: 6),
                                                                  // Account No
                                                                  Text(
                                                                    'AC ${company.courierAcno}',
                                                                    style: GoogleFonts.inter(fontWeight: FontWeight.w400, fontSize: 14, color: Colors.black87),
                                                                    maxLines: 1,
                                                                    overflow: TextOverflow.ellipsis,
                                                                  ),
                                                                  const SizedBox(height: 2),
                                                                  // Default
                                                                  Text(
                                                                    'Default: ${company.isDefault == '1' ? 'Y' : 'N'}',
                                                                    style: GoogleFonts.inter(fontWeight: FontWeight.w400, fontSize: 14, color: Colors.black87),
                                                                  ),
                                                                  const SizedBox(height: 12),
                                                                  Row(
                                                                    crossAxisAlignment: CrossAxisAlignment.end,
                                                                    children: [
                                                                      // Cropped left-aligned logo
                                                                      if (company.courierName != null && company.courierName.toString().isNotEmpty)
                                                                        CroppedCourierLogoWidget(
                                                                          pngUrl: company.courierName,
                                                                          courierId: company.courierId,
                                                                          accountTitle: company.accountTitle,
                                                                          width: 78,
                                                                          height: 32,
                                                                          fit: BoxFit.contain,
                                                                          leftCrop: 0, // Adjusted for better left alignment
                                                                        )
                                                                      else
                                                                        const SizedBox(width: 78, height: 32),
                                                                      const Spacer(),
                                                                      // Bottom right: View Details button
                                                                      GestureDetector(
                                                                        onTap: () {
                                                                          _showCourierDetailsBottomSheet(context, company);
                                                                        },
                                                                        child: Padding(
                                                                          padding: const EdgeInsets.only(bottom: 2.0),
                                                                          child: Text(
                                                                            'View Details',
                                                                            style: GoogleFonts.inter(
                                                                              color: const Color(0xFF007AFF),
                                                                              fontWeight: FontWeight.w600,
                                                                              fontSize: 14,
                                                                              decoration: TextDecoration.underline,
                                                                              decorationColor: const Color(0xFF007AFF),
                                                                            ),
                                                                          ),
                                                                        ),
                                                                      ),
                                                                    ],
                                                                  ),
                                                                ],
                                                              ),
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
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        floatingActionButton: MediaQuery.of(context).viewInsets.bottom == 0
            ? const LayoutFAB(
                from: 'courier_companies',
                useNavigatorRemoveUntil: true,
                horizontalOffset: 8.0,
              )
            : null,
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
                        ],
                        _courierDetailRow('Default', courierDetails['default'] == '1' ? 'Y' : 'N'),
                        SizedBox(height: 10),
                        _courierDetailRow('Courier Name', courierDetails['courier_name'] ?? ''),
                        SizedBox(height: 10),
                        _courierDetailRow('Account Number', courierDetails['acno'] ?? ''),
                        // Actions row: only if not managed
                        if (courierDetails['account_title']?.toString().toLowerCase().trim() != 'managed')
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 100,
                                child: Text(
                                  'Actions',
                                  style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 15, color: Color(0xFF0A2A3A)),
                                ),
                              ),
                              const SizedBox(width: 26),
                              TextButton.icon(
                                onPressed: () {
                                  Navigator.of(context).pop();
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (context) => AddCourierCompanyScreen(
                                        courierAccount: company,
                                        isEdit: true,
                                      ),
                                    ),
                                  );
                                },
                                icon: SvgPicture.asset(
                                  'assets/Edit.svg',
                                  width: 20,
                                  height: 20,
                                  color: Color(0xFF007AFF),
                                ),
                                label: const Text('Edit', style: TextStyle(color: Color(0xFF007AFF))),
                              ),
                              const SizedBox(width: 8),
                              TextButton.icon(
                                onPressed: () {
                                  // Call delete logic here
                                  _showDeleteConfirmation(context, () => _deleteCourier(context, company));
                                },
                                icon: SvgPicture.asset(
                                  'assets/Delete.svg',
                                  width: 20,
                                  height: 20,
                                  color: Color(0xFFFF3B30),
                                ),
                                label: const Text('Delete', style: TextStyle(color: Color(0xFFFF3B30))),
                              ),
                            ],
                          ),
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