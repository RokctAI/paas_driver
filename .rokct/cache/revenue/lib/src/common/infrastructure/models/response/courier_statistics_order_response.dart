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

// To parse this JSON data, do
//
//     final statisticsOrderModel = statisticsOrderModelFromJson(jsonString);

import 'dart:convert';
import 'package:base_sdk/src/services/stored_time.dart';

CourierStatisticsOrderResponse statisticsOrderModelFromJson(String str) =>
    CourierStatisticsOrderResponse.fromJson(json.decode(str));

String statisticsOrderModelToJson(CourierStatisticsOrderResponse data) =>
    json.encode(data.toJson());

class CourierStatisticsOrderResponse {
  CourierStatisticsOrderResponse({
    this.timestamp,
    this.status,
    this.message,
    this.data,
  });

  DateTime? timestamp;
  bool? status;
  String? message;
  List<CourierStatisticsOrder>? data;

  CourierStatisticsOrderResponse copyWith({
    DateTime? timestamp,
    bool? status,
    String? message,
    List<CourierStatisticsOrder>? data,
  }) =>
      CourierStatisticsOrderResponse(
        timestamp: timestamp ?? this.timestamp,
        status: status ?? this.status,
        message: message ?? this.message,
        data: data ?? this.data,
      );

  factory CourierStatisticsOrderResponse.fromJson(Map<String, dynamic> json) =>
      CourierStatisticsOrderResponse(
        timestamp: json["timestamp"] == null
            ? null
            : StoredTime.moment(json["timestamp"]),
        status: json["status"],
        message: json["message"],
        data: json["data"] == null
            ? []
            : List<CourierStatisticsOrder>.from(
                json["data"]!.map((x) => CourierStatisticsOrder.fromJson(x))),
      );

  Map<String, dynamic> toJson() => {
        "timestamp": timestamp?.toUtc().toIso8601String(),
        "status": status,
        "message": message,
        "data": data == null
            ? []
            : List<dynamic>.from(data!.map((x) => x.toJson())),
      };
}

class CourierStatisticsOrder {
  CourierStatisticsOrder({
    this.createdAt,
    this.totalPrice,
    this.fmTotalPrice,
  });

  DateTime? createdAt;
  double? totalPrice;
  double? fmTotalPrice;

  CourierStatisticsOrder copyWith({
    DateTime? createdAt,
    double? totalPrice,
    double? fmTotalPrice,
  }) =>
      CourierStatisticsOrder(
        createdAt: createdAt ?? this.createdAt,
        totalPrice: totalPrice ?? this.totalPrice,
        fmTotalPrice: fmTotalPrice ?? this.fmTotalPrice,
      );

  factory CourierStatisticsOrder.fromJson(Map<String, dynamic> json) =>
      CourierStatisticsOrder(
        createdAt: json["created_at"] == null
            ? null
            : StoredTime.moment(json["created_at"]),
        totalPrice: json["total_price"]?.toDouble(),
        fmTotalPrice: json["fm_total_price"]?.toDouble(),
      );

  Map<String, dynamic> toJson() => {
        "created_at": createdAt?.toUtc().toIso8601String(),
        "total_price": totalPrice,
        "fm_total_price": fmTotalPrice,
      };
}
