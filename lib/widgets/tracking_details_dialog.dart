import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class TrackingDetailsDialog extends StatelessWidget {
  final Map<String, dynamic> payload;
  const TrackingDetailsDialog({required this.payload});

  String _capitalize(String? text) {
    if (text == null || text.isEmpty) return '';
    return text[0].toUpperCase() + text.substring(1).toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    final details = payload['detail'] as List<dynamic>? ?? [];
    return Container(
      constraints: const BoxConstraints(minHeight: 400),
      padding: const EdgeInsets.fromLTRB(20, 32, 20, 32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    'Tracking Details',
                    style: GoogleFonts.inter(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    constraints: const BoxConstraints(minWidth: 70, maxWidth: 100),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: () {
                        final status = payload['status']?.toString().toLowerCase().trim();
                        if (status == 'cancelled') return Colors.red.withOpacity(0.1);
                        if (status == 'booked') return const Color(0xFF8e24aa).withOpacity(0.1);
                        if (status == 'new') return const Color(0xFF1DA1F2).withOpacity(0.1);
                        if (status == 'pickup ready') return const Color(0xFF43A047).withOpacity(0.1);
                        if (status == 'in transit') return const Color(0xFFea7317).withOpacity(0.1);
                        if (status == 'out for delivery') return const Color(0xFFf2d016).withOpacity(0.1);
                        if (status == 'delivered') return const Color(0xFF43A047).withOpacity(0.1);
                        if (status == 'shipped') return const Color(0xFF4191ff).withOpacity(0.1);
                        if (status == 'onroute') return const Color(0xFFf2d016).withOpacity(0.1);
                        if (status == 'accepted') return const Color(0xFF9b51e0).withOpacity(0.1);
                        if (status == 'rejected') return const Color(0xFFff7400).withOpacity(0.1);
                        if (status == 'returned') return const Color(0xFFf83245).withOpacity(0.1);
                        if (status == 'replacement') return const Color(0xFF66cccc).withOpacity(0.1);
                        if (status == 'error' || status == 'badge-error') return const Color(0xFFf64e60).withOpacity(0.1);
                        return const Color(0xFF1DA1F2).withOpacity(0.1);
                      }(),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _capitalize(payload['status']?.toString()),
                      style: GoogleFonts.inter(
                        color: () {
                          final status = payload['status']?.toString().toLowerCase().trim();
                          if (status == 'cancelled') return Colors.red;
                          if (status == 'booked') return const Color(0xFF8e24aa);
                          if (status == 'new') return const Color(0xFF1DA1F2);
                          if (status == 'pickup ready') return const Color(0xFF43A047);
                          if (status == 'in transit') return const Color(0xFFea7317);
                          if (status == 'out for delivery') return const Color(0xFFf2d016);
                          if (status == 'delivered') return const Color(0xFF43A047);
                          if (status == 'shipped') return const Color(0xFF4191ff);
                          if (status == 'onroute') return const Color(0xFFf2d016);
                          if (status == 'accepted') return const Color(0xFF9b51e0);
                          if (status == 'rejected') return const Color(0xFFff7400);
                          if (status == 'returned') return const Color(0xFFf83245);
                          if (status == 'replacement') return const Color(0xFF66cccc);
                          if (status == 'error' || status == 'badge-error') return const Color(0xFFf64e60);
                          return const Color(0xFF1DA1F2);
                        }(),
                        fontWeight: FontWeight.w500, 
                        fontSize: 15
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _infoRow('Order ID', payload['order_id']?.toString() ?? ''),
          _infoRow('Consignment No', payload['consigment_no']?.toString() ?? ''),
          _infoRow('Status', payload['status']?.toString() ?? ''),
          _infoRow('Courier', payload['courier_name']?.toString() ?? ''),
          _infoRow('Consignee', payload['consignee_name']?.toString() ?? ''),
          _infoRow('COD', payload['cod_amount']?.toString() ?? ''),
          _infoRow('Origin', payload['origin']?.toString() ?? ''),
          _infoRow('Destination', payload['destination']?.toString() ?? ''),
          const SizedBox(height: 16),
          Text(
            'History:',
            style: GoogleFonts.inter(
              fontWeight: FontWeight.w600,
              color: Colors.black,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          ...details.map((d) => 
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    d['status'] ?? '',
                    style: GoogleFonts.inter(
                      color: Colors.black, 
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    d['dateTime'] ?? '',
                    style: GoogleFonts.inter(
                      color: Colors.black87,
                      fontWeight: FontWeight.w300,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            )
          ),
          const SizedBox(height: 0),
        ],
      ),
    ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w500,
                color: Colors.black,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 36),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w300, 
                color: Colors.black, 
                fontSize: 13
              ),
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.left,
            ),
          ),
        ],
      ),
    );
  }
}
