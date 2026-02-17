import 'snake_graph_model.dart';

class DashboardReportingModel {
  final String acno;
  final int orders;
  final int sales;
  final int customers;
  final int productsold;
  final double totalOutstanding;
  final double totalCurrentOutstanding;
  final double last3DaysOutstanding;
  final List<String> orderGraph;
  final List<String> revenueGraph;
  final List<String> productsoldGraph;
  final List<String> customerGraph;
  final List<String> outstandingGraph;
  final List<String> currentOutstandingGraph;
  final List<String> last3DaysOutstandingGraph;
  final List<CourierPaymentData> paymentCourierPayment;
  final List<ThirdPartyStatus> thirdPartyStatus;
  final StatusSummary statusSummary;
  final List<BestSellingProduct> bestSellingProducts;
  final SnakeGraphModel? snakeGraph;
  final List<TopCustomer> customerReport;

  DashboardReportingModel({
    required this.acno,
    required this.orders,
    required this.sales,
    required this.customers,
    required this.productsold,
    required this.totalOutstanding,
    required this.totalCurrentOutstanding,
    required this.last3DaysOutstanding,
    required this.orderGraph,
    required this.revenueGraph,
    required this.productsoldGraph,
    required this.customerGraph,
    required this.outstandingGraph,
    required this.currentOutstandingGraph,
    required this.last3DaysOutstandingGraph,
    required this.paymentCourierPayment,
    required this.thirdPartyStatus,
    required this.statusSummary,
    required this.bestSellingProducts,
    required this.customerReport,
    this.snakeGraph,
  });

  factory DashboardReportingModel.fromJson(Map<String, dynamic> json) {
   
    
    final acno = json['acno']?.toString() ?? '';
    final orders = int.tryParse(json['orders']?.toString() ?? '0') ?? 0;
    final sales = int.tryParse(json['sales']?.toString() ?? '0') ?? 0;
    final customers = int.tryParse(json['customers']?.toString() ?? '0') ?? 0;
    final productsold = int.tryParse(json['productsold']?.toString() ?? '0') ?? 0;
    final totalOutstanding = double.tryParse(json['total_outstanding']?.toString() ?? '0') ?? 0.0;
    final totalCurrentOutstanding = double.tryParse(json['total_current_outstanding']?.toString() ?? '0') ?? 0.0;
    final last3DaysOutstanding = double.tryParse(json['last_3days_outstanding']?.toString() ?? '0') ?? 0.0;
    print('DEBUG: paymentcourierpayment type: \'${json['paymentcourierpayment']?.runtimeType}\' value: ${json['paymentcourierpayment']}');
    print('DEBUG: thirdparty_status type: \'${json['thirdparty_status']?.runtimeType}\' value: ${json['thirdparty_status']}');
    print('DEBUG: status_summary type: \'${json['status_summary']?.runtimeType}\' value: ${json['status_summary']}');
    print('DEBUG: bestselling_products type: \'${json['bestselling_products']?.runtimeType}\' value: ${json['bestselling_products']}');
    print('DEBUG: customer_report type: \'${json['customer_report']?.runtimeType}\' value: ${json['customer_report']}');
    print('DEBUG: snake_graph type: \'${json['snake_graph']?.runtimeType}\' value: ${json['snake_graph']}');
    final courierPaymentList = <CourierPaymentData>[];
    if (json['paymentcourierpayment'] != null) {
      final courierData = json['paymentcourierpayment'] as List;
      for (var item in courierData) {
        courierPaymentList.add(CourierPaymentData.fromJson(item));
      }
    }
    final thirdPartyStatusList = <ThirdPartyStatus>[];
    if (json['thirdparty_status'] != null) {
      final thirdPartyData = json['thirdparty_status'] as List;
      for (var item in thirdPartyData) {
        thirdPartyStatusList.add(ThirdPartyStatus.fromJson(item));
      }
    }
    StatusSummary statusSummary = StatusSummary.empty();
    if (json['status_summary'] != null) {
      statusSummary = StatusSummary.fromJson(json['status_summary']);
    }
    final bestSellingList = <BestSellingProduct>[];
    if (json['bestselling_products'] != null) {
      final bestData = json['bestselling_products'] as List;
      for (var item in bestData) {
        bestSellingList.add(BestSellingProduct.fromJson(item));
      }
    }
    final topCustomersList = <TopCustomer>[];
    if (json['customer_report'] != null) {
      final customersData = json['customer_report'] as List;
      for (var item in customersData) {
        topCustomersList.add(TopCustomer.fromJson(item));
      }
    }
    SnakeGraphModel? snakeGraph;
    if (json['snake_graph'] != null) {
      final sg = json['snake_graph'];
      if (sg is List && sg.isNotEmpty && sg.first is Map<String, dynamic>) {
        snakeGraph = SnakeGraphModel.fromJson(sg.first);
      } else if (sg is Map<String, dynamic>) {
        snakeGraph = SnakeGraphModel.fromJson(sg);
      } else {
        print('DEBUG: Unexpected snake_graph format: $sg');
      }
    }

    return DashboardReportingModel(
      acno: acno,
      orders: orders,
      sales: sales,
      customers: customers,
      productsold: productsold,
      totalOutstanding: totalOutstanding,
      totalCurrentOutstanding: totalCurrentOutstanding,
      last3DaysOutstanding: last3DaysOutstanding,
      orderGraph: List<String>.from(json['order_graph'] ?? []),
      revenueGraph: List<String>.from(json['revenue_graph'] ?? []),
      productsoldGraph: List<String>.from(json['productsold_graph'] ?? []),
      customerGraph: List<String>.from(json['customer_graph'] ?? []),
      outstandingGraph: List<String>.from(json['outstanding_graph'] ?? []),
      currentOutstandingGraph: List<String>.from(json['current_outstanding_graph'] ?? []),
      last3DaysOutstandingGraph: List<String>.from(json['last_3days_outstanding_graph'] ?? []),
      paymentCourierPayment: courierPaymentList,
      thirdPartyStatus: thirdPartyStatusList,
      statusSummary: statusSummary,
      bestSellingProducts: bestSellingList,
      customerReport: topCustomersList,
      snakeGraph: snakeGraph,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'acno': acno,
      'orders': orders,
      'sales': sales,
      'customers': customers,
      'productsold': productsold,
      'total_outstanding': totalOutstanding,
      'total_current_outstanding': totalCurrentOutstanding,
      'last_3days_outstanding': last3DaysOutstanding,
      'order_graph': orderGraph,
      'revenue_graph': revenueGraph,
      'productsold_graph': productsoldGraph,
      'customer_graph': customerGraph,
      'outstanding_graph': outstandingGraph,
      'current_outstanding_graph': currentOutstandingGraph,
      'last_3days_outstanding_graph': last3DaysOutstandingGraph,
      'paymentcourierpayment': paymentCourierPayment.map((e) => e.toJson()).toList(),
      'thirdparty_status': thirdPartyStatus.map((e) => e.toJson()).toList(),
      'status_summary': statusSummary.toJson(),
      'bestselling_products': bestSellingProducts.map((e) => e.toJson()).toList(),
      'customer_report': customerReport.map((e) => e.toJson()).toList(),
      'snake_graph': snakeGraph?.toJson(),
    };
  }
  List<double> get orderGraphAsNumbers => 
      orderGraph.map((e) => double.tryParse(e) ?? 0.0).toList();
  
  List<double> get revenueGraphAsNumbers => 
      revenueGraph.map((e) => double.tryParse(e) ?? 0.0).toList();
  
  List<double> get productsoldGraphAsNumbers => 
      productsoldGraph.map((e) => double.tryParse(e) ?? 0.0).toList();
  
  List<double> get customerGraphAsNumbers => 
      customerGraph.map((e) => double.tryParse(e) ?? 0.0).toList();
  
  List<double> get outstandingGraphAsNumbers => 
      outstandingGraph.map((e) => double.tryParse(e) ?? 0.0).toList();
  
  List<double> get currentOutstandingGraphAsNumbers => 
      currentOutstandingGraph.map((e) => double.tryParse(e) ?? 0.0).toList();
}

class BestSellingProduct {
  final String name;
  final String skuCode;
  final String variation;
  final int quantity;
  final int amount;

  BestSellingProduct({
    required this.name,
    required this.skuCode,
    required this.variation,
    required this.quantity,
    required this.amount,
  });

  factory BestSellingProduct.fromJson(Map<String, dynamic> json) {
    return BestSellingProduct(
      name: json['name']?.toString() ?? '',
      skuCode: json['skucode']?.toString() ?? '',
      variation: json['variation']?.toString() ?? '',
      quantity: int.tryParse(json['quantity']?.toString() ?? '0') ?? 0,
      amount: int.tryParse(json['amount']?.toString() ?? '0') ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'skucode': skuCode,
      'variation': variation,
      'quantity': quantity,
      'amount': amount,
    };
  }
}

class StatusSummary {
  final OrderStatusSummary orderStatusSummary;
  final OrderStatusSummary failedStatusSummary;

  StatusSummary({
    required this.orderStatusSummary,
    required this.failedStatusSummary,
  });

  factory StatusSummary.fromJson(dynamic json) {
    if (json is List && json.isEmpty) {
      return StatusSummary.empty();
    }
    final map = json is Map<String, dynamic> ? json : <String, dynamic>{};
    return StatusSummary(
      orderStatusSummary: OrderStatusSummary.fromJson(map['orderstatus_summary'] ?? {}),
      failedStatusSummary: OrderStatusSummary.fromJson(map['failedstatus_summary'] ?? {}),
    );
  }

  factory StatusSummary.empty() {
    return StatusSummary(
      orderStatusSummary: OrderStatusSummary.empty(),
      failedStatusSummary: OrderStatusSummary.empty(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'orderstatus_summary': orderStatusSummary.toJson(),
      'failedstatus_summary': failedStatusSummary.toJson(),
    };
  }
}

class OrderStatusSummary {
  final int totalOrders;
  final int totalAmount;
  final List<OrderStatusDetail> detail;

  OrderStatusSummary({
    required this.totalOrders,
    required this.totalAmount,
    required this.detail,
  });

  factory OrderStatusSummary.fromJson(dynamic json) {
    if (json is List && json.isEmpty) {
      return OrderStatusSummary.empty();
    }
    final map = json is Map<String, dynamic> ? json : <String, dynamic>{};
    final detailList = <OrderStatusDetail>[];
    if (map['detail'] != null && map['detail'] is List) {
      final detailData = map['detail'] as List;
      for (var item in detailData) {
        detailList.add(OrderStatusDetail.fromJson(item));
      }
    }
    return OrderStatusSummary(
      totalOrders: int.tryParse(map['total_orders']?.toString() ?? '0') ?? 0,
      totalAmount: int.tryParse(map['total_amount']?.toString() ?? '0') ?? 0,
      detail: detailList,
    );
  }

  factory OrderStatusSummary.empty() {
    return OrderStatusSummary(
      totalOrders: 0,
      totalAmount: 0,
      detail: [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'total_orders': totalOrders,
      'total_amount': totalAmount,
      'detail': detail.map((e) => e.toJson()).toList(),
    };
  }
}

class OrderStatusDetail {
  final String id;
  final String name;
  final int quantity;
  final int amount;

  OrderStatusDetail({
    required this.id,
    required this.name,
    required this.quantity,
    required this.amount,
  });

  factory OrderStatusDetail.fromJson(Map<String, dynamic> json) {
    return OrderStatusDetail(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      quantity: int.tryParse(json['quantity']?.toString() ?? '0') ?? 0,
      amount: int.tryParse(json['amount']?.toString() ?? '0') ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'quantity': quantity,
      'amount': amount,
    };
  }
}

class CourierPaymentData {
  final String courierName;
  final String logo;
  final String png;
  final String width;
  final int shipments;
  final double pendingPayment;
  final String status;

  CourierPaymentData({
    required this.courierName,
    required this.logo,
    required this.png,
    required this.width,
    required this.shipments,
    required this.pendingPayment,
    required this.status,
  });

  factory CourierPaymentData.fromJson(Map<String, dynamic> json) {
    final baseUrl = 'https://oms.getorio.com/';
    final courierName = json['courier_name']?.toString() ?? '';
    final logoPath = json['logo']?.toString() ?? '';
    final pngPath = json['png']?.toString() ?? '';
    final width = json['width']?.toString() ?? '60';
    final shipments = int.tryParse(json['shipments']?.toString() ?? '0') ?? 0;
    final pendingPayment = double.tryParse(json['pending_payment']?.toString() ?? '0') ?? 0.0;
    final status = json['status']?.toString() ?? 'active';
    final logoUrl = logoPath.isNotEmpty ? '$baseUrl$logoPath' : '';
    final pngUrl = pngPath.isNotEmpty ? '$baseUrl$pngPath' : '';
    return CourierPaymentData(
      courierName: courierName,
      logo: logoUrl,
      png: pngUrl,
      width: width,
      shipments: shipments,
      pendingPayment: pendingPayment,
      status: status,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'courier_name': courierName,
      'logo': logo,
      'png': png,
      'width': width,
      'shipments': shipments,
      'pending_payment': pendingPayment,
      'status': status,
    };
  }
}

class ThirdPartyStatus {
  final String courierId;
  final String customerCourierId;
  final String courierName;
  final String accountTitle;
  final String courierStatus;
  final String logo;
  final String png;
  final String width;
  final int totalShipments;
  final String totalAmount;
  final List<ThirdPartyStatusDetail> detail;

  ThirdPartyStatus({
    required this.courierId,
    required this.customerCourierId,
    required this.courierName,
    required this.accountTitle,
    required this.courierStatus,
    required this.logo,
    required this.png,
    required this.width,
    required this.totalShipments,
    required this.totalAmount,
    required this.detail,
  });

  factory ThirdPartyStatus.fromJson(Map<String, dynamic> json) {
    final baseUrl = 'https://oms.getorio.com/';
    final logoPath = json['logo']?.toString() ?? '';
    final pngPath = json['png']?.toString() ?? '';

    final logoUrl = logoPath.isNotEmpty ? '$baseUrl$logoPath' : '';
    final pngUrl = pngPath.isNotEmpty ? '$baseUrl$pngPath' : '';

    final detailList = <ThirdPartyStatusDetail>[];
    if (json['detail'] != null) {
      final detailData = json['detail'] as List;
      for (var item in detailData) {
        detailList.add(ThirdPartyStatusDetail.fromJson(item));
      }
    }

    return ThirdPartyStatus(
      courierId: json['courier_id']?.toString() ?? '',
      customerCourierId: json['customer_courier_id']?.toString() ?? '',
      courierName: json['courier_name']?.toString() ?? '',
      accountTitle: json['account_title']?.toString() ?? '',
      courierStatus: json['courier_status']?.toString() ?? '',
      logo: logoUrl,
      png: pngUrl,
      width: json['width']?.toString() ?? '60',
      totalShipments: int.tryParse(json['total_shipments']?.toString() ?? '0') ?? 0,
      totalAmount: json['total_amount']?.toString() ?? '0',
      detail: detailList,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'courier_id': courierId,
      'customer_courier_id': customerCourierId,
      'courier_name': courierName,
      'account_title': accountTitle,
      'courier_status': courierStatus,
      'logo': logo,
      'png': png,
      'width': width,
      'total_shipments': totalShipments,
      'total_amount': totalAmount,
      'detail': detail.map((e) => e.toJson()).toList(),
    };
  }
}

class ThirdPartyStatusDetail {
  final String statusName;
  final int shipments;

  ThirdPartyStatusDetail({
    required this.statusName,
    required this.shipments,
  });

  factory ThirdPartyStatusDetail.fromJson(Map<String, dynamic> json) {
    return ThirdPartyStatusDetail(
      statusName: json['status_name']?.toString() ?? '',
      shipments: int.tryParse(json['shipments']?.toString() ?? '0') ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'status_name': statusName,
      'shipments': shipments,
    };
  }
}

class TopCustomer {
  final String acno;
  final String consigneeName;
  final String consigneeEmail;
  final String consigneeContact;
  final String destinationCityId;
  final String cityName;
  final int totalOrder;
  final double orderAmount;

  TopCustomer({
    required this.acno,
    required this.consigneeName,
    required this.consigneeEmail,
    required this.consigneeContact,
    required this.destinationCityId,
    required this.cityName,
    required this.totalOrder,
    required this.orderAmount,
  });

  factory TopCustomer.fromJson(Map<String, dynamic> json) {
    return TopCustomer(
      acno: json['acno']?.toString() ?? '',
      consigneeName: json['consignee_name']?.toString() ?? '',
      consigneeEmail: json['consignee_email']?.toString() ?? '',
      consigneeContact: json['consignee_contact']?.toString() ?? '',
      destinationCityId: json['destination_city_id']?.toString() ?? '',
      cityName: json['city_name']?.toString() ?? '',
      totalOrder: int.tryParse(json['total_order']?.toString() ?? '0') ?? 0,
      orderAmount: double.tryParse(json['order_amount']?.toString() ?? '0') ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'acno': acno,
      'consignee_name': consigneeName,
      'consignee_email': consigneeEmail,
      'consignee_contact': consigneeContact,
      'destination_city_id': destinationCityId,
      'city_name': cityName,
      'total_order': totalOrder,
      'order_amount': orderAmount,
    };
  }
} 