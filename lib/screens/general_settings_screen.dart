import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:get/get.dart';
import 'package:dio/dio.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'order_list_screen.dart';
import 'report.dart' as report;
import '../utils/Layout/app_bottom_bar.dart';
import '../services/auth_service.dart';
import '../services/picklist_service.dart';
import '../services/scan_update_service.dart';
import '../config/api_config.dart';
import '../utils/custom_snackbar.dart';

class GeneralSettingsScreen extends StatefulWidget {
  const GeneralSettingsScreen({Key? key}) : super(key: key);

  @override
  State<GeneralSettingsScreen> createState() => _GeneralSettingsScreenState();
}

class _GeneralSettingsScreenState extends State<GeneralSettingsScreen> {
  bool _isLoading = true;
  String _picklistCreation = 'orders';
  String _displayProductDetails = 'yes';
  String _awbLayout = 'compact';
  String _printsPerPage = '1';
  bool _showSkuOnPrint = true;
  String? _selectedStatus;
  int? _settingsId;
  int? _scanUpdateRecordId;
  int? _scanUpdateStatusId;
  List<Map<String, dynamic>> _scanUpdateOptions = [];
  List<int> _scanUpdateStatusIds = [];
  List<Map<String, dynamic>> _scanUpdateRows = [];
  final TextEditingController _tagController = TextEditingController();
  final List<TextEditingController> _tagInputControllers = [];
  final AuthService _authService = Get.find<AuthService>();
  final PicklistService _picklistService = PicklistService();
  final ScanUpdateService _scanUpdateService = ScanUpdateService();

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  @override
  void dispose() {
    _tagController.dispose();
    for (final c in _tagInputControllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _initializeData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      await Future.wait([
        _loadInitialSettings(),
        _loadScanUpdateSettings(),
        _loadStatusOptions(),
      ]);
    } catch (_) {
      // Ignore errors here; individual loaders already handle failures.
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadInitialSettings() async {
    try {
      final acno = _authService.getCurrentAcno();
      if (acno == null || acno.isEmpty) {
        return;
      }

      final settings = await _picklistService.fetchGeneralSettings(acno: acno);
      if (settings == null) {
        return;
      }

      setState(() {
        _settingsId = int.tryParse(settings['id']?.toString() ?? '');

        final type = settings['type']?.toString().toUpperCase();
        _picklistCreation = type == 'P' ? 'products' : 'orders';

        final showProducts = settings['show_products']?.toString();
        _displayProductDetails = showProducts == '1' ? 'yes' : 'no';

        final skuOnPrint = settings['sku_on_print']?.toString();
        _showSkuOnPrint = skuOnPrint == '1';

        // print_type: 0 for Compact Print, 1 for Thermal Print, 2 for full page A4 size
        final printTypeStr = settings['print_type']?.toString() ?? '0';
        final printType = int.tryParse(printTypeStr) ?? 0;
        if (printType == 1) {
          _awbLayout = 'thermal';
        } else if (printType == 2) {
          _awbLayout = 'full_page';
          // Only set print count when print type is full page (2)
          final printCount = settings['print_count']?.toString();
          if (printCount == '1' || printCount == '2' || printCount == '3') {
            _printsPerPage = printCount!;
          } else {
            _printsPerPage = '1';
          }
        } else {
          _awbLayout = 'compact';
        }
      });
    } catch (_) {
      // Silently ignore; keep defaults if loading fails
    }
  }

  Future<void> _loadScanUpdateSettings() async {
    try {
      final acno = _authService.getCurrentAcno();
      if (acno == null || acno.isEmpty) {
        return;
      }

      final settings = await _scanUpdateService.fetchScanUpdateSettings(acno: acno);
      if (settings.isEmpty) {
        return;
      }

      setState(() {
        _scanUpdateRows = settings
            .whereType<Map<String, dynamic>>()
            .map((e) {
              final row = Map<String, dynamic>.from(e);
              final existingTags = row['tags']?.toString().trim() ?? '';
              List<String> tagsList = [];
              if (existingTags.isNotEmpty) {
                tagsList = existingTags
                    .split(',')
                    .map((t) => t.trim())
                    .where((t) => t.isNotEmpty)
                    .toList();
              }
              row['tags_list'] = tagsList;
              return row;
            })
            .toList();

        _scanUpdateStatusIds = _scanUpdateRows
            .map((e) => int.tryParse(e['status_id']?.toString() ?? ''))
            .whereType<int>()
            .toList();

        for (final c in _tagInputControllers) {
          c.dispose();
        }
        _tagInputControllers.clear();
        for (int i = 0; i < _scanUpdateRows.length; i++) {
          final tagsList = (_scanUpdateRows[i]['tags_list'] as List?)?.cast<String>() ?? <String>[];
          final String initialText = tagsList.isNotEmpty
              ? _formatTagForDisplay(tagsList.first)
              : '';
          _tagInputControllers.add(TextEditingController(text: initialText));
        }
      });
    } catch (_) {
      // Ignore errors; leave list empty
    }
  }

  Future<void> _loadStatusOptions() async {
    try {
      final response = await Dio().post(
        ApiConfig.getEndpointUrl(ApiConfig.commonStatusEndpoint),
        data: {
          'status_type': ['System', 'Rider'],
        },
        options: Options(headers: {'Content-Type': 'application/json'}),
      );

      if (response.statusCode == 200 && response.data != null) {
        final dynamic raw = response.data;
        final List<dynamic> dataList = raw is List
            ? raw
            : (raw['data'] ?? raw['payload'] ?? []);

        final List<Map<String, dynamic>> allOptions = dataList
            .map((item) {
              if (item is! Map) return null;
              final map = item as Map;
              final id = int.tryParse(map['id']?.toString() ?? '');
              final name = (map['name'] ?? map['status_name'] ?? '').toString();
              if (id == null || name.isEmpty) {
                return null;
              }
              return <String, dynamic>{
                'id': id,
                'name': name,
              };
            })
            .whereType<Map<String, dynamic>>()
            .toList();
        setState(() {
          // Always use the full list from common/status so
          // the dropdown truly reflects the common status API.
          _scanUpdateOptions = allOptions;
        });
      }
    } catch (_) {
      // Ignore errors; leave list empty
    }
  }

  void _removeScanUpdateRow(int index) {
    if (index < 0 || index >= _scanUpdateRows.length) {
      return;
    }

    setState(() {
      _scanUpdateRows.removeAt(index);
      if (_tagInputControllers.length > index) {
        _tagInputControllers[index].dispose();
        _tagInputControllers.removeAt(index);
      }
      _scanUpdateStatusIds = _scanUpdateRows
          .map((e) => int.tryParse(e['status_id']?.toString() ?? ''))
          .whereType<int>()
          .toList();
    });

    _loadStatusOptions();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: const Text(
          'General Settings',
          style: TextStyle(
            fontFamily: 'SF Pro Display',
            fontWeight: FontWeight.w600,
            fontSize: 20,
            color: Colors.black,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        surfaceTintColor: Colors.white,
        centerTitle: false,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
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
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFF007AFF)),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
            Text(
              'Picklist and Print Settings',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w700,
                fontSize: 20,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 24),
            _buildSectionHeader('How should we create your picklist?'),
            _buildRadioTile(
              groupValue: _picklistCreation,
              value: 'orders',
              label: 'By Orders',
              onChanged: (value) {
                setState(() => _picklistCreation = value!);
              },
            ),
            _buildRadioTile(
              groupValue: _picklistCreation,
              value: 'products',
              label: 'By Products',
              onChanged: (value) {
                setState(() => _picklistCreation = value!);
              },
            ),
            const SizedBox(height: 24),
            _buildSectionHeader('Display product details on AWBs?'),
            _buildRadioTile(
              groupValue: _displayProductDetails,
              value: 'yes',
              label: 'Yes, Include product details',
              onChanged: (value) {
                setState(() => _displayProductDetails = value!);
              },
            ),
            _buildRadioTile(
              groupValue: _displayProductDetails,
              value: 'no',
              label: 'No, Keep them simple',
              onChanged: (value) {
                setState(() => _displayProductDetails = value!);
              },
            ),
            const SizedBox(height: 24),
            _buildSectionHeader('Choose your Airway Bill print layout'),
            _buildRadioTile(
              groupValue: _awbLayout,
              value: 'compact',
              label: 'Compact (2/3 size print)',
              onChanged: (value) {
                setState(() {
                  _awbLayout = value!;
                  if (_awbLayout != 'full_page') {
                    _printsPerPage = '1';
                  }
                });
              },
            ),
            _buildRadioTile(
              groupValue: _awbLayout,
              value: 'thermal',
              label: 'Thermal Print',
              onChanged: (value) {
                setState(() {
                  _awbLayout = value!;
                  if (_awbLayout != 'full_page') {
                    _printsPerPage = '1';
                  }
                });
              },
            ),
            _buildRadioTile(
              groupValue: _awbLayout,
              value: 'full_page',
              label: 'Full page (A4 size print)',
              onChanged: (value) {
                setState(() {
                  _awbLayout = value!;
                });
              },
            ),
            if (_awbLayout == 'full_page') ...[
              const SizedBox(height: 24),
              _buildSectionHeader('Print per page (full page)'),
              _buildRadioTile(
                groupValue: _printsPerPage,
                value: '1',
                label: '1 Print per page',
                onChanged: (value) {
                  setState(() => _printsPerPage = value!);
                },
              ),
              _buildRadioTile(
                groupValue: _printsPerPage,
                value: '2',
                label: '2 Prints per page',
                onChanged: (value) {
                  setState(() => _printsPerPage = value!);
                },
              ),
              _buildRadioTile(
                groupValue: _printsPerPage,
                value: '3',
                label: '3 Prints per page',
                onChanged: (value) {
                  setState(() => _printsPerPage = value!);
                },
              ),
            ],
            const SizedBox(height: 24),
            const Divider(color: Color(0xFFE5E5EA), thickness: 1),
            const SizedBox(height: 16),
            Text(
              'Show SKU on print',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'HIDE/SHOW',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w400,
                    fontSize: 12,
                    color: Color(0xFF8E8E93),
                  ),
                ),
                Switch(
                  value: _showSkuOnPrint,
                  activeColor: Colors.white,
                  activeTrackColor: Color(0xFF007AFF),
                  onChanged: (value) {
                    setState(() {
                      _showSkuOnPrint = value;
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Divider(color: Color(0xFFE5E5EA), thickness: 1),
            const SizedBox(height: 24),
            Text(
              'Scan & Update Settings',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w700,
                fontSize: 18,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 16),
            for (int i = 0; i < _scanUpdateRows.length; i++) ...[
              if (i > 0) const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Select Status',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w400,
                      fontSize: 13,
                      color: const Color(0xFF8E8E93),
                    ),
                  ),
                  if (_scanUpdateRows.length > 1)
                    GestureDetector(
                      onTap: () => _removeScanUpdateRow(i),
                      child: SvgPicture.asset(
                        'assets/Delete.svg',
                        width: 20,
                        height: 20,
                        color: const Color(0xFF007AFF),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              GestureDetector(
                onTap: () async {
                  final row = _scanUpdateRows[i];
                  final statusId = int.tryParse(row['status_id']?.toString() ?? '');
                  final currentName = _getStatusNameForId(statusId);
                  final selected = await showModalBottomSheet<Map<String, dynamic>>(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (ctx) => _StatusSelectDialog(
                      items: _scanUpdateOptions,
                      initialValue: currentName,
                    ),
                  );
                  if (selected != null) {
                    setState(() {
                      _scanUpdateRows[i]['status_id'] = selected['id'];
                    });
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
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _getStatusNameForId(int.tryParse(_scanUpdateRows[i]['status_id']?.toString() ?? ''))
                              .isNotEmpty
                              ? _getStatusNameForId(int.tryParse(_scanUpdateRows[i]['status_id']?.toString() ?? ''))
                              : 'Select Status',
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            color: _getStatusNameForId(int.tryParse(_scanUpdateRows[i]['status_id']?.toString() ?? ''))
                                    .isNotEmpty
                                ? Colors.black
                                : Colors.grey,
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
              Text(
                'Tag',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w400,
                  fontSize: 13,
                  color: const Color(0xFF8E8E93),
                ),
              ),
              const SizedBox(height: 4),
              Builder(
                builder: (context) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _tagInputControllers.length > i
                            ? _tagInputControllers[i]
                            : null,
                        onChanged: (value) => _onTagFieldChanged(i, value),
                        decoration: InputDecoration(
                          hintText: 'Add Tag',
                          hintStyle: GoogleFonts.poppins(
                            fontSize: 13,
                            color: const Color(0xFF8E8E93),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFFE5E5EA)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFF007AFF), width: 1.5),
                          ),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildPredefinedVarButton(i, '{{Return_Received}}'),
                          _buildPredefinedVarButton(i, '{{Out_of_Stock}}'),
                          _buildPredefinedVarButton(i, '{{Order_Packed}}'),
                        ],
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
            ],
            GestureDetector(
              onTap: () {
                setState(() {
                  _scanUpdateRows.add({
                    'id': null,
                    'status_id': null,
                    'tags': '',
                    'tags_list': <String>[],
                  });
                  _tagInputControllers.add(TextEditingController());

                  _scanUpdateStatusIds = _scanUpdateRows
                      .map((e) => int.tryParse(e['status_id']?.toString() ?? ''))
                      .whereType<int>()
                      .toList();
                });
              },
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFF007AFF)),
                    ),
                    child: const Icon(Icons.add, size: 18, color: Color(0xFF007AFF)),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Add More',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                      color: const Color(0xFF007AFF),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Tags that will automatically appear in the field of a Tag.',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w400,
                fontSize: 12,
                color: const Color(0xFF8E8E93),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _saveSettings,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF007AFF),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  'Save Settings',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: const LayoutFAB(),
      bottomNavigationBar: AppBottomBar(
        selectedIndex: 3,
        onOrderListTap: () => Get.to(() => const OrderListScreen(from: 'general_settings')),
        onReportsTap: () => Get.to(() => const report.ReportsScreen(from: 'general_settings')),
      ),
    );
  }

  Widget _buildSectionHeader(String text) {
    return Text(
      text,
      style: GoogleFonts.inter(
        fontWeight: FontWeight.w600,
        fontSize: 16,
        color: Colors.black,
      ),
    );
  }

  String _getStatusNameForId(int? id) {
    if (id == null) return '';
    for (final opt in _scanUpdateOptions) {
      final optId = opt['id'] as int?;
      if (optId != null && optId == id) {
        return opt['name']?.toString() ?? '';
      }
    }
    return '';
  }

  String _formatTagForDisplay(String tag) {
    String t = tag.trim();
    if (t.startsWith('{{') && t.endsWith('}}') && t.length > 4) {
      t = t.substring(2, t.length - 2);
    }
    if (t.isEmpty) return t;
    return t[0].toUpperCase() + t.substring(1);
  }

  void _addTagToRow(int index, String tag) {
    final trimmed = tag.trim();
    if (trimmed.isEmpty) {
      return;
    }
    final normalized = trimmed.replaceAll('_', ' ');
    setState(() {
      _scanUpdateRows[index]['tags_list'] = <String>[normalized];
      _scanUpdateRows[index]['tags'] = normalized;
    });
    if (_tagInputControllers.length > index) {
      _tagInputControllers[index].text = _formatTagForDisplay(normalized);
    }
  }

  void _onTagFieldChanged(int index, String value) {
    final trimmed = value.trim();
    final normalized = trimmed.replaceAll('_', ' ');
    setState(() {
      if (normalized.isEmpty) {
        _scanUpdateRows[index]['tags_list'] = <String>[];
        _scanUpdateRows[index]['tags'] = '';
      } else {
        _scanUpdateRows[index]['tags_list'] = <String>[normalized];
        _scanUpdateRows[index]['tags'] = normalized;
      }
    });
  }

  void _removeTagFromRow(int index, String tag) {
    final existing = (_scanUpdateRows[index]['tags_list'] as List?)?.cast<String>() ?? <String>[];
    if (!existing.contains(tag)) {
      return;
    }

    setState(() {
      final updated = List<String>.from(existing)..remove(tag);
      _scanUpdateRows[index]['tags_list'] = updated;
      _scanUpdateRows[index]['tags'] = updated.join(',');
    });
  }

  Widget _buildTagChipForRow(int index, String tag) {
    return Padding(
      padding: const EdgeInsets.only(right: 8.0, bottom: 8.0),
      child: Chip(
        label: Text(tag),
        deleteIcon: const Icon(
          Icons.close,
          size: 16,
        ),
        onDeleted: () => _removeTagFromRow(index, tag),
      ),
    );
  }

  void _setPredefinedTagForRow(int index, String tag) {
    final normalized = tag
        .replaceAll('{{', '')
        .replaceAll('}}', '')
        .replaceAll('_', ' ')
        .toLowerCase();
    setState(() {
      _scanUpdateRows[index]['tags_list'] = <String>[normalized];
      _scanUpdateRows[index]['tags'] = normalized;
      if (_tagInputControllers.length > index) {
        _tagInputControllers[index].text = _formatTagForDisplay(normalized);
      }
    });
  }

  Widget _buildPredefinedVarButton(int index, String tag) {
    final tagsList = (_scanUpdateRows[index]['tags_list'] as List?)?.cast<String>() ?? <String>[];
    final bool isSelected = tagsList.length == 1 && tagsList.first == tag;

    return GestureDetector(
      onTap: () => _setPredefinedTagForRow(index, tag),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF007AFF).withOpacity(0.08) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? const Color(0xFF007AFF) : const Color(0xFFE5E5EA),
          ),
        ),
        child: Text(
          tag,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: isSelected ? const Color(0xFF007AFF) : const Color(0xFF111111),
          ),
        ),
      ),
    );
  }

  Widget _buildRadioTile({
    required String groupValue,
    required String value,
    required String label,
    required ValueChanged<String?> onChanged,
  }) {
    return RadioListTile<String>(
      dense: true,
      contentPadding: EdgeInsets.zero,
      value: value,
      groupValue: groupValue,
      onChanged: onChanged,
      activeColor: const Color(0xFF007AFF),
      title: Text(
        label,
        style: GoogleFonts.inter(
          fontWeight: FontWeight.w400,
          fontSize: 14,
          color: const Color(0xFF111111),
        ),
      ),
    );
  }

  Future<void> _saveSettings() async {
    try {
      final acno = _authService.getCurrentAcno();
      if (acno == null || acno.isEmpty) {
        customSnackBar('Error', 'Account number not found. Please log in again.');
        return;
      }

      final picklistType = _picklistCreation == 'orders' ? 'O' : 'P';
      final showProducts = _displayProductDetails == 'yes' ? '1' : '0';

      int printType = 0;
      if (_awbLayout == 'thermal') {
        printType = 1;
      } else if (_awbLayout == 'full_page') {
        printType = 2;
      }

      // printTypeOptions is always 1, except when printType = 2 (full page), then use page count
      int printTypeOptions = 1;
      if (printType == 2) {
        printTypeOptions = int.tryParse(_printsPerPage) ?? 1;
      }

      await _picklistService.saveGeneralSettings(
        acno: acno,
        picklistType: picklistType,
        showProducts: showProducts,
        skuOnPrint: _showSkuOnPrint ? 1 : 0,
        printTypeOptions: printTypeOptions,
        printType: printType,
        id: _settingsId,
      );

      // Prepare Scan & Update details
      final List<String> statusValues = [];
      final List<String> tagsValues = [];
      final List<String> scanupdateIds = [];

      for (final row in _scanUpdateRows) {
        final statusIdStr = row['status_id']?.toString().trim();
        final tagStr = row['tags']?.toString().trim();
        final idStr = row['id']?.toString().trim();

        if (statusIdStr == null || statusIdStr.isEmpty) {
          continue;
        }
        if (tagStr == null || tagStr.isEmpty) {
          continue;
        }

        statusValues.add(statusIdStr);
        tagsValues.add(tagStr.toLowerCase());
        scanupdateIds.add(idStr != null && idStr.isNotEmpty ? idStr : '0');
      }

      if (statusValues.isNotEmpty && tagsValues.isNotEmpty && scanupdateIds.isNotEmpty) {
        await _scanUpdateService.updateScanUpdateSettings(
          acno: acno,
          statusValues: statusValues,
          tagsValues: tagsValues,
          scanupdateIds: scanupdateIds,
        );
      }

      customSnackBar('Success', 'Settings saved successfully');
    } catch (e) {
      customSnackBar('Error', e.toString());
    }
  }
}

class _StatusSelectDialog extends StatefulWidget {
  final List<Map<String, dynamic>> items;
  final String? initialValue;

  const _StatusSelectDialog({
    Key? key,
    required this.items,
    required this.initialValue,
  }) : super(key: key);

  @override
  State<_StatusSelectDialog> createState() => _StatusSelectDialogState();
}

class _StatusSelectDialogState extends State<_StatusSelectDialog> {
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
      .where((item) => (item['name']?.toString().toLowerCase() ?? '')
        .contains(_search.toLowerCase()))
      .toList();
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: SafeArea(
        top: false,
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
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Select Status',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: Colors.black,
                        ),
                      ),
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
                            final label = item['name']?.toString() ?? '';
                            final isSelected = _selected == label;
                            return ListTile(
                              title: Text(label.isEmpty ? '-' : label),
                              trailing: isSelected
                                  ? const Icon(
                                      Icons.arrow_forward_ios_rounded,
                                      color: Color(0xFF007AFF),
                                      size: 18,
                                    )
                                  : null,
                              onTap: () {
                                setState(() {
                                  _selected = label;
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
          ],
        ),
      ),
    );
  }
}
