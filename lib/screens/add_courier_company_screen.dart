import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../models/courier_account.dart';
import '../services/courier_service.dart';
import '../services/auth_service.dart';
import '../utils/Layout/app_bottom_bar.dart';
import '../utils/custom_snackbar.dart';
import 'courier_companies_screen.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'order_list_screen.dart';
import 'report.dart' as report;

class AddCourierCompanyScreen extends StatefulWidget {
  final CourierAccount? courierAccount;
  final bool isEdit;
  const AddCourierCompanyScreen({Key? key, this.courierAccount, this.isEdit = false}) : super(key: key);

  @override
  State<AddCourierCompanyScreen> createState() => _AddCourierCompanyScreenState();
}

class _AddCourierCompanyScreenState extends State<AddCourierCompanyScreen> {
  final _formKey = GlobalKey<FormState>();
  String? selectedCourier;
  String? selectedCourierId; 
  String? selectedStatus;
  bool isDefault = false;
  bool obscurePassword = true;
  bool obscureApiKey = true;
  bool isLoadingCouriers = true;
  bool _showCourierError = false;
  bool _showApiKeyError = false;
  bool _showStatusError = false;

  final TextEditingController accountTitleController = TextEditingController();
  final TextEditingController accountNoController = TextEditingController();
  final TextEditingController userController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController apiKeyController = TextEditingController();

  List<Map<String, dynamic>> couriers = [];
  List<String> courierLabels = [];
  String? selectedCourierLabel;
  final List<String> statuses = ['Active', 'Inactive'];
  final CourierService _courierService = CourierService();
  final AuthService _authService = Get.find<AuthService>();

  @override
  void initState() {
    super.initState();
    
    if (!widget.isEdit) {
      _loadUserDataAndFetchCouriers();
    }
    
    if (widget.isEdit) {
      _loadUserDataAndFetchCouriers();
    }
  }

  Future<void> _loadUserDataAndFetchCouriers() async {
    
    if (_authService.currentUser.value == null) {
      await _authService.loadUserData();
    }
    await _loadCouriers();
  }

  Future<void> _loadCouriers() async {
    try {
      final acno = _authService.getCurrentAcno();
      if (acno == null) {
        customSnackBar('Error', 'User not logged in');
        return;
      }
      
      final courierData = await _courierService.getAllAvailableCouriers(acno);
      couriers = courierData;
      
      courierLabels = couriers.map(_courierDisplayLabel).where((s) => s.isNotEmpty).toList();
      setState(() {
        isLoadingCouriers = false;
      });
      
      if (widget.isEdit && widget.courierAccount != null) {
        _populateFormForEdit();
        setState(() {});
      }
    } catch (e) {
      setState(() {
        isLoadingCouriers = false;
      });
      customSnackBar('Error', 'Failed to load couriers');
    }
  }

  void _populateFormForEdit() {
    final c = widget.courierAccount!;
    
    final courierName = c.courierName;
    final courierData = couriers.firstWhere(
      (courier) => _courierDisplayLabel(courier) == courierName,
      orElse: () => {},
    );
    if (courierData.isNotEmpty) {
      selectedCourier = courierData['name'] ?? courierData['courier_name'] ?? '';
      selectedCourierId = courierData['id']?.toString() ?? '';
      selectedCourierLabel = courierName;
    } else {
      selectedCourier = c.courierName;
      selectedCourierId = c.courierId;
      selectedCourierLabel = courierName;
    }
    accountTitleController.text = c.accountTitle;
    accountNoController.text = c.courierAcno;
    userController.text = c.courierUser;
    passwordController.text = c.courierPassword;
    apiKeyController.text = c.courierApikey;
    selectedStatus = c.status.toLowerCase() == 'active' ? 'Active' : 'Inactive';
    isDefault = c.isDefault == '1';
    if (selectedCourierLabel == null || selectedCourierLabel!.isEmpty) {
      selectedCourierLabel = courierName;
    }
    setState(() {});
  }

  
    

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.black),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          widget.isEdit ? 'Edit Courier Company' : 'Add Courier Company',
          style: const TextStyle(
            fontFamily: 'SF Pro Display',
            fontWeight: FontWeight.w600,
            fontSize: 20,
            color: Colors.black,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Container(
            height: 1,
            color: Colors.grey[300],
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Form(
            key: _formKey,
            child: AnimationLimiter(
              child: ListView(
                padding: EdgeInsets.zero,
                children: AnimationConfiguration.toStaggeredList(
                  duration: const Duration(milliseconds: 600),
                  childAnimationBuilder: (widget) => SlideAnimation(
                    verticalOffset: 50.0,
                    child: FadeInAnimation(
                      child: widget,
                    ),
                  ),
                  children: [
                    const SizedBox(height: 20),
                    GestureDetector(
                      onTap: widget.isEdit ? null : () async {
                        setState(() => isLoadingCouriers = true);
                        await _loadUserDataAndFetchCouriers();
                        setState(() => isLoadingCouriers = false);
                        final result = await showModalBottomSheet<String>(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (ctx) => isLoadingCouriers
                            ? Container(
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.only(
                                    topLeft: Radius.circular(20),
                                    topRight: Radius.circular(20),
                                  ),
                                ),
                                child: const SizedBox(
                                  height: 120,
                                  child: Center(child: CircularProgressIndicator(color: Color(0xFF007AFF))),
                                ),
                              )
                            : _CourierSearchDialog(
                                couriers: couriers,
                                selectedCourier: selectedCourier,
                                onCourierSelected: (courierName) {
                                  
                                  final selectedCourierData = couriers.firstWhere(
                                    (courier) => (courier['name'] ?? courier['courier_name'] ?? '') == courierName,
                                    orElse: () => {},
                                  );
                                  setState(() {
                                    selectedCourier = courierName;
                                    selectedCourierId = selectedCourierData.isNotEmpty ? selectedCourierData['id']?.toString() : null;
                                  });
                                  
                                  Navigator.of(ctx).pop(courierName);
                                },
                              ),
                        );
                        if (result != null) {
                          setState(() {
                            
                            selectedCourierLabel = result;
                            selectedCourier = result;
                            _showCourierError = false;
                            _showStatusError = false;
                          });
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _showCourierError ? Colors.red : const Color(0xFFE5E5EA), 
                            width: _showCourierError ? 2 : 1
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
                                (selectedCourierLabel == null || selectedCourierLabel!.isEmpty) ? 'Select Courier' : selectedCourierLabel!,
                                style: TextStyle(
                                  fontSize: 15, 
                                  color: _showCourierError
                                      ? Colors.red
                                      : widget.isEdit
                                          ? Colors.grey[600]
                                          : (selectedCourierLabel == null || selectedCourierLabel!.isEmpty)
                                              ? Colors.black
                                              : Colors.black,
                                ),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ),
                            Icon(
                              widget.isEdit ? Icons.lock : Icons.keyboard_arrow_down_rounded,
                              color: widget.isEdit ? Colors.grey[600] : const Color(0xFF222222),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: accountTitleController,
                      decoration: InputDecoration(
                        labelText: 'Account Title',
                        labelStyle: TextStyle(
                          fontFamily: 'SF Pro Display',
                          fontWeight: FontWeight.w400,
                          fontSize: 14,
                          color: Colors.black,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.blue[300]!, width: 1.5),
                        ),
                        errorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.red, width: 1.5),
                        ),
                      ),
                      validator: (val) => val == null || val.isEmpty ? 'Enter account title' : null,
                      style: TextStyle(
                        fontFamily: 'SF Pro Display',
                        fontWeight: FontWeight.w400,
                        fontSize: 15,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: accountNoController,
                      decoration: InputDecoration(
                        labelText: 'Account No',
                        labelStyle: TextStyle(
                          fontFamily: 'SF Pro Display',
                          fontWeight: FontWeight.w400,
                          fontSize: 14,
                          color: Colors.black,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.blue[300]!, width: 1.5),
                        ),
                        errorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.red, width: 1.5),
                        ),
                      ),
                      validator: (val) => val == null || val.isEmpty ? 'Enter account no' : null,
                      style: TextStyle(
                        fontFamily: 'SF Pro Display',
                        fontWeight: FontWeight.w400,
                        fontSize: 15,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: userController,
                      decoration: InputDecoration(
                        labelText: 'User',
                        labelStyle: TextStyle(
                          fontFamily: 'SF Pro Display',
                          fontWeight: FontWeight.w400,
                          fontSize: 14,
                          color: Colors.black,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.blue[300]!, width: 1.5),
                        ),
                        errorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.red, width: 1.5),
                        ),
                      ),
                      validator: (val) => val == null || val.isEmpty ? 'Enter user' : null,
                      style: TextStyle(
                        fontFamily: 'SF Pro Display',
                        fontWeight: FontWeight.w400,
                        fontSize: 15,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: passwordController,
                      obscureText: obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        labelStyle: TextStyle(
                          fontFamily: 'SF Pro Display',
                          fontWeight: FontWeight.w400,
                          fontSize: 14,
                          color: Colors.black,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        suffixIcon: IconButton(
                          icon: Icon(
                            obscurePassword ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                            color: Colors.black,
                            size: 24.0,
                          ),
                          onPressed: () {
                            setState(() {
                              obscurePassword = !obscurePassword;
                            });
                          },
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.blue[300]!, width: 1.5),
                        ),
                        errorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.red, width: 1.5),
                        ),
                      ),
                      validator: (val) => val == null || val.isEmpty ? 'Enter password' : null,
                      style: TextStyle(
                        fontFamily: 'SF Pro Display',
                        fontWeight: FontWeight.w400,
                        fontSize: 15,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: apiKeyController,
                      obscureText: obscureApiKey,
                      decoration: InputDecoration(
                        labelText: 'API Key',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        suffixIcon: IconButton(
                          icon: Icon(
                            obscureApiKey ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                            color: Colors.black,
                            size: 24.0,
                          ),
                          onPressed: () {
                            setState(() {
                              obscureApiKey = !obscureApiKey;
                            });
                          },
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Color(0xFF007AFF), width: 2),
                        ),
                        errorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Colors.red, width: 2),
                        ),
                        focusedErrorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Colors.red, width: 2),
                        ),
                      ),
                      validator: (val) => val == null || val.isEmpty ? 'Enter API key' : null,
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () async {
                        final result = await showModalBottomSheet<String>(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (context) => _StatusDialog(
                            statuses: statuses,
                            selectedStatus: selectedStatus,
                          ),
                        );
                        if (result != null) {
                          setState(() {
                            selectedStatus = result;
                            _showStatusError = false;
                          });
                        }
                      },
                      child: Container(
                        width: 500,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _showStatusError ? Colors.red : const Color(0xFFE5E5EA), 
                              width: _showStatusError ? 2 : 1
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
                                  selectedStatus ?? 'Select Status',
                                  style: GoogleFonts.poppins(
                                    fontSize: 15, 
                                    color: _showStatusError 
                                        ? Colors.red 
                                        : (selectedStatus == null ? Colors.black : Colors.black),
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
                    ),
                    const SizedBox(height: 8),
                    if (accountTitleController.text.trim() != 'Managed')
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Default Courier', style: TextStyle(fontSize: 16)),
                          Switch(
                            value: isDefault,
                            onChanged: (val) => setState(() => isDefault = val),
                            activeColor: Colors.white,
                            activeTrackColor: Color(0xFF007AFF),
                          ),
                        ],
                      ),
                    const SizedBox(height: 24),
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
                        onPressed: () async {
                          setState(() {
                            _showCourierError = selectedCourier == null;
                            _showStatusError = selectedStatus == null;
                            _showApiKeyError = apiKeyController.text.isEmpty;
                          });
                          final valid = _formKey.currentState!.validate();
                          if (!_showCourierError && !_showStatusError && !_showApiKeyError && valid) {
                            if (widget.isEdit) {
                              await _updateCourier();
                            } else {
                              await _storeCourier();
                            }
                          }
                        },
                        child: Text(widget.isEdit ? 'Update' : 'Save', style: const TextStyle(fontSize: 18, color: Colors.white)),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: MediaQuery.of(context).viewInsets.bottom == 0
          ? const LayoutFAB(
              from: 'add_courier_company',
              useNavigatorRemoveUntil: true,
              horizontalOffset: 8.0,
            )
          : null,
      bottomNavigationBar: AppBottomBar(
          selectedIndex: 3,
          onOrderListTap: () => Get.to(() => OrderListScreen(from: 'add_courier_company')),
          onReportsTap: () => Get.to(() => report.ReportsScreen(from: 'add_courier_company')),
        ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      filled: true,
      fillColor: const Color(0xFFF5F5F7),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF007AFF), width: 2),
      ),
    );
  }

  Future<void> _updateCourier() async {
    try {
      
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        },
      );

      
      String courierId;
      if (selectedCourierId != null && selectedCourierId!.isNotEmpty) {
        courierId = selectedCourierId!;
        
      } else if (selectedCourier != null && selectedCourier!.isNotEmpty) {
        
        final selectedCourierData = couriers.firstWhere(
          (courier) => (courier['name'] ?? courier['courier_name'] ?? '') == selectedCourier,
          orElse: () => {},
        );
        
        if (selectedCourierData.isNotEmpty) {
          courierId = selectedCourierData['id'].toString();
          print('DEBUG: Found courier ID from name: $courierId');
        } else {
          
          courierId = widget.courierAccount!.courierId;
          
        }
      } else {
        
        courierId = widget.courierAccount!.courierId;
       
      }
      
  
      
      final result = await _courierService.updateCourier(
        acno: widget.courierAccount!.acno,
        userId: _authService.getCurrentUserId() ?? 0,
        id: widget.courierAccount!.id,
        courierId: courierId,
        accountTitle: accountTitleController.text,
        accountNo: accountNoController.text,
        accountUser: userController.text,
        accountPassword: passwordController.text,
        apikey: apiKeyController.text,
        status: selectedStatus == 'Active' ? 'active' : 'inactive',
        isDefault: isDefault ? '1' : '0',
      );
      
      
      Navigator.of(context).pop();

      if (result['success'] == true) {
        
        customSnackBar('Success', result['message']);
        
        
        
        _clearCourierCompaniesCache();
        
        
        await _refreshCourierDetails();
        
        
        await Future.delayed(Duration(milliseconds: 100));
        
        
        Navigator.of(context).pop(true);
      } else {
        
        customSnackBar('Error', result['message']);
      }
    } catch (e) {
      
      Navigator.of(context).pop();
      
      
      customSnackBar('Error', e.toString());
    }
  }

  Future<void> _storeCourier() async {
    try {
      
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        },
      );

      
      String courierId;
      if (selectedCourierId != null && selectedCourierId!.isNotEmpty) {
        courierId = selectedCourierId!;
        
      } else if (selectedCourier != null && selectedCourier!.isNotEmpty) {
        
        final selectedCourierData = couriers.firstWhere(
          (courier) => (courier['name'] ?? courier['courier_name'] ?? '') == selectedCourier,
          orElse: () => {},
        );
        
        if (selectedCourierData.isNotEmpty) {
          courierId = selectedCourierData['id'].toString();
         
        } else {
          
          courierId = couriers.isNotEmpty ? couriers.first['id'].toString() : '1';
         
        }
      } else {
        
        courierId = couriers.isNotEmpty ? couriers.first['id'].toString() : '1';
        
      }
      
      
      final result = await _courierService.storeCourier(
        acno: _authService.getCurrentAcno() ?? '',
        userId: _authService.getCurrentUserId() ?? 0,
        courierId: courierId,
        accountTitle: accountTitleController.text,
        accountNo: accountNoController.text,
        accountUser: userController.text,
        accountPassword: passwordController.text,
        apikey: apiKeyController.text,
        status: selectedStatus == 'Active' ? 'active' : 'inactive',
        isDefault: isDefault ? '1' : '0',
      );
      
      
      Navigator.of(context).pop();

      if (result['success'] == true) {
        
        customSnackBar('Success', result['message']);
        
        
        Navigator.of(context).pop(true);
      } else {
        
        customSnackBar('Error', result['message']);
      }
    } catch (e) {
      
      Navigator.of(context).pop();
      
      
      customSnackBar('Error', e.toString());
    }
  }

  Widget _navBarItem(IconData icon, String label, String route) {
    return InkWell(
      onTap: () {
        Get.offAllNamed(route);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 28, color: const Color(0xFF0A2A3A)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF0A2A3A))),
        ],
      ),
    );
  }

  
  
  void _clearCourierCompaniesCache() {
    
    
    try {
      
      
      CourierCompaniesScreen.clearAllCourierCompaniesCaches();
      
    } catch (e) {
      print('⚠️ Could not clear cache: $e');
    }
  }

  
  Future<void> _refreshCourierDetails() async {
    try {
      if (widget.isEdit && widget.courierAccount != null) {
        final acno = _authService.getCurrentAcno();
        if (acno != null) {
          
          final courierDetail = await _courierService.getCourierDetailById(
            int.tryParse(widget.courierAccount!.id) ?? 0,
            acno,
          );
          
          if (courierDetail.isNotEmpty) {
            
            setState(() {
              accountTitleController.text = courierDetail['account_title'] ?? '';
              accountNoController.text = courierDetail['account_no'] ?? '';
              userController.text = courierDetail['account_user'] ?? '';
              passwordController.text = courierDetail['account_password'] ?? '';
              apiKeyController.text = courierDetail['apikey'] ?? '';
              selectedStatus = (courierDetail['status'] ?? '').toLowerCase() == 'active' ? 'Active' : 'Inactive';
              isDefault = courierDetail['default'] == '1';
            });
          }
        }
      }
    } catch (e) {
      print('⚠️ Failed to refresh courier details: $e');
    }
  }

  
  String _courierDisplayLabel(Map<String, dynamic> c) {
    final courierName = c['courier_name']?.toString() ?? c['name']?.toString() ?? '';
    return courierName;
  }
}

class _CourierUpdateSuccessBottomSheet extends StatelessWidget {
  const _CourierUpdateSuccessBottomSheet({Key? key}) : super(key: key);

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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFE6F0FF),
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(24),
              child: const Icon(Icons.check_rounded, color: Color(0xFF007AFF), size: 64),
            ),
            const SizedBox(height: 24),
            const Text(
              'Success!',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 22, color: Colors.black),
            ),
            const SizedBox(height: 8),
            const Text(
              'Courier details updated successfully',
              style: TextStyle(fontWeight: FontWeight.w400, fontSize: 15, color: Color(0xFF8E8E93)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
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

class _CourierAddSuccessBottomSheet extends StatelessWidget {
  const _CourierAddSuccessBottomSheet({Key? key}) : super(key: key);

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
              'Courier details added successfully',
              style: TextStyle(fontWeight: FontWeight.w400, fontSize: 15, color: Color(0xFF8E8E93)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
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

class _CourierSearchDialog extends StatefulWidget {
  final List<Map<String, dynamic>> couriers;
  final String? selectedCourier;
  final Function(String) onCourierSelected;

  const _CourierSearchDialog({
    Key? key,
    required this.couriers,
    required this.selectedCourier,
    required this.onCourierSelected,
  }) : super(key: key);

  @override
  State<_CourierSearchDialog> createState() => _CourierSearchDialogState();
}

class _CourierSearchDialogState extends State<_CourierSearchDialog> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _filteredCouriers = [];

  @override
  void initState() {
    super.initState();
    _filteredCouriers = widget.couriers;
  }

  String _courierDisplayLabel(Map<String, dynamic> c) {
    final courierName = c['courier_name']?.toString() ?? c['name']?.toString() ?? '';
    return courierName;
  }

  void _filterCouriers(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredCouriers = widget.couriers;
      } else {
        _filteredCouriers = widget.couriers.where((courier) {
          final displayLabel = _courierDisplayLabel(courier).toLowerCase();
          return displayLabel.contains(query.toLowerCase());
        }).toList();
      }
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
                        const Text(
                          'Select Courier',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: 'Search couriers',
                            prefixIcon: const Icon(Icons.search_rounded),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          ),
                          onChanged: _filterCouriers,
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 300,
                          child: _filteredCouriers.isEmpty
                              ? const Center(
                                  child: Text(
                                    'No couriers found',
                                    style: TextStyle(color: Colors.grey),
                                  ),
                                )
                              : ListView.separated(
                                  itemCount: _filteredCouriers.length,
                                  separatorBuilder: (_, __) => Container(
                                    height: 1,
                                    color: Colors.black.withOpacity(0.08),
                                    margin: const EdgeInsets.symmetric(horizontal: 8),
                                  ),
                                  itemBuilder: (context, index) {
                                    final courier = _filteredCouriers[index];
                                    final displayLabel = _courierDisplayLabel(courier);
                                    final isSelected = displayLabel == widget.selectedCourier;

                                    return ListTile(
                                      title: Text(
                                        displayLabel,
                                        style: TextStyle(
                                          color: isSelected ? Colors.black : Colors.black,
                                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                        ),
                                      ),
                                      selected: isSelected,
                                      selectedTileColor: const Color(0xFFE6F0FF),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      onTap: () => widget.onCourierSelected(displayLabel),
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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}

class _StatusDialog extends StatefulWidget {
  final List<String> statuses;
  final String? selectedStatus;

  const _StatusDialog({
    required this.statuses,
    this.selectedStatus,
  });

  @override
  State<_StatusDialog> createState() => _StatusDialogState();
}

class _StatusDialogState extends State<_StatusDialog> {
  late List<String> filteredStatuses;
  late TextEditingController searchController;
  String? selected;

  @override
  void initState() {
    super.initState();
    filteredStatuses = widget.statuses;
    searchController = TextEditingController();
    selected = widget.selectedStatus;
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
      filteredStatuses = widget.statuses.where((s) => s.toLowerCase().contains(query)).toList();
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
                        const Text('Select Status', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 18, color: Colors.black)),
                        const SizedBox(height: 12),
                        TextField(
                          controller: searchController,
                          decoration: InputDecoration(
                            hintText: 'Search',
                            prefixIcon: const Icon(Icons.search_rounded, color: Colors.grey),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey, width: 2)),
                            contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 8),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 300,
                          child: filteredStatuses.isEmpty
                              ? const Center(child: Text('No statuses found.', style: TextStyle(color: Colors.grey)))
                              : ListView.separated(
                                  itemCount: filteredStatuses.length,
                                  separatorBuilder: (_, __) => Container(
                                    height: 1,
                                    color: Colors.black.withOpacity(0.08),
                                    margin: const EdgeInsets.symmetric(horizontal: 8),
                                  ),
                                  itemBuilder: (context, i) {
                                    final status = filteredStatuses[i];
                                    final isSelected = status == selected;
                                    return ListTile(
                                      title: Text(
                                        status,
                                        style: TextStyle(
                                          color: isSelected ? Colors.black : Colors.black,
                                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                        ),
                                      ),
                                      selected: isSelected,
                                      selectedTileColor: const Color(0xFFE6F0FF),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      onTap: () {
                                        Navigator.of(context).pop(status);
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