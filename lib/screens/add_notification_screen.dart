import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../models/notification_model.dart';
import '../services/notification_service.dart';
import '../services/auth_service.dart';
import '../utils/custom_snackbar.dart';
import '../utils/Layout/app_bottom_bar.dart';
import 'package:dio/dio.dart';
import 'package:google_fonts/google_fonts.dart';
import '../config/api_config.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'order_list_screen.dart';
import 'report.dart' as report;

class AddNotificationScreen extends StatefulWidget {
  final bool isEdit;
  final NotificationModel? notification;

  const AddNotificationScreen({
    Key? key,
    this.isEdit = false,
    this.notification,
  }) : super(key: key);

  @override
  State<AddNotificationScreen> createState() => _AddNotificationScreenState();
}

class _AddNotificationScreenState extends State<AddNotificationScreen> {
  final NotificationService _notificationService = NotificationService();
  final AuthService _authService = Get.find<AuthService>();
  final _formKey = GlobalKey<FormState>();
  final TextEditingController subjectController = TextEditingController();
  final TextEditingController messageController = TextEditingController();
  final FocusNode messageFocusNode = FocusNode();
  
  String? selectedStatus;
  bool statusError = false;
  bool email = false;
  bool whatsapp = false;
  bool sms = false;
  bool isActive = true;
  bool isLoading = false;
  String? _currentAcno;
  
  
  bool messageError = false;
  bool subjectError = false;
  bool notificationTypeError = false;

  List<Map<String, dynamic>> statusOptions = [];

  @override
  void initState() {
    super.initState();
    _loadCurrentUserAcno();
    _fetchStatusOptions();
    if (widget.isEdit && widget.notification != null) {
      _loadNotificationData();
    }
  }

  @override
  void dispose() {
    subjectController.dispose();
    messageController.dispose();
    messageFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentUserAcno() async {
    final user = _authService.currentUser.value;
    if (user != null) {
      setState(() {
        _currentAcno = user.acno;
      });
    }
  }

  void _loadNotificationData() {
    final notification = widget.notification!;
    subjectController.text = notification.subject;
    messageController.text = notification.message;
    selectedStatus = notification.statusName;
    email = notification.isEmail == 'Y';
    whatsapp = notification.isWhatsapp == 'Y';
    sms = notification.isSms == 'Y';
    isActive = notification.status == 'Y';
  }

  Future<void> _fetchStatusOptions() async {
    try {
      final dio = Dio();
      final response = await dio.post(
        ApiConfig.getEndpointUrl(ApiConfig.commonStatusEndpoint),
        data: {"status_type": ["System","Rider","Customer Service"]},
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        if (data is List) {
          setState(() {
            statusOptions = List<Map<String, dynamic>>.from(data);
           
            
          });
        } else if (data is Map && data['payload'] is List) {
          setState(() {
            statusOptions = List<Map<String, dynamic>>.from(data['payload']);
           
            
          });
        }
      }
    } catch (e) {
      print('Error fetching statusOptions: $e');
    }
  }

  Future<void> _saveNotification() async {
    
    setState(() {
      statusError = false;
      messageError = false;
      subjectError = false;
      notificationTypeError = false;
    });

    bool hasValidationError = false;

    
    if (!_formKey.currentState!.validate()) {
      hasValidationError = true;
    }

    
    if (selectedStatus == null || selectedStatus!.isEmpty) {
      setState(() {
        statusError = true;
      });
      hasValidationError = true;
    }

    
    if (messageController.text.trim().isEmpty) {
      setState(() {
        messageError = true;
      });
      hasValidationError = true;
    }

    
    if (!email && !whatsapp && !sms) {
      setState(() {
        notificationTypeError = true;
      });
      hasValidationError = true;
    }

    
    if (email && subjectController.text.trim().isEmpty) {
      setState(() {
        subjectError = true;
      });
      hasValidationError = true;
    }

    
    if (hasValidationError) {
      if (messageController.text.trim().isEmpty) {
        customSnackBar('Error', 'Please enter a message');
      } else if (selectedStatus == null || selectedStatus!.isEmpty) {
        customSnackBar('Error', 'Please select a status');
      } else if (!email && !whatsapp && !sms) {
        customSnackBar('Error', 'Please select at least one notification type (Email, WhatsApp, or SMS)');
      } else if (email && subjectController.text.trim().isEmpty) {
        customSnackBar('Error', 'Please enter a subject for email notification');
      } else {
        customSnackBar('Error', 'Please fill in all required fields');
      }
      return;
    }

    
    if (_currentAcno == null || _currentAcno!.isEmpty) {
      customSnackBar('Error', 'User account not found');
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      Map<String, dynamic> result;
      
      if (widget.isEdit && widget.notification != null) {
        
        final int safeId = int.tryParse(widget.notification!.id.toString()) ?? 0;
        final dynamic statusIdRaw = statusOptions.firstWhere(
          (opt) => opt['name'] == selectedStatus,
          orElse: () => {'id': 2},
        )['id'];
        final int safeStatusId = statusIdRaw is int ? statusIdRaw : int.tryParse(statusIdRaw.toString()) ?? 2;
        result = await _notificationService.editNotification(
          id: safeId,
          acno: _currentAcno!,
          message: messageController.text.trim(),
          statusId: safeStatusId,
          subject: subjectController.text.trim(),
          isEmail: email ? 'Y' : 'N',
          isWhatsapp: whatsapp ? 'Y' : 'N',
          isSms: sms ? 'Y' : 'N',
          status: isActive ? 'Y' : 'N',
        );
      } else {
        
        final dynamic statusIdRaw = statusOptions.firstWhere(
          (opt) => opt['name'] == selectedStatus,
          orElse: () => {'id': 2},
        )['id'];
        final int safeStatusId = statusIdRaw is int ? statusIdRaw : int.tryParse(statusIdRaw.toString()) ?? 2;
        result = await _notificationService.createNotification(
          acno: _currentAcno!,
          message: messageController.text.trim(),
          statusId: safeStatusId,
          subject: subjectController.text.trim(),
          isEmail: email ? 'Y' : 'N',
          isWhatsapp: whatsapp ? 'Y' : 'N',
          isSms: sms ? 'Y' : 'N',
          status: isActive ? 'Y' : 'N',
        );
      }

      final bool success = result['success'] ?? false;
      final String message = result['message'] ?? 'Unknown response';

      if (success) {
        customSnackBar('Success', message);
        
        
        Navigator.of(context).pop(true);
      } else {
        customSnackBar('Error', message);
      }
    } catch (e) {
      customSnackBar('Error', e.toString());
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        shadowColor: Colors.white,
        foregroundColor: Colors.black,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.black, size: 22),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          widget.isEdit ? 'Edit Notification' : 'Add Notification',
          style: const TextStyle(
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
      backgroundColor: Colors.white,
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              const SizedBox(height: 12),
              
              // Multi-select style status field to match Filter screen
              Builder(
                builder: (context) {
                  return GestureDetector(
                    onTap: () async {
                      final List<String> statusNames = statusOptions.map((e) => e['name'] as String).toList();
                      final List<String> selected = selectedStatus == null || selectedStatus!.isEmpty ? [] : [selectedStatus!];
                      final result = await showModalBottomSheet<List<String>>(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (ctx) {
                          List<String> tempSelected = List<String>.from(selected);
                          String search = '';
                          List<String> filtered = statusNames;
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
                                                const Text('Select Status', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 18, color: Colors.black)),
                                                const SizedBox(height: 12),
                                                TextField(
                                                  decoration: InputDecoration(
                                                    hintText: 'Search',
                                                    prefixIcon: const Icon(Icons.search_rounded, color: Colors.grey),
                                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey, width: 2)),
                                                    contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 8),
                                                  ),
                                                  onChanged: (val) => setState(() {
                                                    search = val;
                                                    filtered = statusNames.where((s) => s.toLowerCase().contains(val.toLowerCase())).toList();
                                                  }),
                                                ),
                                                const SizedBox(height: 12),
                                                SizedBox(
                                                  height: 300,
                                                  child: ListView.separated(
                                                    itemCount: filtered.length,
                                                    separatorBuilder: (_, __) => Container(
                                                      height: 1,
                                                      color: Colors.grey.withOpacity(0.2),
                                                      margin: const EdgeInsets.symmetric(horizontal: 8),
                                                    ),
                                                    itemBuilder: (context, i) {
                                                      final status = filtered[i];
                                                      final isChecked = tempSelected.contains(status);
                                                      return ListTile(
                                                        title: Text(status, style: TextStyle(color: Colors.black, fontWeight: isChecked ? FontWeight.bold : FontWeight.normal)),
                                                        trailing: Checkbox(
                                                          value: isChecked,
                                                          activeColor: Color(0xFF007AFF),
                                                          onChanged: (checked) {
                                                            setState(() {
                                                              if (checked == true) {
                                                                tempSelected.add(status);
                                                              } else {
                                                                tempSelected.remove(status);
                                                              }
                                                            });
                                                          },
                                                        ),
                                                        onTap: () {
                                                          setState(() {
                                                            if (isChecked) {
                                                              tempSelected.remove(status);
                                                            } else {
                                                              tempSelected.add(status);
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
                                                      Navigator.of(ctx).pop(tempSelected);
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
                            ),
                          );
                        },
                      );
                      if (result != null && result.isNotEmpty) {
                        setState(() {
                          selectedStatus = result.first;
                          statusError = false;
                        });
                      } else if (result != null && result.isEmpty) {
                        setState(() {
                          selectedStatus = null;
                          statusError = false;
                        });
                      }
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: statusError ? Border.all(color: Colors.red, width: 1.5) : Border.all(color: const Color(0xFFE5E5EA), width: 1),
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
                              selectedStatus == null || selectedStatus!.isEmpty ? 'Select Status' : selectedStatus!,
                              style: GoogleFonts.poppins(
                                fontSize: 15,
                                color: statusError
                                    ? Colors.red
                                    : (selectedStatus == null || selectedStatus!.isEmpty)
                                        ? Colors.black
                                        : Colors.black,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                          const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF222222)),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              
              Padding(
                padding: const EdgeInsets.only(left: 8.0),
                child: const Text('Choose Notification to Send to your Customer', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
              const SizedBox(height: 12),
              
              Padding(
                padding: const EdgeInsets.only(left: 8.0),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: notificationTypeError ? Border.all(color: Colors.red, width: 1.5) : null,
                  ),
                  padding: notificationTypeError ? const EdgeInsets.all(8) : EdgeInsets.zero,
                  child: Column(
                    children: [
                      _toggleRow('WhatsApp Notification', whatsapp, (val) {
                        setState(() {
                          whatsapp = val;
                          notificationTypeError = false;
                        });
                      }),
                      _toggleRow('Email Notification', email, (val) {
                        setState(() {
                          email = val;
                          notificationTypeError = false;
                          if (!val) {
                            subjectError = false;
                          }
                        });
                      }),
                      _toggleRow('SMS Notification', sms, (val) {
                        setState(() {
                          sms = val;
                          notificationTypeError = false;
                        });
                      }),
                    ],
                  ),
                ),
              ),
              if (email) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: subjectController,
                  decoration: InputDecoration(
                    labelText: 'Subject',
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
                  onChanged: (value) {
                    if (value.trim().isNotEmpty && subjectError) {
                      setState(() {
                        subjectError = false;
                      });
                    }
                  },
                  validator: (val) {
                    if (!email) return null;
                    if (val == null || val.trim().isEmpty) {
                      return 'Subject is required for email notifications';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
              ],
                              TextFormField(
                                controller: messageController,
                                focusNode: messageFocusNode,
                                maxLines: 6,
                                decoration: InputDecoration(
                                  labelText: 'Your Message',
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
                                  alignLabelWithHint: true,
                                ),
                                textAlignVertical: TextAlignVertical.top,
                                onChanged: (value) {
                                  if (value.trim().isNotEmpty && messageError) {
                                    setState(() {
                                      messageError = false;
                                    });
                                  }
                                },
                                validator: (val) {
                                  if (val == null || val.trim().isEmpty) {
                                    return 'Message is required';
                                  }
                                  return null;
                                },
                              ),
              const SizedBox(height: 14),
              
              
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F3F3),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Click on any variable to insert it into your message:',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildVariableChip('{{ORDER_ID}}'),
                        _buildVariableChip('{{WEBORDER_ID}}'),
                        _buildVariableChip('{{CUSTOMER_NAME}}'),
                        _buildVariableChip('{{CUSTOMER_EMAIL}}'),
                        _buildVariableChip('{{ORDER_STATUS}}'),
                        _buildVariableChip('{{ORDER_AMOUNT}}'),
                        _buildVariableChip('{{STORENAME}}'),
                        _buildVariableChip('{{COURIER}}'),
                        _buildVariableChip('{{CONSIGNMENT_NO}}'),
                        _buildVariableChip('{{TRACKING_URL}}'),
                      ],
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 14),
              
              Padding(
                padding: const EdgeInsets.only(left: 8.0),
                child: const Text('Status', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Inactive/Active', style: TextStyle(fontSize: 16)),
                    Switch(
                      value: isActive,
                      onChanged: (val) => setState(() => isActive = val),
                      activeColor: Colors.white,
                      activeTrackColor: Color(0xFF007AFF),
                      inactiveThumbColor: Color(0xFFE5E5EA),
                      inactiveTrackColor: Color(0xFFBDBDBD),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ],
                ),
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
                  onPressed: isLoading ? null : _saveNotification,
                  child: isLoading 
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : Text(widget.isEdit ? 'Update' : 'Save', style: const TextStyle(fontSize: 18, color: Colors.white)),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: MediaQuery.of(context).viewInsets.bottom == 0
          ? const LayoutFAB(
              from: 'add_notification',
              useNavigatorRemoveUntil: true,
              horizontalOffset: 8.0,
            )
          : null,
      resizeToAvoidBottomInset: false,
                             bottomNavigationBar: AppBottomBar(
                 selectedIndex: 3,
                 onOrderListTap: () => Get.to(() => OrderListScreen(from: 'add_notification')),
                 onReportsTap: () => Get.to(() => report.ReportsScreen(from: 'add_notification')),
               ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      border: InputBorder.none,
      filled: true,
      fillColor: const Color(0xFFF3F3F3),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
    );
  }

  Widget _toggleRow(String label, bool value, ValueChanged<bool> onChanged) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 16)),
        Switch(
          value: value,
          onChanged: onChanged,
          activeColor: Colors.white,
          activeTrackColor: Color(0xFF007AFF),
          inactiveThumbColor: Color(0xFFE5E5EA),
          inactiveTrackColor: Color(0xFFBDBDBD),
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ],
    );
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

  Widget _buildVariableChip(String variable) {
    return GestureDetector(
      onTap: () {
        
        final currentText = messageController.text;
        final selection = messageController.selection;
        final newText = currentText.replaceRange(
          selection.start,
          selection.end,
          variable,
        );
        messageController.text = newText;
        
        
        final newCursorPosition = selection.start + variable.length;
        messageController.selection = TextSelection.fromPosition(
          TextPosition(offset: newCursorPosition),
        );
        
        
        FocusScope.of(context).requestFocus(FocusNode());
        Future.delayed(const Duration(milliseconds: 100), () {
          FocusScope.of(context).requestFocus(messageFocusNode);
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF007AFF).withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          // Removed border/stroke from variable selection card
        ),
        child: Text(
          variable,
          style: const TextStyle(
            color: Color(0xFF007AFF),
            fontSize: 12,
            fontWeight: FontWeight.w500,
            fontFamily: 'monospace',
          ),
        ),
      ),
    );
  }
}