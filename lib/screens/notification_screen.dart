import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../models/notification_model.dart';
import '../services/notification_service.dart';
import '../services/auth_service.dart';
import '../widgets/connectivity_wrapper.dart';
import '../utils/custom_snackbar.dart';
import '../utils/Layout/app_bottom_bar.dart';

import 'order_list_screen.dart';
import 'report.dart' as report;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/transition.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({Key? key}) : super(key: key);

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final NotificationService _notificationService = NotificationService();
  final AuthService _authService = Get.find<AuthService>();
  String? _currentAcno;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  List<NotificationModel> _allNotifications = [];
  List<NotificationModel> _filteredNotifications = [];
  bool _loading = true;
  String? _error;

  
  static Map<String, dynamic>? _lastParams;
  static List<NotificationModel>? _cachedNotifications;

  
  static void clearAllNotificationCaches() {
    _lastParams = null;
    _cachedNotifications = null;
  }

  @override
  void initState() {
    super.initState();
    _restoreOrFetchNotifications();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  
  void _restoreOrFetchNotifications() async {
    final user = _authService.currentUser.value;
    if (user != null) {
      final acno = user.acno;
      final params = {
        'acno': acno,
      };
      if (_lastParams != null && _cachedNotifications != null && _lastParams.toString() == params.toString()) {
        setState(() {
          _currentAcno = acno;
          _allNotifications = List<NotificationModel>.from(_cachedNotifications!);
          _filteredNotifications = List<NotificationModel>.from(_cachedNotifications!);
          _loading = false;
        });
        return;
      }
      await _loadCurrentUserAcno();
    }
  }

  Future<void> _loadCurrentUserAcno() async {
    final user = _authService.currentUser.value;
    if (user != null) {
      setState(() {
        _currentAcno = user.acno;
      });
      _fetchNotifications(user.acno);
    }
  }

  Future<void> _fetchNotifications(String acno) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final notifications = await _notificationService.getNotifications(acno: acno);
      
      _lastParams = {'acno': acno};
      _cachedNotifications = List<NotificationModel>.from(notifications);
      setState(() {
        _allNotifications = notifications;
        _filteredNotifications = notifications;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredNotifications = _allNotifications.where((notification) {
        return notification.message.toLowerCase().contains(query) ||
               notification.subject.toLowerCase().contains(query) ||
               notification.statusName.toLowerCase().contains(query) ||
               notification.courierName.toLowerCase().contains(query);
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_currentAcno == null) {
      return ConnectivityWrapper(
        showOfflineUI: true,
        child: const Scaffold(
          body: Center(child: CircularProgressIndicator(color: Color(0xFF007AFF))),
        ),
      );
    }

    return ConnectivityWrapper(
      showOfflineUI: true,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.black),
            onPressed: () {
              Navigator.of(context).maybePop();
            },
          ),
          title: const Text(
            'Notifications',
            style: TextStyle(
              fontFamily: 'SF Pro Display',
              fontWeight: FontWeight.w600,
              fontSize: 20,
              color: Colors.black,
            ),
          ),
          backgroundColor: Colors.white,
         
          foregroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Container(
              height: 1,
              color: Colors.grey[300],
            ),
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFF007AFF)))
            : _error != null
                ? Center(child: Text('Error: $_error'))
                : GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () {
                      FocusScope.of(context).unfocus();
                    },
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Total Notifications: ${_filteredNotifications.length.toString().padLeft(2, '0')}',
                                  style: const TextStyle(fontWeight: FontWeight.w500)),
                              GestureDetector(
                                onTap: () async {
                                  final result = await Get.toNamed('/add-notification');
                                  if (result == true) {
                                    await _manualRefresh();
                                    setState(() {});
                                  }
                                },
                                child: const Text(
                                  'Add Notification',
                                  style: TextStyle(
                                    color: Color(0xFF007AFF),
                                    fontWeight: FontWeight.w600,
                                    decoration: TextDecoration.none,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          child: TextField(
                            controller: _searchController,
                            focusNode: _searchFocusNode,
                            decoration: InputDecoration(
                              hintText: 'Search',
                              suffixIcon: Icon(Icons.search_rounded),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              filled: true,
                              fillColor: const Color(0xFFF5F5F7),
                              contentPadding: EdgeInsets.symmetric(vertical: 0, horizontal: 14),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: Color(0xFF007AFF), width: 2),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: _filteredNotifications.isEmpty
                              ? const Center(child: Text('No notifications found.'))
                              : RefreshIndicator(
                                  onRefresh: _manualRefresh,
                                  child: AnimatedListView(
                                  padding: const EdgeInsets.only(left: 12, right: 12, top: 4, bottom: 80),
                                  itemCount: _filteredNotifications.length,
                                  itemBuilder: (context, index) {
                                    final notification = _filteredNotifications[index];
                                    return Column(
                                      children: [
                                        Container(
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF5F5F7),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      margin: const EdgeInsets.only(top: 4, bottom: 4),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                // Left: Order Status as plain text
                                                Text(
                                                  notification.statusName.isNotEmpty ? notification.statusName : 'N/A',
                                                  style: GoogleFonts.inter(
                                                    color: Colors.black,
                                                    fontWeight: FontWeight.w500,
                                                    fontSize: 15,
                                                  ),
                                                ),
                                                // Right: Active/Inactive badge
                                                Container(
                                                  constraints: const BoxConstraints(minWidth: 50, maxWidth: 70),
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                  decoration: BoxDecoration(
                                                    color: notification.status == 'Y'
                                                        ? const Color(0xFF28C76F).withOpacity(0.1)
                                                        : const Color(0xFFFF0000).withOpacity(0.1),
                                                    borderRadius: BorderRadius.circular(12),
                                                  ),
                                                  alignment: Alignment.center,
                                                  child: Text(
                                                    notification.status == 'Y' ? 'Active' : 'Inactive',
                                                    style: GoogleFonts.inter(
                                                      color: notification.status == 'Y'
                                                          ? const Color(0xFF28C76F)
                                                          : const Color(0xFFDC3545),
                                                      fontWeight: FontWeight.w500,
                                                      fontSize: 12,
                                                    ),
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 12),
                                            // Message on next line
                                            Text(
                                              notification.message.isNotEmpty ? notification.message : 'No message available',
                                              style: GoogleFonts.inter(fontWeight: FontWeight.w400, fontSize: 15, color: Colors.black),
                                            ),
                                            const SizedBox(height: 16),
                                            // Bottom right: View Details button
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.end,
                                              children: [
                                                GestureDetector(
                                                  onTap: () {
                                                    _showNotificationDetailsDialog(context, notification);
                                                  },
                                                  child: Text(
                                                    'View Details',
                                                    style: GoogleFonts.inter(
                                                      color: const Color(0xFF007AFF),
                                                      fontWeight: FontWeight.w600,
                                                      decoration: TextDecoration.underline,
                                                      decorationColor: const Color(0xFF007AFF),
                                                      fontSize: 15,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                        ),
                                        const SizedBox(height: 8),
                                      ],
                                    );
                                  },
                                ),
                              ),
                        ),
                      ],
                    ),
                  ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        floatingActionButton: MediaQuery.of(context).viewInsets.bottom == 0
            ? const LayoutFAB(
                from: 'notifications',
                useNavigatorRemoveUntil: true,
                horizontalOffset: 8.0,
              )
            : null,
        resizeToAvoidBottomInset: false,
                bottomNavigationBar: AppBottomBar(
                  selectedIndex: 3,
                  onOrderListTap: () => Get.to(() => OrderListScreen(from: 'notifications')),
                  onReportsTap: () => Get.to(() => report.ReportsScreen(from: 'notifications')),
                ),
      ),
    );
  }

  Future<void> _deleteNotification(NotificationModel notification) async {
    try {
      final result = await _notificationService.deleteNotification(
        int.tryParse(notification.id) ?? 0,
        _currentAcno ?? '',
      );

      final bool success = result['success'] ?? false;
      final String message = result['message'] ?? 'Unknown response';

      if (success) {
        customSnackBar('Success', message);
        
        
        await _manualRefresh();
      } else {
        customSnackBar('Error', message);
      }
    } catch (e) {
      customSnackBar('Error', 'Failed to delete notification: ${e.toString()}');
    }
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 100, 
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.w400), textAlign: TextAlign.left),
          ),
          const SizedBox(width: 36), 
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(value, style: const TextStyle(fontWeight: FontWeight.w300), textAlign: TextAlign.left),
            ),
          ),
        ],
      ),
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

  void _showDeleteConfirmation(BuildContext context, VoidCallback onConfirm) {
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
                  child: SvgPicture.asset(
                    'assets/Delete.svg',
                    width: 48,
                    height: 48,
                    color: const Color(0xFF007AFF),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Are you Sure?',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 22, color: Colors.black),
                ),
                const SizedBox(height: 8),
                const Text(
                  'You want to delete this notification',
                  style: TextStyle(fontWeight: FontWeight.w400, fontSize: 15, color: Color(0xFF8E8E93)),
                ),
                const SizedBox(height: 28),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFF2F2F7),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text('No', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15, color: Colors.black)),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          onConfirm();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF007AFF),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text('Yes', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15, color: Colors.white)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showDeleteSuccess(BuildContext context) {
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
                  'You have successfully deleted notification',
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

  
  Future<void> _manualRefresh() async {
    if (_currentAcno != null) {
      await _fetchNotifications(_currentAcno!);
    }
  }

  void _showNotificationDetailsDialog(BuildContext context, NotificationModel notification) {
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
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Stack(
              children: [
                SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Move title and badge down, align close icon in same row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Notification Details',
                                style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 16, color: Colors.black),
                              ),
                              const SizedBox(width: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                                decoration: BoxDecoration(
                                  color: notification.status == 'Y'
                                      ? const Color(0xFF28C76F).withOpacity(0.12)
                                      : const Color(0xFFFF0000).withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  notification.status == 'Y' ? 'Active' : 'Inactive',
                                  style: GoogleFonts.inter(
                                    color: notification.status == 'Y'
                                        ? const Color(0xFF28C76F)
                                        : const Color(0xFFDC3545),
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.black),
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      _infoRow('Order Status', notification.statusName.isNotEmpty ? notification.statusName : 'N/A'),
                      const SizedBox(height: 8),
                      _infoRow('Message', notification.message.isNotEmpty ? notification.message : 'No message available'),
                      const SizedBox(height: 8),
                      _infoRow('Notification', notification.isWhatsapp == 'Y' ? 'WhatsApp' : notification.isSms == 'Y' ? 'SMS' : notification.isEmail == 'Y' ? 'Email' : '-'),
                      const SizedBox(height: 8),
                      _infoRow('Subject', notification.subject.isNotEmpty ? notification.subject : '-'),
                      const SizedBox(height: 8),
                      _infoRow('Activate', notification.status == 'Y' ? 'Active' : 'Inactive'),
                      const SizedBox(height: 18),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 100,
                            child: Text('Action', style: GoogleFonts.inter(fontWeight: FontWeight.w500, fontSize: 14, color: Colors.black)),
                          ),
                          const SizedBox(width: 36),
                          Row(
                            children: [
                              InkWell(
                                onTap: () async {
                                  final result = await Get.toNamed('/edit-notification', arguments: notification);
                                  if (result == true) {
                                    await _manualRefresh();
                                    setState(() {});
                                    Navigator.of(context).pop();
                                  }
                                },
                                borderRadius: BorderRadius.circular(8),
                                child: Row(
                                  children: [
                                    SvgPicture.asset(
                                      'assets/Edit.svg',
                                      width: 20,
                                      height: 20,
                                      color: const Color(0xFF007AFF),
                                    ),
                                    const SizedBox(width: 4),
                                    Text('Edit', style: GoogleFonts.inter(color: Color(0xFF007AFF), fontWeight: FontWeight.w500, fontSize: 14)),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 18),
                              InkWell(
                                onTap: () {
                                  Navigator.of(context).pop();
                                  _showDeleteConfirmation(context, () {
                                    _deleteNotification(notification);
                                  });
                                },
                                borderRadius: BorderRadius.circular(8),
                                child: Row(
                                  children: [
                                    SvgPicture.asset(
                                      'assets/Delete.svg',
                                      width: 18,
                                      height: 18,
                                      color: const Color(0xFF007AFF),
                                    ),
                                    const SizedBox(width: 4),
                                    Text('Delete', style: GoogleFonts.inter(color: Color(0xFF007AFF), fontWeight: FontWeight.w500, fontSize: 14)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Removed old Positioned close icon, now in row above
              ],
            ),
          ),
        );
      },
    );
  }

  void _showEditNotificationDialog(BuildContext context, NotificationModel notification) {
    // Implement the edit notification dialog
  }
}