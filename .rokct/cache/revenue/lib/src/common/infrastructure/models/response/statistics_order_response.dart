// Copyright (c) 2026 ROKCT INTELLIGENCE (PTY) LTD
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU Affero General Public License as published
// by the Free Software Foundation, version 3.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
// GNU Affero General Public License for more details.
//
// You should have received a copy of the GNU Affero General Public License
// along with this program. If not, see <https://www.gnu.org/licenses/>.

/// Paginated per-order rows behind the income page's "more orders" list.
///
/// Ported unchanged from `paas_manager`'s `StatisticsOrderResponse`.
library;

import 'package:base_sdk/src/services/stored_time.dart';

class StatisticsOrderResponse {
  StatisticsOrderResponse({
    this.timestamp,
    this.status,
    this.message,
    this.data,
  });

  DateTime? timestamp;
  bool? status;
  String? message;
  List<StatisticsOrder>? data;

  StatisticsOrderResponse copyWith({
    DateTime? timestamp,
    bool? status,
    String? message,
    List<StatisticsOrder>? data,
  }) =>
      StatisticsOrderResponse(
        timestamp: timestamp ?? this.timestamp,
        status: status ?? this.status,
        message: message ?? this.message,
        data: data ?? this.data,
      );

  factory StatisticsOrderResponse.fromJson(Map<String, dynamic> json) {
    // Frappe returns the payload under `message`; the legacy shape nested it
    // as `data.data`. Accept either.
    final dynamic root = json['message'] ?? json['data'];
    final dynamic rows = root is Map ? (root['data'] ?? root) : root;
    return StatisticsOrderResponse(
      timestamp: json['timestamp'] == null
          ? null
          : StoredTime.moment(json['timestamp']),
      status: json['status'],
      message: json['message'] is String ? json['message'] as String : null,
      data: rows is List
          ? rows
              .map((x) =>
                  StatisticsOrder.fromJson(Map<String, dynamic>.from(x as Map)))
              .toList()
          : <StatisticsOrder>[],
    );
  }

  Map<String, dynamic> toJson() => {
        'timestamp': timestamp?.toUtc().toIso8601String(),
        'status': status,
        'message': message,
        'data': data == null
            ? []
            : List<dynamic>.from(data!.map((x) => x.toJson())),
      };
}

class StatisticsOrder {
  StatisticsOrder({
    this.id,
    this.status,
    this.firstname,
    this.lastname,
    this.active,
    this.quantity,
    this.price,
    this.products,
  });

  int? id;
  String? status;
  String? firstname;
  String? lastname;
  int? active;
  int? quantity;
  double? price;
  List<String>? products;

  StatisticsOrder copyWith({
    int? id,
    String? status,
    String? firstname,
    String? lastname,
    int? active,
    int? quantity,
    double? price,
    List<String>? products,
  }) =>
      StatisticsOrder(
        id: id ?? this.id,
        status: status ?? this.status,
        firstname: firstname ?? this.firstname,
        lastname: lastname ?? this.lastname,
        active: active ?? this.active,
        quantity: quantity ?? this.quantity,
        price: price ?? this.price,
        products: products ?? this.products,
      );

  factory StatisticsOrder.fromJson(Map<String, dynamic> json) =>
      StatisticsOrder(
        id: json['id'],
        status: json['status'],
        firstname: json['firstname'],
        lastname: json['lastname'],
        active: json['active'],
        quantity: json['quantity'],
        price: json['price']?.toDouble(),
        products: json['products'] == null
            ? []
            : List<String>.from((json['products'] as List).map((x) => '$x')),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'status': status,
        'firstname': firstname,
        'lastname': lastname,
        'active': active,
        'quantity': quantity,
        'price': price,
        'products': products == null
            ? []
            : List<dynamic>.from(products!.map((x) => x)),
      };
}
