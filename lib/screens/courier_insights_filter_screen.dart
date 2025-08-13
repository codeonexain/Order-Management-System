import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../services/courier_service.dart';
import '../services/cities_service.dart';
import '../services/statement_service.dart';
import '../services/auth_service.dart';
import 'package:dio/dio.dart';
import 'package:multi_select_flutter/multi_select_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import '../config/api_config.dart';

class CourierInsightsFilterScreen extends StatefulWidget {
  final Function(Map<String, dynamic> filters) onApply;
  final VoidCallback onReset;
  final Map<String, dynamic>? initialFilters;
  const CourierInsightsFilterScreen({Key? key, required this.onApply, required this.onReset, this.initialFilters}) : super(key: key);

  @override
  State<CourierInsightsFilterScreen> createState() => _CourierInsightsFilterScreenState();
}

class _CourierInsightsFilterScreenState extends State<CourierInsightsFilterScreen> {
  List<String> selectedStatuses = [];
  List<String> selectedCouriers = [];
  List<String> selectedCities = [];
  String? selectedPaymentMethod;
  String? selectedPaymentStatus;
  
  // Keep id-name mapping for cities so we can pass IDs to API
  List<Map<String, String>> _cityItems = [];

  List<String> statusOptions = ['Booked', 'In Transit', 'Delivered', 'Returned', 'Failed']; 
  List<String> courierOptions = [];
  List<String> statusApiOptions = [];
  
  String? statusError;
  String? courierError;
  List<String> cityOptions = [];
  List<String> paymentMethodOptions = ['COD', 'CC'];
  List<String> paymentStatusOptions = ['Paid', 'Unpaid']; 
  
  
  bool showValidationErrors = false;
  final AuthService _authService = Get.find<AuthService>();

  
  static List<String>? _cachedStatuses;
  static List<String>? _cachedCities;

  @override
  void initState() {
    super.initState();
    
    if (widget.initialFilters != null) {
      selectedStatuses = List<String>.from(widget.initialFilters!['status'] ?? []);
      selectedCouriers = List<String>.from(widget.initialFilters!['courier'] ?? []);
      selectedCities = List<String>.from(widget.initialFilters!['city'] ?? []);
      selectedPaymentMethod = widget.initialFilters!['paymentMethod'];
      selectedPaymentStatus = widget.initialFilters!['paymentStatus'];
    }
    _loadUserDataAndFetchData();
  }

  Future<void> _loadUserDataAndFetchData() async {
    
    if (_authService.currentUser.value == null) {
      await _authService.loadUserData();
    }
    await fetchDropdownData();
  }

  Future<void> fetchDropdownData() async {
    
    if (_cachedCities != null) {
      setState(() {
        cityOptions = List<String>.from(_cachedCities!);
      });
    }
    
    
    if (_cachedStatuses != null) {
      setState(() {
        statusApiOptions = List<String>.from(_cachedStatuses!);
      });
    }
    
    
    await _fetchCouriersFromCache();
    
    
    if (_cachedCities == null) {
      // Use CitiesService to get proper id-name pairs (cached internally)
      try {
        final cached = CitiesService.getCachedCities();
        if (cached != null) {
          setState(() {
            _cityItems = cached.map((c) => {
              'id': c['id'].toString(),
              'name': c['name'].toString(),
            }).toList();
            cityOptions = _cityItems.map((e) => e['name']!).toList();
            _cachedCities = List<String>.from(cityOptions);
          });
        } else {
          final cities = await CitiesService().getCities();
          setState(() {
            _cityItems = cities.map((c) => {
              'id': c['id'].toString(),
              'name': c['name'].toString(),
            }).toList();
            cityOptions = _cityItems.map((e) => e['name']!).toList();
            _cachedCities = List<String>.from(cityOptions);
          });
        }
      } catch (_) {
        setState(() {
          _cityItems = [];
          cityOptions = [];
        });
      }
    } else {
      // Also hydrate _cityItems from cached service if available
      final cached = CitiesService.getCachedCities();
      if (cached != null) {
        _cityItems = cached.map((c) => {
          'id': c['id'].toString(),
          'name': c['name'].toString(),
        }).toList();
      }
    }
    
    
    if (_cachedStatuses == null) {
      final acno = _authService.getCurrentAcno();
      if (acno == null) {
        return;
      }
      
      
      try {
        final response = await Dio().post(
          ApiConfig.getEndpointUrl(ApiConfig.commonStatusEndpoint),
          data: {"status_type": ["System","Rider"]},
          options: Options(headers: {'Content-Type': 'application/json'}),
        );
        final List<dynamic> data = response.data is List
            ? response.data
            : (response.data['data'] ?? []);
        setState(() {
          statusApiOptions = data.map((s) => (s['name'] ?? s['status_name'] ?? '').toString()).where((s) => s.isNotEmpty).toList();
          
          _cachedStatuses = List<String>.from(statusApiOptions);
        });
      } catch (_) {
        setState(() {
          statusApiOptions = [];
        });
      }
    }
  }

  Future<void> _fetchCouriersFromCache() async {
    try {
      final acno = _authService.getCurrentAcno();
      if (acno == null) {
        setState(() {
          courierOptions = [];
        });
        return;
      }
      
      
      final cachedCouriers = CourierService.getCachedCouriers(acno);
      if (cachedCouriers != null) {
        setState(() {
          courierOptions = cachedCouriers.map((c) {
            final accountTitle = c['account_title']?.toString() ?? '';
            final courierName = c['courier_name']?.toString() ?? c['name']?.toString() ?? '';
            if (accountTitle.isNotEmpty && courierName.isNotEmpty) {
              return '$accountTitle ($courierName)';
            } else if (accountTitle.isNotEmpty) {
              return accountTitle;
            } else {
              return courierName;
            }
          }).where((s) => s.isNotEmpty).toList();
        });
      } else {
        
        final response = await Dio().post(
          ApiConfig.getEndpointUrl(ApiConfig.courierAccountsEndpoint),
          data: {"acno": acno},
          options: Options(headers: {'Content-Type': 'application/json'}),
        );
        final List<dynamic> data = response.data is List
            ? response.data
            : (response.data['data'] ?? []);
        setState(() {
          courierOptions = data.map((c) {
            final accountTitle = c['account_title']?.toString() ?? '';
            final courierName = c['courier_name']?.toString() ?? c['name']?.toString() ?? '';
            if (accountTitle.isNotEmpty && courierName.isNotEmpty) {
              return '$accountTitle ($courierName)';
            } else if (accountTitle.isNotEmpty) {
              return accountTitle;
            } else {
              return courierName;
            }
          }).where((s) => s.isNotEmpty).toList();
        });
      }
    } catch (_) {
      setState(() {
        courierOptions = [];
      });
    }
  }

  Future<void> _fetchStatuses() async {
    
    if (_cachedStatuses != null) {
      setState(() {
        statusApiOptions = List<String>.from(_cachedStatuses!);
      });
      return;
    }

    setState(() {
      statusError = null;
    });
    try {
      final response = await Dio().post(
        ApiConfig.getEndpointUrl(ApiConfig.commonStatusEndpoint),
        data: {"status_type": ["System", "Rider"]},
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      final List<dynamic> data = response.data is List
          ? response.data
          : (response.data['data'] ?? []);
      setState(() {
        statusApiOptions = data.map((e) => e['name'].toString()).toList();
      });
      
      _cachedStatuses = List<String>.from(statusApiOptions);
    } catch (e) {
      setState(() {
        statusError = 'Failed to load statuses';
      });
    }
  }

  void _showSearchDialog({
    required String title,
    required List<String> options,
    required String? selectedValue,
    required ValueChanged<String> onSelected,
  }) {
    showDialog(
      context: context,
      builder: (context) => _SearchDialog(
        title: title,
        options: options,
        selectedValue: selectedValue,
        onSelected: (val) {
          onSelected(val);
          Navigator.of(context).pop();
        },
      ),
    );
  }

  void customSnackBar(String title, String message) {
    final snackBar = SnackBar(
      content: Text(message),
      backgroundColor: Colors.red,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      margin: const EdgeInsets.all(16),
      duration: const Duration(seconds: 3),
    );
    final rootContext = Navigator.of(context, rootNavigator: true).context;
    ScaffoldMessenger.of(rootContext).showSnackBar(snackBar);
  }

  Future<void> _showMultiSelectDialog({
    required String title,
    required List<String> options,
    required List<String> selectedValues,
    required ValueChanged<List<String>> onConfirm,
  }) async {
    final result = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _CustomMultiSelectDialog(
        items: options,
        initialValue: selectedValues,
        title: title,
      ),
    );
    if (result != null) {
      onConfirm(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String? selectedCourierLabel = selectedCouriers.isEmpty ? null : selectedCouriers.first;
    final List<String> courierLabels = courierOptions;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        shadowColor: Colors.white,
        foregroundColor: Colors.black,
        surfaceTintColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.black, size: 22),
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
          child: Container(
            height: 1,
            color: Colors.grey[300],
          ),
        ),
      ),
      body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: AnimationLimiter(
                child: Column(
                  children: AnimationConfiguration.toStaggeredList(
                    duration: const Duration(milliseconds: 500),
                    childAnimationBuilder: (widget) => SlideAnimation(
                      verticalOffset: 50.0,
                      child: FadeInAnimation(
                        child: widget,
                      ),
                    ),
                    children: [
                      const SizedBox(height: 2),
                      
                      GestureDetector(
                        onTap: () => _showMultiSelectDialog(
                          title: 'Select Status',
                          options: statusApiOptions,
                          selectedValues: selectedStatuses,
                          onConfirm: (values) => setState(() => selectedStatuses = values),
                        ),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F5F7),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.transparent, width: 1),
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
                                  selectedStatuses.isEmpty ? 'Select Status' : selectedStatuses.join(', '),
                                  style: GoogleFonts.poppins(fontSize: 15, color: selectedStatuses.isEmpty ? Colors.black : Colors.black),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                              ),
                              const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      
                      GestureDetector(
                        onTap: () => _showMultiSelectDialog(
                              title: 'Select Courier',
                          options: courierLabels,
                          selectedValues: selectedCouriers,
                          onConfirm: (values) => setState(() => selectedCouriers = values),
                        ),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F5F7),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.transparent, width: 1),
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
                                  selectedCouriers.isEmpty ? 'Select Courier' : selectedCouriers.join(', '),
                                  style: GoogleFonts.poppins(fontSize: 15, color: selectedCouriers.isEmpty ? Colors.black : Colors.black),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                              ),
                              const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      
                      GestureDetector(
                        onTap: () => _showMultiSelectDialog(
                          title: 'Select City',
                          options: cityOptions,
                          selectedValues: selectedCities,
                          onConfirm: (values) => setState(() => selectedCities = values),
                        ),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F5F7),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.transparent, width: 1),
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
                                  selectedCities.isEmpty ? 'Select City' : selectedCities.join(', '),
                                  style: GoogleFonts.poppins(fontSize: 15, color: selectedCities.isEmpty ? Colors.black : Colors.black),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                              ),
                              const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      
                      GestureDetector(
                        onTap: () async {
                          final selected = await showModalBottomSheet<String>(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (context) => _PaymentMethodDialog(
                              paymentMethods: paymentMethodOptions,
                              selectedPaymentMethod: selectedPaymentMethod,
                            ),
                          );
                          if (selected != null) {
                            setState(() {
                              selectedPaymentMethod = selected;
                            });
                          }
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F5F7),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.transparent, width: 1),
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
                                  selectedPaymentMethod ?? 'Select Payment Method',
                                  style: GoogleFonts.poppins(
                                    fontSize: 15,
                                    color: selectedPaymentMethod == null ? Colors.black: Colors.black,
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
                      const SizedBox(height: 2),
                      
                      GestureDetector(
                        onTap: () async {
                          final selected = await showModalBottomSheet<String>(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (context) => _PaymentStatusDialog(
                              paymentStatuses: paymentStatusOptions,
                              selectedPaymentStatus: selectedPaymentStatus,
                            ),
                          );
                          if (selected != null) {
                            setState(() {
                              selectedPaymentStatus = selected;
                            });
                          }
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F5F7),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.transparent, width: 1),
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
                                  selectedPaymentStatus ?? 'Select Payment Status',
                                  style: GoogleFonts.poppins(
                                    fontSize: 15,
                                    color: selectedPaymentStatus == null ? Colors.black : Colors.black,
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
                      const SizedBox(height: 16),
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
                            
                            setState(() {
                              showValidationErrors = false;
                            });
                            
                            final noFilter = (selectedStatuses.isEmpty || (selectedStatuses.length == 1 && (selectedStatuses.first == '' || selectedStatuses.first == null))) &&
                              (selectedCouriers.isEmpty || (selectedCouriers.length == 1 && (selectedCouriers.first == '' || selectedCouriers.first == null))) &&
                              (selectedCities.isEmpty || (selectedCities.length == 1 && (selectedCities.first == '' || selectedCities.first == null))) &&
                              (selectedPaymentMethod == null || selectedPaymentMethod == '') &&
                              (selectedPaymentStatus == null || selectedPaymentStatus == '');
                            if (noFilter) {
                              customSnackBar('Error', 'Please select at least one filter');
                              return;
                            }
                            
                            final selectedCityIds = <String>[];
                            for (final cityName in selectedCities) {
                              try {
                                final match = _cityItems.firstWhere((e) => (e['name'] ?? '').toLowerCase().trim() == cityName.toLowerCase().trim());
                                if ((match['id'] ?? '').isNotEmpty) {
                                  selectedCityIds.add(match['id']!);
                                }
                              } catch (_) {}
                            }
                            widget.onApply({
                              'status': selectedStatuses,
                              'courier': selectedCouriers,
                              'city': selectedCities, // keep names for UI summary
                              'city_ids': selectedCityIds, // pass IDs for API
                              'paymentMethod': selectedPaymentMethod,
                              'paymentStatus': selectedPaymentStatus,
                            });
                            Navigator.of(context).pop();
                          },
                          child: const Text('Apply Filters', style: TextStyle(fontSize: 18, color: Colors.white)),
                        ),
                      ),
                      const SizedBox(height: 16),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            selectedStatuses = [];
                            selectedCouriers = [];
                            selectedCities = [];
                            selectedPaymentMethod = null;
                            selectedPaymentStatus = null;
                          });
                          widget.onReset();
                        },
                        child: const Text('Reset Filter', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600, fontSize: 16)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _searchableField({
    required String label,
    required String? value,
    required bool isLoading,
    required VoidCallback onTap,
    bool isError = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: isError ? Colors.red : const Color(0xFFE5E7EB)),
        borderRadius: BorderRadius.circular(12),
        color: isError ? const Color(0xFFFFEBEE) : const Color(0xFFF5F5F7),
      ),
      child: isLoading
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              child: SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          : InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        value ?? label,
                        style: TextStyle(
                          color: value != null ? Colors.black : Colors.black,
                        ),
                      ),
                    ),
                    const Icon(Icons.arrow_drop_down_rounded, color: Colors.grey),
                  ],
                ),
              ),
            ),
    );
  }

  
  static void clearAllCourierInsightsFilterCaches() {
    _CourierInsightsFilterScreenState._cachedStatuses = null;
    _CourierInsightsFilterScreenState._cachedCities = null;
  }
}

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
  }

  void _filterOptions(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredOptions = widget.options;
      } else {
        _filteredOptions = widget.options.where((option) => option.toLowerCase().contains(query.toLowerCase())).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.7,
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Search...',
                prefixIcon: Icon(Icons.search_rounded),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              onChanged: _filterOptions,
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _filteredOptions.isEmpty
                  ? const Center(
                      child: Text(
                        'No options found',
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.builder(
                      itemCount: _filteredOptions.length,
                      itemBuilder: (context, index) {
                        final option = _filteredOptions[index];
                        final isSelected = option == widget.selectedValue;
                        return ListTile(
                          title: Text(option),
                          leading: isSelected
                              ? const Icon(Icons.check_circle_rounded, color: Color(0xFF007AFF))
                              : const Icon(Icons.radio_button_unchecked_rounded, color: Colors.grey),
                          onTap: () => widget.onSelected(option),
                          tileColor: isSelected ? const Color(0xFFE6F0FF) : null,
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
    );
  }
  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
} 


class _StatusSelectDialog extends StatefulWidget {
  final List<String> options;
  final String? selected;
  const _StatusSelectDialog({Key? key, required this.options, this.selected}) : super(key: key);

  @override
  State<_StatusSelectDialog> createState() => _StatusSelectDialogState();
}

class _StatusSelectDialogState extends State<_StatusSelectDialog> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final filtered = widget.options.where((e) => e.toLowerCase().contains(_search.toLowerCase())).toList();
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Select Status', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 12),
            TextField(
              decoration: InputDecoration(
                hintText: 'Search status',
                prefixIcon: Icon(Icons.search_rounded),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 0, horizontal: 12),
              ),
              onChanged: (val) => setState(() => _search = val),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 250,
              child: filtered.isEmpty
                  ? const Center(child: Text('No statuses found.'))
                  : ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (context, i) => Container(
                        height: 1,
                        color: const Color(0xFFB3D4FC), 
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      itemBuilder: (context, i) {
                        final status = filtered[i];
                        return ListTile(
                          title: Text(status, style: GoogleFonts.poppins()),
                          selected: status == widget.selected,
                          onTap: () {
                            Navigator.of(context).pop(status);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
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
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 24),
      child: SingleChildScrollView(
        child: AnimationLimiter(
          child: Container(
            width: 500,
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
    );
  }
} 


class _OverlayDropdownField extends StatefulWidget {
  final String hint;
  final String? value;
  final List<String> items;
  final ValueChanged<String?> onChanged;
  const _OverlayDropdownField({Key? key, required this.hint, required this.value, required this.items, required this.onChanged}) : super(key: key);

  @override
  State<_OverlayDropdownField> createState() => _OverlayDropdownFieldState();
}

class _OverlayDropdownFieldState extends State<_OverlayDropdownField> {
  final GlobalKey _fieldKey = GlobalKey();
  OverlayEntry? _overlayEntry;

  void _showDropdown() {
    final RenderBox renderBox = _fieldKey.currentContext!.findRenderObject() as RenderBox;
    final Offset offset = renderBox.localToGlobal(Offset.zero);
    final Size size = renderBox.size;
    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        left: offset.dx,
        top: offset.dy + size.height,
        width: size.width,
        child: Material(
          color: Colors.transparent,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: widget.items.map((item) => Column(
                children: [
                  ListTile(
                    title: Text(item, style: GoogleFonts.poppins(fontSize: 15)),
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                    selected: widget.value == item,
                    selectedTileColor: const Color(0xFF007AFF).withOpacity(0.08),
                    onTap: () {
                      widget.onChanged(item);
                      _removeDropdown();
                    },
                  ),
                  if (item != widget.items.last)
                    Container(
                      height: 1,
                      color: const Color(0xFFB3D4FC),
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                ],
              )).toList(),
            ),
          ),
        ),
      ),
    );
    Overlay.of(context).insert(_overlayEntry!);
  }

  void _removeDropdown() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  @override
  void dispose() {
    _removeDropdown();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: _fieldKey,
      onTap: () {
        if (_overlayEntry == null) {
          _showDropdown();
        } else {
          _removeDropdown();
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.08),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: InputDecorator(
          decoration: InputDecoration(
            hintText: widget.hint,
            hintStyle: GoogleFonts.poppins(fontSize: 15, color: Color(0xFF6B6B6B)),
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
          child: Row(
            children: [
              Expanded(
                child: Text(
                  widget.value ?? widget.hint,
                  style: GoogleFonts.poppins(fontSize: 15, color: widget.value == null ? Color(0xFF6B6B6B) : Colors.black),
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
} 

class _CustomMultiSelectDialog extends StatefulWidget {
  final List<String> items;
  final List<String> initialValue;
  final String title;
  const _CustomMultiSelectDialog({required this.items, required this.initialValue, required this.title});
  @override
  State<_CustomMultiSelectDialog> createState() => _CustomMultiSelectDialogState();
}

class _CustomMultiSelectDialogState extends State<_CustomMultiSelectDialog> {
  late List<String> _selected;
  String _search = '';
  @override
  void initState() {
    super.initState();
    _selected = List<String>.from(widget.initialValue);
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
                        Text(widget.title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black)),
                        const SizedBox(height: 12),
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
                              final isChecked = _selected.contains(item);
                              return ListTile(
                                title: Text(item),
                                trailing: Checkbox(
                                  value: isChecked,
                                  activeColor: Color(0xFF007AFF),
                                  onChanged: (checked) {
                                    setState(() {
                                      if (checked == true) {
                                        _selected.add(item);
                                      } else {
                                        _selected.remove(item);
                                      }
                                    });
                                  },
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
                        SizedBox(
                          width: 100,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Color(0xFF007AFF),
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                          onPressed: () {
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

class _PaymentMethodDialog extends StatefulWidget {
  final List<String> paymentMethods;
  final String? selectedPaymentMethod;
  const _PaymentMethodDialog({Key? key, required this.paymentMethods, this.selectedPaymentMethod}) : super(key: key);

  @override
  State<_PaymentMethodDialog> createState() => _PaymentMethodDialogState();
}

class _PaymentMethodDialogState extends State<_PaymentMethodDialog> {
  late List<String> filteredPaymentMethods;
  late TextEditingController searchController;
  String? selected;

  @override
  void initState() {
    super.initState();
    filteredPaymentMethods = widget.paymentMethods;
    searchController = TextEditingController();
    selected = widget.selectedPaymentMethod;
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
      filteredPaymentMethods = widget.paymentMethods.where((p) => p.toLowerCase().contains(query)).toList();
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
                        const Text('Select Payment Method', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black)),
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
                          child: filteredPaymentMethods.isEmpty
                              ? const Center(child: Text('No payment methods found.', style: TextStyle(color: Colors.grey)))
                              : ListView.separated(
                                  itemCount: filteredPaymentMethods.length,
                                  separatorBuilder: (_, __) => Container(
                                    height: 1,
                                    color: Colors.black.withOpacity(0.08),
                                    margin: const EdgeInsets.symmetric(horizontal: 8),
                                  ),
                                  itemBuilder: (context, i) {
                                    final paymentMethod = filteredPaymentMethods[i];
                                    final isSelected = paymentMethod == selected;
                                    return ListTile(
                                      title: Text(
                                        paymentMethod,
                                        style: TextStyle(
                                          color: isSelected ? Colors.black : Colors.black,
                                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                        ),
                                      ),
                                      selected: isSelected,
                                      selectedTileColor: const Color(0xFFE6F0FF),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      onTap: () {
                                        Navigator.of(context).pop(paymentMethod);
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

class _PaymentStatusDialog extends StatefulWidget {
  final List<String> paymentStatuses;
  final String? selectedPaymentStatus;
  const _PaymentStatusDialog({Key? key, required this.paymentStatuses, this.selectedPaymentStatus}) : super(key: key);

  @override
  State<_PaymentStatusDialog> createState() => _PaymentStatusDialogState();
}

class _PaymentStatusDialogState extends State<_PaymentStatusDialog> {
  late List<String> filteredPaymentStatuses;
  late TextEditingController searchController;
  String? selected;

  @override
  void initState() {
    super.initState();
    filteredPaymentStatuses = widget.paymentStatuses;
    searchController = TextEditingController();
    selected = widget.selectedPaymentStatus;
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
      filteredPaymentStatuses = widget.paymentStatuses.where((p) => p.toLowerCase().contains(query)).toList();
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
                        const Text('Select Payment Status', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black)),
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
                          child: filteredPaymentStatuses.isEmpty
                              ? const Center(child: Text('No payment statuses found.', style: TextStyle(color: Colors.grey)))
                              : ListView.separated(
                                  itemCount: filteredPaymentStatuses.length,
                                  separatorBuilder: (_, __) => Container(
                                    height: 1,
                                    color: Colors.black.withOpacity(0.08),
                                    margin: const EdgeInsets.symmetric(horizontal: 8),
                                  ),
                                  itemBuilder: (context, i) {
                                    final paymentStatus = filteredPaymentStatuses[i];
                                    final isSelected = paymentStatus == selected;
                                    return ListTile(
                                      title: Text(
                                        paymentStatus,
                                        style: TextStyle(
                                          color: isSelected ? Colors.black : Colors.black,
                                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                        ),
                                      ),
                                      selected: isSelected,
                                      selectedTileColor: const Color(0xFFE6F0FF),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      onTap: () {
                                        Navigator.of(context).pop(paymentStatus);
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