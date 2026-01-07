import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'dart:convert';
import 'order_list_screen.dart';
import 'report.dart' as report;
import 'change_password_screen.dart';
import '../utils/Layout/app_bottom_bar.dart';
import '../services/auth_service.dart';
import '../services/statement_service.dart';
import '../models/user_model.dart';
import '../utils/custom_snackbar.dart';
import '../config/api_config.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/transition.dart';


class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}


class _BankSearchDialog extends StatefulWidget {
  final List<Map<String, dynamic>> banks;
  final Map<String, dynamic>? initialBank;
  const _BankSearchDialog({required this.banks, this.initialBank});

  @override
  State<_BankSearchDialog> createState() => _BankSearchDialogState();
}

class _BankSearchDialogState extends State<_BankSearchDialog> {
  late List<Map<String, dynamic>> filteredBanks;
  late TextEditingController searchController;
  Map<String, dynamic>? selected;

  @override
  void initState() {
    super.initState();
    filteredBanks = widget.banks;
    searchController = TextEditingController();
    selected = widget.initialBank;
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
      filteredBanks = widget.banks.where((b) => b['name'].toString().toLowerCase().contains(query)).toList();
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
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Select Bank', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black)),
                    const SizedBox(height: 12),
                    TextField(
                      controller: searchController,
                      decoration: InputDecoration(
                        hintText: 'Search bank...',
                        prefixIcon: const Icon(Icons.search_rounded, color: Colors.black),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 300,
                      child: filteredBanks.isEmpty
                          ? const Center(child: Text('No banks found.', style: TextStyle(color: Colors.grey)))
                          : AnimatedListViewSeparated(
                              itemCount: filteredBanks.length,
                              separatorBuilder: (_, __) => Container(
                                height: 1,
                                color: Colors.black.withOpacity(0.08),
                                margin: const EdgeInsets.symmetric(horizontal: 8),
                              ),
                              itemBuilder: (context, i) {
                                final bank = filteredBanks[i];
                                final isSelected = selected != null && bank['id'] == selected!['id'];
                                return ListTile(
                                  title: Text(
                                    bank['name'] ?? '',
                                    style: TextStyle(
                                      color: isSelected ? Colors.black : Colors.black,
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                    ),
                                  ),
                                  selected: isSelected,
                                  selectedTileColor: const Color(0xFFE6F0FF),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  onTap: () {
                                    Navigator.of(context).pop(bank);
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
        ],
      ),
    );
  }
}

Widget _profileField(String label, TextEditingController controller, bool isEditing, {bool hasError = false}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: TextStyle(
          fontFamily: 'SF Pro Display',
          fontWeight: FontWeight.w500,
          fontSize: 14,
          color: hasError ? Colors.red : Colors.black,
        ),
      ),
      const SizedBox(height: 4),
      Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE5E5EA), width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.08),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: TextField(
          enabled: isEditing,
          controller: controller,
          decoration: InputDecoration(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color: hasError ? Colors.red : const Color(0xFFE5E5EA),
                width: hasError ? 2 : 1,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color: hasError ? Colors.red : const Color(0xFFE5E5EA),
                width: hasError ? 2 : 1,
              ),
            ),
            focusedBorder: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(10)),
              borderSide: BorderSide(color: Color(0xFF007AFF), width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
          style: TextStyle(
            fontFamily: 'SF Pro Display',
            fontWeight: FontWeight.w400,
            fontSize: 15,
            color: hasError ? Colors.red : Colors.black,
          ),
        ),
      ),
    ],
  );
}

void _showProfileUpdateSuccessDialog(BuildContext context) {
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
                child: const Icon(Icons.check_rounded, color: Color(0xFF007AFF), size: 64),
              ),
              const SizedBox(height: 24),
              const Text(
                'Success!',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 22, color: Colors.black),
              ),
              const SizedBox(height: 8),
              const Text(
                'Profile updated successfully',
                style: TextStyle(fontWeight: FontWeight.w400, fontSize: 15, color: Color(0xFF8E8E93)),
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
                  child: const Text('Ok', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15, color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? profileData;
  bool isLoading = true;
  bool isEditing = false;
  bool isUpdating = false;
  String? error;
  bool _dialogShown = false;
  final AuthService _authService = Get.find<AuthService>();

  
  final TextEditingController firstNameController = TextEditingController();
  final TextEditingController lastNameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController cnicController = TextEditingController();
  final TextEditingController cnicExpiryController = TextEditingController();
  final TextEditingController businessNameController = TextEditingController();
  final TextEditingController businessAddressController = TextEditingController();
  final TextEditingController ntnController = TextEditingController();
  final TextEditingController accountTitleController = TextEditingController();
  final TextEditingController accountNumberController = TextEditingController();
  final TextEditingController ibanController = TextEditingController();

  
  Map<String, bool> fieldErrors = {};

  Map<String, dynamic>? selectedBank;
  List<Map<String, dynamic>> banks = [];
  bool _isLoadingBanks = false;
  String? _bankError;

  
  XFile? _cnicImage; // CNIC front image (existing behaviour)
  XFile? _cnicBackImage;
  XFile? _chequeImage;
  final ImagePicker _picker = ImagePicker();
  bool _removeCurrentCnic = false;

  Future<void> _pickCnicImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        _cnicImage = image;
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('cnic_front_image_path', image.path);
      // Backward compatibility with older key
      await prefs.remove('cnic_image_path');
    }
  }

  void _removeCnicImage() {
    setState(() {
      _cnicImage = null;
    });
    // Clear the stored path
    SharedPreferences.getInstance().then((prefs) {
      prefs.remove('cnic_front_image_path');
      prefs.remove('cnic_image_path');
    });
  }

  Future<void> _pickCnicBackImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        _cnicBackImage = image;
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('cnic_back_image_path', image.path);
    }
  }

  void _removeCnicBackImage() {
    setState(() {
      _cnicBackImage = null;
    });
    SharedPreferences.getInstance().then((prefs) {
      prefs.remove('cnic_back_image_path');
    });
  }

  Future<void> _pickChequeImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        _chequeImage = image;
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('cheque_image_path', image.path);
    }
  }

  void _removeChequeImage() {
    setState(() {
      _chequeImage = null;
    });
    SharedPreferences.getInstance().then((prefs) {
      prefs.remove('cheque_image_path');
    });
  }

  void _removeCurrentCnicImage() {
    // Show confirmation dialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove CNIC Image'),
        content: const Text('Are you sure you want to remove the current CNIC image? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              // Set a flag to indicate current CNIC should be removed
              setState(() {
                _removeCurrentCnic = true;
              });
            },
            child: const Text('Remove', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showCnicImageFullScreen() {
    if (profileData?['cnic_image'] != null && profileData!['cnic_image'].toString().isNotEmpty) {
      showDialog(
        context: context,
        builder: (context) => Dialog(
          backgroundColor: Colors.transparent,
          child: Stack(
            children: [
              // Full screen image
              Center(
                child: InteractiveViewer(
                  child: Image.network(
                    getCnicImageUrl(profileData!['cnic_image'], profileData!['acno']),
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.broken_image, size: 64, color: Colors.white),
                          SizedBox(height: 16),
                          Text(
                            'Failed to load image',
                            style: TextStyle(color: Colors.white, fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // Close button
              Positioned(
                top: 40,
                right: 20,
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  void _showCnicBackImageFullScreen() {
    if (profileData?['cnic_back_image'] != null && profileData!['cnic_back_image'].toString().isNotEmpty) {
      showDialog(
        context: context,
        builder: (context) => Dialog(
          backgroundColor: Colors.transparent,
          child: Stack(
            children: [
              // Full screen image
              Center(
                child: InteractiveViewer(
                  child: Image.network(
                    getCnicImageUrl(profileData!['cnic_back_image'], profileData!['acno']),
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.broken_image, size: 64, color: Colors.white),
                          SizedBox(height: 16),
                          Text(
                            'Failed to load image',
                            style: TextStyle(color: Colors.white, fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // Close button
              Positioned(
                top: 40,
                right: 20,
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  void _showCnicFrontImageFullScreen() {
    if (profileData?['cnic_image'] != null && profileData!['cnic_image'].toString().isNotEmpty) {
      showDialog(
        context: context,
        builder: (context) => Dialog(
          backgroundColor: Colors.transparent,
          child: Stack(
            children: [
              // Full screen image
              Center(
                child: InteractiveViewer(
                  child: Image.network(
                    getCnicImageUrl(profileData!['cnic_image'], profileData!['acno']),
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.broken_image, size: 64, color: Colors.white),
                          SizedBox(height: 16),
                          Text(
                            'Failed to load image',
                            style: TextStyle(color: Colors.white, fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // Close button
              Positioned(
                top: 40,
                right: 20,
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  void _showChequeImageFullScreen() {
    if (profileData?['cheque_image'] != null && profileData!['cheque_image'].toString().isNotEmpty) {
      showDialog(
        context: context,
        builder: (context) => Dialog(
          backgroundColor: Colors.transparent,
          child: Stack(
            children: [
              // Full screen image
              Center(
                child: InteractiveViewer(
                  child: Image.network(
                    getCnicImageUrl(profileData!['cheque_image'], profileData!['acno']),
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.broken_image, size: 64, color: Colors.white),
                          SizedBox(height: 16),
                          Text(
                            'Failed to load image',
                            style: TextStyle(color: Colors.white, fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // Close button
              Positioned(
                top: 40,
                right: 20,
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _loadCnicImageFromPrefs();
    _loadUserDataAndFetchProfile();
    _fetchBanks();
  }

  Future<void> _loadCnicImageFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    // Front image: migrate old key if present
    final frontPath = prefs.getString('cnic_front_image_path') ?? prefs.getString('cnic_image_path');
    if (frontPath != null && frontPath.isNotEmpty) {
      setState(() {
        _cnicImage = XFile(frontPath);
      });
      // Clean up legacy key
      if (prefs.getString('cnic_image_path') != null) {
        await prefs.remove('cnic_image_path');
      }
    }

    final backPath = prefs.getString('cnic_back_image_path');
    if (backPath != null && backPath.isNotEmpty) {
      setState(() {
        _cnicBackImage = XFile(backPath);
      });
    }

    final chequePath = prefs.getString('cheque_image_path');
    if (chequePath != null && chequePath.isNotEmpty) {
      setState(() {
        _chequeImage = XFile(chequePath);
      });
    }
  }

  Future<void> _loadUserDataAndFetchProfile() async {
    
    if (_authService.currentUser.value == null) {
      await _authService.loadUserData();
    }
    await fetchProfile();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = Get.arguments;
    if (!_dialogShown && args != null && args['showSuccess'] == true) {
      _dialogShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showProfileUpdateSuccessDialog(context);
      });
    }
  }

  Future<void> fetchProfile() async {
    setState(() {
      isLoading = true;
      error = null;
    });
    try {
      
      final userData = _authService.getCurrentUserData();
      if (userData == null) {
        setState(() {
          error = 'User not logged in.';
          isLoading = false;
        });
        return;
      }

      final dio = Dio();
      final response = await dio.post(
        ApiConfig.getEndpointUrl(ApiConfig.profileEndpoint),
        data: userData,
      );
      if (response.data['status'] == 1 && response.data['payload'] is List && response.data['payload'].isNotEmpty) {
        setState(() {
          profileData = response.data['payload'][0];
          _populateControllers();
          isLoading = false;
        });
      } else {
        setState(() {
          error = 'No profile data found.';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        error = 'Failed to load profile.';
        isLoading = false;
      });
    }
  }

  void _populateControllers() {
    if (profileData != null) {
      
      
      firstNameController.text = profileData!['first_name'] ?? '';
      lastNameController.text = profileData!['last_name'] ?? '';
      emailController.text = profileData!['email'] ?? '';
      phoneController.text = profileData!['phone'] ?? '';
      addressController.text = profileData!['address'] ?? '';
      cnicController.text = profileData!['cnic'] ?? '';
      cnicExpiryController.text = profileData!['cnic_expiry'] ?? '';
      businessNameController.text = profileData!['business_name'] ?? '';
      businessAddressController.text = profileData!['business_address'] ?? '';
      ntnController.text = profileData!['ntn'] ?? '';
      accountTitleController.text = profileData!['account_title'] ?? '';
      accountNumberController.text = profileData!['account_number'] ?? '';
     String ibanValue = (profileData!['iban'] ?? '').toString();
     ibanController.text = (ibanValue.trim().isEmpty || ibanValue.trim() == '0') ? '' : ibanValue;

      
      if (profileData!['bank_id'] != null && banks.isNotEmpty) {
        try {
          selectedBank = banks.firstWhere(
            (b) => b['id'].toString() == profileData!['bank_id'].toString(),
          );

        } catch (e) {

          selectedBank = null;
        }
      } else {
       
        selectedBank = null;
      }
    }
  }

  Future<void> _fetchBanks() async {
    setState(() {
      _isLoadingBanks = true;
      _bankError = null;
    });
    try {
      final service = StatementService();
      final bankData = await service.fetchBanks(1); 
      setState(() {
        banks = bankData;
        _isLoadingBanks = false;
      });
      
      // Re-populate controllers after banks are loaded to ensure bank name is displayed
      if (profileData != null) {
        _populateControllers();
      }
    } catch (e) {
      setState(() {
        _bankError = 'Failed to load banks: $e';
        _isLoadingBanks = false;
      });
    }
  }

  Future<void> _updateProfile() async {
    
    Map<String, bool> errors = {};
    List<String> errorMessages = [];
    String email = emailController.text.trim();
    String phone = phoneController.text.trim();
    String cnic = cnicController.text.trim();
    String iban = ibanController.text.trim();
    String ntn = ntnController.text.trim();

    if (firstNameController.text.trim().isEmpty) errors['First Name'] = true;
    if (lastNameController.text.trim().isEmpty) errors['Last Name'] = true;
    if (email.isEmpty) {
      errors['Email'] = true;
      errorMessages.add('Email is required');
    } else if (!RegExp(r'^[\w\.-]+@[\w\.-]+\.\w{2,}').hasMatch(email)) {
      errors['Email'] = true;
      errorMessages.add('Invalid email format');
    }
    if (phone.isEmpty) {
      errors['Phone No'] = true;
      errorMessages.add('Phone number is required');
    } else if (!RegExp(r'^\d{11}$').hasMatch(phone)) {
      errors['Phone No'] = true;
      errorMessages.add('Phone number must be 11 digits');
    }
    if (addressController.text.trim().isEmpty) errors['Address'] = true;
    if (cnic.isEmpty) {
      errors['CNIC'] = true;
      errorMessages.add('CNIC is required');
    } else if (!RegExp(r'^(\d{13}|\d{5}-\d{7}-\d{1})$').hasMatch(cnic)) {
      errors['CNIC'] = true;
      errorMessages.add('CNIC must be 13 digits or in XXXXX-XXXXXXX-X format');
    }
    if (cnicExpiryController.text.trim().isEmpty) errors['CNIC Expiry Date'] = true;
    if (businessNameController.text.trim().isEmpty) errors['Business Name'] = true;
    if (businessAddressController.text.trim().isEmpty) errors['Business Address'] = true;
    if (ntn.isEmpty) {
      errors['NTN'] = true;
      errorMessages.add('NTN is required');
    } else if (!RegExp(r'^(\d{7}|\d{12})$').hasMatch(ntn)) {
      errors['NTN'] = true;
      errorMessages.add('NTN must be 7 or 12 digits');
    }
    if (accountTitleController.text.trim().isEmpty) errors['Account Title'] = true;
    if (accountNumberController.text.trim().isEmpty) errors['Account Number'] = true;
    
    // Check if selected bank is a wallet bank
    final bankName = (selectedBank?['name']?.toString() ?? '').toLowerCase();
    final isWallet = bankName.contains('easypaisa') || bankName.contains('jazzcash') || bankName.contains('sadapay') || bankName.contains('nayapay');
    
    
    
    // Only validate IBAN if it's not a wallet bank
    if (!isWallet) {
      
      if (iban.isEmpty) {
        errors['IBAN Number'] = true;
        errorMessages.add('IBAN is required');
      } else if (!RegExp(r'^[A-Za-z0-9]{16,24}$').hasMatch(iban)) {
        errors['IBAN Number'] = true;
        errorMessages.add('IBAN must be 16-24 alphanumeric characters');
      }
    } else {
      
    }
    setState(() {
      fieldErrors = errors;
    });
    if (errors.isNotEmpty) {
      customSnackBar('Error', errorMessages.isNotEmpty ? errorMessages.join('\n') : 'Please fill all required fields correctly');
      return;
    }

    setState(() {
      isUpdating = true;
    });

    try {
      final currentUser = _authService.currentUser.value;
      if (currentUser == null) {
        customSnackBar('Error', 'User not logged in.');
        return;
      }

      
      String cnicImageBase64 = '';
      
      // Check if user wants to remove current CNIC image
      if (_removeCurrentCnic) {
        cnicImageBase64 = ''; // Empty string to remove CNIC image
      } else if (_cnicImage != null) {
        // New CNIC image selected
        try {
          final bytes = await _cnicImage!.readAsBytes();
          cnicImageBase64 = 'data:image/jpeg;base64,${base64Encode(bytes)}';
        } catch (e) {
         
          customSnackBar('Error', 'Failed to process CNIC image');
          return;
        }
      } else if (profileData?['cnic_image'] != null && profileData!['cnic_image'].toString().isNotEmpty) {
        // If existing CNIC image is already in base64 format, use it as is
        if (profileData!['cnic_image'].toString().startsWith('data:image')) {
          cnicImageBase64 = profileData!['cnic_image'];
        } else {
          // If existing CNIC image is a filename, we need to fetch it and convert to base64
          try {
            final cnicImageUrl = getCnicImageUrl(profileData!['cnic_image'], profileData!['acno']);
            if (cnicImageUrl.isNotEmpty) {
              final response = await Dio().get(cnicImageUrl, options: Options(responseType: ResponseType.bytes));
              if (response.statusCode == 200) {
                cnicImageBase64 = 'data:image/jpeg;base64,${base64Encode(response.data)}';
              } else {
                // Fallback to existing image data
                cnicImageBase64 = profileData!['cnic_image'];
              }
            } else {
              // Fallback to existing image data
              cnicImageBase64 = profileData!['cnic_image'];
            }
          } catch (e) {
            
            // Fallback to existing image data
            cnicImageBase64 = profileData!['cnic_image'];
          }
        }
      } else {
        // No CNIC image
        cnicImageBase64 = '';
      }

      // NEW: map CNIC front + encode back & cheque images
      final String cnicFrontImageBase64 = cnicImageBase64;

      // CNIC back image (optional)
      String cnicBackImageBase64 = '';
      if (_cnicBackImage != null) {
        // New image selected
        try {
          final bytes = await _cnicBackImage!.readAsBytes();
          cnicBackImageBase64 = 'data:image/jpeg;base64,${base64Encode(bytes)}';
        } catch (e) {
          customSnackBar('Error', 'Failed to process CNIC back image');
          return;
        }
      } else if (profileData?['cnic_back_image'] != null && profileData!['cnic_back_image'].toString().isNotEmpty) {
        // Use existing image - convert to base64
        if (profileData!['cnic_back_image'].toString().startsWith('data:image')) {
          cnicBackImageBase64 = profileData!['cnic_back_image'];
        } else {
          try {
            final cnicBackUrl = getCnicImageUrl(profileData!['cnic_back_image'], profileData!['acno']);
            if (cnicBackUrl.isNotEmpty) {
              final response = await Dio().get(cnicBackUrl, options: Options(responseType: ResponseType.bytes));
              if (response.statusCode == 200) {
                cnicBackImageBase64 = 'data:image/jpeg;base64,${base64Encode(response.data)}';
              } else {
                cnicBackImageBase64 = profileData!['cnic_back_image'];
              }
            } else {
              cnicBackImageBase64 = profileData!['cnic_back_image'];
            }
          } catch (e) {
            cnicBackImageBase64 = profileData!['cnic_back_image'];
          }
        }
      }

      // Cheque image (optional)
      String chequeImageBase64 = '';
      if (_chequeImage != null) {
        // New image selected
        try {
          final bytes = await _chequeImage!.readAsBytes();
          chequeImageBase64 = 'data:image/jpeg;base64,${base64Encode(bytes)}';
        } catch (e) {
          customSnackBar('Error', 'Failed to process cheque image');
          return;
        }
      } else if (profileData?['cheque_image'] != null && profileData!['cheque_image'].toString().isNotEmpty) {
        // Use existing image - convert to base64
        if (profileData!['cheque_image'].toString().startsWith('data:image')) {
          chequeImageBase64 = profileData!['cheque_image'];
        } else {
          try {
            final chequeUrl = getCnicImageUrl(profileData!['cheque_image'], profileData!['acno']);
            if (chequeUrl.isNotEmpty) {
              final response = await Dio().get(chequeUrl, options: Options(responseType: ResponseType.bytes));
              if (response.statusCode == 200) {
                chequeImageBase64 = 'data:image/jpeg;base64,${base64Encode(response.data)}';
              } else {
                chequeImageBase64 = profileData!['cheque_image'];
              }
            } else {
              chequeImageBase64 = profileData!['cheque_image'];
            }
          } catch (e) {
            chequeImageBase64 = profileData!['cheque_image'];
          }
        }
      }

      // Wallet detection for payload
      final bankName = (selectedBank?['name']?.toString() ?? '').toLowerCase();
      final isWallet = bankName.contains('easypaisa') ||
          bankName.contains('jazzcash') ||
          bankName.contains('sadapay') ||
          bankName.contains('nayapay');

      final profile = CustomerProfile(
        customerId: currentUser.customerId,
        acno: currentUser.acno,
        email: emailController.text.trim(),
        firstName: firstNameController.text.trim(),
        lastName: lastNameController.text.trim(),
        phone: phoneController.text.trim(),
        address: addressController.text.trim(),
        cnic: cnicController.text.trim(),
        cnicExpiry: cnicExpiryController.text.trim(),

        // keep old single-field (if backend still reads it)
        cnicImage: cnicImageBase64,

        // NEW 3 params
        cnicFrontImage: cnicFrontImageBase64,
        cnicBackImage: cnicBackImageBase64,
        chequeImage: chequeImageBase64,

        hostingReceipt: profileData?['hosting_receipt'] ?? '',
        businessName: businessNameController.text.trim(),
        businessAddress: businessAddressController.text.trim(),
        ntn: ntnController.text.trim(),
        accountTitle: accountTitleController.text.trim(),
        accountNumber: accountNumberController.text.trim(),
        iban: isWallet ? '0' : ibanController.text.trim(),
        bankId: selectedBank != null
            ? int.tryParse(selectedBank!['id'].toString()) ?? 0
            : 0,
        isBase64: '1', // always 1
        onboardType: profileData?['onboard_type'] ?? '',
      );

      final success = await _authService.updateCustomerProfile(profile);

      if (success) {
        customSnackBar('Success', 'Profile updated successfully!');
        
        // Clear temporary CNIC image and reset flags after successful update
        _cnicImage = null;
        _cnicBackImage = null;
        _chequeImage = null;
        _removeCurrentCnic = false;
        SharedPreferences.getInstance().then((prefs) {
          prefs.remove('cnic_front_image_path');
          prefs.remove('cnic_image_path');
          prefs.remove('cnic_back_image_path');
          prefs.remove('cheque_image_path');
        });
        
        setState(() {
          isEditing = false;
        });
        
        
        await fetchProfile();
      } else {
        customSnackBar('Error', _authService.errorMessage.value);
      }
    } catch (e) {
      customSnackBar('Error', 'Failed to update profile: ${e.toString()}');
    } finally {
      setState(() {
        isUpdating = false;
      });
    }
  }

  String getCnicImageUrl(String? cnicImage, String? acno) {
    if (cnicImage == null || cnicImage.isEmpty || acno == null || acno.isEmpty) return '';
    return 'https://oms.getorio.com/uploads/$acno/$cnicImage';
  }

  @override
  Widget build(BuildContext context) {
    final String bankNameLower = (selectedBank?['name']?.toString() ?? '').toLowerCase();
    final bool isWalletBank = bankNameLower.contains('easypaisa') || bankNameLower.contains('jazzcash') || bankNameLower.contains('sadapay') || bankNameLower.contains('nayapay');
    return Scaffold(
      extendBody: true,
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        backgroundColor: Colors.white,
        
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.black, size: 22),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Profile',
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
        actions: [
          if (!isLoading && error == null)
            IconButton(
              icon: Icon(
                isEditing ? Icons.close_rounded : Icons.edit_rounded,
                color: Colors.black,
              ),
              onPressed: () {
                setState(() {
                  if (isEditing) {
                    // Cancel editing - restore original data and clear new image
                    _populateControllers();
                    _cnicImage = null;
                    _cnicBackImage = null;
                    _chequeImage = null;
                    _removeCurrentCnic = false;
                    // Clear stored path
                    SharedPreferences.getInstance().then((prefs) {
                      prefs.remove('cnic_front_image_path');
                      prefs.remove('cnic_image_path');
                      prefs.remove('cnic_back_image_path');
                      prefs.remove('cheque_image_path');
                    });
                  }
                  isEditing = !isEditing;
                });
              },
            ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF007AFF)))
          : error != null
              ? Center(child: Text(error!))
                : SingleChildScrollView(
                  padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 150),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _profileField('First Name', firstNameController, isEditing, hasError: fieldErrors['First Name'] == true),
                      _profileField('Last Name', lastNameController, isEditing, hasError: fieldErrors['Last Name'] == true),
                      // Email field - always read-only
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Email',
                            style: TextStyle(
                              fontFamily: 'SF Pro Display',
                              fontWeight: FontWeight.w500,
                              fontSize: 14,
                              color: fieldErrors['Email'] == true ? Colors.red : Colors.black,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFE5E5EA), width: 1),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.grey.withOpacity(0.08),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: TextField(
                              enabled: false, // Always disabled
                              controller: emailController,
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              ),
                              style: const TextStyle(
                                fontFamily: 'SF Pro Display',
                                fontWeight: FontWeight.w400,
                                fontSize: 15,
                                color: Colors.grey, // Grey color to indicate disabled state
                              ),
                            ),
                          ),
                        ],
                      ),
                      _profileField('Phone No', phoneController, isEditing, hasError: fieldErrors['Phone No'] == true),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Account No',
                            style: TextStyle(
                              fontFamily: 'SF Pro Display',
                              fontWeight: FontWeight.w500,
                              fontSize: 14,
                              color: fieldErrors['Email'] == true ? Colors.red : Colors.black,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFE5E5EA), width: 1),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.grey.withOpacity(0.08),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: TextField(
                              enabled: false, // Always disabled
                              controller:TextEditingController(text: profileData?['acno'] ?? ''),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              ),
                              style: const TextStyle(
                                fontFamily: 'SF Pro Display',
                                fontWeight: FontWeight.w400,
                                fontSize: 15,
                                color: Colors.grey, // Grey color to indicate disabled state
                              ),
                            ),
                          ),
                        ],
                      ),
                    
                      _profileField('Address', addressController, isEditing, hasError: fieldErrors['Address'] == true),
                      _profileField('CNIC', cnicController, isEditing, hasError: fieldErrors['CNIC'] == true),
                      // CNIC Expiry Date field with date picker
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'CNIC Expiry Date',
                            style: TextStyle(
                              fontFamily: 'SF Pro Display',
                              fontWeight: FontWeight.w500,
                              fontSize: 14,
                              color: fieldErrors['CNIC Expiry Date'] == true ? Colors.red : Colors.black,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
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
                                  child: TextField(
                                    enabled: isEditing,
                                    controller: cnicExpiryController,
                                    readOnly: isEditing, // Make it read-only when editing to show date picker
                                    decoration: InputDecoration(
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                        borderSide: BorderSide(
                                          color: fieldErrors['CNIC Expiry Date'] == true
                                              ? Colors.red
                                              : const Color(0xFFE5E5EA),
                                          width: fieldErrors['CNIC Expiry Date'] == true ? 2 : 1,
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                        borderSide: BorderSide(
                                          color: fieldErrors['CNIC Expiry Date'] == true
                                              ? Colors.red
                                              : const Color(0xFFE5E5EA),
                                          width: fieldErrors['CNIC Expiry Date'] == true ? 2 : 1,
                                        ),
                                      ),
                                      focusedBorder: const OutlineInputBorder(
                                        borderRadius: BorderRadius.all(Radius.circular(10)),
                                        borderSide: BorderSide(color: Color(0xFF007AFF), width: 2),
                                      ),
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                      hintText: 'Select expiry date',
                                    ),
                                    style: TextStyle(
                                      fontFamily: 'SF Pro Display',
                                      fontWeight: FontWeight.w400,
                                      fontSize: 15,
                                      color: fieldErrors['CNIC Expiry Date'] == true ? Colors.red : Colors.black,
                                    ),
                                  ),
                                ),
                                if (isEditing)
                                  IconButton(
                                    icon: SvgPicture.asset(
                                      'assets/Calender.svg',
                                      width: 24,
                                      height: 24,
                                      colorFilter: const ColorFilter.mode(Color(0xFF007AFF), BlendMode.srcIn),
                                    ),
                                    onPressed: () async {
                                      final DateTime? picked = await showDatePicker(
                                        context: context,
                                        initialDate: DateTime.now(),
                                        firstDate: DateTime.now(),
                                        lastDate: DateTime.now().add(const Duration(days: 365 * 10)), // 10 years from now
                                        builder: (context, child) {
                                          return SafeArea(
                                            child: Theme(
                                              data: Theme.of(context).copyWith(
                                                colorScheme: const ColorScheme.light(
                                                  primary: Color(0xFF007AFF),
                                                  onPrimary: Colors.white,
                                                  surface: Colors.white,
                                                  onSurface: Colors.black,
                                                ),
                                              ),
                                              child: child!,
                                            ),
                                          );
                                        },
                                      );
                                      if (picked != null) {
                                        setState(() {
                                          cnicExpiryController.text = "${picked.day.toString().padLeft(2, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.year}";
                                        });
                                      }
                                    },
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      _profileField('Business Name', businessNameController, isEditing, hasError: fieldErrors['Business Name'] == true),
                      _profileField('Business Address', businessAddressController, isEditing, hasError: fieldErrors['Business Address'] == true),
                      _profileField('NTN', ntnController, isEditing, hasError: fieldErrors['NTN'] == true),
                      
                      // Bank field - show in both view and edit modes
                      if (isEditing) 
                        _bankDropdownSection()
                      else
                        _profileField('Bank Name', TextEditingController(text: selectedBank?['name'] ?? 'N/A'), false),
                      
                      _profileField('Account Title', accountTitleController, isEditing, hasError: fieldErrors['Account Title'] == true),
                      _profileField('Account Number', accountNumberController, isEditing, hasError: fieldErrors['Account Number'] == true),
                
                        if (!(isEditing && isWalletBank))
                          _profileField('IBAN Number', ibanController, isEditing, hasError: fieldErrors['IBAN Number'] == true),
                      
                      // Images Section - Display at the bottom after all fields
                      const SizedBox(height: 16),
                      _buildImagesSection(),
                      const SizedBox(height: 16),
                      
                      if (isEditing) ...[
                        
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF5F5F7),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: Colors.transparent,
                                    width: 1,
                                  ),
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: () {
                                      Get.to(() => const ChangePasswordScreen());
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(vertical: 16),
                                      child: const Center(
                                        child: Text(
                                          'Change Password',
                                          style: TextStyle(
                                            fontFamily: 'SF Pro Display',
                                            fontWeight: FontWeight.w500,
                                            fontSize: 15,
                                            color: Colors.black,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: isUpdating ? null : _updateProfile,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Color(0xFF007AFF),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  elevation: 0,
                                ),
                                child: isUpdating
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                      ),
                                    )
                                  : const Text(
                                      'Update Profile',
                                      style: TextStyle(
                                        fontFamily: 'SF Pro Display',
                                        fontWeight: FontWeight.w500,
                                        fontSize: 15,
                                        color: Colors.white,
                                      ),
                                    ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                      ],
                    ],
                  ),
                ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: const LayoutFAB(),
              bottomNavigationBar: AppBottomBar(
                selectedIndex: 3,
                onOrderListTap: () => Get.to(() => OrderListScreen(from: 'profile')),
                onReportsTap: () => Get.to(() => report.ReportsScreen(from: 'profile')),
              ),
    );
  }

  Widget _buildImagesSection() {
    // In view mode, check if any image exists
    final bool hasCnicFront = profileData?['cnic_image'] != null && profileData!['cnic_image'].toString().isNotEmpty;
    final bool hasCnicBack = profileData?['cnic_back_image'] != null && profileData!['cnic_back_image'].toString().isNotEmpty;
    final bool hasCheque = profileData?['cheque_image'] != null && profileData!['cheque_image'].toString().isNotEmpty;
    final bool hasAnyImage = hasCnicFront || hasCnicBack || hasCheque;

    // In view mode, hide entire section if no images exist
    if (!isEditing && !hasAnyImage) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isEditing ? 'Documents (Tap to ${hasAnyImage ? 'change' : 'upload'})' : 'Documents',
          style: const TextStyle(
            fontFamily: 'SF Pro Display',
            fontWeight: FontWeight.w600,
            fontSize: 16,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 12),
        
        // CNIC Front Image
        _buildImageField(
          label: 'CNIC Front Image',
          existingImageUrl: hasCnicFront
              ? getCnicImageUrl(profileData!['cnic_image'], profileData!['acno'])
              : null,
          newImage: _cnicImage,
          onTap: isEditing ? _pickCnicImage : () => _showCnicFrontImageFullScreen(),
          onRemove: isEditing ? _removeCnicImage : null,
          placeholderText: 'Tap to upload CNIC front image',
        ),
        const SizedBox(height: 12),
        
        // CNIC Back Image
        _buildImageField(
          label: 'CNIC Back Image',
          existingImageUrl: hasCnicBack
              ? getCnicImageUrl(profileData!['cnic_back_image'], profileData!['acno'])
              : null,
          newImage: _cnicBackImage,
          onTap: isEditing ? _pickCnicBackImage : () => _showCnicBackImageFullScreen(),
          onRemove: isEditing ? _removeCnicBackImage : null,
          placeholderText: 'Tap to upload CNIC back image',
        ),
        const SizedBox(height: 12),
        
        // Cheque Image
        _buildImageField(
          label: 'Cheque Image',
          existingImageUrl: hasCheque
              ? getCnicImageUrl(profileData!['cheque_image'], profileData!['acno'])
              : null,
          newImage: _chequeImage,
          onTap: isEditing ? _pickChequeImage : () => _showChequeImageFullScreen(),
          onRemove: isEditing ? _removeChequeImage : null,
          placeholderText: 'Tap to upload cheque image',
        ),
      ],
    );
  }

  Widget _buildImageField({
    required String label,
    String? existingImageUrl,
    XFile? newImage,
    required VoidCallback onTap,
    VoidCallback? onRemove,
    required String placeholderText,
  }) {
    final bool hasExistingImage = existingImageUrl != null;
    final bool hasNewImage = newImage != null;
    final bool hasAnyImage = hasExistingImage || hasNewImage;
    
    // In view mode, hide if no image exists
    if (!isEditing && !hasAnyImage) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'SF Pro Display',
            fontWeight: FontWeight.w500,
            fontSize: 14,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: double.infinity,
            height: isEditing ? 140 : 200,
            decoration: BoxDecoration(
              color: const Color(0xFFF5F5F7),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isEditing ? const Color(0xFF007AFF).withOpacity(0.3) : const Color(0xFFE0E0E0),
                width: isEditing ? 2 : 1,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: hasAnyImage
                  ? Stack(
                      children: [
                        // Display new image if selected, otherwise show existing
                        if (hasNewImage)
                          Image.file(
                            File(newImage.path),
                            width: double.infinity,
                            height: isEditing ? 140 : 200,
                            fit: BoxFit.cover,
                          )
                        else if (hasExistingImage)
                          Image.network(
                            existingImageUrl,
                            width: double.infinity,
                            height: isEditing ? 140 : 200,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => const Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.broken_image, size: 48, color: Colors.grey),
                                  SizedBox(height: 8),
                                  Text(
                                    'Failed to load image',
                                    style: TextStyle(color: Colors.grey, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return const Center(
                                child: CircularProgressIndicator(color: Color(0xFF007AFF)),
                              );
                            },
                          ),
                        
                        // Show remove button only in edit mode and if new image is selected
                        if (isEditing && hasNewImage && onRemove != null)
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.2),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: IconButton(
                                icon: const Icon(Icons.close_rounded, color: Colors.white, size: 18),
                                onPressed: onRemove,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                              ),
                            ),
                          ),
                        
                        // Show "Tap to change" overlay when in edit mode and showing existing image
                        if (isEditing && !hasNewImage && hasExistingImage)
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    Colors.black.withOpacity(0.5),
                                  ],
                                ),
                              ),
                              child: const Align(
                                alignment: Alignment.bottomCenter,
                                child: Padding(
                                  padding: EdgeInsets.all(12.0),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.edit, color: Colors.white, size: 18),
                                      SizedBox(width: 6),
                                      Text(
                                        'Tap to change',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        
                        // Show view fullscreen icon in view mode
                        if (!isEditing && hasExistingImage)
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.fullscreen,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                      ],
                    )
                  : Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.add_photo_alternate_rounded, color: Color(0xFF007AFF), size: 40),
                          const SizedBox(height: 12),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(
                              placeholderText,
                              style: const TextStyle(
                                fontSize: 14,
                                color: Color(0xFF007AFF),
                                fontWeight: FontWeight.w500,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _bankDropdownSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text(
            'Bank Name',
            style: TextStyle(
              fontFamily: 'SF Pro Display',
              fontWeight: FontWeight.w500,
              fontSize: 14,
              color: Colors.black,
            ),
          ),
        ),
        if (_isLoadingBanks)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: const Center(child: CircularProgressIndicator(color: Color(0xFF007AFF))),
          )
        else if (_bankError != null)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              _bankError!,
              style: const TextStyle(color: Colors.red, fontSize: 12),
            ),
          )
        else
          _bankDropdown(),
      ],
    );
  }

  Widget _bankDropdown() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F7),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.transparent, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: banks.isNotEmpty ? () async {
          final selected = await showModalBottomSheet<Map<String, dynamic>>(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (context) => _BankSearchDialog(
              banks: banks,
              initialBank: selectedBank,
            ),
          );
          if (selected != null) {
            setState(() {
              selectedBank = selected;
              
              // Clear IBAN validation errors if wallet bank is selected
              final bankName = (selected['name']?.toString() ?? '').toLowerCase();
              final isWallet = bankName.contains('easypaisa') || bankName.contains('jazzcash') || bankName.contains('sadapay') || bankName.contains('nayapay');
              if (isWallet && fieldErrors.containsKey('IBAN Number')) {
                 fieldErrors['IBAN Number'] = false;
              }
            });
          }
        } : null,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  selectedBank != null ? selectedBank!['name'] ?? 'Select Bank' : 'Select Bank',
                  style: TextStyle(
                    fontFamily: 'SF Pro Display',
                    fontWeight: FontWeight.w400,
                    fontSize: 15,
                    color: selectedBank != null ? Colors.black : Colors.grey,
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
    );
  }
} 