import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../services/statement_service.dart';
import '../services/auth_service.dart';
import '../services/courier_service.dart';
import '../services/cities_service.dart';
import 'package:dio/dio.dart';
import 'package:multi_select_flutter/multi_select_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import '../config/api_config.dart';

const Color kBlue = Colors.black;

class CustomMultiSelectDialog<T> extends StatefulWidget {
  final List<MultiSelectItem<T>> items;
  final List<T> initialValue;
  final void Function(List<T>) onConfirm;
  final String title;

  const CustomMultiSelectDialog({
    required this.items,
    required this.initialValue,
    required this.onConfirm,
    required this.title,
    Key? key,
  }) : super(key: key);

  @override
  _CustomMultiSelectDialogState<T> createState() =>
      _CustomMultiSelectDialogState<T>();
}

class _CustomMultiSelectDialogState<T>
    extends State<CustomMultiSelectDialog<T>> {
  late List<T> _selected;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _selected = List<T>.from(widget.initialValue);
  }

  @override
Widget build(BuildContext context) {
  final filteredItems = widget.items
      .where(
        (item) => item.label.toLowerCase().contains(_search.toLowerCase()),
      )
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
        // Drag Handle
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
                      // Title
                      Text(
                        widget.title,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: kBlue,
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Floating Label TextField (Ageing Report Style)
                      TextField(
                        onChanged: (val) => setState(() => _search = val),
                        decoration: InputDecoration(
                          labelText: 'Search',
                          floatingLabelBehavior: FloatingLabelBehavior.auto,
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: Color(0xFF222222),
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: Color(0xFFE5E5EA)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: Color(0xFFE5E5EA)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: Color(0xFFE5E5EA)),
                          ),
                          suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          labelStyle: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: Colors.black,
                          ),
                        ),
                        style: const TextStyle(
                          fontSize: 15,
                          color: Colors.black,
                        ),
                      ),

                      const SizedBox(height: 12),

                      // List
                      SizedBox(
                        height: 300,
                        child: ListView.separated(
                          itemCount: filteredItems.length,
                          separatorBuilder: (_, __) => Container(
                            height: 1,
                            color: kBlue.withOpacity(0.2),
                            margin:
                                const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          itemBuilder: (context, i) {
                            final item = filteredItems[i];
                            final isChecked =
                                _selected.contains(item.value);

                            return ListTile(
                              title: Text(item.label),
                              trailing: Checkbox(
                                value: isChecked,
                                activeColor:
                                    const Color(0xFF007AFF),
                                onChanged: (checked) {
                                  setState(() {
                                    if (checked == true) {
                                      _selected.add(item.value);
                                    } else {
                                      _selected.remove(item.value);
                                    }
                                  });
                                },
                              ),
                              onTap: () {
                                setState(() {
                                  if (isChecked) {
                                    _selected.remove(item.value);
                                  } else {
                                    _selected.add(item.value);
                                  }
                                });
                              },
                            );
                          },
                        ),
                      ),

                      const SizedBox(height: 16),

                      // OK Button
                      SizedBox(
                        width: 335,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                const Color(0xFF007AFF),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.symmetric(
                                vertical: 14),
                          ),
                          onPressed: () {
                            Navigator.of(context).pop(_selected);
                          },
                          child: const Text(
                            'OK',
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

class FilterScreen extends StatefulWidget {
  final Map<String, dynamic>? initialFilters;
  const FilterScreen({Key? key, this.initialFilters}) : super(key: key);

  @override
  State<FilterScreen> createState() => _FilterScreenState();
}

class _FilterScreenState extends State<FilterScreen> {
  String? selectedOrder;
  List<String> selectedPlatforms = [];
  List<Map<String, dynamic>> couriers = [];
  List<Map<String, dynamic>> selectedCouriers = [];
  List<Map<String, dynamic>> cities = [];
  List<Map<String, dynamic>> selectedCities = [];
  List<Map<String, dynamic>> statuses = [];
  List<Map<String, dynamic>> selectedStatuses = [];
  List<Map<String, dynamic>> _allSubStatuses =
      []; // Store all fetched sub-statuses
  List<Map<String, dynamic>> selectedSubStatuses = [];
  String? _courierError;
  String? _statusError;
  String? _subStatusError;
  String? _platformError;
  String? _cityError;
  final AuthService _authService = Get.find<AuthService>();
  List<String> platforms = [];

  // Computed list of sub-statuses filtered by selected statuses
  List<Map<String, dynamic>> get subStatuses {
    if (selectedStatuses.isEmpty) {
      return []; // Return empty list if no status is selected
    }
    // Get IDs of selected statuses
    final selectedStatusIds = selectedStatuses
        .map((e) => e['id'].toString())
        .toSet();
    // Filter sub-statuses where parent_id matches any selected status id
    return _allSubStatuses.where((subStatus) {
      final parentId = subStatus['parent_id']?.toString() ?? '';
      return selectedStatusIds.contains(parentId);
    }).toList();
  }

  static List<String>? _cachedPlatforms;
  static List<Map<String, dynamic>>? _cachedCouriers;
  static List<Map<String, dynamic>>? _cachedCities;
  static List<Map<String, dynamic>>? _cachedStatuses;
  static List<Map<String, dynamic>>? _cachedSubStatuses;

  void resetFilters() {
    setState(() {
      selectedOrder = null;
      selectedPlatforms = [];
      selectedCouriers = [];
      selectedCities = [];
      selectedStatuses = [];
      selectedSubStatuses = [];
    });
  }

  @override
  void initState() {
    super.initState();

    if (widget.initialFilters != null) {
      selectedOrder = widget.initialFilters!['order'] as String?;
      selectedPlatforms = List<String>.from(
        widget.initialFilters!['platform'] ?? [],
      );
      if (widget.initialFilters != null &&
          widget.initialFilters!['courier'] != null) {
        if (widget.initialFilters!['courier'] is List<Map<String, dynamic>>) {
          selectedCouriers = List<Map<String, dynamic>>.from(
            widget.initialFilters!['courier'],
          );
        } else if (widget.initialFilters!['courier'] is List<String>) {
          final names = List<String>.from(widget.initialFilters!['courier']);
          selectedCouriers = couriers
              .where((c) => names.contains(c['name']))
              .toList();
        } else if (widget.initialFilters!['courier'] is Map<String, dynamic>) {
          selectedCouriers = [
            Map<String, dynamic>.from(widget.initialFilters!['courier']),
          ];
        } else {
          selectedCouriers = [];
        }
      } else {
        selectedCouriers = [];
      }
      if (widget.initialFilters != null &&
          widget.initialFilters!['city'] != null) {
        if (widget.initialFilters!['city'] is List<Map<String, dynamic>>) {
          selectedCities = List<Map<String, dynamic>>.from(
            widget.initialFilters!['city'],
          );
        } else if (widget.initialFilters!['city'] is List<String>) {
          final names = List<String>.from(widget.initialFilters!['city']);
          selectedCities = cities
              .where((c) => names.contains(c['name']))
              .toList();
        } else {
          selectedCities = [];
        }
      } else {
        selectedCities = [];
      }
      if (widget.initialFilters != null &&
          widget.initialFilters!['status'] != null) {
        if (widget.initialFilters!['status'] is List<Map<String, dynamic>>) {
          selectedStatuses = List<Map<String, dynamic>>.from(
            widget.initialFilters!['status'],
          );
        } else if (widget.initialFilters!['status'] is List<String>) {
          final names = List<String>.from(widget.initialFilters!['status']);
          selectedStatuses = statuses
              .where((s) => names.contains(s['name']))
              .toList();
        } else if (widget.initialFilters!['status'] is Map<String, dynamic>) {
          selectedStatuses = [
            Map<String, dynamic>.from(widget.initialFilters!['status']),
          ];
        } else {
          selectedStatuses = [];
        }
      } else {
        selectedStatuses = [];
      }
      if (widget.initialFilters != null &&
          widget.initialFilters!['sub_status'] != null) {
        if (widget.initialFilters!['sub_status']
            is List<Map<String, dynamic>>) {
          selectedSubStatuses = List<Map<String, dynamic>>.from(
            widget.initialFilters!['sub_status'],
          );
        } else if (widget.initialFilters!['sub_status'] is List<String>) {
          final names = List<String>.from(widget.initialFilters!['sub_status']);
          selectedSubStatuses = subStatuses
              .where((s) => names.contains(s['name']))
              .toList();
        } else if (widget.initialFilters!['sub_status']
            is Map<String, dynamic>) {
          selectedSubStatuses = [
            Map<String, dynamic>.from(widget.initialFilters!['sub_status']),
          ];
        } else {
          selectedSubStatuses = [];
        }
      } else {
        selectedSubStatuses = [];
      }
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
    if (_cachedPlatforms != null &&
        _cachedCouriers != null &&
        _cachedCities != null &&
        _cachedStatuses != null &&
        _cachedSubStatuses != null) {
      setState(() {
        platforms = List<String>.from(_cachedPlatforms!);
        couriers = List<Map<String, dynamic>>.from(_cachedCouriers!);
        cities = List<Map<String, dynamic>>.from(_cachedCities!);
        statuses = List<Map<String, dynamic>>.from(_cachedStatuses!);
        _allSubStatuses = List<Map<String, dynamic>>.from(_cachedSubStatuses!);
      });
      return;
    }

    await Future.wait([
      _fetchPlatforms(),
      _fetchCities(),
      _fetchStatuses(),
      _fetchSubStatuses(),
      _fetchCouriers(),
    ]);
  }

  Future<void> _fetchPlatforms() async {
    if (_cachedPlatforms != null) {
      setState(() {
        platforms = List<String>.from(_cachedPlatforms!);
      });
      return;
    }
    setState(() {
      _platformError = null;
    });
    try {
      final acno = _authService.getCurrentAcno();
      if (acno == null) {
        setState(() {
          _platformError = 'User not logged in';
        });
        return;
      }
      final service = StatementService();
      final shops = await service.fetchShopNames(acno);
      final loadedPlatforms = shops
          .map(
            (e) => (e['website_name']?.toString().isNotEmpty == true)
                ? e['website_name'].toString()
                : (e['platform_name']?.toString() ?? ''),
          )
          .where((e) => e.isNotEmpty)
          .toList();
      setState(() {
        platforms = loadedPlatforms;
        _cachedPlatforms = List<String>.from(loadedPlatforms);
      });
    } catch (e) {
      setState(() {
        _platformError = 'Failed to load platforms';
      });
    }
  }

  Future<void> _fetchCities() async {
    if (_cachedCities != null) {
      setState(() {
        cities = List<Map<String, dynamic>>.from(_cachedCities!);
      });
      return;
    }
    setState(() {
      _cityError = null;
    });
    try {
      final cachedCities = CitiesService.getCachedCities();
      if (cachedCities != null) {
        setState(() {
          cities = List<Map<String, dynamic>>.from(cachedCities);
          _cachedCities = List<Map<String, dynamic>>.from(cachedCities);
        });
        return;
      }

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
        final loadedCities = cityList
            .map(
              (e) => {
                'id': e['id'].toString(),
                'name': (e['name'] ?? e['city_name'] ?? '').toString(),
              },
            )
            .where((e) => (e['name']?.isNotEmpty ?? false))
            .toList();
        setState(() {
          cities = loadedCities;
          _cachedCities = List<Map<String, dynamic>>.from(loadedCities);
        });
      } else {
        setState(() {
          _cityError = 'Failed to load cities';
        });
      }
    } catch (e) {
      setState(() {
        _cityError = 'Failed to load cities: $e';
      });
    }
  }

  Future<void> _fetchStatuses() async {
    if (_cachedStatuses != null) {
      setState(() {
        statuses = List<Map<String, dynamic>>.from(_cachedStatuses!);
      });
      return;
    }
    setState(() {
      _statusError = null;
    });
    try {
      final response = await Dio().post(
        ApiConfig.getEndpointUrl(ApiConfig.commonStatusEndpoint),
        data: {
          "status_type": ["Customer Service", "System", "Rider"],
        },
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      final List<dynamic> data = response.data;
      // Filter statuses with parent_id = "0"
      final loadedStatuses = data
          .where((e) => e['parent_id']?.toString() == '0')
          .map((e) => {'id': e['id'].toString(), 'name': e['name'].toString()})
          .toList();
      setState(() {
        statuses = loadedStatuses;
        _cachedStatuses = List<Map<String, dynamic>>.from(loadedStatuses);
      });
    } catch (e) {
      setState(() {
        _statusError = 'Failed to load statuses';
      });
    }
  }

  Future<void> _fetchSubStatuses() async {
    if (_cachedSubStatuses != null) {
      setState(() {
        _allSubStatuses = List<Map<String, dynamic>>.from(_cachedSubStatuses!);
      });
      return;
    }
    setState(() {
      _subStatusError = null;
    });
    try {
      final response = await Dio().post(
        ApiConfig.getEndpointUrl(ApiConfig.commonStatusEndpoint),
        data: {
          "status_type": ["Customer Service", "System", "Rider"],
        },
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      final List<dynamic> data = response.data;
      // Store all statuses with parent_id != "0" (including parent_id field for filtering)
      final loadedSubStatuses = data
          .where((e) => e['parent_id']?.toString() != '0')
          .map(
            (e) => {
              'id': e['id'].toString(),
              'name': e['name'].toString(),
              'parent_id': e['parent_id']?.toString() ?? '',
            },
          )
          .toList();
      setState(() {
        _allSubStatuses = loadedSubStatuses;
        _cachedSubStatuses = List<Map<String, dynamic>>.from(loadedSubStatuses);
      });
    } catch (e) {
      setState(() {
        _subStatusError = 'Failed to load sub statuses';
      });
    }
  }

  Future<void> _fetchCouriers() async {
    if (_cachedCouriers != null) {
      setState(() {
        couriers = List<Map<String, dynamic>>.from(_cachedCouriers!);
      });
      return;
    }
    setState(() {
      _courierError = null;
    });
    try {
      final acno = _authService.getCurrentAcno();
      if (acno == null) {
        setState(() {
          _courierError = 'User not logged in';
        });
        return;
      }

      // Try to get cached couriers first
      final cachedCouriers = CourierService.getCachedCouriers(acno);
      if (cachedCouriers != null && cachedCouriers.isNotEmpty) {
        final loadedCouriers = cachedCouriers
            .map(
              (e) => {
                'id': e['id'].toString(),
                'name':
                    (e['account_title']?.toString().isNotEmpty == true &&
                        e['courier_name']?.toString().isNotEmpty == true)
                    ? '${e['account_title']} (${e['courier_name']})'
                    : (e['account_title']?.toString() ??
                          e['courier_name']?.toString() ??
                          ''),
              },
            )
            .where((e) => (e['name']?.isNotEmpty ?? false))
            .toList();

        setState(() {
          couriers = loadedCouriers;
          _cachedCouriers = List<Map<String, dynamic>>.from(loadedCouriers);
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
          _courierError = 'No courier data available';
          couriers = [];
        });
        return;
      }

      final loadedCouriers = data
          .map((e) {
            final id = e['id']?.toString() ?? '';
            final accountTitle = e['account_title']?.toString() ?? '';
            final courierName = e['courier_name']?.toString() ?? '';

            String displayName;
            if (accountTitle.isNotEmpty && courierName.isNotEmpty) {
              displayName = '$accountTitle ($courierName)';
            } else if (accountTitle.isNotEmpty) {
              displayName = accountTitle;
            } else if (courierName.isNotEmpty) {
              displayName = courierName;
            } else {
              displayName = 'Unknown Courier';
            }

            return {'id': id, 'name': displayName};
          })
          .where(
            (e) =>
                (e['id']?.isNotEmpty ?? false) &&
                e['name'] != 'Unknown Courier',
          )
          .toList();

      setState(() {
        couriers = loadedCouriers;
        _cachedCouriers = List<Map<String, dynamic>>.from(loadedCouriers);
        _courierError = null;
      });
    } catch (e) {
      print('🔍 [FILTER DEBUG] Error fetching couriers: $e');
      setState(() {
        _courierError = 'Failed to load couriers: ${e.toString()}';
        couriers = [];
      });
    }
  }

  void clearDropdownCache() {
    _cachedPlatforms = null;
    _cachedCouriers = null;
    _cachedCities = null;
    _cachedStatuses = null;
  }

  Future<void> refreshCouriers() async {
    _cachedCouriers = null;
    await _fetchCouriers();
  }

  Future<void> refreshAllData() async {
    clearDropdownCache();
    await fetchDropdownData();
  }

  static void clearAllFilterCaches() {
    _cachedPlatforms = null;
    _cachedCouriers = null;
    _cachedCities = null;
    _cachedStatuses = null;
  }

  static Future<void> preloadFilterData() async {
    if (_cachedPlatforms != null &&
        _cachedCouriers != null &&
        _cachedCities != null &&
        _cachedStatuses != null) {
      return;
    }

    try {
      final authService = Get.find<AuthService>();
      final acno = authService.getCurrentAcno();
      if (acno == null) return;

      await Future.wait([
        _preloadPlatforms(authService, acno),
        _preloadCities(),
        _preloadStatuses(),
        _preloadCouriers(authService, acno),
      ]);
    } catch (e) {
      print('Filter data preload failed: $e');
    }
  }

  static Future<void> _preloadPlatforms(
    AuthService authService,
    String acno,
  ) async {
    if (_cachedPlatforms != null) return;

    try {
      final service = StatementService();
      final shops = await service.fetchShopNames(acno);
      final loadedPlatforms = shops
          .map(
            (e) => (e['website_name']?.toString().isNotEmpty == true)
                ? e['website_name'].toString()
                : (e['platform_name']?.toString() ?? ''),
          )
          .where((e) => e.isNotEmpty)
          .toList();

      _cachedPlatforms = List<String>.from(loadedPlatforms);
    } catch (e) {
      print('Failed to preload platforms: $e');
    }
  }

  static Future<void> _preloadCities() async {
    if (_cachedCities != null) return;

    try {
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
        final loadedCities = cityList
            .map(
              (e) => {
                'id': e['id'].toString(),
                'name': (e['name'] ?? e['city_name'] ?? '').toString(),
              },
            )
            .where((e) => (e['name']?.isNotEmpty ?? false))
            .toList();

        _cachedCities = List<Map<String, dynamic>>.from(loadedCities);
      }
    } catch (e) {
      print('Failed to preload cities: $e');
    }
  }

  static Future<void> _preloadStatuses() async {
    if (_cachedStatuses != null) return;

    try {
      final response = await Dio().post(
        ApiConfig.getEndpointUrl(ApiConfig.commonStatusEndpoint),
        data: {
          "status_type": ["Customer Service", "System", "Rider"],
        },
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      final List<dynamic> data = response.data;
      final loadedStatuses = data
          .map((e) => {'id': e['id'].toString(), 'name': e['name'].toString()})
          .toList();

      _cachedStatuses = List<Map<String, dynamic>>.from(loadedStatuses);
    } catch (e) {
      print('Failed to preload statuses: $e');
    }
  }

  static Future<void> _preloadCouriers(
    AuthService authService,
    String acno,
  ) async {
    if (_cachedCouriers != null) return;

    try {
      print('🔍 [FILTER PRELOAD] Preloading couriers for acno: $acno');

      final response = await Dio().post(
        ApiConfig.getEndpointUrl(ApiConfig.courierAccountsEndpoint),
        data: {"acno": acno},
        options: Options(headers: {'Content-Type': 'application/json'}),
      );

      if (response.statusCode == 200 && response.data != null) {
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

        if (data.isNotEmpty) {
          final loadedCouriers = data
              .map((e) {
                final id = e['id']?.toString() ?? '';
                final accountTitle = e['account_title']?.toString() ?? '';
                final courierName = e['courier_name']?.toString() ?? '';

                String displayName;
                if (accountTitle.isNotEmpty && courierName.isNotEmpty) {
                  displayName = '$accountTitle ($courierName)';
                } else if (accountTitle.isNotEmpty) {
                  displayName = accountTitle;
                } else if (courierName.isNotEmpty) {
                  displayName = courierName;
                } else {
                  displayName = 'Unknown Courier';
                }

                return {'id': id, 'name': displayName};
              })
              .where(
                (e) =>
                    (e['id']?.isNotEmpty ?? false) &&
                    e['name'] != 'Unknown Courier',
              )
              .toList();

          _cachedCouriers = List<Map<String, dynamic>>.from(loadedCouriers);
        } else {}
      }
    } catch (e) {
      print('🔍 [FILTER PRELOAD] Failed to preload couriers: $e');
    }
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
        _SelectOrdersDropdownState.closeAnyOpenDropdown();
        final result = await showModalBottomSheet<List<String>>(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (ctx) => CustomMultiSelectDialog<String>(
            items: items.map((e) => MultiSelectItem(e, e)).toList(),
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
        margin: const EdgeInsets.only(bottom: 16),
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
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  color: selectedItems.isEmpty ? Colors.black : Colors.black,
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

  void customSnackBar(String title, String message) {
    final snackBar = SnackBar(
      content: Text(message),
      backgroundColor: Colors.red,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.all(16),
      duration: const Duration(seconds: 3),
    );
    final rootContext = Navigator.of(context, rootNavigator: true).context;
    ScaffoldMessenger.of(rootContext).showSnackBar(snackBar);
  }

  @override
  Widget build(BuildContext context) {
    final String? selectedCourierLabel = selectedCouriers.isEmpty
        ? null
        : selectedCouriers.first['name'];
    final List<String> courierLabels = couriers
        .map((e) => e['name'] as String)
        .toList();
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: Colors.black,
            size: 24,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Filter',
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
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () {
          _SelectOrdersDropdownState.closeAnyOpenDropdown();
        },
        child: AnimationLimiter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
            child: Column(
              children: AnimationConfiguration.toStaggeredList(
                duration: const Duration(milliseconds: 500),
                childAnimationBuilder: (widget) => SlideAnimation(
                  verticalOffset: 50.0,
                  child: FadeInAnimation(child: widget),
                ),
                children: [
                  // Orders
                  AbsorbPointer(
                    absorbing: false,
                    child: TextFormField(
                      readOnly: true,
                      controller: TextEditingController(text: selectedOrder ?? ''),
                      style: GoogleFonts.poppins(fontSize: 15, color: Colors.black),
                      decoration: InputDecoration(
                        labelText: 'Orders',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Color(0xFFE5E5EA))),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Color(0xFFE5E5EA))),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Color(0xFFE5E5EA))),
                        suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                        floatingLabelBehavior: FloatingLabelBehavior.auto,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      ),
                      onTap: () async {
                        _SelectOrdersDropdownState.closeAnyOpenDropdown();
                        final options = ['Booked', 'Unbooked'];
                        final result = await showModalBottomSheet<String>(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (ctx) => _SingleSelectDialog(
                            items: options,
                            initialValue: selectedOrder,
                            title: 'Select Orders',
                          ),
                        );
                        if (result != null) {
                          setState(() => selectedOrder = result);
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Status
                  _statusError != null
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 0),
                          child: Text(
                            _statusError!,
                            style: const TextStyle(color: Colors.red),
                          ),
                        )
                      : AbsorbPointer(
                          absorbing: false,
                          child: TextFormField(
                            readOnly: true,
                            controller: TextEditingController(text: selectedStatuses.isNotEmpty ? selectedStatuses.first['name'] as String : ''),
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
                            onTap: () async {
                              _SelectOrdersDropdownState.closeAnyOpenDropdown();
                              final options = statuses.map((e) => e['name'] as String).toList();
                              final result = await showModalBottomSheet<String>(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: Colors.transparent,
                                builder: (ctx) => _SingleSelectDialog(
                                  items: options,
                                  initialValue: selectedStatuses.isNotEmpty ? selectedStatuses.first['name'] as String? : null,
                                  title: 'Status',
                                ),
                              );
                              if (result != null) {
                                setState(() {
                                  selectedStatuses = statuses.where((e) => e['name'] == result).toList();
                                  // Clear selected sub-statuses when status selection changes
                                  selectedSubStatuses = [];
                                });
                              }
                            },
                          ),
                        ),
                  const SizedBox(height: 16),
                  // Sub Status
                  _subStatusError != null
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 0),
                          child: Text(
                            _subStatusError!,
                            style: const TextStyle(color: Colors.red),
                          ),
                        )
                      : AbsorbPointer(
                          absorbing: selectedStatuses.isEmpty,
                          child: Opacity(
                            opacity: selectedStatuses.isEmpty ? 0.5 : 1.0,
                            child: TextFormField(
                              readOnly: true,
                              controller: TextEditingController(
                                text: selectedSubStatuses.isNotEmpty
                                    ? selectedSubStatuses.map((e) => e['name'] as String).join(', ')
                                    : '',
                              ),
                              style: GoogleFonts.poppins(fontSize: 15, color: Colors.black),
                              decoration: InputDecoration(
                                labelText: 'Sub Status',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFE5E5EA))),
                                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFE5E5EA))),
                                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFE5E5EA))),
                                suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                                floatingLabelBehavior: FloatingLabelBehavior.auto,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              ),
                              onTap: selectedStatuses.isEmpty
                                  ? null
                                  : () async {
                                      final options = subStatuses.map((e) => e['name'] as String).toList();
                                      final selected = await showModalBottomSheet<List<String>>(
                                        context: context,
                                        isScrollControlled: true,
                                        backgroundColor: Colors.transparent,
                                        builder: (ctx) => CustomMultiSelectDialog<String>(
                                          items: options.map((e) => MultiSelectItem<String>(e, e)).toList(),
                                          initialValue: selectedSubStatuses.map((e) => e['name'] as String).toList(),
                                          onConfirm: (values) {
                                            Navigator.of(ctx).pop(values);
                                          },
                                          title: 'Select Sub Status',
                                        ),
                                      );
                                      if (selected != null) {
                                        setState(() {
                                          selectedSubStatuses = subStatuses.where((e) => selected.contains(e['name'])).toList();
                                        });
                                      }
                                    },
                            ),
                          ),
                        ),
                  const SizedBox(height: 16),
                  // Platform
                  _platformError != null
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 0),
                          child: Text(
                            _platformError!,
                            style: const TextStyle(color: Colors.red),
                          ),
                        )
                      : TextFormField(
                          readOnly: true,
                          controller: TextEditingController(
                            text: selectedPlatforms.isNotEmpty ? selectedPlatforms.join(', ') : '',
                          ),
                          style: GoogleFonts.poppins(fontSize: 15, color: Colors.black),
                          decoration: InputDecoration(
                            labelText: 'Platform',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFE5E5EA))),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFE5E5EA))),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFE5E5EA))),
                            suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                            floatingLabelBehavior: FloatingLabelBehavior.auto,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          ),
                          onTap: () async {
                            final selected = await showModalBottomSheet<List<String>>(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (ctx) => CustomMultiSelectDialog<String>(
                                items: platforms.map((e) => MultiSelectItem<String>(e, e)).toList(),
                                initialValue: selectedPlatforms,
                                onConfirm: (values) {
                                  Navigator.of(ctx).pop(values);
                                },
                                title: 'Select Platforms',
                              ),
                            );
                            if (selected != null) {
                              setState(() {
                                selectedPlatforms = List<String>.from(selected);
                              });
                            }
                          },
                        ),
                  const SizedBox(height: 16),
                  // Couriers
                  _courierError != null
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: Colors.red.withOpacity(0.3),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.error_outline,
                                  color: Colors.red[700],
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _courierError!,
                                    style: TextStyle(
                                      color: Colors.red[700],
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                GestureDetector(
                                  onTap: refreshCouriers,
                                  child: Icon(
                                    Icons.refresh,
                                    color: Colors.red[700],
                                    size: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : AbsorbPointer(
                          absorbing: false,
                          child: TextFormField(
                            readOnly: true,
                            controller: TextEditingController(
                              text: selectedCouriers.isNotEmpty
                                  ? selectedCouriers.map((e) => e['name'] as String).join(', ')
                                  : '',
                            ),
                            style: GoogleFonts.poppins(fontSize: 15, color: Colors.black),
                            decoration: InputDecoration(
                              labelText: 'Couriers',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFE5E5EA))),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFE5E5EA))),
                              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFE5E5EA))),
                              suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                              floatingLabelBehavior: FloatingLabelBehavior.auto,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            ),
                            onTap: () async {
                              _SelectOrdersDropdownState.closeAnyOpenDropdown();
                              final result = await showModalBottomSheet<List<String>>(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: Colors.transparent,
                                builder: (ctx) => CustomMultiSelectDialog<String>(
                                  items: couriers.map((e) => MultiSelectItem<String>(e['name'] as String, e['name'] as String)).toList(),
                                  initialValue: selectedCouriers.map((e) => e['name'] as String).toList(),
                                  onConfirm: (values) {
                                    Navigator.of(ctx).pop(values);
                                  },
                                  title: 'Select Couriers',
                                ),
                              );
                              if (result != null) {
                                setState(() {
                                  selectedCouriers = couriers
                                      .where((e) => result.contains(e['name']))
                                      .toList();
                                });
                              }
                            },
                          ),
                        ),
                  const SizedBox(height: 16),
                  // Cities
                  _cityError != null
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 0),
                          child: Text(
                            _cityError!,
                            style: const TextStyle(color: Colors.red),
                          ),
                        )
                      : AbsorbPointer(
                          absorbing: false,
                          child: TextFormField(
                            readOnly: true,
                            controller: TextEditingController(
                              text: selectedCities.isNotEmpty
                                  ? selectedCities.map((e) => e['name'] as String).join(', ')
                                  : '',
                            ),
                            style: GoogleFonts.poppins(fontSize: 15, color: Colors.black),
                            decoration: InputDecoration(
                              labelText: 'Cities',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFE5E5EA))),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFE5E5EA))),
                              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFE5E5EA))),
                              suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                              floatingLabelBehavior: FloatingLabelBehavior.auto,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            ),
                            onTap: () async {
                              _SelectOrdersDropdownState.closeAnyOpenDropdown();
                              final result = await showModalBottomSheet<List<String>>(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: Colors.transparent,
                                builder: (ctx) => CustomMultiSelectDialog<String>(
                                  items: cities.map((e) => MultiSelectItem<String>(e['name'] as String, e['name'] as String)).toList(),
                                  initialValue: selectedCities.map((e) => e['name'] as String).toList(),
                                  onConfirm: (values) {
                                    Navigator.of(ctx).pop(values);
                                  },
                                  title: 'Select Cities',
                                ),
                              );
                              if (result != null) {
                                setState(() {
                                  selectedCities = cities
                                      .where((e) => result.contains(e['name']))
                                      .toList();
                                });
                              }
                            },
                          ),
                        ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () {
                        if (selectedOrder == null &&
                            selectedPlatforms.isEmpty &&
                            selectedCouriers.isEmpty &&
                            selectedCities.isEmpty &&
                            selectedStatuses.isEmpty &&
                            selectedSubStatuses.isEmpty) {
                          final rootContext = Navigator.of(
                            context,
                            rootNavigator: true,
                          ).context;
                          customSnackBar(
                            'Error',
                            'Please select at least one filter',
                          );
                          return;
                        }

                        final filters = {
                          'order': selectedOrder,
                          'status': selectedStatuses.toList(),
                          'status_ids': selectedStatuses
                              .map((e) => e['id'])
                              .toList(),
                          'sub_status': selectedSubStatuses.toList(),
                          'sub_status_ids': selectedSubStatuses
                              .map((e) => e['id'])
                              .toList(),
                          'platform': selectedPlatforms,
                          'courier': selectedCouriers.toList(),
                          'courier_ids': selectedCouriers
                              .map((e) => e['id'])
                              .toList(),
                          'city': selectedCities.toList(),
                          'city_ids': selectedCities
                              .map((e) => e['id'])
                              .toList(),
                        };
                        Navigator.of(context).pop(filters);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFF007AFF),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 0,
                      ),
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
                      resetFilters();
                      // Stay on the filter screen; do not navigate back and do not show snackbar
                    },
                    child: const Text(
                      'Reset Filter',
                      style: TextStyle(
                        fontFamily: 'SF Pro Display',
                        fontWeight: FontWeight.w500,
                        fontSize: 16,
                        color: Colors.red,
                        decoration: TextDecoration.none,
                      ),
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

class _FilterDropdown extends StatelessWidget {
  final String hint;
  final String? value;
  final List<String> items;
  final void Function(String?)? onChanged;
  const _FilterDropdown({
    required this.hint,
    required this.value,
    required this.items,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
      child: DropdownButtonFormField<String>(
        value: value,
        items: items
            .map(
              (e) => DropdownMenuItem(
                value: e,
                child: SizedBox(
                  width: 120,
                  child: Text(
                    e,
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      color: Colors.black,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            )
            .toList(),
        onChanged: items.isNotEmpty ? onChanged : null,
        decoration: InputDecoration(
          labelText: items.isNotEmpty ? hint : 'No items available',
          floatingLabelBehavior: FloatingLabelBehavior.auto,
          labelStyle: GoogleFonts.poppins(
            // fontSize: 15, // Removed invalid parameter. Set font size via TextStyle if needed.
            color: Colors.black,
            fontWeight: FontWeight.w500,
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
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
        icon: const Icon(
          Icons.keyboard_arrow_down_rounded,
          color: Color(0xFF222222),
        ),
        style: GoogleFonts.poppins(fontSize: 15, color: Colors.black),
      ),
    );
  }
}

class _SelectOrdersDropdown extends StatefulWidget {
  final String? selectedOrder;
  final List<String> orders;
  final ValueChanged<String?> onChanged;
  const _SelectOrdersDropdown({
    required this.selectedOrder,
    required this.orders,
    required this.onChanged,
  });

  @override
  State<_SelectOrdersDropdown> createState() => _SelectOrdersDropdownState();
}

class _SelectOrdersDropdownState extends State<_SelectOrdersDropdown> {
  static OverlayEntry? _overlayEntry;

  static void closeAnyOpenDropdown() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  final GlobalKey _fieldKey = GlobalKey();
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
      _controller = TextEditingController(text: widget.selectedOrder ?? '');
    _focusNode = FocusNode();
  }

  @override
  void didUpdateWidget(covariant _SelectOrdersDropdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedOrder != widget.selectedOrder) {
      _controller.text = widget.selectedOrder ?? '';
    }
  }

  void _onOrderSelected(String value) {
    setState(() {
      _controller.text = value;
    });
    widget.onChanged(value);
    // Move focus away to trigger floating label
    _focusNode.unfocus();
    _removeDropdown();
  }

  void _showDropdown() {
    closeAnyOpenDropdown();
    final RenderBox renderBox =
        _fieldKey.currentContext!.findRenderObject() as RenderBox;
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
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: widget.orders
                  .map(
                    (order) => ListTile(
                      title: Text(order),
                      onTap: () {
                        _onOrderSelected(order);
                      },
                      selected: widget.selectedOrder == order,
                      selectedTileColor: kBlue.withOpacity(0.1),
                    ),
                  )
                  .toList(),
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
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: _fieldKey,
      onTap: () {
        _focusNode.requestFocus();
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
        child: TextFormField(
          readOnly: true,
          controller: _controller,
          focusNode: _focusNode,
          onTap: () {
            _focusNode.requestFocus();
            if (_overlayEntry == null) {
              _showDropdown();
            } else {
              _removeDropdown();
            }
          },
          decoration: InputDecoration(
            labelText: 'Orders',
            floatingLabelBehavior: FloatingLabelBehavior.auto,
            labelStyle: GoogleFonts.poppins(
              fontSize: 15,
              color: Colors.black,
              fontWeight: FontWeight.w500,
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: Colors.blue.shade300, width: 1.5),
            ),
            suffixIcon: const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: Color(0xFF222222),
            ),
          ),
          style: GoogleFonts.poppins(
            fontSize: 15,
            color: _controller.text.isEmpty ? const Color(0xFF6B6B6B) : Colors.black,
          ),
        ),
      ),
    );
  }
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
                            labelText: 'Search',
                            labelStyle: TextStyle(
                              fontFamily: 'SF Pro Display',
                              fontWeight: FontWeight.w500,
                              fontSize: 14,
                              color: Colors.black,
                            ),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              color: Colors.black,
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(color: Colors.grey, width: 1),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(color: Colors.grey, width: 1),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(color: Colors.blue, width: 1.5),
                            ),
                          ),
                          style: TextStyle(
                            fontFamily: 'SF Pro Display',
                            fontWeight: FontWeight.w400,
                            fontSize: 15,
                            color: Colors.black,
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
