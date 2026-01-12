import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'order_list_screen.dart';
import '../utils/Layout/app_bottom_bar.dart';
import '../services/cities_service.dart';
import '../config/api_config.dart';
import 'package:dio/dio.dart';
import '../network/order_service.dart';
import '../utils/custom_snackbar.dart';

class QuickEditScreen extends StatefulWidget {
  final Map<String, dynamic> order;
  const QuickEditScreen({Key? key, required this.order}) : super(key: key);

  @override
  State<QuickEditScreen> createState() => _QuickEditScreenState();
}

class _QuickEditScreenState extends State<QuickEditScreen> {
  late final TextEditingController nameController;
  late final TextEditingController emailController;
  late final TextEditingController contactController;
  late final TextEditingController addressController;
  late final TextEditingController address2Controller;
  late final TextEditingController weightController;
  late final TextEditingController tagController;
  late String selectedCity;
  bool _isLoading = false;

  
  List<String> cityList = [];
  List<Map<String, dynamic>> cityObjects = []; 
  bool _isLoadingCities = false;
  String? _cityError;

  
  List<String> tags = [];
  final TextEditingController _tagInputController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initializeControllers();
    
    _loadCitiesImmediately();
  }

  void _loadCitiesImmediately() {
    
    final cachedCities = CitiesService.getCachedCities();
    if (cachedCities != null) {
      final cityNames = cachedCities.map((e) => (e['name'] ?? '').toString()).where((e) => e.isNotEmpty).toList();
      final cityObjects = cachedCities.map((e) => Map<String, dynamic>.from(e)).toList();
      setState(() {
        this.cityList = cityNames;
        this.cityObjects = cityObjects;
        
        if (widget.order['destination_city'] != null && cityList.contains(widget.order['destination_city'])) {
          selectedCity = widget.order['destination_city'];
        } else if (selectedCity.isEmpty || !cityList.contains(selectedCity)) {
          selectedCity = cityList.isNotEmpty ? cityList.first : '';
        }
        _isLoadingCities = false;
      });
    }
    
    
    _fetchCities();
  }

  void _initializeControllers() {
    final order = widget.order;
   
    
    nameController = TextEditingController(text: order['consignee_name'] ?? '');
    emailController = TextEditingController(text: order['consignee_email'] ?? '');
    contactController = TextEditingController(text: order['consignee_contact'] ?? '');
    addressController = TextEditingController(text: order['consignee_address'] ?? '');
    address2Controller = TextEditingController(text: order['consignee_address2'] ?? '');
    weightController = TextEditingController(text: order['weight']?.toString() ?? '');
    tagController = TextEditingController(text: order['tags_name'] ?? '');
    selectedCity = order['destination_city'] ?? '';
    
    
    final existingTags = order['tags_name']?.toString().trim() ?? '';
    if (existingTags.isNotEmpty && existingTags != '-' && existingTags.toUpperCase() != 'NONE') {
      tags = existingTags.split(',').map((tag) => tag.trim()).where((tag) => tag.isNotEmpty).toList();
    }
    
   
  }

  void _updateOrderData(Map<String, dynamic> updatedOrder) {
    
    nameController.text = updatedOrder['consignee_name'] ?? '';
    emailController.text = updatedOrder['consignee_email'] ?? '';
    contactController.text = updatedOrder['consignee_contact'] ?? '';
    addressController.text = updatedOrder['consignee_address'] ?? '';
    address2Controller.text = updatedOrder['consignee_address2'] ?? '';
    weightController.text = updatedOrder['weight']?.toString() ?? '';
    tagController.text = updatedOrder['tags_name'] ?? '';
    
    
    final existingTags = updatedOrder['tags_name']?.toString().trim() ?? '';
    if (existingTags.isNotEmpty && existingTags != '-' && existingTags.toUpperCase() != 'NONE') {
      setState(() {
        tags = existingTags.split(',').map((tag) => tag.trim()).where((tag) => tag.isNotEmpty).toList();
      });
    } else {
      setState(() {
        tags = [];
      });
    }
    
    
    final newCity = updatedOrder['destination_city'] ?? '';
    if (newCity.isNotEmpty && newCity != selectedCity) {
      setState(() {
        selectedCity = newCity;
      });
    }
  }

  Future<void> _fetchCities() async {
    
    if (cityList.isNotEmpty && !_isLoadingCities) {
      return;
    }
    
    setState(() { _isLoadingCities = true; _cityError = null; });
    try {
      
      final cachedCities = CitiesService.getCachedCities();
      if (cachedCities != null) {
        final cityNames = cachedCities.map((e) => (e['name'] ?? '').toString()).where((e) => e.isNotEmpty).toList();
        final cityObjects = cachedCities.map((e) => Map<String, dynamic>.from(e)).toList();
        setState(() {
          this.cityList = cityNames;
          this.cityObjects = cityObjects;
          
          if (widget.order['destination_city'] != null && cityList.contains(widget.order['destination_city'])) {
            selectedCity = widget.order['destination_city'];
          } else if (selectedCity.isEmpty || !cityList.contains(selectedCity)) {
            selectedCity = cityList.isNotEmpty ? cityList.first : '';
          }
          _isLoadingCities = false;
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
        List<dynamic> cityApiList;
        if (data is List) {
          cityApiList = data;
        } else if (data is Map && data['payload'] is List) {
          cityApiList = data['payload'];
        } else {
          cityApiList = [];
        }
        final cityNames = cityApiList.map((e) => (e['name'] ?? e['city_name'] ?? '').toString()).where((e) => e.isNotEmpty).toList();
        final cityObjects = cityApiList.map((e) => Map<String, dynamic>.from(e)).toList();
        setState(() {
          this.cityList = cityNames;
          this.cityObjects = cityObjects;
          
          if (widget.order['destination_city'] != null && cityList.contains(widget.order['destination_city'])) {
            selectedCity = widget.order['destination_city'];
          } else if (selectedCity.isEmpty || !cityList.contains(selectedCity)) {
            selectedCity = cityList.isNotEmpty ? cityList.first : '';
          }
          _isLoadingCities = false;
        });
      } else {
        setState(() {
          _cityError = 'Failed to load cities';
          _isLoadingCities = false;
        });
      }
    } catch (e) {
      setState(() {
        _cityError = 'Failed to load cities: $e';
        _isLoadingCities = false;
      });
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    contactController.dispose();
    addressController.dispose();
    address2Controller.dispose();
    weightController.dispose();
    tagController.dispose();
    _tagInputController.dispose();
    super.dispose();
  }

  Map<String, dynamic> _getUpdatedOrderData() {
    return {
      ...widget.order,
      'consignee_name': nameController.text.trim(),
      'consignee_email': emailController.text.trim(),
      'consignee_contact': contactController.text.trim(),
      'consignee_address': addressController.text.trim(),
      'consignee_address2': address2Controller.text.trim(),
      'weight': weightController.text.trim(),
      'tags_name': tags.join(','),
      'destination_city': selectedCity,
    };
  }

  void _addTag(String tag) {
    final trimmedTag = tag.trim();
    if (trimmedTag.isNotEmpty && !tags.contains(trimmedTag)) {
      setState(() {
        tags.add(trimmedTag);
      });
      _tagInputController.clear();
    }
  }

  void _removeTag(String tag) {
    setState(() {
      tags.remove(tag);
    });
  }

  Future<void> _submitQuickEdit() async {
    setState(() { _isLoading = true; });
    try {
      final acno = widget.order['acno']?.toString() ?? '';
      final idRaw = widget.order['id'] ?? '';
      final id = int.tryParse(idRaw.toString()) ?? 0;
      
      
      int destinationCityId = 655; 
      
      
      final originalCity = widget.order['destination_city']?.toString() ?? '';
      if (selectedCity == originalCity) {
        final originalCityId = widget.order['destination_city_id'];
        destinationCityId = int.tryParse(originalCityId?.toString() ?? '655') ?? 655;
       
      } else if (selectedCity.isNotEmpty) {
        
        try {
          print('🔍 Looking for city: "$selectedCity"');
          print('🔍 Available cities: ${cityObjects.length}');
          
          
          Map<String, dynamic>? selectedCityData;
          for (final city in cityObjects) {
            final cityName = (city['name'] ?? '').toString();
            final cityNameAlt = (city['city_name'] ?? '').toString();
            
            if (cityName == selectedCity || cityNameAlt == selectedCity) {
              selectedCityData = city;
              
              break;
            }
          }
          
          if (selectedCityData != null) {
            destinationCityId = int.tryParse(selectedCityData['id']?.toString() ?? '655') ?? 655;
           
          } else {
            
            
            
            final cachedCities = CitiesService.getCachedCities();
            if (cachedCities != null) {
              
              
              
              for (final city in cachedCities) {
                final cityName = (city['name'] ?? '').toString();
                final cityNameAlt = (city['city_name'] ?? '').toString();
                
                if (cityName == selectedCity || cityNameAlt == selectedCity) {
                  selectedCityData = city;

                  break;
                }
              }
              
              if (selectedCityData != null) {
                destinationCityId = int.tryParse(selectedCityData['id']?.toString() ?? '655') ?? 655;
                
              } else {
                
                destinationCityId = 655;
              }
            } else {
              
              
              final response = await Dio().post(
                ApiConfig.getEndpointUrl(ApiConfig.citiesEndpoint),
                data: {"country_id": 1},
                options: Options(headers: {'Content-Type': 'application/json'}),
              );
              if (response.statusCode == 200 && response.data != null) {
                final data = response.data;
                List<dynamic> cityApiList;
                if (data is List) {
                  cityApiList = data;
                } else if (data is Map && data['payload'] is List) {
                  cityApiList = data['payload'];
                } else {
                  cityApiList = [];
                }
                
               
                
                
                for (final city in cityApiList) {
                  final cityName = (city['name'] ?? '').toString();
                  final cityNameAlt = (city['city_name'] ?? '').toString();
                  
                  if (cityName == selectedCity || cityNameAlt == selectedCity) {
                    selectedCityData = city;
                    
                    break;
                  }
                }
                
                if (selectedCityData != null) {
                  destinationCityId = int.tryParse(selectedCityData['id']?.toString() ?? '655') ?? 655;
                  
                } else {
                  
                  destinationCityId = 655;
                }
              }
            }
          }
        } catch (e) {
          print('🔍 Error mapping city name to ID: $e');
          destinationCityId = 655;
        }
      }
      
      
      final shippingChargesRaw = widget.order['shipping_charges'] ?? 0;
      final shippingCharges = int.tryParse(shippingChargesRaw.toString()) ?? 0;
      
      final weightRaw = weightController.text.trim();
      final weight = double.tryParse(weightRaw) ?? 0.0;
      
      final requestBody = {
          "acno": acno,
          "id": id,
          "consignee_name": nameController.text.trim(),
          "consignee_email": emailController.text.trim(),
          "consignee_no": contactController.text.trim(),
          "consignee_address": addressController.text.trim(),
        "shipping_charges": shippingCharges,
        "destination_city_id": destinationCityId,
        "weight": weight,
        "tags_name": tags.join(','),
      };
      
      
      
      final requestHeaders = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer QoVDWMtOU9sUzi543rtAVcaeAiEoDH/lQMmuxj4JbjO54gmraIr8QwAloW2F8KEM4PEU9zibMkdCp5RMU3LFqg==',
      };
      
      final response = await Dio().post(
        ApiConfig.getEndpointUrl(ApiConfig.orderQuickEditEndpoint),
        data: requestBody,
        options: Options(
          headers: requestHeaders,
        ),
      );
      
      if (response.statusCode == 200 && (response.data['status'] == 1 || response.data['success'] == true)) {
        try {
          final originalTags = (widget.order['tags_name'] ?? '').toString().trim();
          final newTags = tags.join(',');
          final isOriginalEmpty = originalTags.isEmpty || originalTags == '-' || originalTags.toUpperCase() == 'NONE';
          final type = isOriginalEmpty ? 'add' : 'update';
          if (newTags.isNotEmpty || !isOriginalEmpty) {
            await OrderService.upsertOrderTags(
              acno: acno,
              orderId: id,
              tagsCommaSeparated: newTags,
              type: type,
              checkLimit: 'N',
            );
          }
        } catch (_) {}

        final status = widget.order['status']?.toString().toLowerCase();
        customSnackBar('Success', status == 'booked' ? 'Order updated successfully' : 'Order details updated successfully');
        // Navigate directly to OrderListScreen after update
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => OrderListScreen()),
          (route) => false,
        );
        return;
      } else {
        
        if (response.statusCode == 403) {
          customSnackBar('Success', 'Order updated successfully');
        } else {
          customSnackBar('Error', 'Failed to update order details');
        }
      }
    } catch (e) {
      customSnackBar('Error', 'Failed to update order details: $e');
    } finally {
      setState(() { _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: Colors.white,
        
        foregroundColor: Colors.black,
        surfaceTintColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.black, size: 22),
          onPressed: () {
            
            final hasChanges = nameController.text.trim() != (widget.order['consignee_name'] ?? '') ||
                              emailController.text.trim() != (widget.order['consignee_email'] ?? '') ||
                              contactController.text.trim() != (widget.order['consignee_contact'] ?? '') ||
                              addressController.text.trim() != (widget.order['consignee_address'] ?? '') ||
                              address2Controller.text.trim() != (widget.order['consignee_address2'] ?? '') ||
                              weightController.text.trim() != (widget.order['weight']?.toString() ?? '') ||
                              tags.join(',') != (widget.order['tags_name'] ?? '') ||
                              selectedCity != (widget.order['destination_city'] ?? '');
            
            if (hasChanges) {
              
              Navigator.of(context).pop(_getUpdatedOrderData());
            } else {
              
              Navigator.of(context).pop();
            }
          },
        ),
        title: const Text(
          'Quick Edit',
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
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 20),
              _labeledInputField('Full Name', nameController),
              const SizedBox(height: 12),
              _labeledInputField('Email', emailController),
              const SizedBox(height: 12),
              _labeledInputField('Phone', contactController),
              const SizedBox(height: 12),
              _labeledInputField('Address', addressController),
              const SizedBox(height: 12),
              // City field with floating label inside border
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: GestureDetector(
                  onTap: () async {
                    final result = await showModalBottomSheet<String>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (ctx) {
                        return _SingleSelectDialog(
                          items: cityList,
                          initialValue: selectedCity,
                          title: 'Select City',
                        );
                      },
                    );
                    if (result != null && result.isNotEmpty) {
                      setState(() => selectedCity = result);
                    }
                  },
                  child: AbsorbPointer(
                    child: InputDecorator(
                      isEmpty: selectedCity.isEmpty,
                      decoration: InputDecoration(
                        labelText: 'City',
                        labelStyle: GoogleFonts.poppins(
                          fontSize: 15,
                          color: const Color(0xFF8E8E93),
                          fontWeight: FontWeight.w500,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        floatingLabelBehavior: FloatingLabelBehavior.auto,
                        suffixIcon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: Color(0xFF222222),
                        ),
                      ),
                      child: Text(
                        selectedCity.isEmpty ? '' : selectedCity,
                        style: GoogleFonts.poppins(fontSize: 15, color: Colors.black),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 2),
            
            _labeledInputField('Weight', weightController, keyboardType: TextInputType.number),
            const SizedBox(height: 12),
            _buildTagInput(),
            const SizedBox(height: 16), 
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _submitQuickEdit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF007AFF),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text('Update', style: TextStyle(fontSize: 18, color: Colors.white)),
              ),
            ),
            const SizedBox(height: 24), 
          ],
        ),
      ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: MediaQuery.of(context).viewInsets.bottom == 0
          ? const LayoutFAB(
              from: 'quick_edit',
              useNavigatorRemoveUntil: true,
              horizontalOffset: 8.0,
            )
          : null,
      bottomNavigationBar: const AppBottomBar(selectedIndex: 1),
    );
  }

  Widget _buildTagInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Material(
          elevation: 0,
          shadowColor: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: TextFormField(
            controller: _tagInputController,
            style: GoogleFonts.poppins(fontSize: 15, color: Colors.black),
            decoration: InputDecoration(
              labelText: 'Order Tags',
              labelStyle: GoogleFonts.poppins(
                fontWeight: FontWeight.w500,
                fontSize: 15,
                color: Colors.grey[700],
              ),
              hintText: 'Enter tag',
              hintStyle: GoogleFonts.poppins(
                fontWeight: FontWeight.w400,
                fontSize: 13,
                color: Colors.grey[400],
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
              ),
              focusedBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(14)),
                borderSide: BorderSide(color: Color(0xFF007AFF), width: 1.5),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
              ),
            ),
            onFieldSubmitted: _addTag,
            textInputAction: TextInputAction.done,
          ),
        ),
        if (tags.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: tags.map((tag) => _buildTagChip(tag)).toList(),
            ),
          ),
      ],
    );
  }

  Widget _buildTagChip(String tag) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF007AFF),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            tag,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: () => _removeTag(tag),
            child: const Icon(
              Icons.close,
              color: Colors.white,
              size: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _labeledInputField(String label, TextEditingController controller, {TextInputType keyboardType = TextInputType.text, String? hint}) {
    return Material(
      elevation: 0,
      shadowColor: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        style: GoogleFonts.poppins(fontSize: 15, color: Colors.black),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.poppins(
            fontWeight: FontWeight.w500,
            fontSize: 15,
            color: Colors.grey[700],
          ),
          hintText: hint,
          hintStyle: GoogleFonts.poppins(
            fontWeight: FontWeight.w400,
            fontSize: 13,
            color: Colors.grey[400],
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
          ),
          focusedBorder: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            borderSide: BorderSide(color: Color(0xFF007AFF), width: 1.5),
          ),
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
          ),
        ),
        autovalidateMode: AutovalidateMode.onUserInteraction,
      ),
    );
  }
}

class _QuickEditSuccessBottomSheet extends StatelessWidget {
  const _QuickEditSuccessBottomSheet({Key? key}) : super(key: key);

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
              child: const Icon(Icons.check_rounded, color: Color(0xFF007AFF), size: 64),
            ),
            const SizedBox(height: 24),
            const Text(
              'Success!',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 22, color: Colors.black),
            ),
            const SizedBox(height: 8),
            const Text(
              'Consignment detail updated',
              style: TextStyle(fontWeight: FontWeight.w400, fontSize: 15, color: Color(0xFF8E8E93)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => OrderListScreen()),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF007AFF),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text('Ok', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15, color: Colors.white)),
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
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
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
                            selectedTileColor: Colors.grey[200],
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
    );
  }
} 