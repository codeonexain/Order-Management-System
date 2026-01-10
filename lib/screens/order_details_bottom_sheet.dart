import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

class OrderDetailsBottomSheet extends StatelessWidget {
  final Map<String, dynamic> report;
  final VoidCallback onTrack;
  const OrderDetailsBottomSheet({Key? key, required this.report, required this.onTrack}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Order Details', style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 18)),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _detailRow('Order ID', report['id']?.toString() ?? '-'),
            _detailRow('Name', report['consignee_name']?.toString() ?? '-'),
            _detailRow('Contact', '03028777054'),
            _detailRow('Date', report['created_date']?.toString() ?? '-'),
            _detailRow('Booking Date', report['created_date']?.toString() ?? '-'),
            _detailRow('City', report['destination_city']?.toString() ?? '-'),
            _detailRow('Web Order ID', report['order_ref']?.toString() ?? '-'),
            _detailRow('Net Payable', report['net_payable']?.toString() ?? '-'),
            _detailRow('Payment Type', report['payment_type']?.toString() ?? '-'),
            _detailRow('COD Amount', report['order_amount']?.toString() ?? '-'),
            _detailRow('Courier', report['courier_name']?.toString() ?? '-'),
            _detailRow('Account', report['account_title']?.toString() ?? '-'),
            _detailRow('CN', report['consigment_no']?.toString() ?? '-'),
            _detailRow('No of Days', report['no_of_days']?.toString() ?? '-'),
            _detailRow('Status', report['status_name']?.toString() ?? '-'),
            const SizedBox(height: 18),
            // Remove Divider before actions
            // Tracking row styled as other detail rows
            _trackingRow(context),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 120, child: Text(label, style: GoogleFonts.inter(fontWeight: FontWeight.w500, fontSize: 14))),
          Expanded(child: Text(value, style: GoogleFonts.inter(fontWeight: FontWeight.w500, fontSize: 14))),
        ],
      ),
    );
  }

  Widget _trackingRow(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 120, child: Text('Actions', style: GoogleFonts.inter(fontWeight: FontWeight.w500, fontSize: 14))),
          Expanded(
            child: GestureDetector(
              onTap: onTrack,
              child: Row(
                children: [
                  SvgPicture.asset(
                    'assets/Tracking.svg',
                    width: 24,
                    height: 24,
                    color: Color(0xFF007AFF),
                  ),
                  const SizedBox(width: 8),
                  Text('Tracking', style: GoogleFonts.inter(fontWeight: FontWeight.w500, fontSize: 14, color: Color(0xFF007AFF))),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}