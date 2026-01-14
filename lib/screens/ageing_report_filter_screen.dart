import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../services/courier_service.dart';
import '../services/cities_service.dart';
import '../services/auth_service.dart';
import '../config/api_config.dart';
import 'package:dio/dio.dart'; 
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';

class AgeingReportFilterScreen extends StatefulWidget {
  final Function(Map<String, dynamic> filters) onApply;
  final VoidCallback onReset;
  final Map<String, dynamic>? initialFilters;
  const AgeingReportFilterScreen({Key? key, required this.onApply, required this.onReset, this.initialFilters}) : super(key: key);

  @override
  State<AgeingReportFilterScreen> createState() => _AgeingReportFilterScreenState();
}

class _AgeingReportFilterScreenState extends State<AgeingReportFilterScreen> {
  List<String> selectedStatuses = []; 
  List<String> selectedCouriers = []; 
  List<String> selectedCities = []; 
  String selectedAgeingType = 'Courier';

  List<String> ageingTypeOptions = ['Courier', 'Order'];
  List<String> statusOptions = [];
  List<String> courierOptions = [];
  List<String> cityOptions = [];


  
  
  bool showValidationErrors = false;
  final AuthService _authService = Get.find<AuthService>();

  
  static List<String>? _cachedStatuses;
  static List<String>? _cachedCities;

  @override
  void initState() {
    super.initState();
    
    if (widget.initialFilters != null) {
      
      final statusFilter = widget.initialFilters!['status'];
      if (statusFilter is String && statusFilter.isNotEmpty) {
        selectedStatuses = [statusFilter];
      } else if (statusFilter is List<String>) {
        selectedStatuses = List<String>.from(statusFilter);
      }
      
      final courierFilter = widget.initialFilters!['courier'];
      if (courierFilter is String && courierFilter.isNotEmpty) {
        selectedCouriers = [courierFilter];
      } else if (courierFilter is List<String>) {
        selectedCouriers = List<String>.from(courierFilter);
      }
      
      final cityFilter = widget.initialFilters!['city'];
      if (cityFilter is String && cityFilter.isNotEmpty) {
        selectedCities = [cityFilter];
      } else if (cityFilter is List<String>) {
        selectedCities = List<String>.from(cityFilter);
      }
      selectedAgeingType = widget.initialFilters!['ageingType'] as String? ?? 'Courier';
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
    // Always fetch status options first
    try {
      final response = await Dio().post(
        ApiConfig.getEndpointUrl(ApiConfig.commonStatusEndpoint),
        data: {"status_type": ["System","Rider"]},
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      final List<dynamic> data = response.data is List
          ? response.data
          : (response.data['data'] ?? []);
      statusOptions = data.map((s) => (s['name'] ?? s['status_name'] ?? '').toString()).where((s) => s.isNotEmpty).toList();
      _cachedStatuses = List<String>.from(statusOptions);
    } catch (_) {
      statusOptions = [];
    }

    // Fetch couriers
    await _fetchCouriersFromCache();

    // Fetch cities (from cache or API)
    if (_cachedCities != null) {
      setState(() {
        cityOptions = List<String>.from(_cachedCities!);
      });
    } else {
      final acno = _authService.getCurrentAcno();
      if (acno == null) {
        return;
      }
      try {
        final cachedCities = CitiesService.getCachedCities();
        if (cachedCities != null) {
          cityOptions = cachedCities.map((c) => c['name'].toString()).where((s) => s.isNotEmpty).toList();
          _cachedCities = List<String>.from(cityOptions);
        } else {
          final response = await Dio().post(
            ApiConfig.getEndpointUrl(ApiConfig.citiesEndpoint),
            data: {"country_id": 1},
            options: Options(headers: {'Content-Type': 'application/json'}),
          );
          if (response.statusCode == 200 && response.data != null) {
            final data = response.data;
            List<dynamic> cityList;
            if (data is List) {
              cityList = data;
            } else if (data is Map && data['payload'] is List) {
              cityList = data['payload'];
            } else {
              cityList = [];
            }
            cityOptions = cityList.map((c) => (c['name'] ?? c['city_name'] ?? '').toString()).where((s) => s.isNotEmpty).toList();
            _cachedCities = List<String>.from(cityOptions);
          } else {
            cityOptions = [];
          }
        }
      } catch (_) {
        cityOptions = [];
      }
      setState(() {});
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

  @override
  Widget build(BuildContext context) {
    
    if (!ageingTypeOptions.contains(selectedAgeingType)) {
      selectedAgeingType = ageingTypeOptions.first;
    }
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
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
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
                     const SizedBox(height: 16),
                    
                    AbsorbPointer(
                      absorbing: false,
                      child: TextFormField(
                        readOnly: true,
                        onTap: () async {
                          final selected = await showModalBottomSheet<String>(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (context) => _AgeingTypeDialog(
                              ageingTypes: ageingTypeOptions,
                              selectedAgeingType: selectedAgeingType,
                            ),
                          );
                          if (selected != null) {
                            setState(() {
                              selectedAgeingType = selected;
                            });
                          }
                        },
                        controller: TextEditingController(text: selectedAgeingType),
                        style: GoogleFonts.poppins(fontSize: 15, color: Colors.black),
                        decoration: InputDecoration(
                          labelText: 'Ageing Type',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Color(0xFFE5E5EA))),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Color(0xFFE5E5EA))),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Color(0xFFE5E5EA))),
                          suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                          floatingLabelBehavior: FloatingLabelBehavior.auto,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    AbsorbPointer(
                      absorbing: false,
                      child: TextFormField(
                        readOnly: true,
                        onTap: () async {
                          final result = await showModalBottomSheet<List<String>>(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (ctx) => _CustomMultiSelectDialog(
                              items: statusOptions,
                              initialValue: selectedStatuses,
                              onConfirm: (values) {
                                Navigator.of(ctx).pop(values);
                              },
                              title: 'Select Status',
                            ),
                          );
                          if (result != null) {
                            setState(() {
                              selectedStatuses = result;
                            });
                          }
                        },
                        controller: TextEditingController(text: selectedStatuses.isEmpty ? '' : selectedStatuses.join(', ')),
                        style: GoogleFonts.poppins(fontSize: 15, color: Colors.black),
                        decoration: InputDecoration(
                          labelText: 'Status',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Color(0xFFE5E5EA))),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Color(0xFFE5E5EA))),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Color(0xFFE5E5EA))),
                          suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                          floatingLabelBehavior: FloatingLabelBehavior.auto,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    AbsorbPointer(
                      absorbing: false,
                      child: TextFormField(
                        readOnly: true,
                        onTap: () async {
                          final result = await showModalBottomSheet<List<String>>(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (ctx) => _CustomMultiSelectDialog(
                              items: courierOptions,
                              initialValue: selectedCouriers,
                              onConfirm: (values) {
                                Navigator.of(ctx).pop(values);
                              },
                              title: 'Select Courier',
                            ),
                          );
                          if (result != null) {
                            setState(() {
                              selectedCouriers = result;
                            });
                          }
                        },
                        controller: TextEditingController(text: selectedCouriers.isEmpty ? '' : selectedCouriers.join(', ')),
                        style: GoogleFonts.poppins(fontSize: 15, color: Colors.black),
                        decoration: InputDecoration(
                          labelText: 'Courier',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Color(0xFFE5E5EA))),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Color(0xFFE5E5EA))),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Color(0xFFE5E5EA))),
                          suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                          floatingLabelBehavior: FloatingLabelBehavior.auto,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    AbsorbPointer(
                      absorbing: false,
                      child: TextFormField(
                        readOnly: true,
                        onTap: () async {
                          final result = await showModalBottomSheet<List<String>>(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (ctx) => _CustomMultiSelectDialog(
                              items: cityOptions,
                              initialValue: selectedCities,
                              onConfirm: (values) {
                                Navigator.of(ctx).pop(values);
                              },
                              title: 'Select Cities',
                            ),
                          );
                          if (result != null) {
                            setState(() {
                              selectedCities = result;
                            });
                          }
                        },
                        controller: TextEditingController(text: selectedCities.isEmpty ? '' : selectedCities.join(', ')),
                        style: GoogleFonts.poppins(fontSize: 15, color: Colors.black),
                        decoration: InputDecoration(
                          labelText: 'Cities',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Color(0xFFE5E5EA))),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Color(0xFFE5E5EA))),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Color(0xFFE5E5EA))),
                          suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                          floatingLabelBehavior: FloatingLabelBehavior.auto,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF007AFF),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 0,
                        ),
                        onPressed: () {
                                                     
                           if (selectedStatuses.isEmpty &&
                               selectedCouriers.isEmpty &&
                               selectedCities.isEmpty &&
                               (selectedAgeingType == null || selectedAgeingType.isEmpty)) {
                            final rootContext = Navigator.of(context, rootNavigator: true).context;
                            ScaffoldMessenger.of(rootContext).showSnackBar(
                              const SnackBar(
                                content: Text('Please select at least one filter'),
                                backgroundColor: Colors.red,
                                behavior: SnackBarBehavior.floating,
                                margin: EdgeInsets.all(16),
                                duration: Duration(seconds: 2),
                              ),
                            );
                            return;
                          }
                                                     
                           widget.onApply({
                             'status': selectedStatuses,
                             'courier': selectedCouriers,
                             'city': selectedCities,
                             'ageingType': selectedAgeingType,
                           });
                          Navigator.of(context).pop();
                        },
                        child: const Text(
                          'Apply Filters',
                          style: TextStyle(
                            fontFamily: 'SF Pro Display',
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    GestureDetector(
                                             onTap: () {
                         setState(() {
                           selectedStatuses.clear();
                           selectedCouriers.clear();
                           selectedCities.clear();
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
          
        ],
      ),
    );
  }

  Widget _searchableField({
    required String label,
    required String? value,
    required VoidCallback onTap,
    bool isError = false,
    Color fieldColor = Colors.white,
  }) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: isError ? Colors.red : Colors.grey.shade300),
        borderRadius: BorderRadius.circular(10),
        color: isError ? const Color(0xFFFFEBEE) : fieldColor,
      ),
      child: InkWell(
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

  Widget _customMultiSelectField({
    required BuildContext context,
    required String title,
    required List<String> items,
    required List<String> selectedItems,
    required void Function(List<String>) onConfirm,
  }) {
    return GestureDetector(
      onTap: () async {
        final result = await showModalBottomSheet<List<String>>(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (ctx) => _CustomMultiSelectDialog(
            items: items,
            initialValue: selectedItems,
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
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE5E5EA), width: 1),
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
                selectedItems.isEmpty ? title : selectedItems.join(', '),
                style: GoogleFonts.poppins(fontSize: 15, color: selectedItems.isEmpty ? Colors.black : Colors.black),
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

  Widget _customSingleSelectField({
    required BuildContext context,
    required String title,
    required List<String> items,
    required String? selectedItem,
    required void Function(String?) onConfirm,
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
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                selectedItem == null ? title : selectedItem,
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
                border: OutlineInputBorder(),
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

class _CustomMultiSelectDialog extends StatefulWidget {
  final List<String> items;
  final List<String> initialValue;
  final void Function(List<String>) onConfirm;
  final String title;

  const _CustomMultiSelectDialog({
    Key? key,
    required this.items,
    required this.initialValue,
    required this.onConfirm,
    required this.title,
  }) : super(key: key);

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
                            shrinkWrap: true,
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
                          width: 335,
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

class _CustomSingleSelectDialog extends StatefulWidget {
  final List<String> items;
  final String? initialValue;
  final void Function(String?) onConfirm;
  final String title;

  const _CustomSingleSelectDialog({
    Key? key,
    required this.items,
    required this.initialValue,
    required this.onConfirm,
    required this.title,
  }) : super(key: key);

  @override
  State<_CustomSingleSelectDialog> createState() => _CustomSingleSelectDialogState();
}

class _CustomSingleSelectDialogState extends State<_CustomSingleSelectDialog> {
  String? _selected;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _selected = widget.initialValue;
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
      child: SingleChildScrollView(
        child: Container(
          width: 500,
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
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
                    final isSelected = _selected == item;
                    return ListTile(
                      title: Text(item),
                      trailing: isSelected
                          ? const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFF007AFF), size: 18)
                          : null,
                      onTap: () {
                        setState(() {
                          _selected = item;
                        });
                        widget.onConfirm(item);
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
    );
  }

  
  static void clearAllAgeingFilterCaches() {
    _AgeingReportFilterScreenState._cachedStatuses = null;
    _AgeingReportFilterScreenState._cachedCities = null;
  }
}

class _AgeingTypeDialog extends StatefulWidget {
  final List<String> ageingTypes;
  final String selectedAgeingType;
  const _AgeingTypeDialog({Key? key, required this.ageingTypes, required this.selectedAgeingType}) : super(key: key);

  @override
  State<_AgeingTypeDialog> createState() => _AgeingTypeDialogState();
}

class _AgeingTypeDialogState extends State<_AgeingTypeDialog> {
  late List<String> filteredAgeingTypes;
  late TextEditingController searchController;
  String? selected;

  @override
  void initState() {
    super.initState();
    filteredAgeingTypes = widget.ageingTypes;
    searchController = TextEditingController();
    selected = widget.selectedAgeingType;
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
      filteredAgeingTypes = widget.ageingTypes.where((a) => a.toLowerCase().contains(query)).toList();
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
                        const Text('Select Ageing Type', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black)),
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
                          child: filteredAgeingTypes.isEmpty
                              ? const Center(child: Text('No ageing types found.', style: TextStyle(color: Colors.grey)))
                              : ListView.separated(
                                  itemCount: filteredAgeingTypes.length,
                                  separatorBuilder: (_, __) => Container(
                                    height: 1,
                                    color: Colors.black.withOpacity(0.08),
                                    margin: const EdgeInsets.symmetric(horizontal: 8),
                                  ),
                                  itemBuilder: (context, i) {
                                    final ageingType = filteredAgeingTypes[i];
                                    final isSelected = ageingType == selected;
                                    return ListTile(
                                      title: Text(
                                        ageingType,
                                        style: TextStyle(
                                          color: isSelected ? Colors.black : Colors.black,
                                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                        ),
                                      ),
                                      selected: isSelected,
                                      selectedTileColor: const Color(0xFFE6F0FF),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      onTap: () {
                                        Navigator.of(context).pop(ageingType);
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