class CourierPerformanceModel {
  final int status;
  final String message;
  final CourierPerformancePayload payload;

  CourierPerformanceModel({
    required this.status,
    required this.message,
    required this.payload,
  });

  factory CourierPerformanceModel.fromJson(Map<String, dynamic> json) {
    final rawPayload = json['payload'];
    Map<String, dynamic> payloadMap;

    if (rawPayload is Map<String, dynamic>) {
      payloadMap = rawPayload;
    } else if (rawPayload is List) {
      // Some responses return payload as a bare list of summaries
      payloadMap = {'provincewise_summary': rawPayload};
    } else {
      payloadMap = {};
    }

    return CourierPerformanceModel(
      status: json['status'] ?? 0,
      message: json['message'] ?? '',
      payload: CourierPerformancePayload.fromJson(payloadMap),
    );
  }
}

class CourierPerformancePayload {
  final List<ProvinceWiseSummary> provincewiseSummary;
  final List<CourierWiseSummary> courierwiseSummary;
  final Map<String, CourierAvgDeliveryGraph> courierAvgdeliveryGraph;
  final Map<String, CourierRateGraph> courierRateGraph;

  CourierPerformancePayload({
    required this.provincewiseSummary,
    required this.courierwiseSummary,
    required this.courierAvgdeliveryGraph,
    required this.courierRateGraph,
  });

  factory CourierPerformancePayload.fromJson(Map<String, dynamic> json) {
    return CourierPerformancePayload(
      provincewiseSummary:
          (json['provincewise_summary'] as List?)
              ?.map((e) => ProvinceWiseSummary.fromJson(e))
              .toList() ??
          [],
      courierwiseSummary:
          (json['courierwise_summary'] as List?)
              ?.map((e) => CourierWiseSummary.fromJson(e))
              .toList() ??
          [],
      courierAvgdeliveryGraph:
          (json['courier_avgdelivery_graph'] as Map<String, dynamic>?)?.map(
            (key, value) =>
                MapEntry(key, CourierAvgDeliveryGraph.fromJson(value)),
          ) ??
          {},
      courierRateGraph:
          (json['courier_rate_graph'] as Map<String, dynamic>?)?.map(
            (key, value) => MapEntry(key, CourierRateGraph.fromJson(value)),
          ) ??
          {},
    );
  }
}

class ProvinceWiseSummary {
  final String courierName;
  final String provinceName;
  final String bookedOrders;
  final String bookedAmount;
  final String arrivedOrders;
  final String? arrivedAmount;
  final String failedOrders;
  final String? failedAmount;
  final String inprocessOrders;
  final String? inprocessAmount;
  final String deliveredOrders;
  final String? deliveredAmount;
  final String returnedOrders;
  final String? returnedAmount;
  final String? successRate;
  final String? failedRate;
  final String? inprocessRate;
  final String? avgDeliveryDays;
  final String deliveredWithin1Day;
  final String deliveredWithin2Days;
  final String deliveredWithin3Days;
  final String deliveredAfter3Days;

  ProvinceWiseSummary({
    required this.courierName,
    required this.provinceName,
    required this.bookedOrders,
    required this.bookedAmount,
    required this.arrivedOrders,
    this.arrivedAmount,
    required this.failedOrders,
    this.failedAmount,
    required this.inprocessOrders,
    this.inprocessAmount,
    required this.deliveredOrders,
    this.deliveredAmount,
    required this.returnedOrders,
    this.returnedAmount,
    this.successRate,
    this.failedRate,
    this.inprocessRate,
    this.avgDeliveryDays,
    required this.deliveredWithin1Day,
    required this.deliveredWithin2Days,
    required this.deliveredWithin3Days,
    required this.deliveredAfter3Days,
  });

  factory ProvinceWiseSummary.fromJson(Map<String, dynamic> json) {
    return ProvinceWiseSummary(
      courierName: json['courier_name']?.toString() ?? '',
      provinceName: json['province_name']?.toString() ?? '',
      bookedOrders: json['booked_orders']?.toString() ?? '0',
      bookedAmount: json['booked_amount']?.toString() ?? '0.00',
      arrivedOrders: json['arrived_orders']?.toString() ?? '0',
      arrivedAmount: json['arrived_amount']?.toString(),
      failedOrders: json['failed_orders']?.toString() ?? '0',
      failedAmount: json['failed_amount']?.toString(),
      inprocessOrders: json['inprocess_orders']?.toString() ?? '0',
      inprocessAmount: json['inprocess_amount']?.toString(),
      deliveredOrders: json['delivered_orders']?.toString() ?? '0',
      deliveredAmount: json['delivered_amount']?.toString(),
      returnedOrders: json['returned_orders']?.toString() ?? '0',
      returnedAmount: json['returned_amount']?.toString(),
      successRate: json['success_rate']?.toString(),
      failedRate: json['failed_rate']?.toString(),
      inprocessRate: json['inprocess_rate']?.toString(),
      avgDeliveryDays: json['avg_delivery_days']?.toString(),
      deliveredWithin1Day: json['delivered_within_1_day']?.toString() ?? '0',
      deliveredWithin2Days: json['delivered_within_2_days']?.toString() ?? '0',
      deliveredWithin3Days: json['delivered_within_3_days']?.toString() ?? '0',
      deliveredAfter3Days: json['delivered_after_3_days']?.toString() ?? '0',
    );
  }
}

class CourierWiseSummary {
  final String courierName;
  final String provinceName;
  final String bookedOrders;
  final String bookedAmount;
  final String arrivedOrders;
  final String? arrivedAmount;
  final String failedOrders;
  final String? failedAmount;
  final String inprocessOrders;
  final String? inprocessAmount;
  final String deliveredOrders;
  final String? deliveredAmount;
  final String returnedOrders;
  final String? returnedAmount;
  final String successRate;
  final String failedRate;
  final String inprocessRate;
  final String avgDeliveryDays;
  final String deliveredWithin1Day;
  final String deliveredWithin2Days;
  final String deliveredWithin3Days;
  final String deliveredAfter3Days;

  CourierWiseSummary({
    required this.courierName,
    required this.provinceName,
    required this.bookedOrders,
    required this.bookedAmount,
    required this.arrivedOrders,
    this.arrivedAmount,
    required this.failedOrders,
    this.failedAmount,
    required this.inprocessOrders,
    this.inprocessAmount,
    required this.deliveredOrders,
    this.deliveredAmount,
    required this.returnedOrders,
    this.returnedAmount,
    required this.successRate,
    required this.failedRate,
    required this.inprocessRate,
    required this.avgDeliveryDays,
    required this.deliveredWithin1Day,
    required this.deliveredWithin2Days,
    required this.deliveredWithin3Days,
    required this.deliveredAfter3Days,
  });

  factory CourierWiseSummary.fromJson(Map<String, dynamic> json) {
    return CourierWiseSummary(
      courierName: json['courier_name']?.toString() ?? '',
      provinceName: json['province_name']?.toString() ?? '',
      bookedOrders: json['booked_orders']?.toString() ?? '0',
      bookedAmount: json['booked_amount']?.toString() ?? '0.00',
      arrivedOrders: json['arrived_orders']?.toString() ?? '0',
      arrivedAmount: json['arrived_amount']?.toString(),
      failedOrders: json['failed_orders']?.toString() ?? '0',
      failedAmount: json['failed_amount']?.toString(),
      inprocessOrders: json['inprocess_orders']?.toString() ?? '0',
      inprocessAmount: json['inprocess_amount']?.toString(),
      deliveredOrders: json['delivered_orders']?.toString() ?? '0',
      deliveredAmount: json['delivered_amount']?.toString(),
      returnedOrders: json['returned_orders']?.toString() ?? '0',
      returnedAmount: json['returned_amount']?.toString(),
      successRate: json['success_rate']?.toString() ?? '0',
      failedRate: json['failed_rate']?.toString() ?? '0',
      inprocessRate: json['inprocess_rate']?.toString() ?? '0',
      avgDeliveryDays: json['avg_delivery_days']?.toString() ?? '0',
      deliveredWithin1Day: json['delivered_within_1_day']?.toString() ?? '0',
      deliveredWithin2Days: json['delivered_within_2_days']?.toString() ?? '0',
      deliveredWithin3Days: json['delivered_within_3_days']?.toString() ?? '0',
      deliveredAfter3Days: json['delivered_after_3_days']?.toString() ?? '0',
    );
  }
}

class CourierAvgDeliveryGraph {
  final double avgDays;

  CourierAvgDeliveryGraph({required this.avgDays});

  factory CourierAvgDeliveryGraph.fromJson(Map<String, dynamic> json) {
    final raw = json['avg_days'];
    double value;
    if (raw is num) {
      value = raw.toDouble();
    } else {
      value = double.tryParse(raw?.toString() ?? '') ?? 0.0;
    }

    return CourierAvgDeliveryGraph(avgDays: value);
  }
}

class CourierRateGraph {
  final int successRate;
  final int failedRate;
  final int inprocessRate;

  CourierRateGraph({
    required this.successRate,
    required this.failedRate,
    required this.inprocessRate,
  });

  factory CourierRateGraph.fromJson(Map<String, dynamic> json) {
    return CourierRateGraph(
      successRate: (json['success_rate'] is double)
          ? (json['success_rate'] as double).round()
          : (json['success_rate'] as int?) ?? 0,
      failedRate: (json['failed_rate'] is double)
          ? (json['failed_rate'] as double).round()
          : (json['failed_rate'] as int?) ?? 0,
      inprocessRate: (json['inprocess_rate'] is double)
          ? (json['inprocess_rate'] as double).round()
          : (json['inprocess_rate'] as int?) ?? 0,
    );
  }
}
