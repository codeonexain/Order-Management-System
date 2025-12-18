import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class GeneralSettingsScreen extends StatefulWidget {
  const GeneralSettingsScreen({Key? key}) : super(key: key);

  @override
  State<GeneralSettingsScreen> createState() => _GeneralSettingsScreenState();
}

class _GeneralSettingsScreenState extends State<GeneralSettingsScreen> {
  String _picklistCreation = 'orders';
  String _displayProductDetails = 'yes';
  String _awbLayout = 'compact';
  String _printsPerPage = '1';
  bool _showSkuOnPrint = true;
  String? _selectedStatus;
  final List<String> _statusOptions = const [
    'Return_Received',
    'Out_of_Stock',
    'Order_Packed',
  ];
  final TextEditingController _tagController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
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
        child: SingleChildScrollView(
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
                setState(() => _awbLayout = value!);
              },
            ),
            _buildRadioTile(
              groupValue: _awbLayout,
              value: 'thermal',
              label: 'Thermal Print',
              onChanged: (value) {
                setState(() => _awbLayout = value!);
              },
            ),
            _buildRadioTile(
              groupValue: _awbLayout,
              value: 'full_page',
              label: 'Full page (A4 size print)',
              onChanged: (value) {
                setState(() => _awbLayout = value!);
              },
            ),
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
            Text(
              'Select Status',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w400,
                fontSize: 13,
                color: Color(0xFF8E8E93),
              ),
            ),
            const SizedBox(height: 4),
            GestureDetector(
              onTap: () async {
                final selected = await showModalBottomSheet<String>(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (ctx) => _StatusSelectDialog(
                    items: _statusOptions,
                    initialValue: _selectedStatus,
                  ),
                );
                if (selected != null) {
                  setState(() {
                    _selectedStatus = selected;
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
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _selectedStatus ?? 'Select Status',
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          color: _selectedStatus == null ? Colors.grey : Colors.black,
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
            TextField(
              controller: _tagController,
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE5E5EA)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF007AFF), width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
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
            const SizedBox(height: 12),
            Text(
              'Tags that will automatically appear in the field of a Tag, You can use these predefined vars: '
              '{{Return_Received}}, {{Out_of_Stock}}, {{Order_Packed}},',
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
                onPressed: () {
                  // TODO: Persist settings
                },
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
    )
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
}

class _StatusSelectDialog extends StatefulWidget {
  final List<String> items;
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
                            final isSelected = _selected == item;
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
                                  _selected = item;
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
