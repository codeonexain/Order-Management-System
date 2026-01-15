import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dashboard_screen.dart' as dash;
import 'report.dart' as report;
import 'menu.dart' as menu;
import 'package:flutter/services.dart'; 
import 'create_order.dart';
import '../services/statement_service.dart';
import '../services/auth_service.dart';
import 'package:google_fonts/google_fonts.dart'; 
import '../config/api_config.dart';
import '../utils/Layout/app_bottom_bar.dart';
import 'order_list_screen.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../utils/custom_snackbar.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';

class AddProductScreen extends StatefulWidget {
  final int? platformId;
  final int? customerPlatformId;
  final List<OrderItem>? existingOrderItems; 
  
  const AddProductScreen({
    Key? key, 
    this.platformId,
    this.customerPlatformId,
    this.existingOrderItems, 
  }) : super(key: key);

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  int quantity = 1;
  String selectedProduct = '';
  final TextEditingController skuController = TextEditingController();
  final TextEditingController priceController = TextEditingController();
  final TextEditingController customProductController = TextEditingController();
  List<String> productList = [];
  final TextEditingController searchController = TextEditingController();
  bool _isLoadingProducts = false;
  String? _productError;
  final AuthService _authService = Get.find<AuthService>();
  List<Map<String, dynamic>> productData = [];
  bool isCustom = false;
  
  // Cache variables for product suggestions
  static Map<String, List<Map<String, dynamic>>>? _cachedProductSuggestions;
  static Map<String, String>? _cachedProductSuggestionsAcno;
  static Map<String, int>? _cachedProductSuggestionsPlatformId;
  static Map<String, int?>? _cachedProductSuggestionsCustomerPlatformId;
  
  final TextEditingController locationNameController = TextEditingController();
  
  String _searchQuery = '';
  List<String> _filteredProducts = [];
  
  int? _selectedLocationId;
  
  String defaultSkuCode = '';
  List<Map<String, dynamic>> locationOptions = [];
  String? selectedLocation;

  @override
  void initState() {
    super.initState();
    // Delay the fetch to allow the screen to render first
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchProducts();
    });
  }

  // Generate cache key for product suggestions
  String _getProductSuggestionsCacheKey(String acno, int platformId, int? customerPlatformId) {
    return '${acno}_${platformId}_${customerPlatformId ?? 'null'}';
  }

  // Check if we have cached data for the current parameters
  bool _hasCachedProductSuggestions(String acno, int platformId, int? customerPlatformId) {
    final cacheKey = _getProductSuggestionsCacheKey(acno, platformId, customerPlatformId);
    return _cachedProductSuggestions != null && 
           _cachedProductSuggestions!.containsKey(cacheKey) &&
           _cachedProductSuggestionsAcno != null &&
           _cachedProductSuggestionsAcno![cacheKey] == acno &&
           _cachedProductSuggestionsPlatformId != null &&
           _cachedProductSuggestionsPlatformId![cacheKey] == platformId &&
           _cachedProductSuggestionsCustomerPlatformId != null &&
           _cachedProductSuggestionsCustomerPlatformId![cacheKey] == customerPlatformId;
  }

  // Get cached product suggestions
  List<Map<String, dynamic>>? _getCachedProductSuggestions(String acno, int platformId, int? customerPlatformId) {
    final cacheKey = _getProductSuggestionsCacheKey(acno, platformId, customerPlatformId);
    return _cachedProductSuggestions?[cacheKey];
  }

  // Cache product suggestions
  void _cacheProductSuggestions(String acno, int platformId, int? customerPlatformId, List<Map<String, dynamic>> data) {
    final cacheKey = _getProductSuggestionsCacheKey(acno, platformId, customerPlatformId);
    _cachedProductSuggestions ??= {};
    _cachedProductSuggestionsAcno ??= {};
    _cachedProductSuggestionsPlatformId ??= {};
    _cachedProductSuggestionsCustomerPlatformId ??= {};
    
    _cachedProductSuggestions![cacheKey] = List<Map<String, dynamic>>.from(data);
    _cachedProductSuggestionsAcno![cacheKey] = acno;
    _cachedProductSuggestionsPlatformId![cacheKey] = platformId;
    _cachedProductSuggestionsCustomerPlatformId![cacheKey] = customerPlatformId;
  }

  // Clear cache for specific parameters
  void _clearProductSuggestionsCache(String acno, int platformId, int? customerPlatformId) {
    final cacheKey = _getProductSuggestionsCacheKey(acno, platformId, customerPlatformId);
    _cachedProductSuggestions?.remove(cacheKey);
    _cachedProductSuggestionsAcno?.remove(cacheKey);
    _cachedProductSuggestionsPlatformId?.remove(cacheKey);
    _cachedProductSuggestionsCustomerPlatformId?.remove(cacheKey);
  }

  // Clear all product suggestions cache
  static void clearAllProductSuggestionsCache() {
    _cachedProductSuggestions = null;
    _cachedProductSuggestionsAcno = null;
    _cachedProductSuggestionsPlatformId = null;
    _cachedProductSuggestionsCustomerPlatformId = null;
  }

  // Clear cache for current user
  void _clearCurrentUserProductSuggestionsCache() {
    final acno = _authService.getCurrentAcno();
    if (acno != null) {
      final platformId = widget.platformId ?? 0;
      final customerPlatformId = widget.customerPlatformId;
      _clearProductSuggestionsCache(acno, platformId, customerPlatformId);
    }
  }

  // Refresh products (clear cache and fetch again)
  Future<void> _refreshProducts() async {
    _clearCurrentUserProductSuggestionsCache();
    await _fetchProducts();
  }

  // Preload product suggestions for better performance
  static Future<void> preloadProductSuggestions(String acno, int platformId, int? customerPlatformId) async {
    final cacheKey = '${acno}_${platformId}_${customerPlatformId ?? 'null'}';
    
    // Check if already cached
    if (_cachedProductSuggestions != null && _cachedProductSuggestions!.containsKey(cacheKey)) {
      return;
    }

    try {
      final service = StatementService();
      final data = await service.fetchProductSuggestions(
        acno: acno,
        platformId: platformId,
        customerPlatformId: customerPlatformId,
      ).timeout(const Duration(seconds: 30));
      
      // Cache the preloaded data
      _cachedProductSuggestions ??= {};
      _cachedProductSuggestionsAcno ??= {};
      _cachedProductSuggestionsPlatformId ??= {};
      _cachedProductSuggestionsCustomerPlatformId ??= {};
      
      _cachedProductSuggestions![cacheKey] = List<Map<String, dynamic>>.from(data);
      _cachedProductSuggestionsAcno![cacheKey] = acno;
      _cachedProductSuggestionsPlatformId![cacheKey] = platformId;
      _cachedProductSuggestionsCustomerPlatformId![cacheKey] = customerPlatformId;
    } catch (e) {
      print('Failed to preload product suggestions: $e');
    }
  }

  Future<void> _fetchProducts() async {
    setState(() {
      _isLoadingProducts = true;
      _productError = null;
    });
    
    try {
      final acno = _authService.getCurrentAcno();
      if (acno == null) {
        setState(() {
          _productError = 'User not logged in';
          _isLoadingProducts = false;
        });
        return;
      }
      
      final platformId = widget.platformId ?? 0;
      final customerPlatformId = widget.customerPlatformId;
      
      // Check if we have cached data
      if (_hasCachedProductSuggestions(acno, platformId, customerPlatformId)) {
        final cachedData = _getCachedProductSuggestions(acno, platformId, customerPlatformId);
        if (cachedData != null) {
          if (mounted) {
            setState(() {
              productData = cachedData;
              productList = cachedData.map((e) => _createProductDisplayLabel(e)).where((e) => e.isNotEmpty).toList();
              _filteredProducts = List<String>.from(productList);
              _isLoadingProducts = false;
            });
          }
          return;
        }
      }
      
      final service = StatementService();
      
      // Add timeout to prevent hanging
      final data = await service.fetchProductSuggestions(
        acno: acno,
        platformId: platformId,
        customerPlatformId: customerPlatformId,
      ).timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw Exception('Request timed out. Please try again.');
        },
      );
      
      // Cache the fetched data
      _cacheProductSuggestions(acno, platformId, customerPlatformId, data);
      
      if (mounted) {
        setState(() {
          productData = data;
          productList = data.map((e) => _createProductDisplayLabel(e)).where((e) => e.isNotEmpty).toList();
          _filteredProducts = List<String>.from(productList); 
          _isLoadingProducts = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _productError = 'Failed to load products: ${e.toString()}';
          _isLoadingProducts = false;
        });
      }
      
    }
  }

  
  String _createProductDisplayLabel(Map<String, dynamic> product) {
    final productName = product['product_name']?.toString() ?? '';
    final attributeValues = product['attribute_values']?.toString();
    
    if (attributeValues != null && attributeValues.isNotEmpty && attributeValues != 'null') {
      return '$productName - $attributeValues';
    } else {
      return productName;
    }
  }

  
  bool _wouldExceedStock(String productId, String locationId, int requestedQuantity) {
    if (widget.existingOrderItems == null) return false;
    
    
    int alreadyAddedQuantity = 0;
    for (var item in widget.existingOrderItems!) {
      if (item.productId == productId && item.locationId == locationId) {
        alreadyAddedQuantity += item.qty;
      }
    }
    
    
    final selectedProductObj = productData.firstWhere(
      (p) => _createProductDisplayLabel(p) == selectedProduct,
      orElse: () => <String, dynamic>{},
    );
    
    if (selectedProductObj.isEmpty) return false;
    
    final inventory = selectedProductObj['inventory'];
    if (inventory is List) {
      final locationData = inventory.firstWhere(
        (loc) => loc['location_id'].toString() == locationId,
        orElse: () => {},
      );
      
      if (locationData.isNotEmpty) {
        final availableStock = locationData['quantity'] as int? ?? 0;
        final totalRequested = alreadyAddedQuantity + requestedQuantity;
        return totalRequested > availableStock;
      }
    }
    
    return false;
  }

  
  int _getAvailableStock(String productId, String locationId) {
    final selectedProductObj = productData.firstWhere(
      (p) => _createProductDisplayLabel(p) == selectedProduct,
      orElse: () => <String, dynamic>{},
    );
    
    if (selectedProductObj.isEmpty) return 0;
    
    final inventory = selectedProductObj['inventory'];
    if (inventory is List) {
      final locationData = inventory.firstWhere(
        (loc) => loc['location_id'].toString() == locationId,
        orElse: () => {},
      );
      
      if (locationData.isNotEmpty) {
        return locationData['quantity'] as int? ?? 0;
      }
    }
    
    return 0;
  }

  
  int _getAlreadyAddedQuantity(String productId, String locationId) {
    if (widget.existingOrderItems == null) return 0;
    
    int alreadyAddedQuantity = 0;
    for (var item in widget.existingOrderItems!) {
      if (item.productId == productId && item.locationId == locationId) {
        alreadyAddedQuantity += item.qty;
      }
    }
    
    return alreadyAddedQuantity;
  }

  
  void _filterProducts(String query) {
    setState(() {
      _searchQuery = query;
      if (query.isEmpty) {
        _filteredProducts = List<String>.from(productList);
      } else {
        _filteredProducts = productList.where((p) => p.toLowerCase().contains(query.toLowerCase())).toList();
      }
    });
  }

  
  void _onProductSelected(String productDisplayLabel) {
    setState(() {
      selectedProduct = productDisplayLabel;
      
      final selectedProductObj = productData.firstWhere(
        (p) => _createProductDisplayLabel(p) == productDisplayLabel,
        orElse: () => <String, dynamic>{},
      );
    
      
      
      defaultSkuCode = selectedProductObj['default_sku_code']?.toString() ?? '';
     
      
      
      skuController.text = selectedProductObj['default_sku_code']?.toString() ?? '';
      priceController.text = selectedProductObj['default_price']?.toString() ?? '';
      
      
      locationOptions = [];
      selectedLocation = null;
      _selectedLocationId = null;
      
      final inventory = selectedProductObj['inventory'];
      
      
      if (inventory is List && inventory.isNotEmpty) {
        locationOptions = inventory.map((location) => {
          'name': location['location_name']?.toString() ?? '',
          'id': location['location_id'],
          'quantity': location['quantity'] ?? 0,
          'isDefault': location['default'] == 1,
        }).toList();
        
        
        final defaultLocation = locationOptions.firstWhere(
          (loc) => loc['isDefault'] == true,
          orElse: () => locationOptions.isNotEmpty ? locationOptions.first : {},
        );
        
        if (defaultLocation.isNotEmpty) {
          selectedLocation = defaultLocation['name'];
          _selectedLocationId = defaultLocation['id'] is int 
              ? defaultLocation['id'] 
              : int.tryParse(defaultLocation['id'].toString()) ?? null;
          locationNameController.text = selectedLocation!;
        }
        
        
      }
    });
  }

  
  Future<void> _showProductAddedDialog(BuildContext context, OrderItem orderItem) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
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
              child: SvgPicture.asset(
                'assets/Check Mark.svg',
                width: 64,
                height: 64,
                color: const Color(0xFF007AFF),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Success!',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 22, color: Colors.black),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Product added successfully',
              style: TextStyle(fontWeight: FontWeight.w400, fontSize: 15, color: Color(0xFF8E8E93)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop(); 
                  Navigator.of(context).pop(orderItem); 
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF007AFF),
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text('OK', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    
    final hideCustomItem = widget.platformId?.toString() == '3';
    
    // Don't show full-screen loading, show loading inside dropdown instead
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        shadowColor: Colors.white,
        foregroundColor: Colors.black,
        surfaceTintColor: Colors.white,
        title: const Text(
          'Add Product',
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: AnimationLimiter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: AnimationConfiguration.toStaggeredList(
              duration: const Duration(milliseconds: 500),
              childAnimationBuilder: (widget) => SlideAnimation(
                verticalOffset: 50.0,
                child: FadeInAnimation(
                  child: widget,
                ),
              ),
              children: [
                const SizedBox(height: 4),
                
                isCustom
                    ? Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withOpacity(0.08),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: TextFormField(
                          controller: customProductController,
                          decoration: InputDecoration(
                            labelText: 'Product Name',
                            floatingLabelBehavior: FloatingLabelBehavior.auto,
                            floatingLabelStyle: TextStyle(color: Colors.black),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
                            ),
                            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          ),
                          style: const TextStyle(
                            fontFamily: 'SF Pro Display',
                            fontWeight: FontWeight.w400,
                            fontSize: 15,
                            color: Color(0xFF222222),
                          ),
                        ),
                      )
                    : GestureDetector(
                        onTap: () async {
                          
                          await showModalBottomSheet<String>(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (context) {
                              return StatefulBuilder(
                                builder: (context, setState) => Container(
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
                                                    const Text('Select Product', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black)),
                                                    const SizedBox(height: 12),
                                                    TextField(
                                                      controller: TextEditingController(text: _searchQuery),
                                                      decoration: InputDecoration(
                                                        hintText: 'Search',
                                                        prefixIcon: const Icon(Icons.search_rounded, color: Colors.black),
                                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                                      ),
                                                      onChanged: (val) {
                                                        _filterProducts(val);
                                                      },
                                                    ),
                                                    const SizedBox(height: 12),
                                                    SizedBox(
                                                      height: 300,
                                                      child: _filteredProducts.isEmpty
                                                          ? const Center(child: Text('No products found.', style: TextStyle(color: Colors.grey)))
                                                          : ListView.separated(
                                                              itemCount: _filteredProducts.length,
                                                              separatorBuilder: (_, __) => Container(
                                                                height: 1,
                                                                color: Colors.black.withOpacity(0.08),
                                                                margin: const EdgeInsets.symmetric(horizontal: 8),
                                                              ),
                                                              itemBuilder: (context, i) {
                                                                final product = _filteredProducts[i];
                                                                final isSelected = product == selectedProduct;
                                                                return ListTile(
                                                                  title: Text(
                                                                    product,
                                                                    style: TextStyle(
                                                                      color: isSelected ? Colors.black : Colors.black,
                                                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                                                    ),
                                                                  ),
                                                                  selected: isSelected,
                                                                  selectedTileColor: const Color(0xFFE6F0FF),
                                                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                                                  onTap: () {
                                                                    Navigator.of(context).pop(product);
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
                                ),
                              );
                            },
                          ).then((picked) {
                            if (picked != null) {
                              _onProductSelected(picked);
                            }
                          });
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              readOnly: true,
                              controller: TextEditingController(text: selectedProduct.isEmpty ? '' : selectedProduct),
                              decoration: InputDecoration(
                                labelText: 'Product',
                                floatingLabelBehavior: FloatingLabelBehavior.auto,
                                floatingLabelStyle: TextStyle(color: Colors.black),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
                                ),
                                focusedBorder: selectedProduct.isNotEmpty
                                    ? OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
                                      )
                                    : OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1.5),
                                      ),
                                suffixIcon: _isLoadingProducts
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: Padding(
                                          padding: EdgeInsets.all(10),
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Color(0xFF007AFF),
                                          ),
                                        ),
                                      )
                                    : const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                              ),
                              style: const TextStyle(
                                fontFamily: 'SF Pro Display',
                                fontWeight: FontWeight.w400,
                                fontSize: 15,
                                color: Color(0xFF222222),
                              ),
                              cursorColor: Color(0xFF007AFF),
                              onTap: _isLoadingProducts
                                  ? null
                                  : () async {
                                      final picked = await showModalBottomSheet<String>(
                                        context: context,
                                        isScrollControlled: true,
                                        backgroundColor: Colors.white,
                                        shape: const RoundedRectangleBorder(
                                          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                                        ),
                                        builder: (context) {
                                          return Padding(
                                            padding: EdgeInsets.only(
                                              left: 16,
                                              right: 16,
                                              bottom: MediaQuery.of(context).viewInsets.bottom + 16,
                                              top: 16,
                                            ),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                const Text('Select Product', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black)),
                                                const SizedBox(height: 12),
                                                TextField(
                                                  controller: TextEditingController(text: _searchQuery),
                                                  decoration: InputDecoration(
                                                    hintText: 'Search',
                                                    prefixIcon: const Icon(Icons.search_rounded, color: Colors.black),
                                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                                  ),
                                                  onChanged: (val) {
                                                    _filterProducts(val);
                                                  },
                                                ),
                                                const SizedBox(height: 12),
                                                SizedBox(
                                                  height: 300,
                                                  child: _filteredProducts.isEmpty
                                                      ? const Center(child: Text('No products found.', style: TextStyle(color: Colors.grey)))
                                                      : ListView.separated(
                                                          itemCount: _filteredProducts.length,
                                                          separatorBuilder: (_, __) => Container(
                                                            height: 1,
                                                            color: Colors.black.withOpacity(0.08),
                                                            margin: const EdgeInsets.symmetric(horizontal: 8),
                                                          ),
                                                          itemBuilder: (context, i) {
                                                            final product = _filteredProducts[i];
                                                            final isSelected = product == selectedProduct;
                                                            return ListTile(
                                                              title: Text(
                                                                product,
                                                                style: TextStyle(
                                                                  color: isSelected ? Colors.black : Colors.black,
                                                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                                                ),
                                                              ),
                                                              selected: isSelected,
                                                              selectedTileColor: const Color(0xFFE6F0FF),
                                                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                                              onTap: () {
                                                                Navigator.of(context).pop(product);
                                                              },
                                                              trailing: isSelected ? const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFF007AFF), size: 18) : null,
                                                            );
                                                          },
                                                        ),
                                                ),
                                              ],
                                            ),
                                          );
                                        },
                                      );
                                      if (picked != null) {
                                        _onProductSelected(picked);
                                      }
                                    },
                            ),
                            const SizedBox(height: 8), // Reduced spacing between product and location field
                          ],
                        ),
                      ),
                
                if (isCustom) ...[
                  // SKU Code
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: TextFormField(
                      controller: skuController,
                      enabled: true,
                      decoration: InputDecoration(
                        labelText: 'SKU Code',
                        floatingLabelBehavior: FloatingLabelBehavior.auto,
                        floatingLabelStyle: TextStyle(color: Colors.black),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
                        ),
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      ),
                      style: const TextStyle(
                        fontFamily: 'SF Pro Display',
                        fontSize: 15,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  // Price
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: TextFormField(
                      controller: priceController,
                      enabled: true,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Price',
                        floatingLabelBehavior: FloatingLabelBehavior.auto,
                        floatingLabelStyle: TextStyle(color: Colors.black),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
                        ),
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      ),
                      style: const TextStyle(
                        fontFamily: 'SF Pro Display',
                        fontSize: 15,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ],
                // Product card will only be shown in the correct place below
                
                // Only show location field for non-custom items after product is selected
                if (!isCustom && selectedProduct.isNotEmpty) OutlinedButton(
                  onPressed: locationOptions.isNotEmpty ? () async {
                    final result = await showModalBottomSheet<String>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (context) {
                        String search = '';
                        List<Map<String, dynamic>> filteredLocations = locationOptions;
                        return StatefulBuilder(
                          builder: (context, setState) {
                            filteredLocations = locationOptions.where((location) => 
                              (location['name']?.toString().toLowerCase() ?? '').contains(search.toLowerCase())
                            ).toList();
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
                                                const Text('Select Location', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black)),
                                                const SizedBox(height: 12),
                                                TextField(
                                                  decoration: InputDecoration(
                                                    hintText: 'Search',
                                                    prefixIcon: const Icon(Icons.search_rounded, color: Colors.black),
                                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                                  ),
                                                  onChanged: (val) {
                                                    setState(() {
                                                      search = val;
                                                    });
                                                  },
                                                ),
                                                const SizedBox(height: 12),
                                                SizedBox(
                                                  height: 300,
                                                  child: filteredLocations.isEmpty
                                                      ? const Center(child: Text('No locations found.', style: TextStyle(color: Colors.grey)))
                                                      : ListView.separated(
                                                          itemCount: filteredLocations.length,
                                                          separatorBuilder: (_, __) => Container(
                                                            height: 1,
                                                            color: Colors.black.withOpacity(0.08),
                                                            margin: const EdgeInsets.symmetric(horizontal: 8),
                                                          ),
                                                          itemBuilder: (context, index) {
                                                            final location = filteredLocations[index];
                                                            final locationName = location['name'] as String;
                                                            final isSelected = selectedLocation == locationName;
                                                            final quantity = location['quantity'] as int;
                                                            final isDefault = location['isDefault'] as bool;
                                                            
                                                            return ListTile(
                                                              title: Row(
                                                                children: [
                                                                  Expanded(
                                                                    child: Text(
                                                                      locationName,
                                                                      style: TextStyle(
                                                                        color: isSelected ? Colors.black : Colors.black,
                                                                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                                                      ),
                                                                    ),
                                                                  ),
                                                                  if (isDefault)
                                                                    Container(
                                                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                                      decoration: BoxDecoration(
                                                                        color: const Color(0xFF007AFF),
                                                                        borderRadius: BorderRadius.circular(4),
                                                                      ),
                                                                      child: const Text(
                                                                        'Default',
                                                                        style: TextStyle(
                                                                          color: Colors.white,
                                                                          fontSize: 10,
                                                                          fontWeight: FontWeight.w500,
                                                                        ),
                                                                      ),
                                                                    ),
                                                                ],
                                                              ),
                                                              subtitle: Text(
                                                                'Quantity: $quantity',
                                                                style: const TextStyle(
                                                                  color: Colors.grey,
                                                                  fontSize: 12,
                                                                ),
                                                              ),
                                                              selected: isSelected,
                                                              selectedTileColor: const Color(0xFFE6F0FF),
                                                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                                              onTap: () {
                                                                this.setState(() {
                                                                  selectedLocation = locationName;
                                                                  _selectedLocationId = location['id'] is int 
                                                                      ? location['id'] 
                                                                      : int.tryParse(location['id'].toString()) ?? null;
                                                                  locationNameController.text = locationName;
                                                                });
                                                                Navigator.of(context).pop(locationName);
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
                          },
                        );
                      },
                    );
                    if (result != null) {
                      setState(() {
                        selectedLocation = result;
                      });
                    }
                  } : null,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                    shadowColor: Colors.grey.withOpacity(0.08),
                    elevation: 2,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          selectedLocation ?? 'Select Location',
                          style: TextStyle(
                            fontFamily: 'SF Pro Display',
                            fontWeight: FontWeight.w500,
                            fontSize: 16,
                            color: selectedLocation != null ? const Color(0xFF222222) : Colors.grey,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                
                if (isCustom || (selectedProduct.isNotEmpty && !isCustom))
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFE5E5EA),
                        width: 1,
                      ),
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
                        IconButton(
                          icon: const Icon(Icons.remove, color: Color(0xFF222222)),
                          splashRadius: 20,
                          onPressed: () {
                            setState(() {
                              if (quantity > 1) quantity--;
                            });
                          },
                        ),
                        Expanded(
                          child: Center(
                            child: Text(
                              '$quantity',
                              style: const TextStyle(
                                fontFamily: 'SF Pro Display',
                                fontWeight: FontWeight.w400,
                                fontSize: 15,
                                color: Color(0xFF222222),
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add, color: Color(0xFF222222)),
                          splashRadius: 20,
                          onPressed: () {
                            setState(() {
                              quantity++;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                
                if (!isCustom && selectedProduct.isNotEmpty && selectedLocation != null && _selectedLocationId != null) ...[
                  // Stock count
                  Builder(
                    builder: (context) {
                      final selectedProductObj = productData.firstWhere(
                        (p) => _createProductDisplayLabel(p) == selectedProduct,
                        orElse: () => <String, dynamic>{},
                      );
                      if (selectedProductObj.isNotEmpty) {
                        final productId = selectedProductObj['id']?.toString() ?? '';
                        final locationId = _selectedLocationId.toString();
                        final availableStock = _getAvailableStock(productId, locationId);
                        final alreadyAdded = _getAlreadyAddedQuantity(productId, locationId);
                        final remainingStock = availableStock - alreadyAdded;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: remainingStock > 0 ? const Color(0xFFE8F5E8) : const Color(0xFFFFEBEE),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: remainingStock > 0 ? const Color(0xFF4CAF50) : const Color(0xFFF44336),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                remainingStock > 0 ? Icons.inventory_2 : Icons.inventory_2_outlined,
                                color: remainingStock > 0 ? const Color(0xFF4CAF50) : const Color(0xFFF44336),
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  remainingStock > 0 
                                    ? 'Available: $remainingStock items (${alreadyAdded > 0 ? '$alreadyAdded already added' : 'none added yet'})'
                                    : 'Out of stock (${alreadyAdded > 0 ? '$alreadyAdded already added' : 'none available'})',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: remainingStock > 0 ? const Color(0xFF4CAF50) : const Color(0xFFF44336),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                  // Product card (only once, after stock count)
                  Builder(
                    builder: (context) {
                      final selectedProductObj = productData.firstWhere(
                        (p) => _createProductDisplayLabel(p) == selectedProduct,
                        orElse: () => <String, dynamic>{},
                      );
                      if (selectedProductObj.isEmpty) return const SizedBox.shrink();
                      return Container(
                        margin: const EdgeInsets.only(bottom: 24),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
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
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                color: Colors.grey[200],
                              ),
                              child: (() {
                                final String? imageUrl = selectedProductObj['image_url'] as String?;
                                final String? defaultImage = selectedProductObj['default_image'] as String?;
                                final String? acno = _authService.getCurrentAcno();
                                String? displayUrl;
                                if (imageUrl != null && imageUrl.isNotEmpty) {
                                  displayUrl = imageUrl;
                                } else if (defaultImage != null && defaultImage.isNotEmpty && acno != null && acno.isNotEmpty) {
                                  // Construct the URL in the uploads/ACNO/filename pattern
                                  displayUrl = 'https://oms.getorio.com/uploads/${Uri.encodeComponent(acno)}/${Uri.encodeComponent(defaultImage)}';
                                } else {
                                  // Fallback to dummy image
                                  displayUrl = 'https://oms.getorio.com/uploads/dummy-product-image.jpg';
                                }
                                return Image.network(displayUrl, fit: BoxFit.cover);
                              })(),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    selectedProduct,
                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: Color(0xFF222222)),
                                  ),
                                  if ((selectedProductObj['default_sku_code']?.toString() ?? '').isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 2.0),
                                      child: Text(
                                        'SKU: ${selectedProductObj['default_sku_code']}',
                                        style: const TextStyle(fontSize: 13, color: Color(0xFF6B6B6B)),
                                      ),
                                    ),
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2.0),
                                    child: Text(
                                      'Rs. ${selectedProductObj['default_price'] ?? ''}',
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: Color(0xFF222222)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (
                        (isCustom && customProductController.text.isEmpty) ||
                        (!isCustom && selectedProduct.isEmpty) ||
                        skuController.text.isEmpty ||
                        priceController.text.isEmpty ||
                        quantity <= 0
                      ) {
                        customSnackBar('Error', 'Please fill all required fields');
                        return;
                      }
                      
                      
                      // Only require location for non-custom items
                      if (!isCustom && (selectedLocation == null || selectedLocation!.isEmpty)) {
                        customSnackBar('Error', 'Please add location');
                        return;
                      }
                      
                      
                      if (!isCustom && selectedLocation != null) {
                        final selectedLocationData = locationOptions.firstWhere(
                          (location) => location['name'] == selectedLocation,
                          orElse: () => {},
                        );
                        if (selectedLocationData.isNotEmpty) {
                          final availableQuantity = selectedLocationData['quantity'] as int;
                          if (availableQuantity == 0) {
                            customSnackBar('Out of Stock', 'This product is out of stock at the selected location');
                            return;
                          }
                          
                          if (quantity > availableQuantity) {
                            customSnackBar('Out of Stock', 'Requested quantity ($quantity) exceeds available stock ($availableQuantity)');
                            return;
                          }
                        }
                      }
                      
                      
                      if (!isCustom && selectedProduct.isNotEmpty && _selectedLocationId != null) {
                        final selectedProductObj = productData.firstWhere(
                          (p) => _createProductDisplayLabel(p) == selectedProduct,
                          orElse: () => <String, dynamic>{},
                        );
                        
                        if (selectedProductObj.isNotEmpty) {
                          final productId = selectedProductObj['id']?.toString() ?? '';
                          final locationId = _selectedLocationId.toString();
                          
                          if (_wouldExceedStock(productId, locationId, quantity)) {
                            final availableStock = _getAvailableStock(productId, locationId);
                            final alreadyAdded = _getAlreadyAddedQuantity(productId, locationId);
                            final remainingStock = availableStock - alreadyAdded;
                            
                            if (remainingStock <= 0) {
                              customSnackBar('Out of Stock', 'This product is out of stock. All available quantity ($availableStock) has already been added to the order.');
                            } else {
                              customSnackBar('Out of Stock', 'Requested quantity ($quantity) exceeds remaining stock ($remainingStock). Only $remainingStock items available.');
                            }
                            return;
                          }
                        }
                      }
                      final selectedProductObj = productData.firstWhere(
                        (p) => _createProductDisplayLabel(p) == selectedProduct,
                        orElse: () => <String, dynamic>{},
                      );
                      OrderItem? orderItem;
                      if (isCustom) {
                        orderItem = OrderItem(
                          name: customProductController.text,
                          sku: skuController.text,
                          refCode: '',
                          qty: quantity,
                          price: double.tryParse(priceController.text) ?? 0,
                          productCode: '',
                          variationId: '',
                          productId: '',
                          locationId: '0',
                          weight: 0, 
                        );
                     
                      } else if (selectedProductObj.isNotEmpty) {
                        final productId = selectedProductObj['id']?.toString() ?? '';
                        final refCode = selectedProductObj['ref_code']?.toString() ?? '';
                        orderItem = OrderItem(
                          name: selectedProduct,
                          sku: skuController.text.isNotEmpty ? skuController.text : (selectedProductObj['sku'] ?? ''),
                          refCode: refCode,
                          qty: quantity,
                          price: double.tryParse(priceController.text) ?? 0,
                          productCode: selectedProductObj['id']?.toString() ?? '',
                          variationId: selectedProductObj['variation_id']?.toString() ?? '',
                          productId: productId,
                          locationId: _selectedLocationId?.toString() ?? '0',
                          weight: double.tryParse(selectedProductObj['default_weight']?.toString() ?? '0') ?? 0,
                        );
                        
                      }
                      
                      if (orderItem != null) {
                        await _showProductAddedDialog(context, orderItem);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF007AFF),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Add',
                      style: TextStyle(
                        fontFamily: 'SF Pro Display',
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                
                
                if (!hideCustomItem) ...[
                  const SizedBox(height: 16),
                  Center(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          isCustom = !isCustom;
                          if (!isCustom) customProductController.clear();
                        });
                      },
                      child: Text(
                        isCustom ? 'Add from Existing Catalogue' : 'Add Custom Item',
                        style: const TextStyle(
                          fontFamily: 'SF Pro Display',
                          fontWeight: FontWeight.w400,
                          fontSize: 14,
                          color: Color(0xFF222222),
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      resizeToAvoidBottomInset: false,
      bottomNavigationBar: AppBottomBar(
        selectedIndex: 1,
        onHomeTap: () {
          Get.offAll(() => dash.DashboardScreen());
        },
        onMenuTap: () {
          Get.offAll(() => menu.MenuScreen());
        },
        onReportsTap: () {
          Get.offAll(() => report.ReportsScreen());
        },
        onOrderListTap: () {
          Get.offAll(() => OrderListScreen());
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: MediaQuery.of(context).viewInsets.bottom == 0
          ? const LayoutFAB(
              from: 'add_product',
              useNavigatorRemoveUntil: true,
              horizontalOffset: 8.0,
            )
          : null,
    );
  }

  @override
  void dispose() {
    super.dispose();
  }

  // Static method to clear all caches (useful for logout scenarios)
  static void clearAllCaches() {
    clearAllProductSuggestionsCache();
  }
}

class _ProductField extends StatelessWidget {
  final String hint;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  const _ProductField({required this.hint, this.controller, this.keyboardType});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.poppins(color: Color(0xFF6B6B6B), fontSize: 13),
          filled: true,
          fillColor: Color(0xFFF5F5F7),
          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
        ),
        style: const TextStyle(
          fontFamily: 'SF Pro Display',
          fontWeight: FontWeight.w400,
          fontSize: 15,
          color: Colors.black,
        ),
      ),
    );
  }
} 