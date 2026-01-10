import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'report.dart' as report;
import 'order_list_screen.dart' as order_list;
import '../utils/Layout/app_bottom_bar.dart';
import '../services/load_sheet_service.dart';
import '../services/auth_service.dart';
import '../widgets/connectivity_wrapper.dart';
import '../models/load_sheet_model.dart';
import '../utils/custom_snackbar.dart';
import '../widgets/custom_date_selector.dart';
import '../widgets/courier_logo_widget.dart';
import '../widgets/cropped_courier_logo_widget.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../services/courier_service.dart';
import '../models/courier_account.dart';
import 'package:dio/dio.dart';
import '../config/api_config.dart';
import 'create_loadsheet_screen.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'loadsheet_details_screen.dart';
import '../widgets/transition.dart';

class SingleSelectList extends StatefulWidget {
  final List<CourierAccount> items;
  final CourierAccount? selectedItem;
  final ValueChanged<CourierAccount> onSelected;
  const SingleSelectList({
    required this.items,
    required this.selectedItem,
    required this.onSelected,
  });

  @override
  State<SingleSelectList> createState() => SingleSelectListState();
}

class SingleSelectListState extends State<SingleSelectList> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final filteredItems = widget.items
        .where(
          (item) =>
              item.courierName.toLowerCase().contains(_search.toLowerCase()),
        )
        .toList();
    return Column(
      children: [
        TextField(
          decoration: InputDecoration(
            hintText: 'Search',
            prefixIcon: Icon(Icons.search_rounded, color: Colors.black),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          ),
          onChanged: (val) => setState(() => _search = val),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 200,
          child: AnimatedListViewSeparated(
            itemCount: filteredItems.length,
            separatorBuilder: (_, __) => Container(
              height: 1,
              color: Colors.black.withOpacity(0.08),
              margin: const EdgeInsets.symmetric(horizontal: 8),
            ),
            itemBuilder: (context, i) {
              final item = filteredItems[i];
              final isSelected = widget.selectedItem?.id == item.id;
              return ListTile(
                title: Text(item.courierName),
                trailing: isSelected
                    ? const Icon(
                        Icons.arrow_forward_ios_rounded,
                        color: Color(0xFF007AFF),
                        size: 18,
                      )
                    : null,
                onTap: () => widget.onSelected(item),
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
    );
  }
}

class MultiSelectDialog extends StatefulWidget {
  final String title;
  final List<String> items;
  final List<String> initialSelected;
  const MultiSelectDialog({
    required this.title,
    required this.items,
    required this.initialSelected,
  });

  @override
  State<MultiSelectDialog> createState() => MultiSelectDialogState();
}

class MultiSelectDialogState extends State<MultiSelectDialog> {
  late List<String> _selected;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _selected = List<String>.from(widget.initialSelected);
  }

  @override
  Widget build(BuildContext context) {
    final filteredItems = widget.items
        .where((item) => item.toLowerCase().contains(_search.toLowerCase()))
        .toList();
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 24),
      child: AnimationLimiter(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxHeight = MediaQuery.of(context).size.height * 0.5;
            return ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: maxHeight,
                minWidth: 300,
                maxWidth: 400,
              ),
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: AnimationConfiguration.toStaggeredList(
                      duration: const Duration(milliseconds: 400),
                      childAnimationBuilder: (widget) => SlideAnimation(
                        verticalOffset: 30.0,
                        child: FadeInAnimation(child: widget),
                      ),
                      children: [
                        Text(
                          widget.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Colors.black,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          decoration: InputDecoration(
                            hintText: 'Search',
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              color: Colors.black,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onChanged: (val) => setState(() => _search = val),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 200,
                          child: AnimatedListViewSeparated(
                            itemCount: filteredItems.length,
                            separatorBuilder: (_, __) => Container(
                              height: 1,
                              color: Colors.black.withOpacity(0.08),
                              margin: const EdgeInsets.symmetric(horizontal: 8),
                            ),
                            itemBuilder: (context, i) {
                              final item = filteredItems[i];
                              final isChecked = _selected.contains(item);
                              return ListTile(
                                title: Text(item),
                                trailing: isChecked
                                    ? const Icon(
                                        Icons.check_circle_rounded,
                                        color: Color(0xFF007AFF),
                                      )
                                    : const Icon(
                                        Icons.radio_button_unchecked_rounded,
                                        color: Colors.grey,
                                      ),
                                onTap: () {
                                  setState(() {
                                    if (isChecked) {
                                      _selected.remove(item);
                                    } else {
                                      _selected.add(item);
                                    }
                                  });
                                },
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(0xFF007AFF),
                          ),
                          onPressed: () {
                            Navigator.of(
                              context,
                            ).pop(List<String>.from(_selected));
                          },
                          child: const Text(
                            'OK',
                            style: TextStyle(color: Colors.white),
                          ),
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
    );
  }
}

class LoadSheetScreen extends StatefulWidget {
  const LoadSheetScreen({Key? key}) : super(key: key);

  @override
  State<LoadSheetScreen> createState() => _LoadSheetScreenState();
}

class _LoadSheetScreenState extends State<LoadSheetScreen> {
  final LoadSheetService _loadSheetService = LoadSheetService();
  final AuthService _authService = Get.find<AuthService>();

  List<LoadSheetModel> _loadSheets = [];
  bool _isRefreshing = false;
  bool isLoading = false;
  String? _currentAcno;

  String? _searchQuery;
  List<LoadSheetModel> _filteredLoadSheets = [];
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  List<String> _selectedCouriers = [];
  String? _selectedCourierId;
  String? _selectedCustomerCourierId;
  List<String> _courierOptions = [];
  bool _isLoadingCouriers = false;

  DateTime _startDate = DateTime.now().subtract(const Duration(days: 3));
  DateTime _endDate = DateTime.now();

  static Map<String, dynamic>? _lastParams;
  static List<LoadSheetModel>? _cachedLoadSheets;

  @override
  void initState() {
    super.initState();

    _filteredLoadSheets = [];
    _loadLoadSheets();
    _searchController.addListener(_onSearchChanged);
    _searchFocusNode.addListener(() {
      if (!_searchFocusNode.hasFocus) {
        setState(() {});
      }
    });
    _fetchCouriers();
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

  Future<void> _loadCurrentUserAcno() async {
    final user = _authService.currentUser.value;
    if (user != null) {
      setState(() {
        _currentAcno = user.acno;
      });
      await _loadLoadSheets(force: true);
    }
  }

  void _clearCache() {
    _lastParams = null;
    _cachedLoadSheets = null;
    // Also clear filtered results to ensure fresh data
    _filteredLoadSheets = [];
  }

  void _clearAllCaches() {
    _lastParams = null;
    _cachedLoadSheets = null;
    _filteredLoadSheets = [];
    _loadSheets = [];
    // Force rebuild
    setState(() {});
  }

  Future<void> forceRefresh() async {
    _clearAllCaches(); // Use more aggressive cache clearing
    await _loadLoadSheets(force: true);
    _applySearch(); // Ensure search filters are reapplied after refresh
  }

  Future<void> _refreshAfterOperation() async {
    _clearAllCaches();
    await _loadLoadSheets(force: true);
    _applySearch();
  }

  Future<void> _loadLoadSheets({bool force = false}) async {
    final acno = _currentAcno ?? _authService.getCurrentAcno();
    if (acno == null) return;

    // Clear cache if force refresh is requested
    if (force) {
      _lastParams = null;
      _cachedLoadSheets = null;
      _filteredLoadSheets = [];
    }

    final params = {
      'acno': acno,
      'startDate': _startDate.toIso8601String().split('T')[0],
      'endDate': _endDate.toIso8601String().split('T')[0],
      'courierId': _selectedCourierId != null
          ? int.tryParse(_selectedCourierId!)
          : null,
      'customerCourierId': _selectedCustomerCourierId != null
          ? int.tryParse(_selectedCustomerCourierId!)
          : null,
    };

    if (!force &&
        _lastParams != null &&
        _cachedLoadSheets != null &&
        _lastParams.toString() == params.toString()) {
      setState(() {
        _loadSheets = List<LoadSheetModel>.from(_cachedLoadSheets!);
        _applySearch();
      });
      return;
    }

    setState(() {
      isLoading = true;
    });

    _lastParams = params;
    try {
      final loadSheets = await _loadSheetService.getLoadSheets(
        acno: acno,
        startDate: _startDate.toIso8601String().split('T')[0],
        endDate: _endDate.toIso8601String().split('T')[0],
        courierId: _selectedCourierId != null
            ? int.tryParse(_selectedCourierId!)
            : null,
        customerCourierId: _selectedCustomerCourierId != null
            ? int.tryParse(_selectedCustomerCourierId!)
            : null,
      );

      setState(() {
        _loadSheets = loadSheets;
        _cachedLoadSheets = List<LoadSheetModel>.from(loadSheets);
        _applySearch();
      });
    } catch (e) {
      print('❌ Error fetching load sheets: $e');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  void _applySearch() {
    if (_searchQuery != null && _searchQuery!.isNotEmpty) {
      final query = _searchQuery!.toLowerCase();
      _filteredLoadSheets = _loadSheets.where((sheet) {
        return sheet.sheetNo.toLowerCase().contains(query) ||
            sheet.courierName.toLowerCase().contains(query) ||
            (sheet.courierId?.toLowerCase() ?? '').contains(query) ||
            (sheet.consignmentNo ?? '').toLowerCase().contains(query) ||
            sheet.accountTitle.toLowerCase().contains(query);
      }).toList();
    } else {
      _filteredLoadSheets = _loadSheets;
    }

    if (_selectedCouriers.isNotEmpty) {
      _filteredLoadSheets = _filteredLoadSheets.where((sheet) {
        final sheetCourierName = sheet.courierName.toLowerCase().trim();
        final sheetAccountTitle = sheet.accountTitle.toLowerCase().trim();

        bool hasMatch = _selectedCouriers.any((selectedCourier) {
          final filterCourier = selectedCourier.toLowerCase().trim();

          if (filterCourier.contains('managed')) {
            return sheetAccountTitle.contains('managed');
          } else {
            bool courierMatches =
                sheetCourierName.contains(filterCourier) ||
                filterCourier.contains(sheetCourierName);

            if (courierMatches) {
              return !sheetAccountTitle.contains('managed');
            }
            return false;
          }
        });

        return hasMatch;
      }).toList();
    }
  }

  Future<void> _selectDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
      builder: (context, child) {
        return SafeArea(child: child ?? const SizedBox.shrink());
      },
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
      await _loadLoadSheets(force: true);
    }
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

          foregroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: Colors.black,
              size: 22,
            ),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: const Text(
            'Load Sheet',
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
            child: Container(height: 1, color: Colors.grey[300]),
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
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => LoadSheetFilterScreen(
                      initialCourier:
                          (_selectedCouriers.isNotEmpty &&
                              _selectedCourierId != null &&
                              _selectedCustomerCourierId != null)
                          ? {
                              'customer_courier_id': _selectedCustomerCourierId,
                              'courier_id': _selectedCourierId,
                              'courier_name': _selectedCouriers.first,
                            }
                          : null,
                      onApply: (courier) async {
                        setState(() {
                          _selectedCouriers = [courier['courier_name'] ?? ''];
                          _selectedCourierId = courier['courier_id'];
                          _selectedCustomerCourierId =
                              courier['customer_courier_id'];
                        });

                        await _loadLoadSheets(force: true);
                        _applySearch(); // Apply filters to the loaded data
                        customSnackBar(
                          'Success',
                          'Filters applied successfully',
                        );
                      },
                      onReset: () async {
                        setState(() {
                          _selectedCouriers = [];
                          _selectedCourierId = null;
                          _selectedCustomerCourierId = null;
                        });
                        await _loadLoadSheets(force: true);
                        _applySearch(); // Apply filters to the loaded data
                        customSnackBar('Success', 'Filters cleared');
                      },
                    ),
                  ),
                );
              },
            ),
            IconButton(
              icon: SvgPicture.asset(
                'assets/Calender.svg',
                width: 24,
                height: 24,
                color: Colors.black,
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
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(20),
                          ),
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
                  await _loadLoadSheets(force: true);
                  _applySearch(); // Apply filters after date change
                }
              },
            ),
          ],
        ),
        body: isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFF007AFF)),
              )
            : GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () {
                  FocusScope.of(context).unfocus();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4, top: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _getDateRangeFormatted(),
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                                color: Colors.black,
                              ),
                            ),
                            GestureDetector(
                              onTap: () async {
                                final result = await Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => CreateLoadsheetScreen(),
                                  ),
                                );

                                if (result == true) {
                                  await _loadLoadSheets(force: true);
                                }
                              },
                              child: Text(
                                'Add Loadsheet',
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w500,
                                  fontSize: 14,
                                  color: Color(0xFF007AFF),
                                ),
                              ),
                            ),
                          ],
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
                            contentPadding: EdgeInsets.symmetric(
                              vertical: 0,
                              horizontal: 14,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: Color(0xFF007AFF),
                                width: 2,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),

                      if (_selectedCouriers.isNotEmpty &&
                          _selectedCouriers.first.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.blue.withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.filter_list_rounded,
                                size: 16,
                                color: Colors.blue[700],
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Courier: ${_selectedCouriers.join(", ")} (${_selectedCouriers.isNotEmpty ? _loadSheets.where((sheet) => _selectedCouriers.contains(sheet.courierName)).length : _loadSheets.length})',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.blue[700],
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: () async {
                                  setState(() {
                                    _selectedCouriers = [];
                                    _selectedCourierId = null;
                                    _selectedCustomerCourierId = null;
                                  });
                                  await _loadLoadSheets(force: true);
                                  customSnackBar('Success', 'Filters cleared');
                                },
                                child: Icon(
                                  Icons.clear_rounded,
                                  size: 16,
                                  color: Colors.blue[700],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      Expanded(child: _buildBody()),
                    ],
                  ),
                ),
              ),
        bottomNavigationBar: AppBottomBar(
          selectedIndex: 3,
          onOrderListTap: () =>
              Get.to(() => order_list.OrderListScreen(from: 'loadsheet')),
          onReportsTap: () =>
              Get.to(() => report.ReportsScreen(from: 'loadsheet')),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        floatingActionButton: MediaQuery.of(context).viewInsets.bottom == 0
            ? const LayoutFAB(
                from: 'loadsheet',
                useNavigatorRemoveUntil: true,
                horizontalOffset: 8.0,
              )
            : null,
      ),
    );
  }

  Widget _buildBody() {
    if (_isRefreshing) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF007AFF)),
      );
    }

    final list =
        (_searchQuery != null && _searchQuery!.isNotEmpty ||
            _selectedCouriers.isNotEmpty)
        ? _filteredLoadSheets
        : _loadSheets;
    if (list.isEmpty) {
      return const Center(
        child: Text(
          'No data found',
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _manualRefresh,
      child: AnimatedListViewSeparated(
        padding: const EdgeInsets.only(bottom: 120, top: 12),
        itemCount: list.length,
        physics: const AlwaysScrollableScrollPhysics(),
        separatorBuilder: (context, i) => const SizedBox(height: 8),
        itemBuilder: (context, i) {
          final sheet = list[i];
          return Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F5F7),
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.only(top: 4, bottom: 4),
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
                          sheet.sheetNo,
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    Column(
                      children: [
                        const SizedBox(height: 6),
                        Container(
                          constraints: const BoxConstraints(
                            minWidth: 50,
                            maxWidth: 80,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF28C76F).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Active',
                            style: GoogleFonts.inter(
                              color: const Color(0xFF28C76F),
                              fontWeight: FontWeight.w500,
                              fontSize: 12,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _formatDate(sheet.createdAt),
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w400,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Shipment ${sheet.shipmentCount}',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w400,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    CroppedCourierLogoWidget(
                      pngUrl: sheet.courierName,
                      courierId: sheet.courierId,
                      accountTitle: sheet.accountTitle,
                      width: 78,
                      height: 32,
                      fit: BoxFit.contain,
                      leftCrop: 8, // Adjust this value as needed
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => _openLoadSheetDetailsSheet(sheet),
                      child: Text(
                        'View Details',
                        style: GoogleFonts.inter(
                          color: const Color(0xFF007AFF),
                          fontWeight: FontWeight.w500,
                          decoration: TextDecoration.underline,
                          decorationColor: const Color(0xFF007AFF),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      const monthNames = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      final month = monthNames[date.month - 1];
      return '${date.day}-${month}-${date.year}';
    } catch (e) {
      return dateString;
    }
  }

  String _getDateRangeText() {
    final now = DateTime.now();
    final difference = now.difference(_startDate).inDays;

    if (difference == 0) {
      return 'Today';
    } else if (difference == 1) {
      return 'L';
    } else if (difference <= 7) {
      return '';
    } else if (difference <= 30) {
      final weeks = (difference / 7).round();
      return '';
    } else if (difference <= 365) {
      final months = (difference / 30).round();
      return '';
    } else {
      final years = (difference / 365).round();
      return '';
    }
  }

  String _getDateRangeFormatted() {
    String format(DateTime d) =>
        '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';
    return '${format(_startDate)} to ${format(_endDate)}';
  }
  void _openLoadSheetDetailsSheet(LoadSheetModel sheet) {
    _showLoadSheetDetailsBottomSheet(
      context,
      sheet,
      onEdit: () async {
        await _refreshAfterOperation();
      },
      onDelete: () async {
        await _deleteLoadSheet(sheet);
      },
    );
  }

  Future<void> _showLoadSheetEditDialog(LoadSheetModel sheet) async {
    final details = await _fetchLoadSheetSingle(sheet.sheetNo);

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
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Loadsheet Details',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              fontFamily: 'SF Pro Display',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            constraints: const BoxConstraints(
                              minWidth: 90,
                              maxWidth: 140,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: () {
                                final status = details?['order_status']
                                    ?.toString()
                                    .toLowerCase();
                                if (status == 'cancelled' ||
                                    status == 'deleted')
                                  return Colors.red;
                                if (status == 'booked')
                                  return Color(0xFF8e24aa);
                                if (status == 'new') return Color(0xFF1DA1F2);
                                if (status == 'pickup ready')
                                  return Color(0xFF43A047);
                                return Colors.grey;
                              }(),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              details?['order_status']?.toString().capitalize ??
                                  '',
                              style: GoogleFonts.inter(
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                                fontSize: 15,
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
                  _orderDetailRow('ID', details?['id'] ?? ''),
                  SizedBox(height: 10),
                  _orderDetailRow(
                    'Loadsheet ID',
                    details?['loadsheet_id'] ?? '',
                  ),
                  SizedBox(height: 10),
                  _orderDetailRow('Account No', details?['acno'] ?? ''),
                  SizedBox(height: 10),
                  _orderDetailRow('Order ID', details?['order_id'] ?? ''),
                  SizedBox(height: 10),
                  _orderDetailRow(
                    'Consignment No',
                    details?['consignment_no'] ?? '',
                  ),
                  SizedBox(height: 10),
                  _orderDetailRow('Courier ID', details?['courier_id'] ?? ''),
                  SizedBox(height: 10),
                  _orderDetailRow(
                    'Customer Courier ID',
                    details?['customer_courier_id'] ?? '',
                  ),
                  SizedBox(height: 10),
                  _orderDetailRow('Status', details?['status'] ?? ''),
                  SizedBox(height: 10),
                  _orderDetailRow('Is Deleted', details?['is_deleted'] ?? ''),
                  SizedBox(height: 10),
                  _orderDetailRow('Created At', details?['created_at'] ?? ''),
                  SizedBox(height: 10),
                  _orderDetailRow('Updated At', details?['updated_at'] ?? ''),
                  SizedBox(height: 10),
                  _orderDetailRow(
                    'Order Last Status ID',
                    details?['order_last_status_id'] ?? '',
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 90,
                        child: Text(
                          'Actions',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w400,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      const SizedBox(width: 36),
                      GestureDetector(
                        onTap: () async {
                          final orderIdStr =
                              details?['order_id']?.toString() ?? '';
                          final consignmentNo =
                              details?['consignment_no']?.toString() ?? '';
                          final orderId = int.tryParse(orderIdStr);
                          if (orderId == null || consignmentNo.isEmpty) {
                            customSnackBar(
                              'Error',
                              'Invalid order ID or consignment no',
                            );
                            return;
                          }
                          final result = await _deleteLoadSheetByApi(
                            orderId,
                            consignmentNo,
                          );
                          if (result['success']) {
                            customSnackBar('Success', result['message']);
                            Navigator.of(context).pop();
                            await _loadLoadSheets(force: true);
                          } else {
                            customSnackBar(
                              'Error',
                              'Failed to delete load sheet',
                            );
                          }
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.delete_rounded,
                              color: Color(0xFF007AFF),
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Delete',
                              style: GoogleFonts.inter(
                                color: Color(0xFF007AFF),
                                fontWeight: FontWeight.w500,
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
          ),
        );
      },
    );
  }

  Widget _orderDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: GoogleFonts.inter(fontWeight: FontWeight.w400, fontSize: 13),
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

  void _showLoadSheetDetails(LoadSheetModel sheet) async {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return FutureBuilder<Map<String, dynamic>?>(
          future: _fetchLoadSheetSingle(sheet.sheetNo),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(
                  child: CircularProgressIndicator(color: Color(0xFF007AFF)),
                ),
              );
            }
            if (snapshot.hasError || snapshot.data == null) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(
                  child: Text(
                    'Failed to load details',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              );
            }
            final details = snapshot.data!;
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Tracking Details',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'SF Pro Display',
                          ),
                        ),
                        Row(
                          children: [
                            IconButton(
                              icon: const Icon(
                                Icons.delete_rounded,
                                color: Colors.red,
                              ),
                              tooltip: 'Delete',
                              onPressed: () async {
                                final orderIdStr =
                                    details['order_id']?.toString() ?? '';
                                final consignmentNo =
                                    details['consignment_no']?.toString() ?? '';
                                final orderId = int.tryParse(orderIdStr);
                                if (orderId == null || consignmentNo.isEmpty) {
                                  customSnackBar(
                                    'Error',
                                    'Invalid order ID or consignment no',
                                  );
                                  return;
                                }
                                final result = await _deleteLoadSheetByApi(
                                  orderId,
                                  consignmentNo,
                                );
                                if (result['success']) {
                                  customSnackBar('Success', result['message']);
                                  Navigator.of(context).pop();
                                  await _loadLoadSheets(force: true);
                                } else {
                                  customSnackBar('Error', result['message']);
                                }
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _defListRow('ID', details['id'] ?? ''),
                    _defListRow('Loadsheet ID', details['loadsheet_id'] ?? ''),
                    _defListRow('Account No', details['acno'] ?? ''),
                    _defListRow('Order ID', details['order_id'] ?? ''),
                    _defListRow(
                      'Consignment No',
                      details['consignment_no'] ?? '',
                    ),
                    _defListRow('Courier ID', details['courier_id'] ?? ''),
                    _defListRow(
                      'Customer Courier ID',
                      details['customer_courier_id'] ?? '',
                    ),
                    _defListRow('Status', details['status'] ?? ''),
                    _defListRow('Order Status', details['order_status'] ?? ''),
                    _defListRow('Created At', details['created_at'] ?? ''),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<Map<String, dynamic>?> _fetchLoadSheetSingle(String sheetNo) async {
    try {
      final intSheetNo = int.tryParse(sheetNo) ?? sheetNo;
      final response = await Dio().post(
        ApiConfig.getEndpointUrl(ApiConfig.loadSheetSingleEndpoint),
        data: {'sheet_no': intSheetNo},
        options: Options(headers: {'Content-Type': 'application/json'}),
      );

      if (response.statusCode == 200 &&
          response.data['status'] == 1 &&
          response.data['payload'] is List &&
          response.data['payload'].isNotEmpty) {
        return Map<String, dynamic>.from(response.data['payload'][0]);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  void _showDeleteLoadSheetDialog(BuildContext context, LoadSheetModel sheet) {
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
                        onPressed: () => Navigator.of(context).pop(false),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFF3F4F6),
                          foregroundColor: const Color(0xFF111827),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text(
                          'No',
                          style: TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          Navigator.of(context).pop(true);
                          await _deleteLoadSheet(sheet);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF007AFF),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text(
                          'Yes',
                          style: TextStyle(fontWeight: FontWeight.w500),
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

  Future<void> _deleteLoadSheet(LoadSheetModel sheet) async {
    try {
      final detailsList = await _getLoadSheetDetails(sheet.sheetNo);

      if (detailsList == null || detailsList.isEmpty) {
        customSnackBar(
          'Error',
          'Failed to fetch load sheet details for deletion',
        );
        return;
      }

      final details = detailsList.first;

      final orderId = int.tryParse(details['order_id']?.toString() ?? '');
      final consignmentNo = details['consignment_no']?.toString() ?? '';

      if (consignmentNo.isEmpty) {
        customSnackBar(
          'Error',
          'Consignment number not available for deletion',
        );

        return;
      }

      if (orderId == null) {
        customSnackBar('Error', 'Invalid order ID for deletion');

        return;
      }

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
        customSnackBar(
          'Success',
          response.data['message'] ?? 'Load sheet deleted successfully!',
        );

        await _loadLoadSheets(force: true);
      } else {
        customSnackBar('Error', 'Failed to delete load sheet');
      }
    } catch (e) {
      print('Exception in delete load sheet: $e');
      customSnackBar('Error', 'Failed to delete load sheet');
    }
  }

  static Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Text(label, style: _labelStyle),
          const SizedBox(width: 32),
          Text(value, style: _valueStyle),
        ],
      ),
    );
  }

  Future<void> _fetchCouriers() async {
    setState(() {
      _isLoadingCouriers = true;
    });
    try {
      final acno = _authService.getCurrentAcno();
      if (acno == null) {
        setState(() {
          _isLoadingCouriers = false;
        });
        return;
      }

      // Try to get cached couriers first
      final cachedCouriers = CourierService.getCachedCouriers(acno);
      if (cachedCouriers != null && cachedCouriers.isNotEmpty) {
        final courierOptions = _processCourierData(cachedCouriers);
        setState(() {
          _courierOptions = courierOptions;
        });

        setState(() {
          _isLoadingCouriers = false;
        });
        return;
      }

      // Fetch from API directly
      final response = await Dio().post(
        ApiConfig.getEndpointUrl(ApiConfig.courierAccountsEndpoint),
        data: {"acno": acno},
        options: Options(headers: {'Content-Type': 'application/json'}),
      );

      List<dynamic> data = [];
      if (response.data is List) {
        data = response.data;
      } else if (response.data is Map) {
        if (response.data['data'] is List) {
          data = response.data['data'];
        } else if (response.data['payload'] is List) {
          data = response.data['payload'];
        } else {
          data = [];
        }
      }

      if (data.isEmpty) {
        setState(() {
          _courierOptions = [];
        });
        setState(() {
          _isLoadingCouriers = false;
        });
        return;
      }

      final courierOptions = _processCourierData(data);

      setState(() {
        _courierOptions = courierOptions;
      });
    } catch (e) {
      setState(() {
        _courierOptions = [];
      });
    } finally {
      setState(() {
        _isLoadingCouriers = false;
      });
    }
  }

  List<String> _processCourierData(List<dynamic> courierData) {
    return courierData
        .map((c) {
          final name = c['name']?.toString() ?? '';
          final courierName = c['courier_name']?.toString() ?? '';
          final accountTitle = c['account_title']?.toString() ?? '';

          String displayName;
          if (accountTitle.isNotEmpty && courierName.isNotEmpty) {
            displayName = '$accountTitle ($courierName)';
          } else if (accountTitle.isNotEmpty) {
            displayName = accountTitle;
          } else if (courierName.isNotEmpty) {
            displayName = courierName;
          } else if (name.isNotEmpty) {
            displayName = name;
          } else {
            displayName = 'Unknown Courier';
          }

          return displayName;
        })
        .where((s) => s.isNotEmpty && s != 'Unknown Courier')
        .toList();
  }

  Future<void> _manualRefresh() async {
    setState(() {
      _isRefreshing = true;
    });
    await _loadLoadSheets(force: true);
    setState(() {
      _isRefreshing = false;
    });
  }
}

const _labelStyle = TextStyle(
  fontFamily: 'SF Pro Display',
  fontWeight: FontWeight.w400,
  fontSize: 14,
  color: Colors.black,
);

const _valueStyle = TextStyle(
  fontFamily: 'SF Pro Display',
  fontWeight: FontWeight.w300,
  fontSize: 14,
  color: Colors.black,
);

class _LoadsheetDetailsBottomSheet extends StatefulWidget {
  final LoadSheetModel sheet;
  final VoidCallback onDelete;

  const _LoadsheetDetailsBottomSheet({
    Key? key,
    required this.sheet,
    required this.onDelete,
  }) : super(key: key);

  @override
  State<_LoadsheetDetailsBottomSheet> createState() =>
      _LoadsheetDetailsBottomSheetState();
}

class _LoadsheetDetailsBottomSheetState
    extends State<_LoadsheetDetailsBottomSheet> {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Loadsheet Details',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'SF Pro Display',
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _detailRow('Sheet ID', widget.sheet.id),
          _detailRow('Sheet No', widget.sheet.sheetNo),
          _detailRow('Courier', widget.sheet.courierName),
          _detailRow('Account', widget.sheet.accountTitle),
          _detailRow('Shipments', widget.sheet.shipmentCount),
          if (widget.sheet.consignmentNo != null &&
              widget.sheet.consignmentNo!.isNotEmpty)
            _detailRow('Consignment No', widget.sheet.consignmentNo!),
          _detailRow('Created At', _formatDate(widget.sheet.createdAt)),
          if (widget.sheet.consignmentNo != null &&
              widget.sheet.consignmentNo!.isNotEmpty)
            _detailRow('Consignment No', widget.sheet.consignmentNo!),

          const SizedBox(height: 12),
          Row(
            children: [
              const Text(
                'Action',
                style: TextStyle(fontWeight: FontWeight.w400),
              ),
              const SizedBox(width: 16),
              GestureDetector(
                onTap: () async {
                  final confirmed = await showModalBottomSheet<bool>(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (context) => _DeleteConfirmationBottomSheet(),
                  );
                  if (confirmed == true) {
                    Navigator.of(context).pop();

                    widget.onDelete();
                  }
                },
                child: Row(
                  children: const [
                    Icon(Icons.delete_rounded, color: Color(0xFF007AFF)),
                    SizedBox(width: 4),
                    Text(
                      'Delete',
                      style: TextStyle(
                        color: Color(0xFF007AFF),
                        fontWeight: FontWeight.w400,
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

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w400,
              fontFamily: 'SF Pro Display',
              fontSize: 15,
            ),
          ),
          const SizedBox(width: 16),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w300,
              fontFamily: 'SF Pro Display',
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      const monthNames = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      final month = monthNames[date.month - 1];
      return '${date.day}-${month}-${date.year}';
    } catch (e) {
      return dateString;
    }
  }
}

class _DeleteConfirmationBottomSheet extends StatelessWidget {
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
                color: const Color(0xFFEFF6FF),
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(24),
              child: Icon(
                Icons.delete_rounded,
                size: 56,
                color: Color(0xFF007AFF),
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
              'You want to delete this load sheet',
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
                    onPressed: () => Navigator.of(context).pop(false),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF3F4F6),
                      foregroundColor: const Color(0xFF111827),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text(
                      'No',
                      style: TextStyle(fontWeight: FontWeight.w400),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF007AFF),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text(
                      'Yes',
                      style: TextStyle(fontWeight: FontWeight.w400),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DeleteSuccessBottomSheet extends StatelessWidget {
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
              child: const Icon(
                Icons.check_rounded,
                color: Color(0xFF007AFF),
                size: 64,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Success!',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 22,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'You have successfully deleted load sheet',
              style: TextStyle(
                fontWeight: FontWeight.w400,
                fontSize: 15,
                color: Color(0xFF8E8E93),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF007AFF),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text(
                  'Ok',
                  style: TextStyle(
                    fontWeight: FontWeight.w400,
                    fontSize: 15,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LoadSheetFilterScreen extends StatefulWidget {
  final Function(Map<String, String?> courier) onApply;
  final VoidCallback onReset;
  final Map<String, String?>? initialCourier;
  const LoadSheetFilterScreen({
    Key? key,
    required this.onApply,
    required this.onReset,
    this.initialCourier,
  }) : super(key: key);

  @override
  State<LoadSheetFilterScreen> createState() => _LoadSheetFilterScreenState();
}

class _LoadSheetFilterScreenState extends State<LoadSheetFilterScreen> {
  CourierAccount? selectedCourier;
  List<CourierAccount> courierAccounts = [];
  bool _isLoadingCouriers = false;
  final AuthService _authService = Get.find<AuthService>();

  static List<CourierAccount>? _cachedCouriers;

  static void clearAllLoadsheetFilterCaches() {
    _cachedCouriers = null;
  }

  // Method to refresh data and clear cache
  Future<void> refreshData() async {
    _cachedCouriers = null;
    await fetchDropdownData();
  }

  @override
  void initState() {
    super.initState();
    // Load data immediately in background
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadUserDataAndFetchData();
    });
  }

  Future<void> _loadUserDataAndFetchData() async {
    if (_authService.currentUser.value == null) {
      await _authService.loadUserData();
    }
    await fetchDropdownData();
  }

  Future<void> fetchDropdownData() async {
    // Show cached data immediately if available
    if (_cachedCouriers != null) {
      setState(() {
        courierAccounts = List<CourierAccount>.from(_cachedCouriers!);
        _matchInitialCourier();
      });
      return;
    }

    // Show loading state briefly while fetching
    setState(() {
      _isLoadingCouriers = true;
      courierAccounts = [];
    });

    // Fetch data in background
    await _fetchCouriers();

    setState(() {
      _isLoadingCouriers = false;
    });
  }

  void _matchInitialCourier() {
    if (widget.initialCourier != null && selectedCourier == null) {
      final initialCourierId = widget.initialCourier!['customer_courier_id'];
      final initialCourierName = widget.initialCourier!['courier_name'];

      if (initialCourierId != null) {
        selectedCourier = courierAccounts.firstWhereOrNull(
          (c) => c.id == initialCourierId.toString(),
        );

        if (selectedCourier != null) {
        } else {
          if (initialCourierName != null) {
            String extractedCourierName = initialCourierName;
            final bracketMatch = RegExp(
              r'\(([^)]+)\)',
            ).firstMatch(initialCourierName);
            if (bracketMatch != null) {
              extractedCourierName =
                  bracketMatch.group(1)?.trim() ?? initialCourierName;
            }

            selectedCourier = courierAccounts.firstWhereOrNull(
              (c) =>
                  c.courierName.toLowerCase() ==
                      extractedCourierName.toLowerCase() ||
                  c.accountTitle.toLowerCase() ==
                      extractedCourierName.toLowerCase() ||
                  c.courierName.toLowerCase() ==
                      initialCourierName.toLowerCase() ||
                  c.accountTitle.toLowerCase() ==
                      initialCourierName.toLowerCase(),
            );

            if (selectedCourier != null) {
            } else {}
          }
        }
      }
    }
  }

  Future<void> _fetchCouriers() async {
    try {
      final acno = _authService.getCurrentAcno();
      if (acno == null) {
        setState(() {
          courierAccounts = [];
        });
        return;
      }

      // Use timeout to prevent hanging requests
      final response = await Dio()
          .post(
            ApiConfig.getEndpointUrl(ApiConfig.courierAccountsEndpoint),
            data: {"acno": acno},
            options: Options(
              headers: {'Content-Type': 'application/json'},
              sendTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 10),
            ),
          )
          .timeout(const Duration(seconds: 15));

      final List<dynamic> data = response.data is List
          ? response.data
          : (response.data['data'] ?? []);

      if (data.isNotEmpty) {
        setState(() {
          courierAccounts = data
              .map((e) => CourierAccount.fromJson(e))
              .toList();
          _cachedCouriers = List<CourierAccount>.from(courierAccounts);
          _matchInitialCourier();
        });
      } else {
        // Keep existing data if API returns empty
        if (_cachedCouriers != null) {
          setState(() {
            courierAccounts = List<CourierAccount>.from(_cachedCouriers!);
            _matchInitialCourier();
          });
        }
      }
    } catch (e) {
      // On error, try to use cached data if available
      if (_cachedCouriers != null) {
        setState(() {
          courierAccounts = List<CourierAccount>.from(_cachedCouriers!);
          _matchInitialCourier();
        });
      } else {
        setState(() {
          courierAccounts = [];
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final String? selectedCourierLabel = selectedCourier == null
        ? null
        : (selectedCourier!.accountTitle.isNotEmpty &&
                  selectedCourier!.courierName.isNotEmpty
              ? '${selectedCourier!.accountTitle} (${selectedCourier!.courierName})'
              : (selectedCourier!.accountTitle.isNotEmpty
                    ? selectedCourier!.accountTitle
                    : selectedCourier!.courierName));
    final List<String> courierLabels = courierAccounts
        .map(
          (c) => (c.accountTitle.isNotEmpty && c.courierName.isNotEmpty)
              ? '${c.accountTitle} (${c.courierName})'
              : (c.accountTitle.isNotEmpty ? c.accountTitle : c.courierName),
        )
        .toList();
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,

        foregroundColor: Colors.black,
        surfaceTintColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: Colors.black,
            size: 22,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: const Text(
            'Filter',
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
          child: Container(height: 1, color: Colors.grey[300]),
        ),
      ),
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                const SizedBox(height: 24),

                GestureDetector(
                  onTap: () async {
                    final result = await _showSingleSelectDialog(
                      context: context,
                      title: 'Select Courier',
                      options: courierLabels,
                      selectedValue: selectedCourierLabel,
                    );
                    if (result != null) {
                      final idx = courierLabels.indexOf(result);
                      if (idx != -1) {
                        setState(() {
                          selectedCourier = courierAccounts[idx];
                        });
                      }
                    }
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFE5E5EA),
                        width: 1,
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
                            selectedCourierLabel ?? 'Select Courier',
                            style: TextStyle(
                              fontSize: 15,
                              color: selectedCourierLabel == null
                                  ? Colors.black
                                  : Colors.black,
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                        if (_isLoadingCouriers)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: const Color(0xFF007AFF),
                              ),
                            ),
                          ),
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: Color(0xFF222222),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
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
                    onPressed: () {
                      if (selectedCourier == null) {
                        final rootContext = Navigator.of(
                          context,
                          rootNavigator: true,
                        ).context;
                        ScaffoldMessenger.of(rootContext).showSnackBar(
                          SnackBar(
                            content: const Text(
                              'Please select at least one filter',
                            ),
                            backgroundColor: Colors.red,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            margin: const EdgeInsets.all(16),
                            duration: const Duration(seconds: 3),
                          ),
                        );
                        return;
                      }
                      widget.onApply({
                        'customer_courier_id': selectedCourier!.id,
                        'courier_id': selectedCourier!.courierId,
                        'courier_name': selectedCourier!.courierName,
                      });
                      Navigator.of(context).pop();
                    },
                    child: const Text(
                      'Apply Filters',
                      style: TextStyle(fontSize: 18, color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      selectedCourier = null;
                    });
                    widget.onReset();
                  },
                  child: const Text(
                    'Reset Filter',
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.w400,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<String?> _showSingleSelectDialog({
    required BuildContext context,
    required String title,
    required List<String> options,
    required String? selectedValue,
  }) async {
    return await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _SingleSelectDialog(
        items: options,
        initialValue: selectedValue,
        title: title,
      ),
    );
  }

  Widget _customSingleSelectField({
    required BuildContext context,
    required String title,
    required List<CourierAccount> items,
    required CourierAccount? selectedItem,
    required void Function(CourierAccount?) onConfirm,
  }) {
    return GestureDetector(
      onTap: () async {
        CourierAccount? result = await showDialog<CourierAccount>(
          context: context,
          builder: (ctx) => Dialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 24,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final maxHeight = MediaQuery.of(context).size.height * 0.5;
                return ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: maxHeight,
                    minWidth: 300,
                    maxWidth: 400,
                  ),
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: Colors.black,
                            ),
                          ),
                          const SizedBox(height: 12),
                          SingleSelectList(
                            items: items,
                            selectedItem: selectedItem,
                            onSelected: (item) {
                              Navigator.of(ctx).pop(item);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
        if (result != null) {
          onConfirm(result);
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey[300]!, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.03),
              blurRadius: 2,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                selectedItem == null ? title : selectedItem.courierName,
                style: TextStyle(
                  fontSize: 15,
                  color: selectedItem == null ? Colors.grey : Colors.black,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: Color(0xFF222222),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _defListRow(String label, String value) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      SizedBox(
        width: 100,
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w400,
            fontSize: 14,
          ),
        ),
      ),
      const SizedBox(width: 16),
      Expanded(
        child: Text(
          value.isEmpty ? '-' : value,
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w300,
            fontSize: 14,
          ),
          textAlign: TextAlign.left,
        ),
      ),
    ],
  );
}

String _formatLoadSheetDate(String dateString) {
  try {
    final date = DateTime.parse(dateString);
    const monthNames = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final month = monthNames[date.month - 1];
    return '${date.day}-${month}-${date.year}';
  } catch (e) {
    return dateString;
  }
}

Future<Map<String, dynamic>> _deleteLoadSheetByApi(
  int orderId,
  String consignmentNo,
) async {
  try {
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
      return {'success': true, 'message': 'Load sheet deleted successfully!'};
    } else {
      return {'success': false, 'message': 'Failed to delete load sheet'};
    }
  } catch (e) {
    print('Delete API error: $e');
    return {'success': false, 'message': 'Failed to delete load sheet'};
  }
}

Future<List<Map<String, dynamic>>?> _getLoadSheetDetails(String sheetNo) async {
  try {
    final intSheetNo = int.tryParse(sheetNo) ?? sheetNo;
    final response = await Dio().post(
      ApiConfig.getEndpointUrl(ApiConfig.loadSheetSingleEndpoint),
      data: {'sheet_no': intSheetNo},
      options: Options(headers: {'Content-Type': 'application/json'}),
    );

    if (response.statusCode == 200 &&
        response.data['status'] == 1 &&
        response.data['payload'] is List) {
      final List<dynamic> payload = response.data['payload'];
      return payload.map((item) => Map<String, dynamic>.from(item)).toList();
    }
    return null;
  } catch (e) {
    print('Loadsheet details API error: $e');
    return null;
  }
}

void _showLoadSheetDetailsBottomSheet(
  BuildContext context,
  LoadSheetModel sheet, {
  required VoidCallback onEdit,
  required VoidCallback onDelete,
}) async {
  try {
    final detailsList = await _getLoadSheetDetails(sheet.sheetNo);

    if (detailsList == null || detailsList.isEmpty) {
      customSnackBar('Error', 'Failed to load loadsheet details');
      return;
    }

    final details = detailsList.first;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final status = details['status']?.toString() ?? '';
        final bool isActive = status == '1';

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
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Load Sheet',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 18,
                              fontFamily: 'SF Pro Display',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            constraints: const BoxConstraints(
                              minWidth: 70,
                              maxWidth: 100,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isActive
                                  ? const Color(0xFF28C76F).withOpacity(0.1)
                                  : const Color(0xFFFF0000).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              isActive ? 'Active' : 'Inactive',
                              style: GoogleFonts.inter(
                                color: isActive
                                    ? const Color(0xFF28C76F)
                                    : const Color(0xFFFF0000),
                                fontWeight: FontWeight.w500,
                                fontSize: 13,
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
                  const SizedBox(height: 16),
                  _defListRow('Sheet No', sheet.sheetNo),
                  const SizedBox(height: 8),
                  _defListRow('Date', _formatLoadSheetDate(sheet.createdAt)),
                  const SizedBox(height: 8),
                  _defListRow('Shipments', sheet.shipmentCount),
                  const SizedBox(height: 8),
                  _defListRow('Courier', sheet.courierName),
                  const SizedBox(height: 8),
                  _defListRow('Account', sheet.accountTitle),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 100,
                        child: Text(
                          'Action',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w400,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      GestureDetector(
                        onTap: () async {
                          final result = await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => LoadsheetDetailsScreen(
                                loadsheetDataList: detailsList,
                                onRefresh: () {
                                  onEdit();
                                },
                              ),
                            ),
                          );

                          if (result == true) {
                            onEdit();
                          }
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SvgPicture.asset(
                              'assets/Edit.svg',
                              width: 20,
                              height: 20,
                              color: const Color(0xFF007AFF),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Edit',
                              style: GoogleFonts.inter(
                                color: const Color(0xFF007AFF),
                                fontWeight: FontWeight.w500,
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
          ),
        );
      },
    );
  } catch (e) {
    customSnackBar(
      'Error',
      'Failed to load loadsheet details: ${e.toString()}',
    );
  }
}

Widget _loadSheetDetailRow(String label, String value) {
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

class _SingleSelectDialog extends StatefulWidget {
  final List<String> items;
  final String? initialValue;
  final String title;

  const _SingleSelectDialog({
    Key? key,
    required this.items,
    required this.initialValue,
    required this.title,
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
                        child: FadeInAnimation(child: widget),
                      ),
                      children: [
                        Text(
                          widget.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Colors.black,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          decoration: InputDecoration(
                            hintText: 'Search',
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              color: Colors.black,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onChanged: (val) => setState(() => _search = val),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 300,
                          child: AnimatedListViewSeparated(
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
                                    ? const Icon(
                                        Icons.arrow_forward_ios_rounded,
                                        color: Color(0xFF007AFF),
                                        size: 18,
                                      )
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
