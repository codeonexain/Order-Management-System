import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:calendar_date_picker2/calendar_date_picker2.dart';

class CustomDateSelector extends StatefulWidget {
  final DateTime initialStartDate;
  final DateTime initialEndDate;

  const CustomDateSelector({
    Key? key,
    required this.initialStartDate,
    required this.initialEndDate,
  }) : super(key: key);

  @override
  State<CustomDateSelector> createState() => _CustomDateSelectorState();
}

class _CustomDateSelectorState extends State<CustomDateSelector> {
  late DateTime _startDate;
  late DateTime _endDate;
  final DateFormat _dateFormat = DateFormat('dd-MM-yyyy');

  static const Color splashColor = Color(0xFF007AFF);

  @override
  void initState() {
    super.initState();
    // Validate and adjust initial dates to be within the allowed range (last 3 months)
    final threeMonthsAgo = DateTime.now().subtract(const Duration(days: 90));
    final now = DateTime.now();
    
    // Ensure start date is not before 3 months ago
    if (widget.initialStartDate.isBefore(threeMonthsAgo)) {
      _startDate = threeMonthsAgo;
    } else {
      _startDate = widget.initialStartDate;
    }
    
    // Ensure end date is not after today
    if (widget.initialEndDate.isAfter(now)) {
      _endDate = now;
    } else {
      _endDate = widget.initialEndDate;
    }
    
    // Ensure start date is before end date
    if (_startDate.isAfter(_endDate)) {
      _startDate = threeMonthsAgo;
      _endDate = now;
    }
  }



  static Future<DateTimeRange?> showDateRangeSelector(
    BuildContext context, {
    required DateTime initialStartDate,
    required DateTime initialEndDate,
  }) {
    return showModalBottomSheet<DateTimeRange>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => SafeArea(
        top: false,
        child: CustomDateSelector(
          initialStartDate: initialStartDate,
          initialEndDate: initialEndDate,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaleFactor: 1.0),
      child: Center(
        child: SizedBox(
          width: MediaQuery.of(context).size.width * 0.99,
          child: Container(
            height: MediaQuery.of(context).size.height * 0.6,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: Column(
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
                Padding(
                  padding: const EdgeInsets.all(6.0),
                  child: Center(
                    child: Column(
                      children: [
                        const Text(
                          'Select Date Range',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Only last 3 months are selectable',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            border: Border.all(color: splashColor.withOpacity(0.3)),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Start Date',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _dateFormat.format(_startDate),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            border: Border.all(color: splashColor.withOpacity(0.3)),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'End Date',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _dateFormat.format(_endDate),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return SizedBox(
                        width: constraints.maxWidth,
                        child: CalendarDatePicker2(
                          config: CalendarDatePicker2Config(
                            calendarType: CalendarDatePicker2Type.range,
                            firstDate: DateTime.now().subtract(const Duration(days: 90)), // Last 3 months
                            lastDate: DateTime.now(),
                            selectedDayHighlightColor: splashColor,
                            selectedDayTextStyle: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                            dayTextStyle: const TextStyle(
                              color: Colors.black,
                              fontSize: 12,
                            ),
                            todayTextStyle: const TextStyle(
                              color: splashColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          value: [_startDate, _endDate],
                          onValueChanged: (dates) {
                            if (dates.length >= 2) {
                              final startDate = dates[0];
                              final endDate = dates[1];
                              
                              // Validate that selected dates are within the allowed range
                              if (startDate != null && endDate != null) {
                                final threeMonthsAgo = DateTime.now().subtract(const Duration(days: 90));
                                final now = DateTime.now();
                                
                                if (startDate.isAfter(threeMonthsAgo) && 
                                    endDate.isBefore(now.add(const Duration(days: 1))) &&
                                    startDate.isBefore(endDate)) {
                                  setState(() {
                                    _startDate = startDate;
                                    _endDate = endDate;
                                  });
                                }
                              }
                            }
                          },
                        ),
                      );
                    },
                  ),
                ),
                
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(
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
                          child: const Text(
                            'Cancel',
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              fontSize: 15,
                              color: Colors.black,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.of(context).pop<DateTimeRange>(
                              DateTimeRange(start: _startDate, end: _endDate),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: splashColor,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: const Text(
                            'Save',
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              fontSize: 15,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
} 
