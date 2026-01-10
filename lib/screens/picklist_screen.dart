import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../services/auth_service.dart';
import '../services/picklist_service.dart';
import '../widgets/connectivity_wrapper.dart';
import '../widgets/custom_date_selector.dart';
import '../widgets/transition.dart';
import '../utils/custom_snackbar.dart';
import '../utils/Layout/app_bottom_bar.dart';
import 'order_list_screen.dart' as order_list;
import 'report.dart' as report;

class PicklistScreen extends StatefulWidget {
  const PicklistScreen({Key? key}) : super(key: key);

  @override
  State<PicklistScreen> createState() => _PicklistScreenState();
}

class _PicklistScreenState extends State<PicklistScreen> {
  final AuthService _authService = Get.find<AuthService>();
  final PicklistService _picklistService = PicklistService();

  List<Map<String, dynamic>> _picklists = [];
  List<Map<String, dynamic>> _filteredPicklists = [];

  bool _isLoading = false;
  bool _isRefreshing = false;

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  String? _searchQuery;

  DateTime _startDate = DateTime.now().subtract(const Duration(days: 3));
  DateTime _endDate = DateTime.now();

  static Map<String, dynamic>? _lastParams;
  static List<Map<String, dynamic>>? _cachedPicklists;

  // Clear cached picklist data (used when global state changes, e.g. logout)
  static void clearPicklistCache() {
    _lastParams = null;
    _cachedPicklists = null;
  }

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _searchFocusNode.addListener(() {
      if (!_searchFocusNode.hasFocus) {
        setState(() {});
      }
    });
    if (_cachedPicklists != null && _lastParams != null) {
      _picklists = List<Map<String, dynamic>>.from(_cachedPicklists!);
      try {
        final startStr = _lastParams!['startDate'] as String?;
        final endStr = _lastParams!['endDate'] as String?;
        if (startStr != null && endStr != null) {
          _startDate = DateTime.parse(startStr);
          _endDate = DateTime.parse(endStr);
        }
      } catch (_) {}
      _applySearch();
    } else {
      _loadPicklists();
    }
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

  Future<void> _loadPicklists({bool force = false}) async {
    final acno = _authService.getCurrentAcno();
    if (acno == null || acno.isEmpty) {
      return;
    }

    if (force) {
      _lastParams = null;
      _cachedPicklists = null;
      _filteredPicklists = [];
    }

    final params = {
      'acno': acno,
      'startDate': _startDate.toIso8601String().split('T')[0],
      'endDate': _endDate.toIso8601String().split('T')[0],
    };

    if (!force &&
        _lastParams != null &&
        _cachedPicklists != null &&
        _lastParams.toString() == params.toString()) {
      setState(() {
        _picklists = List<Map<String, dynamic>>.from(_cachedPicklists!);
        _applySearch();
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    _lastParams = params;
    try {
      final items = await _picklistService.getPicklists(
        acno: acno,
        startDate: params['startDate']!,
        endDate: params['endDate']!,
      );
      setState(() {
        _picklists = items;
        _cachedPicklists = List<Map<String, dynamic>>.from(items);
        _applySearch();
      });
    } catch (e) {
      customSnackBar('Error', e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _applySearch() {
    if (_searchQuery != null && _searchQuery!.isNotEmpty) {
      final query = _searchQuery!.toLowerCase();
      _filteredPicklists = _picklists.where((item) {
        final id = (item['id'] ?? '').toString().toLowerCase();
        final name = (item['picklist_name'] ?? '').toString().toLowerCase();
        final type = (item['type'] ?? '').toString().toLowerCase();
        return id.contains(query) ||
            name.contains(query) ||
            type.contains(query);
      }).toList();
    } else {
      _filteredPicklists = _picklists;
    }
  }

  Future<void> _selectDateRange() async {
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
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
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
      await _loadPicklists(force: true);
    }
  }

  Future<void> _manualRefresh() async {
    setState(() {
      _isRefreshing = true;
    });
    await _loadPicklists(force: true);
    setState(() {
      _isRefreshing = false;
    });
  }

  String _getDateRangeText() {
    final start = '${_startDate.day.toString().padLeft(2, '0')}-${_startDate.month.toString().padLeft(2, '0')}-${_startDate.year}';
    final end = '${_endDate.day.toString().padLeft(2, '0')}-${_endDate.month.toString().padLeft(2, '0')}-${_endDate.year}';
    return '$start to $end';
  }

  String _formatDisplayDate(DateTime dt) {
    const months = [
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
    final day = dt.day.toString().padLeft(1, '0');
    final month = months[dt.month - 1];
    final year = dt.year.toString();
    return '$day-$month-$year';
  }

  String _formatDisplayTime(DateTime dt) {
    int hour = dt.hour;
    final minute = dt.minute.toString().padLeft(2, '0');
    final second = dt.second.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    hour = hour % 12;
    if (hour == 0) hour = 12;
    final hourStr = hour.toString().padLeft(2, '0');
    return '$hourStr:$minute:$second $period';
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
          foregroundColor: Colors.black,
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
            'Picklist',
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
                'assets/Calender.svg',
                width: 24,
                height: 24,
                color: Colors.black,
              ),
              onPressed: _selectDateRange,
            ),
          ],
        ),
        body: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFF007AFF)),
              )
            : GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => FocusScope.of(context).unfocus(),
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
                              _getDateRangeText(),
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                                color: Colors.black,
                              ),
                            ),
                            Text(
                              'Total: ${_picklists.length.toString().padLeft(2, '0')}',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: Colors.grey[800],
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
                            suffixIcon: const Icon(Icons.search_rounded),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor: const Color(0xFFF5F5F7),
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 0,
                              horizontal: 14,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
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
                      Expanded(child: _buildBody()),
                    ],
                  ),
                ),
              ),
        bottomNavigationBar: AppBottomBar(
          selectedIndex: 3,
          onOrderListTap: () =>
              Get.to(() => order_list.OrderListScreen(from: 'picklist')),
          onReportsTap: () =>
              Get.to(() => report.ReportsScreen(from: 'picklist')),
        ),
        floatingActionButton: const LayoutFAB(from: 'picklist'),
        floatingActionButtonLocation: const OffsetCenterDockedFabLocation(0),
      ),
    );
  }

  Widget _buildBody() {
    if (_isRefreshing) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF007AFF)),
      );
    }

    final list = (_searchQuery != null && _searchQuery!.isNotEmpty)
        ? _filteredPicklists
        : _picklists;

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
          final item = list[i];
          final name = (item['picklist_name'] ?? '').toString();
          final rawType = (item['type'] ?? '').toString();
          final rawIsDelete = (item['is_delete'] ?? item['is_deleted'] ?? '')
              .toString();
          final createdAtRaw = (item['created_at'] ?? '').toString();

          String typeLabel;
          final typeLower = rawType.toLowerCase();
          if (typeLower == '0' || typeLower == 'o') {
            typeLabel = 'Order';
          } else if (typeLower == '1' || typeLower == 'p') {
            typeLabel = 'Product';
          } else {
            typeLabel = '-';
          }

          String dateLine = '-';
          String timeLine = '';
          if (createdAtRaw.isNotEmpty) {
            try {
              final dt = DateTime.parse(createdAtRaw.replaceAll(' ', 'T'));
              dateLine = _formatDisplayDate(dt);
              timeLine = _formatDisplayTime(dt);
            } catch (_) {
              dateLine = createdAtRaw;
            }
          }

          final isDeletable =
              rawIsDelete == '0' ||
              rawIsDelete == 'false' ||
              rawIsDelete.isEmpty;

          return Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F5F7),
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.only(top: 4, bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name.isEmpty ? '-' : name,
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        typeLabel,
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w400,
                          fontSize: 13,
                          color: Colors.grey[800],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        dateLine,
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w400,
                          fontSize: 13,
                        ),
                      ),
                      if (timeLine.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              timeLine,
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w300,
                                fontSize: 12,
                                color: Colors.grey[700],
                              ),
                            ),
                            if (isDeletable)
                              GestureDetector(
                                onTap: () {
                                  _confirmDelete(item);
                                },
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SvgPicture.asset(
                                      'assets/Delete.svg',
                                      width: 20,
                                      height: 20,
                                      color: const Color(0xFF007AFF),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Delete',
                                      style: GoogleFonts.inter(
                                        fontWeight: FontWeight.w500,
                                        fontSize: 13,
                                        color: Colors.black,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(Map<String, dynamic> item) async {
    final idStr = (item['id'] ?? item['picklist_id'])?.toString();
    final picklistId = int.tryParse(idStr ?? '');
    if (picklistId == null) {
      customSnackBar('Error', 'Invalid picklist id');
      return;
    }

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const _PicklistDeleteConfirmationBottomSheet(),
    );

    if (confirmed == true) {
      await _deletePicklist(picklistId);
    }
  }

  Future<void> _deletePicklist(int picklistId) async {
    final acno = _authService.getCurrentAcno();
    if (acno == null || acno.isEmpty) {
      customSnackBar('Error', 'Account number not found. Please log in again.');
      return;
    }

    try {
      setState(() {
        _isLoading = true;
      });
      await _picklistService.deletePicklist(acno: acno, picklistId: picklistId);
      customSnackBar('Success', 'Picklist deleted successfully');
      await _loadPicklists(force: true);
    } catch (e) {
      customSnackBar('Error', e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}

class _PicklistDeleteConfirmationBottomSheet extends StatelessWidget {
  const _PicklistDeleteConfirmationBottomSheet({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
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
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              decoration: const BoxDecoration(
                color: Color(0xFFE6F0FF),
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(32),
              child: SvgPicture.asset(
                'assets/Delete.svg',
                width: 64,
                height: 64,
                color: const Color(0xFF007AFF),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Are you Sure?',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 22,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'You want to delete this picklist',
              style: TextStyle(
                fontWeight: FontWeight.w400,
                fontSize: 15,
                color: Color(0xFF8E8E93),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF3F4F6),
                      foregroundColor: const Color(0xFF111827),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF007AFF),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text(
                      'Delete',
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 15,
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
  }
}
